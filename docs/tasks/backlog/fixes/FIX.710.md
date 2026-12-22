---
id: "FIX.710"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.1087"
closed: "2026-12-12"
---

# FIX.710 — A squeezed house's lid floats over its walls: the lid keeps the row's eave height while its scaled walls stand lower
## Goal and scope

The user, 2026-11-29: "there is often a gap between the roof and the walls, when a smaller or squeezed house stands in a
row with normal sized houses. The roof then takes the same height as other homes and down scaled house walls are lowered.
So there is a gap."

A lid (MapRoof) sits at `eave_height()` (BASE 4.15, the kit's wall top) and is only ever lifted by fit() (tallest thing under
it, up to MAX_BASE). A house the layout squeezes (scaled walls in a row) stands lower, but its lid keeps the full height, so a
band of sky shows between its walls and its eaves (the fascia board closes only small gaps). Owned paths:
src/runtime/rooms/map_roof.gd (eave_height, fit, wall_top, build_fascia) and whatever scales the squeezed house's walls.

## Acceptance

- Every lid sits on its own building's wall tops (plus CLEARANCE), whatever the walls' scale: never level with the row when
  its own walls are lower.
- A map-wide rule check (map tier): for every MapRoof, lid base minus its own walls' top <= CLEARANCE + a small tolerance;
  a ratchet at 0, not a room list (AGENTS.md principles 1 and 2).

## Validation

The new map-tier check; tests/elven_roof_smoke.gd and the town lid smokes stay green; an off-screen capture of a row with a
squeezed house before and after; tools/quick_gate.sh (plain).

## Decisions and evidence

- Not FIX.179 / FIX.399 (floating town lids from closed sides, done).
- Filed with FEAT.407 (Rivendell roof kit) on feat/rivendell-house-kit, the same file.

## Handoff / resume

Updated: 2026-11-29 (Europe)
Commit: feat/rivendell-house-kit
Cause: a building's lid is one height over all its rooms (LidPlacement.lid_transform(): the tallest room's drawn scale), but each
room's walls stand at its own scale (MapLayout.scale_of(), MAPEDIT.14). A building holding rooms drawn at different heights (a
squeezed house joined by exits to full-size ones) had its lid at the tallest room's height, a band of sky over the lower rooms.
Census (tests/lid_height_map_smoke.gd, before the fix): 5 lids float 1.0-1.4 over a room's walls, Bree/Tharbad/Fornost among them
(A Grand Foyer 1763, The Mayor's Office 2217, The Soldiers Quarters 3864, The Writing Room 3916, Chieftain's Quarters 13233).
Implemented: MapBuildings.by_height()/register(): a group of rooms joined by exits is one building per run of rooms drawn at one
height (HEIGHT_TOLERANCE 0.02), so the lower rooms get a lid of their own at their own height; tests/lid_height_map_smoke.gd (map
tier, ratchet 0, in tests/tiers.txt). After the fix: 0 floating of 1109 lids; elven_lids_map_smoke, elven_roof_smoke,
plain_roof_smoke green.
Validation: the new test; quick_gate result in the branch report. No before/after capture: a landing package was running
(coordinator_status.sh), so the Light off-screen capture was skipped. Views to take later: 2217, 1776 and 13234 `orbit:30:35:34`.
Not mine and failing before the change on adra.xml: buildings_smoke (Post Office slab), elostirion_roof_smoke (surround).
Next action: take the capture when no package runs; the coordinator's look. Side effect to judge: the lid over the lower rooms
comes off separately from the taller part's when the character stands inside only one of them.
Blockers / unverified: the captures.

### Slice 2026-12-03 (lane 5B, fix/lane5b-minis): stale, already fixed on main

Evidence: tests/lid_height_map_smoke.gd (map tier, ratchet 0) on main 859f3b20c with the shipped bake: "lids: 1133; rooms drawn lower
than full size under them: 272; floating over a room's walls: 0" (log <storage>/wide-1203/l5b-measure/lid_height_map_smoke.log).
The cause and fix are the 2026-11-29 ones above (MapBuildings.by_height(), tools/found_gd/rooms/map_buildings.gd), landed. No code change in
this slice; map_roof.gd eave_height()/fit() untouched. Blue Mountains (FIX.797 size slices) said no overlap. Pictures still owed: the
views named above (2217, 1776, 13234 `orbit:30:35:34`) for the verifier.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/rivendell-house-kit@f86f5f9de
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Superseded 2026-12-11 by FIX.1087

FIX.1087 states the same defect with probe numbers (5 town lids, town_sides_smoke). Closed 2026-12-11 in the Track C triage: duplicate of FIX.1087.
