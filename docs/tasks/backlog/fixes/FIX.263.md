---
id: "FIX.263"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.263"
owner: "unassigned"
closed: "2026-10-24"
---

# FIX.263 — A river high in a walled channel over lower land beside it (8187 A Dangerous Road): the river must lie lowest
## Goal and scope

The user, 2026-10-23, at 8187 A Dangerous Road in the mountains (screenshot from above): "the river valley ... looks like an
aqueduct. River would find the lowest point, so there should be a mountain ridge instead." The river runs high in a channel
with sheer walls, and the land beside it falls away into deep trenches lower than the water.

Owner: bake-go (the mountain repairs session), ahead of FEAT.95: the user, 2026-10-23, "Fix the mountain issues asap
inbetween two steps". Pictures: the coordinator's notes folder, user-8187-river-aqueduct.webp and user-8187-flat-faces.webp.

## Acceptance

- The river lies lowest across its valley: the land on both sides rises from its banks (slopes or ridges), never a trench
  below the water beside it.
- No sheer straight walls along the river's sides there; banks wander.
- The same check over every river in the mountains (a list of rivers whose banks fall below the water, before/after).

## Validation

Desktop: off-screen captures before/after at 8187 (the two views of the user's pictures); the map tier's ground, water and
height tests; one release bake by the coordinator.

## Decisions and evidence

- Found (2026-10-23, desktop storage/tmp/fix263): main against the pre-mountain bake (69c03f197, rebaked). A north-south section
  10 points east of 8187: the river at 106; before, the land south of it rose 108, 113, 117; on main it rose to 112 and fell to
  94-96, ten under the water, before climbing. Land under the nearby water's level round 8187 (360 points): 1497 points before,
  2759 on main. Came in with mountains round 3 (4f2cde251, 2026-10-22): the falls beside a mountain room (FALL_*) dig 9-20 units
  off its rect, measured against the valley's dry floor, never against the water beside it; and FEAT.87's lake_reach() keeps land
  under a water room's level beside it as the lake's (never filled by the pits' passes), right for a lake's shore, wrong for a
  river. 50 points east the river's own reach stands at 120 over land at 108-119 to the north in both bakes: older, also mended
  by the bank rule.
- Fix (fix/263-264-mountain-banks): bank_floor(): off every room's rect, the land beside a river's rooms (WATER and RAPIDS rooms
  not named lake, mere, pool, pond, tarn, loch, lagoon) stands at least BANK_OVER (0.5) over its level and BANK_RISE (0.3) a unit
  more out, BANK_REACH (3) cells out; the report lists every river room whose banks were raised, and by how much at most.
- Trial 2 (d2ad02ddb, release.sh --run --snapshots, desktop storage/tmp/fix263/world2): the raised banks broken by the crags'
  noise (BANK_CRAG 6 units where the lift passes a few), not smooth cones. Section 10 points east of 8187, south of the river
  at 106: main 108 112 96 94 95 98 .. 105 .. 96; trial 108 112 110 111 113 116 116 117 125 122 .. 107 101 110 118 (one dip 3.6
  cells out, past BANK_REACH, a neighbouring room's floor). Land under the nearby water's level round 8187 (400 points): 6908 to
  5906, the trench beside the river gone but for a thin strip; the water itself unchanged (2134 and 2189 points). bank_points_raised
  36638, most 79.6 units; the rooms most raised: 118959 79.6, 118958 77.3, 119147 68.8, 8198 66.0, 8197 53.9, 8195 41.5, 14636
  32.5, 258 32.4, 14637 32.1, 7711 31.5 (heights.json report.mountain.bank_rooms lists them all: every mountain river).
  Seen (t2-near-n, t2-above-e): the river lies low in its gorge; the bank south of 8187 stands as a tall rock spur in the
  near view.
- Trial 2's map tier (world2 installed): town_sides red, city 3130's south fence lost. The bank rule had raised the lowland beside a
  river that runs higher than the city (3.4 to 14). Fix: the banks rise in mountain country only (BANK_SHARE 0.1..0.4 of the
  mountain share). Trial 3 (fc74f1300, world3): bank points raised 36638 to 4288, the same most-raised rooms, the 8187 section
  unchanged; with world3 installed height_invariants (plates 0 of 18692, floors 0 of 20079), cave_wall_foot, town_sides and
  seat_vertical pass.

## Shipped-world check (2026-10-24)

Main d1161d94e's data/world, off-screen captures (desktop storage/tmp/fix262g/main r8187-*; sheets s-8187-*.jpg against
fix263/c-main of 10-23): partly. West of the bridge the river lies low in its gorge, the land rising from it on both sides,
and the 10-23 "aqueduct" box walls are gone (above-e, above-n left). East of the bridge (above-n right) the land south of
the river still falls by a broad sheer rock wall into a basin well under the water, and a straight-edged bank stands at
the river's east end. Not judged: the census of every mountain river (not run). Left open for the user's look.

- 2026-10-24, the user on the captures (https://claude.ai/artifact/NNwU7aqfAjhgomJn84EpGA): "The mountains are also okayish. The tunneled river still looks not great, it would be better, if it sat in a proper valley. But we can leave it as it is right now." Closed as is; a proper valley for the river east of 8187's bridge is a later improvement, not a regression.

## Handoff / resume

Updated: 2026-10-23
Commit: fix/263-264-mountain-banks fc74f1300
Implemented: bank_floor() and the bank lift in MountainField.build() (rivers from fine_stage.py), in mountain country only, broken by
crags; release.sh --snapshots (keeps the inputs for --from-stage)
Validation: tests/test_mountain_banks.py; quick_gate --auto at 035c7441d: Godot 15 of 15; python 2 reds that main ed7e85100 has
too (test_water_bake runs_count, readings_sides on the shipped land); trial 2 map tier 132 of 139, its reds explained (record);
trial 3 with its world installed: height_invariants, cave_wall_foot, town_sides, seat_vertical pass
Next action: the coordinator's release bake (lands with FIX.264)
Blockers / unverified: the full map tier on trial 3's world; props_golden red on the shipped world too
Proposed TODO / changelog text: FIX.263: a mountain river lies lowest: the land beside its rooms rises from its water (no trench
under it at 8187), broken rock, in mountain country only.
