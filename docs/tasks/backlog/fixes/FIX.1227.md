---
id: "FIX.1227"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_status_store.py: concurrent appenders to one day file plus sync keep every line once with no conflict marker"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_status_store tests.test_status_wake"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["59a4b931-998e-4aad-9d0d-2ffae72e1762"]
landed: "9a97fb7cb22c 2026-12-19"
proven: "e021c2df7818 2026-12-19 test_status_store.py,test_status_wake.py"
proof_landing: "9a97fb7cb22c 2026-12-19"
stage: "live"
branch: "fix/1227-1219"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FIX.1227"
---

# FIX.1227 — Board store commits git conflict markers into event logs
## Goal and scope

Request: found by the Orga session, 2026-12-17, while every board read on the test machine failed
(`tools/status.py wait` JSONDecodeError at events/archalpha/2026-12-17.jsonl line 2044: `<<<<<<< HEAD`).
Outcome: the board store's event logs never hold conflict markers. Excluded: the board's message rules (FEAT.653).
Depends on: none
Constraints: ADR 0366 (the board is the one channel), ADR 0411.

Fact and owner: none; board tooling (tools/status_store.py sync).

## Acceptance

- Two sessions on one machine appending to the same day file, then syncing, never produce a conflict: the store merges
  event logs as a union (`.gitattributes` in the store: `events/**/*.jsonl merge=union`, or the sync's own line merge).
- The sync never commits while `git diff --name-only --diff-filter=U` is non-empty; it stops the rebase and reports.
- Readers parse only complete lines.

## Validation

A Python test that runs two appenders and a sync on a temporary store and finds every line once and no marker.
Checks: tests/test_status_store.py (two appenders to one new day file plus sync: every line once, no marker; a
hand-run pull merges as a union; a partial line is not read) and tests/test_status_wake.py (a bad line does not stop wait).

## Decisions and evidence

Evidence: commits a406bb8cf6 (markers committed), e42cbdc29 and 72de2c162 (two repairs the same day) in the board
store; the stuck interactive rebase seen on 2026-12-17 about 11:55.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: an owner reads tools/status_store.py sync and the store's git setup
Blockers / unverified: none
