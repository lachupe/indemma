---
id: "FIX.1206"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "4a2dac48ed78 2026-12-23"
stage: "live"
stage_note: "Missing to close: an independent review; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 name the builder with ticket_review.py attribute FIX.1206 --session=ID"
---

# FIX.1206 — House-row and city-ring walls yield to a ceded span by centre, not tiled up to it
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

Named checks: a new test: test_wall_yields_to_ceded_span.py (to be written by the fix: house-row and city-ring walls yield to a ceded span by its centre and are not tiled up to it).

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

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: still real in code, 2 row sides in the world. Taken after the wall depth work on the same branch.
