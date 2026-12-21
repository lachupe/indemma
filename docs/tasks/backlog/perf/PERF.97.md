---
id: "PERF.97"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.97 — Cave shell file onto the room tiles' binary index tables (RTL1), JSON header removed
## Goal and scope

`cave_shell.bin` (bake/cave_shell/step.py, read by TileStore) still carries a TIL1 JSON header that the game parses whole
at load (407 KB: frames, rooms, halls, doors, rocks, code). Since PERF.36 session 7 (perf/36-tiles-store) `room_tiles.bin`
uses binary sorted index tables (RTL1) written by `bake/tiles/pack.py write_rooms_file()` and read by
`TileStore.read_rooms()`. Two headers live side by side for a short while (Bake reshaping's answer, 2026-12-11); this ticket
removes the TIL1 header: the cave shell's index goes onto the same tables, its halls, doors and rocks as their own binary
section or table, and `pack.write_store`, `pack.read_store` and TileStore's JSON header path are deleted.

Owner: the Caves session (PERF.78's owner). Do not start before perf/36-tiles-store lands.

Fact and owner: room.static_geometry and the cave shell's row in docs/contracts/facts.json (`tools/facts.py who cave_shell.bin`).

## Acceptance

- `cave_shell.bin` has no JSON in it; TileStore has one index reader.
- `pack.write_store`, `pack.read_store` and `TileStore.parsed` for headers are gone, forbidden in facts.json.
- The cave shell's tools (cave_shell_identity, side_closers_census, cave_shell_census, checks) read the tables.

## Validation

tests/tile_store_smoke.gd, the cave shell tests, quick_gate; the release's cave shell census.

## Decisions and evidence

- REVIEW 2026-12-11 (`<storage>/bake-review-1211/REVIEW.md`, G8 and section 3.2 point 4).
- Bake reshaping 2026-12-11: "Make the RTL1 index tables one writer and reader in bake/tiles (pack.py plus TileStore), file a
  ticket to the Caves owner to move cave_shell.bin onto them (halls, doors and rocks as its own section)".

## Handoff / resume

Updated: 2026-12-11 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after perf/36-tiles-store lands, the Caves session moves cave_shell.bin onto the RTL1 tables
Blockers / unverified: perf/36-tiles-store not landed

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch docs/bake-goal-adr copied 2026-12-16; branch deleted. Its two doc lines are applied in docs/plan/bake-track.md: this ticket is named in the cave-shell row ("ticket being filed" is gone), and the recorded land.sh fault: land.sh gates before it checks that a resume of the kept bake is acceptable, so a refused resume wastes a gate (check the resume first).

## Refresh 2026-12-22

Ready. The RTL1 tables it waits for are on main (a5aa52cd5b, 2026-12-11, bake/tiles/pack.py); the branch perf/36-tiles-store is gone. Still to do: bake/cave_shell/checks.py:113 reads the old form with `pack.read_store`.
