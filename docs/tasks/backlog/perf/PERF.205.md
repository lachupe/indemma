---
id: "PERF.205"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "mume-04"
verification: {"scenario": "No frame over 33 ms in the walk of 2026-12-22 comes from crowd, readback.source, prop dressing or side_draw.under_body"}
topic_plan: "self"
fast_check: "a smoke that counts decodes after loading, red on the old behaviour"
deep_check: "the drawn walk zz_walk_probe with probe-scopes, before and after, asked of Performance"
implementers: ["8004668e-4546-4b5e-8a72-65a2610cf202", "Claude fixer PERF.205", "a83f15eb-1ea2-4c76-b3b5-5c170db14641", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "mume-04", "mume-b4", "worker-fixer-PERF.205-120894d1", "worker-fixer-PERF.205-ffc339ba"]
stage: "in-progress"
branch: "perf/205-under-body-1230"
worktree: "mume3d-under-body"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "mume-04", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "perf/205-under-body-1230", "started": "2026-12-30T08:05:26Z"}
---

# PERF.205 — A step never holds one frame over 33 ms: creature bodies, model files read in play, wall tiles under the body, prop dressing
## Goal and scope

Request: the user, 2026-12-22: "I am more interested in runtime speed, ram usually is ok". Filed from the drawn walk of
that day (Evidence below).
Outcome: no frame over 33 ms in that walk from a cause of ours. First what a player meets at every step: creature bodies,
model files decoded in play, prop dressing; then the wall tiles under the body. Not here: shader compiles, the change of
place, any raise of a limit for blocking calls.
Constraints: work that can be done ahead or on a worker leaves the frame; slices are the second choice. Every model is
loaded before play (ADR 0404, PERF.154); commands and text come first in every frame (ADR 0463).

## Acceptance

- In the drawn walk of 2026-12-22 run again (cold and warm), no frame over 33 ms comes from crowd, readback.source,
  prop dressing or side_draw.under_body.
- First part: a smoke counts the decodes of model files and pictures after loading, and is red on the old behaviour.
- No limit for blocking calls is raised, and the same bodies, props and walls are drawn as before.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Evidence, 2026-12-22

From the drawn walk of 2026-12-22 (<storage>/perf/rooms-1222/walk/runs, four runs, desktop card, Full, forward_plus). Worst single frame of each scope in ms, main cold / branch cold / main warm / branch warm; scopes are own time, nested ones taken out: - crowd (room_occupants.gd): Bree 39 / 83 / 48 / 51, forest 43 / 64 / 44 / 226. It leads most of the long frames. bodies_per_frame is 2 with no look at the clock. - readback.source (gpu_readback.gd, a model's file decoded on the main thread in play): Bree 40 / 68 / 41 / 41, forest 48 / 25 / 33 / 83. - x.prop_dress (map_props.gd, dress() of a placed prop): Bree 37 / 54 / 40 / 41. - side_draw.under_body (side_draw.gd: every missing wall tile under the body in one frame): Bree 44 / 98 / 65 / 66; cave_shell 44 / 57 / 44 / 45. - At a change of place also step.surround 25 to 47, maze_mist 19 to 29, land 16 to 37, reach 15 to 27, fill.ahead 21 to 30. - render.shader_warmup 56 to 69 once in Bree in the warm runs. - Two frames of 0.9 to 1.3 s and 1.0 to 2.1 s in Bree in the cold runs name almost nothing: shader compiles most likely, not proved. Goal: no frame over 33 ms in the same walk from a cause of ours, first the ones a player meets at every step (crowd, readback.source, prop dressing). Root before budget: work that can be done ahead or on a worker leaves the frame; only then is it cut into pieces. The distance levels made in script (PERF.36, note of 2026-12-22) sit in the same place. The user's limit for blocking calls is not raised.

## Findings and design, 2026-12-22 (fixer, before review)

By reading only: the code at 4d94045b67 and the four logs of the walk of 2026-12-22. Nothing was run for this note. "Inferred" marks what no log splits.

**Answers.** (1) No model FILE is read in play: all four runs say read_after_play=0. What runs is script over the vertices of a model already loaded: Godot keeps them only on the GPU, so the first asker decodes the imported file again (`GpuReadback._from_source`), or encodes and decodes a mesh made in code (`_from_held`, the same scope name). (2) Yes, crowd holds the same decode: 15 to 25 ms nested in the cold runs, 3 to 6 ms in the warm ones (the arrays then come from user://cache/readback; that read has no scope and counts as crowd). (3) PERF.36's level making is not the main caller in play: x.model_levels is at worst 2 to 3 ms in Bree and 8 to 13 ms in the forest; its 1 to 2.7 s fall in Loading.

**crowd** (34 to 83 ms, 1 to 3 of the 8 longest frames of each Bree and forest leg). bodies_per_frame is not the cause: the walk is offline. The call is `RigPool.step` > `_build_spare` > `RetargetedBody.attach` > `HeadTies.tie`: a body of the zone's list made ahead, whole in one step. Per model, once a run: measure() and apply() visit every vertex in script, apply() again for the shadow mesh, reskin() encodes and decodes the skin. Inferred by elimination: the figures study of 2026-10-02, before HeadTies, had a later body at about 1 ms, and the skin's reading is already cut at 2 ms a frame. It is on the main thread only because attach() is. Inputs are the file, the bone names and the bind poses, so a worker can do it.

**prop dressing** (one Bree frame, 37 to 54 ms plus 40 to 68 ms readback.source, the same cold and warm). Inferred: `MapProps.dress` > `FloorClear.lift` > `tops()` > `GpuReadback.faces()`, first use of a prop shape made in code. Cold equals warm because such a mesh has no file and no disk cache; `_from_held` re-encodes normals, tangents and colours, though tops() needs positions only. PropsAhead makes these shapes in Loading but not their tops. Bree leg: 184 triangle reads, 214 to 301 ms. The log does not name the shape.

**side_draw.under_body** (44 to 98 ms on arrival in Bree, 43 to 69 ms once more in the leg). `draw_under_body` runs every upload step of every missing tile within one cell of the body, outside the slice, by design (FIX.1190). A change of storey or frame makes the list anew (`follow_frame`), which fits the second time; inferred. Not split in the logs: wall nodes against kit meshes and materials made on first use (`build_looks` prepares only the kits with a look).

**Not explained:** one forest frame of branch-warm, crowd 226 + readback 83 ms.

**Design, largest first**
1. Bodies: the head's ties leave the main thread. RigPool gets a state between load and build: the main thread takes bone names and bind poses, a worker decodes, measures, ties and encodes, the main thread sets the finished surfaces and keeps the arrays, so the skin's reading finds them too. attach() finds the mesh done. One path: the direct build uses the same job and waits for it. No new limit, no slices. Expected: 34 to 83 ms plus 3 to 25 ms readback becomes a few ms (instantiate, upload; to be measured); the body comes some frames later. Smoke: a new counter of surface reads made on the main thread; the pool makes several models ready and the count stays 0; today it is at least one a model.
2. Props: tops() from positions only, and made in Loading with the shape (PropsAhead), models too. Expected: the 77 to 122 ms Bree frame loses nearly all of it; the 0.2 to 0.3 s of triangle reads of the Bree leg move to Loading. Smoke: no tops made after Loading.
3. Walls under the body: kit meshes and materials made in Loading; the tiles of the storeys next to the body uploaded hidden, ahead, in the slice. Expected: the second spike goes; the arrival's falls by the share of first-use making, unknown until split. Measure first.
4. Levels made in play (8 to 13 ms, forest): stays with PERF.36.

## After the review, 2026-12-22 (fixer)

Opus review: GO WITH CHANGES for part 1, all taken: the worker gets plain values and returns values, the encode runs on the worker too, a direct build runs the same code inline and waits for nothing, a second pool's result for the same model is dropped, the smoke counts the ties themselves on the main thread beside the reads. Part 2 needs one measurement first: a prefab made late (PropPrefabs.made_late) fits the same facts as FloorClear.tops.

## First part done, 2026-12-22 (fixer)

Branch `perf/205-no-long-step-frames` @ `2fe6ad6647`; second fresh Opus review: LAND. The ticket stays open.

- Change: a body `RigPool` makes ahead has its head tied on a worker (`HeadTies.Job`); the main thread only sets the
  finished surfaces. The one read of the model's file for it is `GpuReadback.read_source`, counted on the main thread.
- Proof: `tests/body_ties_worker_smoke.gd` counts, no clock. With the tie put back into the step it is red on both
  counts (3 ties, 3 reads, 0 wanted).
- Same result: 29 bodies compared old against new, surfaces and kept arrays equal; the control shows the comparison sees a difference.
- Gain, headless only: the pool's longest step per body fell from 10.8 to 107.9 ms (median 17.6) to 2.1 to 14.2 ms (median 2.5),
  17 bodies, three runs each. The upload to the graphics card and the drawn frame are not measured; the next drawn walk shows them.
- What the player sees meanwhile: the figure stands with its name plate and no body, as before (`RoomOccupantsBodies.build_view`
  puts it in `_unbodied`, `give_bodies` asks `RigPool.first_use` each frame; `RoomMobs.step` does the same with `_due`). From the ask
  to the body, medians of three runs, 18 bodies at 60 frames a second: 23 ms (2 frames) longer in the median, 80 ms (6 frames) at worst.
  Most of the wait, old and new, is the contact scan at 2 ms a frame.
- The player's own body at login and the profile screen is built directly (`EntityView.rebody`, `BodyModel.build_model`): it still ties
  in one go, unchanged.
- Shadow mesh: 818 creature models hold 821 skinned meshes and none has one, so that path is removed.

Still open besides props and walls: the first body that needs the animation library holds one step of about 140 to 200 ms (headless; the
library's own first build); whether that falls in play is not known. The Compatibility renderer still ties on the main thread.

## Open: a wait for the disk in play, 2026-12-22

The forest frame of branch-warm (354 ms: crowd 226, readback.source 83) is not explained by vertices: its long-frame line says the main thread ran 67 ms and was blocked 287 ms, 263 ms of it in folio_wait_bit_common (the disk). Files read on the main thread while a body is made; which ones is not known. A different fault from the vertex loops. The worker of part 1 takes the model file's read for the ties off the main thread; whether that was this one is not proved.

## Which run counts, 2026-12-22

Two C++ builds ran beside the walk from 07:16 to 07:26: the end of branch cold and both warm runs were disturbed. The undisturbed run is main cold. Its worst frames: crowd 39 (Bree) and 43 (forest), readback.source 40 and 48, x.prop_dress 37, side_draw.under_body 44, cave_shell 44 ms. The higher figures in the evidence are the same causes on a busy machine.

## Independent review 2026-12-22 · 2fe6ad6647 · fresh Opus indemma-reviewer

- reviewer: fresh Opus indemma-reviewer
- model: opus
- day: 2026-12-22
- sha: 2fe6ad6647
- verdict: land
- check: body_ties_worker_smoke
- measured: longest pool step median 17.6 ms (max 107.9), 2.5 ms (max 14.2), headless, without the first library body
- remaining: prop dressing, wall tiles under the body, first library body, drawn walk
- source: branch-review-2.md of the PERF.205 fixer's scratch
- recorded_by: worker-fixer-PERF.205-ffc339ba

## Props code done, not run, 2026-12-22 (fixer)

Branch perf/205-first-use-pauses @ 4b022f03de. The animation library is built once, in frame 0, by the player's own figure (136 to 190 ms, three runs, never in play): nothing to change. The long Bree prop frame is the flat heights of procedural:bread_shelf (73.5 of 74.0 ms, 84,480 triangles); prefabs made late cost 3 ms, so tops() is the cause of the two the review named. Heights are now read in Loading for every prop shape, model, town piece and hobbit house. The smoke was red at b8dc803357 (32 of 3760 placements still late: fires' quads, hobbit houses split into new meshes at every call); both causes are changed at 4b022f03de, but no test has run since, because of the freeze. Not proved yet: red on the old way, same heights as before, time added to Loading. The tilted cart (wrecked) still reads its faces in play.

## Walls design, 2026-12-22 (fixer, before review)

From the code at 4b022f03de and headless timer runs at 4d94045b67 (play mode, legs spawn, Bree, forest). A headless run uploads nothing to a card, so the drawn 44 ms holds more than is split here. "Inferred" marks what no log shows.

**What the frame holds.** Three measured cases of `SideDraw.draw_under_body`:

- Arrival in Bree, one tile, 25 sides, 16.6 ms: sides 14.8, of it materials made on first use 6.2 (`wall_finish`), corner posts 2.9, foundations and frames 1.7, panels 1.5.
- 7 s later in the same leg, four tiles, 95 sides, 22.4 ms: sides 18.0, first materials only 0.7. Nearly all is making nodes, meshes and one-off materials. `HouseKitCrown.material_for` ran 103 times, 2.5 ms, mostly the same stone and timber made anew for each side.
- Spawn, underground, four tiles, 7.7 ms.

**Why it falls in one frame.** `draw_under_body` uploads every missing tile within one cell of the body whole, outside the slice, so that walls come with the floor (FIX.1190). That rule stays. Its input is the fault: `waiting()` lists only tiles of the frame and storeys drawn now, so a step into another frame or storey always finds its tiles missing, however long the body stood before the door. Inferred for the second Bree case: both cases print storey 0, so it would be a change of frame. The timer now prints frame and tile; the next run settles it. If it is a tile let go and made again instead, part A does not cure it and its cause comes first.

**A. Tiles of the next steps ahead (the main part)**
1. `SideDraw` keeps a second list, `_ahead`: for each room within a few steps (`ReachPreload.reach`, rooms by depth, at most `CRITICAL_STEPS`), the tiles within one cell of that room's middle in the frame and storeys that would be drawn from it, where that frame or storey is not drawn now. "Within one cell" is one function, used by `draw_under_body` too, so what is made ahead is what the step will ask for.
2. `follow_ring` takes from `_wanted` first, then from `_ahead`, one step of one tile at a time, in the same `side_draw.near` slice. No limit rises. `_finish_upload` already leaves a tile of another frame or storey hidden, and `follow_frame` shows it on the step.
3. `draw_under_body` must look only at tiles drawn now. The tile of the storey above lies under the body on the plan, and taken from one shared list it would be made whole at once: the very spike, moved. The same holds for a half-made tile in `_steps`.
4. The storeys drawn from a room are decided in `MapWindow` (`floor_storey`, `shown_storey`). `SideDraw` asks the window by room id; the rule is not copied.
5. Letting go: today only tiles of the drawn frame are released by distance, others when the cache releases their frame. A frame only made ahead may never be in the cache, so a tile made ahead, never shown and no longer ahead is released when the list is made again. Otherwise they pile up along a walk.
6. The list is made again when the ring is (`_ring_dirty`) and when the reach search for the current room ends.
7. A body that arrives before its tiles are ready (fast steps, login, a teleport) still gets them whole at once, as now.

**B. Materials before the first use.** `SideFill` already makes each tile's kit meshes and materials in slices before the tile may be drawn (`makes_of`). The house finishes (`wall_finish`) are left out, so they are made in the upload. They join `makes_of`. This covers Loading, a teleport and part A alike, with no list of its own. To check in the build: that the first wave falls inside Loading at login.

**C. One stone, one timber.** Foundation and corner post materials are made for each side though they differ only by kind, paint and shader. `SideKitDraw` keeps them in `_materials`, as `frame_material` does for the gate. `wall_finish` changes the materials it is given, so it keeps making its own; sharing inside `material_for` itself would be wrong. To check first: no other code sets parameters on them (`WallFade` and `Chamber` swap copies by reading, not yet tested).

**Not done.** The nodes of a side stay as they are, and nothing is cut inside the one frame: A takes the work out of it.

**Expected.** A walked change of frame or storey: from 22.4 ms headless to near nothing under the body, if A's cause is right. Arrival by teleport or login: about 6 ms less from B and some of 6.5 ms from C, the two overlap; about 8 to 10 ms headless stays. The drawn figures are only known from the next drawn walk.

**Cost.** Hidden tiles hold memory: to be counted in the run (tiles, instances). They also take the slice after the visible ones, so a far ring is never later than today.

**Smokes, counts and no clock, each red on the old way**
- Two frames and two storeys joined by a way, body beside it: run until the lists are empty, take the step, no tile is made under the body. Old way: at least one. The control teleports without waiting, and the tile is there in the same frame (FIX.1190).
- Standing under an upper storey with tiles waiting ahead: none of them is made by `draw_under_body`.
- Walk past ten doors: tiles of frames no longer near are gone.
- The upload of a filled tile makes no finish and no stone or timber material that was not there. Old way: as many as there are finishes.

**Beside PERF.206.** It changes `reach_preload.gd`, `map_window.gd`, `room_ladder.gd` and gives the near steps an owner. A only reads `reach.rooms` and `reach.depth`, there before and after it. If PERF.206 lands first, A asks its near steps instead of using `CRITICAL_STEPS`. The one line A needs in `map_window.gd` (point 4) goes in after it.

**Order.** One run of the timers first (the second Bree case), then A, B, C as separate commits with their smokes, then a fresh review.

## Walls after the review, 2026-12-22 (fixer): the design's cause was wrong

Fresh Opus review of the walls design and the props code at 4b022f03de. Design: GO WITH CHANGES, B and C may be built, A is held. Props: no high fault by reading.

- The design above blamed a step into another frame for the second Bree pause. The run's frame log says no: the step is frame 3735 and changes neither frame nor storey; the 22.4 ms fall in frame 3736, at rest, with 1,723 nodes fewer. The tiles were let go and made again.
- What lets them go, by reading: `SideDraw.on_released` ignored the storey, so the cache letting go of any storey of a frame threw away all its tiles and its cave shell, the drawn ones too. Which entry it was in that frame is not in the log; the next timer run prints it.
- Changed on `perf/205-wall-release` (on top of the props): tiles and shell stay while the frame is drawn or the cache holds a storey of it. New `tests/side_release_smoke.gd`; `side_draw_smoke` asserted the old way and is corrected. Nothing has been run.
- Part A (tiles of the next steps ahead) is not built: no measured case needs it. If one appears, the review's points on half-made tiles, one keep rule and `building()` apply.
- Parts B and C stay as designed, with the review's additions: closed courses and `InsideOnly` sides in B, `stand_fence` and `ring_house` in C.
- Open: the pause on arrival (44 ms drawn). The release fix does nothing for it, and B and C leave about 8 to 10 of its 16.6 ms headless.
- Props: the split surfaces of entrance models now stay in memory for as long as the model; the props job measures how much. It also compares the new heights with the old ones.

## Props part run, 2026-12-23 (fixer, Sonnet)

- origin/main merged: `15d63c265b`. Resolved `src/runtime/rooms/props_ahead.gd` (main's warning signs in `gather()`, its handed model filled in `want()`) and `docs/contracts/facts.json` (row `props.prefab` keeps both). Fresh Sonnet review of the merge: no fault.
- Two faults the first run found, fixed in `80cebd332a`: `GpuReadback.singles()` did not parse (never run since `b19dff9c23`); the heights smoke held no house model, so what Loading read of a hobbit house was lost with its scene. The game keeps every shipped model (`ModelPreload.listed()`); the smoke now holds the house models and checks that list.
- Smokes green: prop_tops_ahead, prop_prefabs, prop_floor_clear, props, prop_footprint, gpu_readback, house_furniture.
- Red on the old way (Loading reads removed): 0 heights read in Loading, 500 of 3760 placements late.
- Old against new, temporary script: 1277 meshes, 0 height sets differ; 9904 placed pieces, 0 lifts differ.
- Added to Loading, headless, whole map, three runs on a loaded machine: 603, 484, 486 ms of 7855, 6255, 6438 ms of the prop step; 1036 prop tops, 0 made late.
- Memory of split meshes: 0 MB for entrance and house models here (80 models, 110 meshes, none has two surfaces; PropsAhead split none). Space-icon and hand-placed house files were not run; by file headers all model files the data names have 100 multi-surface meshes of 6.1 MB attributes, creatures included, which never pass there.
- Fresh Sonnet review of the props diff at `80cebd332a`: land; check `tests/prop_tops_ahead_smoke.gd`. Open: a rolled piece (wrecked cart) still reads its faces in play and the smoke cannot see it; the smoke skips `_want_room`, `_bridge_look` and a sliced `prepare_some`.
- Not run: any drawn walk. Next: gate and hand over the props alone, then the walls.

## Props: costs asked by Performance, 2026-12-23

- Loading +484 to 603 ms (above): accepted for now by Performance, a cost to win back. Counted: 1036 sets of flat heights read in Loading (prop shapes, 535 models, town pieces, house parts), 139 prefabs. The logs do not split the time by kind or count the underlying reads; not measured.
- Still read in play: the rolled cart only (`cart`, look `wrecked`, the one `roll` in `data/props/rules.json`). `FloorClear.turned_tops()` reads its faces, about 6,000 triangles: first time per cart mesh 2.4 to 3.7 ms, each later placement 0.5 to 0.9 ms; a whole placement 0.6 to 1.1 ms (headless, three runs).

## Walls, 2026-12-23 (fixer, Sonnet)

- One timer run on the old wall code (props tip `5a389a7bd6`, headless): in the second Bree pause (frame 2851, room 117080) the cache let go `space:bree` storey -1 (frame drawn: `space:bree`, storeys drawn [0]; a storey of the drawn frame, not a drawn storey). All 22 tiles of Bree were dropped and 4 (95 sides) made again in that frame: 293 ms on a loaded machine (22.4 ms in the run of 2026-12-22). Cause proven.
- Branch `perf/205-wall-release`: the props tip merged, no conflicts. `side_release_smoke.gd.uid` was missing, added.
- First review (fresh Sonnet, `20daa1195a`): do not land. A release from inside `switch_frame` (`put_away` then `trim`) was ignored while the left frame still read as drawn, and a frame left with no cache entry got no release: walls and cave shell stayed.
- Fixed in `1439a2b100`: a release and a leaving are only noted; `SideDraw.drop_unkept()` applies "drawn or cached" from `_process`. Registry row `side.tiles_kept` owner updated. `side_draw_smoke` calls it after `drop_all`.
- Green: side_release, side_draw, side_fill, frame_cache, frame_state, scripts_compile, architecture. `side_release_smoke` red on the old code (6 checks) and on the first fix (2 checks).
- Second review (fresh Sonnet, `1439a2b100`): land; check `tests/side_release_smoke.gd`. Minor: two switches between two `_process` calls leave the middle frame's hidden tiles until its next release or visit (memory only); the smoke waits a frame between the put and the switch.
- Not run: any drawn walk, so ticket-1 for `side_draw.under_body` is open. Memory held by kept hidden tiles not measured.

## The pause on arrival in Bree (44 ms drawn): what is known, 2026-12-23

By reading this ticket and the logs of the two headless timer runs. Nothing was changed for it.

- The drawn figure: `side_draw.under_body` 44 ms on arrival (main cold, walk of 2026-12-22, the undisturbed run). Neither wall fix since then touches it: the release fix acts on tiles thrown away, and arrival builds its tile for the first time.
- What runs: `draw_under_body` builds the one missing tile under the body (`space:bree`, storey 0, 25 sides) whole in one frame, outside the slice, by design (FIX.1190).
- Run of 2026-12-22 (headless): 16.6 ms, sides 14.8; inside them materials made on first use (`wall_finish`) 6.2, corner posts 2.9, foundations and frames 1.7, panels 1.5.
- Run of 2026-12-23 (headless, loaded machine, same tile, same 25 sides): 261 ms, `_add_kits` 249; inside it level making (`with_levels`, 8 calls) 54.7, `material_for` 17.1 (95 calls), `wall_finish` 14.4 (24), `join_corner` 8.8, `planned_panels` 6.6, `mask_of` 5.6, `wall_bed` 3.7, `add_course` 3.1. The timers nest, so they do not add up, and most of the 249 ms is in none of them. Not comparable with the first figure: the machine was loaded and nothing says which caches were warm.
- New in the second run: level making (PERF.36's) sits inside this frame. The first run's split did not name it.
- Proposed and not built: B (house finishes made in the tile's slices, `makes_of`, instead of in the upload) and C (one stone and one timber material for corner posts and foundations). By the first run's figures they leave about 8 to 10 of 16.6 ms headless.
- Not known: how the 44 ms drawn divides (a headless run uploads nothing to the card), and where the unnamed part of the second run goes.
- A next step would need the timer run on a quiet machine, twice, and a drawn walk. Waits for Performance's word.

## Walls: the frame line of the proof run, 2026-12-23

Performance accepted it as proof. The figure to keep for this pause is 22.4 ms, from the quiet run of 2026-12-22. The 293 ms of this run is the loaded machine and is not a gain to quote.

```
ZZ t=120064 frame=2851 LETGO space=space:bree storey=-1 active=space:bree drawn_storeys=[0] cache_keeps_storeys=[] slot=254 tiles_dropped=22 room=117080
ZZ t=120064 frame=2851 RELEASED space=space:bree storey=-1 drawn=space:bree storeys=[0] tiles=22 by=["_release", "evict", "build_ahead", "build_next_ahead", "stream"]
```

## Note 2026-12-27

User's walk on the laptop, 2026-12-27, with named timers: crowd 16-102 ms in the steps where people arrive (frames 16434, 16635, 17000, 17379) and 15-58 ms in frames just after; link.read.room_chars 49 and 66 ms in two of them. The user: 'mobs processing -> has to be improved, cached, sped up'. By reading only: RoomOccupantsBodies gives up to 2 bodies a frame, each built new on arrival. Frames: laptop storage/perf/step-timers-1226/frames-walk.jsonl.

## Note 2026-12-29

2026-12-29, user's live play in Bree (room 117076, 63 min after start, fog on): frame 207704 took 3648 ms, side_draw.under_body 2869 ms of it (session 171, after.other 90, step.land 65, crowd 55); main thread ran 3422 ms, blocked 191 ms, longest on the disk 143 ms. Far above the 44-98 ms measured so far; cause not known. The user felt no freeze; the log then says the window was not seen (that rule needs the keyboard to be elsewhere). The seven play_compile rows pasted beside it are all specialization, none draw or surface. Log excerpt only; the machine and build are not known.

## Note 2026-12-30

Walls under the body, branch perf/205-under-body-1230 @ 05bcfd4282, handed over 2026-12-30. Cause: a find or a first visit changed 2 or 3 of a tile's 30 to 50 walls, and up to four whole tiles were let go and built again in one frame. Now the tile stands and only the changed walls are built again: under the body at once, elsewhere wall by wall in the slice. Headless on the rented machine, one run each at 0027357842, worst side_draw.under_body frame per step: room 117080 484 to 25 ms, 117611 185 to 20, 117079 171 to 13, 117613 165 to 14, 117610 94 to 15. 474 walls equal to newly built ones. Not better: the first arrival by jump, where the tiles are built for the first time (349 ms before; 717, 320, 323 after). No drawn walk yet. Still open here: people arriving in the room, 16 to 102 ms.

## Note 2026-12-30

The same probes on the final runtime code (3ed3af8aa6; the handed-over tip changes no runtime file after it), headless, one run: worst side_draw.under_body frame per step 117080 20 ms, 117611 18, 117613 14, 117079 12, 117610 9 (before: 484, 185, 165, 171, 94). The first arrival by jump still builds its tiles whole: 321 ms. Same picture: 474 walls in every room visited, none differs from newly built ones.

## Note 2026-12-30

People arriving, branch perf/205-people-list-1230 @ 555be682b1, handed over 2026-12-30. Two causes. The inventory drew its list of the room's people again on every message about anyone there and on every update of a group member, also while closed: about 50 of 107 ms when ten arrive in one frame. Every layout of the room asked several times for everyone whether the name is a keeper's and held it against all known keepers. Now a closed inventory draws nothing and an open one once a frame; a room without a keeper's place does not ask, others look up the name's own words. Headless on the rented machine, same base, one run each, ten people in one frame, add/update/remove: 107/54/77 to 36/6/9 ms; with keepers' places 106/52/78 to 41/6/14. Everyone stands where they stood; 0 of 1178 names differ. Left for ten arrivals: two bodies about 3.5 ms each, ten layouts about 10 ms together. Not met: 33 ms a frame. No drawn play on the laptop yet. Still open here besides: the first arrival (walls about 320 ms, step.bounds about 170 ms).

## Note 2026-12-30

First arrival in a town: perf/205-wall-frames-1230 @ 16ef1bb4bf handed over. A kind of beam in a timber frame is worked out once and kept while the walls are drawn. Bree's 188 frames 717 to 395 ms, same points and faces; arrival frame at 117078, headless, median of seven pairs 366 to 313 ms. Tried and dropped: frames made ahead on workers (perf/205-first-arrival-1230): working out what to order cost 114 ms on the main thread and the whole frame grew. Left in that frame: room panel's first use 55 to 90 ms, surround 20 to 30. Owed by the review, not blocking: a test that asks one piece for two of its files.

## Note 2026-12-30

Correction to the first-arrival figure of perf/205-wall-frames-1230: 366 to 313 ms was measured with a brand-new explorer (--discovery), who has one room drawn. Repeated with the whole map known, room 117078, headless on the rented machine: arrival frame 275, 277, 297, 307 ms before (median 287), 235, 248, 254 ms after (median 248); walls under the body 187 to 151 ms. Four runs before, three after: the fourth run after ended with signal 11 while the main thread built a cave mesh in the start room (CaveShellMeshes.add_batch, GpuReadback.add_shown), before the walk to Bree and in code the branch does not touch; it looks like the engine's headless fault of FIX.2257, not proven.

## Note 2026-12-30

Arrival surroundings: perf/205-surround-ask-1230@27f4d01483 handed over. The rock and shell questions ask the land file's header: Bree 13.7 -> 0 ms, Grey Havens 23.0 -> 0 ms, way out in sight 5.1 -> 0.1 ms (headless, fast machine). The whole arrival frame shows no gain yet (Bree about 290 ms, Grey Havens 148 ms); left there: doorways, the first sky read, the rooms loop.

## Note 2026-12-30

The equipment figure (equipment window and an examined player's card) builds its body in one frame: 87 to 259 ms on the rented machine headless, against 1 ms for its cells and pictures (probe/doll-split-1230). set_body() loads the sharp-textured model file, builds the rig and binds the clips at once. It fits the four unnamed 260 to 930 ms frames of the laptop at the inn; not proven there, the frame has no scope name. Next: load the model file ahead on a worker, build in steps, name the scope.

## Note 2026-12-31

The equipment figure, branch perf/205-figure-ahead-1230, not handed over yet. The equipment window's figure, the profile editor's and the roster's are made in the steps the world's bodies are made in (BodyMaking, out of RigPool): file on the reader thread, head ties and the skin's reading on workers. tools/figure_preview_probe.gd, 12 bodies, headless on the rented machine, one run each: longest stall per figure 82 to 267 ms on main dd87acf460, 7.4 to 11.4 ms at 10995483de. The first figure of a run still costs 170 ms: the shared animation library, read once; in play the world's people have usually read it. A figure now appears about 25 to 40 frames after it is asked for (6 before). Corrects the note of 2026-12-30: the file itself was 3 to 4 ms, the head ties 80. No drawn run yet.

## Note 2026-12-31

2026-12-31: the equipment figure, perf/205-figure-ahead-1230 @ d6b2d96792, handed over. Gate passed, 13 of 13 smokes. figure_stage_smoke had failed once in a shared process: profiles_smoke before it reads 39 of the 40 bodies, so none was left unread for the check; proven by running the two in that order, and the test now has a process of its own. Left: a look and a play log on the laptop; the first figure of a run still takes 170 ms.
