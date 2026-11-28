/**
 * Localhost gameplay Socket.IO micro-benchmark.
 * Distinguishes process-local RTT from LAN/production — do not claim otherwise.
 */
import { createServer } from "node:http";
import { performance } from "node:perf_hooks";
import { Server } from "socket.io";
import { io as ioc, type Socket } from "socket.io-client";

import { RoomManager } from "../src/rooms.js";
import { attachSocketHub } from "../src/socket-hub.js";

function percentile(sorted: number[], p: number): number {
  if (!sorted.length) return 0;
  const idx = Math.min(
    sorted.length - 1,
    Math.ceil((p / 100) * sorted.length) - 1,
  );
  return sorted[Math.max(0, idx)]!;
}

function summarize(label: string, samples: number[]): void {
  const sorted = [...samples].sort((a, b) => a - b);
  console.log(
    `${label} (n=${sorted.length}): ` +
      `p50=${percentile(sorted, 50).toFixed(3)}ms ` +
      `p95=${percentile(sorted, 95).toFixed(3)}ms ` +
      `p99=${percentile(sorted, 99).toFixed(3)}ms`,
  );
}

function ack(
  socket: Socket,
  event: string,
  payload: unknown = {},
): Promise<Record<string, unknown>> {
  return new Promise((resolve, reject) => {
    socket.timeout(5000).emit(event, payload, (err: Error | null, res: Record<string, unknown>) => {
      if (err) reject(err);
      else resolve(res);
    });
  });
}

async function connect(url: string): Promise<Socket> {
  const socket = ioc(url, { transports: ["websocket"], forceNew: true });
  await new Promise<void>((resolve, reject) => {
    socket.on("connect", () => resolve());
    socket.on("connect_error", reject);
  });
  return socket;
}

async function main(): Promise<void> {
  const rooms = new RoomManager();
  const httpServer = createServer();
  const io = new Server(httpServer, { maxHttpBufferSize: 1e5 });
  attachSocketHub(io, rooms);
  await new Promise<void>((r) => httpServer.listen(0, "127.0.0.1", () => r()));
  const addr = httpServer.address();
  if (!addr || typeof addr === "string") throw new Error("no port");
  const url = `http://127.0.0.1:${addr.port}`;

  const createSamples: number[] = [];
  const playSamples: number[] = [];
  const drawSamples: number[] = [];
  const serializeSamples: number[] = [];
  const payloadSizes: number[] = [];
  let actions = 0;

  const memBefore = process.memoryUsage().heapUsed;

  // Warm concurrent rooms: 4 rooms × 2 players
  const roomSockets: { host: Socket; guest: Socket; code: string }[] = [];
  for (let r = 0; r < 4; r++) {
    const a = await connect(url);
    const b = await connect(url);
    const t0 = performance.now();
    const created = await ack(a, "room:create", {
      name: `H${r}x`,
      maxPlayers: 2,
    });
    createSamples.push(performance.now() - t0);
    const code = (created.room as { code: string }).code;
    await ack(b, "room:join", { code, name: `G${r}x` });
    await ack(a, "room:start", {});
    roomSockets.push({ host: a, guest: b, code });
  }

  // 10-player room
  const big: Socket[] = [];
  for (let i = 0; i < 10; i++) big.push(await connect(url));
  const bigCreate = await ack(big[0]!, "room:create", {
    name: "HostX",
    maxPlayers: 10,
  });
  const bigCode = (bigCreate.room as { code: string }).code;
  for (let i = 1; i < 10; i++) {
    await ack(big[i]!, "room:join", { code: bigCode, name: `P${i}xx` });
  }
  await ack(big[0]!, "room:start", {});

  // Gameplay actions on first 2-player room
  const { host, guest, code } = roomSockets[0]!;
  const room = rooms.rooms.get(code)!;

  for (let i = 0; i < 40; i++) {
    if (room.status !== "playing" || !room.game) break;
    if (room.game.state.pending?.type === "chooseColor") {
      const chooser = room.game.state.pending.playerId;
      const sock =
        room.players.get(chooser)?.socketId === host.id ? host : guest;
      await ack(sock, "game:action", {
        actionId: `bench-color-${i}-${Date.now()}`,
        expectedVersion: room.game.state.version,
        action: { type: "chooseColor", color: "red" },
      });
      actions++;
    }
    if (room.status !== "playing" || !room.game) break;

    const actorId =
      room.game.state.players[room.game.state.currentPlayerIndex]!.id;
    const sock =
      room.players.get(actorId)?.socketId === host.id ? host : guest;

    const tSer0 = performance.now();
    const { publicState, privateStates } = rooms.views(room);
    const pubBytes = Buffer.byteLength(JSON.stringify(publicState));
    const privBytes = Buffer.byteLength(
      JSON.stringify([...privateStates.values()][0]),
    );
    serializeSamples.push(performance.now() - tSer0);
    payloadSizes.push(pubBytes, privBytes);

    if (room.game.state.drawnCardId) {
      const t0 = performance.now();
      const res = await ack(sock, "game:action", {
        actionId: `bench-pass-${i}-${Date.now()}`,
        expectedVersion: room.game.state.version,
        action: { type: "pass" },
      });
      playSamples.push(performance.now() - t0);
      actions++;
      if (!res.ok) break;
      continue;
    }

    const t0 = performance.now();
    const res = await ack(sock, "game:action", {
      actionId: `bench-draw-${i}-${Date.now()}`,
      expectedVersion: room.game.state.version,
      action: { type: "draw" },
    });
    drawSamples.push(performance.now() - t0);
    actions++;
    if (!res.ok) break;
  }

  const memAfter = process.memoryUsage().heapUsed;
  const roomsBeforeCleanup = rooms.rooms.size;
  rooms.dispose();
  const memAfterCleanup = process.memoryUsage().heapUsed;

  console.log("--- localhost Socket.IO gameplay bench ---");
  console.log(
    `hardware: local Node process | clients≈${2 * 4 + 10} | rooms_active_peak=${roomsBeforeCleanup} | actions≈${actions}`,
  );
  summarize("room:create ack RTT", createSamples);
  if (drawSamples.length) summarize("draw ack RTT", drawSamples);
  if (playSamples.length) summarize("pass/play ack RTT", playSamples);
  summarize("state serialize", serializeSamples);
  if (payloadSizes.length) {
    const sorted = [...payloadSizes].sort((a, b) => a - b);
    console.log(
      `payload bytes (public+private samples): p50=${percentile(sorted, 50)} p95=${percentile(sorted, 95)} max=${sorted[sorted.length - 1]}`,
    );
  }
  console.log(
    `heapUsed before=${(memBefore / 1e6).toFixed(1)}MB after=${(memAfter / 1e6).toFixed(1)}MB after_dispose=${(memAfterCleanup / 1e6).toFixed(1)}MB`,
  );
  console.log(
    `approx heap delta per room peak: ${((memAfter - memBefore) / Math.max(1, roomsBeforeCleanup) / 1e3).toFixed(1)} KB (rough)`,
  );

  for (const pair of roomSockets) {
    pair.host.disconnect();
    pair.guest.disconnect();
  }
  for (const s of big) s.disconnect();
  io.close();
  await new Promise<void>((r) => httpServer.close(() => r()));
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
