---
id: "PERF.141"
kind: "perf"
status: "superseded"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "After a relocation to Bree 117089 and to forest 6321 the arrival view shows only when shells, ground, props, grass chunks, ring-0 land tiles and the land mask of the arrival ring are done; the hold is measured and the long frames after it are gone (Bree 9.6 s and forest 18.1 s of fill after Play today)", "scenario": "A relocation never shows an arrival room that is still being built"}
fast_check: "Smoke: after a headless relocation the arrival ring has no pending stage when the view shows (with PERF.137's SideDraw.waiting check)"
deep_check: "The study probe, Bree and forest legs, cold and warm, Full and Laptop; the hold length reported"
topic_plan: "docs/plan/loading-track.md"
closed: "2026-12-18"
---

# PERF.141 — A relocation holds the view until the arrival ring is built, as the Loading step holds the spawn
## Goal and scope

Request: the user, 2026-12-17: "Are there any other parts, that we do not load, preload and fully draw on the main thread? What about all the proceduraly generated models? Can we also prepare them beforehand?" and the standing goal "I want everything to be loaded before we actually let player in"; then, on the study's list: "File all as tickets, go one by one, though start with the minimap!" (the minimap ticket is filed separately; this ticket is the next one on the list, one by one). Plan and earlier words: [the loading plan](../../../plan/loading-track.md). Study: indemma-knowledge `studies/loading-1216/runtime-built.md` (raw runs `<storage>/loading-1216/runtime-built/`; one cold and one warm run of the three-leg tour: halls from room 1, relocation to Bree 117089, relocation to forest 6321; Full preset, Forward+, test machine under a running bake, so main-thread times are a loaded desktop's and the laptop is 2-3 times slower).
Outcome: On a relocation (recall, portal, tour jump) the view stays on the hold until the arrival ring is built: room shells, ground and dressing, props, cover and grass chunks, ring-0 land tiles, the land mask and the minimap image, built at full budget as the Loading step does for the spawn. Includes the first open of the cave store, which costs one 684 ms frame (`cave_shell`, cold) even on the Bree relocation: open it in the Loading step (or at the hold's first frame) instead of in play.
Depends on: PERF.137 (side tiles at the arrival; this ticket is the rest of the arrival ring, share one hold), PERF.140 (to size the hold), the minimap ticket filed from the same list (the minimap image is built before the view shows there; link it here when its id is known). Related: PERF.36 and PERF.129 for what makes the hold short later.
Constraints: ADR 0404 (the Loading step, models and constructed-rooms caches); ADR 0328 (the game reads binary only); ADR 0242 (one start line, the warm-up gate stays); the frame budget's command and transcript priority stays. Forbidden: a hand list of models or kinds (the list comes from the release's asset list and the kind tables), a timing assertion in a test (timings are measured; tests guard counts and states), a raised slice or ratchet, a second cache beside KitLoad/ModelMeshes. One hold owner for a relocation, shared with PERF.137: never a second hold beside it. Walking is not held. Keep ADR 0404's "shaders may finish after Play, models may not".

Fact and owner: when a relocation's arrival view shows: the start monitor / relocation owner that PERF.137 names (new row "arrival view ready" owned by that one monitor); the ring's stages stay with their owners (`MapWindow`, `RoomLadder`, `MapTerrain`, `WorldTerrain`, `CoverClutter`, `Ring0Tiles`).

## Acceptance

- On a relocation the arrival view shows only when the arrival ring's shells, ground, props, grass chunks, ring-0 land tiles and mask are built; after the hold, the window is quiet: no `room.shell`, `props.nodes`, `room.ground`, `cover.settle` frame over 30 ms for the ring's rooms. Today Bree needs 9.6 s (16.4 cold) and the forest 18.1 s (17.7) after Play until the window is quiet, and in the forest 11 of 12 steps came before the last one was done (step median 1.0 s, worst 5.4 s).
- The hold's length is measured on the study's tour and stated in the ticket (Full, warm and cold, and Laptop); it replaces the 9-18 s of build-after-view; the study's size estimate is 1-2 days on top of PERF.137.
- The relocation frame's 606 ms `step.land`, 218 ms `view.minimap` and 107 ms `terrain.rings` (one 1.3 s frame at the spawn's relocation) no longer land after the view shows; the 684 ms `cave_shell` first open is gone from play on the first relocation that opens the cave store, cold and warm.
- The hold shows progress (the Loading step's style) and a command or transcript line still arrives during it.
- Unchanged: walking, the pictures of the same rooms, memory within the budget of ADR 0404.
- Failure case to show: a relocation to forest 6321 on Full cold with the warm-up still running: the view appears only with the arrival ring complete, and the first 12 steps after it show no frame over 100 ms from building.

## Validation

- Fast: a smoke that starts the world headless, relocates to a target and asserts the state when the view shows: the arrival ring has no pending stage (counts, not times); with PERF.137's `SideDraw.waiting()` check in the same smoke.
- Deep: the study's probe, legs Bree and forest, cold and warm, Full and Laptop: owners and long-frame logs before and after; the hold's length reported.

## Decisions and evidence

- 2026-12-17 (the Performance session, FEAT.664): folded into FEAT.664 as slice 5 (the ring and the arrival hold), the same work under ADR 0428 (rooms as baked chunks); continue there.

- Study inventory rows 1, 2, 6, 8, 12 and recommended order step 5: "hold the view (as the spawn already is, inside the Loading step) until the arrival ring's shells, ground, props, cover chunks, ring-0 tiles, mask and minimap are done; build them at full budget then ... it turns the 9-18 s relocation fill into a short hold of measured length." Item 8 of the user's list (the 684 ms cave open) is folded in here.
- Priority P1: serves goal 5 and "everything loaded before we actually let player in".
- 2026-12-17, PERF.148 (branch perf/room-build-1217): the hold owner exists for the window's rooms: `MapWindow.holds_arrival()` and `note_building()` hold the view through `ViewHold` (a camera of cull mask 0 following the game's) from `Building PLACE` to `Built PLACE` at the start and on a relocation, never on a step (a step ends it, as do a fight or an enemy online, 10 s and the window leaving the tree); the fill runs at `FrameBudget.FILL_MOST_USEC` meanwhile (fact `view.arrival_hold`). The rest of the arrival ring (ring-0 tiles, mask, minimap, cover chunks, the cave store's first open) still finishes after the view shows: extend this hold's condition, never a second hold.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/runtime-built-1217)
Implemented: nothing yet
Validation: none
Next action: refine the hold's owner together with PERF.137's; measure the ring's build at full budget
Blockers / unverified: none
