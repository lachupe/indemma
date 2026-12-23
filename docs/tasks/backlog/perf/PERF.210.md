---
id: "PERF.210"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Claude fixer PERF.210"
verification: {"test": "tests/round_segments_smoke.gd passes; a bread shelf falls from 84576 to 5216 triangles with its box unchanged"}
topic_plan: "self"
fast_check: "tests/round_segments_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer", "model": "claude-sonnet-5-6", "day": "2026-12-23", "sha": "5d0787e61bf9", "verdict": "land", "check": ["round_segments_smoke"], "measured": "bread shelf 84576, 5216 triangles", "source": "delta review of ded17248af..5d0787e61b", "topic": {}, "recorded_by": "worker-reviewer-PERF.210-d230037e"}
implementers: ["Claude fixer PERF.210", "bcaf5a46-2a75-4946-8be9-16358f6f6873", "worker-fixer-PERF.210-7af5e6ee"]
stage: "handed-over"
branch: "perf/210-round-shapes-by-size@5d0787e61b"
worktree: "mume3d-worldstore"
stage_note: "handed to Performance"
assignment: {"session": "worker-fixer-PERF.210-7af5e6ee", "name": "Claude fixer PERF.210", "machine": "archalpha", "worktree": "mume3d-worldstore", "branch": "perf/210-round-shapes-by-size@5d0787e61b", "started": "2026-12-23T09:43:58Z"}
---

# PERF.210 — Code-made props use Godot's default spheres and rings: a bread shelf is 84,480 triangles
## Goal and scope

Request: the Performance session, 2026-12-22, status board 1922319dab61, not the user: "One ticket for the bread shelf's 84,480 triangles (a code-made shelf: what in it needs them, and which other code-made props are over 5,000 triangles; a list by reading or from your logs, no run)."
Outcome: a code-made prop holds as many triangles as its size on screen needs. Found while measuring PERF.205.
Depends on: none. Not refined yet (skill indemma-refine before work starts).
Constraints: to be settled in refinement.

Fact and owner: to be looked up in refinement; the shapes are made in src/runtime/render/shape_library.gd.

## Acceptance

- No builder can ask for a round shape without its size deciding the segments; a test counts triangles per built kind.
- The kinds in the list look the same from the play camera (pictures before and after, only when asked for).

## Cause and list, 2026-12-22 (PERF.205 fixer, by reading and from its logs; nothing run for this)

`RoomObjectView.sphere()` names no segments, so every ball is Godot's default sphere, 64 by 32: 4,224 triangles, for a 2 cm seal as for a haystack. `shapes.torus()` without segments is 4,096. Cylinders are given 16 segments and cost little.

Checked against the timer log: the bread shelf's loaves mesh held 84,480 triangles, exactly 20 loaves of 4,224; the rope 12,288, exactly 3 rings; the key rack 65,920, 16 rings and 32 boxes.

Balls and rings alone, counted from the builders (object_variety.gd, object_view.gd), so each prop has a little more:

| prop | shapes | triangles |
|---|---|---|
| produce | 28 balls | 118,272 |
| bread_shelf | 20 balls (loaves) | 84,480 |
| key_rack | 16 rings (key bows of 3 cm, a padlock's hoop) | 65,536 |
| fish_rack | 13 balls | 54,912 |
| apothecary_shelf | 12 balls | 50,688 |
| jewel_case | 8 balls, 3 rings | 46,080 |
| cauldron_fire (`fire` only) | 10 balls | 42,240 |
| gorse | 10 balls | 42,240 |
| bones (`skull`) | 6 balls, 4 rings | 41,728 |
| campfire | 8 stones; embers not counted | 33,792 |
| flowers | 9 balls | 38,016 |
| bread_oven | 7 balls, embers | 33,792 |
| pool | 6 balls | 25,344 |
| scroll_rack | 5 balls (seals of 2 cm) | 21,120 |
| mushrooms, cocoon comfort (hanging) | 4 balls | 16,896 |
| gibbet | 4 balls | 16,896 |
| roots | 4 rings | 16,384 |
| cauldron | 3 balls and a half | about 14,800 |
| butcher_block, hay, cocoon comfort (ground) | 3 balls | 12,672 |
| rope | 3 rings | 12,288 |
| training_dummy | 2 balls | 8,448 |
| shackles | 2 rings | 8,192 |

Not known: which of these are still drawn (many kinds have a pack model instead, and the built shape is only the stand-in), how often, whether they have distance levels, and what they cost the card. Capsules also use Godot's default segments and were not counted. Builders outside the two files were not counted.

Direction, not yet refined: the segments follow the size of the shape in one place (`ShapeLibrary`), so no builder can ask for a default ball again; not a number per prop. The look of the larger ones (dome, haystack) needs a picture check.

## Refined and built, 2026-12-23 (PERF.210 fixer)

Branch perf/210-round-shapes-by-size @ 63c7f28c79. One rule in `ShapeLibrary.round_segments`: the count a caller leaves out comes from the radius (chord within 2 mm of the circle, `PI / acos(1 - gap / radius)`), 8 to 32, rounded up to a multiple of 4 so a vertex lies on each axis. A ring's tube has the floor 8, not 6: six segments lose up to 3.4 mm a side of the tube's height. Every Sphere, Torus, Capsule and CylinderMesh in src is now made by the library; architecture rule `round_mesh_new` forbids another (allowlist empty). `tests/block_batch_smoke.gd` asserted that a left-out count is Godot's default; it now asserts that it follows the size.

Census (by reading, and the baked props of data/world/overlay.var; hand changes at run time not counted):

| built kind (look) | on the map as the built shape | triangles before | after |
|---|---|---|---|
| produce | no: a pack model is drawn | 119,040 | 7,936 |
| bread_shelf | 14 | 84,576 | 5,216 |
| key_rack | 10 | 65,920 | 3,456 |
| apothecary_shelf | no: a pack model is drawn | 60,000 | 12,384 |
| fish_rack | no: a pack model is drawn | 55,464 | 3,880 |
| jewel_case | 0 | 46,140 | 1,788 |
| gorse | 0 | 43,228 | 2,428 |
| cauldron_fire | 0 lit | 42,268 | 3,116 |
| flowers | 0 | 39,744 | 4,032 |
| campfire | no: a pack model is drawn | 38,056 | 4,024 |
| bread_oven | no: a pack model is drawn | 34,012 | 3,180 |
| scroll_rack | no: a pack model is drawn | 28,752 | 7,952 |
| pool | 7 frozen | 26,496 | 3,264 |
| butcher_block | no: a pack model is drawn | 23,340 | 2,868 |
| hut | 21 | 21,168 | 2,928 |
| cauldron | 23 | 18,336 | 2,896 |
| mushrooms | 18 | 17,664 | 4,384 |
| mushrooms | 18 | 17,664 | 2,720 |
| roots | no: a pack model is drawn | 16,576 | 3,264 |
| hay | no: a pack model is drawn | 12,672 | 2,832 |
| rope | 52 | 12,492 | 1,292 |
| training_dummy | no: a pack model is drawn | 12,372 | 1,876 |
| rope | 52 | 12,288 | 1,088 |
| dress_form | 0 | 8,640 | 1,968 |
| shackles | no: a pack model is drawn | 8,336 | 656 |
| bones | no: a pack model is drawn | 5,184 | 1,360 |
| hut | 21 | 4,644 | 564 |
| hut | 21 | 4,640 | 560 |
| scarecrow | 11 | 4,616 | 968 |
| wall_lever | 16 | 4,440 | 472 |
| hearth_fire | 341 | 4,240 | 800 |
| archway | 0 | 1,926 | 1,926 |
| heather | 0 | 648 | 648 |

The count of triangles is of the whole built piece, from tests/round_segments_smoke.gd (old code: 269 failed checks; new: none). Largest change of any piece's box, old to new: 0.6 mm.

`FloorClear.tops()` (the reading PERF.205 moves into Loading), timed over the 156 distinct meshes of these 40 built kinds and looks on this machine, three runs each, a bake package running: before 72.3, 70.4, 69.9 ms (203,332 triangles); after 12.3, 12.0, 12.3 ms (32,388 triangles). This is not the whole of the 0.5 s PERF.205 added, and prop_tops_ahead_smoke.gd was not run (it is not on this branch).

`python3 -m bake.needs`: fresh. No bake step names shape_library.gd.

perf/205-wall-release also changes src/runtime/rooms/portal_icon.gd and src/runtime/world/side_draw.gd.

### Gain as drawn on the map

Triangles saved, summed over every placed prop (492 placements in 479 rooms; baked props of overlay.var, the smoke's per-piece counts): 4,363,168. hearth_fire 341 placements 1,173,040; bread_shelf 14: 1,111,040; key_rack 10: 624,640; rope 52: 582,400; cauldron 23: 355,120; mushrooms 18: 250,688; frozen pool 7: 162,624; wall_lever 16: 63,488; scarecrow 11: 40,128.

For one frame this is small: the total is spread over 479 rooms, the median room with such a prop saves 3,440 triangles (a hearth) and the largest 82,800 (a bread shelf). No frame time was measured. The gain that shows is in the worst rooms and in what Loading reads (tops() below).

### Picture list (the four kinds Performance chose; nothing drawn)

Capture console lines, to run once on main and once on the branch (`#view name:room:camera:kind`):

    #view hearth_fire:14182:prop:hearth
    #view bread_shelf:7991:prop:bread_shelf
    #view cauldron:9239:prop:cauldron
    #view rope:14178:prop:rope

## Validation

Test only: tests/round_segments_smoke.gd and the triangle counts above (a PERF ticket: the measured number). Pictures are the Performance session's call.

## Handoff / resume

Updated: 2026-12-23
Implemented: the rule, the moved builders, the architecture rule, the smoke; committed 63c7f28c79
Next action: fresh review, landing gate on the tip, hand over to Performance
Blockers / unverified: no picture taken; prop_tops_ahead_smoke.gd not run

## Independent review 2026-12-23 · ad2ef2187cfb · Claude reviewer PERF.210

- reviewer: Claude reviewer PERF.210
- model: claude-sonnet-5-6
- day: 2026-12-23
- sha: ad2ef2187cfb
- verdict: land
- check: round_segments_smoke
- measured: bread shelf 84576 -> 5216 triangles, box unchanged (builder's run of tests/round_segments_smoke.gd)
- source: review file PERF.210-review.md in the reviewer's scratch: land; only the ceiling of 32 is asserted per built kind, named counts and transform scale bypass the size rule, none blocking
- recorded_by: worker-reviewer-PERF.210-b94e761f

## Independent review 2026-12-23 · ded17248af9b · Claude reviewer PERF.210 delta

- reviewer: Claude reviewer PERF.210 delta
- model: claude-sonnet-5-6
- day: 2026-12-23
- sha: ded17248af9b
- verdict: land
- check: round_segments_smoke
- measured: bread shelf 84576, 5216 triangles
- source: delta review of ad2ef2187c..ded17248af; full review of ad2ef2187c judged LAND; builder's smoke at tip ok, 337 checks
- recorded_by: worker-reviewer-PERF.210-e3b8359c

## Independent review 2026-12-23 · 5d0787e61bf9 · indemma-reviewer

- reviewer: indemma-reviewer
- model: claude-sonnet-5-6
- day: 2026-12-23
- sha: 5d0787e61bf9
- verdict: land
- check: round_segments_smoke
- measured: bread shelf 84576, 5216 triangles
- source: delta review of ded17248af..5d0787e61b
- recorded_by: worker-reviewer-PERF.210-d230037e
