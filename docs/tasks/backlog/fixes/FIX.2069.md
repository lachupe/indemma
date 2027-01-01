---
id: "FIX.2069"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/hidden-mouth-land-0101"
worktree: "mume3d-bf-1549"
stage_note: "Plan (a) approved in review 372; bake half being built, brief o12-mouthland; the client half must land with it"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1549", "branch": "fix/hidden-mouth-land-0101", "started": "2026-12-31T21:10:43Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "fresh reviewer, 1 January evening", "model": "Claude Opus", "day": "2027-01-01", "sha": "c456c6d43645", "verdict": "land", "check": ["found_land_smoke", "gate_unknown_beyond_smoke"], "measured": "land frame 135 s before, a few ms after", "remaining": "Only the standstill when many ways change at once; the rest of the ticket is not judged", "source": "<storage>/topics/found-land-0101/REVIEW.md", "topic": {}, "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
---

# FIX.2069 — Hidden ways into a hillside: the land shows a level notch and a slot before the unfound mouth (111814 east, 2718 west; 140 of 303 mouths are hidden)
## Goal and scope

Request: split from FIX.1983 (point 5). Cause: bake/planes/mouth_land.py seats every raising portal mouth, hidden or not: a mound, a level notch before the face and a slot behind it. See storage/topics/bugfixing-1224b/1983-findings.md.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With discovery on and the way unfound, nothing in the land before a hidden mouth tells it from the hillside beside it (ADR 0504): no notch, slot, step or level apron.
- Once found, the mouth is embedded in the hillside and one can walk to it; it is never a free-standing arch on flat ground.
- 111814 east and 2718 west in pictures unfound and found, and a count of all hidden mouths before and after.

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

## Decisions and evidence

Exact for 23 unlaid ways only: 13 free, 3 covered up to 0.3 m, 7 more. The other 107 are estimates. Bake half goes first; the found look is decided on exact heights from a dry run on the rented machine.

## Note 2026-12-30

Still so on main dd87acf460: the level notch before 2718 west and the banks beside 111814 east are plain to see, pictured found (caves-sheet-0.jpg).

## Note 2026-12-31

31 Dec: counted on today's land: 135 hidden mouths, 107 with land laid; a slot of more than 0.5 at 42, a level apron at 29, almost none at control spots 14 units beside. Still real. Decided by the Bugfixing session (technique, not looks): unfound the hillside is plain, found it looks as today; how (a patch when found, or a cover until found) is being planned, storage/topics/bugfixing-1230/o11-arrows/PLAN-2069.md.

## Independent review 2027-01-01 · c456c6d43645 · fresh reviewer, 1 January evening

- reviewer: fresh reviewer, 1 January evening
- model: Claude Opus
- day: 2027-01-01
- sha: c456c6d43645
- verdict: land
- check: found_land_smoke, gate_unknown_beyond_smoke
- measured: land frame 135 s before, a few ms after
- remaining: Only the standstill when many ways change at once; the rest of the ticket is not judged
- source: <storage>/topics/found-land-0101/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb
