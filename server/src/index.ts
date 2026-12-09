import http from "node:http";
import { Server } from "socket.io";

import { RoomManager } from "./rooms.js";
import { attachSocketHub } from "./socket-hub.js";

const port = Number(process.env.PORT) || 3000;
/** Bind all interfaces so LAN phones can connect (override with HOST). */
const host = process.env.HOST || "0.0.0.0";
const rooms = new RoomManager();

const server = http.createServer((req, res) => {
  if (req.method === "GET" && req.url === "/health") {
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(
      JSON.stringify({
        status: "ok",
        rooms: rooms.rooms.size,
      }),
    );
    return;
  }

  res.writeHead(404, { "Content-Type": "application/json" });
  res.end(JSON.stringify({ error: "not_found" }));
});

const io = new Server(server, {
  cors: {
    origin: true,
    methods: ["GET", "POST"],
  },
  maxHttpBufferSize: 1e5,
  pingInterval: 20_000,
  pingTimeout: 20_000,
});

const limits = attachSocketHub(io, rooms);

const pruneTimer = setInterval(() => {
  limits.createLimit.prune();
  limits.joinLimit.prune();
  limits.actionLimit.prune();
  rooms.cleanup();
}, 60_000);
pruneTimer.unref();

server.listen(port, host, () => {
  console.log(`server listening on http://${host}:${port}`);
  console.log(`local health: http://127.0.0.1:${port}/health`);
  console.log("socket.io ready — phones need this PC LAN IP in SERVER_URL");
});

function shutdown(): void {
  console.log("shutting down");
  clearInterval(pruneTimer);
  rooms.dispose();
  io.close(() => {
    server.close(() => process.exit(0));
  });
  setTimeout(() => process.exit(1), 5_000).unref();
}

process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
