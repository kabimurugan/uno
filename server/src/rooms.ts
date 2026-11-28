import { randomBytes, randomInt } from "node:crypto";

import {
  applyAction,
  createGame,
  privateView,
  publicView,
  type Action,
  type Game,
  type PrivateState,
  type PublicState,
} from "./engine/index.js";

const CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
/** Overridable for tests — production default 60s (see POLICY.md). */
export let RECONNECT_GRACE_MS = 60_000;
export function setReconnectGraceMs(ms: number): void {
  RECONNECT_GRACE_MS = ms;
}
export const MAX_ROOMS = 80;
export const MAX_ROOMS_PER_IP = 8;
export const MAX_ACTION_IDS = 128;

export type RoomStatus = "lobby" | "playing" | "finished";

export interface RoomPlayer {
  id: string;
  name: string;
  socketId: string | null;
  resumeToken: string;
  connected: boolean;
  disconnectedAt: number | null;
}

export interface Room {
  code: string;
  hostId: string;
  maxPlayers: number;
  status: RoomStatus;
  players: Map<string, RoomPlayer>;
  game: Game | null;
  createdAt: number;
  creatorIp: string;
  recentActions: Map<string, number>;
  /** Player who must act but is disconnected — match paused */
  pausedFor: string | null;
  abandonTimer: ReturnType<typeof setTimeout> | null;
  result: GameResult | null;
}

export type GameResult =
  | { type: "winner"; winnerId: string; winnerName: string }
  | { type: "abandoned"; reason: string; missingPlayerId: string };

export class RoomError extends Error {
  constructor(
    readonly code: string,
    message: string,
  ) {
    super(message);
    this.name = "RoomError";
  }
}

function newId(prefix: string): string {
  return `${prefix}_${randomBytes(8).toString("hex")}`;
}

function newCode(existing: Set<string>): string {
  for (let attempt = 0; attempt < 40; attempt++) {
    let code = "";
    for (let i = 0; i < 5; i++) {
      code += CODE_CHARS[randomInt(CODE_CHARS.length)]!;
    }
    if (!existing.has(code)) return code;
  }
  throw new RoomError("code_exhausted", "Could not allocate a room code");
}

function newResumeToken(): string {
  return randomBytes(24).toString("base64url");
}

function sanitizeName(name: unknown): string {
  if (typeof name !== "string") {
    throw new RoomError("invalid_name", "Name is required");
  }
  const trimmed = name.trim().replace(/\s+/g, " ");
  if (trimmed.length < 2 || trimmed.length > 16) {
    throw new RoomError("invalid_name", "Name must be 2–16 characters");
  }
  if (!/^[\p{L}\p{N} _.-]+$/u.test(trimmed)) {
    throw new RoomError("invalid_name", "Name has invalid characters");
  }
  return trimmed;
}

export class RoomManager {
  readonly rooms = new Map<string, Room>();
  /** resumeToken → { code, playerId } */
  readonly sessions = new Map<string, { code: string; playerId: string }>();
  private readonly roomsByIp = new Map<string, number>();

  createRoom(rawName: unknown, rawMax: unknown, ip: string, socketId: string): {
    room: Room;
    player: RoomPlayer;
  } {
    this.cleanup();
    if (this.rooms.size >= MAX_ROOMS) {
      throw new RoomError("server_full", "Too many active rooms");
    }
    const ipCount = this.roomsByIp.get(ip) ?? 0;
    if (ipCount >= MAX_ROOMS_PER_IP) {
      throw new RoomError("create_limit", "Room creation limit reached");
    }

    const name = sanitizeName(rawName);
    const maxPlayers = Number(rawMax);
    if (!Number.isInteger(maxPlayers) || maxPlayers < 2 || maxPlayers > 10) {
      throw new RoomError("invalid_capacity", "Player limit must be 2–10");
    }

    const code = newCode(new Set(this.rooms.keys()));
    const player: RoomPlayer = {
      id: newId("pl"),
      name,
      socketId,
      resumeToken: newResumeToken(),
      connected: true,
      disconnectedAt: null,
    };

    const room: Room = {
      code,
      hostId: player.id,
      maxPlayers,
      status: "lobby",
      players: new Map([[player.id, player]]),
      game: null,
      createdAt: Date.now(),
      creatorIp: ip,
      recentActions: new Map(),
      pausedFor: null,
      abandonTimer: null,
      result: null,
    };

    this.rooms.set(code, room);
    this.sessions.set(player.resumeToken, { code, playerId: player.id });
    this.roomsByIp.set(ip, ipCount + 1);
    return { room, player };
  }

  joinRoom(rawCode: unknown, rawName: unknown, socketId: string): {
    room: Room;
    player: RoomPlayer;
  } {
    this.cleanup();
    if (typeof rawCode !== "string") {
      throw new RoomError("invalid_code", "Room code is required");
    }
    const code = rawCode.trim().toUpperCase();
    if (!/^[A-Z0-9]{5}$/.test(code)) {
      throw new RoomError("invalid_code", "Enter a 5-character room code");
    }
    const room = this.rooms.get(code);
    if (!room) throw new RoomError("room_not_found", "Room not found");
    if (room.status !== "lobby") {
      throw new RoomError("game_active", "Game already started — use resume");
    }
    if (room.players.size >= room.maxPlayers) {
      throw new RoomError("room_full", "Room is full");
    }

    const name = sanitizeName(rawName);
    for (const p of room.players.values()) {
      if (p.socketId === socketId) {
        throw new RoomError("already_joined", "Already in this room");
      }
    }

    const player: RoomPlayer = {
      id: newId("pl"),
      name,
      socketId,
      resumeToken: newResumeToken(),
      connected: true,
      disconnectedAt: null,
    };
    room.players.set(player.id, player);
    this.sessions.set(player.resumeToken, { code, playerId: player.id });
    return { room, player };
  }

  leaveRoom(code: string, playerId: string): Room | null {
    const room = this.rooms.get(code);
    if (!room) return null;
    const player = room.players.get(playerId);
    if (!player) return room;

    this.sessions.delete(player.resumeToken);
    room.players.delete(playerId);

    if (room.players.size === 0) {
      this.destroyRoom(code);
      return null;
    }

    if (room.hostId === playerId) {
      room.hostId = room.players.keys().next().value!;
    }

    if (room.status === "playing") {
      this.endAbandoned(room, playerId, "Player left the match");
    }
    return room;
  }

  startGame(code: string, playerId: string): Room {
    const room = this.requireRoom(code);
    if (room.hostId !== playerId) {
      throw new RoomError("not_host", "Only the host can start");
    }
    if (room.status !== "lobby") {
      throw new RoomError("already_started", "Game already started");
    }
    if (room.players.size < 2) {
      throw new RoomError("not_enough_players", "Need at least 2 players");
    }
    return this.beginMatch(room);
  }

  /** Host-only rematch after a finished/abandoned match. Fresh deck; clears action IDs. */
  rematch(code: string, playerId: string): Room {
    const room = this.requireRoom(code);
    if (room.hostId !== playerId) {
      throw new RoomError("not_host", "Only the host can rematch");
    }
    if (room.status !== "finished") {
      throw new RoomError("not_finished", "Match is not finished");
    }
    if (room.players.size < 2) {
      throw new RoomError("not_enough_players", "Need at least 2 players");
    }
    return this.beginMatch(room);
  }

  private beginMatch(room: Room): Room {
    if (room.abandonTimer) {
      clearTimeout(room.abandonTimer);
      room.abandonTimer = null;
    }
    room.recentActions.clear();
    room.result = null;
    room.pausedFor = null;
    room.game = createGame([...room.players.keys()]);
    room.status = "playing";
    return room;
  }

  resume(
    rawToken: unknown,
    socketId: string,
  ): { room: Room; player: RoomPlayer } {
    if (typeof rawToken !== "string" || rawToken.length < 16) {
      throw new RoomError("invalid_session", "Invalid resume token");
    }
    const ref = this.sessions.get(rawToken);
    if (!ref) throw new RoomError("session_expired", "Session expired");
    const room = this.rooms.get(ref.code);
    if (!room) throw new RoomError("session_expired", "Room no longer exists");
    const player = room.players.get(ref.playerId);
    if (!player || player.resumeToken !== rawToken) {
      throw new RoomError("session_expired", "Session expired");
    }

    // Duplicate connection: detach previous socket
    player.socketId = socketId;
    player.connected = true;
    player.disconnectedAt = null;

    if (room.pausedFor === player.id) {
      room.pausedFor = null;
      if (room.abandonTimer) {
        clearTimeout(room.abandonTimer);
        room.abandonTimer = null;
      }
    }
    return { room, player };
  }

  markDisconnected(code: string, playerId: string, onAbandon: (room: Room) => void): void {
    const room = this.rooms.get(code);
    if (!room) return;
    const player = room.players.get(playerId);
    if (!player) return;

    player.connected = false;
    player.socketId = null;
    player.disconnectedAt = Date.now();

    if (room.status !== "playing" || !room.game) return;

    const currentId = room.game.state.players[room.game.state.currentPlayerIndex]?.id;
    const pendingId =
      room.game.state.pending && "playerId" in room.game.state.pending
        ? room.game.state.pending.playerId
        : null;
    const mustAct = playerId === currentId || playerId === pendingId;
    if (!mustAct) return;

    room.pausedFor = playerId;
    if (room.abandonTimer) clearTimeout(room.abandonTimer);
    room.abandonTimer = setTimeout(() => {
      const live = this.rooms.get(code);
      if (!live || live.status !== "playing") return;
      const p = live.players.get(playerId);
      if (p?.connected) return;
      this.endAbandoned(live, playerId, "Reconnect grace period expired");
      onAbandon(live);
    }, RECONNECT_GRACE_MS);
    // Do not keep the process alive solely for grace timers (tests / idle).
    room.abandonTimer.unref?.();
  }

  applyGameAction(
    code: string,
    playerId: string,
    actionId: unknown,
    expectedVersion: unknown,
    rawAction: unknown,
  ): { publicState: PublicState; privateStates: Map<string, PrivateState> } {
    const room = this.requireRoom(code);
    if (room.status !== "playing" || !room.game) {
      throw new RoomError("no_game", "No active game");
    }
    if (room.pausedFor) {
      throw new RoomError("match_paused", "Waiting for a player to reconnect");
    }

    if (typeof actionId !== "string" || actionId.length < 8 || actionId.length > 64) {
      throw new RoomError("invalid_action_id", "actionId required");
    }
    if (room.recentActions.has(actionId)) {
      throw new RoomError("duplicate_action", "Action already processed");
    }

    const v = Number(expectedVersion);
    if (!Number.isInteger(v)) {
      throw new RoomError("invalid_version", "expectedVersion required");
    }
    if (v !== room.game.state.version) {
      throw new RoomError("stale_state", "State version mismatch");
    }

    const action = normalizeAction(playerId, rawAction);
    applyAction(room.game, action);

    room.recentActions.set(actionId, room.game.state.version);
    while (room.recentActions.size > MAX_ACTION_IDS) {
      const first = room.recentActions.keys().next().value!;
      room.recentActions.delete(first);
    }

    if (room.game.state.status === "finished" && room.game.state.winnerId) {
      const winner = room.players.get(room.game.state.winnerId);
      room.status = "finished";
      room.result = {
        type: "winner",
        winnerId: room.game.state.winnerId,
        winnerName: winner?.name ?? "Unknown",
      };
    }

    return this.views(room);
  }

  views(room: Room): {
    publicState: PublicState;
    privateStates: Map<string, PrivateState>;
  } {
    if (!room.game) throw new RoomError("no_game", "No active game");
    const publicState = publicView(room.game);
    const privateStates = new Map<string, PrivateState>();
    for (const id of room.players.keys()) {
      privateStates.set(id, privateView(room.game, id));
    }
    return { publicState, privateStates };
  }

  lobbySnapshot(room: Room) {
    return {
      code: room.code,
      hostId: room.hostId,
      maxPlayers: room.maxPlayers,
      status: room.status,
      pausedFor: room.pausedFor,
      players: [...room.players.values()].map((p) => ({
        id: p.id,
        name: p.name,
        connected: p.connected,
        isHost: p.id === room.hostId,
      })),
    };
  }

  requireRoom(code: string): Room {
    const room = this.rooms.get(code);
    if (!room) throw new RoomError("room_not_found", "Room not found");
    return room;
  }

  findBySocket(socketId: string): { room: Room; player: RoomPlayer } | null {
    for (const room of this.rooms.values()) {
      for (const player of room.players.values()) {
        if (player.socketId === socketId) return { room, player };
      }
    }
    return null;
  }

  private endAbandoned(room: Room, missingPlayerId: string, reason: string): void {
    if (room.status !== "playing") return;
    room.status = "finished";
    room.result = { type: "abandoned", reason, missingPlayerId };
    room.pausedFor = null;
    if (room.abandonTimer) {
      clearTimeout(room.abandonTimer);
      room.abandonTimer = null;
    }
  }

  destroyRoom(code: string): void {
    const room = this.rooms.get(code);
    if (!room) return;
    if (room.abandonTimer) clearTimeout(room.abandonTimer);
    for (const p of room.players.values()) this.sessions.delete(p.resumeToken);
    const ipCount = this.roomsByIp.get(room.creatorIp) ?? 0;
    if (ipCount <= 1) this.roomsByIp.delete(room.creatorIp);
    else this.roomsByIp.set(room.creatorIp, ipCount - 1);
    this.rooms.delete(code);
  }

  /** Drop empty/stale lobby rooms older than 30 minutes. */
  cleanup(): void {
    const now = Date.now();
    for (const [code, room] of this.rooms) {
      const idleLobby =
        room.status === "lobby" && now - room.createdAt > 30 * 60_000;
      const finishedStale =
        room.status === "finished" && now - room.createdAt > 10 * 60_000;
      if (idleLobby || finishedStale || room.players.size === 0) {
        this.destroyRoom(code);
      }
    }
  }

  /** Clear all rooms and timers — used by tests for natural process exit. */
  dispose(): void {
    for (const code of [...this.rooms.keys()]) {
      this.destroyRoom(code);
    }
    this.sessions.clear();
    this.roomsByIp.clear();
  }
}

function normalizeAction(playerId: string, raw: unknown): Action {
  if (!raw || typeof raw !== "object") {
    throw new RoomError("invalid_action", "Action payload required");
  }
  const a = raw as Record<string, unknown>;
  const type = a.type;
  if (typeof type !== "string") {
    throw new RoomError("invalid_action", "Action type required");
  }

  // Identity always from session — ignore client playerId fields.
  switch (type) {
    case "play": {
      if (typeof a.cardId !== "string") {
        throw new RoomError("invalid_action", "cardId required");
      }
      const color = a.color;
      return {
        type: "play",
        playerId,
        cardId: a.cardId,
        sayUno: a.sayUno === true,
        color:
          color === "red" ||
          color === "blue" ||
          color === "green" ||
          color === "yellow"
            ? color
            : undefined,
      };
    }
    case "draw":
      return { type: "draw", playerId };
    case "pass":
      return { type: "pass", playerId };
    case "chooseColor": {
      const color = a.color;
      if (
        color !== "red" &&
        color !== "blue" &&
        color !== "green" &&
        color !== "yellow"
      ) {
        throw new RoomError("invalid_action", "Valid colour required");
      }
      return { type: "chooseColor", playerId, color };
    }
    case "declareUno":
      return { type: "declareUno", playerId };
    case "catchUno": {
      if (typeof a.targetId !== "string") {
        throw new RoomError("invalid_action", "targetId required");
      }
      return { type: "catchUno", playerId, targetId: a.targetId };
    }
    case "challengeWd4":
      return {
        type: "challengeWd4",
        playerId,
        challenge: a.challenge === true,
      };
    default:
      throw new RoomError("invalid_action", "Unknown action type");
  }
}
