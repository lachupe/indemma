# Land rules, worker B: what stands on the land (2026-10-17)

Branch `height/rules-build` (from `height/step4`), worktree `.claude/worktrees/rules-build`. Worker A has the bake, terrain, cliffs and water. No bake here: data/world is as on step4;
the numbers below are on that data. Test: `tests/rules_build_smoke.gd` (the counts print as `rules_build: ...`). Probe used for the before/after counts: the Opus probe
`~/mume/storage/height-field/diagnosis/houses/houses_probe.gd` (a copy and `rooms_probe.gd`, `ways_probe.gd` live in the session scratchpad only).

## Decisions

1. **One settlement test** (`tools/found_gd/rooms/settlement.gd`): a cell is in a settlement where it is CITY, or two CITY rooms are within 2 cells, or a town/village footprint (icon town or village)
   is within 2 cells. Everything that stands for a building asks it.
2. **R1** `SpaceNesting.holes()`: in the world frame a vacated cell is a house only inside a settlement; else land.
3. **R2** `src/runtime/world/model_footing.gd`, called at the end of `LocalSpaceRoot.configure()`, `configure_side_door()` and the way-head branch: the lowest ground under the model's real bounds
   (5 x 5 samples, `GroundHeight.at_local`). A free-standing house/hut/door/path/gate/tower/town/village is lowered into the slope (at most 3.0, its uphill side goes in); the rest, and
   every cave mouth, rim and anything a hand stood `stands: anchor`, keeps its level and gets a foot of rock (the `night_crag_foot` piece) down to that ground. Models inside a room and
   the heads of ways only get a foot where the air is over 0.5. Ships float as before.
4. **Off water**: a model up to 12 across that has a wet point under it (the classes' water share over half) is moved, in steps of 1 up to 8, to the nearest dry spot (8278's portal over RV.1).
5. **R3** `PortalIcon.build_cabin()`: outside a settlement a house or hut (not hobbit holes, not a hand's model file) is a small rough cabin: timber wall set on the front and sides
   (`hut_wall`, `hut_door`), boulders for the uphill back, a low thatch (`hut_roof`). Extra ways (side doors) get it the same way. No Meshy.
6. **R4** one object per portal: the "two houses" were the vacated masses (R1); the portal itself is one model.
7. **17** open-air instances: a hand's `path:hand:*` space, or a space whose hand `kind` is `path`, is the icon `path` (`LayoutPlacement.describe()`, whatever its rooms would be guessed as),
   drawn by `PortalIcon.build_trail()`: two outcrops forming a cleft with flat stones through it, a `rustic_cairn`, a menhir; scaled down on a small footprint (a spot in a room).
   Hand `path:hand:hidden-valley` (icon door) is now the trail marker too. Caves keep the mouth, buildings the house.
8. **14** `configure_side_door()`: a cave, gate or door at a room's side stands no lower than 0.5 under that room's floor (8604's Zaugurz mouth stood 6 under the ledge, inside the hill).
   The land cut round the door is the bake's / worker A's (see Left).
9. **15** `WallKitRule.rural_kit()`: a country room (FIELD, BRUSH, FOREST, HILLS) whose name is a farm, orchard, pasture, paddock, meadow, croft, vineyard, barnyard, farmyard, sheepfold wears the stone
   walls of Men (mannish), never the elves' or the dwarves' carved kit. The resolve memo's key carries the flag (rooms without a patch share an answer by terrain and region).
10. **9** `MapPresentation.open_indoors_rock()`: a room the map calls INDOORS, open to the sky by the sky rule, within a cell of mountain or hill and of no CITY, has rock for closed sides
    (8551). `MapRoomView.reach_to_ground()`: the courses under a wall's foot are at most ONE (edge dressing never stacks); the rest of a drop is the land's.
11. **19a** `LayoutLand.deck_over()` (`MapWindow.update_bridge()`): the deck fades also over a room that shares the deck's cell well under it (8207 under 8088); `under_bridge()` unchanged.
12. **D4/19c** `MapProps.natural_bridge()` (words of the room, its ground neighbours and its up/down): a bridge whose words say natural bridge/arch/span, or a slab/block forming a bridge,
    is drawn `natural` (`RoomObjectView.build_bridge_natural()` rewritten: rock top and body, uneven, broken edges, thickest at the crown, flaring into the banks, no rails); with grass in
    its words (17898) `natural_turf` keeps the turf crown.
13. **D2** `door_looks` (docs/outdoor-doors.md step 1) is built: `OverlaySchema` `door_looks` (per side, one of growth/rock/ground/fence/wall/stone), read in `MapPresentation.door_look()` from
    either room, and from the room alone where the way leaves its frame. 8107 north (readings.json, mume:4235360): `rock`, a boulder rolled aside in a bank (its words: "a large notch in
    the cliff ... many boulders have been piled there"). NOT done: Goblin-town's icon at that door. 8130 is a room of the Steep Slope MINIATURE (`patch:mume:12274872`), and `outsides`
    (the hand's model at another way in) is read only for portal spaces; the cave-door model `Cave_Door_Lantern_Gate.glb` (what Goblin-town's main entrance is, `EntranceModels` cave_door) is
    ready for it if the user wants the miniature to become a portal.
14. **Stone circle** (review 2): new prop kind `stone_circle` (data/props/rules.json, nine menhirs on a ring), read from "circle of stones" / "stone circle(s)", vetoed by fire/camp/shelter
    words; `standing_stone` no longer takes the circle. 8099 Circle of Stones gets it (golden: props_rooms).
15. **Layout**: review 13, MAPEDIT.32/L16's `house:hand:small-hut-7730` is out of spaces.json and of `tools/place_by_hand/layout_batch.json` (7730 a whole cell north of 7623; note in MAPEDIT.32).
    Review 10, 8469 at (456,-54) in `path:hand:waterfall-path` (next to 8467). Both change the found bake input: **needs the found refresh and a bake** (A / the designated writer).
    Quarry cave: **MAPEDIT.60** (the coordinator's, the user at 8567): `cave:mume:8635837` display portal (tools/place_by_hand/mapedit60_quarry_cave.json); the room leaves the world frame at
    the next bake; the portal is then the cave mouth of the cave rule on the rocky wall, seated by ModelFooting.
16. **Leftovers**: `side_kinds_smoke` script error (typed array assigned from a ternary) fixed; `local_spaces_smoke` (a deck's cell shared with a ledge is by design: `warn_shared_cells`; the
    window check skips rooms whose rectangle is not centred on their MMapper cell); `architecture_smoke` (map_elevation place_read 13, model_footing.gd layer `world`);
    `elevation_frames_smoke` golden accepted in its own commit (Steep Slope rooms no longer raised, the Waterfall Path's 8463/8469).

## Numbers (step4 data, shipped layers unless said)

| | before | after |
|---|---|---|
| vacated masses in the world / outside a settlement (live overlay probe) | 22 / 19 | 2 / 0 |
| portal models floating over 0.5 with nothing under them (probe) | 85 | 0 (65 still float with a foot) |
| portal models on water, up to 12 across (smoke) | 5 (watery cave, Havens, Goblin-town are large and exempt) | 0 |
| house/hut models outside a settlement: plastered village house / rough cabin | 61 / 0 | 0 / 33 (smoke) |
| rural rooms in a carved wall kit | 11 | 0 (402 rural rooms) |
| open-air instance markers (path:hand:*) | 0 (houses, a door) | 3 |
| up/down pairs between neighbouring cells not towards each other | (not counted) | 4 of 1050 (three are a room's own words, "described") |
| bridges whose words say natural, drawn natural | not counted (17898 and a token's "stone" for 8088) | 5 of 5 |
| portals wholly inside the land | 1 | 1 (3 in the shipped-layers smoke: Mines, Vile Tunnel, Underwater Tunnel; caves, not new) |

## Left / next

- **14 (cut face)**: a portal on a side facing rising land needs the LAND cut back to a cliff face round the door: the bake's / terrain's (worker A). The model now stands at the room's floor.
- **12 (8437, 8099)**: the openings are seated with a foot now; 8437's mouth behind its boulder in the north wall and "one mouth, not a block heap" were not looked at (no picture asked for). The cliff side
  that stands up as a fin (12a) is the cliff builders' (A).
- **8 (the ledges' rock out of the eye's path)**: `LEDGE_TALUS` 2.6 -> 1.8 changed nothing (39 -> 38 IN_ROCK, the one is 8487's trail marker); the face ledges' lanes reach 2.6-4.4 off the
  face (`RoomWays.ledge_face_*`, line 1316) and the eye smoke measures 2.5 from the edge at its 5.5 spots, so thinning needs the lanes narrower or fewer, a decision on the figure. Reverted.
  `tests/golden/rooms_eye.json` is stale (99 recorded, 38 now) before any of this: whoever bakes accepts it.
- **6/8 ways**: the data already holds (954 of 1050 neighbouring pairs are `border` ways on the shared side, 93 more by `facing`/`toward` the other room); a direct per-piece
  "both ends on at(), 30 degrees" smoke needs built rooms and was not written.
- **7 (118738, ravine bridge)**, **19b (the river through 8088's cell)**, **18**, **3**, **4**, **5**, **16**: the land and water, worker A's.
- **13**: 7730 as "a small rough hut model" on its whole cell is the room's own build (INDOORS room walls), not a portal; not touched.
- Red in the gate that are the data's, not these rules: `farm_house_smoke` (17898's deck is level with 13812), `mapedit_block_smoke` (a foothill 2 over the river), `side_kinds_smoke` (sea cliff 256),
  `redhorn_pass_smoke`, `world_surface_smoke`, `havens_block_smoke`, `ground_audit_smoke`, `terrain_smoke`, `editor_smoke` (known).
