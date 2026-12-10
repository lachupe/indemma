# 0262 — World pack files the game reads are Godot binary twins
Status: accepted; for the tables of records (rooms.var, edges.var) superseded by 0310
Date: 2026-12-05   Decided by: the user
Tags: bake, release, store, perf, architecture   Tickets: FEAT.519

## The user's words
> For the tests we were saying we want godot binaries, to improve loading. right?

> Just do the conversion to godots binary, no need to measure

(Within the agreed storage plan, option A of Fable's storage advice and ADR 0256: a release is a world pack Godot reads directly;
Godot reads no SQLite, ADR 0220.)

## Decision
- Every JSON bake output the game reads (`bake/godot_variant.py` TWINNED: world.json, heights.json, ledges.json, massifs.json,
  sea_mask.json, surface.json, water.json, edges.json.gz, ways.json.gz, people.json, play_zones.json, room_floors.json,
  mouth_seats.json) has a **binary twin** NAME.var beside it: Godot's own Variant encoding (var_to_bytes / FileAccess.store_var) of
  what JSON.parse gives for the file (every number a float, the JSON's keys and order), in FileAccess's compressed file (deflate).
- **One writer**: `bake/godot_variant.py`, a deterministic Python encoder (same input, same bytes), called where the files are final:
  `tools/world_bake.py` before each manifest, `bake/transform_edges.py` (edges), `bake/transform_people.py` (people, read by the
  Godot steps), `tools/preview_bake.sh` and the store pull (`write_missing`: a twin missing or older than its JSON).
- **One reader path**: `WorldPack` (src/shared/map/world_pack.gd) reads the twin with `FileAccess.get_var()`; no JSON fallback in the
  game. A JSON without its twin is a loud error that names the step that writes it. Tools that want JSON keep reading JSON.
- The twins are world-pack outputs (`bake/manifest.py` OUTPUTS, kept `world`), carried by the store push like the .bin rasters; never
  in git. The JSON files kept in git today (world.json, massifs.json, people.json, play_zones.json, room_floors.json,
  mouth_seats.json, edges.json.gz, steps.json) stay tracked for now (leaving git is the storage plan's own slice).
- `tests/test_world_pack_twins.py` forbids parsing a twinned file's JSON in src/ (ratchet 0) and holds the encoder to bytes Godot
  produced; `tests/world_pack_twins_smoke.gd` holds each twin deep-equal to JSON.parse of its JSON, floats exactly.
- Not twinned: found_land.json (a Godot step writes it after the bake and a local found refresh writes it again; a twin would go
  stale between). The hand's and the play's files in data/world (exits.json, features.json.gz, room_notes.json.gz, map_lineage.json,
  rule_settings.json) are not bake outputs.

## Why
JSON parsing of the bake's files is load time the game spends on every start; Godot's binary decode is native and needs no addon.
One encoder in Python keeps the bake the one producer; Godot's own encoding needs no reader code of ours beyond `get_var()`.

## Consequences
- Until the next release pushes them, a checkout gets its twins from the store pull's `write_missing` (the same writer, the same
  bytes the release will push).
- Godot's JSON parse keeps about 17 significant digits; a number written with more (ways.json.gz holds float32 values printed
  whole) parsed a few units in the last place off. The twin holds the exact value the bake wrote.
- A test that makes a world file of its own writes its twin with test_support's `write_twin()` (Godot's encoder, which the smoke
  holds equal to the Python one).
