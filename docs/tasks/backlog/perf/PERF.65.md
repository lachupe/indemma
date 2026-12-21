---
id: "PERF.65"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.65 — Levels for models drawn as their own scene and for wall-course slices (PERF.42's remainder)
## Goal and scope

PERF.42 put levels of detail at the one memo of meshes made of model files (`ModelMeshes.leveled()`, facts row
`mesh.levels`). Two kinds of model mesh still enter the scene beside it and keep whatever levels their import gave them:

- Models drawn as their own scene, or cut into parts in code: `KitLoad.scene()` / `KitLoad.instance()` in the eight files the
  row lists as `known` (map_roof, portal_icon and smial_model through `PortalIcon.model_meshes()`: houses, smials, icons;
  ship_model's parts; gem_leaves' leaves; object_bridges, weapon_props, ground_items_view). The 11-27 study found the
  importer stops early on Meshy meshes, so many have one weak level or none.
- Wall-course slices (`RoomSides.course_of()` -> `plain_slice()`, kept in `ShapeLibrary.built()`): committed straight to
  the renderer, so their arrays are not at hand and the memo leaves them.

Why not in PERF.42: clustering a house of 10-50 thousand triangles is tens to hundreds of ms of GDScript; at first show on
the main thread that is a long frame, which PERF.3 removed. It needs a worker and a swap (as `ModelMeshes._arrived()` does
for stand-ins), and a memo by source mesh so that a model instanced many times is clustered once.

Fact and owner: `mesh.levels`, owner `src/runtime/render/model_meshes.gd:leveled`.

## Acceptance

- The `known` list of the row's `KitLoad` forbid is empty or holds only what is named in `FarLevels.WITHOUT` with a reason.
- `FC levels ... without=scene` and `without=built class=<walls>` fall to the measured remainder; no new long frame in the tour.

## Validation

`tools/frame_cost_probe.gd` census before and after (the commands in PERF.42's hand-off); a perf tour for long frames; quick gate.

## Decisions and evidence

- Sized by PERF.42's measuring run: if `without=scene` holds a small share of the triangles in view, close this ticket.

## Handoff / resume

Updated: 2026-12-09
Implemented: nothing
Next action: read the `FC levels` lines of PERF.42's measuring run, then decide build or close
Blockers / unverified: waits for PERF.42's landing and its measuring run

## Audit 2026-12-21

Pipeline audit (<storage>/perf/audit-1221/REPORT.md). The 2026-12-10 census at Bree 117089 (<storage>/perf/detail-curve-1210) shows without=scene as 1 mesh and 9,723 triangles of about 9.0 M: by this ticket's rule a candidate to close. The import's levels are weak on single models (Timbered_House and Hobbit_Mossy_House have none), so measure a hobbit village once before closing.
