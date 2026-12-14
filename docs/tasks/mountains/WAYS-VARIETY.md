# Ways up and down: more variety (read-only study, 2026-10-22)

The user: "a few types of ladders and not bad procedural stairs all over the mountains ... recognisable, but it feels
overused. Sometimes a climb, sometimes a rope, sometimes just the stairs -- anything else? Can we expand on this?"

**In short:** two systems choose a way. The **kind** comes from the rooms' words. The **piece** comes from the ground's
profile. Where the words are silent, the profile decides, and it can pick only path, steps or ladder (ledge exists in
code, but the current bake ships none). So in the mountains about 9 ways in 10 over the ground are drawn as
*steps + timber ladder + stone slab*, although the words name a rope, ladder or chain at only 2% of them.

## 1. Today: how a way gets its kind and its drawing

There are two layers. Both run per up/down exit pair.

**A. The kind (`RoomWays`, tools/found_gd/ways/room_ways.gd).** It reads the words first, then the door, the CLIMB flag and the terrain.
- `KINDS` (room_ways.gd:37): stairs, winding, ladder, rope, rope_ladder, trapdoor, slope, climb, tree, hole, water.
  `CLIMBED` (:40) lists the kinds a figure climbs with the clip (ladder, rope, rope_ladder, trapdoor, climb, tree, hole).
  Every other kind is walked.
- `derive()` (:241) runs these steps in order:
  1. Both ends water: the kind is water.
  2. Words: `gather()` (:339) splits both rooms' names and descriptions into sentences. Each sentence is scored by
     whether it says up or down (the name scores +1). The regexes in data/props/ways.json `kinds` are tried in order:
     rope_ladder > ladder > rope > winding > stairs > trapdoor > tree > climb > slope > hole. The best sentence wins.
  3. A DOOR flag: the door's name is matched against the `doors` regexes; an unnamed door gives a trapdoor or a hole.
  4. CLIMB flag (:307): tree in a forest, else climb.
  5. Terrain (:313): INDOORS or CITY give stairs, TUNNEL or CAVERN give slope, FOREST gives tree, anything else slope.
- A hand can set the kind in the overlay `ways` (`way_of()` :150, `hand_kind()`), and the hand wins. `worked()` (:174)
  turns a slope into stone steps in a town, a building, or where the words say "steps/carved/cut".
  `material_for()` (:398) picks wood, rope, bark, stone, rock or earth.

**B. The piece over the ground (`GroundWays`, tools/found_gd/ground/ground_ways.gd).** It applies when the two rooms stand side by
side on one frame, within 2.5 cells; `RoomLayout` calls it at tools/found_gd/layout/room_layout.gd:317. `choose()` (:550) decides:
- A hand kind maps to a piece through `HAND_PIECES` (:48).
- The profile is sampled every 0.5 units over the land. A *face* is a stretch steeper than `FACE_GRADE` 1.6 that rises
  at least 1.2.
  - If there is a face: `LADDER_WORDS` (:539) give a ladder, `LEDGE_WORDS` (:540) give a ledge. Otherwise a face
    sheerer than 2.4 (:543), or rooms too narrow, gives a ladder; anything else gives a ledge.
  - If there is no face: steepest ≤ 0.45 gives a path (stones), anything steeper gives steps.
- **`between()` :452: a ledge with no course shipped by the bake is drawn as a ladder ("no shipped ledge").** The
  local data/world/ledges.json holds **0** ledges, and world.json says `count: 0`. The last committed release had 18.
  tools/world_bake.py:1057 explains: "a bake without --ledges ships none, and the client then draws a ladder".
- The kind from A only *colours* B. The words count only through LADDER/LEDGE_WORDS, and the kind "stairs" only
  swaps in a kit flight model (below).

**What each draws:**
| piece / kind | where | drawn by | procedural or model |
|---|---|---|---|
| path | over the ground | `GroundWayBuilder.stones` | procedural: flat stones every 1.1 units |
| steps | over the ground | `steps()` ground_way_builder.gd:188 | procedural treads, faceted in the face's rock (WORN tint) |
| ladder | over the ground | `parts()` :421 + `climb()` :504 / `climb_on` + `ladder()` :534 | procedural. Each ladder way is **steps treads, then timber ladders of at most 6 units in stages, with a grey stone slab under each joint**. This is "the look". |
| ledge | over the ground | `ledge()` :270 + scree | procedural zigzag lanes cut in the cliff rock. **Never drawn today: no ledges are shipped.** |
| rope | deck edge only | :87 | procedural: a `ladder()` coloured rope |
| model | steps whose kind is "stairs" | `stair_model()` :607, map_room_view.gd:901 | Meshy flights (below) |
| in-room kinds | same cell | `RoomWaysBuilder.shape()` room_ways_builder.gd:506 | procedural `Mesher`: ladder, rope (beam + rope + coils), rope_ladder, trapdoor, climb = 3-course crag with holds (`rock_face` :987), hole = lined pit + holds, tree trunk, winding, flight (:1071), slope = bumpy ramp (:1094) |
| models | in-room stairs/slope | `chosen_model()` :173 / `pick_model()` :378 (tags from words, seeded by room+direction) | data/props/imported_pieces.json: 8 stair flights (mossy, overgrown, weathered, sandstone, rustic wood, branch rail), spiral, `way_rock_cut_steps` (MOUNTAINS/HILLS/TUNNEL/CAVERN), `way_scree_slope`, the Moria marble stair (hand only) |

A third route, `PathClimbs` (src/runtime/rooms/path_climbs.gd), draws steep trodden paths and sideways climbs with the same
`GroundWays.between()` and the same builder, so it repeats the same three looks.

## 2. Counts (estimate)

No saved census exists. `tools/ways_census.gd --list` needs a Godot slot, and I did not run it. I estimated with
scratchpad/ways_count.py: it reproduces `derive()` exactly, and approximates `choose()` on the bake's
heights.json floors and cores, sampling height_fine.bin between the two rooms. Map: adra-2026-09-20; 2516 up/down
pairs. "Mountain" means either end is MOUNTAINS or HILLS.

**Kind (A), all pairs:** hole 21%, slope 21%, climb 18%, stairs 17%, tree 7%, trapdoor 5%, ladder 4%, winding 3%,
water 3%, rope_ladder 13 pairs, rope 5 pairs. The kind comes from the words in 76% of pairs.
**Kind, mountain pairs (558):** climb 37%, slope 36%, hole 16%, stairs 5%, ladder 1%, rope 1 pair.
So the words already vary.

**Piece over the ground (B), 614 pairs on land side by side:**
| | ladder (profile) | ladder (words) | ledge, drawn as ladder today | steps | path | flat |
|---|---|---|---|---|---|---|
| all | 59% | 7% | 21% | 10% | 1% | 2% |
| mountain (319) | 59% | 9% | 21% | 8% | 0.3% | 2% |
Effectively **~87% ladders (mountain ~89%)**, and every ladder way also carries treads, so steps appear in nearly all of them.
Areas: Misty Mountains 60 of 65 drawn as ladders; Northern Anduin Vale 48 of 51; Southern Mirkwood 39 of 47.

**In-room ways (1902; mountain 239):** mountain slope 31%, hole 29%, climb (crag) 23%, stairs 10%. These look varied enough.

**Overused:** the over-the-ground *timber ladder + treads + slab*. Among the 287 mountain pairs drawn as ladders, the
kind from A is climb 142, **slope 112**, hole 16, stairs 5. Their rooms' words say rope, ladder or chain at **only 5
(2%)**. They do say slope/steep 64%, boulder/rocks 36%, path/trail 34%, cliff/sheer 32%, tree 25%, crack/chimney 16%,
gully/ravine/pass 16%, scree/loose 12%, winding/zigzag 12%, ledge/shelf 11%, root 7%.
Example: 8245 *Misty Mountains* → 8246 *Mountain Peak*, "With the path sloping upwards, you are able to reach another
peak" (a slope by words, drawn as a ladder). Example: 6521 *South Face of a Ridge*, "To the north, you can climb to the
top of the ridge" (a ladder).

## 3. What the descriptions say

There are 3849 MOUNTAINS/HILLS rooms, 706 of them with an up/down exit. Each count is the number of rooms whose name
or description has the word:

| word | mountain rooms | mountain + up/down | any room + up/down |
|---|---|---|---|
| slope | 964 | 205 | 629 |
| steep | 800 | 177 | 554 |
| path / trail | 1206 | 178 | 540 |
| climb | 496 | 139 | 442 |
| cliff / rock face / sheer | 616 | 126 | 310 |
| rocky | 635 | 110 | 301 |
| crack / crevice / fissure | 247 | 76 | 349 |
| boulder | 459 | 68 | 219 |
| pass / gully / ravine / gorge | 346 | 64 | 191 |
| scree / talus / loose / rubble / gravel | 217 | 48 | 195 |
| ledge | 110 | 47 | 139 |
| root | 158 | 29 | 240 |
| winding / narrow / steep path | 95 | 20 | 47 |
| shelf / terrace | 54 | 20 | 125 |
| steps / stairs | 55 | 19 | 593 |
| handhold / foothold | 29 | 10 | 56 |
| ladder | 5 | 4 | 156 |
| rope | 14 | 3 | 72 |
| chain | 14 | 3 | 20 (mostly "chain of hills") |
| scramble / clamber | 18 | 3 | 22 |
| chimney | 12 | 2 | 25 |
| switchback / zigzag | 9 | 1 | 13 |
| log / fallen trunk | 8 | 3 | 58 |
| steps cut / carved / hewn | 1 | 0 | 27 |
| pitons / iron pegs | 4 | 0 | 19 |

Quotes:
- 112728 Tower Hills: "jagged rock walls of the fissure ... wide ledges that could be used as steps"
- 6607 Difficult Slope: "no good trails up the escarpment, though there are a few hand-holds by means of which one might scramble down"
- 118277 Rocky Route through the Hills: "The only way to climb these hills is to scramble from rock to rock."
- 118647 Slope on the North Face of a Spur: "a treacherous field of scree that marches down to the top of a tall cliff"
- 3977 Winding Path up the Hill: "zigzags its way past boulders and trees"
- 116734 Cliff above a Natural Spring: "A long series of steps is carved into the eastern cliff"
- 111251 Down a Well Shaft: "tangled roots cascade down the round shaft forming a natural stairway"
- 37475 Narrow Access (Moria): "a stair of wicked-looking iron pitons driven into the rock" (orcish)
- 107215 Rough Tunnel: "steep stairs, made of logs and a few bigger rocks"
- 7649 Foothills of the Grey Mountains: "Clambering up the boulders from the river below"
- 113725 Natural Chimney: "goes straight up on all sides for at least a couple of dozen feet"

The mountains talk about slopes, paths, cliffs, cracks, boulders and scree. They almost never mention ropes or ladders.

## 4. Proposal: a richer set of pieces

Keep `RoomWays.KINDS` as the gameplay contract: walked or climbed (`CLIMBED`), the climbing clip, and footprints. Add a
**look** under each piece, so nothing MUME needs changes. Walked kinds must stay walkable, and climbed kinds must show a
climb.

The order of choice:
1. hand (`ways` / a new `way_looks`);
2. words, from the pair's whole text, not only the chosen sentence;
3. a face or no face from the profile, which fixes walk or climb;
4. the area's culture (masonry/wallkit family: dwarven, elven, orcish, mannish, timber; zone: Shire = hobbit);
5. a seeded pick among what is left. Seed it on "lo|hi", the pair, not per cell.

**Walked (no face: path/steps today):**
| look | chosen when | draw cheaply |
|---|---|---|
| switchback path | words: winding/zigzag/switchback/narrow path; or steps steeper than ~0.7 on a long run | procedural: reuse the ledge lane planner (`ledge_course`) on gentle ground, drawn with stones and no notch |
| natural ramp / shelf | words: slope, shelf, terrace, gentle; default for a slope kind in the wild | nothing laid: the land is the way, plus a few scree lumps (`scree()`) at the lip |
| scree slope | words: scree, talus, loose, gravel, rubble | model `way_scree_slope` (exists) or `scree()` lumps; Quaternius megakit Pebble_* |
| boulder steps | words: boulder, rocks, "rock to rock" | naturekit rock_smallFlatA, rock_largeA–F; megakit RockPath_Round_*, RockPath_Square_*; meshy Tree_Slab_Stack, Rustic_Boulders_Cluster |
| cut rock steps | words: carved/hewn/cut steps; dwarven or mannish culture; road in a pass | model `way_rock_cut_steps` (exists, MOUNTAINS/HILLS); procedural faceted treads (today's) |
| root steps | words: roots; FOREST, elven, Old Forest | Forest_Floor_Tile_Roots, Tree_Mossy_Mound_Steps, Tree_Ruined_Trunk_Ledge |
| log steps / timber stair | words: logs, timber; mannish or hobbit culture; forest edge | Rustic_Plank_Flat, naturekit log/log_large, EA03_Village_step_platform_Stair_R_03a, stair_flight_rustic_wood |
| stepping stones | across wet ground or streams (rare in words) | naturekit path_stone, path_stoneCircle, megakit Pebble_Round_* |
| mossy / overgrown flight | words: moss, ivy, ancient, ruin; elven or old mannish | existing stair_flight_mossy_*, stair_flight_overgrown, stair_flight_weathered |

**Climbed (a face):**
| look | chosen when | draw cheaply |
|---|---|---|
| ledge zigzag | words: ledge, scramble, winding path; a steep but not sheer face | already coded (`ledge()`). **Ship ledges from the bake** (`--ledges`) |
| handholds / notches | words: handholds, footholds, notches, "difficult climb", crack; the wild default | procedural: `Mesher.holds()` / `rock_face()` exist for in-room; port to the ground builder as holds scattered on the face, no timber |
| crack / chimney | words: crack, crevice, fissure, chimney | procedural: a dark recessed slot in the face (two side slabs + holds inside) |
| boulder scramble | words: boulder, clamber, scramble; a face under ~3 units | 2–4 naturekit/megakit rocks stacked against the face as stairs of rock |
| fixed rope on pins | words: rope; wild, mannish | rope along the face from 2–3 iron pins: `Mesher.rope()` + EA03_Wooden_Pin_01a–c / small boxes |
| knotted rope (hanging) | words: dangling/hanging rope; over a lip | existing in-room `rope`; on the ground: one rope from a stake at the rim |
| chain / iron pitons | words: chain, pitons, iron; orcish or dwarven-defiled culture | Arcane_Chain_Long_A/B, Arcane_Chain_Hanging_*, wallkits/dwarven_defiled/wall-chains.glb; pitons as procedural iron bars |
| log ladder (notched trunk) | words: log, trunk, tree; FOREST or mannish | one leaning trunk with notches: naturekit log_large + procedural notches; Tree_Stump_Leaning_Snag |
| timber ladder (today's) | words: ladder, rungs; built places; hobbit or mannish | keep, with variants: Single_Ladder_Leaning, nature/forest/ladder.glb, cavekit/ladder.glb, EA03_Prop_Village_Ladder_02a; vary rails, lean and rung spacing by seed |
| hanging rope ladder | words: rope ladder; elven (flets) | existing `rope_ladder` mesher |
| wooden scaffold / stair-ladder | words: scaffold, platform, planks; orcish or mannish works; faces over 6 units (instead of stacked ladders) | Rustic_Log_A_Frame, Rustic_Posts_Pair, Rustic_Plank_Flat, EA03_Env_Road_Wooden_01d; Barricade_Stakes for orcish |

**Culture defaults where the words say nothing:**
- dwarven: cut steps, then iron rungs
- elven: root steps, then mossy flight, then rope ladder
- orcish: chain and pitons, then a crude scaffold
- hobbit (Shire only): timber steps
- mannish: log steps, then a timber ladder
- wild: ramp, scree or boulder steps when walked; handholds, then ledge, then fixed rope when climbed

Timber ladders become the minority choice in the wild.

**Variety within a look:**
- Seed the pick on the pair key ("lo|hi"), as `pick_model` already does with room+direction.
- Vary the model, its mirror, small yaw jitter, ±10% width, rung spacing, tread depth, rock tone and moss.
- One way keeps one look end to end (the steps between faces take the face's family: cut, boulder or root), so a way
  never mixes timber and rock at random.
- No straight lines: lanes and holds wander (`smooth()` / `hashed()` exist in ground_way_builder.gd:365–372). Built
  looks (cut steps, timber) may be straight.

Licensing: emaceart (EA03_*) and arcane-workshop pieces need a provenance check before use (data/asset-provenance.json).

## 5. Ownership, first step, test

**Files:**
- Bake (ours):
  - tools/world_bake.py `--ledges` and bake/steps/ledge_input.gd: ship the ledges.
  - bake/surface_blades.py notches the ledge lanes.
- Data (ours/shared):
  - data/props/ways.json: a new `looks` table (look → words regex, culture, terrains, piece family, models).
  - data/props/imported_pieces.json: `way` entries for the new models.
- Runtime src (the "Optimizations" coordinator's):
  - tools/found_gd/ground/ground_ways.gd: `choose()` returns the piece plus a `look`; `between()` keeps its ledge fallback.
  - src/runtime/rooms/ground_way_builder.gd: builders for holds, crack, rope-on-pins, boulder steps, model-laid looks.
  - src/runtime/rooms/room_ways_builder.gd: the shared look picker.
  - tools/found_gd/ways/room_ways.gd: hand `way_looks`.
  - src/shared/map/overlay_schema.gd.
- Docs: docs/current/ground-and-ways.md.

**Smallest first step with visible variety:**
1. **Ship the ledges.** This touches bake files only. Run the two-stage release with
   `bake/steps/ledge_input.gd` → `world_bake.py --ledges`. That is about 130 pairs (21% of ladders today) turning into
   zigzag ledges at once, with no src change. The 0 count looks like an accident of the current local bake; check why
   the last release fell from 133 to 16–18.
2. Then one src change, owned by the runtime coordinator: in `choose()`, a face whose words say slope, boulder, crack
   or handhold, and no ladder words, becomes **handholds** (port `Mesher.holds` / `rock_face` to the ground builder)
   instead of a timber ladder. This is the same climbed kind with the same clip. With step 1 it takes the mountain
   ladder share from ~89% to an estimated ≤ 40%.
3. Then cut rock steps and boulder steps from the existing models (`way_rock_cut_steps`, naturekit rocks) for steps
   in MOUNTAINS/HILLS, seeded per pair.

**Test (a rule contract, not map state):**
- `tests/way_looks_smoke.gd`, fast, over the loaded map:
  1. For each area with ≥ 20 ways over the ground, no single look exceeds 50% unless ≥ 80% of those ways' words name
     it (the "words demand it" exemption).
  2. A climbed kind (`CLIMBED`) never gets a walked look, and the reverse.
  3. Ladder, rope or chain looks only where the words name them, a culture allows them, or the face is sheer.
  4. One pair always gets the same look, whichever end builds it, and the same across two loads (the seed).
- `tools/ways_census.gd` gains `--looks`: a per-area table of looks with the share chosen by words, culture or seed.
  It replaces this study's estimate with real numbers.
- Pure unit tests on `choose()` with synthetic profiles and words. Run the census through tools/godot_slot.sh, and
  `tools/quick_gate.sh ways_on_ground_smoke ways_ends_smoke` before handoff.

Scripts (read-only, scratchpad): ways_count.py, words_count.py, gw_words.py. The estimate uses the bake's floors and
cores, not the client's edge points, and ignores off-land arrows, so treat the shares as ±10%.
