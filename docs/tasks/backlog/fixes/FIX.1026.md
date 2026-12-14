---
id: "FIX.1026"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "1107ec1eb9eb 2026-12-11"
stage: "shots"
branch: "fix/1026-codex"
stage_note: "landed 2026-12-11, test-only: python3 tools/verify_tickets.py prove FIX.1026 (no pictures)"
prove_by: "room_dossier_smoke,test_tiers_declared.py"
---

# FIX.1026 — The room dossier shows no Props in its Developer section
## Goal and scope

The dossier of a room lists its props under Developer; on the first bake of the edges switch the section Props is missing.

Found by room_dossier_smoke on the first bake after the edges port (the new bake). State of the test: parked on main in tests/tiers.txt (the user, 2026-12-09: "Disable, land"): "red on the first bake of the edges switch; the Developer section Props is missing from the dossier".

Failing checks (verbatim from the sources):

- `the Developer section Props is missing from the dossier  (the reason line in tests/tiers.txt; the check's own line is in the m3-map log)`

red on the new bake with main's code (m3-map); green in the solo run of hunt/integ.

Cause: the parked fixture had a raw `hand` entry and no baked room looks. `RoomDossier.props()` gets its items from `MapOverlay.room_items()`, which reads the resolved look. With no look, the anvil yielded no row and the empty Props section was omitted. The shared `bake_made_up()` call from `77e0216b60` is already on this branch and supplies those rows through `BakedFixture`. The real-map part still called the bake-time `LayoutPipeline` and resolved layers afresh. It now uses `open_baked_map()` to exercise the client reader.

Related: none found.

Fact and owner: `overlay.merged` is owned by `tools/found_gd/layout/overlay_merge.gd:merge_layer` and `layout.placement` by `tools/found_gd/steps/found_tool.gd:hand_layout` (`tools/facts.py who`). `BakedMapLoad.open_map()` reads those outputs and connects `MapOverlay` to `BakedRooms.looks()`. The Python room step emits the look through `bake/room_facts/look.py:resolve`. The dossier displays the prop name and origin returned by `MapOverlay.room_items()`. This repair uses those owners and adds no writer.

## Acceptance

- room_dossier_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run room_dossier_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.
- The parking commit `b6893dfca5` changed the tier from `map` to `parked`. All original assertions remain. With `--map`, the smoke also selects a room with props from the loaded bake and checks that its Developer section reports each prop and its origin, independent of room IDs or counts.

## Handoff / resume

Updated: 2026-12-11 Europe/Berlin
Commit: Uncommitted in `fix/1026-codex`. Git could not create the index lock on the read-only filesystem. Changed paths are `tests/room_dossier_smoke.gd`, `tests/tiers.txt` and this ticket.
Implemented: Restored the map tier. The synthetic fixture still checks the hand-placed anvil through the shared bake fixture. The real-map check now uses the client reader and covers the Props section as well as Height.
Validation: `python3 tools/tiers.py --write` and `python3 tools/task_index.py check` succeeded. `python3 tests/test_tiers_declared.py` passed all 9 tests.
Next action: Run `room_dossier_smoke` by name with `--map` on the current bake, then run the quick gate.
Blockers / unverified: Godot compilation, the fixture and real-map smoke results, and the gate await the user's run.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (1107ec1eb9 2026-12-11 room_dossier_smoke reads the client's baked map and runs in the map ti); not re-verified by picture.
