---
id: "FIX.1148"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "7d4601d88117 2026-12-15"
stage: "shots"
branch: "fix/ux-review-dec14"
stage_note: "landed 2026-12-15; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1148 — Include creature models used by room props in the loading stand-in catalogue

## Goal and scope

Include any room prop that uses a model outside the normal world-model scan in the generated
catalogue (model.stand_in, tools/model_stand_ins.gd).

## Acceptance

- Every available built-in or imported nature piece has a current model row.
- A room can stream the stationary horse with a non-empty stand-in. Keep missing-row diagnostics.

## Validation

stand_ins_smoke, test_model_stand_ins and a direct KitLoad.stand_in check on the reported model.

## Decisions and evidence

The folder scan skips creatures. The static horse comes through NatureKit and KitLoad, unlike
animated creatures. The audit failed only for that horse. Read the actual piece catalogues as
well as the folders. Regeneration also applies the existing gem rule to the broken arch fragment.
The horse now produces one surface with the source model's bounds.
