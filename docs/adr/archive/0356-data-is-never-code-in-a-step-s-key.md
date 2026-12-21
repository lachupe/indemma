# 0356 — Data is never code in a step's key
Status: superseded by 0460
Date: 2026-12-14   Decided by: the user via Bake reshaping
Tags: bake, perf, architecture   Tickets: MAPEDIT.1330

## The user's words
Bake reshaping, relaying the user's top priority: "a one-room map edit (MAPEDIT.1330) reran nearly the whole bake (72 min)." The root, as
agreed: "a data file is never code in any reach (Godot or Python)"; "code keys hold code only; overlay layers are per-room data (already
ingested); tables are a step-level data key beside the code key; ratchet at 0 (no data/ path in a code key, no overlay layer in a data
row)."

## Context
`manifest.gd_files()` put every `res://data/` file a reached script names into a Godot step's reach, and `MapOverlay.DEFAULTS` names the 22
overlay layers, so every Godot step's code key held them; bake/folders.json data rows (layout, layout_rooms, edge_land, way_land, way_seat)
listed the same layers and `static_code()` summed them. An edit of one room in layout_hand.json made 3l and 6e "redone for code (files: the
Godot reach)", 8f "678 of 678 tiles dirty (cold: the Godot reach)" (597 s) and 8t "0 stamps kept" (518 s).

## Decision
- A code key holds code only: `gd_files()`, `godot_sums()`, `static_code()`, `_row_code()` and room_tiles `code_stamp()` hold scripts,
  shaders, extensions and the engine. `gd_data()` returns the data files the reach names; `godot_reach()` (NEEDS BAKE) and a step folder's
  `static_sums()` keep them, so a data edit still needs a bake and still runs the step.
- Two kinds of data:
  - The overlay layers (bake/shared/overlay_defaults.py `DEFAULTS`, equal to `MapOverlay.DEFAULTS`) are per-room data. The ingest takes
    every section of every layer into entry pieces; a step reaches them through its room inputs, never through a key. 8t's family stamp
    holds the room's own overlay digest (`RoomTileKeys.with_own()`); 8f's tiles read only job files whose rows are in its tile records.
  - Every other data file a step reads (its row's data and the reach's `gd_data()`, without the layers) is a table: `manifest.step_data()`,
    the step's data key beside its code key. `code_ran.Kept` keeps `<set>|<static>|<data>`; a table change runs the step (`fresh()` is
    false) with its code still current, and its line says "data: FILES". 8t keeps a stamp only where code and tables are both the same.
- Ratchets at 0 (tests/test_data_not_code.py): no `data/` path in a Godot step's code sums or 8t's code stamp; no overlay layer in a row's
  data or a step's tables.

## Why
A code key that holds data makes every data edit look like a code change, so the step's per-piece keys are thrown away. Data edits reach a
piece through that piece's own inputs; a table every piece reads redoes every piece, as it must.

## Consequences
- Supersedes in part ADR 0354: Decision 2's "a Godot step's code stamp (room tiles included)" keying found.json by `sum_of()`, and
  its last Consequences bullet (the Godot steps' reach naming found.json). found.json is an overlay layer: in no code key; the step
  folders' sums and the bake's input sums still key it by `sum_of()`.
- The first bake after this runs each keyed step once (its kept state has no data field).
- land_inputs keys its tiles by the regions' land of its ranges (it read regions.json as a table before).
- `data/world_overlay.json` (the user's own overlay) stays a table of the layout rows.

## Sources
bake/shared/manifest.py (`gd_files`, `gd_data`, `static_code`, `step_tables`, `step_data`), bake/shared/code_ran.py (`Kept`),
bake/inputs/ingest.py, bake/room_tiles/produce.py, bake/room_tiles/room_emit.gd, tests/test_data_not_code.py, tests/room_tiles_smoke.gd.
