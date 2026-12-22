---
id: "FIX.1185"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "sync_checkout shows full actionable error context on failed store pull"}
topic_plan: "self"
fast_check: "tests/test_sync_checkout.py"
deep_check: "none: CLI error reporting"
landed: "0ca33f0a4fde 2026-12-20"
prove_by: "test_sync_checkout.py,test_sync_checkout_pull_reason.py"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer af18dc67 (Antigravity subagent)", "day": "2026-12-20", "sha": "0ca33f0a4f", "verdict": "land", "check": ["test_sync_checkout.py"], "source": "reviewer's own transcript, Antigravity session af18dc67 (verdict PASS); it judged the diff of 0ca33f0a4f, compared line by line on 2026-12-22", "landed": "0ca33f0a4fde 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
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

## Refresh 2026-12-22

Landed 2026-12-20: 0ca33f0a4f. "Next action: give to a worker" is older. Test-only. Reviewed before landing (the record did not say so): PASS (status board, 2026-12-20). Open: the named check (tests/test_sync_checkout.py).

## Independent review 2026-12-20 · 0ca33f0a4f · fresh reviewer af18dc67 (Antigravity subagent)

- reviewer: fresh reviewer af18dc67 (Antigravity subagent)
- day: 2026-12-20
- sha: 0ca33f0a4f
- verdict: land
- check: test_sync_checkout.py
- source: reviewer's own transcript, Antigravity session af18dc67 (verdict PASS); it judged the diff of 0ca33f0a4f, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
