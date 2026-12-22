---
id: "PERF.172"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Fewer drawn primitives in the same views with pictures that look the same"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Level distances on made-up meshes"
deep_check: "Drawn primitives before and after in one process"
---

# PERF.172 — FarLevels' first level comes in far beyond the normal view: its cells follow the mesh's size, not its triangles

## Goal and scope

Request: the user, 2026-12-21: "Check all models, their LODs, if the are efficient enough and make sense."
Found by the Vegetation session, 2026-12-22 (board c366b264fcbd), from code and a calculation, not measured in the game: `FarLevels` keys its first level at 1/64 of the mesh's longest side; at 1080p and a threshold of 1 pixel the broad oak's first level (7,985 of 11,459 triangles) starts at about 633 m, the next at 1,266 m. So a mesh may draw whole over the normal view. The distance dial's shrink is not in `lod_bias`.
Outcome: every mesh `FarLevels` serves takes a lighter level at a distance the player sees, with no visible change.
Out of scope: plants' own levels and `nature_meshes.gd` (FEAT.321, the Vegetation session).

Fact and owner: `mesh.levels`, owner `src/runtime/render/model_meshes.gd:leveled`.

## Acceptance

- For the meshes in view at Bree and one hall: the distance each level starts at, computed and checked against drawn primitives in one run.
- Fewer drawn primitives in the same views; matched pictures look the same.

## Validation

- Fast: a test of the levels' distances on made-up meshes.
- Deep: drawn primitives before and after in one process, one matched picture batch.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: nothing
Validation: none
Next action: check the calculation against `draw_reach.gd`'s threshold per preset (Laptop uses 6 pixels), then design
Blockers / unverified: the finding itself is not measured

## Lost levels, 2026-12-22

The Vegetation session's read-only check (<storage>/topics/vegetation-1221/lost-levels.md, from code and lods.jsonl, no game run): with_levels() does not recognise the importer's levels and replaces them, by calculation as light or lighter from 60 m on except for rocks on Balanced. The larger gap is meshes with no level at any distance: 34 of 68 houses, icons and hobbit holes (several surfaces), everything draped to the ground, room wall slices, gate and palisade leaves, ships, cave-shell formations, towers and roofs made in code. How many are drawn, and how far off, is not counted: count that first. PERF.65 covers part of the same meshes.

## Houses, 2026-12-22

The user asked whether the houses go to the House kit session. Proposed to it: ordinary houses are the kit's (replaced models get no levels, kit buildings bring their own); this ticket keeps the code that drops levels for models that stay (portal_icon.gd's surface split, placement.gd's drape()). Waiting for the kit's list of models that stay.

## Split agreed with House kit, 2026-12-22

House kit (board 1378006ff7e7): kit houses bring their own levels, built into the same mesh, now an acceptance line of FEAT.692; do not pass them through leveled() again. Going, not to be repaired: Timbered_House, Cozy_Cottage, Hobbit_Stone_Cottage, Tudor_Cottage, Hobbit_Mossy_House. Staying, this ticket's: the two watchtowers, Bree_East_Gate_Tower, city gates and forts, orcish and troll places, crypts, trees, tents and hives (162 places: tools/house_drawers.py, row stays) and models placed by hand. The full list follows. portal_icon.gd is held by House kit until 13:00 on 2026-12-22: tell them before touching it.

## Triangles or pixels, 2026-12-22

The 2026-12-07 tours (docs/perf/tour-results.md) speak against triangles as the main GPU cost: Bree road 0.80 M and Mirkwood road 2.50 M drawn primitives take 16.5 and 16.2 ms on the RTX 3060 Ti, 0.86 M and 2.59 M take 137.6 and 138.0 ms on the laptop (both Full, Forward+). Different scenes and an old build, so no proof. The laptop decides on 2026-12-22: probe/pixels-triangles-1222 takes half the resolution at the same triangles, and the coarsest levels at the same pixels, in one run at 117089 and 8778.

## Triangles against pixels, 2026-12-22

Measured 2026-12-22 on the RTX 3060 Ti, 1920x1080, Forward+, standing, each row three times within 0.05 ms (<storage>/perf/window-1222/pixels). GPU ms a frame: Old East Road 117089: normal 8.70, half resolution 2.92, coarse levels everywhere 8.66 with 43 percent fewer triangles, no sun shadow 8.3. Old Forest Road 8778: normal 6.84 (end of the run), half resolution 3.79, coarse levels 6.06 with 59 percent fewer triangles. So on this card a frame costs pixels, not triangles: levels of detail give nothing at Bree and about a tenth in the forest. The integrated laptop chip is not measured. This ticket stays, but behind what lowers the cost of a pixel; count first which of its models are in view at all.
