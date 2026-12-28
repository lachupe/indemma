---
id: "FIX.1761"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "src/runtime/profile/profile_store.gd must preserve unrelated pending changes, prevent stale writes after deletion and keep failed deletions recoverable."}
worker_size: "medium"
topic_plan: "self"
fast_check: "Exercise pending changes followed by identity edits and successful or failed delete"
deep_check: "Reopen after flush, queued writes and same-name recreation to verify latest state"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage A"]
landed: "9f51cb0f02d2 2026-12-26"
landed_work: "55fdefd318e6"
review: {"reviewer": "Codex AGY second_review", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "1819a9e233ec", "verdict": "land", "check": ["profile_pending_smoke"], "source": "storage/agy-stage-a/second-review.md, following first-review.md. Reviewed changes carried into a39515da54 with equivalent patches and a regenerated tier list. Uncached landing gate passed, storage/agy-stage-a/gate.log.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "landed": "9f51cb0f02d2 2026-12-26"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
