---
id: "FIX.505"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-15"
---

# FIX.505 — Stones closing a side vanish when zooming out (116931 east): closing pieces never hide at a distance
## Goal and scope

The user, 2026-11-14, in the game: "sometimes there is the wall and some roundish stone, for example room 116931, exit east. And then the
wall is rendered OK, but the stones disappear if I zoom out. This may be the reason for some 'no exit' reports. Check it" and "the zoom out
is not that strong. Rest of details stay." Same day, acceptance: MAPEDIT.627 (117223) "the stones to the west are ONLY rendered when you are
like max zoomed in. Otherwise they are FULLY invisible. Not transparent, fully gone."; MAPEDIT.703 (5806) "the same white rocks disappearing
when you leave the nearest zoom level".

Cause: `src/runtime/world/side_draw.gd` drew every side piece of a SMALL mesh (stone, rubble, scree, tuft, step, cobble) with
`visibility_range_end = SMALL_RANGE` (45), whatever its height or side. FIX.496 closes no-exit sides with waist-high rubble heaps, boulders,
scree and fillers of exactly those meshes; at 116799:west|116931:east the ruin's blocks stay (no range) but its rubble heaps (1.14-1.29 tall)
and its 1.81 boulder vanished; 117223 west (37 scree and stones) and 5806 east (45) lost every rock.

Fix (the class): the bake flags each piece `side_census.far()` keeps with `CLOSES_BIT` (0x80) on the record's role byte: it closes its side
(`side_pieces.closes()`, the census's own rule at the side's scale) or its side has no exit (a closed or void edge with no entrance,
`side_census.mark()`). SidePieces exposes it as `closes`; SideDraw draws those small pieces in their own layer with no hide distance
(`range_of()` 0). Low decorative pieces of sides with exits still fade at 45; trees, reeds and tufts close nothing since FIX.496b
(bake/side_sparse.py) but on a side with no exit they stay too. Paths: bake/side_pieces.py, bake/side_census.py, bake/side_frames.py,
src/runtime/rooms/side_pieces.gd, src/runtime/world/side_draw.gd, tests/test_side_frames.py, tests/side_draw_smoke.gd.

## Acceptance

- Every piece that closes a side, and every piece of a side with no exit, is drawn at every distance a side tile is built at (0 hidden).
- Low pieces of sides with exits keep SMALL_RANGE.

## Validation

tests/test_side_frames.py (the record flags exactly far()'s pieces; mark() keeps a no-exit side whole, a side with an entrance only its
closers), tests/side_draw_smoke.gd check_closing_unhidden() (no flagged piece in a ranged layer). Captures at 116931, 117223 and 5806 at
three zooms, before and after, in storage/zoom-stones-2026-11-14/. Needs the release bake (side_pieces.bin gains the bit; an old file has
no bit and draws as before).

## Decisions and evidence

- Asked first whether closing trees (TREE_RANGE 120) need a far stand-in: Fable picked a cheap cone (decided by Fable, 2026-11-14); moot
  after FIX.496b (tree trunks close nothing), no cone built.
- Only closers, or every piece of a no-exit side? Every piece of a side with no exit never hides; low pieces of sides with exits still fade
  at 45 (decided by Fable, 2026-11-14: "a closed side must look the same at every zoom"). If perf suffers at the 250 reach, give those low
  pieces a range equal to the tile reach, not 45.

## Handoff / resume

Updated: 2026-11-14 CET
Commit: see branch fix/closing-pieces-visible
Implemented: far() flag in the bake, unhidden far layers in SideDraw.
Validation: see the hand-over.
Next action: land with a bake.
Blockers / unverified: none
