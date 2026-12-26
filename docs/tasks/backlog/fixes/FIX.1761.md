---
id: "FIX.1761"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "src/runtime/profile/profile_store.gd must preserve unrelated pending changes, prevent stale writes after deletion and keep failed deletions recoverable."}
worker_size: "medium"
topic_plan: "self"
fast_check: "Exercise pending changes followed by identity edits and successful or failed delete"
deep_check: "Reopen after flush, queued writes and same-name recreation to verify latest state"
---

# FIX.1761 — Prevent deferred profile saves from undoing edits or deletion

## Goal and scope

AGY Stage A, user request of 2026-12-26. “Go ahead with Stage A. Open the four tickets, fix them and add regression tests.
Use worker models wisely, pick model for each task yourself. Make sure to use workers”

src/runtime/profile/profile_store.gd must preserve unrelated pending changes, prevent stale writes after deletion and keep failed deletions recoverable.

## Acceptance

- Exercise pending changes followed by identity edits and successful or failed delete.
- Reopen after flush, queued writes and same-name recreation to verify latest state.

## Validation

tests/profile_pending_smoke.gd provides automated regression coverage for both outcomes above, with isolated fixtures and no live character.

## Decisions and evidence

Independent triage of revision 7f443584cd, Stage A (profiles). Preserve unrelated behaviour.
