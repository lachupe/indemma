---
id: "PERF.138"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "After Play opens a normal tour builds 0 far levels, 0 mesh copies and 0 nature pieces on the main thread; the long-frame owners kit.mesh and readback.source are gone", "scenario": "Cold start, then spawn, Bree 117089 and forest 6321: every model and nature piece the tour shows already has its far levels and copy"}
fast_check: "Contract check: after the Loading step ModelMeshes holds far levels and copies for every listed model and a later of() builds nothing"
deep_check: "The study probe cold and warm, Full and Laptop; owners and census before and after; pictures of the Dwarven Halls and Bree"
topic_plan: "docs/plan/loading-track.md"
landed: "82844ec0ef9d 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.138 — Far levels, mesh copies and nature pieces built in the Loading step on a worker (stop-gap before PERF.128)
## Goal and scope

Request: the user, 2026-12-17: "Are there any other parts, that we do not load, preload and fully draw on the main thread? What about all the proceduraly generated models? Can we also prepare them beforehand?" and the standing goal "I want everything to be loaded before we actually let player in"; then, on the study's list: "File all as tickets, go one by one, though start with the minimap!" (the minimap ticket is filed separately; this ticket is the next one on the list, one by one). Plan and earlier words: [the loading plan](../../../plan/loading-track.md). Study: indemma-knowledge `studies/loading-1216/runtime-built.md` (raw runs `<storage>/loading-1216/runtime-built/`; one cold and one warm run of the three-leg tour: halls from room 1, relocation to Bree 117089, relocation to forest 6321; Full preset, Forward+, test machine under a running bake, so main-thread times are a loaded desktop's and the laptop is 2-3 times slower).
Outcome: Every far level, mesh copy and nature piece, crown and clump of the models cache is built in the Loading step on a worker thread and kept, so no first sight of a model builds anything on the main thread. This is the stop-gap: PERF.128 then has the bake write the same meshes and the runtime builder is deleted. The Loading step's line counts them.
Depends on: PERF.127 (the Loading step and models cache; its worker list `ModelPreload.listed()`). Replaced by PERF.128 once that lands; coordinate so the builder this ticket extends is the one PERF.128 deletes.
Constraints: ADR 0404 (the Loading step, models and constructed-rooms caches); ADR 0328 (the game reads binary only); ADR 0242 (one start line, the warm-up gate stays); the frame budget's command and transcript priority stays. Forbidden: a hand list of models or kinds (the list comes from the release's asset list and the kind tables), a timing assertion in a test (timings are measured; tests guard counts and states), a raised slice or ratchet, a second cache beside KitLoad/ModelMeshes. Extend BarrierPreload's worker job (it already builds the barrier set on a worker) to the whole memo list instead of adding a second preload path.

Fact and owner: far levels, mesh copies and nature pieces: `tools/facts.py who far_levels`; owner ModelMeshes (`of/keep/derived/leveled`), `FarLevels.with_levels`, `GpuReadback.arrays`, `NatureMeshes`, `WallPieces`. Today these are built at first use on the main thread. Name the one writer in the same branch; PERF.128 later moves the writer to the bake.

## Acceptance

- Cold run of the study's tour: `kit.mesh` and `readback.source` total 0 ms of main-thread own time after Play (today warm 934 ms, cold 4,469 ms; Bree 603 / 2,958, forest 331 / 1,511), and the worst frames they cause (233 ms warm, 416 ms cold, forest) are gone from the long-frame log.
- The ModelMeshes memo is complete when Play opens: nature pieces 455 meshes / 62 MB (today 184 / 18 MB at Play, 335 / 42 MB after Bree, 455 / 62 MB after the forest), wall pieces and cave pieces (24 growing to 64) likewise; the memo does not grow during the tour.
- Memory at Play rises by no more than the study's estimate, about 0.5 GB (391 MB of model buffers copied plus LOD indices; nature pieces about 0.1 GB), and the start line names the figure.
- The pictures of the same rooms (Dwarven Halls, Bree) stay the same; the Loading step's own time and the start line's total are reported before and after (the step may grow; the study's models read alone are about 10 s of far-level builds for all 1,036 models, 5.9 ms median, 27 ms p95, 1.1 s max).
- The main thread never waits on the worker: the step's progress is shown while it builds, and a model evicted later is rebuilt by no path other than the file read (ADR 0404).
- Failure case to show: a cold start with the empty GpuReadback disk cache, then the relocation to the forest: no frame over 50 ms names `readback.source`, `kit.mesh` or `FarLevels`.

## Validation

- Fast: a contract check that after the Loading step `ModelMeshes` holds a far-level and copy entry for every listed model and nature piece, and that a later `ModelMeshes.of` for a listed key builds nothing (counts and states, not times).
- Deep: the study's probe `rb.gd` / `rb_run.sh` cold and warm, Full and Laptop; compare the owners table and the census before and after; pictures of the Dwarven Halls and Bree views.

## Decisions and evidence

- Study row 7 and recommended order step 1: "build every far level, copy and nature piece/crown/clump in the Loading step (extend BarrierPreload's worker job to the whole memo list from ModelPreload.listed()), kept (~0.5 GB)"; size 1-2 days; the bake path (PERF.128) 3-5 days plus a coordinator bake.
- Priority P1 (indemma-prioritize): serves goal 5 (performance track, Loading) and the user's "everything loaded before we let the player in"; it is the biggest worst-frame item the study found.
- Related: PERF.127, PERF.128, PERF.137 (side tiles use the same kit meshes), PERF.18 (shaders stay the other session's).

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/runtime-built-1217)
Implemented: nothing yet
Validation: none
Next action: extend the worker job to `ModelPreload.listed()` and the nature set; measure the Loading step's growth on the laptop
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
