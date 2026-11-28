# Card Game

Lightweight real-time multiplayer mobile card game (UNO-inspired).  
Flutter client, Node.js + TypeScript + Socket.IO server.

## Structure

```
mobile/                 Flutter app (Android & iOS)
server/                 Real-time game server
  src/engine/           Authoritative rules engine (pure TypeScript)
.cursor/                Project rules
```

## Prerequisites

- Flutter 3.50+ (`D:\SDK\flutter`)
- Node.js 20+
- Android SDK (for Android builds)
- `PUB_CACHE` → `D:\SDK\pub-cache`
- `GRADLE_USER_HOME` → `D:\SDK\gradle-cache`

## Setup

```bash
# Mobile
cd mobile
flutter pub get

# Server
cd server
npm install
```

## Run

```bash
# Backend (default port 3000; override with PORT)
cd server
npm run dev

# Mobile (separate terminal)
cd mobile
flutter run
```

Health check: `GET http://localhost:3000/health` → `{ "status": "ok" }`

## Scripts

| Area   | Command             | Purpose                 |
|--------|---------------------|-------------------------|
| Mobile | `flutter analyze`   | Static analysis         |
| Mobile | `flutter test`      | Unit/widget tests       |
| Server | `npm run typecheck` | TypeScript check        |
| Server | `npm test`          | Engine / server tests   |
| Server | `npm run bench`     | Local engine benchmarks |
| Server | `npm run build`     | Compile to `dist/`      |

## Multiplayer (Phases 4–5)

```bash
# Terminal 1 — server
cd server
npm run dev

# Phones / APK: pass the PC LAN IP (not localhost)
cd mobile
flutter run --dart-define=SERVER_URL=http://<YOUR_LAN_IP>:3000

# Or install a debug APK built with the same define:
flutter build apk --debug --dart-define=SERVER_URL=http://<YOUR_LAN_IP>:3000
```

- Event contract: `server/src/EVENTS.md`
- Disconnect / abandon / rematch: `server/src/POLICY.md`
- Debug Android allows cleartext HTTP to the LAN server; production must use TLS (`wss://`).
- Local settings (sound, reduced effects) persist via `shared_preferences`.
- Gameplay latency bench (localhost only): `cd server && npm run bench:mp`

## Notes

- Real human players only; no AI opponents.
- Active matches are held in server memory.
- Authoritative rules live in `server/src/engine` only — do not duplicate them in Flutter.
- Flame is deferred until game-canvas rendering genuinely requires it; Phase 2 UI uses Flutter Canvas/widgets.
- See `server/src/engine/RULES.md` for classic-rule decisions.
