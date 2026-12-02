---
id: "FIX.610"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/reds-a@2bcd7fbde"
stage_note: "verified by shots 2026-11-25: a data note added in races.json parked_unused; no look"
verified_before: "2026-12-02"
---

# FIX.610 — Parked Farmer.glb lost its last mobs to Tripo bodies without a parked_unused reason (profiles_smoke red)
## Goal and scope

profiles_smoke parked_use_checks(): every parked body is a named NPC's (mobs.json, notables.json,
zone_models.json) or listed in data/races.json 'parked_unused' with its reason. The mobs-e landing (9113acf2a, 2026-11-21)
rebuilt zone_models.json and Farmer.glb lost its last mobs (the peaceful and muscular farmers to Straw_Hat_Yeoman_Tripo, the
Mayor of Bree to Dunlending_Farmer_Male_Meshy, the elderly herbalists to Townsfolk_Old_Man_Male_Meshy), with no parked_unused
line. The rule is right; the data missed its note. Owned: `data/races.json`.

## Acceptance

- Farmer.glb is listed in 'parked_unused' with that reason, as Traveller_Male.glb was on 2026-11-19.

## Validation

`tests/run_all.sh profiles_smoke --no-cache` on arch: green. `tools/quick_gate.sh` on fix/reds-a before hand-over.

## Decisions and evidence

Follows the Traveller_Male.glb precedent (low-poly Quaternius, lost its last mob to a Tripo body). If the user wants
Farmer.glb kept in use instead (FEAT.110 "use all of the old parked bodies"), pin it on a farmer and drop the line.

## Handoff / resume

Updated: 2026-11-22 (Europe/Berlin)
Commit: fix/reds-a
Implemented: see Goal and scope.
Validation: see Validation.
Next action: coordinator lands fix/reds-a
Blockers / unverified: none
