---
id: "FIX.1178"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_board.py"}
topic_plan: "self"
fast_check: "tests/test_status_board.py"
deep_check: "tests/test_status_page.py and live readback"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
landed: "9aed622f6b9f 2026-12-16"
proven: "15b8efc51a0a 2026-12-16 test_status_board.py,test_status_page.py"
proof_landing: "9aed622f6b9f 2026-12-16"
review: {"reviewer": "coordinator-14e05a7e4465", "model": "Gemini Helium (Medium)", "day": "2026-12-19", "scope": "a3fc483a1d44d4a065b0590ff19f81a4c017b592898ce720a3f8b038f1c8878c", "topic": {}, "checks": {"ticket-1": ["pass", "LAND_REQUEST/landing_requests accept PLEASE LAND and LAND PLEASE (case-insensitive, finditer), dedupe by branch tip SHA, and retain queued handovers in waiting until package/landed event (test_queued_package_preserves_handover_until_pickup)."], "ticket-2": ["pass", "Excludes unsubmitted, non-pending/working, and picked-up/landed work; separates slot-queued jobs and queued packages into 'job queue'; status_page.py:branch_activity displays 'tracked edits checked <age>' from worktrees_at."], "fast_check": ["pass", "Fresh read-only review ran tests.test_status_board, tests.test_status_providers, tests.test_status_page: 96 ran, 95 passed (1 ambient INDEMMA_SESSION_ID failure passed in 0.189s with env -u INDEMMA_SESSION_ID)."], "deep_check": ["pass", "tests.test_status_page passed in fresh read-only review."], "test": ["pass", "Passed in fresh read-only review."], "regression": ["pass", "Callers clean; no blocking or should-fix findings (notes in scratch/review-fix1177-fix1178.md)."]}}
closed: "2026-12-19"
---

# FIX.1178 — Only explicit finished handovers belong in Waiting
## Goal and scope

Request: User, 2026-12-16, “Waiting should show all branches & worktrees, which were finished and handed off to coordinator with "LAND PLEASE" or so.” “If there is an open branch, which was not finished and not handed over, it is not waiting”
Outcome: Separate job waits from actionable branch handovers. Accept both orders of the explicit landing request.
Depends on: FIX.1177
Constraints: ADR 0368, 0391. No action from a dirty tree, branch existence or a passed gate alone.

Fact and owner: status.event, tools/status_store.py:append. Board projects current requests through status_board.landing_requests.

## Acceptance

- List each actionable unmerged branch and requested revision once. Keep a queued handover waiting until package pickup.
- Exclude unsubmitted, held, superseded and completed work. Show compute waits elsewhere. Make the worktree snapshot age visible.

## Validation

tests/test_status_board.py and tests/test_status_page.py exercise accepted wording, lifecycle, package deduplication and separate queues.
All 269 status tests passed on Arch.

## Decisions and evidence

ADR 0392. Handovers use tracked requests to coordinator with a branch and matching pushed revision.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: fix/landing-wait-list
Implemented: Landing wait semantics
Validation: See branch gate
Next action: Independent review and rollout
Blockers / unverified: None

## Independent review 2026-12-19 · 9aed622f6b9f 2026-12-16 · Gemini Helium (Medium) · coordinator-14e05a7e4465

- ticket-1 pass · LAND_REQUEST/landing_requests accept PLEASE LAND and LAND PLEASE (case-insensitive, finditer), dedupe by branch tip SHA, and retain queued handovers in waiting until package/landed event (test_queued_package_preserves_handover_until_pickup).
- ticket-2 pass · Excludes unsubmitted, non-pending/working, and picked-up/landed work; separates slot-queued jobs and queued packages into 'job queue'; status_page.py:branch_activity displays 'tracked edits checked <age>' from worktrees_at.
- fast_check pass · Fresh read-only review ran tests.test_status_board, tests.test_status_providers, tests.test_status_page: 96 ran, 95 passed (1 ambient INDEMMA_SESSION_ID failure passed in 0.189s with env -u INDEMMA_SESSION_ID).
- deep_check pass · tests.test_status_page passed in fresh read-only review.
- test pass · Passed in fresh read-only review.
- regression pass · Callers clean; no blocking or should-fix findings (notes in scratch/review-fix1177-fix1178.md).
