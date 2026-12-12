---
id: "FIX.731"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/plate-holds-opening-731"
---

# FIX.731 — B10a follow-up: a plate grows to hold its way-down opening only where the land already lies at its floor (growth removed 11-30: it cut the land, seams)
## Goal and scope

B10 step a (FIX.606) first grew a natural or cultivated room's flat core in the planes stage until its plate held the way-down opening
(planes_region.core_holding_opening(), up to 6 points a side). On the package bakes of 2026-11-30 that growth flattened the core to the
floor and cut the land beside it: 54 rooms with a way down dented against main, 40 of them grown; 97983's hollow 1.25 failed the
ground seams band (s1130c-e). The growth was removed (caves/b10c-ways-up 3782d9d56): the planes are main's, and the bake's final fit
(vertical_ways.write()) records each opening where the plate holds it, else the nearest spot that does, else lists it ("no spot holds
the opening", about 76 plated rooms, FIX.606's remainder).

## Acceptance

- A core grows toward the opening only over points whose land already lies within a step (STEP_MAX) of the room's floor and never past
  its own block or over a face side (the 8548 ledge rule): growth never cuts or fills land.
- Dry run on the PLANES output (not only the side stage): ground_seams, ground_stand and ground_walk_peaks not rising; side checks T0..T9 0;
  "no spot holds the opening" falling.

## Validation

python3 tools/vertical_ways_census.py; the verify's ground lines on a world baked through the planes stage (copy).

## Decisions and evidence

Caves, 2026-11-30. Block B10 (docs/tasks/blocks/BLOCKS.md). Parent: FIX.606.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: b8fef2dfd1 (12-04) way down core grows to hold opening; a13f4ceebc ratchet 10 after FIX.731
