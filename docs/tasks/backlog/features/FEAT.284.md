---
id: "FEAT.284"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-15"
---

# FEAT.284 — Rough stone wall kit: the Meshy set replaces the code-built boxes (FIX.516 follow-up)
## Goal and scope

The user, 2026-11-14 on Hallway 5091: the rough stone walls flicker and look strange ("built out of many small pieces? Can we please
generate new ones?"). FIX.516 fixed the inside-out mirrored copies; this ticket replaces WallPieces.build_courses()'s 45 boxes per module
with five generated modules (model request `module:rough-stone-wall-set`, batch docs/image-batches/2026-11-14-rough-stone-walls.md):
`assets/wallkits/rough/` wall, wall-half, wall-variant (the `wall_detail` piece), gate and wall-course, named in WallPieces.MODELS and
COURSES under the `rough` look. Owned paths: src/runtime/rooms/wall_pieces.gd, tools/blender/fit_box.py (--crop-width, --crop-height),
assets/wallkits/rough/, data/asset-provenance.json.

## Acceptance

- `kit:look/rough/{wall,wall_half,wall_detail,gate}` are the models (WallPieces.is_model), 4 x 4.15, 2 x 4.15, 4 x 4.15, 4.4 x 4.15 m.
- tests/side_draw_smoke.gd passes (sizes, front faces, mirrored copies).
- 5091 north and west read as one stone wall, no flicker, no open joints.

## Validation

side_draw_smoke; one off-screen capture of 5091 (eyes 0 and 270, an orbit). No bake: the module sizes in bake/side_kits.py are unchanged.

## Decisions and evidence

- Meshy image-to-3D meshy-t2.5 smart topology, 3,000 triangles, textured, 15 credits each, 75 in all (the user approved, 2026-11-15).
- Fitted by one uniform scale to the wall's height (tools/blender/fit_box.py --uniform all), then the few per cent past the module
  trimmed at the flat ends (--crop-width) and, for the gate, the top (--crop-height 4.15), the cuts closed with a plain face: no stretch,
  no decimation. wall_half came 19 per cent too wide, so it lost the most at its ends.
- The wall-half and variant have no course of their own: wall-half-course is not made (a raised ceiling over a half uses the half itself).
- Raw downloads, pictures and the fitted files: keep/meshy/rough-stone-walls-2026-11-15/ on arch.

## Handoff / resume

Updated: 2026-11-15
Commit: feat/rough-stone-kit
Implemented: the five models fitted, installed, wired.
Validation: side_draw_smoke ok; capture ~/mume/storage/rough-kit-2026-11-15/.
Next action: land with the next package (store push of assets/wallkits/rough done), then the screenshot check.
Blockers / unverified: the user has not seen the look.
