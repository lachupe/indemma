---
id: "BAKE.128"
kind: "bake"
status: "parked"
priority: "P1"
area: "feature"
renamed_from: ["FEAT.603"]
owner: "unassigned"
---

# BAKE.128 — One ground and tree producer for room tiles (8t)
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
- Only the final exporter writes the game binary. Props decisions belong to BAKE.131.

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

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch feat/bake-603-tiles copied 2026-12-16; branch deleted. A worker stopped at a design call for step 8t (ticket text only; no code, no reference taken). Facts are as of 2026-12-12 and need a re-check against main (the game's producers may have moved). The next action stays as above; this call needs the owner's or the user's pick of A, B or C first.

```
Commit: branch feat/bake-603-tiles (ticket text only)
Implemented: nothing; the worker stopped at the brief's stop condition before deleting anything
Validation: none (no reference taken, no step run)
Next action: the owner or the user picks one of the options below; the port starts after that call
Blockers / unverified: a design call. The game runs both producers live, so a Python 8t would be a second
implementation of every ground and placement rule:
- `MapTerrain.build` calls `RoomFloor.of()` for EVERY room build, also when the stored tile is fresh: the game takes
  `ground.facts`, `metas`, `ground_across`, `shaped`, `laid`, `dressed`, `deferring` from it. Only the sink (mesh
  arrays) comes from `RoomTiles.sink_of()`; `ground.produce()` runs when that returns null (file code stamp
  changed, room absent, overlay digest differs, or the player's knowledge answers a recorded ask differently).
- `TerrainDressing.dressing_job` calls `DressingSite.of()` for every dressed room (`play_area`, `mood`, `species`
  are read even when rows come from the store); `DialRanks` calls `DressingSite.dialled()`;
  `DressingPlan.warm()` builds a site.
- The knowledge input is per player (`DiscoveryPolicy`: secret exits, unvisited arms) and the overlay is live
  (finds, map edits), so no bake can cover every variant: the game must be able to produce any room itself.
  The game is Godot and cannot run Python.
Options: (A) keep GDScript as the one implementation and leave 8t on Godot shards, replacing only the stamp;
(B) move the producers into the C++ core once, loaded by the game as GDExtension and by the bake through ctypes
(bake/shared/native.py already does this for kernels), one implementation for both; (C) Python in the bake and
the game drops live production (draws only stored rooms; a player's different knowledge or a live overlay edit
would no longer change the ground or trees until the next bake), which contradicts PERF.36 ("A world without the
store draws as it does today") and needs the user's word.
Size, for pricing: the stamp's reach is 193 GDScript files, 43k lines (most reached by class name only); the
producer code proper (RoomFloor, GroundProducer, RoadLines, GroundHeight, ReliefMaths, WorldSurface, DressingSite,
NatureKit, TerrainPlacing, PiecePlacer, SideDressing, ActiveArea, DressingPlan, DressingRows, CanopyStand,
ForestStand, KeptClear, FeatureDressing) is about 7k lines, with Godot float32 vector maths and its hash/RNG to
match bit for bit.
```

## Note 2026-12-31

Heights compared on 31 December, asked by the user: "Can you compare the output of height as we in python know it and the one godot delivers?" On the pieces of bake1231b, no Godot run. Room grounds: all 11,307 rooms with a ground of their own; 2,620 shaped grounds, 815,185 points: no difference at 5 decimals (bake/shared/relief_height.py against the stored vertices). Plants, trees and rocks on the land: 91,506 in 3,427 rooms (sample of 9,000 dressed rooms, models with a row in imported_pieces.json only): half exact, 99.6 percent within 0.001, the most 0.0083 units (a room is 16 units). Python computed: lowest land under the 33 foot points from height_fine.bin, less the plant's base or a quarter of a rock. Not compared: models without such a row, features, rooms' props. So Godot adds no height of its own; what only Godot code does is choosing which plant stands where, its size and colour (Godot's random numbers), and the meshes. Scripts: <storage>/topics/room-heights-1231/ground.py and trees.py.

## Decision 2026-12-31: option B

The user, 2026-12-31, on "If you want Godot out anyway, the clean way is to move these rules into C++ once, for both the game and the bake": "Ow, hell, do it then". So option B: one implementation of the ground and planting rules in the C++ core, loaded by the game as its native library and by the bake without Godot; the GDScript producers go in the same change. They had been told: a big job, almost no time saved. Condition kept: every room's ground, plants, stamps and asks equal to today's.

## Parked 2027-01-01

The user, 2027-01-01: "Park c++ move for now". This replaces the go of 31 December. Godot stays in step 8t. Price told: about 7,000 lines of rules, and about 15,000 lines of map reading they use; hardly any bake time saved (8t 97 s can run beside 8f 263 s).
