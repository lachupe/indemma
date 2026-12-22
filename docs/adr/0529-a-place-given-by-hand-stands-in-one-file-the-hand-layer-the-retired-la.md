# 0529 — A place given by hand stands in one file, the hand layer; the retired layout editor's file is no layer
Status: accepted
Date: 2026-12-22   Decided by: the user (a move counts everywhere right after it is made), the Bake session (the way)
Tags: overlays, map-edits, bake   Tickets: FIX.1401, FEAT.586

## Evidence
> So, i moved it in the layour editor? WHy isn't this move applied where all other moves are?? This should have been the case right after! This is the
> idea! (the user, 2026-12-22, on the garden of a hobbit hole that stands two cells beside the place its ways were decided for)

> We retired the editor, so all the m-commands may be removed (the user, 2026-11-27, FEAT.364)

## Context
The game's old layout editor saved its moves in `data/world_overlay.json`. The editor went on 2026-11-27, and since ADR 0183 no build writes the
checkout, so nothing the game does can change that file. Its moves were copied into the hand layer one by one. Fifteen of its sixteen rooms stand there
today. One was forgotten: the garden of `a-hobbit-hole`.
Only the last layout step (8) read the file. The steps that place ways and sides (3l, 6e, 6w, 8s) read the shipped layers alone, so the garden was
drawn in one place and its ways were decided for another. Nothing else reads the file's content: the game draws the baked overlay.

## Decision
1. A place, a size, a frame or a space that a person gives stands in `data/overlays/layout_hand.json`. `tools/place_by_hand.py` writes it, from a spec by
   hand or from an export of the browser layout editor (FEAT.562), and so does `tools/geo.gd`. No second file holds one.
2. `data/world_overlay.json` is no layer of the bake. No step, check or tool of the bake names or opens it. What only it said moves to where its kind
   stands: the garden to the hand layer, the two tree sizes of a terrain to `data/overlays/regions.json`.
3. Every layout run of a bake, the found tool and the game's export read the same shipped layers in one order (`MapOverlay.DEFAULTS`, the same list in
   `bake/shared/overlay_defaults.py`). A run adds nothing but the props layer the bake makes itself.
4. A check forbids the file's name in the bake.

## Why
The class of fault is one fact in two files with one reader more. Reading the old file in every step was built and rejected: its old lines would win over
every later map edit of the same rooms, the found layer is made without it, so the first new line in it would stop the bake, and every step would
have to know a second list.

## Consequences
- A move made in the browser editor or by a spec counts in every step of the next bake, because there is only one place to read it from.
- The file stays in the checkout, unread by the bake, until the user says it may be emptied. The game's prop editor still opens it by default.
- The two scripts that name it in the reach of the far view (`overlay_schema.gd`, `map_overlay.gd`) change only with a branch that redraws the far view
  anyway.
- ADR 0460 decision 3 no longer holds for this file: it is no table of the layout rows. ADR 0183's words "a shipped read-only layer" hold for the
  game's prop editor only.

## Sources
FIX.1401; FEAT.364; ADRs 0010, 0183, 0266, 0460; `<storage>/bake-review-1221/checks/fix1401/FINDINGS.md`.
