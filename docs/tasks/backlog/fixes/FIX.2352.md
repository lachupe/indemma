---
id: "FIX.2352"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "Each of the 15 walls stands or is named as rightly absent"}
topic_plan: "self"
fast_check: "tests/test_side_kits.py"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/doors-bake-1230"
worktree: "mume3d-bf-2377"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2377", "branch": "fix/doors-bake-1230", "started": "2026-12-30T08:12:50Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing worker (Sonnet)"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-30", "sha": "abbafab03202", "verdict": "land", "check": ["test_side_frames.py", "test_side_kits.py", "test_side_stretches.py"], "source": "<storage>/topics/bugfixing-1230/review-315.md", "held_by": ["Opus reviewer a8fe2488076eb60cc (independent, read only)"], "answers": "All 4 review-305 holds + remarks met: different-floor doorway/stretch separation & higher-room ownership, foot_course way window & _FILL_ROLES filter, red tests added, height replay j 65 win / 0 fail / 1 harmless corner-post flag (37756 north 0.94 sealed by 37301:west| corner post).", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2352 — 15 doorway walls outside Bree are missing in the shipped side file (11 in the Catacombs)
## Goal and scope

Request: Found while curing MAPEDIT.1638, 2026-12-29: 15 doorway walls outside Bree are laid as nothing.
Outcome: Each of the 15 walls stands, or is named as rightly absent with its reason.

## Acceptance

- The 15 sides are counted again on the shipped data and each has its reason.
- No side of the map loses its cover.

## Validation

tests/test_side_kits.py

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

## Note 2026-12-29

Found while curing MAPEDIT.1638: 11 in the Catacombs, one each in Moria, Beorn's hall, Tharbad and the Dungeons of Tharbad. Cause not examined; the 1638 cure does not change these places. List: storage/tmp/hardening/swarm/houses-report.md

## Independent review 2026-12-30 · 72e701502118 · Opus reviewer a8fe2488076eb60cc (independent, read only)

- reviewer: Opus reviewer a8fe2488076eb60cc (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 72e701502118
- verdict: hold
- check: test_side_stretches.py
- remaining: rooms on different floors: a side that cedes its stretch loses its wall in height (Moria)
- source: storage/topics/bugfixing-1230/review-305.md
- holders: Opus reviewer a8fe2488076eb60cc (independent, read only)
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2026-12-30

30 Dec, Bugfixing: round 3 on fix/open-walls-bake-1230 @ abbafab03202930555a6f91f6d5b504125bd607a answers review 305 (walls lost in height where floors differ): by a replay with heights 65 sides gain cover, all 13 named sides stand at full height, the seven Moria sides of the review are whole again. One side reads 0.94 instead of 1.0 (Moria 37756 north; a corner post the measure leaves out stands there), to be looked at. Landing gate PASSED, needs a bake (steps 5, 7, 7s). Open: second review, bake, pictures. Not in the bake of 30 Dec.

## Independent review 2026-12-30 · abbafab03202 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-30
- sha: abbafab03202
- verdict: land
- check: test_side_frames.py, test_side_kits.py, test_side_stretches.py
- source: <storage>/topics/bugfixing-1230/review-315.md
- held_by: Opus reviewer a8fe2488076eb60cc (independent, read only)
- answers: All 4 review-305 holds + remarks met: different-floor doorway/stretch separation & higher-room ownership, foot_course way window & _FILL_ROLES filter, red tests added, height replay j 65 win / 0 fail / 1 harmless corner-post flag (37756 north 0.94 sealed by 37301:west| corner post).
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
