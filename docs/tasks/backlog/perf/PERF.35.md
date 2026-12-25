---
id: "PERF.35"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# PERF.35 — install and wire the 2026-11-21 model set (trees, greenery, rocks, fences, gates, barriers; full and light), retire the outdated models
Depends on: PERF.1 (the tour and its noise baseline, on main). Takes in the code side of PERF.6, PERF.7, PERF.26/27
(side pieces and rocks), PERF.29 (gate leaves) and FIX.578 ("only new trees").

## Goal and scope

The models made on 2026-11-21 (the user with the laptop PERF session; pictures by the user in ChatGPT, Meshy
image-to-3D meshy-t2.5, every job approved by the user) go into the game, and the models and code shapes they
replace go out. Two levels (PERF.34 "Two levels"): **full** (balanced and full presets) and **light** (the laptop
preset, and PERF.3's stand-ins). Graphics > Trees becomes light / full; "classic" and "2k" retire.

Sources (raw jobs, never edited; `keep/` on arch, also on the laptop): `keep/meshy/models1121-<job>/model.glb` with
`tasks.jsonl`; pictures in `keep/image-batches/2026-11-21-models-inbox/` and `-light-inbox/`, prompts in
docs/image-batches/2026-11-21-models.md, -models-light.md, -models-redo*.md; request rows in docs/model-requests.md
(status to `installed` / `placed` as they go).

### The final takes (job folder under keep/meshy/models1121-)

Full models (faces):
- Greenery: `001-thicket-forest-edge-dense` (2,612) and `002-thicket-forest-edge-open-3000` (2,601) for the side piece
  `thicket` (replace Forest_Edge_Thicket_Dark); `003-tussock` (1,127) for the side piece `tuft`; `004-leaf-crown-clump`
  (2,661) for side `crown`, hedge and band crowns (HEDGE_CROWNS); `005-bracken-fern-clump` (1,098); `006-wildflowers-meadow-patch`
  (1,294); `007-clover-patch` (1,359); `008-thistle-clump` (1,012); `009-wild-rose-briar` (2,765); `010-dock-weeds-clump`
  (1,051); `011-blackthorn-thorn-scrub-r2` (2,605, the plain dark dome; the blossom take r3 failed); `012-mushrooms-forest-cluster`
  (1,552); `013-stump-old-cut` (1,551); `014-log-fallen-small` (1,578, side piece `log`); `016-hawthorn-bush-blossom`
  (2,773: remove its base plate with tools/blender/drop_plate.py, the one edit allowed; its blossom is lost, accepted).
- Rocks: `017-boulder-rounded` (1,576), `018-rock-angular` (1,578), `019-rock-flat-slab` (1,588) for side `rock`/`stone`
  and barrier_rocks.gd; `020-stones-small-cluster` (1,050) for small `stone`; `021-scree-heap` (1,361) for `scree`.
- Fences and gates: `022-split-rail-fence-run` (3,124; came out straight, not zigzag), `023-wattle-fence-run` (3,188),
  `038-field-gate-leaf` (3,101), `039-wattle-gate-leaf` (3,103), `040-palisade-gate-leaf` (3,084) for fence_doors.gd's
  leaves (`field_gate`, `palisade_gate`).
- Barriers ("none shall pass", closed forest and wild sides; placed overlapping, turned and scaled a little, as the
  thicket is, never tiled end to end): `035-bramble-barrier-wall-r3` (2,845, a low row of reddish arching canes: place
  several deep), `036-thorn-hedge-barrier-r3` (2,671, hawthorn hedge), `037-tangled-undergrowth-barrier-r3` (2,670).
  They replace growth_barrier.gd / growth_stems.gd's code stems, snags and canes.
- Trees: dead `024-dead-tree-spreading` (6,110), `025-dead-tree-tall-bare` (6,053), `026-dead-tree-leaning` (6,336),
  `027-dead-snag-broken` (6,421), `028-stump-splintered` (1,588); young `029-young-broadleaf-sapling` (5,658),
  `030-young-conifer-small-fir` (5,421); species `031-slender-poplar` (8,861), `032-yew-round-conifer` (9,337),
  `033-mirkwood-dark-oak` (9,614), `034-ash-tree` (7,850). With the ten trees_1119 (installed) they are the whole set:
  poplar, aspen take 031 (no longer beech); yew 032 (no longer fir); Mirkwood's dark wood 033; ash 034.

Light models (one per family, from low-poly pictures of their own; import at 512 px textures):
- Trees: `001-light-tree-broadleaf` (oak, beech, elm, ash), `002-light-tree-ancient-giant` (ancient giant, Mirkwood
  oak), `003-light-tree-pine`, `004-light-tree-fir` (fir, spruce, cedar, larch, young fir), `005-light-tree-slender`
  (birch, poplar), `006-light-tree-willow` (willow, alder), `007-light-tree-round-dark` (holly, yew, apple, hawthorn),
  `008-light-tree-mallorn`, `009-light-tree-dead-spreading` (dead spreading and leaning), `010-light-tree-dead-tall`
  (tall bare, snag), `011-light-tree-young`.
- Others: `012-light-thicket`, `014-light-leaf-crown`, `016-light-flower-patch` (wildflowers, clover), `018-light-bush`
  (wild rose, blackthorn, hawthorn), `020-light-stump` (both stumps), `021-light-log`, `023-light-boulder` (boulder,
  slab), `024-light-rock-angular` (rock, scree), `025-light-stones`, `026-light-fence-split-rail`, `027-light-fence-wattle`,
  `030-light-gate-field-300`, `032-light-gate-palisade`.
- Barriers' light versions: pictures in progress (docs/image-batches/2026-11-21-models-redo-4.md: 028 bramble, 029
  hawthorn hedge, 033 undergrowth); the laptop PERF session adds their jobs here when made.
- **Full model on both levels** (their light versions failed; the user): tussock, fern, weeds, mushrooms, wattle gate.
  Godot's import LODs reduce them at distance.

Rejected takes (keep, do not install): `001-thicket-dense-light`, `003-tussock-light`, `013-light-tussock`,
`015-light-fern`, `017-light-weeds`, `019-light-mushrooms`, `002-thicket-forest-edge-open` (1,325), `011-blackthorn-thorn-scrub`
and `-r3`, `035-bramble-barrier-wall` and `-r2`, `036-thorn-hedge-barrier`, `037-tangled-undergrowth-barrier`,
`028-light-barrier-bramble(-300)`, `029-light-barrier-thorn-hedge` (old mound pictures), `030-light-gate-field` (132),
`031-light-gate-wattle(-300)`, `015-wheat-standing-patch`.

### Wheat
No model: standing grain is a code-made clump (thin golden stalks with an ear, cover_clutter.gd's clump technique,
one MultiMesh per chunk like the near grass); the lcplants stooks and haycocks stay for harvested fields. Kenney
wheat and corn go.

### Retire (the user, 2026-11-21: "And remove outdated models")
Once nothing names them (tools/model_usage.gd, tools/model_census.py; docs/model-usage.md):
- The Evolution of a Tree kit, 6k and 2k (assets/props/meshy-evolution-of-a-tree*, its catalogues, the grove_* names in
  data/props/tree_trial.json, rules.json stump and boulder lists, imported_pieces.json); the trees-test round
  (assets/props/meshy-trees-test); the Kenney Nature Kit's tree roles (classic) and the Kenney pieces the new ones
  replace (fern, flowers, mushrooms, stump, logs, wheat, corn); Quaternius Bush_Common_Flowers (bush_flowering);
  Forest_Edge_Thicket_Dark; and the code shapes the models replace: TerrainDressing.dead_tree_mesh()/crown_mesh(),
  growth_stems.gd's snag, fallen trunk and canes, StandIns' rock, log and mound looks on side pieces (stand_ins.gd keeps
  its role as PERF.3's stand-in kit, now with the light models), NatureKit's trial/2k paths.
- Check the Enchanted Forest kit (assets/props/meshy-enchanted-forest, "installed unplaced", tall grass 288k faces):
  remove what nothing places.
- Provenance (data/asset-provenance.json) and request rows updated; raw sources stay in keep/ (delete nothing there).

## Acceptance

- Every final take above installed (tools/meshy_kit/install.py) and drawn where its row says, on both levels; the
  Trees row light / full; nothing names a retired model or code shape (a forbid check, ratchet to 0).
- The PERF.1 tour before and after on both machines, in the machine's own preset (laptop / full), against the noise
  baseline: the deciding numbers per docs/perf/tour-results.md's rule; texture memory per view reported.
- Pictures of the forest, field, hedge and closed-side views (off screen, arch), judged against the user's words.

## Validation

tools/quick_gate.sh, tools/handover_check.sh; the tour before and after; a preview bake only for what feeds the bake
(side pieces: data/world/side_pieces.bin names stay, MODEL_OF maps them). Lands through the coordinator, when its
solo work on arch allows (the user, 2026-11-21: do not disturb the solo warrior building).

## Decisions and evidence

Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


PERF.34 ("The models first", "The light versions: a low-poly picture of their own", "Two levels", "Light set
results"). Renders of every take: storage/perf/models-2026-11-21/ on the laptop (three views each; batch2-5,
light-a/b, redo2/3, thicket3000, light-gates-300). Credits: about 1,245 of the user's Meshy balance on 2026-11-21.

## Handoff / resume

Updated: 2026-11-21 (Europe), perf35 solo worker on arch (solo warrior mode). Steps 1 and 2 land together on one bake.
Worktree: arch ~/mume/indemma-perf35, branch perf/35-model-set. origin/main merged (FIX.593, PERF.1 tour tools).
Step 2 tested: graphics_settings_smoke, props_smoke, tree_leaves_smoke, side_draw_smoke, barrier_preload_smoke,
scripts_compile_smoke, architecture_smoke; the reds left (graphics_settings_smoke's scale SCRIPT ERROR at the laptop preset,
props_smoke's "Nothing mounted on a wall hangs where no wall stands") are red on origin/main too; door_words_smoke and
outdoor_doors_smoke likewise.
Next: the ONE bake (tools/preview_bake.sh --steps=land --then=capture:5001,534,1028,110430,446,116267,12263,117094), pictures,
--verify and quick_gate on it, tools/land.sh --session=perf35 --gate --bake-from=OUT --cleanup; the tour after (arch, Forward+,
--display=window) against roads-arch-2..4.
Later (a landing of its own, not started): step 3, wheat as a code clump (cover_clutter.gd technique); retire the Evolution kit
(6k, 2k), trees-test, the Kenney tree roles and replaced pieces, Bush_Common_Flowers, Forest_Edge_Thicket_Dark, the code shapes;
forbid check ratchet to 0; model_usage/census; BarrierRocks drawing the rock models (a version kept at arch
~/mume/storage/tmp/perf35-barrier_rocks.step2.gd; barrier_rocks_smoke's 320-triangle and 16-shape rules need rewriting, and
hidden-door reach failed); the three light barrier models.

## Outcome

Step 1 (2026-11-21): installed with tools/meshy_kit/install.py, pack props pushed (store commit 6f680900):
- data/props/meshy_kits/models-1121.json, 39 full takes (pieces m1121_*), 2048 px (trees 1024 px, angle 35, class tree);
  016-hawthorn from model-noplate.glb (drop_plate.py --island-height 0.2 --island-span 0.3: a 224-face island removed).
- data/props/meshy_kits/models-1121-light.json, 24 light takes (pieces m1121l_*), 512 px, registered for step 2 (not drawn yet).
Wired (full models, every preset); the set's stand-ins in one place, src/runtime/rooms/model_set.gd (ModelSet):
- SideDraw.MODEL_OF takes several models a name (one by a hash of the place; a fence by its edge): thicket (dense, open),
  tuft (tussock), log, rock (boulder, angular, slab), stone and rubble (fieldstones), scree, fence (split rail, wattle one side in four).
- The leaf crown (004): TreeLeaves.crown() (side `crown`, a tree room's crowns and leaf ring) and NatureKit.crown() for
  HEDGE_CROWNS (hedge and band masses, fitted to the tree's width: ModelSet.crown_of(); BarrierPreload the same).
- ModelSet.REPLACED (read by NatureKit.entry_of()): the Kenney fern, stump, log, log_small, mushrooms, flowers and the Quaternius flowering bush answer with
  the bracken, cut stump, fallen log, mushrooms, wildflowers and wild rose wherever they are named.
- rules.json kinds (mode add): bracken (+thistle, dock), flowers (+wildflowers, clover), mushrooms, stumps (+splintered), log,
  boulder (+3 rocks), bush (+wild rose, blackthorn, hawthorn), fence_run (+split rail, wattle).
- FenceDoors: the gate leaf is the model (field; wattle where the door's name says wattle or hurdle; palisade).
- RoomBorders._plan_growth() through ModelSet.growth_mesh()/growth_basis(): a barrier's stems and snags are the thorn hedge or undergrowth wall, its brambles the bramble wall,
  its fallen trunks the fallen log (upright, turned along the side a little, scaled a little).
- tree_trial.json: dead trees m1121_dead_* (in place of grove_dead_*), species poplar/aspen, ash, yew, Mirkwood's and Dol
  Guldur's dark oak, `young` / `young_fir` looks for the classic young broadleaf and small fir (NatureKit.classic_look()).
- docs/model-requests.md: the 39 rows installed and placed. data/overlays/props.json.gz rebuilt (tools/props_bake.sh: rules.json).
Not yet (steps 2-3): the light level and the Trees row; BarrierRocks (its rule of 320 triangles a rock wants the light level
first); wheat; retiring the Evolution, trees-test, Kenney and Quaternius models and the code shapes; the tour.

Step 2 (2026-11-21): two levels, Graphics > Trees light / full (GraphicsSettings.TREE_CHOICES; the stored "classic" reads as light,
"2k" and "high" as full; the laptop preset light, balanced and full full; full where nothing was chosen).
- ModelSet.LIGHT_OF + ModelSet.entry(): on the light level each full piece is drawn as its family's light model (models-1121-light,
  m1121l_*) under its own name, through NatureKit.entry_of(); the tussock, fern, weeds, thistle, mushrooms, wattle gate and the
  barrier walls keep their full model on both levels (no light take).
- The level moving: SideDraw.follow_trees() and MapFiller see the row change and call NatureKit.forget_made() (the made meshes,
  crowns and clumps go), so what is built from then on draws the level's models; no static level state (ARCH.27).
- The tree trial always on (the classic Nature Kit trees retired; INDEMMA_TREE_TRIAL=0 a developer's off); the Evolution kit 2k set's
  trial_set()/trial_piece()/trial_model() and NatureKit.shipped_kit() deleted; tree_trial.json's `set` gone, `on` true.
- Mirkwood's `deep` list: the dark oak twice, the ancient giant and the broad oak (an ancient-named room leans on the giant).
- Tests: graphics_settings_smoke (rows, presets, the old words), props_smoke (the trial ships on; ash reads m1121_ash),
  tree_leaves_smoke (both levels, the made meshes let go between).

### Fable's decisions (2026-12-06, the user: "Let fable be the lead, judge and designer"; <storage>/coordinator/FABLE-DECISIONS-1206.md item 7)

One path per piece, no run-time switch; a missing model is an error; the losing path is deleted with a forbid test at 0 when a slice finishes (Q2). Slice 0 (the measure: are models faster than code-drawn pieces, <storage>/advice-2026-12-06/perf-models-measure.md) comes first; nothing else of the set starts before the user sees its numbers (Q5). The winner per builder, slice 1 and any paid model wait for those numbers and the user (Q1, Q4). Integration branch perf/models-1206; nothing lands without the user's word.

### Fable's decision after slice 0 (2026-12-06; <storage>/advice-2026-12-06/perf-models-decisions.md, from perf-models-measure.md)

Models measure the same as code-drawn pieces; the set is look work plus one speed track (the forest). This ticket: keep; step 3 is slice 1, split: 1a (deletes that change nothing in view: ModelSet fallbacks, the StandIns looks SideDraw.MODEL_OF covers, a forbid test at 0; proof: the probe's draws and primitives at 117089 and 8778 equal before and after) goes once the user has seen the measurement; 1b (swaps that add triangles: reeds, BarrierRocks, GrowthStems, crown_mesh(), dead_tree_mesh(), the grove names in rules.json) holds for the laptop's forest numbers. No paid models now (Q4): each slice's reuse pass first, priced, the user's yes. Status changes once the user has seen the measurement.

### Fable's decision after the laptop run (2026-12-06; <storage>/advice-2026-12-06/perf-models-decisions.md, <storage>/perf/models-1206/laptop/SUMMARY.md)

Slice 1b (the swaps that add triangles): go, on perf/models-1206 after 1a. The laptop's draw has headroom; the open cost is build time. Proof: headless tour, laptop preset, legs mirkwood and road_crack_mirkwood before and after, owner seconds of room.dressing, room.props and room.build not higher; gpu tour (laptop preset, Mobile) with draws and primitives on mirkwood not more than 5 % higher; one laptop confirmation at the end. The rules.json grove names join a combined bake. No paid models. Nothing lands without the user's word.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
