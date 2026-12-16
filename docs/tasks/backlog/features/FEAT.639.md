---
id: "FEAT.639"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_topic.py"}
topic_plan: "self"
fast_check: "tests/test_status_topic.py"
deep_check: "tests/test_status_page.py and served page readback"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
landed: "c10a59eabecf 2026-12-16"
proven: "7bfae9b1b079 2026-12-16 test_status_page.py,test_status_topic.py"
proof_landing: "c10a59eabecf 2026-12-16"
stage: "live"
branch: "feat/topic-activity"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.639"
---

# FEAT.639 — Group topics by live activity and show actionable priorities
## Goal and scope

Request: User, 2026-12-16, “where are the priorities? Which topics are currently at work and which are not?” and “Why ar esome topics blocked and where do i have to react and unblock them?” Approved grouping into Working now, Queued, Waiting on agents, Needs your decision and Inactive with visible priorities and historical blockers confined to reports.
Outcome: Live activity, clear user actions and ticket priorities on topic cards and topic detail. Preserve existing controls.
Depends on: none
Constraints: ADR 0368, 0379. Current assignments, decisions and reports have distinct owners.

Fact and owner: status.topic_report, tools/status_board.py:topic_updates. Use the same activity, worker and decision sources as Overview.

## Acceptance

- Group topics once by current activity, with priority distribution, one-time requests, wait reasons and links to the correct action.
- Do not infer activity or user blockers from historical reports. Keep reports available on cards and topic detail.
- Preserve refresh, priority controls, queueing, topic links and ticket history.

## Validation

tests/test_status_topic.py and tests/test_status_page.py cover the groups, overlapping signals, user decisions, request state and stale reports. Verify live board after rollout.

## Decisions and evidence

ADR 0390. Current decision requests take precedence while concurrent work remains visible. Prepopulated worker fields must not suppress periodic refresh.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: feat/topic-activity
Implemented: Topic grouping and priorities
Validation: See branch gate
Next action: Independent review and live readback
Blockers / unverified: No paid workers launched for tests
