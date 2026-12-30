# 0191 — Effects split: troubles in a right-edge column that grows upward, good effects in the row under the portrait
Status: accepted, revised in part by 0609
Date: 2026-11-30   Decided by: the user (via the coordinator, the laptop channel)
Tags: hud, ui   Tickets: FEAT.412, FEAT.419

## The user's words
> The negative effects should go UP on the list, i.e. pop up and move up aligned to the right side of the screen.
> Positive build the same line as near avatar.

(2026-11-30, after the play test of FEAT.412's duplicate display; relayed by the coordinator on the laptop channel.)

## Context
Until the play test every effect stood twice: in the row under the portrait (CharacterEffects) and in the lower-right
status line (EffectsStrip, good spells in the middle, troubles at its right end). FEAT.412 listed five ways to split
them; this is close to its option 2 (good spells low, troubles at the right), with the good ones in the portrait row
and the troubles in a column of their own.

## Decision
- **Troubles** (the place table's bad and lock sides: trouble, condition, wound, bleeding, need, lock) stand in one
  column at the right edge of the screen, right-aligned, one trouble a row: its icon at the edge, its word left of it
  where the table says the word stands (`word`). The column's foot is where the status line was, over the figures
  (OB/DB/PB); a new trouble comes in at the foot, bright, and the ones already there move up a row. One that ends leaves
  its row and those above it move down to close the gap. Where the column would reach the minimap, the oldest fold into
  a "+N" at its top.
- **Good effects** (spell, boon, and neutral states of being) stand only in the row under the portrait, as now: a
  click casts a good spell again, hover names it.
- The status line's good spells are no longer drawn; the strip keeps tracking them (the portrait row reads its state).
- The change notices stand over the column's top, right-aligned as before.
- The split is the place table's (ADR 0184): a class's `state` is `frame` (the row under the portrait) or `status`
  (the column). No view decides on its own.
- A trouble's click opens its card; troubles cast nothing.

## Why
The user's choice after playing with both places shown.

## Consequences
- Refines 0184: the place table gains the place `frame`; the classes spell, boon and being name it.
- FEAT.412's duplicate display ends; its "two places click differently" blocker goes with it (each kind has one place).
- The column takes the lower right's width share at most; long words give way to icons alone before anything folds.

## Sources
FEAT.412 (the options), FEAT.419, ADR 0184; the laptop channel, 2026-11-30 13:10.
