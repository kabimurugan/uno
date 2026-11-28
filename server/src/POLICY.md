# Disconnect / abandon / rematch policy

- Reconnect grace period: **60 seconds** (`RECONNECT_GRACE_MS`, overridable in tests).
- Secure `resumeToken` is issued on create/join and accepted via `session:resume`.
- If a disconnected player **must act** (current turn or pending choose/challenge), the match **pauses**.
- No AI and no auto-play for disconnected players.
- If the grace period expires without resume, the match ends with:

  `{ type: "abandoned", reason, missingPlayerId }`

- Leaving during an active match also abandons the match.
- **Rematch** (`room:rematch`): host-only after `finished`. Clears prior deck, penalties, pending decisions, and action-ID history; deals a fresh shuffle to the same connected players. Stale action IDs from the previous match are not accepted.
- This policy is intentionally outside the pure rules engine so it can change later without rewriting `engine/`.
