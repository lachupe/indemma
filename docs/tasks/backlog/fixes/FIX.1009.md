---
id: "FIX.1009"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6b1a84a80d8d 2026-12-09"
stage: "shots"
stage_note: "landed 2026-12-09; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1009 — Fresh install: the game lets the player log in while the first shader compile is unfinished, and nothing is drawn
## Goal and scope

The user, 2026-12-09 ~00:30, verbatim: "Hmmm, i did not finish compiling shaders the first time, but was allowed to login
into real game, while i was not able to see anything. Fresh install"

On a fresh install the first start compiles shaders (the warm-up, FIX.996 S10). Logging in to the real game was possible
before it finished, and the world was not drawn. Either the login waits for the warm-up (with its progress shown), or the
game draws what is ready and compiles the rest as it goes; never an empty world with no word why.

Answered by the second occurrence below: the release launcher, the edit machine, Mobile renderer.

## Second occurrence, 2026-12-09 01:02

The user, verbatim: "Started the app, i again was allowed to log in before the shaders were compiled"

Release 0.1.0 (code-2026.12.06-1), the edit machine, Mobile renderer, Intel ARL. The start before it (00:30) finished its
warm-up ("131 of 132 kinds shown ... 259 pipelines in 290.6 s") and froze at 00:39:37 (main thread stuck, music on); it was
killed, no clean exit. This start's log:

- "Shader warm-up: this start is proven warm (its stamp matches); the world is not held, 137 kinds after the view."
- "Pipeline cache: written every 64 MB it grows while this start lasts (the project's: 0.25 MB)."
- render.shader_warmup in long frames after the view (412 ms, 824 ms).

Likely cause, to prove: the warm stamp is written when the warm-up ends, but the pipeline cache only when it grows by
64 MB or at a clean exit; a start killed after the stamp leaves a stamp that says warm over a cache that is not, so the
next start skips the hold and compiles in play. The stamp and the cache must be one fact: "warm" only where the cache
that proves it is on disk.

## Acceptance

- On a fresh install, the player never stands in the real game with nothing drawn because the warm-up is still running.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (6b1a84a80d 2026-12-09 FIX.1009: changelog); not re-verified by picture.
