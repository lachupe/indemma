---
id: "FIX.1198"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A tour that meets a made-for and a notable mob reads no body after the Loading step"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "rig_pool smoke: close returns without a main-loop turn"
deep_check: "a tour meeting a made-for and a notable mob: after_ready stays 0"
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

Updated: 2026-12-16 (CET)
Commit: ticket only (fix/loading-preload-1216)
Implemented: nothing yet
Validation: none
Next action: delete RigPool's load_threaded_request path; take bodies from KitLoad, reads after the step through KitLoad.Reader
Blockers / unverified: none
