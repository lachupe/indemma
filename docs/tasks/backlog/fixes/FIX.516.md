---
id: "FIX.516"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-15"
---

# FIX.516 — Mirrored code-built kit wall pieces drawn inside out (flicker in 5091)
## Goal and scope

The user, 2026-11-14, on Hallway 5091 (Old Castle of the Lone Lands): "These new walls ... are flickering and look strange. What is it?
Is this wall built out of many small pieces? Can we please generate new ones?"

5091's walls are kit modules in the rough stone wall look (`kit:look/rough/*`, bake/side_kits.py modules(), drawn by
src/runtime/world/side_kit_draw.gd). A wall look's piece has no file: WallPieces.build() makes it with SurfaceTool, without an index
(rough stone: about 45 boxes, one per stone). SideKitDraw.mirrored() flipped x and the normals of the `:m` copy but wound the
triangles again only where the mesh had an index array, so every mirrored code-built piece stood inside out: its fronts culled, its
backs and inner faces showing, and the back faces of the two rooms' back-to-back walls (both on the side's line, z 0) visible from
the same side and fighting. Not FIX.496 (5091's pieces were the same in the releases before it) and not two drawers (with
`--hide=bake` no wall is left).

Class (release of 2026-11-14): 2,316 mirrored pieces inside out on about 980 edges: earth 1,393 (618 edges), rough 750 (296),
canvas 113 (41), leather 60 (25). Timber's pieces are installed models (indexed) and were right.

Owned paths: src/runtime/world/side_kit_draw.gd (mirrored()), tests/side_draw_smoke.gd.

## Acceptance

- A mirrored kit piece keeps its front faces whether its mesh is indexed or not; one code path, no per-look branch.
- Guard: tests/side_draw_smoke.gd checks every wall look's every piece: the mirrored copy has as large a share of front-wound
  triangles against its normals as the plain piece, and a bare non-indexed SurfaceTool triangle stays front-wound when mirrored.
- 5091 looking north: all four modules of the north wall read as stone courses, none as dark hollow boxes.

## Validation

side_draw_smoke; quick_gate (plain), handover_check, test_file_sizes; off-screen before|after capture of 5091 (e-5091-n).
Client only: no bake.

## Decisions and evidence

Captures (arch): before ~/mume/storage/wall-flicker-2026-11-14/a/e-5091-n.png (three mirrored modules dark hollow boxes with bright
slivers, the one plain module normal), after ~/mume/storage/wall-flicker-2026-11-14/after/e-5091-n.png.
The new models the user asked for: docs/model-requests.md `module:rough-stone-wall-set` (branch docs/closing-wall-models), separate.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch fix/kit-mirror-winding (SHA in the report to the coordinator)
Implemented: mirrored() builds an index for a mesh without one and winds every triangle again; the guard in side_draw_smoke
Validation: side_draw_smoke ok (572 checks) on 4c3d30f09; quick_gate (plain) PASSED 3138 s on 4c3d30f09 (log storage/tmp/mume3d-gate-2476912); test_file_sizes ok; handover_check refused only for main 45 ahead, origin/main merged after (a851dd5c8, no conflict); after capture: north wall four modules all stone courses
Next action: the coordinator lands it (no bake); the user looks at 5091
Blockers / unverified: the look in play
