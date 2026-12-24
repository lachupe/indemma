---
id: "FIX.1654"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "a plain run of the culture tool cannot undo a corrected row"}
topic_plan: "self"
fast_check: "test_room_materials"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer FIX.1654", "day": "2026-12-24", "sha": "fd176afeaa42", "verdict": "land", "check": ["test_ingest.py"], "source": "storage/topics/bugfixing-1223/review-1654.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1654"]
stage: "handed-over"
branch: "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318"
worktree: "mume3d-bf-1654"
stage_note: "In the joint branch for the next bake with 17 other Bugfixing tickets. Gate on this tip (gate-joint-e.log): 16 of 16 smokes passed; red only test_door_fit (Bree's gate, House kit) and test_gate_lists (red on main too). After the bake: storage/topics/bugfixing-1223/joint-bake-branch.md."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1654", "branch": "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318", "started": "2026-12-24T18:31:39Z"}
---

# FIX.1654 — place_culture.json says GENERATED, but its tool no longer writes it: a plain run gives 1638 rooms, the file holds 1711 and 14 corrected rows
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: data/overlays/place_culture.json has one truth about how it is made: its tool gives the file as it stands, or the file is hand kept and says so.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Running the tool changes nothing, or the tool has no writing half and the file's header says who keeps it.
- The 14 rows FIX.1569 corrected cannot be lost by a plain run; a test holds it.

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

## Note 2026-12-24

Found by FIX.1569 and its review, 2026-12-24. No step, gate or landing tool runs tools/place_culture.py, so nothing is lost today; a run by hand would undo the 14 rows corrected by FIX.1569. Wanted: either the tool writes the file as it stands from its inputs, with the corrections as an input, or the file is declared hand kept and the GENERATED line and the writing half of the tool go.

## Note 2026-12-24

Decided by the Bugfixing session, 2026-12-24: hand kept, tools/place_culture.py deleted; its rule and the user's two sentences of November stand in the file's header. No test pins the corrected rows: no tool can overwrite them any more, and a pin would only refuse honest edits.

## Independent review 2026-12-24 · fd176afeaa42 · fresh reviewer FIX.1654

- reviewer: fresh reviewer FIX.1654
- day: 2026-12-24
- sha: fd176afeaa42
- verdict: land
- check: test_ingest.py
- source: storage/topics/bugfixing-1223/review-1654.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Finished for the next bake: in the joint branch fix/bugfixing-bake-b-1224.
