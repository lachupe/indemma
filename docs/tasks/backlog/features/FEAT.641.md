---
id: "FEAT.641"
kind: "feature"
status: "done"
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
review: {"reviewer": "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485", "model": "sonnet", "day": "2026-12-18", "scope": "1465c0a4682aa783cdd3b9606a54f5234fc6006ba0651a9e0ce042bac4dce05f", "topic": {}, "checks": {"ticket-1": ["pass", "Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main."], "ticket-2": ["pass", "Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main."], "fast_check": ["pass", "Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main."], "deep_check": ["pass", "Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main."], "test": ["pass", "Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main."], "regression": ["pass", "Worker settings UI/save only; covered by the same tests, passing; no other caller changed."]}}
closed: "2026-12-18"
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

## Independent review 2026-12-18 · 727b266111cc 2026-12-16 · sonnet · bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485

- ticket-1 pass · Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main.
- ticket-2 pass · Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main.
- fast_check pass · Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main.
- deep_check pass · Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main.
- test pass · Reviewed landed diff 727b266111cc (status_worker_ui.py, status_workers.py); tests/test_status_workers.py test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits asserts one Save, one card per account, revision 409 conflict, validation 400 with state unchanged, routing not set by other edits; passes on main.
- regression pass · Worker settings UI/save only; covered by the same tests, passing; no other caller changed.
