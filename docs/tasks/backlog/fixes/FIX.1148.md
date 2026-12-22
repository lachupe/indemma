---
id: "FIX.1148"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "7d4601d88117 2026-12-15"
closed: "2026-12-16"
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

## Closure on 2026-12-16

7d4601d881 added explicit catalogue paths to the folder scan. Only the stationary horse failed before regeneration. Stand-in checks passed and KitLoad returned one fitted surface. Packaged installation remains untested.

The user approved the UI branch on December 15 and the architecture review cleared it (board 481eba5c76f5). The branch landed through 07dc78d882. This legacy closure uses the recorded checks and branch approval under ADR 0370. No new screenshot verdict or individual acceptance is implied. File a recurrence if the symptom returns.
