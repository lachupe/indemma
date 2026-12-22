---
id: "PERF.188"
kind: "perf"
status: "parked"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Claude fixer PERF.188"
verification: {"measurement": "Main thread time a step falls and the standing frame is no slower, with pictures that look the same"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "A smoke that walks prepared rooms and counts nodes and meshes made"
deep_check: "One drawn walk before and after, one matched picture batch"
worker_size: "large"
implementers: ["3c6fa3f6-4bf7-4e2c-a039-66aaa50c878f", "Claude fixer PERF.188", "worker-fixer-PERF.188-64f2ed84"]
stage: "in-progress"
branch: "perf/188-rooms-without-nodes"
worktree: "mume3d-roomring"
assignment: {"session": "worker-fixer-PERF.188-64f2ed84", "name": "Claude fixer PERF.188", "machine": "archalpha", "worktree": "mume3d-roomring", "branch": "perf/188-rooms-without-nodes", "started": "2026-12-22T02:31:18Z"}
---

# PERF.188 — Static room parts are drawn from ready data without scene nodes, so a step builds no room (FEAT.664 slice 5)

## Goal and scope

Request: the user, 2026-12-22: "I am more interested in runtime speed, ram usually is ok"; "What can we do and how can we improve it a lot."; "Go on with your plan." Earlier, 2026-12-17: "I'd say we build all rooms and keep them, fully" and, on rooms as chunks, "Well, yes? Can we do it?".
Design in force: [ADR 0428](../../../adr/0428-rooms-become-baked-chunks-every-room-s-static-parts-made-once-kept-in.md). This is slice 5 of FEAT.664, whose slices 1 to 4 and 6 landed: the parts are made at Loading and kept; a room still becomes nodes on the main thread when the window steps.
Outcome: the static parts of rooms (floors, walls and faces, dressing, prepared props) are handed to the renderer per tile from the ready data, in a ring round and ahead of the player, as `SideDraw` and `TileRing` do for the sides. The room view keeps only the live layer (doors, way fills, lamps, labels, figures, particles, fade twins, item state).
Known: a room built again costs 3.5 to 4.0 ms on the test machine, headless (`<storage>/perf/world-store-1221/perf167/`), the ground piece the largest part; the first time 9 to 19 ms. A step takes in up to 17 rooms. The prototype of 2026-12-17 (`<storage>/world-chunks-1217/notes.md`, branch poc/world-chunks-1217) drew equal pictures; standing still it gained nothing (5.35 against 6.83 ms a frame in the halls), and a warm upload cost 0.46 ms a chunk. So the gain is in walking and arriving, and a slower standing frame is a failure, not a trade.
Constraints: ADR 0428 (each family that moves deletes its node builder in the same change; unique meshes are never merged; repeated ones are instanced; knowledge never rebuilds on the main thread), ADR 0364 and 0387 (commands and text first), instant zone entry (the user, 2026-12-20: no arrival hold). No new bake step. The six performance switches keep their defaults.

Fact and owner: `room_chunks.ready` (`RoomFill`) and the ring's row: `tools/facts.py who room_fill.gd`, `who tile_ring.gd`.

## Acceptance

- A walk over prepared rooms creates no node and no mesh for the families that moved (a count, not a time).
- Main thread time a step before and after on the same walk, and the standing frame before and after, written here. The standing frame is no slower.
- Hiding, fading, cutaway, discovery, picking and seasons or weather behave as before for each family that moved.
- The same rooms look the same.

## Validation

- Fast: a smoke that walks prepared rooms and counts what was made; the smokes `tools/context_pack.py` names.
- Deep: one drawn walk before and after; one matched picture batch.

## Decisions and evidence

- The track plan of 2026-12-19 waited for a laptop tour before choosing between this and baked ring-0 terrain. The laptop is stopped since 2026-12-22 02:44. Performance chose this one: the logged walks name room building, and ADR 0428 is the user's decision.

### Design, 2026-12-22 (Claude fixer PERF.188; reviewed by a fresh Opus reviewer: SOUND WITH CHANGES, `<storage>/perf/rooms-1222/review-design-188.md`; corrected below)

Costs used, main thread, from FEAT.664's runs of 2026-12-18 (`<storage>/room-chunks-1217/notes.md`, Full, Forward+; Bree leg 12 steps, forest leg 8 steps) unless named. They are older than the landed prefab work (PERF.139), so the order after the first family needs a new drawn walk.

**What moves, in this order**

| # | Family | Cost a leg, Bree / forest | Why there |
|---|---|---|---|
| 1 | Scattered dressing: the stored rows of trees, bushes, plants, rocks and features (`DressingJob.lay_rows`) | 100-143 / 569-602 ms with everything prepared; of it `dress.lay`, nodes and upload together, 297-319 in the forest (an earlier, disturbed run) | The smallest risk: no fade, no light, no item state. Not the largest gain: the upload, `dress.gather` and `dress.close` stay, so the ceiling is under 40 ms a forest step and far less in Bree |
| 2 | Placed props from prefabs | 890 / 560 ms (a later run; 1,551 / 1,056 before) | The largest gain, but hover, item state, lamps and the dial's landmark hang on its nodes |
| 3 | Doorway parts and rock faces | 45 + 36 / 147 + 5 ms | Wall fades reach them, so the fade twin has to exist first |
| 4 | Floors, see-through floors, water sheets | `room.attach` 9-22 ms | Little to gain: the rest of `room.ground` is facts worked out, not nodes. That is preparation work, not this ticket |
| 5 | Tail (soil, terrace, town fronts), ceilings and lids | not measured apart | Lids follow the view regime and the sight cutaway |

ADR 0428's order is of FEAT.664's slices; floors and dressing are both prepared already, so dressing first breaks no order.

**Stays live**: door leaves and way covers, way fills, lamps and mouth lights, labels and arrows, figures, particles, item state, fade twins. Of the dressing, for now: tree crowns hung over deep woods, webs, eyes and a cave's pillars and rubble, which are worked out in the build and have no stored rows (`dress.close` 49-61 ms a forest leg).

**How a part reaches the renderer**: RenderingServer instances owned by a plain object (`RoomDressing`), one MultiMesh for each kind in a room, no node. Not merged by tile in this step. Same batches as today means the same culling, model levels, distance ranges and dial counts, so the picture and the standing frame should not move; merging by tile would need a mask for each undiscovered room and would change all four. The cost of this choice: no fewer draws. The December prototype by tile stood slower only in its first run in the halls; with a warm cache it was equal there and in the forest, and Bree had 276 draws for 325. So merging by tile stays open, decided by the upload and the draws of a drawn walk. This is a narrower step than ADR 0428's tile ring: the ring here is the window plus the rooms the reach preload builds ahead.

**How each rule reaches a part without a node**: the room view stays as the live anchor, and the instances follow it as a node's own would.

- Hiding, resting, a room under a shell, details off: the view's visibility notification sets the instances' visibility.
- Zone change and cached frames: leaving the world takes the scenario off the instances; entering sets it again. Nothing is built again. Freeing the view frees the instances.
- Sight cutaway, storey cut, deck fade, wall fades: these act on `MeshInstance3D` or on a side's wall group, so they never touched these batches. No change.
- Roofs and lids: another family, untouched.
- Discovery: a room whose knowledge changed is still rebuilt as a room on the main thread, as today. That is not ADR 0428's rule yet; it holds only when the room view itself is no longer built. The ADR's amendment says so.
- Picking: the batches have no pick shapes. What asks where plants stand (`PropSlots.occupied`, `clear_scatter`, `StandClear`, `WoodCrowns`) asks `RoomDressing`.
- Seasons, weather, snow: global shader values and shared materials, so no change. `IceCoat` sets the overlay, and the rock layer the layers, through `RoomDressing`.
- Distance dial: `DialFollow.count` sets the visible count on the renderer's MultiMesh from the same base, starts and feet.
- Distance ranges and tree shadows: `DrawReach` keeps its sum; a part registers for the camera's changes as the group does for nodes.
- Models not loaded yet: `ModelMeshes.under` asks the parts too, so a stand-in is still renewed.
- Later pieces of the room's build change parts already handed over (a prop clears plants, a play zone scales them, a miniature is unstretched, rock layer, ice). A part is therefore editable, on its own copy: `RoomFill`'s rows are shared.
- Surfaced rooms still copy their plants' rows and ask the ground for each, on the main thread. That cost stays.
- A part holds its mesh and materials, because the renderer's handle does not.
- The shader warm-up, the kept materials and the window's digest are told of the parts, as they no longer meet a node.

**One API**: every reader above asks the room's dressing, never a child named `Terrain_*`. `lay_rows` and its nodes are deleted in the same change, for prepared and unprepared rooms alike.

**Counters that prove it**: `RoomDressing` counts parts handed over and uploads. The smoke walks prepared rooms and requires that no `Terrain_*` or `Feature_*` batch node of a stored kind exists, that no mesh is made, that a room's own changes never reach the kept rows, and that hiding, leaving the world and freeing leave no instance behind.

**Not shown yet**: the real cost of the upload, the standing frame and the pictures. A headless run has no renderer, so it only shows what nodes cost.

**Expected gain, corrected 2026-12-22.** Headless, 2,000 batches of 8 rows, no renderer (`<storage>/perf/rooms-1222/batch-cost.log`): a batch's node costs 4.8 us to make and 3.5 us to free; a server instance 0.4 us and 0.4 us. So about 7 us a batch. A step of 17 rooms at an assumed 15 batches a room gains about 2 ms. The real number of batches a room is not counted yet; the walk probe prints it. The 297-319 ms a forest leg in the table is mostly upload and row work, which this change keeps. So this family proves the path; it is not the large gain.

**The order after family 1 is not decided** (Performance, 2026-12-22). A drawn walk decides it: `<storage>/perf/rooms-1222/walk/` (`series.sh MAIN_ROOT BRANCH_ROOT`, same route as FEAT.664's proofs, scopes laid one level deeper by `lay_scopes.py` in throwaway checkouts). Not run yet.

## Handoff / resume

Updated: 2026-12-22
Commit: perf/188-rooms-without-nodes @ 9f860d307d, WIP, pushed
Implemented: the design, reviewed and corrected; ADR 0428 amended. Family 1, the stored dressing rows, drawn through `RoomDressing` and `DrawnBatch` without nodes; `lay_rows`' nodes are gone; `tests/room_dressing_smoke.gd` is new; the facts row `room.dressing_rows` forbids finding laid dressing by node name.
Code review (fresh Opus, reading only, of e5d6b7a7fc): HOLD on three blockers, `<storage>/perf/rooms-1222/review-code-188.md`. All three were proofs gone blind to the dressing, fixed in 292ccffbd4: `room_tiles_smoke` now walks prepared rooms (no node, no mesh, kept rows untouched), `tools/room_fingerprint.gd` lists every dressing part, and kit_load, ice_coat and lighting ask it. N1 to N6 are done except the two tools below; N7 waits for the walk. The fixes have not been reviewed again.
Validation: `<storage>/perf/rooms-1222/smokes2.log`. Passed: dressing_rows, distance_dial and play_zone (with the round's edits in the tree, uncommitted), and at 292ccffbd4 architecture, feature_dressing, active_area, roads, ice_coat, lighting, room_tiles, graphics_settings, filler_dial. Red: room_dressing (14 parts still held after its rooms are freed; found by reading, NOT rerun: the test held them. GDScript 4.7.2 leaves a `for` loop's container on the stack until the function returns, and an awaited function emits `completed` before its stack is cleared, so the last check ran while a finished helper still held one room's parts. No holder in src: the camera list is weak references, the warm-up keeps ids, the material library keeps meshes and materials, and no src file that loops over the dressing awaits. The test now waits outside the loop's function) and kit_load (its reader saw nodes only; fixed in 266e56fb50, not rerun). Everything after 292ccffbd4 changes these two tests only.
Next action: nothing is queued. After Performance's DONE start `<storage>/perf/rooms-1222/smokes4.sh` through the slot as one job (room_dressing, kit_load, terrain, variance, tree_kit_switch, props, props_secret_exits, tangents, redhorn_pass, reach_preload; ends in ALL DONE); fix; a second look at the review fixes; the drawn walk; matched pictures. No second family before the walk's table is read.
Blockers / unverified: pictures, standing frame, upload cost, batches a room, all of the ticket's acceptance. `tools/batch_probe.gd`, `tools/frame_cost_probe.gd` and `tools/model_door_check.gd` still see nodes only: their counts fall without anything being drawn less, so do not compare them across this branch. Room prints made before the branch differ from prints after it in every dressed room, as the dressing's lines have a new form. PERF.167 and PERF.168 land first and touch map_room_view.gd, dial_follow.gd, cover_clutter.gd, local_space_root.gd and map_window.gd: merge main after them.

## The walk: no gain, stopped, 2026-12-22

Drawn walk of 2026-12-22, 07:07 to 07:23, RTX 3060 Ti, Full, 1280x800, Forward+: start halls, Bree 117089 with 12 steps, forest 6321 with 8 steps; main bce1b9c746 and the branch, cold then warm, alternating, same route, rooms and draws. Load 4 in the first run, 8 to 9 in the later ones, so compare shares, not sums. dress.lay as a share of the other room work, forest: main 0.261 and 0.247, branch 0.272 and 0.271. No gain. Batches a room: 9.5 in the forest, 0.7 in Bree (assumed were 15). The cost is the rows and the upload, which the node-free form keeps; a node is 7 us of it. Standing draws are the same. Decision (Performance): stopped after the first family, not landed. The branch perf/188-rooms-without-nodes @ 9f860d307d is kept; its proof that dressing can live without nodes serves FEAT.664 when parts are merged by tile and prepared before they are needed, which is where a gain can come from. What the same walk names instead: the two tickets filed today on pauses and on the forest's standing frame. Evidence: <storage>/perf/rooms-1222/walk/runs, <storage>/perf/window-1222.
