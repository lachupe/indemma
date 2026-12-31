---
id: "FIX.2453"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "crumbling rock, a bank or a cliff closes no side with a ruined wall; crumbling walls and stone walls still do"}
topic_plan: "self"
fast_check: "tests/test_side_compose.py"
deep_check: "in-memory side plan old against new over all rooms; next planned bake"
stage: "handed-over"
branch: "fix/words-b-1231"
worktree: "mume3d-bf-2377"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2377", "branch": "fix/words-b-1231", "started": "2026-12-31T03:14:38Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "ddadc3a8dc", "verdict": "land", "check": ["test_side_compose.py"], "source": "<storage>/topics/bugfixing-1230/review-335.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2453 — Crumbling rock, cliffs and banks are read as a ruined wall (6975 east and others)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Crumbling rock, a bank, a bluff or a cliff closes no side with a ruined wall (6975 east).
- Crumbling walls, stone walls, battlements and ruins still read as ruined walls.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

31 Dec, found by the worker of FIX.2144. 'crumbling' alone makes a ruined wall: 6975 east 'its flanks made of dark crumbling rock'. A rule that asks for a built noun beside it changes 83 room sides, 42 closed sides and 5 place courses (780, 8998, 13268, 13304, 18687), mostly rightly, but loses real ruins: 102615 east (battlements, the walkway has crumbled), fences 11107, 11108, 117580, 9169 south (hall), 12639 south (city). Suggested instead: drop the reading only where crumbling or crumbled goes with a natural noun (rock, cliff, bluff, bank, ledge, limestone, granite, hill, ground; stone only when no built noun follows). Count that first. Patch tried: <storage>/topics/bugfixing-1230/w5-wall-and-crumbling.patch, sides with words: end of w5-rooms.md. Needs a bake. Should build on fix/words-bake-1231.

## Independent review 2026-12-31 · ddadc3a8dc · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: ddadc3a8dc
- verdict: land
- check: test_side_compose.py
- source: <storage>/topics/bugfixing-1230/review-335.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
