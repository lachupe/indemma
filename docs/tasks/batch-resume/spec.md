# Batch recovery rollout

One owner takes a coherent set of tickets through one named landing package. On a failure, keep the verified work, fix the cause, resume the same package and land once its inputs and required checks agree. FEAT.326 supplies the existing resume path. Keep `bake/stale.py` as the single bake planner.

| Order | Ticket | Deliverable |
|---|---|---|
| 1 | [FIX.680](../backlog/fixes/FIX.680.md) | Protect referenced release snapshots and their parents. |
| 2 | [FIX.671](../backlog/fixes/FIX.671.md) | Resume a verified world-pack push safely. |
| 3 | [FEAT.391](../backlog/features/FEAT.391.md) | Read package status and earlier attempts. |
| 4 | [FEAT.389](../backlog/features/FEAT.389.md) | Pilot on three ordinary packages and record the outcome. |
| After three packages | [FEAT.392](../backlog/features/FEAT.392.md) | Publish one shared batch skill for Claude Code and Codex. |
| Follow-up | [FEAT.388](../backlog/features/FEAT.388.md) | Measure the edge export and prove cache parity. |
| Follow-up | [FEAT.390](../backlog/features/FEAT.390.md) | Profile the post-bake gate before revising test selection. |

The 2026-11-28 design review with the coordinator and Fable set this order. Codex supplies isolated implementation branches and the plain quick gate. The coordinator controls the test slot, actual bakes, landing and rollback. Existing gate, visual verification and user acceptance rules still apply. The first eligible package after the core changes land is the pilot. Expected speedups need comparable measurements.

## Pilot timings (FEAT.389, 2026-11-28)

Timings of the pilot (one bake each, the release including its verify and store push): s1128f c86f1db46 pre-gate 92 s, release 2797 s, post-gate 183 s; s1128g c52366bde gate fail 87 s, then pre-gate 126 s, release 2536 s, post-gate 180 s; s1128h 87ffdbec9 95 / 2469 / 202 s, from read, one attempt.
