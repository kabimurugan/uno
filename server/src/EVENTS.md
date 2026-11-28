# Multiplayer event contract

All client requests use Socket.IO acknowledgement callbacks:

```ts
socket.emit(event, payload, (response) => { /* { ok: true, ... } | { ok: false, error: { code, message } } */ })
```

Server never trusts client `playerId`, host flags, or card ownership.

## Client → server

| Event | Payload | Success |
|-------|---------|---------|
| `room:create` | `{ name: string, maxPlayers: number }` | `{ ok, room, playerId, resumeToken }` |
| `room:join` | `{ code: string, name: string }` | `{ ok, room, playerId, resumeToken }` |
| `room:leave` | `{}` | `{ ok: true }` |
| `room:start` | `{}` | `{ ok: true }` then `game:state` |
| `room:rematch` | `{}` | `{ ok: true }` then fresh `game:state` (host, finished only) |
| `game:action` | `{ actionId, expectedVersion, action }` | `{ ok, version, serverMs }` + pushes state |
| `session:resume` | `{ resumeToken: string }` | `{ ok, room, playerId, resumeToken }` |

`actionId` (8–64 chars) and integer `expectedVersion` are **required** for every gameplay mutation.

`action` shapes match the engine (`play`, `draw`, `pass`, `chooseColor`, `declareUno`, `catchUno`, `challengeWd4`) **without** client `playerId`.

Private `game:state` includes server hints: `playableCardIds`, `canDraw`, `canPass`, `canDeclareUno`, `catchUnoTargetId`.

## Server → client

| Event | Payload | Notes |
|-------|---------|-------|
| `room:update` | lobby snapshot | Broadcast to room |
| `game:state` | private view for that socket | **Per-player**; includes `hand` |
| `game:result` | `{ type: 'winner' \| 'abandoned', ... }` | Broadcast |
| `conn:status` | `{ connectedPlayers, pausedFor }` | Lightweight |

## Production

Use TLS (`wss://`). Cleartext HTTP is for local debug builds only.
