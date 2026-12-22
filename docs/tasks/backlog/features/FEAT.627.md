---
id: "FEAT.627"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Isolated service reconciliation and failed verification tests pass without touching real jobs or authorizing a worker."}
topic_plan: "self"
fast_check: "Run test_status_reconcile.py and test_verification_routes.py on simulated clock and records."
deep_check: "Replay intake, review, rejection, landing and dispatch across disposable repositories. Check duplicate suppression and fresh holds."
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
landed: "d0543ad039a7 2026-12-15"
proven: "3799fe4a3ee6 2026-12-15 test_accept.py,test_agent_eval.py,test_fixes_trailer.py,test_status_reconcile.py,test_status_workers.py,test_tied_feed.py,test_verification_routes.py,test_verify_tickets.py"
proof_landing: "d0543ad039a7 2026-12-15"
review: {"reviewer": "01a27b66-f8c2-79c0-94e4-b6939dff4df4", "model": "gpt-6.3-astra", "day": "2026-12-15", "scope": "79cc3d7a1ccf8f77d33fb5a9fff7a565dffcd2b762371dc21c68fc963199100c", "topic": {}, "checks": {"ticket-1": ["pass", "The acceptance, verifier, observation, review and bake fixtures kept findings and returned failures to open without a stage. return_to_backlog removes stale proof and keeps landing and author history. Retakes stayed at shots and successful routes passed."], "ticket-2": ["pass", "The lane showed session, branch and start separately from owner. In two Service checkouts the successor replaced the persisted builder and a matching clear removed both worker and stage. A partial merge left the ticket open without proof."], "ticket-3": ["pass", "status_service.refresh invokes tick when online and assigned. Main and session completion invalidate the 900 second cache. The simulated clock warned once at 24 hours and safely released at 72 hours."], "ticket-4": ["pass", "The protection fixtures retained live work, local edits, missing or stale snapshots, pending reviews and handovers. A blocked request kept one identity across edits. Branch, owner, hold and blocked status each prevented admission in my replay."], "ticket-5": ["pass", "test_status_reconcile kept one issue and request through resume, closure, restart and blocked resolution. Done removed the issue. Release projection, later pickups and interrupted writes passed."], "fast_check": ["pass", "test_status_reconcile and test_verification_routes passed on 78127c776d with temporary repositories and simulated time."], "deep_check": ["pass", "Disposable intake, rejection, review and simulated dispatch passed. After transfer, clear and former worker closure I ran two fresh reconciliation passes. Both produced zero corrections and no coordinator signal. Admission remained blocked until the clear landed."], "test": ["pass", "All 220 tests in 13 suites passed locally. Proof 3799fe4a3ee6 covers all eight named suites for d0543ad039a7. No live jobs, settings or worker authorization changed."], "regression": ["pass", "Both committed-clear fixtures failed with the earlier assignments reader and passed with d0543ad039. task_index records the displaced assignment. The new reader hides its stage while preserving the committed branch guard. Stale events did not clear a newer worker."]}}
closed: "2026-12-15"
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

## Independent review 2026-12-15 · 51dcb03f1fd9 2026-12-15 · gpt-6.3-astra · 01a27ae9-6458-77c0-8943-ad4e4fa55fe1

- ticket-1 pass · The acceptance, verifier, route and trailer tests passed. task_index.return_to_backlog removes stale proof and stage while keeping findings, landing and implementers. Retakes stay at shots and passed tools still require review.
- ticket-2 fail · In two worktrees on the same record, stage fixing in A then B. The board showed B until A ran stage none. status_reconcile.assignments dropped B. Partial gate landing itself correctly stayed open.
- ticket-3 pass · status_service.refresh calls tick while online and assigned. Main and closed session changes invalidate its 900 second cache. The simulated clock test warned once at 24 hours and released safe work at 72 hours.
- ticket-4 fail · In the Assignment fixture, block the coordinator request after closing the session, advance 74 hours and refresh the machine. Changing only record_blob then makes decide release the same held assignment. protections matches the hold by revision.
- ticket-5 fail · project shows corrections after restart, but scope includes the record blob. Amending the text of one closed assignment made decide emit a second request with a different issue identity.
- fast_check pass · Both requested suites passed locally at 87a01303a0 with virtual time and disposable records.
- deep_check fail · Replayed review, rejection, landing and simulated dispatch. The ordinary routes passed. Updating the record during the same assignment defeated duplicate suppression and the coordinator hold.
- test pass · All 152 tests across the nine named suites passed locally. The service and worker fixtures use isolated state and a simulated provider.
- regression fail · A pickup for the current revision followed by a gate event from an older checkout made board_at lose the pickup and eligible admit another worker. Select applicable events before replacing state and preserve the current assignee across stale clears.

## Review corrections 2026-12-15

Keep issue identity and coordinator holds on the same assignment through record edits and stage
progression. A release still requires an exact record match. Honor a ticket handoff blocked by
another session. Added simulated-clock and real two-checkout tests for the failed review cases.
All 258 focused tests passed.

## Independent review 2026-12-15 · 6f21639628fc 2026-12-15 · gpt-6.3-astra · 01a27afd-7efd-7820-9162-336a9f2ef99a

- ticket-1 pass · The acceptance, verifier, observation, review and bake statement fixtures returned failures to open with findings. task_index.return_to_backlog removes proof and stage, keeps the landing and implementers. Retakes stayed at shots.
- ticket-2 pass · In test_status_reconcile the lane showed reader, branch and start separately from Sound. A stale gate and clear kept the new assignee. Partial landing left status open without proof.
- ticket-3 pass · status_service.refresh invokes reconciliation only when online and enabled. tick invalidates on main or closure and expires after 900 seconds. The clock fixture warned once at 24 hours and released safe work at 72 hours.
- ticket-4 pass · test_request_and_hold_follow_assignment_across_edits_but_release_is_exact failed with the earlier reader and now passes. One request survived edits and gate progression. The 74-hour hold, dirty checkout, stale snapshot, review and handover checks prevented release.
- ticket-5 fail · In the disposable Service fixture run stage fixing, then report closed, working and closed on work, calling tick after each. status_board.attention showed one check-assignment issue then zero twice. Mark the pending request blocked and restart. Issues still omits it.
- fast_check pass · test_status_reconcile and test_verification_routes passed locally at 0d9776d361 with a simulated clock and temporary records.
- deep_check pass · Disposable intake, rejection, landing and simulated dispatch passed. The coordinator request remained unique across edits and the hold prevented release. A separate resume sequence exposed the visibility failure in ticket-5.
- test pass · All 156 tests in the nine combined suites passed. Worker tests used an isolated ledger and simulated provider. No live jobs or service settings changed.
- regression fail · status_reconcile.project keeps only the latest action. A resumed event hides the original issue and decide suppresses a duplicate request. status_board.attention skips these pending requests. Restore the still-open issue with the same identity when work stops again.

## Pending issues after a session resumes

Reproduced the second review failure with an isolated service and the board's Issues list.
The original coordinator request now stays visible under one key across a restart, session
resumption, another close and a blocked resolution. Marking it done removes it. The regression
failed before the change and passed with the correction. The 108 related tests also passed.

## Independent review 2026-12-15 · c4e2a3ebae78 2026-12-15 · gpt-6.3-astra · 01a27b66-f8c2-79c0-94e4-b6939dff4df4

- ticket-1 pass · Acceptance, visual, observation, review and bake fixtures returned failures to open with findings. return_to_backlog clears stage and obsolete proof, keeps landing and implementers. Retakes and successful routes passed.
- ticket-2 fail · In test_status_reconcile.Service persist builder with stage fixing and commit to origin/main. In second_checkout let newreader run fixing then none. activity returns none but board_at restores builder as active. A partial merge correctly stayed open.
- ticket-3 pass · Online assigned refresh calls tick on main or closure changes and expires its cache after 900 seconds. The clock fixture warned once at 24 hours and released safe work at 72 hours.
- ticket-4 pass · The clock and two-checkout tests protected live work, local edits, missing or stale evidence, worker review and handover holds. A blocked request survived edits under one identity. Dispatcher authority stayed separate.
- ticket-5 pass · Replayed the pending issue test with the previous project function and saw zero issues on resume. The landed reader kept one key and one request through resume, reclose, restart and blocked resolution. Done removed it. Release and interrupted-write fixtures passed.
- fast_check pass · Both test_status_reconcile and test_verification_routes passed at d54c0bcb6b with simulated time and disposable records.
- deep_check fail · Intake, rejection and simulated worker dispatch passed. After the persisted handover and clear in ticket-2, a fresh machine report and a closed builder session made tick request a coordinator check for the replaced builder. status_dispatch.signals included that request.
- test pass · All 127 tests in the eight proof suites and test_status_dispatch passed. The c4e2a3ebae78 landing matches the recorded proof. Temporary repositories and simulated providers left live work unchanged.
- regression fail · status_reconcile.assignments handles a pickup but ignores a matching clear when the record already has a worker. Prevent the old assignment from resurfacing. Preserve independent admission barriers. Testing branch, owner, hold and blocked status separately confirmed each still prevented admission.

## Committed assignment after handover

A matching explicit clear now removes the worker and stage on the board. The committed branch
still prevents admission until the clear lands. A handover identifies which earlier pickup it
replaced, so returning the record to its original content cannot revive that pickup. The tests
use real stage commands on one and two checkouts, close the former worker, check for unwanted
dispatch, commit the clear and admit the next pickup. Both original cases failed before the
correction. The 243 focused tests passed after it.

## Independent review 2026-12-15 · d0543ad039a7 2026-12-15 · gpt-6.3-astra · 01a27b66-f8c2-79c0-94e4-b6939dff4df4

- ticket-1 pass · The acceptance, verifier, observation, review and bake fixtures kept findings and returned failures to open without a stage. return_to_backlog removes stale proof and keeps landing and author history. Retakes stayed at shots and successful routes passed.
- ticket-2 pass · The lane showed session, branch and start separately from owner. In two Service checkouts the successor replaced the persisted builder and a matching clear removed both worker and stage. A partial merge left the ticket open without proof.
- ticket-3 pass · status_service.refresh invokes tick when online and assigned. Main and session completion invalidate the 900 second cache. The simulated clock warned once at 24 hours and safely released at 72 hours.
- ticket-4 pass · The protection fixtures retained live work, local edits, missing or stale snapshots, pending reviews and handovers. A blocked request kept one identity across edits. Branch, owner, hold and blocked status each prevented admission in my replay.
- ticket-5 pass · test_status_reconcile kept one issue and request through resume, closure, restart and blocked resolution. Done removed the issue. Release projection, later pickups and interrupted writes passed.
- fast_check pass · test_status_reconcile and test_verification_routes passed on 78127c776d with temporary repositories and simulated time.
- deep_check pass · Disposable intake, rejection, review and simulated dispatch passed. After transfer, clear and former worker closure I ran two fresh reconciliation passes. Both produced zero corrections and no coordinator signal. Admission remained blocked until the clear landed.
- test pass · All 220 tests in 13 suites passed locally. Proof 3799fe4a3ee6 covers all eight named suites for d0543ad039a7. No live jobs, settings or worker authorization changed.
- regression pass · Both committed-clear fixtures failed with the earlier assignments reader and passed with d0543ad039. task_index records the displaced assignment. The new reader hides its stage while preserving the committed branch guard. Stale events did not clear a newer worker.
