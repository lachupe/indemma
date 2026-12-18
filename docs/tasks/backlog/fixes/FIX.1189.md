---
id: "FIX.1189"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1189 — Hand-over and landing refuse a ticket branch without a Fixes or Root trailer
## Goal and scope

Request: The user, 2026-12-16: "How did this happen? WE have this rule written in the very documentation and skills, isn't it?"
Outcome: tools/handover_check.py fails a branch that a ticket record names (branch: or stage gate --branch) when no commit on it carries a Fixes: or Root: trailer, and tools/land.sh / tools/land_package.sh refuse to merge such a branch instead of landing it with no stage change. Cause: the rule (FIX.791, skill indemma-gate-and-hand-over step 4) was prose only; PERF.112 291c749d3a, PERF.117 678e0d09ab, PERF.98 311da43821, PERF.105 e032032e2c and FIX.1166 ca1c176e1f landed with the id only in the subject and stayed at stage gate.
Depends on: none
Constraints: ADR 0398, FIX.791

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: tests/test_handover_check.py asserts that a branch a ticket record names with no Fixes or Root trailer on any commit fails the hand-over check, and the landing refuses it.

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
