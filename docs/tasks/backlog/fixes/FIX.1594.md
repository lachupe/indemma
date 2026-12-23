---
id: "FIX.1594"
kind: "fix"
status: "open"
priority: "P3"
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
assignment: {"session": "aa51eeb8-df2a-4007-9068-aca6ad7669a9", "name": "fix-1582-1594", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1582-1594-8785ad", "branch": "fix/1582-1594-forest-filler-1223@f56afa2fe25a6324682c084a3ded547f1e284773", "started": "2026-12-23T20:37:07Z"}
---

# FIX.1594 — forest_filler_smoke fails on a busy machine: its 1000 rounds run inside one shared frame budget
## Goal and scope

Request: found 2026-12-23: the smoke fails on a busy machine because its 1000 rounds run inside one shared frame budget.
Outcome: the smoke waits for finished work over frames. No game code changes.
Depends on: FIX.1582 (the same fault, one commit)
Constraints: the comparison of FIX.1582 stays as strict as it was.

Fact and owner: none changed

## Acceptance

- The smoke is green on a quiet and on a busy machine.
- It starts from a spent frame slice, so every run has to cross frames.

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
