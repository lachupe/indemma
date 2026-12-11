---
id: "FIX.1075"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ada968cb022f 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1075 — A failed gate record names its failed checks
## Goal and scope

fix/flying-doors 1c734c460b committed invalid JSON in tests/frame_pieces_ratchet.json. Its gate did fail (status 1,
checks_failed true), but the record and the handover line named no check, so the failure read like the shared
elven_roof red and the branch was handed over. Owned paths: tools/quick_gate.sh, tools/gate_results.py.

Fact and owner: gate.record (tools/gate_results.py writes the record; quick_gate.sh passes the failed check names).

## Acceptance

- Every non-test check that fails the gate (syntax, gdlint, uid, untracked-uid, python-pick, tests-incomplete,
  stopped-red, python, json:PATH) is listed in record.json `bad_checks`.
- The gate summary and the handover check's refusal name those checks.

## Validation

tests.test_gate_results, tests.test_quick_gate_gate (broken JSON names json:data/thing.json), tests.test_handover_check:
69 tests OK. quick_gate on the branch.

## Decisions and evidence

None beyond the above.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: fix/gate-names-checks
Implemented: bad_checks list in quick_gate.sh, recorded and named by gate_results.py.
Validation: see above.
Next action: land.
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (ada968cb02 2026-12-11 A failed gate record names its failed checks); not re-verified by picture.
