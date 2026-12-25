---
id: "FIX.1654"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a plain run of the culture tool cannot undo a corrected row"}
topic_plan: "self"
fast_check: "test_room_materials"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1654"]
landed: "fd176afeaa42 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "fresh reviewer FIX.1654", "day": "2026-12-24", "sha": "fd176afeaa42", "verdict": "land", "check": ["test_ingest.py"], "source": "storage/topics/bugfixing-1223/review-1654.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "fd176afeaa42 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
