---
id: "FIX.1706"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
landed: "11302b862470 2026-12-26"
stage: "live"
stage_note: "Missing to close: an independent review; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 name the builder with ticket_review.py attribute FIX.1706 --session=ID"
---

# FIX.1706 — Rivendell: Naron's mansion (103760) stands in Day's Laboratory (110120)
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

## Evidence and scope

By the baked map of nb1225, not by a picture: the player's home 103760 stands over the same ground as 110120 (393.5, -20.5, frame rivendell-2). 110120 is drawn at 0.71 of full size, 1 x 0.5 cell, its floor at 4.6; the mansion's floor is 1.24 m above it, so the two rooms' bodies cross and 110120 can have no roof (its plan in elven_roofs.json is empty). Cause: our new layout of Rivendell. Outcome: the mansion stands on free ground by its lane, or 110120 moves; then plan the roofs again. Needs a bake. First a look in the game at 110120 and at the mansion's door.
