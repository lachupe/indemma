---
id: "FEAT.603"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.603 — One ground and tree producer for room tiles (8t)
## Goal and scope

Step 8t (177.0 s cold) uses Python to run Godot shards and store changed results. In
`bake/room_tiles/room_emit.gd`, `RoomFloor` produces ground and `DressingSite` places trees.
The game also calls them in `map_terrain.gd` and `terrain_dressing.gd`. Coordinate the Python port
with PERF.36, which owns the tile format, loader and runtime integration. Part of FEAT.586.

## Acceptance

- 8t reads pieces, runs no Godot and writes room-family pieces for 8tp. Keep one implementation of each
  ground and placement rule. Migrate the game's fallback for missing or stale rows and changed knowledge
  or overlays in the same change. Remove the displaced producers and forbid duplicate decisions.
- Require equality with the Godot shard reference after packing (8tp) and export (8te). Compare decoded
  ground vertices, normals, indices, UVs and materials, plus tree models, transforms and marks for every room.
  Include absent families and both full and light kits.
- `bake/room_tiles/kinds.py` hashes producer sources and `bake/tiles/pack.py` embeds them in `room_tiles.bin`.
  Replace that stamp and the corresponding `RoomTiles.stale_code()` check together. Changes to the actual
  producer must invalidate its pieces. The game must accept fresh compatible tiles and reject stale ones
  without requiring removed sources. Preserve per-room overlay and knowledge checks. Header bytes may change.
- Only the final exporter writes the game binary. Props decisions belong to FEAT.606.

## Validation

Set `work` to a prepared scratch run through 8f with the matching store. Run production, packing and export in order.

```sh
python3 -m bake.step_folders try 8t --work="$work"
python3 -m bake.step_folders try 8tp --work="$work"
python3 -m bake.step_folders try 8te --work="$work"
```

Test successful load and fallback with changed code, overlay and discovery answers. Check a removed family
and compare decoded results with the same-input shard reference, independently of the stamp.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12). See [PERF.36, Ownership](../perf/PERF.36.md#ownership-2026-12-11).

## Handoff / resume

Updated: 2026-12-13
Commit: none
Implemented: nothing yet
Validation: none
Next action: start when the track takes it
Blockers / unverified: none
