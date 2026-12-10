---
id: "FIX.1023"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: one look at the named rooms, then fix the cause or the check
Blockers / unverified: the suspected cause is the triage's reading, not proven
