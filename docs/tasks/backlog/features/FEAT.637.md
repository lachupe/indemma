---
id: "FEAT.637"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_workers.py"}
topic_plan: "self"
fast_check: "tests/test_status_workers.py"
deep_check: "Render the saved names on the local board"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
stage: "gate"
branch: "feat/account-names"
assignment: {"session": "01a27bd1-c990-7730-b2b5-88691f389d0b", "machine": "archalpha", "started": "2026-12-16T00:09:04Z"}
---

# FEAT.637 — Editable nicknames for Arch worker accounts
## Goal and scope

Request: User, 2026-12-16, “Lets give nicknames to each agent or account” and “Though they sometimes rotate the roles.”
Outcome: Editable profile names on Workers, with stable IDs for accounting and the name at launch for managed sessions.
Depends on: FEAT.636
Constraints: ADR 0388. Keep preferences private and do not change provider priorities or access.

Fact and owner: status.worker_run, tools/status_workers.py:locked

## Acceptance

- Allow swapping account names together, retaining settings, history and provider identities.
- Label priority, limit, session and assignment views. Keep previous runs identifiable.

## Validation

tests/test_status_workers.py checks saved names, collisions, stale revisions, identity and history. Check the rendered form on Arch.

## Decisions and evidence

Nicknames identify profiles on the board. Session IDs remain the delivery address.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: feat/account-names
Implemented: Worker account nicknames
Validation: See branch gate
Next action: Independent review and rollout
Blockers / unverified: No live worker start
