---
id: "FIX.2278"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
landed: "c6f6974a5cec 2026-12-31"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "96c9af9449", "verdict": "land", "check": ["test_family_parts.py"], "source": "<storage>/topics/bugfixing-1230/review-325.md", "landed": "c6f6974a5cec 2026-12-31", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.2278 --session=NAME)"
implementers: ["Bugfixing"]
---

# FIX.2278 — House tools: far walls missing on a stepped building without a roof, hedge end shaded inside out, three lesser faults
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Findings

Found by the House kit partner (proofreader slice 6); details in storage/topics/house-kit-proofread-1229/findings.md, HKP-S6-1 to S6-5. The first two were read in the code and hold; the last three are the partner's reproductions, not repeated. 1) tools/house_lab/far.py far_of(): with no roof record, only rooms marked top get far walls, so a lower wing beside a smaller upper room has no distant block; no shipped house has that shape today. 2) hedge_parts.py skin(): the -X end cap is wound like the +X one; six bree_line hedge models show that end shaded from the wrong side. 3) house_waves.py census_move() drops house_in_place. 4) flight.py rows() uses the unrounded step count. 5) house_census.py extras() fails on an empty world.

## Independent review 2026-12-30 · 80d5682e9d38 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 80d5682e9d38
- verdict: land
- check: test_family_parts.py
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-31 · 96c9af9449 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 96c9af9449
- verdict: land
- check: test_family_parts.py
- source: <storage>/topics/bugfixing-1230/review-325.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
