---
id: "PERF.55"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.55 — Tree pieces copied per palette: TerrainDressing.toned_mesh and canopy_mesh keep a whole mesh per piece and room palette
## Goal and scope

A MultiMesh has no per-surface material overrides, so TerrainDressing.toned_mesh() and canopy_mesh() copy a whole tree
piece (GpuReadback.copy) for every piece, room tint and saturation, each surface set to the room's palette material.
Since PERF.18 the copies are ResourceMemo's ("terrain_toned", "terrain_canopies"): let go by MaterialLibrary.clear() (the game's end, the census every 250 rooms),
never in play. Owned paths: src/runtime/rooms/terrain_dressing.gd, src/runtime/ground/palette.gd and the palette shaders.

Fact and owner: none (a resource's lifetime, not a fact the player sees).

## Acceptance

- One mesh per tree piece is drawn whatever the room's palette: the tint and saturation reach the palette shader per
  instance (the MultiMesh's colour or custom data), not through a copy of the mesh per palette.
- The woods look as before (off-screen pictures before and after in two regions with different palettes).

## Validation

The room census window (storage perf18 census-diag leak_diag2.gd, rooms 2000-5000) shows no toned or canopy copies; the
off-screen pictures; quick gate.

## Decisions and evidence

Found by the PERF.18 leak measurement, 2026-12-06: _toned grew 0 -> 80 copies and _canopies 0 -> 8 over rooms
2000-5000 of the room census (about 23 copies a 1000 rooms late), each a full copy of a Nature Kit tree.

## Handoff / resume

Updated: 2026-12-06
Commit: none (filed from PERF.18, branch perf/18-warm-gaps)
Implemented: nothing
Validation: none
Next action: decide how the palette shader takes a per-instance tint (custom data is free on the MultiMeshes that set none)
Blockers / unverified: none
