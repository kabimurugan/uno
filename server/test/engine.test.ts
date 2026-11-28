import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
  applyAction,
  cardMatches,
  createGame,
  DECK_SIZE,
  EngineError,
  mulberry32,
  privateView,
  publicView,
  replenishDrawPile,
} from "../src/engine/index.js";
import {
  card,
  expectError,
  game2,
  gameN,
  setTable,
  totalCards,
} from "./helpers.js";

describe("createGame", () => {
  for (const n of [2, 3, 4, 6, 10]) {
    it(`initializes ${n} players with 7 cards each and conserves the deck`, () => {
      const game = gameN(n, n * 11);
      assert.equal(game.state.status, "playing");
      assert.equal(game.state.players.length, n);
      for (const p of game.state.players) assert.equal(p.hand.length, 7);
      assert.equal(totalCards(game), DECK_SIZE);
      assert.equal(game.state.discardPile.length, 1);
      assert.notEqual(game.state.discardPile[0]!.kind, "wild4");
      assert.equal(game.state.version, 1);
    });
  }

  it("rejects invalid player counts and duplicate IDs", () => {
    expectError(() => createGame(["a"]), "invalid_player_count");
    expectError(
      () => createGame(Array.from({ length: 11 }, (_, i) => `p${i}`)),
      "invalid_player_count",
    );
    expectError(() => createGame(["a", "a"]), "duplicate_player_id");
  });
});

describe("matching and basic play", () => {
  it("allows colour, number and action matches; rejects illegal plays", () => {
    const game = game2(2);
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 5),
      hands: [
        [
          card("r5", "number", "red", 7),
          card("b5", "number", "blue", 5),
          card("yskip", "skip", "yellow"),
          card("g9", "number", "green", 9),
        ],
        [card("x", "number", "blue", 1)],
      ],
      drawPile: [card("d1", "number", "green", 2)],
    });

    assert.equal(
      cardMatches(card("r5", "number", "red", 7), game.state.discardPile[0]!, "red"),
      true,
    );
    applyAction(game, { type: "play", playerId: "p0", cardId: "r5" });
    assert.equal(game.state.currentColor, "red");
    assert.equal(game.state.currentPlayerIndex, 1);
    assert.equal(game.state.version, 2);

    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 5),
      turn: 0,
      hands: [[card("g9", "number", "green", 9)], [card("x", "number", "blue", 1)]],
    });
    const v = game.state.version;
    expectError(
      () => applyAction(game, { type: "play", playerId: "p0", cardId: "g9" }),
      "illegal_play",
    );
    assert.equal(game.state.version, v);
  });

  it("rejects out-of-turn and finished-game actions without bumping version", () => {
    const game = game2(3);
    setTable(game, {
      color: "blue",
      top: card("t", "number", "blue", 1),
      hands: [[card("b2", "number", "blue", 2)], [card("b3", "number", "blue", 3)]],
    });
    const v = game.state.version;
    expectError(
      () => applyAction(game, { type: "play", playerId: "p1", cardId: "b3" }),
      "not_your_turn",
    );
    assert.equal(game.state.version, v);

    game.state.status = "finished";
    game.state.winnerId = "p0";
    expectError(
      () => applyAction(game, { type: "draw", playerId: "p0" }),
      "game_finished",
    );
    assert.equal(game.state.version, v);
  });
});

describe("special cards", () => {
  it("Skip advances over the next player", () => {
    const game = gameN(3, 4);
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 1),
      hands: [
        [card("s", "skip", "red"), card("keep", "number", "blue", 9)],
        [card("a", "number", "blue", 1)],
        [card("b", "number", "green", 1)],
      ],
    });
    applyAction(game, { type: "play", playerId: "p0", cardId: "s" });
    assert.equal(game.state.currentPlayerIndex, 2);
  });

  it("two-player Reverse acts like Skip", () => {
    const game = game2(5);
    setTable(game, {
      color: "yellow",
      top: card("t", "number", "yellow", 2),
      hands: [
        [card("r", "reverse", "yellow"), card("keep", "number", "blue", 9)],
        [card("a", "number", "blue", 2)],
      ],
    });
    applyAction(game, { type: "play", playerId: "p0", cardId: "r" });
    assert.equal(game.state.currentPlayerIndex, 0);
  });

  it("Draw Two deals two cards and skips; no stacking", () => {
    const game = game2(6);
    setTable(game, {
      color: "green",
      top: card("t", "number", "green", 3),
      hands: [
        [card("d2", "draw2", "green"), card("keep", "number", "blue", 9)],
        [card("x", "number", "red", 3)],
      ],
      drawPile: [
        card("a", "number", "blue", 1),
        card("b", "number", "blue", 2),
        card("c", "number", "blue", 3),
      ],
    });
    applyAction(game, { type: "play", playerId: "p0", cardId: "d2" });
    assert.equal(game.state.players[1]!.hand.length, 3);
    assert.equal(game.state.currentPlayerIndex, 0);
  });

  it("Wild requires colour and then advances", () => {
    const game = game2(7);
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 4),
      hands: [
        [card("w", "wild"), card("keep", "number", "blue", 9)],
        [card("x", "number", "blue", 4)],
      ],
    });
    applyAction(game, {
      type: "play",
      playerId: "p0",
      cardId: "w",
      color: "blue",
    });
    assert.equal(game.state.currentColor, "blue");
    assert.equal(game.state.currentPlayerIndex, 1);
  });
});

describe("Wild Draw Four challenge", () => {
  it("accept draws 4; failed challenge draws 6; success penalises WD4 player", () => {
    const game = game2(8);
    // Legal WD4: p0 has no red
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 1),
      hands: [
        [card("w4", "wild4"), card("g1", "number", "green", 1)],
        [card("b1", "number", "blue", 1)],
      ],
      drawPile: Array.from({ length: 8 }, (_, i) =>
        card(`d${i}`, "number", "yellow", (i % 9) + 1),
      ),
    });
    applyAction(game, {
      type: "play",
      playerId: "p0",
      cardId: "w4",
      color: "blue",
    });
    assert.equal(game.state.pending?.type, "challengeWd4");
    assert.equal(
      (game.state.pending as { wasLegal: boolean }).wasLegal,
      true,
    );

    applyAction(game, {
      type: "challengeWd4",
      playerId: "p1",
      challenge: false,
    });
    assert.equal(game.state.players[1]!.hand.length, 5);
    assert.equal(game.state.pending, null);

    // Legal WD4 + failed challenge → challenger draws 6
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 1),
      hands: [
        [card("w4c", "wild4"), card("g2", "number", "green", 2)],
        [card("b9", "number", "blue", 9)],
      ],
      drawPile: Array.from({ length: 8 }, (_, i) =>
        card(`f${i}`, "number", "yellow", (i % 9) + 1),
      ),
    });
    applyAction(game, {
      type: "play",
      playerId: "p0",
      cardId: "w4c",
      color: "yellow",
    });
    applyAction(game, {
      type: "challengeWd4",
      playerId: "p1",
      challenge: true,
    });
    assert.equal(game.state.players[1]!.hand.length, 7); // 1 + 6
    assert.equal(game.state.players[0]!.hand.length, 1);

    // Illegal WD4
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 2),
      hands: [
        [card("w4b", "wild4"), card("r9", "number", "red", 9)],
        [card("b2", "number", "blue", 2)],
      ],
      drawPile: Array.from({ length: 8 }, (_, i) =>
        card(`e${i}`, "number", "yellow", (i % 9) + 1),
      ),
    });
    applyAction(game, {
      type: "play",
      playerId: "p0",
      cardId: "w4b",
      color: "green",
    });
    assert.equal((game.state.pending as { wasLegal: boolean }).wasLegal, false);
    applyAction(game, {
      type: "challengeWd4",
      playerId: "p1",
      challenge: true,
    });
    assert.equal(game.state.players[0]!.hand.length, 1 + 4); // r9 + 4
    assert.equal(game.state.currentPlayerIndex, 1);
  });
});

describe("draw and pass", () => {
  it("allows playing only the drawn card, then pass otherwise", () => {
    const game = game2(9);
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 5),
      hands: [[card("keep", "number", "green", 9)], [card("x", "number", "blue", 5)]],
      drawPile: [card("drawn", "number", "red", 2)],
    });
    applyAction(game, { type: "draw", playerId: "p0" });
    assert.equal(game.state.drawnCardId, "drawn");
    const v = game.state.version;
    expectError(
      () => applyAction(game, { type: "play", playerId: "p0", cardId: "keep" }),
      "must_play_drawn_card_or_pass",
    );
    assert.equal(game.state.version, v);

    applyAction(game, { type: "play", playerId: "p0", cardId: "drawn" });
    assert.equal(game.state.currentPlayerIndex, 1);

    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 5),
      hands: [[card("keep", "number", "green", 9)], [card("x", "number", "blue", 5)]],
      drawPile: [card("nope", "number", "blue", 8)],
    });
    applyAction(game, { type: "draw", playerId: "p0" });
    applyAction(game, { type: "pass", playerId: "p0" });
    assert.equal(game.state.currentPlayerIndex, 1);
    expectError(() => applyAction(game, { type: "pass", playerId: "p1" }), "cannot_pass");
  });
});

describe("UNO", () => {
  it("sayUno prevents catch; missed UNO can be caught once within the window", () => {
    const game = game2(10);
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 1),
      hands: [
        [card("a", "number", "red", 2), card("b", "number", "red", 3)],
        [card("c", "number", "blue", 1)],
      ],
      drawPile: [card("d1", "number", "green", 1), card("d2", "number", "green", 2)],
    });
    applyAction(game, {
      type: "play",
      playerId: "p0",
      cardId: "a",
      sayUno: true,
    });
    assert.equal(game.state.unoCatchable, null);
    assert.equal(game.state.players[0]!.saidUno, true);

    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 1),
      hands: [
        [card("a", "number", "red", 2), card("b", "number", "red", 3)],
        [card("c", "number", "blue", 1)],
      ],
      drawPile: [card("d1", "number", "green", 1), card("d2", "number", "green", 2)],
    });
    applyAction(game, { type: "play", playerId: "p0", cardId: "a" });
    assert.equal(game.state.unoCatchable?.playerId, "p0");
    applyAction(game, { type: "catchUno", playerId: "p1", targetId: "p0" });
    assert.equal(game.state.players[0]!.hand.length, 3);
    assert.equal(game.state.unoCatchable, null);

    const v = game.state.version;
    expectError(
      () => applyAction(game, { type: "catchUno", playerId: "p1", targetId: "p0" }),
      "uno_catch_invalid",
    );
    assert.equal(game.state.version, v);
  });

  it("foreign action clears the UNO catch window without penalty", () => {
    const game = game2(11);
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 1),
      hands: [
        [card("a", "number", "red", 2), card("b", "number", "red", 3)],
        [card("c", "number", "red", 4)],
      ],
    });
    applyAction(game, { type: "play", playerId: "p0", cardId: "a" });
    assert.ok(game.state.unoCatchable);
    applyAction(game, { type: "play", playerId: "p1", cardId: "c" });
    assert.equal(game.state.unoCatchable, null);
    assert.equal(game.state.players[0]!.hand.length, 1);
  });
});

describe("replenish and winner", () => {
  it("replenishes draw pile from discard without losing the top card", () => {
    const game = game2(12);
    setTable(game, {
      color: "blue",
      top: card("top", "number", "blue", 1),
      hands: [[], []],
      drawPile: [],
    });
    game.state.discardPile = [
      card("a", "number", "red", 1),
      card("b", "number", "green", 2),
      card("top", "number", "blue", 1),
    ];
    replenishDrawPile(game.state, mulberry32(99));
    assert.equal(game.state.discardPile.length, 1);
    assert.equal(game.state.discardPile[0]!.id, "top");
    assert.equal(game.state.drawPile.length, 2);
    assert.equal(game.state.currentColor, "blue");
  });

  it("detects a winner and blocks further play", () => {
    const game = game2(13);
    setTable(game, {
      color: "red",
      top: card("t", "number", "red", 7),
      hands: [[card("last", "number", "red", 7)], [card("x", "number", "blue", 1)]],
    });
    applyAction(game, { type: "play", playerId: "p0", cardId: "last" });
    assert.equal(game.state.status, "finished");
    assert.equal(game.state.winnerId, "p0");
    expectError(
      () => applyAction(game, { type: "draw", playerId: "p1" }),
      "game_finished",
    );
  });
});

describe("privacy and projections", () => {
  it("never exposes opponent hands or draw order in views", () => {
    const game = game2(14);
    const pub = publicView(game);
    assert.equal("hand" in pub, false);
    assert.ok(Array.isArray(pub.players));
    for (const p of pub.players) {
      assert.equal(typeof p.cardCount, "number");
      assert.equal("hand" in p, false);
    }

    const priv = privateView(game, "p0");
    assert.equal(priv.hand.length, 7);
    const other = game.state.players[1]!.hand.map((c) => c.id);
    for (const id of other) {
      assert.equal(priv.hand.some((c) => c.id === id), false);
    }
  });
});

describe("randomized legal-action invariants", () => {
  it("conserves cards and never exposes private hands across random plays", () => {
    for (const seed of [1, 2, 3, 5, 8, 13, 21]) {
      const game = createGame(["a", "b", "c", "d"], { rng: mulberry32(seed) });
      let guard = 0;
      while (game.state.status === "playing" && guard++ < 400) {
        assert.equal(totalCards(game), DECK_SIZE);
        const pub = publicView(game);
        assert.equal(pub.version, game.state.version);
        const actor = pub.currentPlayerId;
        const hand = privateView(game, actor).hand;

        if (game.state.pending?.type === "chooseColor") {
          applyAction(game, {
            type: "chooseColor",
            playerId: actor,
            color: "red",
          });
          continue;
        }
        if (game.state.pending?.type === "challengeWd4") {
          applyAction(game, {
            type: "challengeWd4",
            playerId: game.state.pending.playerId,
            challenge: false,
          });
          continue;
        }

        if (game.state.drawnCardId) {
          const drawn = hand.find((c) => c.id === game.state.drawnCardId);
          if (
            drawn &&
            cardMatches(drawn, game.state.discardPile.at(-1)!, game.state.currentColor)
          ) {
            applyAction(game, {
              type: "play",
              playerId: actor,
              cardId: drawn.id,
              sayUno: hand.length === 2,
              color:
                drawn.kind === "wild" || drawn.kind === "wild4" ? "blue" : undefined,
            });
          } else {
            applyAction(game, { type: "pass", playerId: actor });
          }
          continue;
        }

        const playable = hand.filter((c) =>
          cardMatches(c, game.state.discardPile.at(-1)!, game.state.currentColor),
        );
        if (playable.length) {
          const c = playable[0]!;
          applyAction(game, {
            type: "play",
            playerId: actor,
            cardId: c.id,
            sayUno: hand.length === 2,
            color: c.kind === "wild" || c.kind === "wild4" ? "green" : undefined,
          });
        } else {
          applyAction(game, { type: "draw", playerId: actor });
        }
      }
      assert.equal(totalCards(game), DECK_SIZE);
    }
  });
});

describe("EngineError typing", () => {
  it("surfaces typed codes", () => {
    try {
      createGame(["only"]);
      assert.fail("expected throw");
    } catch (e) {
      assert.ok(e instanceof EngineError);
      assert.equal(e.code, "invalid_player_count");
    }
  });
});
