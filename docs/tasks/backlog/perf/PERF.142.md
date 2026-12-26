---
id: "PERF.142"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Near terrain (Performance)"
verification: {"measurement": "Ring-0 tile meshes with their room cuts are read from the bake (0 built on the main thread after Play); the zone map image is ready when Play opens (the 393 ms first-frame cost is gone)", "scenario": "Walk and relocation in Bree and the forest: the land near the player is never built live"}
fast_check: "Contract check forbids the runtime ring-0 tile builder when a baked tile exists; smoke that the zone map exists after the Loading step"
deep_check: "The study probe before and after; land pictures in Bree and the forest; a coordinator bake"
topic_plan: "docs/plan/loading-track.md"
implementers: ["6dcf8b93-6b54-4f01-84b5-ab0b2cac9c99", "Near terrain (Performance)"]
stage: "in-progress"
branch: "claude/perf-near-terrain-1226-c3a5f5"
worktree: "perf-near-terrain-1226-c3a5f5"
stage_note: "Measure and compare; trial branch, must not land"
assignment: {"session": "6dcf8b93-6b54-4f01-84b5-ab0b2cac9c99", "name": "Near terrain (Performance)", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-near-terrain-1226-c3a5f5", "branch": "claude/perf-near-terrain-1226-c3a5f5", "started": "2026-12-26T19:32:29Z"}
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
