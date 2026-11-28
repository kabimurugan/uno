import { randomInt } from "node:crypto";

import type { Card, CardColor, CardKind } from "./types.js";

const COLORS: readonly CardColor[] = ["red", "blue", "green", "yellow"];

export type Rng = () => number;

/** Cryptographically strong [0, 1) for production. */
export function secureRng(): Rng {
  return () => randomInt(0, 0x1_0000_0000) / 0x1_0000_0000;
}

/** Deterministic RNG for tests from a seed sequence or constant stepper. */
export function sequenceRng(values: number[]): Rng {
  let i = 0;
  return () => {
    if (i >= values.length) {
      throw new Error("RNG sequence exhausted");
    }
    const v = values[i++]!;
    if (v < 0 || v >= 1) throw new Error("RNG values must be in [0, 1)");
    return v;
  };
}

export function mulberry32(seed: number): Rng {
  let t = seed >>> 0;
  return () => {
    t = (t + 0x6d2b79f5) >>> 0;
    let r = Math.imul(t ^ (t >>> 15), 1 | t);
    r ^= r + Math.imul(r ^ (r >>> 7), 61 | r);
    return ((r ^ (r >>> 14)) >>> 0) / 4294967296;
  };
}

/** Classic 108-card deck with unique IDs. */
export function createDeck(): Card[] {
  const cards: Card[] = [];
  let n = 0;
  const id = (kind: string) => `${kind}-${n++}`;

  for (const color of COLORS) {
    cards.push({ id: id(`${color}-0`), color, kind: "number", value: 0 });

    for (let value = 1; value <= 9; value++) {
      cards.push({ id: id(`${color}-${value}a`), color, kind: "number", value });
      cards.push({ id: id(`${color}-${value}b`), color, kind: "number", value });
    }

    for (const kind of ["skip", "reverse", "draw2"] as const) {
      cards.push({ id: id(`${color}-${kind}a`), color, kind });
      cards.push({ id: id(`${color}-${kind}b`), color, kind });
    }
  }

  for (let i = 0; i < 4; i++) {
    cards.push({ id: id(`wild-${i}`), color: null, kind: "wild" });
    cards.push({ id: id(`wild4-${i}`), color: null, kind: "wild4" });
  }

  return cards;
}

/** In-place Fisher–Yates using rng() ∈ [0, 1). */
export function shuffle<T>(items: T[], rng: Rng): T[] {
  for (let i = items.length - 1; i > 0; i--) {
    const j = Math.floor(rng() * (i + 1));
    const tmp = items[i]!;
    items[i] = items[j]!;
    items[j] = tmp;
  }
  return items;
}

export function isWild(kind: CardKind): boolean {
  return kind === "wild" || kind === "wild4";
}

export function cardMatches(
  card: Card,
  top: Card,
  currentColor: CardColor,
): boolean {
  if (isWild(card.kind)) return true;
  if (card.color === currentColor) return true;
  if (card.kind === "number" && top.kind === "number" && card.value === top.value) {
    return true;
  }
  if (card.kind !== "number" && card.kind === top.kind && !isWild(top.kind)) {
    return true;
  }
  return false;
}

/** True if hand contains any non-wild card of the given colour. */
export function hasMatchingColor(hand: Card[], color: CardColor): boolean {
  return hand.some((c) => c.color === color);
}

export const DECK_SIZE = 108;
