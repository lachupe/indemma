---
id: "FIX.1198"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A cold start's first figure comes with its room's walls"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "rig_pool smoke: close returns without a main-loop turn"
deep_check: "walls probe cold, figures leg"
---

# FIX.1198 — Figures' rig reads still wait in the pool's low lanes behind the cold warm-up (RigPool load_threaded_request)
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." (all four
quotes: [the plan](../../../plan/loading-track.md)). Found by the independent review of FIX.1196 (2026-12-16, finding 7):
FIX.1196 took KitLoad's reads out of the worker pool's low-priority lanes; `RigPool._advance` still reads bodies with
`ResourceLoader.load_threaded_request`, so a figure's rig on a cold start waits behind the warm-up's pipeline compiles.
Outcome: since FIX.1196/PERF.127 the Loading step keeps every body the zones and races name, so RigPool finds them in the resource cache and its own read counts as a read after the step. What is left: RigPool reads a body the list misses through `KitLoad.Reader` (one reader thread, off the pool); its `close()` abandons a
read under way instead of waiting for it (`load_threaded_get` at close waits today). Excludes the shader warm-up itself.
Depends on: FIX.1196.
Constraints: ADR 0404, ADR 0019; FIX.1196's rule that the main thread never waits on the reader (body files carry
animation libraries, whose read needs a main-loop turn).

Fact and owner: model.stand_in / kit_load.gd (the reader); RigPool's own pacing stays.

## Acceptance

- No `load_threaded_request` left in `src/` for model or body files; the architecture smoke forbids it.
- A cold start's first figure is not later than its room's walls (walls probe, figures leg).
- RigPool's `close()` returns without waiting for a read under way.

## Validation

- Fast: rig_pool smoke with a real reader and an animated body file: close returns without a main-loop turn.
- Deep: the walls probe cold on the test machine, figures' first appearance before and after.

## Decisions and evidence

- Review: `<storage>/reviews/loading-preload-1216-review.md`, finding 7; engine lines in FIX.1196.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (fix/loading-preload-1216)
Implemented: nothing yet
Validation: none
Next action: move RigPool's remaining read (a body the Loading step's list misses) to KitLoad.Reader
Blockers / unverified: none
