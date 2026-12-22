---
id: "FEAT.640"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_workers.py"}
topic_plan: "self"
fast_check: "tests/test_status_workers.py"
deep_check: "tests/test_status_topic.py and served topic readback"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
landed: "cb169a0c2316 2026-12-16"
proven: "4c7dd8d3fc2c 2026-12-16 test_status_topic.py,test_status_workers.py"
proof_landing: "cb169a0c2316 2026-12-16"
review: {"reviewer": "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485", "model": "sonnet", "day": "2026-12-18", "scope": "dfd67558837f803e8320fceae29c49ef6e4c88c56ffe7310cdad2889ecbbfc52", "topic": {}, "checks": {"ticket-1": ["pass", "Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main."], "ticket-2": ["pass", "Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main."], "ticket-3": ["pass", "Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main."], "ticket-4": ["pass", "Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main."], "fast_check": ["pass", "Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main."], "deep_check": ["pass", "Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main."], "test": ["pass", "Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main."], "regression": ["pass", "Status tools only; asserted by the new and existing status tests, all passing (81 passed)."]}}
closed: "2026-12-18"
---

# FEAT.640 — Distinguish blocked tickets from blocked tracks
## Goal and scope

Request: User, 2026-12-16, “If a ticket is blocked, its that one ticket blocked. The track may be able to implement non-dependent tickets. If the track only has one chain of tickets and next ticket is blocked - the track is blocked”
Outcome: Show the ready independent tickets and explain holds. Distinguish delayed requests and provider capacity from blocked tracks. Include the explicitly linked child list of goal 2, reported in board message 513db69f6ef8.
Depends on: FEAT.639
Constraints: ADR 0368, 0379, 0390. Do not bypass holds or change authorization for a specific ticket. Preserve queue limits.

Fact and owner: status.worker_run, tools/status_workers.py:locked. Reuse status_board.tracks for membership and worker eligibility for dependencies.

## Acceptance

- Show ready alternatives on a mixed track and block only when every remaining path has a recorded obstruction.
- Keep queued work, provider limits, verification and coordinator pickup separate from dependency holds. Explain unmet prerequisites per ticket.
- Respect exact ticket requests. A parent pointing to the list below includes only its numbered section. Coordinator can see independent candidates and stays within the one-pickup rule.

- Identify managed runs and external workers above the settings. Distinguish request handling from worker pickup (user follow-up, 2026-12-16).

## Validation

tests/test_status_workers.py and tests/test_status_topic.py cover mixed and single-chain dependencies, blocked requests, holds and parent membership. Check Stabilize and goal 2 against live data.

## Decisions and evidence

ADR 0391. No inferred dependencies from ticket mentions or review text. Missing prerequisites are unresolved. Do not cancel or duplicate a queued ticket.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: feat/topic-readiness
Implemented: Eligibility and dependency display
Validation: See branch gate
Next action: Independent review and live readback
Blockers / unverified: No live paid worker launch

## Independent review 2026-12-18 · cb169a0c2316 2026-12-16 · sonnet · bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485

- ticket-1 pass · Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main.
- ticket-2 pass · Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main.
- ticket-3 pass · Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main.
- ticket-4 pass · Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main.
- fast_check pass · Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main.
- deep_check pass · Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main.
- test pass · Reviewed landed diff cb169a0c2316 (status.py, status_board.py, status_dispatch.py, status_overview.py); tests test_dependency_readiness_is_separate_from_request_and_capacity, test_running_worker_identity_is_visible_before_settings, test_parent_can_pick_only_explicitly_linked_children (tests/test_status_topic.py, test_status_workers.py, test_status_board.py) pass on current main.
- regression pass · Status tools only; asserted by the new and existing status tests, all passing (81 passed).
