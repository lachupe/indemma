---
id: "FIX.549"
kind: "fix"
status: "done"
priority: "P1"
area: "tests/terrain"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.549 — terrain_smoke is red on main: corner bands (FIELD, HILLS) and the missing-exit boundary
## Goal and scope

`tests/terrain_smoke.gd` fails on main 6cdcc3f4f: 20 FAILED CHECK lines, 19 of them distinct. The log of the run of
2026-11-17 is storage/tmp/terrain-main-check/terrain_smoke.log. The package m1117f's after-bake gate showed the same lines
(storage/tmp/mume3d-gate-2877802/tests/terrain_smoke.log). The failing checks:

- "Missing outdoor exit keeps an illustrative boundary" (MapPresentation.boundary() on the fixture no longer gives `hedge`).
- The corner checks, for FIELD and for HILLS:
  - "The corner's closed sides are none: none and none";
  - "Both closed sides of the corner are bands: 0 and 0 pieces";
  - "Each side's band stops at the middle of the curve round the corner: (-inf, inf) and (-inf, inf)";
  - "The band swells into C at the corner: 0.00 from both sides";
  - "The bodies of the two sides run into each other round the corner".

The corner fixture's closed sides now come out with no boundary style ("none") and no band pieces at all. This is likely
since side drawing moved to the bake (all sides in the bake, client side drawing deleted). Either the fixture must take
the bake's sides, or the checks are outdated and are deleted, per the rule that outdated tests are removed, not repaired.

Found while landing FEAT.290 (feat/cover-radial). That branch only touched the test's comment on line 125, and the
comment was reverted there so that the package gate does not select terrain_smoke. Put the comment change back with
this fix: "the baked class weights (paint_classes.bin)" becomes "the cover map (cover.bin)".

## Acceptance

- terrain_smoke passes on main, or the outdated corner and boundary checks are removed with a note why.
- The comment on line 125 names cover.bin.

## Validation

`tests/run_all.sh --no-cache terrain_smoke` on main after the fix.

## Done (2026-11-17)

The run had 20 FAILED CHECK lines, not only the ones above: the corner (10), the staircase (6) and the room of two cells (2)
of `check_band_shapes()`, the missing-exit boundary (1), and "4989 runs down the river" in `check_under_bridge()` (1).

Cause of the first 19: 58cc1578f (2026-11-12, "Open sides: the edge bake closes a side only where something states it",
Fable E1). `MapPresentation.local_boundary()` stopped giving a side with no way out under the sky an "illustrative" closure
by terrain (a hedge in every field, rock in every hill); such a side is now "none" (`unstated`) unless a hand, a town's edge,
the words, a bank, a drop or a roofed room states one. The made-up maps of `check_band_shapes()` (FIELD and HILLS rooms
with no words) and the check "Missing outdoor exit keeps an illustrative boundary" tested the old rule, so they had no
closed side to band. Outdated, not a regression: deleted, with the helpers only they used (`band_fixture`, `free_views`,
`world_band`, `same_band`, `bodies_meet`). The rule that replaced them is the bake's (tests/test_side_compose.py, "a
street side nothing states is unstated, a stated one is laid").

What they guarded that is still wanted, two stated closed sides meeting round a corner, had no bake-side test. Added
`Closed.test_two_closed_sides_meeting_at_a_corner_are_one_course_round_it` in tests/test_side_pieces.py: for FIELD and HILLS,
a hedge, a low stone wall and brambles stated by the words, the two sides are one run, each side's bodies reach the corner
and the two run into each other there.

Cause of the last one: a real fault in `WaterFlow.solve()` (tools/found_gd/ground/water_flow.gd), unchanged since 11-03 but now hit by
the baked heights: the bend 4989 north of the Nen-i-Sul bridge (exits west and south only) stands level with the river
under the bridge, so the land gave it a way due east, straight across the river's way through the bridge (dot 0), and the
rule that hands the bridge's course the passed-on way only replaced a land way running back against it (dot < 0). The bend
ran into its bank. The rule now replaces a land way that does not run on with the river (dot <= 0).

The comment on terrain_smoke.gd's ground check names the cover map (cover.bin) again.
