---
id: "FIX.1186"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests.test_status_workers and tests.test_status_reconcile: a run that changed nothing or is marked reviewed frees its ticket (ready), a run in review keeps it (Worker review)"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_status_workers tests.test_status_reconcile"
deep_check: "tools-only board change: the landing gate's Python selection is the deeper check"
landed: "b3419188bf0a 2026-12-20"
proven: "acfc9005fb02 2026-12-20 test_status_reconcile.py,test_status_workers.py"
proof_landing: "b3419188bf0a 2026-12-20"
implementers: ["59a4b931-998e-4aad-9d0d-2ffae72e1762"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_status_workers.py", "test_status_reconcile.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "b3419188bf0a 2026-12-20", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1186 — A finished board worker run leaves its ticket assigned, so the ticket cannot be queued again
## Goal and scope

Request: the coordinator, 2026-12-16 (board 2b7a6455aec7): "Agreed the stale pickup assignment is a bug; please file it".
Found 2026-12-16 after the user asked to keep workers on Stabilize and Finish the unfinished topics.
Outcome: when a board worker run ends (review, reviewed, cancelled or failed), its ticket no longer counts as assigned
unless the run left changes that are still under review. Excludes the review flow itself.
Depends on: none
Constraints: ADR 0368 (durable status), FEAT.620 worker runs; the ticket's record file never held the assignment.

Fact and owner: the ticket assignment is projected by `tools/status_reconcile.py` `assignments()` from the worker's
`hello` pickup event written in `tools/status_worker_run.py`.

## Acceptance

- A worker run that ends with no change and is marked reviewed leaves its ticket `ready` in `tools/status.py workers ready`.
- A run still in review with changes keeps its ticket assigned ("Worker review").
- No hand-written relinquish event is needed to queue the ticket again.

## Validation

tests/test_status_workers.py and tests/test_status_reconcile.py: a finished, reviewed run frees its ticket; a run in
review keeps it.

## Decisions and evidence

2026-12-16: seven empty runs (FIX.798, FEAT.453, FIX.793, FIX.794, FIX.1172, MAPEDIT.1450, FEAT.633) stayed
`assigned` ("Check existing work or verification") after they were marked reviewed; `task_index.py stage ID none` did
not free them because the record files hold no assignment. They were freed with a stage event carrying `relinquish`
and `assigned_branch` per ticket.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: none
Validation: none
Next action: write the release in the worker run's end (or in the reviewed/cancel control) and its test.
Blockers / unverified: none

## Left open by the review 2026-12-22

A second reviewer found nothing against b3419188bf, but the HOLD 4b47dbc47894 has no recorded answer from the reviewer's side. Missing: that answer. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_status_workers.py, test_status_reconcile.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
