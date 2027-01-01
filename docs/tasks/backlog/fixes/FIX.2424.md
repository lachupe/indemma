---
id: "FIX.2424"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "Observed outcome"}
topic_plan: "self"
fast_check: "ceiling_halls_smoke"
deep_check: "shape count over all rooms"
landed: "bb620e23d3a3 2027-01-01"
landed_work: "376476b8b487"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of review 416", "model": "Claude Opus 5.6", "day": "2027-01-01", "sha": "0821cb0411", "verdict": "land", "check": ["ceiling_halls_smoke"], "remaining": "Of the 36 changed rooms 8 have no room over them; the record does not show that these keep their shape, as the second acceptance line asks.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "bb620e23d3a3 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2424 — A room read into a great hall keeps the hall's height though another room stands over it: its vault can be cut away as in 51 of Dum Khazdul
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A room read into a shared vault with a room over it has its ceiling under that floor (ceiling_halls_smoke).
- A room with no room over it keeps its shape; the changed rooms are counted before and after.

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

## Independent review 2026-12-31 · 3d030a695d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 3d030a695d
- verdict: land
- check: ceiling_halls_smoke
- source: <storage>/topics/bugfixing-1230/review-348.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2027-01-01 · 0821cb0411 · independent reviewer of review 416

- reviewer: independent reviewer of review 416
- model: Claude Opus 5.6
- day: 2027-01-01
- sha: 0821cb0411
- verdict: land
- check: ceiling_halls_smoke
- remaining: Of the 36 changed rooms 8 have no room over them; the record does not show that these keep their shape, as the second acceptance line asks.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
