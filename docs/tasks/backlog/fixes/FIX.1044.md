---
id: "FIX.1044"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "211c67cc1a82 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1044 — ground_model_smoke and ground_jobs_stress_smoke reach SecretWays' private caches (stale _sensitive, red on main)
## Goal and scope

ground_model_smoke (and ground_jobs_stress_smoke) cleared `terrain.ways._sensitive`, a private SecretWays cache that
243fc10f1b (cut 10) moved into the baked GroundInput: a parse error, red on main (reported by Bake reshaping,
2026-12-10). The cause is tests reaching into private cache fields. SecretWays.forget() is the one way to drop the
remembered offsets; the three ground tests call it. The GroundInput is baked data and stays.

Fact and owner: none (test access to a runtime cache).

## Acceptance

- No test touches `ways._*`; ground_model_smoke, ground_jobs_stress_smoke, ground_build_smoke green.

## Validation

The three ground smokes; quick_gate.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/secret-faces
Implemented: SecretWays.forget(); tests call it.
Validation: pending
Next action: run the tests, gate, hand over.
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (211c67cc1a 2026-12-10 A found secret is held on every face of its way; tests forget SecretWa); not re-verified by picture.
