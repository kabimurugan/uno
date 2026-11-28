import type { Server, Socket } from "socket.io";
import { EngineError } from "./engine/index.js";
import { RateLimit } from "./rate-limit.js";
import { RoomError, RoomManager, type Room } from "./rooms.js";

type Ack = (response: Record<string, unknown>) => void;

function ok(data: Record<string, unknown> = {}): Record<string, unknown> {
  return { ok: true, ...data };
}

function fail(code: string, message: string): Record<string, unknown> {
  return { ok: false, error: { code, message } };
}

function clientIp(socket: Socket): string {
  const fwd = socket.handshake.headers["x-forwarded-for"];
  if (typeof fwd === "string" && fwd.length) return fwd.split(",")[0]!.trim();
  return socket.handshake.address || "unknown";
}

function mapError(err: unknown): Record<string, unknown> {
  if (err instanceof RoomError) return fail(err.code, err.message);
  if (err instanceof EngineError) return fail(err.code, err.message);
  console.error("socket handler error", err);
  return fail("internal", "Internal server error");
}

export function attachSocketHub(io: Server, rooms: RoomManager): {
  createLimit: RateLimit;
  joinLimit: RateLimit;
  actionLimit: RateLimit;
} {
  const createLimit = new RateLimit(40, 60_000);
  const joinLimit = new RateLimit(60, 60_000);
  const actionLimit = new RateLimit(40, 10_000);

  io.on("connection", (socket: Socket) => {
    const ip = clientIp(socket);

    const bind = (room: Room, playerId: string) => {
      void socket.join(room.code);
      socket.data.roomCode = room.code;
      socket.data.playerId = playerId;
    };

    const emitRoom = (room: Room) => {
      io.to(room.code).emit("room:update", rooms.lobbySnapshot(room));
    };

    const emitGame = (room: Room) => {
      if (!room.game) return;
      const { privateStates } = rooms.views(room);
      for (const player of room.players.values()) {
        if (!player.socketId || !player.connected) continue;
        const view = privateStates.get(player.id);
        if (!view) continue;
        io.to(player.socketId).emit("game:state", {
          ...view,
          players: view.players.map((p) => ({
            ...p,
            name: room.players.get(p.id)?.name ?? p.id,
            connected: room.players.get(p.id)?.connected ?? false,
          })),
          pausedFor: room.pausedFor,
        });
      }
      io.to(room.code).emit("conn:status", {
        pausedFor: room.pausedFor,
        players: [...room.players.values()].map((p) => ({
          id: p.id,
          connected: p.connected,
        })),
      });
    };

    const emitResult = (room: Room) => {
      if (!room.result) return;
      io.to(room.code).emit("game:result", room.result);
    };

    socket.on("room:create", (payload: unknown, ack?: Ack) => {
      const reply = ack ?? (() => undefined);
      try {
        if (!createLimit.allow(ip)) {
          reply(fail("rate_limited", "Too many create attempts"));
          return;
        }
        const body = payload && typeof payload === "object" ? (payload as Record<string, unknown>) : {};
        const { room, player } = rooms.createRoom(body.name, body.maxPlayers, ip, socket.id);
        bind(room, player.id);
        reply(
          ok({
            room: rooms.lobbySnapshot(room),
            playerId: player.id,
            resumeToken: player.resumeToken,
          }),
        );
        emitRoom(room);
      } catch (err) {
        reply(mapError(err));
      }
    });

    socket.on("room:join", (payload: unknown, ack?: Ack) => {
      const reply = ack ?? (() => undefined);
      try {
        if (!joinLimit.allow(ip)) {
          reply(fail("rate_limited", "Too many join attempts"));
          return;
        }
        const body = payload && typeof payload === "object" ? (payload as Record<string, unknown>) : {};
        const { room, player } = rooms.joinRoom(body.code, body.name, socket.id);
        bind(room, player.id);
        reply(
          ok({
            room: rooms.lobbySnapshot(room),
            playerId: player.id,
            resumeToken: player.resumeToken,
          }),
        );
        emitRoom(room);
      } catch (err) {
        reply(mapError(err));
      }
    });

    socket.on("room:leave", (_payload: unknown, ack?: Ack) => {
      const reply = ack ?? (() => undefined);
      try {
        const code = socket.data.roomCode as string | undefined;
        const playerId = socket.data.playerId as string | undefined;
        if (!code || !playerId) {
          reply(ok());
          return;
        }
        const room = rooms.leaveRoom(code, playerId);
        void socket.leave(code);
        socket.data.roomCode = undefined;
        socket.data.playerId = undefined;
        reply(ok());
        if (room) {
          emitRoom(room);
          if (room.result) emitResult(room);
        }
      } catch (err) {
        reply(mapError(err));
      }
    });

    socket.on("room:start", (_payload: unknown, ack?: Ack) => {
      const reply = ack ?? (() => undefined);
      try {
        const code = socket.data.roomCode as string | undefined;
        const playerId = socket.data.playerId as string | undefined;
        if (!code || !playerId) {
          reply(fail("not_in_room", "Not in a room"));
          return;
        }
        const room = rooms.startGame(code, playerId);
        reply(ok());
        emitRoom(room);
        emitGame(room);
      } catch (err) {
        reply(mapError(err));
      }
    });

    socket.on("room:rematch", (_payload: unknown, ack?: Ack) => {
      const reply = ack ?? (() => undefined);
      try {
        const code = socket.data.roomCode as string | undefined;
        const playerId = socket.data.playerId as string | undefined;
        if (!code || !playerId) {
          reply(fail("not_in_room", "Not in a room"));
          return;
        }
        const room = rooms.rematch(code, playerId);
        reply(ok());
        emitRoom(room);
        emitGame(room);
      } catch (err) {
        reply(mapError(err));
      }
    });

    socket.on("game:action", (payload: unknown, ack?: Ack) => {
      const reply = ack ?? (() => undefined);
      const t0 = performance.now();
      try {
        if (!actionLimit.allow(socket.id)) {
          reply(fail("rate_limited", "Too many actions"));
          return;
        }
        const code = socket.data.roomCode as string | undefined;
        const playerId = socket.data.playerId as string | undefined;
        if (!code || !playerId) {
          reply(fail("not_in_room", "Not in a room"));
          return;
        }
        const body = payload && typeof payload === "object" ? (payload as Record<string, unknown>) : {};
        const room = rooms.requireRoom(code);
        const { publicState } = rooms.applyGameAction(
          code,
          playerId,
          body.actionId,
          body.expectedVersion,
          body.action,
        );
        const serverMs = performance.now() - t0;
        reply(ok({ version: publicState.version, serverMs: Number(serverMs.toFixed(3)) }));
        emitGame(room);
        if (room.result) {
          emitRoom(room);
          emitResult(room);
        }
      } catch (err) {
        reply(mapError(err));
      }
    });

    socket.on("session:resume", (payload: unknown, ack?: Ack) => {
      const reply = ack ?? (() => undefined);
      try {
        const body = payload && typeof payload === "object" ? (payload as Record<string, unknown>) : {};
        const { room, player } = rooms.resume(body.resumeToken, socket.id);
        bind(room, player.id);
        const data: Record<string, unknown> = {
          room: rooms.lobbySnapshot(room),
          playerId: player.id,
          resumeToken: player.resumeToken,
        };
        if (room.game && (room.status === "playing" || room.status === "finished")) {
          const view = rooms.views(room).privateStates.get(player.id);
          if (view) {
            data.game = {
              ...view,
              players: view.players.map((p) => ({
                ...p,
                name: room.players.get(p.id)?.name ?? p.id,
                connected: room.players.get(p.id)?.connected ?? false,
              })),
              pausedFor: room.pausedFor,
            };
          }
        }
        if (room.result) data.result = room.result;
        reply(ok(data));
        emitRoom(room);
        if (room.game && room.status === "playing") emitGame(room);
        if (room.result) emitResult(room);
      } catch (err) {
        reply(mapError(err));
      }
    });

    socket.on("disconnect", () => {
      const found = rooms.findBySocket(socket.id);
      if (!found) return;
      const { room, player } = found;
      rooms.markDisconnected(room.code, player.id, (r) => {
        emitRoom(r);
        emitResult(r);
      });
      emitRoom(room);
      if (room.status === "playing") emitGame(room);
    });
  });

  return { createLimit, joinLimit, actionLimit };
}
