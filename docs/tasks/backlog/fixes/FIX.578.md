---
id: "FIX.578"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.578 — Trees draw at full detail in woods (64 % of the GPU frame): batches too wide for LOD; old kit, warm-up, Trees row
Area: trees (`src/runtime/rooms/nature_kit.gd`, `terrain_dressing.gd`, `side_draw.gd`, `map_filler.gd`)
Depends on: FEAT.321 (landed 2026-11-20)

## Goal and scope

The user asked whether old tree-kit trees are still mixed in. They are not: in the forest view (room 3162) the visible
trees are 2,130 trees_1119 instances (FEAT.321, about 11,000 triangles each, 23.6 M triangles in visible instances),
53 "2k" grove trees and 66 others, plus 2,941 side thickets (2,721 triangles each). But the Trees "2k" choice only
picks the grove pieces' light set: the FEAT.321 species have no light set, so on the laptop every tree is the heavy
one. Range ends: the room's own (Terrain_) trees get the trial range on 2-3 of 36 nodes; Side_ and Filler_ trees none.
The imported models have Godot LODs (generate_lods); whether the kit's copies keep them is not checked.

## Acceptance

- Forest view on the laptop: triangles in visible tree instances at most a third of today's; arrival frames (now
  170-280 ms GPU) under 100 ms.
- Trees "2k" picks a light set of every species, or the setting says it does not.

## Validation

render_probe census (MESHES lines) and GPU time in the forest, before/after, on the laptop.

## Decisions and evidence

Evidence: sibling `storage/perf/laptop-7fps-2026-11-20.md` (raw runs in `storage/perf/laptop-7fps-2026-11-20/`), "Q4". Advised by Fable, 2026-11-20: range ends on Side_ and Filler_ trees first; steady forest cost is
not proven (the forest hides ran at 650 MHz, within noise; scale 0.5 only 137 -> 82 ms): re-measure at a steady clock
before claiming a steady gain. A light set of the FEAT.321 species is a model request (docs/model-requests.md).

Decided by the user, 2026-11-20: only new trees. The old Evolution kit (grove_*) still draws 3 models, all dead ones
(grove_dead_branching in look 3, grove_gnarled_tall_bare as deep_dead and mood "dead", grove_old_leaning_heavy in mood
"dead"): 53 of the forest view's ~2,250 trees. They stay until FEAT.321-style dead models exist (rows tree:dead-branching,
tree:gnarled-tall-bare, tree:old-leaning-heavy in docs/model-requests.md), then data/props/tree_trial.json names only
trees_1119_* and the Trees "2k"/"high" choice (which only picks the grove set) is retired.
LODs (checked 2026-11-20): every tree piece gets run-time levels (FarLevels, FEAT.314; the imported levels do not survive
the kit's copies); the forest view drew 0.73 M primitives of 23.6 M at full detail, so the levels work. FarTree's far copy
is off for trees_1119 (dark wedges at play height).

Changed by the user, 2026-11-20 (later): "drop old trees and add all new trees (and ticket for more models) and plants
etc to the warmup. This should depend on the selector in graphics settings." So: (1) drop the old Evolution kit now:
tree_trial.json names only trees_1119_*; the dead/gnarled/leaning slots draw new trees (gnarled: willow/broad oak, as
the "gnarled" mood already does) until the requested dead models arrive (docs/model-requests.md rows above); (2) every
FEAT.321 species and the plants a room can draw are in the kit warm-up (KitWarmer), so no tree or plant file is first
opened on the main thread (the walk: kit.load 1.2 s, meshy-rustic 0.93 s, meshy-lcplants 0.34 s,
meshy-desolation-models 0.20 s, meshy-entrances 0.12 s); (3) the Game > Graphics Trees row, which only switched the
old kit's sets, becomes the trees' detail (range ends / density); the warm-up warms what the chosen row will draw.

RenderDoc captures (the user's play on the laptop, 2026-11-20, raw: storage/perf/laptop-7fps-2026-11-20/rdoc/,
frame*_shaders.tsv / _draws.tsv, per-draw GPU time by tools in that folder): the trees draw at FULL detail. Frame 12188
(near Mirkwood): one pipeline 508 of 794 ms (64 %), 291 draws of the 34,377-35,235-index FEAT.321 models x 200-450
instances, 330 M indices (~110 M triangles) a frame. Frame 12439 (Fangorn): two tree pipelines 100 of 171 ms (58 %),
every draw the full model. Cause: FarLevels' levels exist, but Godot picks a MultiMesh's level from the whole batch's
box; a batch spread over a wide area always contains or nears the camera, so it always draws level 0 (the census in the
small Bree-area wood looked fine because its batches are small). First fix: batch trees in small spatial cells (a few
trees per MultiMesh, each cell picks its own level), plus range ends; measure again with a capture.

Part 1 done (branch fix/trees-lod-578): the filler drew each tree kind as ONE MultiMesh per 128-unit chunk (no
lod_bias), culled and given its far level by the whole box; now cut into 32-unit cells by FarLevels.cells_of() (the one
helper; side_draw's 16-unit parts use it too), each with FarLevels.bias_of(). Rule in tests/forest_filler_smoke.gd: no
filler layer wider than a cell. Off screen on the laptop (render_probe --forest=local:106248, Mirkwood), GPU a frame
before/after: zoom 150 101 -> 81 ms, Bree 99 -> 71 ms (same 600 MHz), Mirkwood arrival 517 -> 467 ms. Steady Mirkwood
(mirk-hide run): 75-100 ms at ~1150 MHz; with the trees_1119 hidden 36 ms: the trees are still about half of it while
drawing only ~0.86 M triangles, so what is left is their pixels (the dark wood's crown/canopy material with its cut-outs
is the first suspect), not their triangles. The first ~30 frames after arriving cost ~480 ms (FIX.580's live land).
Not done: the filler's Shadows_ layers (one per kind round the player, only with Tree shadows on) are not cut; range
ends are forbidden on side/filler trees by FIX.552 (Fable's range-end advice dropped).

Part 2 done (decided by Fable, 2026-11-20: learned misses plus the full tree set, not all 766 imported files (390 MB,
the laptop is in swap), nothing pinned): KitWarmer.likely_sets() takes every tree tree_trial.json can draw (species,
regions, woods, moods, deep, as the chosen set's pieces); KitMisses (user://kit_misses.json) learns every model file
KitLoad had to read cold on the main thread under the area of the room being built (40 an area, 400 in all, forgotten
after 10 starts unmet or when the file is gone), and likely() asks for an area's learned files ahead of a room of that
area. Laptop, off screen, Bree walk (long_frames_probe): main 104 cold reads / 1,757 ms, frame median 74.2 ms; with the
fix, first walk 102 / 2,282 ms, median 48.1 (the filler cells); second walk 68 / 199 ms, median 42.7, p90 184.
Left: trees still read cold in the very first rooms of a first run (built before the scan reaches them).

## Handoff / resume

Updated: 2026-11-20 CET
Commit: none (filed from the laptop 7 fps investigation, branch perf/laptop-7fps)
Implemented: nothing
Validation: none yet
Next action: hand over parts 1-2; then the trees' pixel cost in dark woods (crown/canopy material), drop grove_*, Trees row as tree detail
Blockers / unverified: whether trees cost much in a steady forest

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Performance ticket (tree LOD and GPU frame share). Pictures cannot show it, and the note says nothing is implemented. 3162 is an open meadow by a pond, not a dense forest. A thin yellow line crosses the trees north.

Look at: a GPU frame or LOD measurement in a dense forest; the yellow line across the trees north of 3162

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.578/3162-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.578/3162-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.578/3162-up.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.578/3162-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.578/3162-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/trees-lod-578 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: PERF.87 dfbdd85b37 detail curve per preset; PERF.94 tree pull; verified failed 11-26
