---
id: "FIX.2292"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "A room built at once leaves no waiting entry"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "d4efbea5450e", "verdict": "land", "check": ["room_ladder_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-169.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229s@fb5ff023634ff5a2f6e86b77fecb7e0d34cd4fec"
worktree: "mume3d-bf-2311"
stage_note: "No bake. Reviewed LAND (162, 163, 166-169). Landing gate: only reds the base has too (six smokes, five Python modules)."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2311", "branch": "fix/bugfixing-nobake-1229s@fb5ff023634ff5a2f6e86b77fecb7e0d34cd4fec", "started": "2026-12-29T19:24:11Z"}
---

# FIX.2292 — A room built at once still counts as unfinished until a later sweep
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P2D-2, storage/topics/house-kit-proofread-1229/findings.md); by reading.
Outcome: RoomLadder.build_now() leaves no waiting entry behind for a room it finished.
Depends on: none
Constraints: client only, no bake

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- After build_now() of a room without waits, idle() is true and busy_reasons() is empty at once (red before).

## Validation

A smoke on RoomLadder.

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

## Independent review 2026-12-29 · d4efbea5450e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: d4efbea5450e
- verdict: land
- check: room_ladder_smoke
- source: storage/topics/bugfixing-1224b/review-independent-169.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
