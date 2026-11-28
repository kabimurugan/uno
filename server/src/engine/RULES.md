# Engine rule decisions (classic UNO baseline)

These decisions are fixed for Phase 3. Ask before changing gameplay behaviour.

## Initial discard

1. Flip cards until a non–Wild Draw Four appears. Any flipped WD4 is shuffled back into the draw pile.
2. **Number** — that colour is active; player 0 acts first.
3. **Skip** — player 0 is skipped; player 1 acts.
4. **Reverse** — with 2 players, treated as Skip (player 1 acts). With 3+ players, direction becomes counterclockwise and the last player acts first.
5. **Draw Two** — player 0 draws two cards and is skipped; player 1 acts.
6. **Wild** — player 0 must choose a colour, then player 0 acts first.
7. **Wild Draw Four** — never used as the starter.

## Matching

A card is playable if it is wild/WD4, matches the active colour, matches the top card’s number, or matches the top card’s action type (Skip/Reverse/Draw Two).

## Draw / pass

- On your turn (no pending action), you may play a legal card or draw one card.
- After drawing, you may play **only** that drawn card if legal, or pass.
- Pass is illegal unless you have just drawn.

## Draw Two / WD4 stacking

Stacking is **not** allowed. The next player draws the penalty (or resolves a WD4 challenge) and does not play a Draw Two/WD4 in response.

## Wild Draw Four

- Playing WD4 is **legal** only if the player has no non-wild card of the active colour.
- After colour is chosen, the next player must challenge or accept.
- **Accept** — that player draws 4 and is skipped.
- **Challenge success** (play was illegal) — WD4 player draws 4; challenger acts next.
- **Challenge failure** (play was legal) — challenger draws 6 and is skipped.
- Winner checks for a WD4 that emptied a hand happen **after** the challenge resolves.

## UNO

- Declare with `sayUno: true` on the play that leaves one card, or via `declareUno` while holding one card.
- If a player reaches one card without a declaration, they are catchable until **another** player successfully completes an action.
- A successful catch deals **two** cards to the target and clears the window.
- Self-catch is illegal. Duplicate catches are illegal once cleared.

## Deck replenishment

When the draw pile is empty, the top discard stays; the remaining discard cards are shuffled into the draw pile. Active colour is unchanged. If still empty, draws yield fewer cards than requested.

## Two-player Reverse

Reverse acts like Skip (opponent is skipped; the same player acts again after the effect).
