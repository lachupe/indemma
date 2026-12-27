---
id: "FEAT.728"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Vegetation"
verification: {"scenario": "On the light tree kit every tree with own levels is drawn from its own middle level at its placed height, and a piece without levels keeps its stand-in"}
topic_plan: "self"
fast_check: "far_levels_smoke"
deep_check: "tree_kit_switch_smoke"
review: {"reviewer": "indemma-reviewer", "model": "opus", "day": "2026-12-24", "sha": "83402dabdf", "verdict": "land", "check": ["far_levels_smoke"], "source": "storage/topics/vegetation-1221/review-merge-trees.md", "topic": {}, "recorded_by": "75206043-e4f5-53a8-be5c-65f53e58dfd9"}
implementers: ["75206043-e4f5-53a8-be5c-65f53e58dfd9", "Laptop trees", "Vegetation"]
stage: "handed-over"
branch: "fix/1500-bush-switch-1222"
worktree: "mume3d-laptoptrees"
assignment: {"session": "75206043-e4f5-53a8-be5c-65f53e58dfd9", "name": "Vegetation", "machine": "archalpha", "worktree": "mume3d-laptoptrees", "branch": "fix/1500-bush-switch-1222", "started": "2026-12-24T18:11:27Z"}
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
4. **Switch sizes** (after the review, B1). `lod_keys()` multiplies by the preset's threshold, so a level takes over at a stated height on the screen on every preset: 200 and 66 px, and 130 px for the far level of a tree that starts at its middle level (`PIXELS_FROM_MIDDLE`). Before that it was 6 times as much on Laptop: 396 px. The size counts the tree at its model's size: `FarLevels.bias_of()` never goes under 1, so a tree at a third of its model's size changes at 43 px, not 130.

Which level the rooms' own trees draw on Laptop, calculated from the shipped places (1920x1080, tilt 0.8, 5 rooms round, by the distance to each batch's box as Godot measures it; forest between the rooms and PERF.178 not counted). Cells: middle / far trees, triangles, against today's stand-ins:

| room, zoom | trees | today | 396 px (first version) | 66 px | 130 px | 200 px | 130 px at the tree's real size |
|---|---|---|---|---|---|---|---|
| 8778, 21 | 18 | 13,426 | 18/0, 35,142, 2.6x | 18/0, 35,142, 2.6x | 18/0, 35,142, 2.6x | 18/0, 35,142, 2.6x | 15/3, 30,051, 2.2x |
| 8778, 40 | 68 | 46,924 | 25/43, 62,456, 1.3x | 68/0, 132,827, 2.8x | 68/0, 132,827, 2.8x | 67/1, 131,469, 2.8x | 8/60, 33,179, 0.7x |
| 8778, 110 | 254 | 172,417 | 0/254, 74,911, 0.4x | 254/0, 496,003, 2.9x | 61/193, 176,703, 1.0x | 2/252, 78,275, 0.5x | 0/254, 74,911, 0.4x |
| 116267, 21 | 149 | 107,932 | 146/3, 249,373, 2.3x | 149/0, 253,589, 2.3x | 149/0, 253,589, 2.3x | 149/0, 253,589, 2.3x | 149/0, 253,589, 2.3x |
| 116267, 40 | 342 | 253,476 | 135/207, 286,440, 1.1x | 342/0, 593,120, 2.3x | 342/0, 593,120, 2.3x | 332/10, 578,804, 2.3x | 315/27, 567,219, 2.2x |
| 116267, 110 | 873 | 566,568 | 0/873, 256,004, 0.5x | 873/0, 1,431,444, 2.5x | 394/479, 786,574, 1.4x | 58/815, 332,970, 0.6x | 255/618, 610,236, 1.1x |

   **Open finding, on every preset:** `FarLevels.bias_of()` never goes under 1, so a tree at a third of its model's size changes at 43 px, not at the stated 130 (on the full kit 67 and 22, not 200 and 66). Trees keep fine levels longer than meant. The last column shows what the real size would save on Laptop. Decided 2026-12-22 by the Vegetation session: measure at 130 px first, leave `bias_of()` alone, since changing it changes Balanced and Full.
   Balanced and Full: threshold 1, so every key is what it was. The four Tevy shrubs start at their middle level too (next point). The drawn bushes had the same mistake: FIX.1500.
5. **Shrubs with levels** (decided by the Vegetation session, 2026-12-22): hazel, juniper, bilberry and heather start at their middle level on the light kit, by the same rule and guard; further levels at 130 and 50 px. They have no stand-in, so with a level file missing they stay their full model. One shrub as a bush prop, 1080 high, triangles on Laptop:

| shrub, drawn height | zoom 21: before / after | eyes at 3 m: before / after | eyes at 6 m: before / after |
|---|---|---|---|
| hazel, 1.07 m | 180 / 1,070 | 1,070 / 2,554 | 180 / 2,554 |
| juniper, 1.40 m | 180 / 1,184 | 1,184 / 2,706 | 1,184 / 2,706 |
| bilberry, 1.40 m | 180 / 180 | 180 / 2,834 | 180 / 2,834 |
| heather, 0.86 m | 180 / 180 | 180 / 1,936 | 180 / 180 |

   Before: the trees' branch without this ticket, where the last level came in at 150 to 396 px. The first version of the size rule (0d029a629a) drew 8,388 to 14,460 at 3 m. From zoom 40 on all draw 180.
6. **Missing levels** (B2). Without every level file the piece is its stand-in; a level that exists but cannot be read gives no mesh, never the full model.
7. **Width** (B3). `NatureMeshes.drawn_radius_of()` is the one answer for the game's own code (15 uses in 8 files), and the registry forbids `NatureKit.radius_of(` there. No baked place moves. Placed in play, so they may shift on the light kit: hung crowns, border trees, props without a baked place, small trees cleared under a prop, spacing in the forest between rooms.

Weighted by the 128,964 trees placed in the light kit: stand-in 668 triangles, middle 1,879 (2.8 times), far 294 (0.44 times). Stand-ins also get coarser made levels far off, so 0.44 is an upper bound of the gain there.

Stand-ins no longer drawn, for removal if the trial stays (their rows still give the light kit's heights, so rows and files go only together with a bake): Light_Tree_Broadleaf, _Slender, _Fir, _Round_Dark, _Mallorn, _Pine, _Willow, _Dead_Spreading, _Dead_Tall, _Young. Light_Tree_Ancient_Giant stays: Tree_Ancient_Giant has no levels.

From the character's eyes, mean of four directions, rooms' own trees at 130 px: 8778 63,614 to 150,165 triangles, 116267 228,290 to 502,844, 21662 240,861 to 584,464. This is where the trial costs most.

Before any run or trial: 36 of the 38 level files are not in the store (the props pack at FEAT.321's tip holds the oak's two). Until they are, those trees stay stand-ins on the light kit.

Second review (2026-12-22, by reading), all fixed in b777e55de0: the threshold's table is in GraphicsSettings, so the launcher's export is whole (`test_launcher_export` passes); `MapWindow.follow_build()` drops the bands' kit and the ground cover's meshes with the rest; the probe clears its biases per room and measures the distance to the box; a missing level file fails `far_levels_smoke`, which now also reads the made trees' switch sizes; a placeholder stands at the placed height. The stated sizes hold inside the room window: in the ring outside it `DrawReach.far_bias()` makes them 4 times as large on Laptop, twice on Balanced.

## Handoff / resume

Updated: 2026-12-22, before any Godot run
Commit: b777e55de0 on feat/728-laptop-trees-1222
Implemented: the light kit's start at the middle level, the two loaders, tests, docs and the facts row
Validation: test_fact_owners, test_plant_levels, test_data_not_code pass; facts check clean; merges clean with main and perf/dial-lod-1222. No Godot test, parse check, gate, picture or measurement yet
Next action: after the bake, push or copy the level files, import, run the smokes under Validation, the quick gate, a new review. test_plant_levels skips here without the files; with them Tree_Dead_Spreading_LOD2 stays red until it is made again
Blockers / unverified: looks and FPS on the laptop; wider crowns of yew, leaning dead tree and young fir; thinner woods of beech and ash

## Request and decision 2026-12-22

The user saw a laptop picture of a near tree with huge leaves and asked: "Plausible or a bug?" Measured: on the Laptop and Minimum presets (trees: light) rules.json model_set.light_of swaps every tree for a stand-in of 298 to 976 triangles at every distance; scaled to 12 m, half of the broad stand-in area lies in triangles with edges over 1.6 m (full oak 1.0 m, beech 0.6 m), the willow 2.5 m. Vegetation proposed: "trying them [the new middle versions, about 2,000 triangles] close up on Laptop in place of the simple trees ... I would measure the FPS on the laptop first, once the trees have landed." The user, 2026-12-22: "Yes, try it". Wanted: a tree with authored levels starts at its middle level when the kit is light (as field_replacement() already does for bushes), then its far level; stand-ins stay only for trees without levels. A trial: it becomes the default only after near pictures and an FPS comparison on the laptop, before and after, and the user has seen both. Open: placement and footprints read the light entry sizes (NatureKit.*(piece, light)), so say whether a bake is needed; memory of the full trees sheets on the laptop. Depends on FEAT.321 (feat/321-all-tree-levels-1222).

## Independent review 2026-12-24 · 83402dabdf · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-24
- sha: 83402dabdf
- verdict: land
- check: far_levels_smoke
- source: storage/topics/vegetation-1221/review-merge-trees.md
- recorded_by: 75206043-e4f5-53a8-be5c-65f53e58dfd9

## Question for the user

Trees on the Laptop setting: keep their new shapes? Check rooms 3162 (Woody End Forest), 8830 (Old Forest Road) and 117274 (Tangled Bushes) with Graphics set to Laptop, after fix/1500-bush-switch-1222 has landed (it was not on main on 2026-12-24); before that the game still shows the old simple trees. Keep them (recommended), or go back to the old ones and say what is wrong.

## Graphics and Performance, 2026-12-26

The Laptop tree change is on main via 864144a4b6. The Shire report concerns Full and orchard trees with no authored levels. It does not settle the Laptop comparison. Preserve the existing baseline and measure before changing zoom or kit defaults. Graphics requested the current kit and measurements from Performance on the board (d6df817afb92).

## Incoming tree assets, Graphics 2026-12-26

Static audit of land/nb2256 at 99cc8794db. 19 of 20 woodland trees have authored middle and far levels. The ancient giant still lacks them. The new woodland mallorn has 11,345 / 1,858 / 286 triangles and heights 30.00 / 30.02 / 30.26 m. Confirm bark across presets. The light model references mallorn-bark.png and the normal woodland one mallorn-tree_bark.png. Only the latter maps through the mallorn group in this data. Do not assume a visible difference without looking. The incoming mallorn light and share settings take precedence over the old asset.

## Laptop evidence, 2026-12-26

Board 1c78ad6d2290 and storage/topics/performance-laptop-1226/2026-12-26-0128-laptop-bree2-1226-dmitrijs-barbarins-thinkpad-t14-laptop-gpu/godot.log line 20. Warm scripted Bree on 7f443584cd used light trees, shadows off and low model textures. Noon median 42.3 ms, GPU 14.7 ms at 0.5 scale, heavy paging. The east walk's null index-array errors carry no caller identifying the mesh. No per-tree level or instance count and no matched before run. Do not infer a tree slowdown or change the distance thresholds from this run.

## Use a wooded baseline, 2026-12-26

The user in Graphics: 'Bree has no vegetation, nearly none'. Exclude the Bree tour from tree cost decisions. Use Old Forest Road 8778 for dense woods and 1882 for the orchard view. PERF.178 recorded Full desktop GPU time 15.64 to 12.15 ms at zoom 300 with dial levels, unchanged at 40. In storage/topics/vegetation-1221/laptop-1222/laptop-fps-1224/data/godot/app_userdata/Indemma/logs/frames.history.jsonl, the 24 Dec Intel Mobile samples for 117274 Tangled Bushes at zoom 21 suggest 23.2 FPS before and 18.2/17.8 after. This is a risk, not tree timing. 3e76eb79be to 22e9c627ca includes shrubs and tree switches together. One before run, swap in use. Isolate tree and shrub changes before adjusting the Laptop preset.

## Audit against git 2026-12-27

Checked against git: b777e55de0 (fix/1500-bush-switch-1222) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Vegetation, who can pick it up again for what is left.
