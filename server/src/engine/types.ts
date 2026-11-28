export type CardColor = "red" | "blue" | "green" | "yellow";

export type CardKind =
  | "number"
  | "skip"
  | "reverse"
  | "draw2"
  | "wild"
  | "wild4";

export interface Card {
  readonly id: string;
  readonly color: CardColor | null;
  readonly kind: CardKind;
  /** 0–9 for number cards; otherwise undefined */
  readonly value?: number;
}

export type GameStatus = "playing" | "finished";

export type Direction = 1 | -1;

export type Pending =
  | { type: "chooseColor"; playerId: string }
  | {
      type: "challengeWd4";
      /** Player who may challenge or accept */
      playerId: string;
      playedBy: string;
      /** Colour chosen with the Wild Draw Four */
      calledColor: CardColor;
      /** Whether the WD4 play was legal (held no matching colour card) */
      wasLegal: boolean;
    };

export interface PlayerState {
  id: string;
  hand: Card[];
  /** True if player declared UNO when required */
  saidUno: boolean;
}

export interface GameState {
  status: GameStatus;
  version: number;
  players: PlayerState[];
  drawPile: Card[];
  discardPile: Card[];
  currentColor: CardColor;
  direction: Direction;
  currentPlayerIndex: number;
  pending: Pending | null;
  winnerId: string | null;
  /**
   * After a draw, the player may play this exact card or pass.
   * Cleared on play/pass/turn change.
   */
  drawnCardId: string | null;
  /**
   * Player who went to 1 card without saying UNO.
   * Catchable until another player successfully acts.
   */
  unoCatchable: { playerId: string } | null;
  /**
   * Internal: WD4 legality while the player chooses a colour after playing WD4.
   * Not exposed in public/private views.
   */
  wd4Legal?: boolean;
}

export type EngineErrorCode =
  | "invalid_player_count"
  | "duplicate_player_id"
  | "game_finished"
  | "not_your_turn"
  | "pending_action_required"
  | "no_pending_action"
  | "card_not_in_hand"
  | "illegal_play"
  | "must_play_drawn_card_or_pass"
  | "must_pass_or_play_drawn"
  | "cannot_pass"
  | "color_required"
  | "invalid_color"
  | "uno_not_applicable"
  | "uno_already_said"
  | "uno_catch_invalid"
  | "challenge_invalid"
  | "unknown_action";

export class EngineError extends Error {
  readonly code: EngineErrorCode;

  constructor(code: EngineErrorCode, message: string) {
    super(message);
    this.name = "EngineError";
    this.code = code;
  }
}

export type Action =
  | { type: "play"; playerId: string; cardId: string; sayUno?: boolean; color?: CardColor }
  | { type: "draw"; playerId: string }
  | { type: "pass"; playerId: string }
  | { type: "chooseColor"; playerId: string; color: CardColor }
  | { type: "declareUno"; playerId: string }
  | { type: "catchUno"; playerId: string; targetId: string }
  | { type: "challengeWd4"; playerId: string; challenge: boolean };

/** Public view — no private hands, no draw order */
export interface PublicState {
  status: GameStatus;
  version: number;
  players: Array<{ id: string; cardCount: number; saidUno: boolean }>;
  topDiscard: Card;
  discardCount: number;
  drawCount: number;
  currentColor: CardColor;
  direction: Direction;
  currentPlayerId: string;
  pending: Pending | null;
  winnerId: string | null;
  drawnCardId: string | null;
  unoCatchablePlayerId: string | null;
}

/** Private view for one player */
export interface PrivateState extends PublicState {
  hand: Card[];
  /** Server-computed playable card IDs for this player (hints only). */
  playableCardIds: string[];
  canDraw: boolean;
  canPass: boolean;
  canDeclareUno: boolean;
  catchUnoTargetId: string | null;
}
