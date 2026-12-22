---
id: "FEAT.314"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.314 — Simpler distant versions of kit wall pieces and props (laptop perf)
## Goal and scope

The laptop's perf findings (docs/tasks/distance-dial/laptop-perf-2026-11-18.md, 2026-11-18): in Bree 88 % of visible
primitives are SideDraw's kit wall pieces; props have no level of detail (a shelf 74 k triangles in 16, crops 71 k,
flowers 69 k). The scene carries 3-5x the geometry of 2026-10-29. Half resolution gains nothing: not fill-bound.
Give kit wall pieces and heavy props simpler distant versions (LODs or merged far meshes), one mechanism for all.

## Acceptance

- Bree and a zoom-150 view draw markedly fewer primitives on the Laptop preset with no visible change up close.

## Validation

Probe before/after (needs FIX.556 first), quick_gate, pictures near and far.

## Decision (decided by the worker, 2026-11-19, coordinator to confirm)

One mechanism, two parts, no import or store change, no bake:
- **FarLevels** (src/runtime/rooms/far_levels.gd): every kit module (CaveKit.loaded(), SideKitDraw.mesh_of() incl. mirrored copies and
  wall-look pieces) and every prop/piece model (NatureKit.mesh()) with a surface of 200+ triangles gets Godot mesh LODs made at run time
  by vertex clustering (cells 1/64 of the mesh's longest side, doubling, at most 5 levels; only vertices facing the same way share a cell,
  else foliage falls back to plain cells). No vertex added: UVs, normals, colours are the model's own. Keyed by the cell size, so with
  Godot's 1-pixel mesh_lod_threshold a level shows only where its cells are under a pixel: near views draw the whole model. Why not the
  import's LODs: they are lost in the kits' copies (merged_mesh/centred/mirrored) and Godot's simplifier stops early on the Meshy meshes
  (shelf 6000 -> one level of 3177; mannish corner none). MultiMesh layers set lod_bias to their largest instance scale.
- **SideDraw parts**: a tile's stand-in/model layers are cut into 4x4 parts of 16 units (one MultiMesh a mesh a part), because Godot culls
  and picks LODs by a MultiMesh's whole box: in Bree a tile's thicket drew 330 k primitives with ~40 k on screen.

Measured (arch, NVIDIA 3060 Ti through headless_gpu_run --display=xvfb, Mobile, 1920x1080, render scale 0.67, props near; counts
are the result, GPU ms on this card is not the laptop's): frame_cost_probe Bree 117089 vis_prims 494 k -> 171 k, Bree 11506 166 k -> 112 k,
zoom 150 6.87 M -> 2.78 M (side pieces 3.35 M -> 0.30 M, kit walls 2.26 M -> 1.80 M, props 0.93 M -> 0.42 M); render_probe igpu: Bree
0.48 -> 0.16 M, zoom150 7.64 -> 2.79 M, first-person town 4.33 -> 1.53 M, walk 2.32 -> 0.88 M, open 1.02 -> 0.16 M, forest 1.97 -> 0.37 M.
Draw calls +3 % at zoom 150, none in Bree. Pictures storage/lod314/{before,after}: near views pixel-identical (diff < 0.05 %), far views
alike (walls a touch smoother). Cost: the levels are made when a kit mesh is first made (a few ms each on arch, side_draw long frames
+0.5 s over a render_probe run).

Left: GPU ms on the ThinkPad itself (the laptop probe); a disk cache of the levels if the first-build cost shows on the laptop; RoomObjectView's
procedural props (bread shelf, key rack: ShapeLibrary spheres) have no far levels.

## Handoff / resume

Updated: 2026-11-19 CET
Next action: coordinator lands feat/distant-lods-314; then the laptop probe (GPU ms) on the ThinkPad.
