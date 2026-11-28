import {
  cardMatches,
  createDeck,
  hasMatchingColor,
  secureRng,
  shuffle,
  type Rng,
} from "./deck.js";
import {
  EngineError,
  type Action,
  type Card,
  type CardColor,
  type GameState,
  type PlayerState,
  type PrivateState,
  type PublicState,
} from "./types.js";

export type { Rng } from "./deck.js";
export {
  createDeck,
  shuffle,
  secureRng,
  mulberry32,
  sequenceRng,
  cardMatches,
  hasMatchingColor,
  DECK_SIZE,
} from "./deck.js";
export * from "./types.js";

const COLORS: readonly CardColor[] = ["red", "blue", "green", "yellow"];

export interface CreateGameOptions {
  rng?: Rng;
}

/** Mutable match handle. Engine methods mutate in place after validation. */
export interface Game {
  readonly state: GameState;
  readonly rng: Rng;
}

function top(state: GameState): Card {
  const card = state.discardPile[state.discardPile.length - 1];
  if (!card) throw new EngineError("illegal_play", "Empty discard pile");
  return card;
}

function findPlayer(state: GameState, playerId: string): { index: number; player: PlayerState } {
  const index = state.players.findIndex((p) => p.id === playerId);
  if (index < 0) throw new EngineError("not_your_turn", "Unknown player");
  return { index, player: state.players[index]! };
}

function requirePlaying(state: GameState): void {
  if (state.status !== "playing") {
    throw new EngineError("game_finished", "Game is finished");
  }
}

function bump(state: GameState): void {
  state.version += 1;
}

function nextIndex(state: GameState, from: number, steps = 1): number {
  const n = state.players.length;
  let idx = from;
  for (let i = 0; i < steps; i++) {
    idx = (idx + state.direction + n) % n;
  }
  return idx;
}

function advance(state: GameState, steps = 1): void {
  state.currentPlayerIndex = nextIndex(state, state.currentPlayerIndex, steps);
  state.drawnCardId = null;
}

/** Another player's successful action ends an open UNO catch window. */
function noteForeignAction(state: GameState, actorId: string): void {
  if (state.unoCatchable && state.unoCatchable.playerId !== actorId) {
    state.unoCatchable = null;
  }
}

export function replenishDrawPile(state: GameState, rng: Rng): void {
  if (state.discardPile.length <= 1) return;
  const keep = state.discardPile.pop()!;
  const rest = state.discardPile.splice(0, state.discardPile.length);
  shuffle(rest, rng);
  // Draw pile is pop()-based: push shuffled cards so the last element is drawn first.
  state.drawPile.push(...rest);
  state.discardPile.push(keep);
}

function takeFromDraw(game: Game, count: number): Card[] {
  const state = game.state;
  const out: Card[] = [];
  for (let i = 0; i < count; i++) {
    if (state.drawPile.length === 0) replenishDrawPile(state, game.rng);
    if (state.drawPile.length === 0) break;
    out.push(state.drawPile.pop()!);
  }
  return out;
}

function giveCards(game: Game, player: PlayerState, count: number): Card[] {
  const cards = takeFromDraw(game, count);
  player.hand.push(...cards);
  return cards;
}

function markWin(state: GameState, player: PlayerState): void {
  state.status = "finished";
  state.winnerId = player.id;
  state.pending = null;
  state.drawnCardId = null;
  state.unoCatchable = null;
}

function requireColor(color: CardColor | undefined): CardColor {
  if (!color || !COLORS.includes(color)) {
    throw new EngineError("invalid_color", "A valid colour is required");
  }
  return color;
}

/**
 * Create a started match.
 *
 * Initial discard rules (documented in RULES.md):
 * - Wild Draw Four is never a starter; reshuffled into the draw pile.
 * - Wild starter → player 0 must choose colour.
 * - Skip → player 0 skipped.
 * - Reverse → 2p acts as Skip; otherwise direction flips and last player starts.
 * - Draw Two → player 0 draws two and is skipped.
 */
export function createGame(playerIds: string[], options: CreateGameOptions = {}): Game {
  if (playerIds.length < 2 || playerIds.length > 10) {
    throw new EngineError("invalid_player_count", "Need 2–10 players");
  }
  if (new Set(playerIds).size !== playerIds.length) {
    throw new EngineError("duplicate_player_id", "Player IDs must be unique");
  }

  const rng = options.rng ?? secureRng();
  const deck = shuffle(createDeck(), rng);
  const players: PlayerState[] = playerIds.map((id) => ({
    id,
    hand: [],
    saidUno: false,
  }));

  for (let i = 0; i < 7; i++) {
    for (const p of players) {
      const c = deck.pop();
      if (!c) throw new EngineError("illegal_play", "Deck underrun while dealing");
      p.hand.push(c);
    }
  }

  const parked: Card[] = [];
  let starter: Card | undefined;
  while (deck.length > 0) {
    const c = deck.pop()!;
    if (c.kind === "wild4") {
      parked.push(c);
      continue;
    }
    starter = c;
    break;
  }
  if (parked.length) {
    deck.unshift(...parked);
    shuffle(deck, rng);
  }
  if (!starter) throw new EngineError("illegal_play", "No valid starter card");

  const state: GameState = {
    status: "playing",
    version: 1,
    players,
    drawPile: deck,
    discardPile: [starter],
    currentColor: starter.color ?? "red",
    direction: 1,
    currentPlayerIndex: 0,
    pending: null,
    winnerId: null,
    drawnCardId: null,
    unoCatchable: null,
  };

  const game: Game = { state, rng };

  if (starter.kind === "wild") {
    state.pending = { type: "chooseColor", playerId: players[0]!.id };
  } else if (starter.kind === "skip") {
    state.currentPlayerIndex = 1 % players.length;
  } else if (starter.kind === "reverse") {
    if (players.length === 2) {
      state.currentPlayerIndex = 1;
    } else {
      state.direction = -1;
      state.currentPlayerIndex = players.length - 1;
    }
  } else if (starter.kind === "draw2") {
    giveCards(game, players[0]!, 2);
    state.currentPlayerIndex = 1 % players.length;
  } else if (starter.color) {
    state.currentColor = starter.color;
  }

  return game;
}

export function publicView(game: Game): PublicState {
  const s = game.state;
  return {
    status: s.status,
    version: s.version,
    players: s.players.map((p) => ({
      id: p.id,
      cardCount: p.hand.length,
      saidUno: p.saidUno,
    })),
    topDiscard: top(s),
    discardCount: s.discardPile.length,
    drawCount: s.drawPile.length,
    currentColor: s.currentColor,
    direction: s.direction,
    currentPlayerId: s.players[s.currentPlayerIndex]!.id,
    pending: s.pending,
    winnerId: s.winnerId,
    drawnCardId: s.drawnCardId,
    unoCatchablePlayerId: s.unoCatchable?.playerId ?? null,
  };
}

/** Non-mutating hints for UI — authoritative validation remains in applyAction. */
export function actionHints(
  game: Game,
  playerId: string,
): {
  playableCardIds: string[];
  canDraw: boolean;
  canPass: boolean;
  canDeclareUno: boolean;
  catchUnoTargetId: string | null;
} {
  const state = game.state;
  const { index, player } = findPlayer(state, playerId);
  const catchUnoTargetId =
    state.unoCatchable && state.unoCatchable.playerId !== playerId
      ? state.unoCatchable.playerId
      : null;

  if (state.status !== "playing" || state.pending) {
    return {
      playableCardIds: [],
      canDraw: false,
      canPass: false,
      canDeclareUno: false,
      catchUnoTargetId,
    };
  }

  const isTurn = index === state.currentPlayerIndex;
  const playableCardIds: string[] = [];
  if (isTurn) {
    const topCard = top(state);
    for (const card of player.hand) {
      if (state.drawnCardId && state.drawnCardId !== card.id) continue;
      if (cardMatches(card, topCard, state.currentColor)) {
        playableCardIds.push(card.id);
      }
    }
  }

  return {
    playableCardIds,
    canDraw: isTurn && !state.drawnCardId,
    canPass: isTurn && state.drawnCardId !== null,
    canDeclareUno: player.hand.length === 1 && !player.saidUno,
    catchUnoTargetId,
  };
}

export function privateView(game: Game, playerId: string): PrivateState {
  const { player } = findPlayer(game.state, playerId);
  return {
    ...publicView(game),
    hand: player.hand.slice(),
    ...actionHints(game, playerId),
  };
}

function assertCanAct(state: GameState, playerId: string): {
  index: number;
  player: PlayerState;
} {
  requirePlaying(state);
  const found = findPlayer(state, playerId);

  if (state.pending?.type === "chooseColor") {
    if (state.pending.playerId !== playerId) {
      throw new EngineError("pending_action_required", "Waiting for colour choice");
    }
  } else if (state.pending?.type === "challengeWd4") {
    if (state.pending.playerId !== playerId) {
      throw new EngineError("pending_action_required", "Waiting for WD4 response");
    }
  } else if (found.index !== state.currentPlayerIndex) {
    throw new EngineError("not_your_turn", "Not this player's turn");
  }

  return found;
}

function applyPlayEffects(
  game: Game,
  player: PlayerState,
  card: Card,
  calledColor: CardColor | undefined,
  wasWd4Legal: boolean,
): void {
  const state = game.state;

  if (card.kind === "number") {
    state.currentColor = card.color!;
    if (player.hand.length === 0) {
      markWin(state, player);
      return;
    }
    advance(state, 1);
    return;
  }

  if (card.kind === "skip") {
    state.currentColor = card.color!;
    if (player.hand.length === 0) {
      markWin(state, player);
      return;
    }
    advance(state, 2);
    return;
  }

  if (card.kind === "reverse") {
    state.currentColor = card.color!;
    if (player.hand.length === 0) {
      markWin(state, player);
      return;
    }
    if (state.players.length === 2) {
      advance(state, 2);
    } else {
      state.direction = (state.direction === 1 ? -1 : 1) as 1 | -1;
      advance(state, 1);
    }
    return;
  }

  if (card.kind === "draw2") {
    state.currentColor = card.color!;
    if (player.hand.length === 0) {
      markWin(state, player);
      return;
    }
    advance(state, 1);
    const victim = state.players[state.currentPlayerIndex]!;
    giveCards(game, victim, 2);
    advance(state, 1);
    return;
  }

  if (card.kind === "wild") {
    if (!calledColor) {
      state.pending = { type: "chooseColor", playerId: player.id };
      return;
    }
    state.currentColor = calledColor;
    if (player.hand.length === 0) {
      markWin(state, player);
      return;
    }
    advance(state, 1);
    return;
  }

  if (card.kind === "wild4") {
    if (!calledColor) {
      state.wd4Legal = wasWd4Legal;
      state.pending = { type: "chooseColor", playerId: player.id };
      return;
    }
    state.currentColor = calledColor;
    const next = nextIndex(state, state.currentPlayerIndex, 1);
    state.pending = {
      type: "challengeWd4",
      playerId: state.players[next]!.id,
      playedBy: player.id,
      calledColor,
      wasLegal: wasWd4Legal,
    };
    state.currentPlayerIndex = next;
    state.drawnCardId = null;
    return;
  }
}

function actionPlay(
  game: Game,
  playerId: string,
  cardId: string,
  sayUno: boolean,
  color?: CardColor,
): void {
  const state = game.state;
  if (state.pending) {
    throw new EngineError("pending_action_required", "Resolve the pending action first");
  }

  const { index, player } = assertCanAct(state, playerId);
  if (index !== state.currentPlayerIndex) {
    throw new EngineError("not_your_turn", "Not this player's turn");
  }

  if (state.drawnCardId && state.drawnCardId !== cardId) {
    throw new EngineError(
      "must_play_drawn_card_or_pass",
      "Only the drawn card may be played, or pass",
    );
  }

  const handIndex = player.hand.findIndex((c) => c.id === cardId);
  if (handIndex < 0) {
    throw new EngineError("card_not_in_hand", "Card not in hand");
  }

  const card = player.hand[handIndex]!;
  if (!cardMatches(card, top(state), state.currentColor)) {
    throw new EngineError("illegal_play", "Card does not match");
  }

  let called: CardColor | undefined;
  if (card.kind === "wild" || card.kind === "wild4") {
    if (color !== undefined) called = requireColor(color);
  } else if (color !== undefined) {
    throw new EngineError("invalid_color", "Colour only applies to wild cards");
  }

  const wasWd4Legal =
    card.kind === "wild4" ? !hasMatchingColor(player.hand.filter((c) => c.id !== cardId), state.currentColor) : true;

  // Validate-only complete — mutate
  noteForeignAction(state, playerId);
  player.hand.splice(handIndex, 1);
  state.discardPile.push(card);
  state.drawnCardId = null;

  if (player.hand.length === 1) {
    player.saidUno = sayUno;
    state.unoCatchable = sayUno ? null : { playerId };
  } else if (player.hand.length === 0) {
    player.saidUno = true;
    state.unoCatchable = null;
  } else {
    player.saidUno = false;
  }

  applyPlayEffects(game, player, card, called, wasWd4Legal);
  bump(state);
}

function actionDraw(game: Game, playerId: string): void {
  const state = game.state;
  if (state.pending) {
    throw new EngineError("pending_action_required", "Resolve the pending action first");
  }
  const { index, player } = assertCanAct(state, playerId);
  if (index !== state.currentPlayerIndex) {
    throw new EngineError("not_your_turn", "Not this player's turn");
  }
  if (state.drawnCardId) {
    throw new EngineError("must_pass_or_play_drawn", "Already drew this turn");
  }

  noteForeignAction(state, playerId);
  const [card] = giveCards(game, player, 1);
  if (!card) {
    // No cards available anywhere — pass turn.
    advance(state, 1);
    bump(state);
    return;
  }
  state.drawnCardId = card.id;
  bump(state);
}

function actionPass(game: Game, playerId: string): void {
  const state = game.state;
  if (state.pending) {
    throw new EngineError("pending_action_required", "Resolve the pending action first");
  }
  const { index } = assertCanAct(state, playerId);
  if (index !== state.currentPlayerIndex) {
    throw new EngineError("not_your_turn", "Not this player's turn");
  }
  if (!state.drawnCardId) {
    throw new EngineError("cannot_pass", "Pass is only allowed after drawing");
  }

  noteForeignAction(state, playerId);
  advance(state, 1);
  bump(state);
}

function actionChooseColor(game: Game, playerId: string, color: CardColor): void {
  const state = game.state;
  requirePlaying(state);
  const pending = state.pending;
  if (!pending || pending.type !== "chooseColor") {
    throw new EngineError("no_pending_action", "No colour selection pending");
  }
  if (pending.playerId !== playerId) {
    throw new EngineError("not_your_turn", "Only the pending player may choose");
  }

  const chosen = requireColor(color);
  const { player } = findPlayer(state, playerId);
  const played = top(state);
  state.pending = null;
  state.currentColor = chosen;
  noteForeignAction(state, playerId);

  if (played.kind === "wild4") {
    const next = nextIndex(state, state.currentPlayerIndex, 1);
    // wasLegal: evaluate against hand without the WD4 (already discarded).
    // At chooseColor time the WD4 is on discard; legality should have been stored.
    // For starter wild path, kind is wild not wild4.
    // When play deferred colour, recompute from current hand + called colour rule:
    // Use whether hand (current) has matching colour of the colour BEFORE wild —
    // stored on pending is cleaner. Re-check using previous colour is lost.
    // Fix: store wasLegal on chooseColor path by recomputing from... we need prior.
    // Simplest correct approach: when playing WD4 without color, stash wasLegal in a
    // temporary field. Add optional state.wd4LegalCache.
    const wasLegal = state.wd4Legal ?? true;
    state.wd4Legal = undefined;
    state.pending = {
      type: "challengeWd4",
      playerId: state.players[next]!.id,
      playedBy: playerId,
      calledColor: chosen,
      wasLegal,
    };
    state.currentPlayerIndex = next;
    state.drawnCardId = null;
    bump(state);
    return;
  }

  // Normal wild
  if (player.hand.length === 0) {
    markWin(state, player);
    bump(state);
    return;
  }
  // Starter wild: player 0 still to play after choosing.
  if (state.discardPile.length === 1 && played.kind === "wild") {
    // Initial wild: chooser is player 0 and then they play first.
    state.currentPlayerIndex = findPlayer(state, playerId).index;
    state.drawnCardId = null;
    bump(state);
    return;
  }

  advance(state, 1);
  bump(state);
}

function actionChallengeWd4(
  game: Game,
  playerId: string,
  challenge: boolean,
): void {
  const state = game.state;
  requirePlaying(state);
  const pending = state.pending;
  if (!pending || pending.type !== "challengeWd4") {
    throw new EngineError("challenge_invalid", "No WD4 challenge pending");
  }
  if (pending.playerId !== playerId) {
    throw new EngineError("not_your_turn", "Only the challenged player may respond");
  }

  const challenged = findPlayer(state, playerId).player;
  const playedBy = findPlayer(state, pending.playedBy).player;
  state.pending = null;
  noteForeignAction(state, playerId);

  if (!challenge) {
    giveCards(game, challenged, 4);
    // Challenged player skips; turn passes to the next after them.
    state.currentPlayerIndex = findPlayer(state, playerId).index;
    advance(state, 1);
  } else if (pending.wasLegal) {
    // Challenge fails → challenger draws 6 and is skipped.
    giveCards(game, challenged, 6);
    state.currentPlayerIndex = findPlayer(state, playerId).index;
    advance(state, 1);
  } else {
    // Challenge succeeds → WD4 player draws 4; challenger plays next.
    giveCards(game, playedBy, 4);
    state.currentPlayerIndex = findPlayer(state, playerId).index;
    state.drawnCardId = null;
  }

  // If WD4 emptied the playedBy hand, win only after challenge resolved illegally
  // in their favour — if they still have 0 and challenge failed/accepted path
  // already moved turn. If challenge succeeded they drew 4 so not empty.
  if (playedBy.hand.length === 0 && state.status === "playing") {
    markWin(state, playedBy);
  }

  bump(state);
}

function actionDeclareUno(game: Game, playerId: string): void {
  const state = game.state;
  requirePlaying(state);
  const { player } = findPlayer(state, playerId);
  if (player.hand.length !== 1) {
    throw new EngineError("uno_not_applicable", "UNO only applies with one card");
  }
  if (player.saidUno) {
    throw new EngineError("uno_already_said", "UNO already declared");
  }
  player.saidUno = true;
  if (state.unoCatchable?.playerId === playerId) {
    state.unoCatchable = null;
  }
  bump(state);
}

function actionCatchUno(game: Game, playerId: string, targetId: string): void {
  const state = game.state;
  requirePlaying(state);
  findPlayer(state, playerId);
  const target = findPlayer(state, targetId).player;

  if (!state.unoCatchable || state.unoCatchable.playerId !== targetId) {
    throw new EngineError("uno_catch_invalid", "Target is not catchable for UNO");
  }
  if (playerId === targetId) {
    throw new EngineError("uno_catch_invalid", "Cannot catch yourself");
  }
  if (target.hand.length !== 1 || target.saidUno) {
    throw new EngineError("uno_catch_invalid", "Invalid UNO catch");
  }

  giveCards(game, target, 2);
  target.saidUno = false;
  state.unoCatchable = null;
  bump(state);
}

/**
 * Apply an action. On failure throws EngineError and leaves state unchanged
 * (mutations happen only after validation for each action).
 */
export function applyAction(game: Game, action: Action): PublicState {
  const versionBefore = game.state.version;
  try {
    switch (action.type) {
      case "play":
        actionPlay(game, action.playerId, action.cardId, action.sayUno === true, action.color);
        break;
      case "draw":
        actionDraw(game, action.playerId);
        break;
      case "pass":
        actionPass(game, action.playerId);
        break;
      case "chooseColor":
        actionChooseColor(game, action.playerId, action.color);
        break;
      case "declareUno":
        actionDeclareUno(game, action.playerId);
        break;
      case "catchUno":
        actionCatchUno(game, action.playerId, action.targetId);
        break;
      case "challengeWd4":
        actionChallengeWd4(game, action.playerId, action.challenge);
        break;
      default:
        throw new EngineError("unknown_action", "Unknown action");
    }
  } catch (err) {
    if (game.state.version !== versionBefore) {
      // Should not happen — defensive.
      throw err;
    }
    throw err;
  }
  return publicView(game);
}
