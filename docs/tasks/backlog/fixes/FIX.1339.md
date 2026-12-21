---
id: "FIX.1339"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1339 — test_godot_slot is red on main and the whole verifier never runs it: the session scratch folders changed what machine_export answers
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

## Evidence 2026-12-21

On f8f05de054, tests/test_godot_slot.py MachineLib.test_machine_export_resolves_every_key_with_its_default fails: SCRATCH reads /x/y/claude/WORKTREE/TICKET, the test expects /x/y. Likely since 0bec167298 (scratch under storage/tmp/agent/session/ticket, 2026-12-20). Fails with and without the session's own environment keys unset. The verifier run of f8f05de054 (verify030rt) has no log for test_godot_slot.py, so 'fast 572 of 572' did not include it: find why it is left out and which other test files are. Found by the FIX.1310 worker; that branch edits the same test file but leaves this failure alone.

## Correction 2026-12-21

The verifier leaves test_godot_slot.py out by design: tests/python_on_demand.txt:13 lists it, so 'fast 572 of 572' is right. What remains: the test is red on main since the scratch folder change and nobody sees it, because an on-demand test runs only when someone asks. Scope: make the test expect the session scratch folder rule (or run with none), nothing about the verifier.
