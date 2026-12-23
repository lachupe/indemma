---
id: "FIX.1528"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "way_object_rows_smoke green in a landing gate, the portcullis of 3373 north and 3855 south counted"}
topic_plan: "self"
fast_check: "tests/way_object_rows_smoke.gd"
deep_check: "the landing gate; a change of the test alone needs no more"
landed: "2c1e87d5abe2 2026-12-23"
proven: "606a2a35424c 2026-12-23 way_object_rows_smoke"
proof_landing: "2c1e87d5abe2 2026-12-23"
stage: "live"
stage_note: "Missing to close: an independent review \u00b7 name the builder with ticket_review.py attribute FIX.1528 --session=ID"
---

# FIX.1528 — way_object_rows_smoke reads a gate's row without the portcullis the game hangs there (3373 north, 3855 south)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- way_object_rows_smoke is green with the gates of 3373 north and 3855 south, whose row it reads with the portcullis the game hangs there.

## Validation

Test-only: `way_object_rows_smoke`.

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

## Review notes 2026-12-23 (REVIEW-GROUP.md)

Independent review at 032b62bd6f: LAND AFTER a run of way_object_rows_smoke in the gate (map tier). NOT recorded as passed: not run (no Godot, no baked map). Weakness: the sampled loop (SAMPLE 200) may never reach the gate edge 3373:north|3855:south, and 'gate counted' is asserted nowhere; the expectation is computed from way.row, the input production draws from. structure_dial_smoke door_rule() guards portal_gate itself. Suggested: a rule-based, unsampled check over the gate_models keys. Source: checks/morning/REVIEW-FIXES.md.
