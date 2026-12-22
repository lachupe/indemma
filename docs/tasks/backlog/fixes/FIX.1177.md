---
id: "FIX.1177"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_board.py"}
topic_plan: "self"
fast_check: "tests/test_status_board.py"
deep_check: "tests/test_status_providers.py and live package preview"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
landed: "cb169a0c2316 2026-12-16"
proven: "4c7dd8d3fc2c 2026-12-16 test_status_board.py,test_status_providers.py"
proof_landing: "cb169a0c2316 2026-12-16"
review: {"reviewer": "coordinator-14e05a7e4465", "model": "Gemini Helium (Medium)", "day": "2026-12-19", "scope": "210039c53e533da9bbc67cc8e382fd27655b81c21c2b79d4b72c0e7964010208", "topic": {}, "checks": {"ticket-1": ["pass", "tools/status_board.py:job_groups pairs non-package- launchers with matching package-<id> jobs via land_package.sh (?:--resume )?<id> and keeps unrelated launchers separate (test_package_launcher_uses_command_identity_and_confirmed_gate_phase)."], "ticket-2": ["pass", "JOB_KINDS and queued/landed packages emit 'landing' while direct bake scripts remain 'bake'; tools/status.py:package_phase returns fixed mapped labels from steps.log/land.log tails without exposing raw logs."], "fast_check": ["pass", "Fresh read-only review ran tests.test_status_board, tests.test_status_providers, tests.test_status_page: 96 ran, 95 passed (1 ambient INDEMMA_SESSION_ID env failure re-run with env -u INDEMMA_SESSION_ID passed in 0.189s)."], "deep_check": ["pass", "tests.test_status_providers passed (with ambient INDEMMA_SESSION_ID unset for the unrelated session-runner test)."], "test": ["pass", "Passed in fresh read-only review."], "regression": ["pass", "Callers (status_page.py, status_overview.py, status_board.py) clean. No blocking or should-fix findings (notes in scratch/review-fix1177-fix1178.md)."]}}
closed: "2026-12-19"
---

# FIX.1177 — Count each landing package once and show the actual gate phase
## Goal and scope

Request: User, 2026-12-16, “Nothing is landing, slots are free, but some baking is running on arch”
Outcome: Report the actual landing package once, distinguish landing from bake jobs and show the latest confirmed step.
Depends on: none
Constraints: ADR 0368, read-only on the host. A landing can run without a world bake.

Fact and owner: status.machine_snapshot, tools/status_store.py:put_machine

## Acceptance

- Pair a named coordinator launcher and its matching package even without the launch prefix. Keep unrelated jobs separate.
- Treat land_package as landing. Keep direct bake commands distinct. Show a confirmed gate phase without exposing raw logs.

## Validation

tests/test_status_board.py and tests/test_status_providers.py cover the actual coord and package forms and phase display.

## Decisions and evidence

topic639a reported no bake needed in land.log but displayed twice as bake. Separate cave-shell tests used a temporary directory and no Godot slot.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: feat/topic-readiness
Implemented: Accurate package identity and phase
Validation: See branch gate
Next action: Independent review and live readback
Blockers / unverified: None

## Independent review 2026-12-19 · cb169a0c2316 2026-12-16 · Gemini Helium (Medium) · coordinator-14e05a7e4465

- ticket-1 pass · tools/status_board.py:job_groups pairs non-package- launchers with matching package-<id> jobs via land_package.sh (?:--resume )?<id> and keeps unrelated launchers separate (test_package_launcher_uses_command_identity_and_confirmed_gate_phase).
- ticket-2 pass · JOB_KINDS and queued/landed packages emit 'landing' while direct bake scripts remain 'bake'; tools/status.py:package_phase returns fixed mapped labels from steps.log/land.log tails without exposing raw logs.
- fast_check pass · Fresh read-only review ran tests.test_status_board, tests.test_status_providers, tests.test_status_page: 96 ran, 95 passed (1 ambient INDEMMA_SESSION_ID env failure re-run with env -u INDEMMA_SESSION_ID passed in 0.189s).
- deep_check pass · tests.test_status_providers passed (with ambient INDEMMA_SESSION_ID unset for the unrelated session-runner test).
- test pass · Passed in fresh read-only review.
- regression pass · Callers (status_page.py, status_overview.py, status_board.py) clean. No blocking or should-fix findings (notes in scratch/review-fix1177-fix1178.md).
