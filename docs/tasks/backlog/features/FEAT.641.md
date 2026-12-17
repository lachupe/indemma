---
id: "FEAT.641"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_workers.py"}
topic_plan: "self"
fast_check: "tests/test_status_workers.py"
deep_check: "tests/test_status_providers.py and live readback"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
landed: "727b266111cc 2026-12-16"
proven: "4c7dd8d3fc2c 2026-12-16 test_status_providers.py,test_status_workers.py"
proof_landing: "727b266111cc 2026-12-16"
stage: "live"
branch: "feat/topic-readiness"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.641"
---

# FEAT.641 — One Workers settings form with a single card per account
## Goal and scope

Request: User, 2026-12-16, “The config on workers page now feels very counter intuitive and redundand - it has like twice every setting”
Outcome: One account card per profile, one set of shared limits and one atomic save. Distinguish order from parallelism and shared defaults from account exceptions.
Depends on: FEAT.640
Constraints: ADR 0388, 0389. Preserve limits, routing, active workers and provider identities unless changed by the user.

Fact and owner: status.worker_run, tools/status_workers.py:locked

## Acceptance

- Render each account once with both usage windows and a clear assignment order. Put less common limits and naming in expandable controls.
- Save together with revision and validation checks. An unrelated edit must not switch coordinator routing.

## Validation

tests/test_status_workers.py and tests/test_status_providers.py cover the combined form, rejection of partial saves and unchanged routing. Check rendered controls after rollout.

## Decisions and evidence

Use one save action. Keep the existing global safety limits and visibly label per-account overrides.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: feat/topic-readiness
Implemented: Worker configuration
Validation: See branch gate
Next action: Independent review and live readback
Blockers / unverified: Test saves use only temporary ledgers
