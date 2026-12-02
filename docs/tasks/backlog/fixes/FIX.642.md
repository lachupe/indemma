---
id: "FIX.642"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified 2026-12-02: its smoke passes on main (UI Fixes' --no-cache triage, storage/tmp/reds-triage); test-red ticket, user to close"
proven: "272b8c6a953d 2026-12-02 buildings_smoke,smial_roofs_smoke"
---

# FIX.642 — buildings_smoke red on main: the stair model in 106593 reaches 0.48 into the building's lid
## Goal and scope

buildings_smoke fails on main c8a67a35f (found by the Special Objects session on 2026-11-24, before its own branch): "MapRoom_106593/.../StairModel reaches 0.48 into the lid of building 106593". A stair model inside building 106593 pokes through the house model's lid.

## Acceptance

- buildings_smoke green on main.
- The stair stays inside its building at its cause (stair height or lid height), no per-room exception.

## Validation

tools/quick_gate.sh buildings_smoke; a capture of 106593 from outside.

## Decisions and evidence

Likely from FEAT.271's house models (11-23/24); the full verifier of 2026-11-24 night should name the landing.

2026-11-25 (Special Objects session): 106593 Rancid Cocoons (TUNNEL, a spider lair) has a way up to 106703 Creaking Boughs, a
FOREST room on the same storey 7 cells west, not above it. The stair model (RoomWaysBuilder.way_model()) rises the way's full
reach in place; the lid (MapRoof.fit()) is lifted only by the rooms' wall tops, so the stair stands 0.48 through it. Open: why
this tunnel room is a lidded building at all, and whether a way up whose room is not above should rise into the lid.

2026-11-25 cause: 106593 Rancid Cocoons is a room inside a giant tree trunk (space:inside-a-dark-trunk; readings_skies: up_a_tree), whose
place reading gives it a roofed look ("silver-white lines the ceiling"), so MapBuildings lays it a lid. Its way up climbs the trunk to
106703 Creaking Boughs (drawn elsewhere on the storey): the ground way's stair (Ground/Ascent/.../StairModel) rises its full reach, and
MapRoof.fit() lifted a lid only by the rooms' wall tops. Fix: fit() also lifts it over each room's way up (Ground/Ascent), in the lid's
frame as wall_top() reads; the test's own rule (nothing built in a building's rooms reaches into its lid).
buildings_smoke on the branch (map): pass, 188 lids sampled, 34 lifted, the nearest thing 0.15 under a lid; smial_roofs_smoke pass.

## Handoff / resume

Updated: 2026-11-25 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: MapRoof.fit() lifts a lid over its rooms' way up
Validation: buildings_smoke and smial_roofs_smoke pass on the branch
Next action: land
Blockers / unverified: none
