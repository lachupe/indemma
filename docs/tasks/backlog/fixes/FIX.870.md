---
id: "FIX.870"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "2bbbccb6eeb5 2026-12-04"
stage: "shots"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.870 — One house: a modelled main front plus a plain second door splits into two buildings (FIX.707 follow-up)
## Goal and scope

FIX.707 made `house_of(space, own model)` in bake/building_fronts.py the one key for "one house", so a front with its own hand model stands as a building of its own. The opposite case has a hole: a main front that carries a hand model plus a plain second door of the same space get different keys and split into two buildings. house_faults' `double` check cannot see it, because it uses the same key.

Fact and owner: building.one_house, owner bake/building_fronts.py:house_of

## Acceptance

- A space whose modelled front and plain second door share one building: the plain door is drawn as that building's door (`with`), no second building stands.
- test_building_fronts has a case for it, and house_faults reports a real double.

## Validation

tests/test_building_fronts.py; quick_gate.

## Decisions and evidence

Fable's lane 4 check (storage/caves/wide-lane4/FABLE-VERDICT.md, FIX.707 section). Not on today's map.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: give the plain door the key of its space's modelled front when one exists, in house_of; add the test case
Blockers / unverified: not seen on today's map; found by reading the code
