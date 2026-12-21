---
id: "FEAT.683"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.683 — Burned farmhouse ruin as a House kit house type (a ruin with no door) for ruined Mannish farmhouses
## Goal and scope

Request: the user, 2026-12-19, item 9 of FEAT.682: "Crumbling ruins: a broken hut on a bare square" (Crumbling Ruins 18763: "A pile
of blackened stones, rotting boards and two crumbling stone walls are what remains of the farmhouse. By the looks of it, the house has
been pillaged and burned down"), "Replace all following"; and the standing ask to align buildings with the House kit.

Outcome: the installed Burned_Farmhouse_Ruin (kit ruins-props-1219, piece ruins1219_burned_farmhouse_ruin) becomes a house type of the
one chooser: tools/house_models.py entry and tools/house_waves.py type_of choosing it for ruined Mannish farmhouses whose words say
burned, blackened or pillaged (today House_Ruined, the broken hut). The pipeline cuts a door leaf into every house model; this ruin
has no door, so the House kit decides how a doorless ruin is entered (an open gap as its way in).

Depends on: FEAT.682; FEAT.633 (House kit), ADR 0134, ADR 0384.

## Acceptance

- 18763's farmyard draws the burned ruin instead of House_Ruined; other burned farmhouses likewise; no door leaf on a ruin.

## Validation

House census check; off-screen picture of the Overgrown Farmyard.

## Decisions and evidence

- 2026-12-19: split from FEAT.682 because the house pipeline needs a doorless way-in decision (House kit track).

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: none
Implemented: model installed on models/ruins-props-1219.
Validation: none.
Next action: House kit session: doorless ruin type.
Blockers / unverified: none

## Map-edit package 2026-12-21

MAPEDIT.1466, 9188 Ruined Cottage. The user: "This likely has to be an actual full ruined cottage, built using new kit". Today the census gives it Ruined_Stone_Cottage.glb, a shell with no inside.
Its words for the builder: roof and walls shattered, the south wall barely holding a broken oak door, a small round table in the centre, a broken fireplace in the north wall, a hidden cornerstone down. Its side kit still reads `orcish_hewn`, left from the outpost it was taken out of; it should be mannish.

Capture lines: `m1466:9188:orbit:180:0.6:30`

## Refresh 2026-12-22

Ready for the House kit: FEAT.682 (ruin models) landed as 69b45213aa, 2026-12-20, not verified yet.
