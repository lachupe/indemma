---
id: "FIX.1499"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Shader"
verification: {"test": "after build, rebatch and free of a chunk with a model kind that is not palette-drawn and has rank-fill poses, every clutter total equals the pieces its batches hold"}
topic_plan: "self"
fast_check: "a new smoke beside tests/cover_plan_smoke.gd (the fixer names it): totals against the batches' instance counts after each step"
deep_check: "none beyond the smoke; optional: one view after a long camera path reports the same totals as from a fresh start (FIX.1493's shot reply)"
review: {"reviewer": "fresh reviewer agent of the Shaders track (round 3)", "day": "2026-12-23", "sha": "349491be1e30", "verdict": "land", "check": ["cover_clutter_totals_smoke", "distance_dial_smoke"], "remaining": "both smokes not run in Godot yet", "source": "storage/topics/shaders-1221/batch-1223-review.md", "topic": {}, "recorded_by": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"}
implementers: ["Shader", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "mume-14"]
stage: "handed-over"
branch: "land/shaders-nobake-1223@24950b19b045ca0068cf96bba6973af3fcba9dbd"
worktree: "mume3d-counter-land"
stage_note: "PLEASE LAND sent 2026-12-23 11:30, no bake; gate 9 of 9"
assignment: {"session": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "name": "Shader", "machine": "archalpha", "worktree": "mume3d-counter-land", "branch": "land/shaders-nobake-1223@24950b19b045ca0068cf96bba6973af3fcba9dbd", "started": "2026-12-23T10:27:20Z"}
---

# FIX.1499 — Ground clutter's totals add every pose a chunk builds but subtract only the drawn ones, so they creep up and the clutter caps close early
## Goal and scope

Request: found by both reviews of FIX.1493 on 2026-12-22 (r1 by agent a448b36d, r2 by agent ab52acda, its finding 7: "the totals can drift above the drawn pieces ... over a session the totals creep up, and kind and model caps are reached earlier the longer the camera has moved; the printed totals can overstate the pieces actually drawn"). The Shaders track lead confirmed the arithmetic by reading src/runtime/world/cover_clutter.gd at origin/main 4d94045b67 the same day. It is filed apart from the Shader session's item (7) of 2026-12-22 11:13 (board message 921c79515d91): "The order-dependent budget is its own low-priority ticket, only if (2) holds; not in tonight's chain." That item is about thread order; this one is a count that depends on the camera's history.
Outcome: CoverClutter's totals count exactly the pieces its batches hold. Build, rebatch and free add and subtract the same number, so a chunk built and then freed leaves every total as it was, and the kind and family caps compare against what is drawn. Out of scope: which chunk reaches a cap first in thread order (the Shader's item 7), the caps' values, and the rule that a model mesh which is not palette-drawn draws no rank-fill pose.
Depends on: none.
Constraints: one count, decided in one place (AGENTS.md principle 1). The rule that drops a pose (batch_of's filter) and the count the caps read must be the same decision, made once; the likely root is to apply that rule when a pose is admitted in build_chunk, so a dropped pose is never counted. The `maxi(0, ...)` clamps at :399, :468 and :470 hide the drift today. With one count they never act; the fixer shows that with the test.

Fact and owner: dial.budget (owner src/shared/rooms/distance_dial.gd:budget), read by cover_clutter.gd; the totals are CoverClutter's own state, no new fact.

## Acceptance

- A chunk built and then freed, or rebatched, leaves `totals()` (each `family|mesh` key and each `all|family`) as it was before, also for a model kind that is not palette-drawn and has rank-fill poses.
- After any build or rebatch, `totals()[key]` equals the sum of `multimesh.instance_count` over that key's batches in `chunks`, and `all|family` equals the sum over the family's keys plus the admitted pieces of chunks still being built.
- A view's clutter does not thin out with the distance the camera travelled before it on the same surface: the caps close on drawn pieces only.

## Validation

Fast: a smoke beside tests/cover_plan_smoke.gd that builds, rebatches and frees chunks holding a model kind that is not palette-drawn with rank-fill poses, and checks the totals against the batches' instance counts after each step (the fixer names the file). Deep: not needed beyond the smoke; if a capture slot is free, one view reached after a long camera path reports the same totals as from a fresh start (FIX.1493's shot reply prints them).

## Decisions and evidence

- Lines at origin/main 4d94045b67, src/runtime/world/cover_clutter.gd:
  - build_chunk adds 1 to `all|family` per admitted pose (:348) and `by_mesh[key].size()` to the key (:357); the caps read these totals at :342-343.
  - batch_of (:406-410): `on = key.begins_with("clump|") or DialRanks.palette_drawn(mesh, null)`, `kept = poses.filter(on or custom.r <= 0)`, `instance_count = kept.size()`.
  - rebatch subtracts `instance_count` (:399) and adds `by_mesh[key].size()` (:404).
  - free_chunk subtracts `instance_count` from the key (:468) and from `all|family` (:470).
  - :207 (a chunk left out of `_wanted` mid-build) subtracts `by_mesh[key].size()` from `all|family`, which matches :348.
  - Only clear_all() (:167) clears the totals; refresh() calls it on a new surface, a new window origin or a new tier (:93, :127-135).
- DialRanks.palette_drawn (src/runtime/rooms/dial_ranks.gd:81-88) is false when any surface of the mesh is not a palette ShaderMaterial (r2: stand-ins use the stand_in shader; toned() re-shades only StandardMaterial3D surfaces).
- Within one build, the dropped fill poses already take room under the family cap (:343 reads a total that counts them).
- Not measured: whether such a kind stands at 5939 or anywhere in today's map. PERF.179's next proof run prints 5939's totals and caps through FIX.1493's shot reply.
- Reviews: storage/topics/shaders-1221/1493-review-r2.md (finding 7, R3-4) and 1493-review-r1.md.

## Handoff / resume

Updated: 2026-12-22 11:43 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: a fixer applies the drop rule once (at admission, or counts the kept poses everywhere) with the smoke above.
Blockers / unverified: whether any kind on today's map is affected (see evidence).

## Independent review 2026-12-23 · 349491be1e30 · fresh reviewer agent of the Shaders track (round 3)

- reviewer: fresh reviewer agent of the Shaders track (round 3)
- day: 2026-12-23
- sha: 349491be1e30
- verdict: land
- check: cover_clutter_totals_smoke, distance_dial_smoke
- remaining: both smokes not run in Godot yet
- source: storage/topics/shaders-1221/batch-1223-review.md
- recorded_by: a0f3e61f-8aa3-52d3-afe6-f36ffda03312

## Note 2026-12-23

2026-12-23: the branch's tip is 3ea01dc6e8, one rename (a local variable) after the reviewed 349491be1e. Acceptance line 2 now reads: totals()[key] and all|family equal the pieces in their batches plus the admitted pieces of chunks still being built (review round 3): the key total moves at admission like the family's, so both caps see an unfinished chunk.
