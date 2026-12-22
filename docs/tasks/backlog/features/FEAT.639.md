---
id: "FEAT.639"
kind: "feature"
status: "done"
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
review: {"reviewer": "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485", "model": "sonnet", "day": "2026-12-18", "scope": "1551804db8ca5d21ed77f2bf572bc852d2304715504080e1dea937d5c1f1baf3", "topic": {}, "checks": {"ticket-1": ["pass", "Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main)."], "ticket-2": ["pass", "Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main)."], "ticket-3": ["pass", "Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main)."], "fast_check": ["pass", "Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main)."], "deep_check": ["pass", "Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main)."], "test": ["pass", "Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main)."], "regression": ["pass", "Diff touches only status board tools; refresh/priority/queue paths covered by tests/test_status_page.py and test_status_topic.py, all passing on main."]}}
closed: "2026-12-18"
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

## Independent review 2026-12-18 · c10a59eabecf 2026-12-16 · sonnet · bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485

- ticket-1 pass · Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main).
- ticket-2 pass · Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main).
- ticket-3 pass · Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main).
- fast_check pass · Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main).
- deep_check pass · Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main).
- test pass · Reviewed landed diff c10a59eabecf (tools/status_overview.py, status_topic.py, status_page.py); tests/test_status_topic.py test_history_does_not_drive_current_activity asserts grouping, priority counts, history only under Report history, no blocked state from old reports, topic links; status_topic/page/providers tests pass (81 passed on current main).
- regression pass · Diff touches only status board tools; refresh/priority/queue paths covered by tests/test_status_page.py and test_status_topic.py, all passing on main.
