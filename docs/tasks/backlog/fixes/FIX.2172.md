---
id: "FIX.2172"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["Live session bugs"]
review: {"reviewer": "small-fixes-review", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "e210bf335bf8", "verdict": "land", "check": ["group_cards_drag_smoke", "hud_lower_right_smoke"], "source": "<storage>/readings/hardening-five-1227/review-2115-2146.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562"}
---

# FIX.2172 — Dragging the last small group bar onto a card does not swap them (group_cards_drag_smoke is red on main)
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

## Independent review 2026-12-28 · e210bf335bf8 · small-fixes-review

- reviewer: small-fixes-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: e210bf335bf8
- verdict: land
- check: group_cards_drag_smoke, hud_lower_right_smoke
- source: <storage>/readings/hardening-five-1227/review-2115-2146.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562
