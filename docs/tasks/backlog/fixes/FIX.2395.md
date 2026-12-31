---
id: "FIX.2395"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"test": "tests/test_code_ran.py holds that neither module global is left"}
topic_plan: "self"
fast_check: "tests/test_code_ran.py"
deep_check: "landing gate, then the bake writes the same bytes"
stage: "in-progress"
branch: "fix/store-finite-bake-1231"
worktree: "mume3d-bf-964"
stage_note: "D3: built on integration/bake-1231, for the bake after today's"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-964", "branch": "fix/store-finite-bake-1231", "started": "2026-12-31T08:49:33Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "66af742ec4", "verdict": "land", "check": ["test_code_ran.py"], "source": "<storage>/topics/bugfixing-1230/review-345.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2395 — Two values the bake keeps in module globals become memos when their files change anyway (map_layout WATER_TERRAIN, produce _PICTURES)
## Goal and scope

Request: left over from FIX.2299, reviews 300 and 301 of 2026-12-30.
Outcome: WATER_TERRAIN (bake/layout_py/map_layout.py) and _PICTURES (bake/floor_pictures/produce.py) are memos of code_ran, their two rows leave STATE_NOT_MEMOS and the 5.5 line leaves part 10 of the bake rules.
Not by itself: the change alone reruns 3l, 6e, 6w, 8, 8s and 8u (all 1030 floor pictures) for no changed output. It goes in when each file changes anyway. Neither value can be replayed wrongly today (review 301).

## Acceptance

- Neither global is left, and the test names no exception for them.
- The bake writes the same bytes.

## Validation

tests/test_code_ran.py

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

## Note 2026-12-31

Fixed on fix/store-finite-bake-1231 (66af742ec4), for the bake after 31 Dec, not landed. Tests and gate ran on the same commits on main; the branch itself still owes both.

## Independent review 2026-12-31 · 66af742ec4 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 66af742ec4
- verdict: land
- check: test_code_ran.py
- source: <storage>/topics/bugfixing-1230/review-345.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
