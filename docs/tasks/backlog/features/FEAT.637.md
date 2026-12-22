---
id: "FEAT.637"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_workers.py"}
topic_plan: "self"
fast_check: "tests/test_status_workers.py"
deep_check: "Render the saved names on the local board"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
landed: "a43e0cf3c474 2026-12-16"
proven: "a0acd8349e22 2026-12-16 test_status_workers.py"
proof_landing: "a43e0cf3c474 2026-12-16"
review: {"reviewer": "01a27c44-7c4f-7d33-bce9-6315c878f92b", "model": "GPT-6", "day": "2026-12-16", "scope": "220e25fc9d9e5e87309fcd5fe6d2a73aea357935830807773e7ff0877b032754", "topic": {}, "checks": {"ticket-1": ["pass", "valid_names validates the whole submitted set. Rename test swapped labels and retained permissions and routing."], "ticket-2": ["pass", "Worker UI resolves profile labels separately from stored job nicknames. Runner saves a launch label and stable provider key."], "fast_check": ["pass", "test_status_workers passed rename and duplicate rejection."], "deep_check": ["pass", "Local board readback shows Codex, Arch, Small Arch and AGY (Neon) for the four saved identities."], "test": ["pass", "Rename regression passed with old job data retained."], "regression": ["pass", "Reviewed a43e0cf3c4. Usage still groups by provider and old runs fall back to their provider when no nickname exists."]}}
closed: "2026-12-16"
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

## Independent review 2026-12-16 · a43e0cf3c474 2026-12-16 · GPT-6 · 01a27c44-7c4f-7d33-bce9-6315c878f92b

- ticket-1 pass · valid_names validates the whole submitted set. Rename test swapped labels and retained permissions and routing.
- ticket-2 pass · Worker UI resolves profile labels separately from stored job nicknames. Runner saves a launch label and stable provider key.
- fast_check pass · test_status_workers passed rename and duplicate rejection.
- deep_check pass · Local board readback shows Codex, Arch, Small Arch and AGY (Neon) for the four saved identities.
- test pass · Rename regression passed with old job data retained.
- regression pass · Reviewed a43e0cf3c4. Usage still groups by provider and old runs fall back to their provider when no nickname exists.
