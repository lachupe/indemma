---
id: "PERF.142"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Compare Adaptive terrain main-thread work and time to ready with identical cuts and geometry. No mesh topology built on the main thread for ordinary runtime tiles."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare tile arrays, seams and empty detection. Exercise cancellation, shifted windows and replaced grounds in ring0 smoke tests."
deep_check: "Check Adaptive arrival and walking, unchanged terrain geometry, main-thread time, readiness and GPU upload separately."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "6dcf8b93-6b54-4f01-84b5-ab0b2cac9c99", "Near terrain (Performance)", "Performance neighbours"]
landed: "7eb30d0d6256 2026-12-27"
landed_work: "7eb30d0d6256"
review: {"reviewer": "reviewruntime", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "7eb30d0d6256", "verdict": "land", "check": ["ring0_tiles_smoke"], "measured": "Arch synthetic cliff 225 tiles with 43 refined. 814 checks. Main-thread work 271.12 to 2.43 ms, total worker readiness 128.21 ms with explicit drains. Pending step 0.17 ms main and 5.54 ms to ready. Landing gate passed.", "remaining": "Adaptive in-game GPU upload and first visible forest frame unmeasured. Extra shader comparison fails identically on main under FIX.1439.", "source": "<storage>/topics/performance-laptop-1226/spatial/build/reviewruntime.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "7eb30d0d6256 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Adaptive in-game GPU upload and first visible forest frame unmeasured. Extra shader comparison fails identically on main under FIX.1439. \u00b7 planned: measurement \u00b7 Compare Adaptive terrain main-thread work and time to ready with identical cuts and geometry. No mesh topology built on the main thread for ordinary runtime tiles."
---

# PERF.142 — Ring-0 land tiles from the bake; zone map built in the Loading step
## Goal and scope

Request: the user, 2026-12-17: "Are there any other parts, that we do not load, preload and fully draw on the main thread? What about all the proceduraly generated models? Can we also prepare them beforehand?" and the standing goal "I want everything to be loaded before we actually let player in"; then, on the study's list: "File all as tickets, go one by one, though start with the minimap!" (the minimap ticket is filed separately; this ticket is the next one on the list, one by one). Plan and earlier words: [the loading plan](../../../plan/loading-track.md). Study: indemma-knowledge `studies/loading-1216/runtime-built.md` (raw runs `<storage>/loading-1216/runtime-built/`; one cold and one warm run of the three-leg tour: halls from room 1, relocation to Bree 117089, relocation to forest 6321; Full preset, Forward+, test machine under a running bake, so main-thread times are a loaded desktop's and the laptop is 2-3 times slower).
Outcome: Two moves. (1) The ring-0 land tiles with their room cuts come from the bake as ready meshes (`Ring0Tiles.build_step`: 38 tile meshes in view, 2.2 MB, about 58 KB a tile, 0.33 s forest, worst 17 ms) instead of being built as the player moves. The land mask (owned/base, discovery) and the detail textures stay live and are built around the arrival before the view shows (PERF.141). (2) The zone map image (`ZoneController.keep_map`, areas tint: 393 ms one frame, cold, on the first frame it shows) is built in the Loading step on the worker and kept (about 0.02 GB). Note: the minimap image is the separate minimap ticket (filed from the same list: link it here when its id is known); this ticket covers the zone map only where that ticket does not.
Depends on: PERF.141 (the mask at the hold), PERF.128 (same bake route for ready meshes), the minimap ticket (zone map in the Loading step only if it is not covered there). A coordinator bake lands the tiles.
Constraints: ADR 0404 (the Loading step, models and constructed-rooms caches); ADR 0328 (the game reads binary only); ADR 0242 (one start line, the warm-up gate stays); the frame budget's command and transcript priority stays. Forbidden: a hand list of models or kinds (the list comes from the release's asset list and the kind tables), a timing assertion in a test (timings are measured; tests guard counts and states), a raised slice or ratchet, a second cache beside KitLoad/ModelMeshes. ADR 0140 (workers do not bake; the coordinator's package bakes it). The bake step reads and writes pieces in the store (Bake reshaping goal 7): new tile records go in as a piece family, not a side file. Live state (discovery mask, drawn rooms) stays live.

Fact and owner: land near the player: `WorldTerrain.follow`/`update_mask`/`_process`, `Ring0Tiles.build_step`, `GroundTextures.update_detail`, `LandBake` (new: ring-0 tile record, one bake writer, the runtime builder deleted). Zone map: `ZoneController.keep_map`.

## Acceptance

- No ring-0 land tile is built on the main thread after Play in the study's tour (today 169 nodes / 38 meshes / 2.2 MB in the forest; `land.ring0` 0.33 s in the forest); they are read as ready meshes with the room cuts. The Land family (`land`, `land.ring0`, `land.detail`, `step.land`, rings: 3,506 ms a tour warm, 1,918 ms in the forest, worst 46 ms) loses the tile share and its worst frames; the numbers before and after are in the branch.
- The relocation's 606 ms `step.land` frame is split: the mask and detail are built at the hold (PERF.141), tiles come from the bake, so no one frame carries them.
- The zone map is built before Play opens: the 393 ms `explorer.areas` frame on its first show is gone, cold and warm, and the Loading line counts it.
- A room edited or discovered since the bake keeps today's live path until the next bake; the pictures of the same land (Bree, forest, halls surroundings) stay the same, no seam at a tile edge.
- Memory: tiles in the pack, not kept for the whole world beyond what the rooms cache already holds (58 KB a tile in view; whole world not measured, measure it in the first step).
- Failure case to show: a relocation to forest 6321, cold: the land under the arrival shows its tile in the first shown frame with no `step.land` frame over 100 ms.

## Validation

- Fast: a contract check that forbids a runtime call of the ring-0 tile builder when a baked tile exists (ratchet to 0) and a smoke that the zone map exists after the Loading step.
- Deep: the study's probe cold and warm, before and after; pictures of land views in Bree and the forest; a coordinator bake (needs a named batch).

## Decisions and evidence

- Study inventory rows 2 and 13, recommended order step 6: "Land ring-0 tiles from the bake (a) and the zone map in the Loading step (b). Size: 1-2 days."
- Priority P2: part of goal 5 but behind PERF.138-141 in the study's ranking (land is rank 2 by cost, yet mostly per-frame upkeep that stays live); needs a bake, so it batches with the next one.
- Related: PERF.141, PERF.128, PERF.36, the minimap ticket.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/runtime-built-1217)
Implemented: nothing yet
Validation: none
Next action: measure the whole world's tile size; link the minimap ticket's id when known; design the tile record with the bake owner
Blockers / unverified: needs a coordinator bake to land

## Refresh 2026-12-22

The zone-map half is gone: it is made on a worker, PERF.144 (minimap and zone map ready before they show) is done, 82303cc70a. Only the land tiles near the player are left, and the track decides on them after the next laptop measurement.

## Spatial audit 2026-12-26

The user on 2026-12-26 asked to keep the remaining spatial proposals as tickets. Compare ready topology with sparse 18×18 halo masks derived from cuts.bin and topology prepared off the main thread. This comparison leaves the ready mesh acceptance in place. Ring0Tiles uses 32-unit tiles and the first room can shift the origin by eight fine samples on each axis. Key by absolute fine coordinates and alignment. The local four phases have 6,068 references to 5,506 distinct masks, about 249 KB before keys at 41 bytes each without deduplication. Use the shared plain lattice on a miss. Keep live house, room and discovery masks independent. Extend ring0_tiles_smoke and ring0_snap_parity_smoke with negative coordinates, four origins, seams, absent and disabled cuts, edits and settings. Compare pack size, mesh memory and movement frame tails against current cuts.bin and ready meshes. See docs/plan/performance-track.md spatial audit. The completed zone preparation remains separate.

## Measured 2026-12-26 (near terrain worker)

Trial branch claude/perf-near-terrain-1226-c3a5f5 (tools/perf142, MUST NOT LAND). Main 28ba318a07. RECOMMENDATION: do not bake near tiles. It gains nothing on the user's laptop. For the settings that do build them, a runtime-only change removes almost all main-thread cost. This changes ticket-1 (ready meshes read from the bake) and the fast_check, so it is the user's call. Measured, laptop (existing logs of 2026-12-26, no new run): near tiles exist only with Land mesh = Adaptive (WorldTerrain.ring0_cut_frame). The Laptop preset sets "2", the saved renderer.cfg holds "1", the measured walks were seeded with "2". No land.ring0 scope appears in any of them; `land` median 0.4 ms and `step.land` median 1.5-2.6 ms of a 143-166 ms step (base1/new1/new2; base2 208 ms). So near tiles are no part of before.flush or of a laptop step. Balanced, Full and unset configs are Adaptive. Measured, test machine (arch, headless, load 4-8; three runs agree): - Counts, current cuts.bin (88,490 bytes): the spatial audit was one quad off (a tile's inner quads start at quad_index + 1). Correct: 1,532 / 1,485 / 1,542 / 1,509 tiles for the four alignments, 6,068 references, 5,496 distinct masks, 225 KB at 41 bytes. - Live per tile: empty tile 0.50 ms (all in tile_cuts, max 0.8); tile with cliffs 1.41 ms median, 2.8 p95, 4.3 max (cuts 0.49 + arrays 0.91 + mesh 0.008). Dummy renderer: GPU upload not measured. - Adaptive walk east, 20 one-cell steps: a new column of 15 tiles every second step, 7.5 ms in plain land (Bree, halls), up to 19.4 ms in forest. Arrival (225 tiles): 115 ms halls/Bree, 180 ms forest, spread by the frame budget. Three ways against live, same tiles (main thread, arrival forest / Bree; extra files): | way | forest | Bree | step max forest | file | extra memory | | live (today) | 180 ms | 115 ms | 19.4 ms | - | - | | sparse baked mask | 66 ms | 0.2 ms | 11.9 ms | 297 KB (78 KB deflated) | the store, about 1 MB (inferred) | | ready topology from bake | 5.6 ms | 0.2 ms | 0.9 ms | 55 MB deflated, 318 MB raw, plus keys | 55 MB if held, less if read on demand | | topology on a worker | 1.2 ms | 0.3 ms | 0.13 ms | - | none kept | | native empty test + worker (recommended) | 1.0 ms | 0.3 ms | 0.14 ms | - | none kept | Worker ways: forest arrival ready 110 ms after the request without the empty test, 47 ms with it (238 ms of worker time). The empty test is cuts.get_region(19x19).get_data().count(0): 0.001 ms, 0 cliff tiles called empty of 6,068, 1,473 of 1,500 empty tiles skipped. Identity: all 6,068 stored tiles equal the live arrays; 600 negative-origin tiles 0 mismatches; 801 seams 0; all four alignments; 600 worker-built tiles equal main-thread ones. Edited cuts: the stored mask goes stale (a store would need the cuts.bin hash); cuts off: live is the plain lattice and the lookup must check it. Cuts change only with a bake; room edits do not touch them. Live mesh memory is the same for every way (mean cliff tile 1,078 vertices, 6,218 indices, about 30 KB, computed). If built (inferred design, not done): owner Ring0Tiles; add a facts.json row (none names ring0 tiles or cuts.bin); bake steps woken: none; ADRs touched: none. Jobs through GroundJobs, result dropped when ground or window shift changes. Checks: the empty test never calls a tile with a cut plain; worker arrays equal main arrays; a stale job is not applied; ring0_tiles_smoke and ring0_snap_parity_smoke stay. Baked alternative, not recommended: the step that writes cuts.bin would own a mask store; it wakes the land export and the release. Not measured: GPU upload, any laptop run with Adaptive (at the ticket's 2-3x factor a column would be about 15-60 ms, inferred), worker reads inside the running game.

## Trial code, 2026-12-26

The trial branch claude/perf-near-terrain-1226-c3a5f5 @ 585a372f0a was removed on the user's clean-up request. Its commits are in <storage>/topics/performance-check-1226/trials/claude-perf-near-terrain-1226-c3a5f5.bundle on the edit machine (git fetch FILE).

## Note 2026-12-27

User on 2026-12-27: “Go on with the runtime approach for sparse terrain.” Supersedes baking meshes. Keep the existing cuts and matching geometry. Check empty tiles, threaded results, changed windows and cancellation, and compare Adaptive main-thread costs. No new bake or preset changes.

## Independent review 2026-12-27 · 7eb30d0d6256 · reviewruntime

- reviewer: reviewruntime
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 7eb30d0d6256
- verdict: land
- check: ring0_tiles_smoke
- measured: Arch synthetic cliff 225 tiles with 43 refined. 814 checks. Main-thread work 271.12 to 2.43 ms, total worker readiness 128.21 ms with explicit drains. Pending step 0.17 ms main and 5.54 ms to ready. Landing gate passed.
- remaining: Adaptive in-game GPU upload and first visible forest frame unmeasured. Extra shader comparison fails identically on main under FIX.1439.
- source: <storage>/topics/performance-laptop-1226/spatial/build/reviewruntime.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Adaptive native trial 27 Dec

User requested continuing the native transition and spreading worker load. Trial 2679eabc43 on top of 4284761f1e, combined 20dd585c30. INDEMMA_NATIVE_TERRAIN=1 enables the optional batch path on the existing ground lane. Compare queue, lock, topology, take-up and submission separately. No default change. Build and timing held for release bake.

## Comparison approved 27 Dec

User confirmed “Yes! Unless I already confirmed.” Keep the C++ worker trial and compare time to visible terrain against fully prebaked geometry on Arch once the freeze lifts. No default change.
