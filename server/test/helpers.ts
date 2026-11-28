import {
  createGame,
  type Card,
  type CardColor,
  type Game,
  mulberry32,
} from "../src/engine/index.js";

export function game2(seed = 1): Game {
  return createGame(["p0", "p1"], { rng: mulberry32(seed) });
}

export function gameN(n: number, seed = 1): Game {
  const ids = Array.from({ length: n }, (_, i) => `p${i}`);
  return createGame(ids, { rng: mulberry32(seed) });
}

export function totalCards(game: Game): number {
  const s = game.state;
  return (
    s.drawPile.length +
    s.discardPile.length +
    s.players.reduce((n, p) => n + p.hand.length, 0)
  );
}

export function card(
  id: string,
  kind: Card["kind"],
  color: CardColor | null = null,
  value?: number,
): Card {
  return { id, kind, color, value };
}

/** Reset to a controlled mid-game position (playing, no pending). */
export function setTable(
  game: Game,
  opts: {
    hands: Card[][];
    top: Card;
    color: CardColor;
    turn?: number;
    drawPile?: Card[];
    direction?: 1 | -1;
  },
): void {
  const s = game.state;
  s.status = "playing";
  s.winnerId = null;
  s.pending = null;
  s.drawnCardId = null;
  s.unoCatchable = null;
  s.wd4Legal = undefined;
  s.direction = opts.direction ?? 1;
  s.currentPlayerIndex = opts.turn ?? 0;
  s.currentColor = opts.color;
  s.discardPile = [opts.top];
  s.drawPile = opts.drawPile ?? [];
  for (let i = 0; i < s.players.length; i++) {
    s.players[i]!.hand = opts.hands[i] ? [...opts.hands[i]!] : [];
    s.players[i]!.saidUno = false;
  }
}

export function expectError(fn: () => void, code: string): void {
  try {
    fn();
    throw new Error(`Expected EngineError ${code}`);
  } catch (e) {
    const err = e as { code?: string };
    if (err.code !== code) throw e;
  }
}
