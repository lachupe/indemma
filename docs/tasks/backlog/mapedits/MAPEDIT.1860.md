---
id: "MAPEDIT.1860"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
renamed_from: []
owner: "bugs-rock"
verification: {"visual": "Below 11691 the ground falls into the same dark drop as at the Fissure 5110"}
topic_plan: "self"
fast_check: "bridge_smoke"
deep_check: "picture of room 11691 from both sides"
implementers: ["75624235-bf03-4a6b-bbab-62597aee6bd6", "bugs-rock"]
stage: "in-progress"
branch: "mapedit/rock-bake-0102"
worktree: "mume3d-rock-0102"
assignment: {"session": "75624235-bf03-4a6b-bbab-62597aee6bd6", "name": "bugs-rock", "machine": "archalpha", "worktree": "mume3d-rock-0102", "branch": "mapedit/rock-bake-0102", "started": "2027-01-02T09:27:09Z"}
---

# MAPEDIT.1860 — Tharbad 11691: the 'dark chasm' of its words gets the same dark drop as the Fissure 5110

## Request

Room: 11691, Tharbad, whose words speak of a dark chasm under the bridge; compare the Fissure 5110.
Expected result: below 11691 the same dark drop as at 5110, not a lit floor.

## Acceptance

- Below 11691 the ground falls away into the same dark drop as at the Fissure 5110.
- The bridge itself and the rooms at its ends stay as they are.

## Validation

Capture rooms: 11691
Both sides of the bridge and the whole room.

## Edit and acceptance

Finding: the row mume:4321347 of data/props/bridges.json (11691) already carries "under": "chasm", since 2c84a5194b3 of
2026-12-31, which is on main. No change is known to be needed until a picture says otherwise.
Fact and owner: bridge.chasm_bed, bridge_catalogue.gd over_chasm.

## Result and handoff

A picture of the released world has to confirm the drop.

## Found by the map edit session, 2027-01-02

The chasm mark of FIX.2499 can be used for it. Needs a bake.

## Views

Capture rooms: 11691
