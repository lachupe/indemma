---
id: "FEAT.621"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "All named workflow checks pass"}
topic_plan: "self"
fast_check: "Run test_verification_routes.py and test_status_capacity.py on synthetic cases"
deep_check: "Exercise intake, landing, proof, status and legacy suites on scratch repositories"
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
landed: "14383c776f6e 2026-12-15"
proven: "f69313075b07 2026-12-15 test_agent_skills.py,test_landing.py,test_mapedit_inbox.py,test_session_brief.py,test_status_capacity.py,test_status_page.py,test_task_index.py,test_tied_feed.py,test_verification_routes.py,test_verify_tickets.py"
proof_landing: "14383c776f6e 2026-12-15"
stage: "live"
branch: "feat/verification-routes-dec15"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.621"
---

# FEAT.621 — Route new bugs and map edits to the checks that can verify them
## Goal and scope

User, 2026-12-15, session workflow. “Every new ticket, batch related reviews”. New development must protect
existing behaviour. Clarify uncertain requirements through focused questions, retain critical constraints at
topic and ticket level and make the reviewer check all criteria before completion. Track five-hour and weekly
limits without assuming a second model is available. Preserve existing ticket treatment. See ADR 0370 and ADR 0371.

This change covers tools, process, intake and the board. No backlog conversion, live play, bake or release.
Finish the existing topics and requested textures and clear defects by common cause after bake reshaping.

## Acceptance

- New manual and imported tickets require a method, measurable outcomes, topic link or standalone declaration and risk-based tests before work.
- Route evidence to the appropriate owner. A combined check must satisfy all its parts. Keep the existing backlog and user acceptance rules intact.
- Use the saved pose only for the corresponding room, retain a whole-room view and schedule a broader retake when inconclusive.
- Reviewers must be fresh. A batch supplies separate evidence for every criterion, affected behaviour and test. Invalidate outdated evidence and reject self-approval.
- Show provider window utilization, reset and freshness when reported. Never fabricate a missing budget or store prompts with the reading.
- Record bake topic acceptance independently of the transitional folder checks. Guard both existing ticket behaviour and the new review path.

## Validation

test_verification_routes.py, test_status_capacity.py, test_mapedit_inbox.py, test_task_index.py, test_verify_tickets.py,
test_landing.py, test_agent_skills.py, test_session_brief.py, test_tied_feed.py and test_status_page.py.

## Decisions and evidence

The user explicitly accepted related batch reviews with separate verdicts. The same available model may run in a
fresh reviewer session. A pre-handover reviewer identified stale scope, retake, attribution and migration cases.
Tests exercise these with synthetic repositories and records. A visual plan cannot prove matching in-game framing.
The service must load the landed tools for the board and the new ticket rules to take effect.
