import assert from "node:assert/strict";
import { createServer } from "node:http";
import { after, before, describe, it } from "node:test";
import { Server } from "socket.io";
import { io as ioc, type Socket } from "socket.io-client";

import { privateView } from "../src/engine/index.js";
import {
  RoomManager,
  setReconnectGraceMs,
} from "../src/rooms.js";
import { attachSocketHub } from "../src/socket-hub.js";

function ack<T = Record<string, unknown>>(
  socket: Socket,
  event: string,
  payload: unknown = {},
): Promise<T> {
  return new Promise((resolve, reject) => {
    socket.timeout(5000).emit(event, payload, (err: Error | null, res: T) => {
      if (err) reject(err);
      else resolve(res);
    });
  });
}

async function waitForState(
  socket: Socket,
  timeoutMs = 2000,
): Promise<Record<string, unknown>> {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(
      () => reject(new Error("game:state timeout")),
      timeoutMs,
    );
    socket.once("game:state", (s: Record<string, unknown>) => {
      clearTimeout(timer);
      resolve(s);
    });
  });
}

describe("multiplayer sockets", () => {
  let url = "";
  let httpServer: ReturnType<typeof createServer>;
  let io: Server;
  let rooms: RoomManager;
  const openSockets: Socket[] = [];

  before(async () => {
    setReconnectGraceMs(80);
    rooms = new RoomManager();
    httpServer = createServer();
    io = new Server(httpServer, { maxHttpBufferSize: 1e5 });
    attachSocketHub(io, rooms);
    await new Promise<void>((resolve) => {
      httpServer.listen(0, "127.0.0.1", () => resolve());
    });
    const addr = httpServer.address();
    if (!addr || typeof addr === "string") throw new Error("no port");
    url = `http://127.0.0.1:${addr.port}`;
  });

  after(async () => {
    for (const s of openSockets) {
      s.removeAllListeners();
      s.disconnect();
    }
    openSockets.length = 0;
    rooms.dispose();
    setReconnectGraceMs(60_000);
    await new Promise<void>((resolve) => {
      io.close(() => resolve());
    });
    await new Promise<void>((resolve) => httpServer.close(() => resolve()));
  });

  async function connected(): Promise<Socket> {
    const s = ioc(url, { transports: ["websocket"], forceNew: true });
    openSockets.push(s);
    await new Promise<void>((resolve, reject) => {
      s.on("connect", () => resolve());
      s.on("connect_error", reject);
    });
    return s;
  }

  async function startTwo(
    maxPlayers = 2,
  ): Promise<{
    a: Socket;
    b: Socket;
    code: string;
    hostId: string;
    guestId: string;
  }> {
    const a = await connected();
    const b = await connected();
    const created = await ack<{
      ok: boolean;
      room: { code: string };
      playerId: string;
    }>(a, "room:create", { name: "Alex", maxPlayers });
    assert.equal(created.ok, true);
    const joined = await ack<{ ok: boolean; playerId: string }>(b, "room:join", {
      code: created.room.code,
      name: "Blake",
    });
    assert.equal(joined.ok, true);
    return {
      a,
      b,
      code: created.room.code,
      hostId: created.playerId,
      guestId: joined.playerId,
    };
  }

  it("creates and joins a room; rejects bad codes and full rooms", async () => {
    const a = await connected();
    const created = await ack<{
      ok: boolean;
      room: { code: string; maxPlayers: number };
    }>(a, "room:create", { name: "Ada", maxPlayers: 2 });
    assert.equal(created.ok, true);
    assert.equal(created.room.maxPlayers, 2);
    assert.match(created.room.code, /^[A-Z0-9]{5}$/);

    const b = await connected();
    assert.equal(
      (
        await ack<{ ok: boolean }>(b, "room:join", {
          code: created.room.code,
          name: "Bea",
        })
      ).ok,
      true,
    );

    const c = await connected();
    const full = await ack<{ ok: boolean; error: { code: string } }>(c, "room:join", {
      code: created.room.code,
      name: "Cara",
    });
    assert.equal(full.ok, false);
    assert.equal(full.error.code, "room_full");

    const bad = await ack<{ ok: boolean; error: { code: string } }>(c, "room:join", {
      code: "ZZZZZ",
      name: "Cara",
    });
    assert.equal(bad.ok, false);
    assert.equal(bad.error.code, "room_not_found");

    a.disconnect();
    b.disconnect();
    c.disconnect();
  });

  it("only host can start; private hands stay private", async () => {
    const { a: host, b: guest, code } = await startTwo(4);

    const denied = await ack<{ ok: boolean; error: { code: string } }>(
      guest,
      "room:start",
      {},
    );
    assert.equal(denied.ok, false);
    assert.equal(denied.error.code, "not_host");

    type State = {
      hand?: { id: string }[];
      playableCardIds?: string[];
      players: { id: string; cardCount: number }[];
    };
    const hostState = waitForState(host);
    const guestState = waitForState(guest);
    assert.equal((await ack<{ ok: boolean }>(host, "room:start", {})).ok, true);
    const states = { host: await hostState, guest: await guestState } as {
      host: State;
      guest: State;
    };

    assert.ok((states.host.hand?.length ?? 0) >= 7);
    assert.ok((states.guest.hand?.length ?? 0) >= 7);
    assert.ok(Array.isArray(states.host.playableCardIds));
    const hostIds = new Set(states.host.hand!.map((c) => c.id));
    for (const c of states.guest.hand!) assert.equal(hostIds.has(c.id), false);

    const room = rooms.rooms.get(code);
    assert.ok(room?.game);
    const pub = JSON.stringify(
      [...room.players.values()].map((p) => ({
        view: privateView(room.game!, p.id),
      })),
    );
    // Opponent full hands must not appear under another player's private view.
    for (const p of room.players.values()) {
      const view = privateView(room.game!, p.id);
      for (const other of room.players.values()) {
        if (other.id === p.id) continue;
        const otherHand = room.game!.state.players.find((x) => x.id === other.id)!
          .hand;
        for (const card of otherHand) {
          assert.equal(view.hand.some((c) => c.id === card.id), false);
        }
      }
      assert.equal("drawPile" in view, false);
    }
    assert.ok(pub.length > 0);

    host.disconnect();
    guest.disconnect();
  });

  it("rejects duplicate actions, missing version, and stale versions", async () => {
    const { a, b, code, hostId } = await startTwo(2);
    const stateP = waitForState(a);
    await ack(a, "room:start", {});
    await stateP;
    await new Promise((r) => setTimeout(r, 20));

    const room = rooms.rooms.get(code);
    assert.ok(room?.game);

    if (room.game.state.pending?.type === "chooseColor") {
      const chooser = room.game.state.pending.playerId;
      const sock = chooser === hostId ? a : b;
      await ack(sock, "game:action", {
        actionId: `color-${Date.now()}xx`,
        expectedVersion: room.game.state.version,
        action: { type: "chooseColor", color: "red" },
      });
    }

    const actorId =
      room.game.state.players[room.game.state.currentPlayerIndex]!.id;
    const actorSock = actorId === hostId ? a : b;
    const version = room.game.state.version;

    const missing = await ack<{ ok: boolean; error?: { code: string } }>(
      actorSock,
      "game:action",
      { actionId: "missing-ver-1", action: { type: "draw" } },
    );
    assert.equal(missing.ok, false);
    assert.equal(missing.error?.code, "invalid_version");
    assert.equal(room.game.state.version, version);

    const drawOnce = await ack<{ ok: boolean; error?: { code: string } }>(
      actorSock,
      "game:action",
      {
        actionId: "act-dup-1x",
        expectedVersion: version,
        action: { type: "draw" },
      },
    );
    assert.equal(drawOnce.ok, true);

    const dup = await ack<{ ok: boolean; error?: { code: string } }>(
      actorSock,
      "game:action",
      {
        actionId: "act-dup-1x",
        expectedVersion: room.game.state.version,
        action: { type: "pass" },
      },
    );
    assert.equal(dup.ok, false);
    assert.equal(dup.error?.code, "duplicate_action");

    const afterDup = room.game.state.version;
    const stale = await ack<{ ok: boolean; error?: { code: string } }>(
      actorSock,
      "game:action",
      {
        actionId: `stale-${Date.now()}xx`,
        expectedVersion: 1,
        action: { type: "pass" },
      },
    );
    assert.equal(stale.ok, false);
    assert.equal(stale.error?.code, "stale_state");
    assert.equal(room.game.state.version, afterDup);

    a.disconnect();
    b.disconnect();
  });

  it("resumes session after disconnect and restores private hand", async () => {
    const { a, b, code, hostId } = await startTwo(3);
    const stateP = waitForState(a);
    await ack(a, "room:start", {});
    const first = await stateP;
    const handIds = ((first.hand as { id: string }[]) ?? []).map((c) => c.id);
    assert.ok(handIds.length >= 7);

    const created = rooms.rooms.get(code)!;
    const token = created.players.get(hostId)!.resumeToken;
    a.disconnect();
    await new Promise((r) => setTimeout(r, 30));

    const resumedSock = await connected();
    const stateWait = waitForState(resumedSock, 3000);
    const resumed = await ack<{
      ok: boolean;
      playerId: string;
      room: { code: string; status: string };
      game?: { hand?: { id: string }[] };
    }>(resumedSock, "session:resume", { resumeToken: token });
    assert.equal(resumed.ok, true);
    assert.equal(resumed.playerId, hostId);
    assert.equal(resumed.room.code, code);

    const fromAck = ((resumed.game?.hand ?? []) as { id: string }[]).map(
      (c) => c.id,
    );
    assert.deepEqual([...fromAck].sort(), [...handIds].sort());
    const recovered = await stateWait;
    const recoveredIds = ((recovered.hand as { id: string }[]) ?? []).map(
      (c) => c.id,
    );
    assert.deepEqual(recoveredIds.sort(), handIds.sort());

    const bad = await ack<{ ok: boolean; error: { code: string } }>(
      resumedSock,
      "session:resume",
      { resumeToken: "not-a-real-token-value" },
    );
    assert.equal(bad.ok, false);

    b.disconnect();
    resumedSock.disconnect();
  });

  it("transfers host when host leaves lobby", async () => {
    const { a, b, guestId } = await startTwo(4);
    let snapshot: { hostId: string } | null = null;
    b.on("room:update", (s: { hostId: string }) => {
      snapshot = s;
    });
    await ack(a, "room:leave", {});
    await new Promise((r) => setTimeout(r, 40));
    assert.equal(snapshot?.hostId, guestId);
    b.disconnect();
  });

  it("abandons match when reconnect grace expires", async () => {
    const { a, b, code, hostId } = await startTwo(2);
    const stateP = waitForState(a);
    await ack(a, "room:start", {});
    await stateP;

    const live = rooms.rooms.get(code)!;
    assert.equal(live.status, "playing");

    const current =
      live.game!.state.players[live.game!.state.currentPlayerIndex]!.id;
    const actorSock = current === hostId ? a : b;
    const otherSock = current === hostId ? b : a;

    const resultP = new Promise<Record<string, unknown>>((resolve) => {
      otherSock.once("game:result", resolve);
    });
    actorSock.disconnect();
    const result = await Promise.race([
      resultP,
      new Promise<Record<string, unknown>>((_, reject) =>
        setTimeout(() => reject(new Error("abandon timeout")), 2000),
      ),
    ]);
    assert.equal(result.type, "abandoned");
    assert.equal(live.status, "finished");
    otherSock.disconnect();
  });

  it("host rematch starts a fresh match and clears prior action ids", async () => {
    const { a, b, code, hostId } = await startTwo(2);
    const s1 = waitForState(a);
    await ack(a, "room:start", {});
    await s1;
    const r = rooms.rooms.get(code)!;

    r.status = "finished";
    r.result = { type: "winner", winnerId: hostId, winnerName: "Alex" };
    r.recentActions.set("old-action-id", 1);
    r.game = null;

    const guestDenied = await ack<{ ok: boolean; error?: { code: string } }>(
      b,
      "room:rematch",
      {},
    );
    assert.equal(guestDenied.ok, false);
    assert.equal(guestDenied.error?.code, "not_host");

    const rematchState = waitForState(a);
    const rematch = await ack<{ ok: boolean }>(a, "room:rematch", {});
    assert.equal(rematch.ok, true);
    const next = await rematchState;
    assert.equal(r.status, "playing");
    assert.equal(r.result, null);
    assert.equal(r.recentActions.has("old-action-id"), false);
    assert.ok(r.game);
    assert.ok(((next.hand as unknown[]) ?? []).length >= 7);

    a.disconnect();
    b.disconnect();
  });

  it("plays draw/pass actions through socket for 2 players", async () => {
    const { a, b, code, hostId } = await startTwo(2);
    const stateA = waitForState(a);
    const stateB = waitForState(b);
    await ack(a, "room:start", {});
    await stateA;
    await stateB;

    const room = rooms.rooms.get(code)!;
    if (room.game!.state.pending?.type === "chooseColor") {
      const chooser = room.game!.state.pending.playerId;
      const sock = chooser === hostId ? a : b;
      await ack(sock, "game:action", {
        actionId: `clr-${Date.now()}aa`,
        expectedVersion: room.game!.state.version,
        action: { type: "chooseColor", color: "blue" },
      });
    }

    const actorId =
      room.game!.state.players[room.game!.state.currentPlayerIndex]!.id;
    const sock = actorId === hostId ? a : b;
    const v = room.game!.state.version;
    if (!room.game!.state.drawnCardId) {
      const draw = await ack<{ ok: boolean }>(sock, "game:action", {
        actionId: `draw-${Date.now()}aa`,
        expectedVersion: v,
        action: { type: "draw" },
      });
      assert.equal(draw.ok, true);
    }
    const v2 = room.game!.state.version;
    if (room.game!.state.drawnCardId) {
      const pass = await ack<{ ok: boolean }>(sock, "game:action", {
        actionId: `pass-${Date.now()}aa`,
        expectedVersion: v2,
        action: { type: "pass" },
      });
      assert.equal(pass.ok, true);
    }

    a.disconnect();
    b.disconnect();
  });
});
