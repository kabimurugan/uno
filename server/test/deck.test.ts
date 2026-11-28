import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
  createDeck,
  DECK_SIZE,
  mulberry32,
  shuffle,
} from "../src/engine/index.js";

describe("deck", () => {
  it("has exactly 108 unique cards with classic composition", () => {
    const deck = createDeck();
    assert.equal(deck.length, DECK_SIZE);
    const ids = new Set(deck.map((c) => c.id));
    assert.equal(ids.size, DECK_SIZE);

    const colors = ["red", "blue", "green", "yellow"] as const;
    for (const color of colors) {
      assert.equal(
        deck.filter((c) => c.color === color && c.kind === "number" && c.value === 0)
          .length,
        1,
      );
      for (let v = 1; v <= 9; v++) {
        assert.equal(
          deck.filter((c) => c.color === color && c.kind === "number" && c.value === v)
            .length,
          2,
        );
      }
      for (const kind of ["skip", "reverse", "draw2"] as const) {
        assert.equal(deck.filter((c) => c.color === color && c.kind === kind).length, 2);
      }
    }
    assert.equal(deck.filter((c) => c.kind === "wild").length, 4);
    assert.equal(deck.filter((c) => c.kind === "wild4").length, 4);
  });

  it("Fisher-Yates conserves cards and changes order for a given seed", () => {
    const a = createDeck();
    const b = createDeck();
    shuffle(a, mulberry32(42));
    shuffle(b, mulberry32(42));
    assert.deepEqual(
      a.map((c) => c.id),
      b.map((c) => c.id),
    );

    const c = createDeck();
    shuffle(c, mulberry32(7));
    assert.equal(c.length, DECK_SIZE);
    assert.equal(new Set(c.map((x) => x.id)).size, DECK_SIZE);
    assert.notDeepEqual(
      c.map((x) => x.id),
      createDeck().map((x) => x.id),
    );
  });
});
