---
id: "FIX.1023"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ada391a4e665 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1023 — A river's bank does not take the slope and shade of the floor across its side: both read 0 at 8556
## Goal and scope

Where the floor across a river room's side slopes, the bank should lean and shade with it. At 8556 the bank's slope and shade are 0 against 10.664 and 30.984.

Found by terrain_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `A river's bank takes on the slope of the floor across its side: worst 10.664 at 8556/south 8562 (2): 0.000 against 10.664`
- `and its shade: worst 30.984 at 8556/north 8557 (1): 0.000 against 30.984`

2 checks red on the new bake (solo, the explorer's map); the made-up checks are fixed and green.

Real fault or stale test: Not settled: a real fault if the bank no longer reads the neighbour's floor; a stale test if the check reads the neighbour's floor from a record the game no longer fills.

Suspected cause (from the sources, not proven): the bank no longer reads the neighbour's floor (ground or cover lane), or the check's source record is empty after the edges port.

Related: FIX.372 (river and course water edges, names 8555/8556), FIX.895 (another terrain_smoke red, R2c: a different check).

Capture rooms: 8556, 8562, 8557

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- terrain_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).
- The record says which it was: a fault of the game (fixed in the bake or the game) or a stale check (rewritten for the baked readers).
- The rooms of the `Capture rooms:` line look right in the game.

## Validation

Run terrain_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Diagnosis (2026-12-09, the after-bake worker)

- Not proven. Reading only: the game's bank profile reads the baked edge grid, the test compares it with the bake rule TerrainFacts.grid_floor (rooms 8556, 8557, 8562); if so it is class C (two sources in one check). Nothing was run. Left: all of it.

## Diagnosis (2026-12-10, the bug fixes session)

A fault of the game, not a stale check. Probe on the shipped bake: 8556, 8557 and 8562 are grid floors (on grid, surfaced, an edge grid
of ReliefMaths.GRID_SIZE), and GroundHeight.relief() gives them a 12-value flat relief, the stand-in the bake writes for every room
with a land edge (GroundChoice.ground_shape(): TerrainFacts.flat_relief() when the relief is empty and the edge is not).
MapTerrain.bank_profile() took its grid branch only for an EMPTY relief, a test written before the stand-in, so the branch never ran:
the bank fell through to the relief branch over the flat stand-in and read 0 slope and 0 shade. The grid branch now asks only
GroundHeight.room_on_grid(), the owner of "this room's ground is its edge grid". The other readers of relief() (soil skirt, room
bands, bridge abutment) read relief and edge together through ReliefHeight.drawn_height(), where the stand-in is right.
FIX.1058 (filed 2026-12-10 on fix/796-deck-water) is this ticket again; it closes as a duplicate.
Un-parking terrain_smoke showed three more stale spots, all from rooms now building over frames: it read a room view right
after reload_visuals() and after keypad moves, and it held a teleport's destination tile hidden before the room was built. The
test now waits for the scene to settle (settle_scene(), the window's own drawn_whole()) and holds the rule: a BUILT room hides
its distant tile (MapHorizon.sync_details()).

## Handoff / resume

Updated: 2026-12-10
Commit: see branch fix/1023-bank-grid
Implemented: bank_profile's grid branch on room_on_grid(); terrain_smoke back in the map tier
Validation: terrain_smoke -- --map on the shipped bake: ok, 438 checks (bank slope and shade green)
Next action: land; look at 8556 from the bank in the game
Blockers / unverified: the look at the named rooms

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (ada391a4e6 2026-12-10 A river's bank reads the slope and shade of a grid floor across its si); not re-verified by picture.
