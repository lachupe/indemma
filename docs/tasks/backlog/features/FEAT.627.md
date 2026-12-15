---
id: "FEAT.627"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Isolated service reconciliation and failed verification tests pass without touching real jobs or authorizing a worker."}
topic_plan: "self"
fast_check: "Run test_status_reconcile.py and test_verification_routes.py on simulated clock and records."
deep_check: "Replay intake, review, rejection, landing and dispatch across disposable repositories. Check duplicate suppression and fresh holds."
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
landed: "51dcb03f1fd9 2026-12-15"
proven: "793362a84e55 2026-12-15 test_accept.py,test_agent_eval.py,test_fixes_trailer.py,test_status_reconcile.py,test_status_workers.py,test_tied_feed.py,test_verification_routes.py,test_verify_tickets.py"
proof_landing: "51dcb03f1fd9 2026-12-15"
stage: "live"
branch: "feat/reconcile-dec15"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.627"
---

# FEAT.627 — Reconcile ticket assignments in the status service and return failed checks to the backlog
## Goal and scope

The user approved automatic reconciliation on 2026-12-15. The service should track current work without
spending agent tokens polling or treating a topic owner as a worker. The audit found 48 inactive tickets
after failed checks, merged branches still at gate and a superseded branch that looked current.
Follow ADRs 0306, 0368, 0370, 0371 and 0379. FIX.1169 covers worker admission on cleared stages.

## Acceptance

- Broken acceptance, failed visual checks, observations, independent reviews and unmet bake statements preserve findings and return to open backlog without a worker stage. Preserve retakes, implemented-by history and successful routes.
- Show a pickup with session, branch and start separately from topic ownership. Follow handovers, completion and landing, including partial work. Never infer closure or acceptance from a merge.
- Check after main changes and session completion, and at least every 15 minutes while healthy. Warn the assignee after 24 hours of inactivity and release inactive work after 72 hours when safe.
- Protect live work, local edits, missing or stale machine evidence, explicit holds, pending handovers and review. Use stable issue identities and a single coordinator request for an ambiguous case. Keep the existing landing authority.
- Display corrections and unresolved cases in Issues. Exercise the service with isolated state, repeat passes, newer assignments and failure recovery.

## Validation

test_status_reconcile.py, test_status_workers.py, test_verification_routes.py, test_verify_tickets.py,
test_accept.py, test_fixes_trailer.py, test_tied_feed.py and test_agent_eval.py

## Decisions and evidence

The coordinator confirmed ownership on the board. Deploy the reviewed change between runs with the status
owner and verify the service, worker ledger, Messages and single coordinator assignment.

The isolated service refresh and CLI tests cover branch pickup, a local commit before gate,
paused dispatch, warning and release thresholds, concurrent edits and reassignment, missing machine
data, a partial landing, restart, exact-record writeback and pending review. Failure tests cover
broken acceptance with and without comments, visual and live failures, failed independent review
and unmet bake statements. The broader run passed 310 tests and the focused rerun passed 254.
No live ticket was artificially aged or rejected.
