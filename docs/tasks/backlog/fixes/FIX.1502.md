---
id: "FIX.1502"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A ground cover bush changes level at 83 and 28 px of its own height on every preset, and no batch is made without its scale"}
topic_plan: "self"
fast_check: "far_levels_smoke"
deep_check: "cover_plan_smoke"
implementers: ["Cover bias", "Vegetation"]
landed: "b93a4a6085cf 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1502 — Bushes of the ground cover are drawn in their coarsest shape even close up, on every graphics setting
## Goal and scope

Request: the user, 2026-12-22, on a laptop picture: "huge leafs. Plausible or a bug?" The cover's part of it, found by the second review of FIX.1500 (F3).
Outcome: every batch of pieces (a MultiMesh) tells Godot how large its pieces are drawn, at one place no maker can forget; the ground cover's bushes change shape at the size they are seen at, on every preset. Pieces without levels, placement and the bake are unchanged.
Depends on: FIX.1500 (FEAT.728 under it). PERF.178 (perf/dial-lod-1222) lands first and needs the change under "Merge" below.
Constraints: ADR 0212 (one owner for a fact), the facts `far.bias` and PERF.178's `level.bias`.

Fact and owner: new: `batch.scale`, `src/runtime/render/draw_reach.gd:batch`

## Acceptance

- A ground cover bush 1.4 m high changes at 83 and 28 px of its own height on Laptop, Balanced and Full, not at 1,693 and 564.
- No `MultiMeshInstance3D.new()` in `src/` outside `DrawReach`; no batch without a stated scale.
- The scale, the far ring's factor and the dial's share are each multiplied once.
- The user has seen a before and after picture of a near ground bush, and the FPS on the laptop.

## Validation

Fast: `far_levels_smoke` (check_batches), `test_fact_owners`. Deep: `cover_plan_smoke`, `forest_filler_smoke`, `instance_surround_smoke`, `graphics_settings_smoke`; with PERF.178 `distance_dial_smoke` and `filler_dial_smoke`.

## Decisions and evidence

**Cause, by reading** (Godot 4.7.2: `render_forward_clustered.cpp` takes key * node scale * lod_bias / distance to the batch's box; the instances' scale is not in it):

| maker | fault in the code | draws today |
|---|---|---|
| `cover_clutter.gd` batch_of | yes: bushes 0.069 to 0.074 m in the file, drawn 12 to 20 times larger | yes, on the world's land only (not in Bree or another space) |
| `surround_cover.gd` | yes: `grass_large` drawn 9 times larger | yes, round a space's storey that has no frame land of its own |
| `band_kit.gd` band_flush | yes | no: `RoomBands.build_band()` has no caller (architecture_smoke forbids one) |
| `room_marks.gd` lay_mark | yes | no: `lay_steep_mark()` has no caller |
| `map_filler.gd` lay_shadows (found here) | yes: the forest band's shadow-only layers | yes, with Tree shadows near |

Not "always the coarsest": a batch covers 2 by 2 rooms, and where the eye stands inside its box Godot draws the finest level whatever the bias. The fault shows from the map camera and for batches in front of the eyes. Whether the user's own picture shows a cover bush is not known; FEAT.728's trees fit it too.

**Change** (07015126de): `DrawReach.batch(instances, largest_scale)` is the one maker of a MultiMeshInstance3D; all 35 places go through it. The registry row `batch.scale` forbids another, and a bare number as the scale outside eight drawers of sheets and marks without levels. Other pieces with levels whose scale is over 1 and was not told get finer too: the cover's own models (gorse, heather, reeds, boulders, 1.1 to 1.6 times), cave pillars, the envelope's rocks. These are not counted. `band_kit` and `room_marks` are dead code; not deleted here.

**One owner.** The scale is a batch's own part; `DrawReach.far()` and `FarField` multiply `FAR_BIAS` onto it, for the far ring's layers only (the cover is none). The probe's `far_level_*` rows multiply onto the bias they find and put it back.

**Bake: no.** Only `src/runtime`, `tests` and `docs` change; the bake runs and stamps none of them (`test_godot_reach` passes).

**Counts**: the cover's drawn bushes, triangles, by Godot's rule at 1920x1080, Forward+. Placement is CoverPlan's rule redone in Python on the shipped world; steep ground, house feet and door swings are left out, walking area and ways are approximate, the zoom's shrinking is not in "after". Near / middle / far shape: 2,550 / 480 / 126. Balanced and Full differ only far out. Room 117089 (Bree) is a space of its own, where the ground cover is not drawn: 0 before and after at every view.

| room | setting | view | bushes near/middle/far before | triangles | after | triangles | each bush by its own size | after, with the dial's levels | after, all from the middle |
|---|---|---|---|---|---|---|---|---|---|
| 21662 | Laptop | zoom 21 | 0/0/3 | 378 | 1/2/0 | 3,510 | 3,510 | 3,510 | 732 |
| 21662 | Laptop | zoom 40 | 0/0/4 | 504 | 0/1/3 | 858 | 858 | 858 | 858 |
| 21662 | Laptop | zoom 110 | 0/0/12 | 1,512 | 0/0/12 | 1,512 | 1,512 | 1,512 | 1,512 |
| 21662 | Laptop | eyes, mean of 4 (worst 2,298) | 0/0/4 | 441 | 0/2/1 | 1,238 | 1,238 | 1,238 | 618 |
| 21662 | Balanced | zoom 21 | 0/0/7 | 882 | 1/6/0 | 5,430 | 5,430 | 4,722 | - |
| 21662 | Balanced | zoom 40 | 0/0/10 | 1,260 | 0/2/8 | 1,968 | 1,968 | 1,968 | - |
| 21662 | Balanced | zoom 110 | 0/0/21 | 2,646 | 0/0/21 | 2,646 | 2,646 | 2,646 | - |
| 21662 | Balanced | eyes, mean of 4 (worst 5,658) | 0/0/8 | 976 | 0/6/2 | 3,100 | 2,924 | 2,570 | - |
| 21662 | Full | zoom 21 | 0/0/7 | 882 | 1/6/0 | 5,430 | 5,430 | 4,722 | - |
| 21662 | Full | zoom 40 | 0/0/10 | 1,260 | 0/2/8 | 1,968 | 1,968 | 1,968 | - |
| 21662 | Full | zoom 110 | 0/0/21 | 2,646 | 0/0/21 | 2,646 | 2,646 | 2,646 | - |
| 21662 | Full | eyes, mean of 4 (worst 5,658) | 0/0/8 | 1,008 | 0/6/2 | 3,132 | 2,955 | 2,601 | - |
| 8778 | Laptop | zoom 21 | 0/0/0 | 0 | 0/0/0 | 0 | 0 | 0 | 0 |
| 8778 | Laptop | zoom 40 | 0/0/13 | 1,638 | 0/7/6 | 4,116 | 2,346 | 1,638 | 1,638 |
| 8778 | Laptop | zoom 110 | 0/0/44 | 5,544 | 0/0/44 | 5,544 | 5,544 | 5,544 | 5,544 |
| 8778 | Laptop | eyes, mean of 4 (worst 5,550) | 0/0/12 | 1,449 | 0/2/10 | 2,068 | 1,714 | 1,803 | 1,449 |
| 8778 | Balanced | zoom 21 | 0/0/0 | 0 | 0/0/0 | 0 | 0 | 0 | - |
| 8778 | Balanced | zoom 40 | 0/0/14 | 1,764 | 0/8/6 | 4,596 | 2,472 | 1,764 | - |
| 8778 | Balanced | zoom 110 | 0/0/117 | 14,742 | 0/0/117 | 14,742 | 14,742 | 14,742 | - |
| 8778 | Balanced | eyes, mean of 4 (worst 12,858) | 0/0/39 | 4,914 | 0/2/37 | 5,534 | 5,180 | 5,268 | - |
| 8778 | Full | zoom 21 | 0/0/0 | 0 | 0/0/0 | 0 | 0 | 0 | - |
| 8778 | Full | zoom 40 | 0/0/14 | 1,764 | 0/8/6 | 4,596 | 2,472 | 1,764 | - |
| 8778 | Full | zoom 110 | 0/0/117 | 14,742 | 0/0/117 | 14,742 | 14,742 | 14,742 | - |
| 8778 | Full | eyes, mean of 4 (worst 12,858) | 0/0/39 | 4,914 | 0/2/37 | 5,534 | 5,180 | 5,268 | - |
| 8830 | Laptop | zoom 21 | 0/0/43 | 5,418 | 27/16/0 | 76,530 | 51,690 | 76,530 | 18,870 |
| 8830 | Laptop | zoom 40 | 0/0/45 | 5,670 | 0/40/5 | 19,830 | 17,352 | 19,830 | 15,228 |
| 8830 | Laptop | zoom 110 | 0/0/77 | 9,702 | 0/0/77 | 9,702 | 9,702 | 9,702 | 9,702 |
| 8830 | Laptop | eyes, mean of 4 (worst 78,876) | 0/0/37 | 4,662 | 21/12/4 | 59,120 | 49,274 | 58,766 | 12,450 |
| 8830 | Balanced | zoom 21 | 0/0/100 | 12,600 | 48/52/0 | 147,360 | 110,100 | 147,360 | - |
| 8830 | Balanced | zoom 40 | 0/0/183 | 23,058 | 0/122/61 | 66,246 | 55,272 | 66,246 | - |
| 8830 | Balanced | zoom 110 | 0/0/305 | 38,430 | 0/0/305 | 38,430 | 38,430 | 38,430 | - |
| 8830 | Balanced | eyes, mean of 4 (worst 158,598) | 0/0/154 | 19,372 | 36/49/68 | 125,194 | 107,948 | 122,894 | - |
| 8830 | Full | zoom 21 | 0/0/100 | 12,600 | 48/52/0 | 147,360 | 110,100 | 147,360 | - |
| 8830 | Full | zoom 40 | 0/0/183 | 23,058 | 0/122/61 | 66,246 | 55,272 | 66,246 | - |
| 8830 | Full | zoom 110 | 0/0/353 | 44,478 | 0/0/353 | 44,478 | 44,478 | 44,478 | - |
| 8830 | Full | eyes, mean of 4 (worst 160,110) | 0/0/176 | 22,113 | 36/49/90 | 127,935 | 110,688 | 125,634 | - |

8830 is the room with most bushes round it, the worst case found. Shadows: the cover casts none.

**One scale for a batch of mixed sizes** (0.9 to 1.4 m): the small ones draw finer than needed. Cost in the three named rooms at most 2,100 triangles, in 8830 24,800 on Laptop and 37,300 on Balanced (zoom 21). Left as it is.

**Bushes from their middle shape on Laptop** (not built): last column. It takes 8830 at zoom 21 from 76,530 to 18,870. A choice after the FPS run; with `--method=mobile` Barrier detail is light and they start there already.

## Merge

- With 2613c95e80 (PERF.178): git merges without a conflict, but the result is wrong until this is applied: `storage/vegetation-1222/cover-bias/on-2613.patch` (on both machines). PERF.178 gives the cover the scale through the dial's share (`DialLevels.STAND`), because the batch had none; with both, a bush keeps full detail however small the dial draws it. The patch deletes STAND. Without it `distance_dial_smoke` cover_levels() is red.
- With FIX.1414 (0fd216aff3) and origin/main (4d94045b67): clean, no shared rule.

## Handoff / resume

Updated: 2026-12-22, before any Godot run
Commit: 07015126de on fix/1502-cover-bias-1222, on top of FIX.1500's c4118624e5
Implemented: code, registry row, test, docs
Validation: Python only: test_fact_owners, test_launcher_export, test_facts_merge, test_cover_forbid, test_dial_class_forbid, test_folder_split, test_godot_reach, test_data_not_code pass, test_plant_levels passes with one skip. No parse check, Godot test, gate, picture or FPS yet
Next action: a fresh review, then after the bake the tests above and `tools/quick_gate.sh --landing`; pictures and FPS on the laptop; the user looks
Blockers / unverified: looks and FPS; the middle-shape choice on Laptop

## Finding 2026-12-22

Found by the second review of FIX.1500 by reading (F3), confirmed by Vegetation in cover_clutter.gd batch_of(); not seen in a picture yet. Four makers of MultiMeshes never set lod_bias: src/runtime/world/cover_clutter.gd:431, src/runtime/rooms/band_kit.gd:189, src/runtime/rooms/room_marks.gd:120, src/runtime/world/surround_cover.gd:75 (lines of fix/1500-bush-switch-1222). Godot does not see the scale of the instances inside a MultiMesh; FarLevels.bias_of(poses) exists for exactly that and other makers use it. The rustic bushes are about 0.07 m in their file and drawn about 20 times larger, so a 1.4 m bush changes level at 1,693 and 564 pixels of height (from the middle: 847) on Laptop, Balanced and Full alike: practically always its coarsest shape, some 24 big flat cards. Likely cause of the huge leaves the user saw close up (2026-12-22: "huge leafs. Plausible or a bug?"). Wanted: every maker of a plant MultiMesh gets its bias from one place, so that none can forget it, with a contract test that forbids the old way; no change for pieces without levels. This changes Balanced and Full too (finer bushes near, more triangles): count triangles in rooms 21662, 8778 and 117089 at zoom 21, 40, 110 and at eye height on all three settings, before and after, then pictures and FPS; the user looks before it lands. Related, only to be named there: bias_of() leaves instances smaller than their model at 1 (see FEAT.728 open finding). Depends on FIX.1500.

## Commands 2026-12-22

The commands for the pictures and the FPS (every option read in the code of the merge with 2613c95e80, nothing run): storage/vegetation-1222/cover-bias/commands.sh.txt on both machines. Picture place: room 8937, A Hillock in the Fields, a bush 1.35 m high, 5.6 m off at bearing 229, its batch clear of the eyes on Laptop and Balanced (judged as 14 px high before, 265 after: far shape to near). Second: room 7285, bearing 15, 1.2 m high, 5.1 m off. From the reckoned placement; the first picture must show that the bush stands there.

## Independent review 2026-12-22

07015126de is ready to run: all 35 makers build the same node and pass the right scale, no bake. on-2613.patch corrected (distance_dial_smoke line 380 expects 1.5 as well) and checked to apply on the merge with 2613c95e80. HOW IT LANDS: never hand over 07015126de itself. Once 2613c95e80 is an ancestor of origin/main (it may come in with merge/client-1222, prep/afterbake-1222, feat/named-trees-717 or fix/crown-dots-1346): git merge --no-commit origin/main, apply storage/vegetation-1222/cover-bias/on-2613.patch in that same merge commit, landing gate with distance_dial_smoke, filler_dial_smoke, graphics_settings_smoke, hand over that SHA. If this branch lands before 2613c95e80, the patch travels with that merge instead. Cost not named before: pebbles of scree and gravel, up to +58,000 triangles on Balanced and Full at zoom 21; room 16250 added to the FPS run. Laptop ceiling by the piece caps about 255,000; room 8828 gives 84,630 at zoom 15. mume3d-coverbias needs tools/worktree_setup.sh before its first run.

## Verification 2026-12-23: failed

The landing 4b3e58667068 names it in a `Fixes:` trailer, but its rooms (21662 7285 8937) printed the same before and after the package (tools/room_changes.py show FIX.1502): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23

The section 'Verification 2026-12-23: failed' is void: the automatic room check counted unchanged rooms of a landing that baked nothing (FIX.1571, repaired). The change is on main since b93a4a6085cf. The independent review of 2026-12-22 stands as written above. Still open: the look and the frame rate in play.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
