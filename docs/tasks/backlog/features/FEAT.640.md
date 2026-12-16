---
id: "FEAT.640"
kind: "feature"
status: "needs-verification"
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
stage: "live"
branch: "feat/topic-readiness"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.640"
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
