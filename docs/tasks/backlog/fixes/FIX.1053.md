---
id: "FIX.1053"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "2650d8a95bad 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10, test-only: python3 tools/verify_tickets.py prove FIX.1053 (no pictures)"
prove_by: "elven_lids_map_smoke,smial_roofs_smoke"
---

# FIX.1053 — Main red: smial_roofs_smoke: turf lids come out thatch, shingles or slate after rip-out cut 14
## Goal and scope

tests/smial_roofs_smoke.gd: hobbit-hole (smial) rooms must have turf lids and their hill models; they come out thatch, shingles or slate with no models. Found red on a clean main while gating PERF.43 (far ring); not caused by that branch.

Fact and owner: the owner named above finds the fact with `tools/facts.py who` while fixing.

## Acceptance

- The test passes on main for the reason its check names, the check unchanged.

## Validation

`tests/run_all.sh --jobs=1 TEST` with the test named in the title, then quick_gate.

## Decisions and evidence

Failing lines, word for word:
- 44 "has a turf lid: thatch/shingles/slate"
- "0 models, 44 hills"

Proven: main 36a48d3383 and 98ba11b581, throwaway worktree, test alone. First seen: 2026-12-10.
Cause so far: MapBuildings.building() lost its roof facts in Bake reshaping's rip-out cut 14 (200ac41a6e) (code reading). Owners: Bug Fixes and Bake reshaping.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: this branch, fix/1053-smial-lids
Implemented: cause: the test was a second path. It laid the map out itself and fed MapRoof the bake-internal MapBuildings.building() cluster, which never carries the `roof` facts (smial, house, ways, elven_roof, culture_around, keeps_inside); those are decided once in MapBuildings.records()/roof_facts() and baked into layout.buildings, which the game reads through BuildingIndex (since rip-out cut 14, 200ac41a6e). With no `roof.smial`, MapRoof fell back to thatch/shingles/slate and no turf model. The game's chain (bake roof_facts -> layout.buildings -> BuildingIndex -> MapRoof) was intact. Fix: the test opens the baked map as the game does (open_baked_map) and reads buildings through BuildingIndex, as elven_lids_map_smoke did in 69cdf00d01; its checks unchanged; its comments deleted.
Validation: `tests/run_all.sh --jobs=1 smial_roofs_smoke` passes on the current bake: 44 holes, 32 models, 12 hills (5 kept open), no walls round 3 models at 2175. No bake needed.
Next action: coordinator lands.
Blockers / unverified: none
