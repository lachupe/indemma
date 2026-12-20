---
id: "FIX.1185"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "sync_checkout shows full actionable error context on failed store pull"}
topic_plan: "self"
fast_check: "tests/test_sync_checkout.py"
deep_check: "none: CLI error reporting"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1185-sync-checkout-error-tail-1220"
stage_note: "quick_gate --landing PASS, fresh review R2 PASS; NO BAKE"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-20T09:15:04Z"}
---

# FIX.1185 — sync_checkout shows only the last 8 lines of a failed store pull
## Goal and scope

Request: the coordinator's finding, 2026-12-16 (board handover 5ebe066b00bb): when `tools/store.sh pull` fails,
tools/sync_checkout.sh prints only `tail -n 8` of the pull log. In package bake1216a those 8 lines named a sheep
sound import file, a red herring; the real cause (the world naming an old map seed, FIX.1184) was cut off. Two
coordinator runs chased the wrong file.
Outcome: a failed store pull reports its cause: the reasons the check found (missing, differing, dropped, world
against seed) are printed, or the full log's path is named, so the cause is never hidden by a line limit.
Depends on: none
Constraints: none known.

Fact and owner: tools/sync_checkout.sh's store step; the check's reasons come from tools/store_check.py.

## Acceptance

- A failed pull in sync_checkout names each reason the store check found, and where the full log is.

## Validation

- `tests/test_sync_checkout.py`

A Python test that makes the pull fail on a world/seed mismatch and checks that the reason appears in the output.

Named checks: a new test: test_sync_checkout_pull_reason.py (to be written by the fix: a failed store pull on a world/seed mismatch prints each reason the check found and the path of the full log).

## Decisions and evidence

- Logs: `<storage>/packages/bake1216a/sync.log`.

## Handoff / resume

Updated: 2026-12-16 CET
Next action: give to a worker.
