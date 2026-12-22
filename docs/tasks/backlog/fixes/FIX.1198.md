---
id: "FIX.1198"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A tour that meets a made-for and a notable mob reads no body after the Loading step"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "rig_pool smoke: close returns without a main-loop turn"
deep_check: "a tour meeting a made-for and a notable mob: after_ready stays 0"
landed: "56496e7b81b7 2026-12-17"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
review: {"reviewer": "independent reviewer (not named)", "day": "2026-12-17", "sha": "094e3f4fec", "verdict": "land", "check": ["kit_load_smoke", "architecture_smoke"], "source": "<storage>/reviews/loading-next-1217-review.md", "landed": "56496e7b81b7 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1198 — Delete RigPool's second read path (load_threaded_request); bodies come from the Loading step
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Skip
the 4Gb, just make sure we always preload all models" (all quotes: [the plan](../../../plan/loading-track.md)). Found by
the independent review of FIX.1196 (2026-12-16, finding 7): `RigPool._advance` reads bodies with its own
`ResourceLoader.load_threaded_request`, a second read path in the worker pool's low lanes beside KitLoad's reader.
Outcome: since PERF.127 the Loading step keeps every shipped body and animation library (the creatures and animations
folders of the release), so RigPool finds each body in the resource cache. Its own threaded read is a second path that
should never run; delete it: RigPool takes a body from KitLoad (kept, so already in), and a body KitLoad does not have
counts as a read after the step and goes through `KitLoad.Reader`. Excludes the shader warm-up.
Depends on: FIX.1196, PERF.127.
Constraints: ADR 0404, ADR 0019; FIX.1196's rule that the main thread never waits on the reader (body files carry
animation libraries, whose read needs a main-loop turn).

Fact and owner: model.kept / `src/runtime/render/kit_load.gd` (the one reader); RigPool keeps only its pacing.

## Acceptance

- No `load_threaded_request` left in `src/` for model or body files; the architecture smoke forbids it.
- `after_ready` stays 0 on a tour that meets a made-for mob and a notable mob.
- RigPool's `close()` returns without waiting for a read under way.
- Unchanged: RigPool's pacing (bodies built a few a frame), its give-up after `LOAD_FRAMES`, and the generic body
  when a read fails.
- Failure case: a body file missing from the release (or unreadable) gives the generic body after `LOAD_FRAMES`, one
  warning naming the file, and no hang; the smoke feeds a path that does not exist.

## Validation

- Fast: rig_pool smoke with a real reader and an animated body file: close returns without a main-loop turn; the
  missing-file case gives the generic body.
- Deep: a tour that meets a made-for and a notable mob, `after_ready` read from the explorer's counts.

## Decisions and evidence

- Review: `<storage>/reviews/loading-preload-1216-review.md`, finding 7; re-review section (d)
  (`<storage>/reviews/loading-preload-1216-rereview.md`); engine lines in FIX.1196.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: fix/loading-next-1217
Implemented: RigPool's "load" state takes the body from `KitLoad.loaded()` (in memory, or asked of KitLoad's one
Reader); it gives up on `KitLoad.failed()` (a missing or twice-unreadable file) at once or after `LOAD_FRAMES`, with
one warning naming the file; `close()` waits for no read. No `load_threaded_request`/`load_threaded_get` is left in
`src/`; the architecture allowlist's kit_read, model_read and blocking_load rows for rig_pool.gd are gone, so the
smoke forbids a second read path everywhere but kit_load.gd. Comments in rig_pool.gd deleted.
Validation: kit_load_smoke rig_pool_reads_through_kit_load() (a real Reader and an unread body: the pool asks
KitLoad, close() takes no main-loop turn; a path that does not exist is given up at once; a body that never arrives
after LOAD_FRAMES), figure_pool_smoke (pacing, spares, caps unchanged), architecture_smoke, occupant_bodies_smoke,
zone_models_smoke, exit_teardown_smoke. Deep: walls tour, Laptop warm, with "a young ranger" (made_for) and
"Gandalf the Grey" (notable) in the room after each leg: both bodied (Ranger_Meshy, Man_Wizard_Male_Meshy),
after_ready 0 (PERF.127's Handoff).
Next action: land with fix/loading-next-1217
Blockers / unverified: none

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: 094e3f4fec. It contains the landed commit 56496e7b81. Verdict: LAND, acceptance "met". The review covers PERF.127 (the models loaded at start) as well. Original: <storage>/reviews/loading-next-1217-review.md.

## Independent review 2026-12-17 · 094e3f4fec · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- day: 2026-12-17
- sha: 094e3f4fec
- verdict: land
- check: kit_load_smoke, architecture_smoke
- source: <storage>/reviews/loading-next-1217-review.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
