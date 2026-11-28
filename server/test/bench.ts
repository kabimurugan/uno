/**
 * Local micro-benchmark for engine action processing.
 * Conditions: single Node process, mulberry32 RNG, in-memory only.
 * Not a production latency claim.
 */
import {
  applyAction,
  cardMatches,
  createGame,
  mulberry32,
  privateView,
  publicView,
} from "../src/engine/index.js";

function percentile(sorted: number[], p: number): number {
  if (sorted.length === 0) return 0;
  const idx = Math.min(sorted.length - 1, Math.ceil((p / 100) * sorted.length) - 1);
  return sorted[Math.max(0, idx)]!;
}

function playOut(playerCount: number, seed: number, maxActions: number): number[] {
  const ids = Array.from({ length: playerCount }, (_, i) => `p${i}`);
  const game = createGame(ids, { rng: mulberry32(seed) });
  const samples: number[] = [];
  let guard = 0;

  while (game.state.status === "playing" && guard++ < maxActions) {
    const pub = publicView(game);

    const run = (fn: () => void) => {
      const t0 = performance.now();
      fn();
      samples.push(performance.now() - t0);
    };

    if (game.state.pending?.type === "chooseColor") {
      run(() =>
        applyAction(game, {
          type: "chooseColor",
          playerId: game.state.pending!.playerId,
          color: "red",
        }),
      );
      continue;
    }
    if (game.state.pending?.type === "challengeWd4") {
      run(() =>
        applyAction(game, {
          type: "challengeWd4",
          playerId: game.state.pending!.playerId,
          challenge: false,
        }),
      );
      continue;
    }

    const actor = pub.currentPlayerId;
    const hand = privateView(game, actor).hand;

    if (game.state.drawnCardId) {
      const drawn = hand.find((c) => c.id === game.state.drawnCardId);
      if (
        drawn &&
        cardMatches(drawn, game.state.discardPile.at(-1)!, game.state.currentColor)
      ) {
        run(() =>
          applyAction(game, {
            type: "play",
            playerId: actor,
            cardId: drawn.id,
            sayUno: hand.length === 2,
            color:
              drawn.kind === "wild" || drawn.kind === "wild4" ? "blue" : undefined,
          }),
        );
      } else {
        run(() => applyAction(game, { type: "pass", playerId: actor }));
      }
      continue;
    }

    const playable = hand.filter((c) =>
      cardMatches(c, game.state.discardPile.at(-1)!, game.state.currentColor),
    );
    if (playable.length) {
      const c = playable[guard % playable.length]!;
      run(() =>
        applyAction(game, {
          type: "play",
          playerId: actor,
          cardId: c.id,
          sayUno: hand.length === 2,
          color: c.kind === "wild" || c.kind === "wild4" ? "green" : undefined,
        }),
      );
    } else {
      run(() => applyAction(game, { type: "draw", playerId: actor }));
    }
  }

  return samples;
}

function report(label: string, samples: number[]): void {
  const sorted = [...samples].sort((a, b) => a - b);
  const fmt = (n: number) => `${n.toFixed(4)} ms`;
  console.log(
    `${label}: n=${sorted.length} p50=${fmt(percentile(sorted, 50))} ` +
      `p95=${fmt(percentile(sorted, 95))} p99=${fmt(percentile(sorted, 99))} ` +
      `max=${fmt(sorted.at(-1) ?? 0)}`,
  );
}

console.log("Engine action benchmark (local, in-process, not production RTT)");
for (const count of [2, 4, 10]) {
  const samples: number[] = [];
  for (let seed = 1; seed <= 20; seed++) {
    samples.push(...playOut(count, seed * 17 + count, 500));
  }
  report(`${count}-player`, samples);
}
