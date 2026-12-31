---
id: "FIX.2455"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "a heading raises land only where its clause says a thing stands there"}
topic_plan: "self"
fast_check: "tests/test_coarse_bodies.py"
deep_check: "in-memory coarse pass old against new over all rooms; walk peaks at the next planned bake"
stage: "handed-over"
branch: "fix/words-b-1231"
worktree: "mume3d-bf-2377"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2377", "branch": "fix/words-b-1231", "started": "2026-12-31T03:18:44Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "ddadc3a8dc", "verdict": "land", "check": ["test_coarse_bodies.py"], "source": "<storage>/topics/bugfixing-1230/review-335.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2455 — Raised land does not read northward and the like: three mountain walls missing, thirteen cliffs in flat grassland wrong
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A clause with northward and the like raises land where it says a thing stands there (rises as mountains, cliffs or walls do, blocks, stops, bars).
- A river, path or slope running that way, and a far-off thing, raise nothing; the thirteen grassland rooms keep what they have on main.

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

Request: found 31 Dec 2026 while proving FIX.2144; storage/topics/bugfixing-1230/w5-heights.md. The borders' own reading (bake/coarse_plan/coarse_bodies.py side_words()) takes only north and northern. With -ward read too, 58 rooms change: right at 18465 to 18467, 18537, 18538, 18540 (a mountain wall northwards or westwards) and 118197, 118198, 118234 (cliffs); the cliffs beside thirteen open grassland rooms (100210 and on) go, which is right, but a wood takes their place, which is not. Wrong everywhere a heading says where a river, a path or a slope runs. Wanted: a rule that tells a thing standing on that side from a thing running that way. Needs a bake; look at the 58 rooms again and at the walk peaks.

## Independent review 2026-12-31 · ddadc3a8dc · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: ddadc3a8dc
- verdict: land
- check: test_coarse_bodies.py
- source: <storage>/topics/bugfixing-1230/review-335.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
