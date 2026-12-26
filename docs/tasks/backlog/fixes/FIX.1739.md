---
id: "FIX.1739"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "set_arrow writes shape units as every other way offset"}
topic_plan: "self"
fast_check: "test_way_records_contract.py"
deep_check: "landing gate; pictures where a room is named"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "350bd454469d 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "4aa81ade6cd9", "verdict": "land", "check": ["way_models_walk_smoke", "knob_seat_smoke"], "remaining": "lands with its bake; fronts left alone are FIX.1748 and FIX.1749", "source": "storage/topics/bugfixing-1224b/review-independent-1740b.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "350bd454469d 2026-12-26"}
stage: "live"
stage_note: "Missing to close: the rest of the work: lands with its bake; fronts left alone are FIX.1748 and FIX.1749; a review of what landed (39 commit(s) with changes after the judged 4aa81ade6cd9) \u00b7 planned: scenario \u00b7 set_arrow writes shape units as every other way offset"
---

# FIX.1739 — way_records.set_arrow writes room units where every other way offset is in shape units (next bake)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- way_records.set_arrow writes shape units as every other way offset; the ways whose arrow moves are listed.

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

## Independent review 2026-12-25 · f75cd7288906 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: f75cd7288906
- verdict: land
- check: test_way_records_contract.py
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-1740.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 5211388e6403 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 5211388e6403
- verdict: land
- check: way_models_walk_smoke, knob_seat_smoke
- remaining: lands with its bake; fronts placed by footprint left to a new ticket
- source: storage/topics/bugfixing-1224b/review-independent-1740b.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 4aa81ade6cd9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4aa81ade6cd9
- verdict: land
- check: way_models_walk_smoke, knob_seat_smoke
- remaining: lands with its bake; fronts left alone are FIX.1748 and FIX.1749
- source: storage/topics/bugfixing-1224b/review-independent-1740b.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
