---
id: "FIX.1328"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a plain regeneration changes nothing"}
topic_plan: "self"
fast_check: "test_readings_ground"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.1328"]
landed: "531aea15c279 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "fresh reviewer b6-bake", "day": "2026-12-24", "sha": "531aea15c279", "verdict": "land", "check": ["test_readings_ground.py"], "source": "storage/topics/bugfixing-1223/review-b6-bake.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "531aea15c279 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1328 — readings_ground.json is out of step with its tool: a plain regeneration drops the ground cover of four rooms
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: A plain run of tools/readings_ground.py writes the shipped file, and the cause of the four lost rooms is known.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A plain regeneration equals data/overlays/readings_ground.json byte for byte.
- The four rooms mm:105442, mm:116037, mume:15287054, mume:4772178 keep or lose their ground cover for a reason in their words.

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

## Evidence 2026-12-21

Found by the FIX.1131 worker: tools/readings_ground.py run on f8f05de054 no longer writes mm:105442, mm:116037, mume:15287054 and mume:4772178 (ground cover in all four, plus a drips particle in the last), so it would say 3834 rooms against the shipped 3838. FIX.1131 left the four as shipped. Find which input changed and whether the four should keep their cover.

## Independent review 2026-12-24 · 531aea15c279 · fresh reviewer b6-bake

- reviewer: fresh reviewer b6-bake
- day: 2026-12-24
- sha: 531aea15c279
- verdict: land
- check: test_readings_ground.py
- source: storage/topics/bugfixing-1223/review-b6-bake.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
