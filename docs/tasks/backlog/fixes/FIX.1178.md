---
id: "FIX.1178"
kind: "fix"
status: "needs-verification"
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
stage: "live"
branch: "fix/landing-wait-list"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FIX.1178"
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
