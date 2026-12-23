---
id: "FIX.1582"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "fix-1582-1594"
verification: {"scenario": "forest_filler_smoke is green on a quiet and on a busy machine, from a spent frame slice"}
topic_plan: "self"
fast_check: "forest_filler_smoke"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "f56afa2fe25a", "verdict": "land", "check": ["forest_filler_smoke"], "source": "<storage>/topics/stabilize-1223/FIX.1582-1594-review.md", "topic": {}, "recorded_by": "aa51eeb8-df2a-4007-9068-aca6ad7669a9"}
implementers: ["aa51eeb8-df2a-4007-9068-aca6ad7669a9", "fix-1582-1594"]
stage: "handed-over"
branch: "fix/1582-1594-forest-filler-1223@f56afa2fe25a6324682c084a3ded547f1e284773"
worktree: "fix-1582-1594-8785ad"
stage_note: "PLEASE LAND sent"
assignment: {"session": "aa51eeb8-df2a-4007-9068-aca6ad7669a9", "name": "fix-1582-1594", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1582-1594-8785ad", "branch": "fix/1582-1594-forest-filler-1223@f56afa2fe25a6324682c084a3ded547f1e284773", "started": "2026-12-23T20:36:57Z"}
---

# FIX.1582 — Forest chunks posed on a worker differ from chunks built at once (forest_filler_smoke red on main)
## Goal and scope

Request: the coordinator, 2026-12-23: forest_filler_smoke red on main 0206afb274, worker-posed chunks differ from at-once chunks.
Outcome: find whether the worker poses other trees; if it does not, the smoke compares finished work only. No game code changes.
Depends on: FIX.1594 (the same fault, one commit)
Constraints: PERF.14 14a: a chunk posed on a worker equals the chunk built at once.

Fact and owner: none changed

## Acceptance

- The smoke tells apart another tree from a chunk that is not finished, and the worker's band equals the band built at once.
- The comparison is not weakened: same layers, poses, counts and totals.

## Validation

Fast and deep: `forest_filler_smoke`.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Red on main 2026-12-23

Test: tests/forest_filler_smoke.gd. Red on main 0206afb274 (source B: map tier, arch, coordinator). Failing: 'Chunks posed on a worker are the chunks built at once: 1000 rounds, 503 layers (205 on the worker)', with differing fangorn tree counts (trees_1119_ancient_giant 235, broad_oak 235, beech 117, m1121_dead_spreading 114 against different numbers). Worker-posed chunks differ from at-once chunks. Related: FIX.1502 (needs-verification) names this test as deep check.

## Cause

One fault with FIX.1582/1594. The 1000 rounds ran inside one frame; take_posed() takes chunks only within the frame's shared slice, so after it was spent the rest took nothing. Red logs of 2026-12-23: 373 and 414 of 503 layers, none that differs from the at-once build. The worker poses the same trees. The smoke now starts from a spent slice and waits over frames. Fix f56afa2fe2, test only. Found beside it: FIX.1606.

## Independent review 2026-12-23 · f56afa2fe25a · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: f56afa2fe25a
- verdict: land
- check: forest_filler_smoke
- source: <storage>/topics/stabilize-1223/FIX.1582-1594-review.md
- recorded_by: aa51eeb8-df2a-4007-9068-aca6ad7669a9
