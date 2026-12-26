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
review: {"reviewer": "Codex AGY second_review", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "1819a9e233ec", "verdict": "land", "check": ["profile_pending_smoke"], "source": "storage/agy-stage-a/second-review.md, following first-review.md. Reviewed changes carried into a39515da54 with equivalent patches and a regenerated tier list. Uncached landing gate passed, storage/agy-stage-a/gate.log.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3"}
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage A"]
stage: "handed-over"
branch: "fix/agy-stage-a@a39515da54bc706a4f3fc265fa653216c94f77a9"
worktree: "mume3d-agy-stage-a"
stage_note: "Stage A reviewed twice. Uncached gate passed on a39515da54 with 29 Python modules and 12 Godot tests, including 135 checks for the two profile regressions. Focused Python suite passed 15 modules, one optional test skipped. Evidence in storage/agy-stage-a/."
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage A", "machine": "archalpha", "worktree": "mume3d-agy-stage-a", "branch": "fix/agy-stage-a@a39515da54bc706a4f3fc265fa653216c94f77a9", "started": "2026-12-26T01:45:19Z"}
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

## Independent review 2026-12-26 · 1819a9e233ec · Codex AGY second_review

- reviewer: Codex AGY second_review
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 1819a9e233ec
- verdict: land
- check: profile_pending_smoke
- source: storage/agy-stage-a/second-review.md, following first-review.md. Reviewed changes carried into a39515da54 with equivalent patches and a regenerated tier list. Uncached landing gate passed, storage/agy-stage-a/gate.log.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3
