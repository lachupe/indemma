# 0350 — The far tiles redraw only where the bytes their shader samples changed
Status: accepted
Date: 2026-12-13   Decided by: the user (the driver rule: the owner of the bake reshaping)
Tags: bake, shaders, perf, store   Tickets: FEAT.602

## The user's words
> Can we have a database as input, read the inputs from the database first, find all changes, ACTUAL REAL CHANGES IN THE DATA. And the data should be ONLY what really defines the shader calculation inputs. Like terrain of the room, terrain of the neighbours. And then godot a new file written out stating which room to REcalculate?

> Make sure that the change detection is real robust and only real changes force recalculation of the output tiles

(2026-12-13.) Ruled the same day: the far draw stays the game's own land shader in Godot, GroundRaster stays GDScript, no Python twin of either.

## Context
Step 8f keyed each far tile by its source records (whole room rows, the map's plate cuts and water mapping, a denylist of world.json fields, fine heights and water rasters the far shader never samples), so one edit could redraw every tile, while reads the shader does make (the heights 200 units away for the valley floor) were outside the key.

## Decision
- Step 8g (`bake/far/far_rasters.py`, `bake/steps/far_rasters.gd`) runs the game's GroundRaster and cover cells once and stores the shader-ready rasters (grounds, roads, offsets, cover base and region, the room mask chain) as pieces; 8f binds them as stored.
- 8f's planner keys a tile by the exact bytes of every texture it binds, cut to the tile's footprint for that texture (the drawn area plus the farthest read of the LAND_BAKE shader: neighbour fetches, wander, vertex grid step, the mip level and Godot's mip drift), the tile's own field picture, and the uniforms; nothing else. Unchanged bytes keep the tile even when its upstream records changed.
- A tile is drawn when its key changed or it has no kept draw on this machine's GPU driver; a driver other than the one that drew the kept tiles draws them all again, never mixed.
- `python3 -m bake.far.far_levels --plan --in=DIR` lists the tiles a run would draw with the parts and the rooms that changed, and writes nothing.
- A release restarted with `--from` keeps the transformers' reuse records; only `--cold` forgets them.

## Why
The user's: only real changes force recalculation; a small map edit costs the tiles it really reaches.

## Consequences
The footprint constants in `bake/far/far_levels.py` follow the shader's reads; a shader edit makes every tile cold (its code key) and must keep them true. The draw's recorded code holds no packing code (the module main guard is not import time, `bake/shared/code_ran.py`).

## Sources
FEAT.602; the reviews of the idea (bake-split reviews idea-8f-fable and idea-8f-codex, 2026-12-13); `bake/far/far_levels.py`, `bake/far/far_rasters.py`, `tests/test_far_levels.py`.
