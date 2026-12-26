---
id: "FIX.1761"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "AGY Stage A"
verification: {"test": "src/runtime/profile/profile_store.gd must preserve unrelated pending changes, prevent stale writes after deletion and keep failed deletions recoverable."}
worker_size: "medium"
topic_plan: "self"
fast_check: "Exercise pending changes followed by identity edits and successful or failed delete"
deep_check: "Reopen after flush, queued writes and same-name recreation to verify latest state"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage A"]
stage: "in-progress"
branch: "fix/agy-stage-a"
worktree: "mume3d-agy-stage-a"
stage_note: "Integrate four independently tested fixes for review"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage A", "machine": "archalpha", "worktree": "mume3d-agy-stage-a", "branch": "fix/agy-stage-a", "started": "2026-12-26T00:00:09Z"}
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
