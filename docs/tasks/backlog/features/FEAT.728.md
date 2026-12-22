---
id: "FEAT.728"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Laptop trees"
verification: {"scenario": "On the light tree kit every tree with own levels is drawn from its own middle level at its placed height, and a piece without levels keeps its stand-in"}
topic_plan: "self"
fast_check: "far_levels_smoke"
deep_check: "tree_kit_switch_smoke"
implementers: ["Laptop trees"]
stage: "in-progress"
branch: "feat/728-laptop-trees-1222"
worktree: "mume3d-laptoptrees"
stage_note: "Trial: light kit starts at the own middle level"
assignment: {"session": "Laptop trees", "name": "Laptop trees", "machine": "archalpha", "worktree": "mume3d-laptoptrees", "branch": "feat/728-laptop-trees-1222", "started": "2026-12-22T10:20:05Z"}
---

# FEAT.728 — Laptop setting: trees start at their own middle level instead of the simple stand-in trees
## Goal and scope

Request: the user, 2026-12-22, to the proposal quoted below: "Yes, try it".
Outcome: on the light tree kit (presets Laptop and Minimum) a tree that has authored levels is drawn from its own middle level near the camera, then its far level, instead of a stand-in tree. Pieces without levels keep their stand-in. A trial.
Depends on: FEAT.321
Constraints: ADR 0469 (every model is read before Play and kept), ADR 0140 (workers do not bake).

Fact and owner: `model.replacement`, `data/props/rules.json:model_set`

## Acceptance

- On the light tree kit every tree with own levels starts at its middle level, ends at its far level, wears the full model's material and stands as tall as the light kit placed it.
- On the light tree kit a piece without own levels keeps its stand-in; the full kit is unchanged.
- No bake: no file or table row that the bake reads changes.
- The user has seen near pictures and the FPS on the laptop before and after, and says whether it stays.

## Validation

Fast: `far_levels_smoke` (the light kit's rule on every piece it swaps), `graphics_settings_smoke`.
Deep: `tree_kit_switch_smoke` (a drawn room, kit switched in place and while away), `barrier_preload_smoke`, `kit_warmer_smoke`, `cover_plan_smoke`.

## Decisions and evidence

Approach (e3c9d3d216, runtime code only): `NatureMeshes.light_from_own_levels()` picks the own model where the light kit has a stand-in for a piece and the piece has a `lod`; `making_entry()` marks it `light`, `starts_reduced()` (drawn bushes and authored levels alike) starts it at the middle level. No preset name in the mesh code.

1. **Placement, bake.** Nothing moves and no bake is needed. The room tiles hold the trees once per kit; the light kit's poses are scales of the stand-in's row (height, radius). They stay, and a tree's levels are scaled to the stand-in's row height when the mesh is made (factor 0.75 for the elm to 4.67 for the young fir). `kinds.code_stamp()` of the branch: 0 of the 118 scripts stamped in the shipped `room_tiles.bin` differ, and no table row changed against FEAT.321. Crowns keep their own proportions, own width against the stand-in's at equal height: beech 0.58, poplar 0.62, ash 0.65, elm and snag 0.85, eleven trees 0.90 to 1.11, yew 1.32, leaning dead tree 1.36, young fir 1.50. Reading the real rows instead would move every light-kit tree and needs a bake.
2. **Memory.** ADR 0469 item 1 already reads and keeps every model file for the session on every preset: the full trees, their sheets, the stand-ins and (from FEAT.321) the level files. So the near geometry of the full trees stays in GPU memory today and after this change; only the models list can drop it, which needs a decision, and switching Trees in the dialog would then read files in play. This change copies no near geometry into the made mesh. For the 19 trees, calculated from the files (28 bytes a vertex, 2 an index):

| | before (stand-ins) | after (middle and far) | full model |
|---|---|---|---|
| triangles near, one of each | 11,791 | 32,926 | 167,004 |
| made meshes | 19 | 19 | 19 |
| geometry of the made meshes | 0.57 MB | 2.74 MB | 8.53 MB |
| sheets sampled (BC1 with mipmaps) | 11 of 512 px, 1.92 MB | 19 of 1024 px, 13.28 MB | the same 19 |

   Memory held grows by about 2.2 MB (the made meshes); the 13.28 MB are held already, only now sampled. None of the 19 has a low picture in `meshy_texture_variants.json`, so Model textures Low changes nothing here; 512 px copies would sample about 3.3 MB.
3. **Tests.** `tree_kit_switch_smoke` and `graphics_settings_smoke` held the swap. The first now expects the middle level where a tree has levels; the second checks the swap on pieces without levels. New in `far_levels_smoke`: for every piece the light kit swaps, start level, far level, material, height and foot.
4. **Switch distances** (from the code; Laptop has Small props Near, so a level comes in once its error is under 6 px of the output, 1080 high). Nothing is finer than the middle level, so it holds however close the eye is. The far level comes in at 3.75 x the stand-in's height from the map camera and 1.88 x from the character's eyes, measured to the nearest point of the room's batch, further where an instance is scaled over 1, at a quarter of that outside the near window:

| stand-in height | trees | map camera | eyes |
|---|---|---|---|
| 7 m | holly, yew | 26 m | 13 m |
| 10 m | willow | 37 m | 19 m |
| 12 m | oak, beech, elm, ash | 45 m | 23 m |
| 14 m | birch, poplar, firs | 52 m | 26 m |
| 24 m | mallorn | 90 m | 45 m |

   The camera stands 29 m off at zoom 21, 55 m at zoom 40, 151 m at zoom 110. So zoom 40 and 110 draw almost only far levels; the middle level's cost shows at zoom 21 and from the eyes. At that switch a 12 m oak is still 396 px tall. PERF.178's zoom rule multiplies the same bias by the dial's share, so shrunken trees switch nearer.

Weighted by the 128,964 trees placed in the light kit: stand-in 668 triangles, middle 1,879 (2.8 times), far 294 (0.44 times). Stand-ins also get coarser made levels far off, so 0.44 is an upper bound of the gain there.

Stand-ins no longer drawn, for removal if the trial stays (their rows still give the light kit's heights, so rows and files go only together with a bake): Light_Tree_Broadleaf, _Slender, _Fir, _Round_Dark, _Mallorn, _Pine, _Willow, _Dead_Spreading, _Dead_Tall, _Young. Light_Tree_Ancient_Giant stays: Tree_Ancient_Giant has no levels.

Before any run or trial: 36 of the 38 level files are not in the store (the props pack at FEAT.321's tip holds the oak's two). Where a level file is missing the light kit draws the full model of 5,400 to 11,600 triangles.

## Handoff / resume

Updated: 2026-12-22, before any Godot run
Commit: e3c9d3d216 on feat/728-laptop-trees-1222 (on d004b39c97)
Implemented: the light kit's start at the middle level, the two loaders, tests, docs and the facts row
Validation: test_fact_owners, test_plant_levels, test_data_not_code pass; facts check clean; merges clean with main and perf/dial-lod-1222. No Godot test, parse check, gate, picture or measurement yet
Next action: after the bake, copy the level files, import, run the smokes named under Validation, then the quick gate
Blockers / unverified: looks and FPS on the laptop; wider crowns of yew, leaning dead tree and young fir; thinner woods of beech and ash

## Request and decision 2026-12-22

The user saw a laptop picture of a near tree with huge leaves and asked: "Plausible or a bug?" Measured: on the Laptop and Minimum presets (trees: light) rules.json model_set.light_of swaps every tree for a stand-in of 298 to 976 triangles at every distance; scaled to 12 m, half of the broad stand-in area lies in triangles with edges over 1.6 m (full oak 1.0 m, beech 0.6 m), the willow 2.5 m. Vegetation proposed: "trying them [the new middle versions, about 2,000 triangles] close up on Laptop in place of the simple trees ... I would measure the FPS on the laptop first, once the trees have landed." The user, 2026-12-22: "Yes, try it". Wanted: a tree with authored levels starts at its middle level when the kit is light (as field_replacement() already does for bushes), then its far level; stand-ins stay only for trees without levels. A trial: it becomes the default only after near pictures and an FPS comparison on the laptop, before and after, and the user has seen both. Open: placement and footprints read the light entry sizes (NatureKit.*(piece, light)), so say whether a bake is needed; memory of the full trees sheets on the laptop. Depends on FEAT.321 (feat/321-all-tree-levels-1222).
