---
id: "FIX.2465"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "The four described tower doors show shut with nothing found, no other way changes"}
topic_plan: "self"
fast_check: "tower ways smoke"
deep_check: "quick_gate --landing"
landed: "c257659947be 2027-01-01"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of review 416", "model": "Claude Opus 5.6", "day": "2027-01-01", "sha": "0821cb0411", "verdict": "land", "check": ["way_stands_smoke", "tower_found_doors_smoke"], "remaining": "A view of the fourth counted place with nothing found, and the count over the whole map before and after that shows no other unfound way changes, are not on record.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "c257659947be 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "live"
stage_note: "Missing to close: the rest of the work: A view of the fourth counted place with nothing found, and the count over the whole map before and after that shows no other unfound way changes, are not on record. \u00b7 planned: scenario \u00b7 The four described tower doors show shut with nothing found, no other way changes"
---

# FIX.2465 — A door that a room's own words describe stays behind the tower's body until it is found (4 places)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: a door that a room's own words describe openly is drawn there, shut, from the start; every other unfound way stays hidden as now.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The four counted places show their door as the words say, with nothing found.
- No other unfound way changes: whole-map count before and after.
- A rule test is red before and green after.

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

## Independent review 2027-01-01 · 0821cb0411 · independent reviewer of review 416

- reviewer: independent reviewer of review 416
- model: Claude Opus 5.6
- day: 2027-01-01
- sha: 0821cb0411
- verdict: land
- check: way_stands_smoke, tower_found_doors_smoke
- remaining: A view of the fourth counted place with nothing found, and the count over the whole map before and after that shows no other unfound way changes, are not on record.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
