---
id: "FEAT.318"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FEAT.318 — Desolation states: ruined, burned, overgrown land, roads and farms from the rooms' words

Type: design record (decided by Fable, 2026-11-19, the user asleep; the user may overturn any decision below) and the
last item of the Land and skins track ("road and desolation states, ruined farms"). Three topic steps, each one branch
and one bake. Design only here: no code, no bake.

Related: FEAT.248 (road surfaces and conditions), FEAT.290 / FEAT.298 (land cover, cover.bin's state), FEAT.306 (one
placer, PiecePlacer), FEAT.67 (sides; the `ruin` body), FEAT.144 (openings; the ruined doorway), FEAT.151 (RuinBuilder,
K4 "ruined variants by STATE_KITS"), FEAT.271 (houses on sockets), FEAT.178 (models wanted).

## Goal and scope

Land, roads and buildings that the words say are abandoned, burned, razed, blighted, overgrown or ruined look so; a
ruined farmstead reads as one: fallen fences, a byre falling in, field rows gone wild, a burned house shell. ONE state
record per room, decided once by the bake from what is already read (no paid reading), applied by the systems that
exist (ground cover state tint, road condition, the side kits' ruined variants, building models by state, pieces by
PiecePlacer). Never a per-room id, never a second word reader in the game.

### 1. What draws a state today, and what the readings already know

Drawing today (main 8abbba93e):

- Ground: `cover.bin`'s state (bake/cover_codecs.py STATES growing / harvested / fallow / withered / burnt / frozen /
  unknown; STATE_ROWS tint, desaturation, char speckle, dry-plant variant) from lc-3 `cover.state`. Ash is a base kind
  (`ash`, NEVER_LENT: never spread to neighbours). The land reading has it on 11,379 rooms: growing 10,267, withered 512,
  fallow 291, burnt 161, frozen 139, harvested 9; 18,297 unknown.
- Roads: `ROAD_CONDITIONS` kept / worn / overgrown / ruined (data/vocab/road_words.json over `ground.path` and the lc-3
  road quote; bake/road_surfaces.py) drawn by road_surface.gdshaderinc: cracked and missing stones, moss in the joints,
  kerbs losing stones, grass by condition. Census 11-17: worn 2,963, overgrown 935, kept 538, ruined 353.
- Walls: the readings' `materials.state` (tools/readings_materials.py STATES; OverlaySchema.MATERIAL_STATES) on 4,115
  rooms: ruined 1,028, neglected 933, abandoned 756, worn 682, defiled 390, forgotten 326. Read by WallKitRule.STATE_KITS
  for the DWARVEN kit only (dwarven_ruined, dwarven_defiled) and by MapRoomView (defiled = orcish things). The side
  body `ruin` (bake/coarse_bodies.py WORDS["ruin"] on the words + a wall word; bake/side_bodies.py lay_ruin: the
  ruined_wall course of stubs, rubble fillers, a column stump) and the ruined doorway (FEAT.144 T10, `gate-ruined`
  where the clause says ruin/broken/fallen). Installed kits nothing uses yet: elven_ruined (wall a/b, half), elven_house_ruined,
  numenorean-wall-ruined-run (pack meshy-mapedit-models, "waiting for its integrating session to place it").
- Buildings: bake/building_fronts.py TOWER_PICKS by (culture, state) (ruined mannish = roofless watchtower, Numenorean =
  Amon Sul stump); bake/instance_rules.py STATES intact / worn / ruined / abandoned / defiled / burned / flooded /
  overgrown for sites (data/world/sites.json: no site carries one today); city_ring's RUIN_SHARE for a ruined town's wall.
- Props: words to kinds in data/props/rules.json: `rubble`, `ruins` (395-room stand-in of columns and stacks), `bones`,
  `log`, `stumps`, `fence_run`, `trough`, `hay`, `cart`, `well`, `cairn`. Amount per installation (FEAT.306 2b) is not built.
- The game's own word readers of ruin, to be deleted by this ticket (principle 1, one source): RoomBorders.ruin_words /
  in_ruins (field rooms bordered as "ruins"), entrance_models.RUIN_WORDS, room_ways.RUIN_WORDS (data/vocab/room_words.json).
  LayoutPlacement.RUIN_WORDS is about a thicket's fallen trunk in a cottage room and stays.

What the words say (quick census over the 29,991 rooms' names and descriptions, scratch regexes, an upper bound; the
closed vocabulary below is to be tighter): 8,582 rooms carry a desolation word (6,126 outdoor): ruined 2,855, blighted
(dead, barren, bones, wither) 2,766, overgrown 2,000, abandoned 1,818 (noisy: "empty", "silent" count), burned 988,
razed 485. 824 farm-like outdoor rooms (farm, barn, byre, field, hut, mill, pen, orchard ...) carry a ruin / burn /
razed / abandoned word: Northern Anduin Vale 105, Ancient Broken Road 89, Road to Tharbad 73, Old East Road 62, Lorien
surroundings 59, Road to Fornost 57, Eregion 49, Dunland 39, the Shire 37. The lc-3 props rows hold 1,902 rooms with
bones, rubble, fallen or rotten logs, broken furniture, decaying corpses, ashes.

The readings already know the state of nearly every test room below: e.g. 18760 Overgrown Farmyard materials.state
ruined, lc-3 fallow + weeds, props hay barn, farmhouse ruins; 18763 Crumbling Ruins ruined, lc-3 burnt; 101768 A Ruined
Farmhouse ruined, lc-3 burnt, base ash + loam, nettles, rubble; 14316 At an Abandoned Farmhouse abandoned, rough_stone,
fallow crop_grain + bare_earth. So the state is a MERGE of stored facts, not a new reading.

### 2. The design: one state record, four appliers

**The record.** The bake (a small `bake/desolation.py`, run once in the planes stage before the cover stage; its
output carried in the room table the sides, props and building stages already read, and in cover.json's per-room row)
gives every room:

- `state`: one of `kept | worn | overgrown | ruined | razed`, a severity line (razed = deliberately destroyed, the
  harshest ruin).
- `marks`: a subset of `{burned, blighted}`; orthogonal to the line because a ruin can be overgrown AND burned (18763:
  blackened stones under weeds) and a living field can be blighted (13134 dead clumps of grass, no ruin).
- `basis` and the quote (as road_surfaces does): `materials`, `land`, `words`, `neighbour`, `none`.

Decided by Fable: that is the ONE vocabulary. `abandoned`, `neglected`, `forgotten`, `disused`, `untended` are not
states but words FOR `overgrown` (the land takes an abandoned place back; what distinguishes them in the text is not
drawable). `defiled` stays what it is today (the dwarven_defiled kit, MapRoomView's orcish things): a culture change of
the inside, not desolation; this ticket neither reads nor changes it.

Merge order (first sure source wins per field, later ones fill):

1. `materials.state` (the place): ruined -> ruined; abandoned / neglected / forgotten -> overgrown; worn -> worn.
2. lc-3 `cover.state` (the ground): burnt -> mark burned; withered -> mark blighted. `fallow` and `harvested` are farming,
   not desolation: alone they say nothing; with a place state they confirm it.
3. The room's words through `data/vocab/desolation_words.json` (a closed list in road_words.json's form: `ignore` cut
   first, then one pattern list per state and per mark, first match wins, unmapped words counted in cover.json, never
   guessed). Razed only from razed / sacked / pillaged / laid waste / destroyed / burned down; burned from burnt / charred /
   blackened / scorched / ashes / cinders / smouldering; blighted from dead (grass, trees, land) / barren / lifeless /
   withered / blighted / poisoned / bones and skeletons in the open; ruined from ruin* / crumbl* / collapsed / rubble /
   roofless / fallen walls / toppled / wreck*; overgrown from overgrown / abandoned / deserted / forsaken / neglected /
   disused / untended / weed-grown / reclaimed. `ignore`: "empty", "silent", "nobody", "lost" (my census's noise), "once
   mighty", a far view ("in the distance you see ruins"), a mob's name or a sign. A kept word (well-tended, thriving,
   lived in, freshly) beats a weak desolation word.
4. The neighbour: a room with no state whose words name a farm part (yard, field, pen, barn, byre, stable, orchard) and
   whose side-neighbour on the same storey is ruined or razed takes `overgrown` with basis `neighbour` (one ring, never
   two: a farm is a handful of rooms, the fields round a burned house went wild too). Burned and blighted are NEVER lent
   (the ash rule stands).
5. Else `kept` with basis `none`: today's look, nothing changes.

**The appliers** (no new system; each reads the record, none reads words):

- Ground cover (bake/cover_stage.py): where lc-3 gave no state, `overgrown` and `ruined` set the cover state `fallow`
  (weeds tint, the dry variant off) and add the accent `weeds` where no accent was read; `razed` or mark burned set
  `burnt` (char speckle, STATE_ROWS; no ash base unless read: NEVER_LENT); mark blighted sets `withered`. A crop in a
  ruined or overgrown room keeps its crop kind (18731's wild golden wheat is still wheat) but its rows go ragged: the
  shader's CROP_ROW spacing jittered and the ridge mask broken by the patch noise (one uniform or a bit in the base
  texel's free variant slot, decided by the worker; no new texel). lc-3's own state always wins over the record.
- Roads (bake/road_surfaces.py): a road room's condition is floored by the record: overgrown room -> at least overgrown;
  ruined or razed room -> `ruined` for paving, setts, flagstones, cobbles and white stone (the broken look), `overgrown`
  for earth, grass, gravel and sand (there is nothing to break). Its own words still win (a kept street through a ruin
  stays kept).
- Sides (bake/side_kits.py, side_compose; FEAT.151 K4's first half, done by variant choice, not by cutting): a wall kit
  side in a ruined or razed room takes the kit's ruined variant where one is installed: dwarven -> dwarven_ruined
  (today), elven -> elven_ruined / elven_house_ruined (installed, unused), numenorean -> numenorean-wall-ruined-run
  (installed, unplaced), mannish and rough stone -> the `ruin` body's ruined_wall course (lay_ruin, already drawn where
  words name a ruin and a wall), timber -> the fence-and-posts run with every third panel down (see pieces). `overgrown`
  rooms keep their whole kit; the ground does the telling. A fence (`fence_run`, post-rail) in a ruined / razed room is
  laid FALLEN: posts standing at a lean, rails on the ground (PiecePlacer poses with a tilt; no new model needed first,
  a `module:post-rail-fence-fallen` row is the better look later). A gate leaf in such a room hangs from one hinge or
  lies (FEAT.144's leaf state is the game's: it reads the record, not the words).
- Buildings (bake/building_fronts.py, and FEAT.271's house socket when built): the model by (culture, state) as
  TOWER_PICKS does: mannish house / hut / farmhouse `ruined` or `razed` -> p1-mannish-house-ruined (installed, waiting
  for placement); mark burned on it -> the same model with a char tint on its material (one model, a tint; decided:
  no separate burned-house model); mill ruined -> icons-1117-watermill-ruined-stone or mapedits-windmill-post-mill-broken
  by the words (water / wind); byre or barn -> next-dunland-cattle-byre whole; its collapsed look is a model wish (below).
  Where no building model stands (today's most farms) the ruined house is the `ruin` course on the sides the words put
  the walls on (13903: "three crumbled walls", the west side a lone door frame = the ruined doorway piece, T10).
- Pieces (PiecePlacer, FEAT.306 rows; data rows, never a placer of their own): a `desolation` row set keyed by (state,
  marks) in the kind table beside forest_density.json, each kind with an amount from the words (FEAT.306 2b: "littered
  with rubble" = littered): rubble heaps (urgent-rubble-heap-dressed, the procedural `rubble`), column stump
  (urgent-column-stump-ruin; stone cultures only), charred beams (`log` pieces with the char tint, lying crossed, at the
  house's footprint edge; burned only), bones heap (single-bones-heap; blighted or razed, where the words say bones),
  dead trees (single-dead-tree-spreading, openings-grown-arch-dead, the leafless tree export S3.1; blighted: the room's
  own trees take the leafless variant, TerrainDressing keeps its count), stumps (single-timeworn-stump), fallen trunks
  (lcplants-fallen-trunk-a..d; overgrown farms and blighted woods), weeds through the stones (lcplants-nettle-patch-a/b,
  lcplants-bramble-mound-a/b/c, gorse) on the ruined footprint and along fallen walls, a stone trough and well left
  standing (single-stone-well, `trough`: counted props, never dropped). Nothing stands on the active area or a way.

**A ruined farmstead room shows** (from the pieces above, nothing new): the ground fallow with weed accents and ragged
crop rows where a crop was read; the fence down; the house as the ruin course (or the ruined house model where a
building stands) with one door frame standing; a rubble heap and nettles at its foot; a byre leaning (model when made,
else its sides' ruin course); a trough or well; where burned, char speckle on the ground, blackened stones (the tint),
two or three charred beams; where blighted, dry withered grass and a dead tree. Roads through it overgrown.

**Models in keep/meshy that fit (about 540 made; listed by folder name):** p1-mannish-house-ruined, mapedits-farmstead-mannish
(whole farm, the kept control), mapedits-ruined-village-mannish, mapedit-models-1115-ruined-village-street-mannish,
urgent-ruin-wall-run-mannish, urgent-rubble-heap-dressed, urgent-column-stump-ruin, urgent-dry-stone-field-wall-run,
next-dunland-cattle-byre, next-farm-gate-drystone, next-farm-court-wall-gate, next-post-rail-fence-run,
openings-field-gate-leaf, mapedits-windmill-post-mill-broken, icons-1117-watermill-ruined-stone, single-dead-tree-spreading,
openings-grown-arch-dead, single-timeworn-stump, single-hollow-old-tree, lcplants-fallen-trunk-a..d, lcplants-nettle-patch-a/b,
lcplants-bramble-mound-a/b/c, lcplants-gorse-bush-a/b, single-bones-heap, corpses-002-skeleton-lying-humanoid,
amon-sul-cairn-burnt, amon-sul-fallen-blocks, remesh-overgrown-watchtower, stair-overgrown-staircase,
ks2-013/014/015 elven walls ruined, ks2-017-elven-corner-broken, ks2-023-elven-house-wall-ruined, ks2-024 window empty,
ks2-rt-elven-pillar-stump, mapedit-models-1115-numenorean-{wall-ruined-run, tower-ruined-shell, fort-ruined,
battlement-ruined}, single-ruined-gate, single-ruin-stairs, single-mystical-ruins, icons-1117-castle-ruined-broken-road,
single-stone-well, lcplants-haycock-a/b, lcplants-sheaf-stook-a/b, tripo-crate.

**Model wishes** (rows for docs/model-requests.md, added by step 2's worker; stand-ins named): `building:barn-collapsed-timber`
(a byre or hay barn with the roof fallen in on one side, 5 x 4 m; stand-in next-dunland-cattle-byre whole),
`module:post-rail-fence-fallen` (two posts at a lean, rails down; stand-in the fence run tilted), `prop:charred-beams-heap`
(three crossed charred rafters, 3 m; stand-in `log` with the char tint). Nothing else: rubble, stumps, dead trees,
weeds, bones and ruined walls exist.

### 3. Steps (each one branch, one bake, pictures before and after at the test rooms)

| # | Step | Branch | What changes | Why first |
|---|---|---|---|---|
| 1 | **The record, the ground and the roads** | feat/desolation-record | bake/desolation.py + data/vocab/desolation_words.json; cover_stage fills the state and the weeds accent from it; road_surfaces floors the condition; census in cover.json (`desolation`: rooms per state and mark, per basis, unmapped words); the record in the room table and cover.json rows. Rule tests on made-up rooms (merge order, ignore list, the neighbour ring, lc-3 wins, kept beats weak). | Highest value for the least code: 6,000+ outdoor rooms change tint and road wear from one data file; the ragged crop rows are the only shader touch and may wait for step 3 if it costs a bake texel. |
| 2 | **Walls, fences, buildings in their state** | feat/desolation-walls | side_kits' ruined variants by the record (elven, numenorean, mannish course, timber posts); fences fallen; building_fronts picks by (culture, state) with the char tint; the ruined door frame; the three model-request rows; delete coarse_bodies' own ruin word test in favour of the record (one source). Side census before/after. | Needs the record; moderate code; the farmhouse becomes a ruin. |
| 3 | **Pieces of desolation and the deletions** | feat/desolation-pieces | PiecePlacer rows (state, marks) with amounts; charred beams, rubble, bones, dead and leafless trees, fallen trunks, weeds through stones; delete RoomBorders.ruin_words / in_ruins, entrance_models.RUIN_WORDS, room_ways.RUIN_WORDS (room_words.json rows go) and a forbid test that no game code searches ruin words (ratchet 0). | Last because it leans on FEAT.306's rows and amount (2b), which may land first or alongside. |

Each step: `tools/preview_bake.sh --steps=<the stage> --then=capture:<rooms>` until right (pictures first, the user's
11-16 rule), then tests and `tools/quick_gate.sh` once, `tools/handover_check.sh`, PLEASE LAND; the package bake is
the release. No preview while a package runs.

**Test rooms** (real ids by their words; a before picture of each in step 1, the same after each step):

- Farm set, Fangorn (one farmstead, three rooms): 18731 An Abandoned Farm (wild wheat, a fallen fence rotting), 18760
  Overgrown Farmyard (decaying hay barn east, weeds), 18763 Crumbling Ruins (blackened stones, two walls, burned down).
- Dunland: 13903 Ruined Farmhouse (three crumbled walls, a lone door frame west, crops inside), 13799 Long-Abandoned
  Fields, 14316 At an Abandoned Farmhouse (rock walls, rotten door, overgrown wheat, grey stones), 18345 Ruins of a
  Stable (foundation stones, beams, a stone trough), 14330 Crumbling Remains of a Road, 18356 Blackened Vegetation.
- Eregion: 13133 Ruined Farmhouse + 13134 Desolate Fields (dead clumps of grass: blighted, not ruined), 13222 Burned
  Hut, 12182 Desolate Farmland (dried mud, broken rickety fences, a palisade), 12613 Ruined Elven Village (road).
- Northern Anduin Vale: 101768 A Ruined Farmhouse (ash, nettles, rubble: burned + ruined), 101489 Razed Homestead,
  9016 Ruins of an Old Farm, 8839 Entrance to the Burned Down Village.
- Old East Road / Road to Fornost: 5370 Abandoned Farm (bones, a barn), 6350 A Field of Stumps, 117222 Abandoned Farm
  + 117225 Abandoned Farmland (dressed stone walls, a gate: elven-free mannish stone ruin).
- Controls that must NOT change: 2715 Grassy Field (the Shire; hit only the noisy "empty"), 110311 Large Farm (Road to
  Tharbad, a living farm), 117089 Old East Road in Bree (kept street), the Blue Mountains city (the 10-12 rule).

### 4. Decisions (Fable, 2026-11-19)

1. One record per room: `state` on a severity line kept / worn / overgrown / ruined / razed plus `marks` {burned,
   blighted}. Abandoned, neglected, forgotten, deserted, disused are words for `overgrown`, not states. Defiled is out
   of scope (a culture change, already drawn).
2. Sources in order: materials.state, lc-3 cover.state, the words through a closed vocab file, one neighbour ring for
   farm parts; `kept` otherwise. Burned and blighted are never lent to a neighbour. The reading's own field always
   beats the record where both speak.
3. No paid reading, no new texel: the ground uses the existing STATE bits; roads the existing condition bits; the
   record itself lives in the bake's room table and cover.json.
4. A burned house is the ruined model with a char tint, not a new model. Three model wishes only (collapsed barn,
   fallen fence, charred beams); every other piece exists.
5. Ruined variants by kit choice (installed elven, numenorean, dwarven kits; the mannish ruin course), not by mesh
   cutting (FEAT.151 K4's cutter is not a prerequisite).
6. The game's own ruin-word readers are deleted in step 3 with a forbid test; the bake is the only reader of words.
7. Order of steps 1-2-3 as above; step 3 waits for nothing but may be reordered after FEAT.306's rows land.

### Round 2 (decided by the coordinator, 2026-11-19)

Step 1's look was too weak (18731 kept neat rows). Rule change: where the record is overgrown, ruined or razed from a STRONG basis
(materials.state, or the room's own NAME words), lc-3's growing / harvested / fallow yield: the field is fallow (burnt when razed) with the
weeds accent over the whole room and a plain grain field in the wild variant (existing bits; no new texel). lc-3 burnt and withered still win.
lc-3's value is kept in the cover record as `lc3_state`. Description-only words and the neighbour ring never override lc-3. A shader fade of
crop rows by state was not done (needs a shader change); the wild variant stands in for it.

## Acceptance

- Every outdoor room has one desolation record (state, marks, basis, quote) in the bake's outputs; cover.json counts
  rooms per state, mark and basis and lists unmapped desolation words; no game code searches ruin words (forbid test).
- A room the readings or words call ruined / abandoned shows fallow weedy ground and worn-to-overgrown roads; a burned
  one char-speckled ground and blackened stones; a blighted one withered grass and leafless trees; a kept room looks as
  today (the controls' pictures unchanged).
- At the Fangorn farmstead (18731 / 18760 / 18763) and 13903: fallen fence, ruin course with a door frame, rubble and
  nettles, ragged wild wheat, a burned shell where the words burn it; judged on the WHOLE room (the 11-15 rule).
- Rule tests, not map state: merge order, the ignore list, the neighbour ring (one ring, farm parts only), lc-3's field
  wins, the road floor by surface family, the kit's ruined variant per culture.

## Validation

Per step: preview_bake on the touched stage with `--then=capture` of the test rooms until the pictures are right; then
python rule tests (tests/test_desolation.py, test_cover_stage, test_road_surfaces, side census), shader_compile_smoke
where the crop rows change, `tools/quick_gate.sh` once, `tools/handover_check.sh`; the landing package bakes; the
verifier judges the pictures at night or when asked. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Census sources: data/overlays/readings_materials.json (materials.state 4,115 rooms), readings_land.json.gz (lc-3
  cover.state and props), readings_ground.json (ash 96, bones 8), road_words.json conditions; the words census is a
  scratch run over the map's names and descriptions (2026-11-19, upper bound, regexes to be tightened in the vocab file).
- Existing code read: bake/cover_codecs.py STATE_ROWS, bake/cover_stage.py NEVER_LENT, bake/road_surfaces.py,
  bake/side_bodies.py lay_ruin, bake/coarse_bodies.py WORDS["ruin"], bake/building_fronts.py TOWER_PICKS,
  bake/instance_rules.py STATES, tools/found_gd/rooms/wall_kit_rule.gd STATE_KITS, src/runtime/rooms/room_borders.gd in_ruins,
  src/runtime/rooms/piece_placer.gd (place(area, clear, row, amount, seed)).
- The user's standing rules this follows: one source and the old path deleted (principle 1); tests guard rules, not map
  state (2); pictures before tests (11-16); bake decides the look, the game only states (11-09); never drop a read row
  (11-12: unmapped words are counted); reuse keep/meshy first (11-12); strong origin gets its people's kit (11-12).
- Word list fix (the user, 2026-11-19: "Fix the word list before adding models. About 680 rooms use desolation words the record doesn't recognise"):
  census 683 unmapped -> 79. "overgrown" 84: 78 forest undergrowth (kept on purpose, no longer counted), 6 cancelled by a `kept` word (not counted);
  the forest rule now keeps overgrown when the word stands beside a built thing (road, hut, fence, barn ...), and the unmapped counter takes its word from
  the ignore-cut text. Rot/decay of built things (planks, roof, fence, door, bridge, boat, wagon, house, road, trail ...) is overgrown; of leaves, logs,
  vegetation, smells, carcasses, flesh is nature (cut from the count, no state, no mark: a lair or a kill is not a blighted land); "land of decay",
  "decay and disease" are blighted. Left unmapped on purpose: abandoned 12, crumble 11, desolation 9 (plains named desolation), collapse 6.

## Handoff / resume

Updated: 2026-11-19 CET
Commit: docs only (this record), branch tickets/desolation
Implemented: nothing; the design and the three steps above
Validation: none needed (docs)
Next action: the coordinator schedules step 1 (feat/desolation-record) on the Land and skins track; one worker, Sonnet,
about half a day; pictures of the test rooms before anything else
Blockers / unverified: the free variant slot for ragged crop rows (the worker checks cover_codecs' base texel bits; if
none is free the rows wait for step 3); FEAT.306 2b (amounts) for step 3
