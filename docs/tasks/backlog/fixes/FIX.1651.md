---
id: "FIX.1651"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "the smoke passes"}
worker_size: "small"
topic_plan: "self"
fast_check: "character_sheet_smoke"
deep_check: "a picture at 1280x800"
---

# FIX.1651 — character_sheet_smoke fails on main: the full character sheet does not fit one page at 1280x800
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The full character sheet fits one page at 1280x800 again, with no text lost or made unreadable.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- character_sheet_smoke is green, its check unchanged.
- It is known which change made the sheet longer.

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

## Validation

character_sheet_smoke. Seen 2026-12-24 on origin/main 8cbc59f499, rented machine: 'at 1280x800 with full data the character sheet fits on one page without vertical scrolling', 109 checks ran, 1 failed.
