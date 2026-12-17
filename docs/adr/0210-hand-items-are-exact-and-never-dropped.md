# 0210 — Hand items are exact and never dropped; wall lights and banners by a wall-bay rule
Status: accepted
Date: 2026-12-01   Decided by: the user
Tags: props, hand   Tickets: FEAT.285

## The user's words
> Sounds like to me, that we need an exact hand placed items. Exact place, exact model, exact type, color, scale etc. Hand placed without variants to remove, hide etc.

On the three open points of the props review (wall-bay rule for torches, lanterns and banners; height in metres instead of
scale; tint always written): "Decisions - agreed on all 3." On its plan: "Recommended steps: start asap".

## Context
A read-only review of prop placing (storage/advice-2026-12-01-props/REVIEW.md, 2026-12-01) found that a room's `suppress`
also removed the hand items of the kinds it names (map_overlay.gd `_shown_items`), while the curators' manual told them to
pair a hand look with its kind in `suppress`: 23 hand centrepieces in 20 rooms drew nowhere (confirmed on 113426: the feast
table and the ebony seat absent, no fate recorded). Hand lines without `at` go through the spot search and are dropped when
no spot fits (the Troll Warrens' 16 lines). The Blue Mountains hold 497 hand items without a fixed spot, 264 of them torches,
wall lanterns and banners.

## Decision
1. A hand item always draws: no `suppress`, `remove`, variant pick, culture look, culling rule or spot search drops, hides,
   swaps or moves it. `suppress` and `remove` act on the words' items only.
2. A hand line is exact, one line per item: the prop and its piece (model file), an anchor (a wall side with a position
   along it and an offset from the wall face, the floor at a point in the room's frame, or the ceiling with a drop), facing,
   `height` in metres (not a scale factor), `tint` always written ("none" included), and its evidence. No `n`, no defaults.
   A schema check refuses a line missing a field.
3. Torches, wall lanterns and banners along hall walls are not hand lines: a wall-bay rule places one per wall bay (about
   4 m) from the place's wall kit, scaling with the room.

## Why
Hand-placed is the curator's and the user's word on a room; anything that silently undoes it loses work nobody sees
missing. Wall lights by rule scale with room size and survive wall moves.

## Consequences
The manual's "a named look in `hand` plus its kind in `suppress`" recipe goes; a hand item of a kind replaces the words'
items of that kind. Existing lines without a spot are frozen where the game draws them today (a dump), then checked.
Steps: (1) hand items never dropped (this landing), (2) the exact form and its check, (3) the freeze, (4) prop sets for
groups, (5) the Blue Mountains room by room.

## Sources
storage/advice-2026-12-01-props/REVIEW.md (Fable review); FEAT.285; storage/after-rename/FEAT.p-exact-hand-items.md.
