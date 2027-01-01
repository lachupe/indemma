---
status: current
checked: 2026-12-21
---
# Room kinds catalogue

What each kind of special room is, how the bake recognises it, what it draws, which models exist for it, and what is done,
partial or missing. The user, 2026-11-28: "we need a sort of library of models and setups", checked from two sides, the
models and the existing special room builds, together with the special objects. First written 2026-11-28 by the Cities
Icons session from two read-only research passes (no bake, no pictures): a "done" row means a rule exists and a ticket or
comment says it was accepted, not that it was looked at today.

How to read and keep it:
- Part A is the decision pipeline every row plugs into; part B the table, one row per kind (recogniser with file and
  function, what is drawn, state, example rooms, open tickets); part C the models (per wall-kit family, per architectural
  role, installed-but-unplaced, open requests); part D special objects; part D's last section the entrances; part E gaps
  and drift between recognisers; part F the Fornost ruins as the worked case.
- Name counts: `tools/room_kinds_census.py` (a name match per kind over the current map). Model use counts:
  the generated asset list (`tools/asset_list.py`). Model wishes: `docs/model-requests.md`. Mechanisms: `docs/current/room-rendering.md`.
  Every other catalogue: [assets and models, Catalogues](assets-and-models.md#catalogues).
- When a change adds or retires a rule, a model or a hand key for a kind, update its row in the same branch.

Sources of the builds side: Indemma (bake/*.py, src/shared/map/*.gd, src/runtime/rooms/*.gd, data/overlays/*.json, data/vocab/room_words.json, data/props/*.json, docs/adr/INDEX.md, docs/tasks/backlog/*). Name census: indemma-store/maps/nazgum-faine-2026-11-25-541dc62a.xml (30,035 rooms; tools/room_kinds_census.py). "State" is read from code, comments, ticket text and data files; no bake, Godot or test was run, so "done" means "a rule exists and a ticket or comment says it was accepted", not "looks right in the game today".

Sources of the models side: things records (data/things/{building,module,prop}, 255 files), `data/props/imported_pieces.json` (piece key = file stem, e.g. `p1_tower_intact`), `data/props/meshy_kits/*.json`, `assets/wallkits/*`, `docs/model-requests.md`. "Used" = the piece key or file name occurs in bake/*.py, src/**, data/overlays/*.json, data/props/{rules,registry,bridges,mouth_frames,...}.json or tools/place_by_hand/*.json (not data/things, not imported_pieces/meshy_kits, not docs). It means "a rule or a hand placement names it", not "drawn in N rooms": the measured room counts are in the asset list generated after each release (`tools/asset_list.py piece NAME`, `unused`). Pieces whose kit entry says "installed before 2026-11-19, unplaced; to be triaged" or "Numenorean set, waiting for its kinds (FEAT.178)" are marked UNPLACED below. Source: grep, no bake run. Legend: hand = placed by hand in data/overlays/layout_hand.json or gems_hand.json (one room/icon); rule = a bake/src/props rule.

## A. How a room's kind is decided

- Two deciders exist and they are the main source of drift: the BAKE (python, bake/*.py and tools/*.py, writes data/world/*) and leftovers in the
  GAME (GDScript: MapPresentation, Settlements, RoomFacts, LowWallRun...). ADR 0041 / 0042 say the bake decides every side and every door look; the
  game only states. Rows below say "game" where the decision still lives in src/ (FIX.446 lists such leftovers, still open).
- Word vocabularies are scattered: data/vocab/room_words.json (about 200 named regexes, "owner.NAME" keys read by both sides through WordLists),
  plus module-level regexes in bake/ (frame_land WALL_TOP_WORDS, battlements NAME and YARD, side_bodies WALL_WORDS, side_compose WORD_KINDS,
  story STORY_WORDS, water_verdict DOCK_WORDS ...). The same idea ("wall top", "tower") is therefore recognised with 4 to 5 different regexes
  (see part E, "Drift"). FEAT.274 (words-first look resolver, open) is the ticket that would make it one order.
- Layers, strongest first: hand layers (data/overlays/*_hand.json, layout_hand.json) > readings (data/overlays/readings*.json,
  paid reads, ADR 0008/0047) > rules (words, flags; ADR 0120: MMapper flags are game facts) > land/terrain default.
- Hand keys that name a kind (layout_hand.json `rooms` entry unless noted; counts from the file today):
  `side_kinds` (10 rooms: parapet x10 lines, ruin_wall x3, open_water x3, cliff, low_wall), `boundaries` (63 rooms: none/stone/rock), `door_looks` (6),
  `door_leaves`, `door_sizes`, `masonry` (5), `materials` (8, culture), `house_model` (258 rooms) / `house_inside` / `house_apart` / `house_under` /
  `house_join` (spaces), `way_models` (13: ruined_catacomb_entrance, moria_marble_stair, stair_flight_sandstone), `ways` (ladder/stairs), `climb` (8),
  `suppress` (8: hut, archway, house, windmill), `place` (13, props), `hand` (14 prop/piece lines), `sky` (15), `lamp`, `looks_out` (4),
  `built_floor` (1), `road_style` (5), `vegetation` (9), `ground_cover` (1), `path_course` (2), `culture` (4); spaces: `family`
  (legend 172, house 30, cave 25, stack 24, village 23, patch 17, tower 6, ship 4...), `display` (instance 536 / miniature 56), `model` (171),
  `stairwell_model` (17), `town_gate`, `earthworks`, `ring_course`, `model_ruins`, `footing`. Other files: sides_hand.json (38 course lines: cliff 10, rock 7,
  growth 6, slope 3, rapids 2, chasm, ruin, fence, reeds, hedge, shore), sea_sides_hand.json (42), land_hand.json, rivers_hand.json (21 courses),
  rock_hand.json, frame_sides_hand.json (a space's stated coast: bake/side_pieces/frame_coast.py), play_zones_hand.json (2), landmarks_hand.json (27: settlement 6, river 5, fortress 4, forest 3, ruin 2, range 2, region 2, hill, peak,
  falls), instances_hand.json (16 space rows), gems_hand.json (18 gems), special_places.json (census of 4,690 rooms plus 181 legend homes).
- instance_rules.py vocabularies (what an entrance/place may be): TYPES (35: city, town, village, fort, orc_camp, camp, tent, tower, temple, house,
  elven_home, hut, inn, shop, farm, barn, mill, cellar, cave, cave_system, mine, underground_hall, barrow, lair, nest, ent_house, tree_house, ruin,
  ship, garden, grove, thicket, shaft, water, path, other), KINDS (cave_mouth, lair_mouth, nest_hole, house_door, gate, archway, stair_head, hatch,
  ladder, climb, tunnel, gangway, tent_flap, path, gap, hole, dive), STATES (intact, worn, ruined, abandoned, defiled, burned, flooded, overgrown),
  RECIPES (rock_mouth, knoll_mouth, hole, lair, nest, walled, orc_camp, tent, building, landmark_building, in_wall, barrow, ent_place, talan,
  tree_house, stair, water, track, ship). bake/planes/sites.py writes sites.json (precedence: hand > reading > rule); tests/test_sites.py holds two census reds
  (`no_site`, `lays_nothing`).


## B. The kinds, one row each

Columns: kind | how recognised | what is drawn | state | example rooms | open tickets. Ids are MMapper map ids unless "mume:".

### B.1 Walls, towers, tops

| kind | recognised | drawn | state | examples | open tickets |
|---|---|---|---|---|---|
| Wall top / rampart / wall walk (BAKE side) | bake/side_pieces/frame_land.py `wall_top()`: WALL_TOP_WORDS (rampart, battlement, parapet, wall walk, wall) in the room NAME, minus WALL_BESIDE_WORDS (below, beneath, inside, outside, gate, breach, "wall street"...), hand WALL_TOP_HAND (109493, 109506 = False). Also story.py STORY_WORDS (flets, platforms, towers, battlements, ramparts, wall walk, tree tops) puts the room a storey up | the floor stays in its rectangle, the land past it terraces away (no plateau, MAPEDIT.766, Fable 2026-11-22) | done for the land; the look is partial | 1710 Atop the City Wall, 13238/13239 Ost-in-Edhil ramparts, 5633-5635 Last Bridge fort | FEAT.322 (parked), FIX.446 |
| Parapet side (BAKE sides) | bake/side_pieces/side_kits.py `parapet()` (FIX.441, PARAPET_SINK 0.05): a wall top's closed side gets ONE plain course of the family's wall stone ("kit:<file>:box"), waist-high, standing on the higher floor, gaps left for other rooms' ways; `side_kinds: parapet` by hand (layout_hand.json, 10 lines, MAPEDIT.16 Last Bridge fort 5633-5635) | plain box course, no merlons | partial: low plain course only | same | FEAT.322 |
| Battlement room (wall walk, battlement top; BAKE side) | bake/side_pieces/battlements.py (FEAT.322, 2026-12-01): a frame room whose NAME names battlement(s), rampart(s), parapet(s), crenellations or a wall walk, a storey or more up, open to the sky; a closed side over a lower open room named as the place's inside (YARD: courtyard, yard, bailey, ward, square, inside the walls) is a knee-high kerb (0.5 m plain course), every other closed side a waist-high merlon run (side_kits.run()): ruined Mannish m1123_battlement_mannish_ruined (1.38 m, 0.6 of its depth), ruined Dunedain Numenorean_Battlement_Ruined (raised to 1.3 m), kept low_walls/parapet-elven or parapet-mannish (1.7 m); a face with no kit facts gets Dunedain stone, ruined where the name says so. | merlon run outside, kerb inside, never room high | done, unseen (no bake yet) | 5633, 5634, 5635 (Last Bridge fort), 116945 Crumbling Battlement, 3779, 102606 | FEAT.322 (tower-top kind, corner piers, crown, timber breastwork: next slices) |
| Wall top (GAME side) | tools/found_gd/rooms/map_presentation.gd `wall_top()` (FIX.71): terrain CITY, text names city wall / town wall / battlement(s) / rampart(s) / parapet / wall walk, open (not indoor, not a building), another room under it (`wall_top_under`); `parapet_make()` = elven where culture elven | `LowWallRun` pieces low_walls/parapet-mannish, parapet-elven, `RoomPlinths.terrace_gap()` masonry mass under the walk | done (accepted FIX.71) but still decided at run time | 1703, 1710, 1750 (elven Grey Havens), 3779, 17856 (Fornost) | FIX.446, FEAT.322 says retire into a bake rule bake/side_pieces/battlements.py (does not exist) |
| Earth wall top (Lorien) | map_presentation.gd `earth_wall_top()`: CITY, place region in EARTH_WALL_REGIONS ("lorien"), name wall/walls/bulwark, a storey up | LowWallRun "earth_wall" turf crest with grassy merlons, slab of green earth below | done, one region only | 22024-22027, 22036-22047, 22522-22525 | none |
| Timber watch platform | map_presentation.gd `watch_platform()`: INDOORS, WATCH_WORDS (outlook, lookout, watchtower, watch post), a timber word, none of WATCH_CLOSED (window, crenellations, stone walls, tree, crumbled: a top whose level above fell has no roof on posts), look sky OPEN | `WatchPlatform`: plank floor, roof on four posts, "parapet_timber" rail | done (accepted 2026-10-25) | 98356 Up in the Outlook Post, 9196, 120688 Makeshift Tower | none; FEAT.322 lists 14 timber tops, the rule covers 3 |
| Open tower top / tower top room | no dedicated rule: it falls under "open place" (Settlements.OPEN_PLACE_NAMES: top of, atop, roof, rooftop, platform, battlements, tower-roof...) giving a waist-high wall instead of the room-high town wall; stone tower tops 27, timber 14 (FEAT.322 census) | low wall; no crenellated model, no hatch/ladder piece | partial | 759 Top of the Tower, 1705 Top of Lighthouse, 5632 | FEAT.322 (parked, needs the user's pictures), FEAT.272 |
| Town open place (balcony, terrace, patio, porch, veranda, garden, lookout, deck, promenade) | tools/found_gd/rooms/settlements.gd `open_place()` OPEN_PLACE_NAMES, by room NAME | the side with no way out is a waist-high parapet/low wall (KitFace `low`), never room-high (FIX.530) | done | 4026 On the Balcony, 1833 A Flowering Terrace (census: 65 rooms with balcony/terrace/porch/roof words) | MAPEDIT.616 (tower balcony), MAPEDIT.496 (roof rooms), both unresolved |
| Tower (building, entered) | instance_rules TYPES `tower` (recipe `building`/`landmark_building`), bake/planes/building_fronts.py (tower fronts: TOWER_PICKS by culture, e.g. elven -> ks2_tower_small_elven; the entrance stands at the room's side line facing the room), found.json family `tower` (33), `keep` (14) | model on a levelled plinth with the door toward the room; inside as an instance | partial | 87 Dwarven Guard Tower (gem), 1191 Elostirion, 38004 Durin's Tower | FIX.562 (three elven tower fronts unlaid: 1647, 1732, 1838), FIX.650, FEAT.72, FIX.527 |
| Curtain walls of a gem (castle, town) | bake/sockets/curtain_walls.py `curtain` on a gem row: kit grey-castle or numenorean-ashlar, height, towers by corner, gate, broken runs | straight wall kit runs round the gem footprint, corner towers, gate | done for Old Castle of the Lone-lands and Fornost (new 2026-11-24) | gem.fornost-town, gem.the-old-castle-of-the-lone-lands | FEAT.352 (keep-back of neighbours) |
| City ring (one wall round a town/village/camp) | bake/side_pieces/city_ring.py `towns()`/`plan()`/`lay()` (FIX.535/536): a frame or area with 4+ CITY rooms under the sky, or a palisaded settlement; kind from hand > edge table > words > default (city/dwarven stone, hobbit fence, elven low wall, other palisade); exceptions: pier, quay, harbour, ferry, ship room, stated opening, open_by; a stone ring whose drawn gem names a `curtain` takes that kit's wall and tower at its curtain height when that wall is not the ring's own stone module; a side whose way's door leaf is `palisade_gate` is palisade and takes the ring_gates town model; a gate whose portal piece is `gate` takes the kit's gate; a space with a hand `ring_course` (a list; a course closes or is `open` at the water) lays each stated course in straight runs with its inner face on the course line, thickness outward, towers outside corners and stated towers, in place of the outline (checked against rooms, homes and ways), the wall across a covered way a way cover of the ring's own kit while unknown and its gate/opening with the wall closed above when known, the course naming its gate's face, hinge and opening with one frame (no `gate_towers` pair) and anchoring only to rooms reachable without secret ways, its ground inside and under walls and towers levelled at the town floor with a short bank outside and rock/shell and open-cliff cells kept | stone 6 m modules, or the outer face's kit wall (Fornost inside: pale ashlar scaled evenly so the walk is at `CITY_WALL_HEIGHT` 9 m with its sink and breastwork, towers higher in proportion; outside 4.5 m / 6.5 m), ruin run where words say broken, palisade, towers at turns, gate where a way leaves | done (accepted); the symbols seen from outside (CampOutside, PalisadeRing.stand) are explicitly not the ring's | Bree, Fornost, Grey Havens | FEAT.200, FEAT.304 (gate model), FEAT.633 |
| Town's own side / building wall | Settlements.own_side() `TOWN_SIDE` (FIX.530), KitFace.of() `built`; bake side_kits.lay(): kit wall corner to corner, only opened for a way on the same rectangle | room-high kit wall; ADR 0036: a city's walls are its own layer; ADR 0127: every building walled, every town ringed | done in towns; ADR 0134/0135: on open land never a kit wall (rows of houses, words' course, or open) | Bree, Hobbiton | FIX.663, FIX.206 |
| Roofless building (hut, house, barn, stable, tower, cellar... MMapper INDOORS under the open sky) | settlements.gd `roofless_building()` (FIX.616): terrain INDOORS, SUNDEATH/sky says open, not aloft, name in ROOFLESS_BUILDING_NAMES and not OPEN_PLACE_NAMES / ROOFLESS_OPEN_NAMES (top, under, before, yard, courtyard); `enclosure_name()` pen/corral/stall/sty/kennel (MAPEDIT.1143) | sky open, room-high kit wall on each side with no exit, ruined kit where desolate | done (2026-11-22/27), game side | Private Corral 13235, Animal Pen 13236 (Dunlending village) | none known |
| Ruin / desolation state | bake/surface/desolation.py + data/vocab/desolation_words.json (FEAT.318 step 1): state kept/worn/overgrown/ruined/razed + marks burned/blighted, from readings materials.state, else words | RUINED_KITS (dwarven_ruined, elven_ruined, elven_house_ruined, numenorean_ruined, mannish_ruined) in side_kits.py; ruined_wall/fallen fences (side_fallen.py, FALLEN_SHARE overgrown .34 ruined .67 razed .8); `ruin_wall` side kind by hand (layout_hand, MAPEDIT.613, Old Ruins 102571); House_Ruined.glb on 22 house_model rooms; cover accents "pieces" lying about; a tree the words lay down lies in any room, burned or not (FIX.1779) | partial: steps 1-3 landed; kits exist for 5 cultures | Old Ruins 102571, Ancient Gardens 102570 (low_wall) | FEAT.151 (one RuinBuilder), FEAT.241, FEAT.244, FEAT.276 |

### B.2 Gates, doors, openings, ways

| kind | recognised | drawn | state | examples | open tickets |
|---|---|---|---|---|---|
| Gate / gatehouse / portcullis / barbican | room_words: map_presentation.GATE_NAME, STREET_NAME (gates), FORT_DOOR_WORDS, PALISADE_WORDS; exit-door name; `room_facts.portcullis_on()`; readings_sides GATE_WORDS; side_compose SEED_NAMES gate 3.0 / gateway 3.2 | city: the ring's opening, Tharbad north the gate tower (city_ring, bake/shared/gate_tower.py), palisade gate, field gate (fence_doors.gd), kit `gate`/`gate_open`, dwarven gate in mountain (ADR 0082), portcullis via props layer. In Fornost, exact hand placements in readings.json put the masonry flanks of 3855 below the grate of 17857 and the solid west tower foot under 17858 | done in pieces; many looks | 1122 Harlond East Gate, 146 Before the North Gate of Forlond (106 rooms with gate words) | FEAT.304, FEAT.209, FIX.475, FEAT.108, MAPEDIT.1643 |
| Archway ("whenever named") | ADR 0038; room_facts.ARCH_WORDS / RUIN_ARCH_WORDS / WOOD_ARCH_WORDS; edge `arch`; room_arches.gd | arch in the opening in the place's own stone (elven gate_open, ruined arch where words say ruin), only ever set in a wall: never a single archway (ADR 0427; the user, 2026-12-18: "thats archway with a wall, not without it"), the bake's frame only with course on both sides of the gap (side_frame.frame_stands()), the client's arch only in a kit wall's gap or the room's own wall (room_arches.gd); R2 bake rule `EdgeRules.arch_named()` | done | 2976 Under an Archway, 5756 Before the Stone Arch (13 name hits) | `suppress: archway` on 2 rooms by hand |
| Door families / outdoor door look | ADR 0042 (bake decides): map_presentation.door_family(), door_look() 6-step order, room_words DOOR/WAY words (wall, furniture, cloth, growth, rock, slab, log, bars), hand `door_looks` (inlay, stone, rockdoor) | wall-flush slab, furniture slab, cloth/web, growth gap, boulder, ground burrow (burrow_door.gd), fence gate, fallen log; inlay door (West-gate of Moria) | done; bake side finished 2026-11-09, game still has runtime leftovers | Moria West-gate 14967 | FEAT.114, FEAT.108, FIX.632 (doors with no baked leaf in Hobbiton, Bree), FIX.446 |
| Secret door | ADR 0039 (concealed-looking, secret and hidden are one thing), ADR 0145 (an openly described secret gate shows before found); Discovery mode (DiscoveryPolicy), HIDDEN doorflag | no gap/leaf/label until found; then leaf + label from the map's name | done | cave shell secrets (cave_secret_faces.gd), Dunlending gem gate | FIX.409, FIX.492, FIX.663, FIX.670, FIX.604 |
| Stairs / flight of steps | room_words ground_ways LOOK_CUT_WORDS, data/props/ways.json kinds (rope_ladder, ladder, rope, winding, stairs, trapdoor, tree, climb, slope, hole), hand `ways`, `way_models`, `climb` | ADR 0098: a way up between rooms not stacked is one narrow stair in the lower room; stairwell_model on 17 spaces; way_models ruined_catacomb_entrance, moria_marble_stair, stair_flight_sandstone | partial: decals replaced for some; FEAT.272 not finished | 86 Marble Staircase, 730 A Steep Staircase (216 name hits) | FEAT.272 (open), FIX.524 (black upright squares), FIX.642 |
| Spiral stair room | tools/found_gd/ways/spiral_stair.gd `matches()`: name has "stair", words say spiral/winding, one way up, one way down, at most one way along; APPLIED_NAMES restricts it to the Endless Stair | quarter-turn wedge steps round a newel, rock in the corner, rotates a quarter per storey (SpiralStairSteps) | done for ~4 rooms (Endless Stair 38933...); widening held back | 38933 The Endless Stair | none (round-3 decision; widening not scheduled) |
| Ladder / hatch / trapdoor / well / hole / pit as a way | ways.json + FEAT.272 list (hole, hatch, cellar, ladder, rope, ramp, cut steps, tree, well); stone_ring.gd (head of a way down into a natural place: ring of stones, FIX.518); shaft_liner.gd (rock of a shaft between levels) | stone ring + dark hole; hatch; ladder; instance stair_head/hatch recipes | partial | 646 A Pit under a Boulder, 480 Small Sinkhole (344 rooms with well/shaft/pit/hole words, of which 81 INDOORS) | FEAT.272, FIX.465 (fixed objects drawn twice), FIX.675 |
| Cellar / basement | instance_rules TYPES `cellar` -> recipe `stair`; layout name words (cellar, basement, undercroft, storeroom); houses `house_under` hand flag (7 spaces) | stair head / hatch / well-head prop outside; the cellar rooms an instance | partial: recipe text only; no per-kind model | 826 Old Cellar, 987 Basement (117 name hits) | FEAT.272 |
| Ladder-up into tree / flet / talan / tree house | story.py STORY_WORDS, room_facts.ALOFT_NAME / `stands_aloft`, found_family PERCH_WORDS, recipes `talan`, `tree_house` | tree model + platform + rope ladder; rooms aloft keep the tree's canopy | partial | Caras Galadhon, Lothlorien flets (180 name hits mostly "Branch" in trails) | FEAT.170, FEAT.250 (Ents), data/props/registry.json: flet "none" (no builder) |

### B.3 Water-bound structures

| kind | recognised | drawn | state | examples | open tickets |
|---|---|---|---|---|---|
| Bridge (deck over something) | data/props/bridges.json (FEAT.124): 144 rooms, 67 `not_decks`; kinds plank, log_deck, fallen_trunk, rope_suspension, tree_rope, web, stone_arch, stone_multi_arch, stone_bare, elven_ornate, covered, metal, natural_rock, drawbridge, ruined_stone, viaduct, cavern_walkway, embankment; roles span/junction/platform/spur/stub; `prop_looks.BANKS_LOOK`/`NATURAL_BRIDGE` | bridge prop (ObjectBridges), bridge_model.gd (a model per room), rope_bridge_model.gd (Meshy rope), BridgeArch bending to the baked rise, BridgeAbutment; bake: deck_plates/deck_ends/bridges_under/canyon_gorge, FIX.271 | partial: per bridges.json `covered`: yes 7 kinds, partly 9, no 4 (fallen trunk, web, multi-arch, ruined stone drawn whole/tidy) | 184 Old Sturdy Bridge, 238 Iron Bridge, 15265 Bridge in the Pass (138 name hits) | FEAT.124, FEAT.164, FEAT.208, FEAT.282, FEAT.120/255 (causeway), FIX.338, FIX.378 |
| Room under a bridge | ADR 0108; bake/water/bridges_under.py: water where rooms of water lie beside the deck, else a cut where the words name one (BRIDGE_CUT_WORDS gorge/ravine/crevice/dip); canyon_gorge.py | drawn under the deck at the river's level with water through | done (FIX.271) | 764 Under a Bridge, 765 Beneath the Wooden Bridge | none known |
| Pier / dock / jetty / landing / quay / wharf | the client's MapPresentation.waterfront_deck(), shipped as `deck_fronts` and read by water_verdict.is_deck_room() (FIX.807); layout `waterfront` (kind pier, jetty, dock, landing, vessel, quay); MapPresentation `DECK_FRONTS`, `waterfront_deck()`, `wharf()`, `quay_sides()`, `inside_landing()` (FIX.73) | plank deck over water on pilings; timber wharf where "planks"; quay stone edge; landing inside under rock; dock root on a wandering face (dock_root.py) | done in the main; many defects | 709 On a Dock, 1618 Fishing Pier, 114593 Hobbiton pier (73 name hits) | FIX.388, FIX.481, FIX.564, FIX.596, FEAT.175 |
| Ship / ferry / boat | `waterfront` kind vessel; water_bake VESSEL_WORDS; instance TYPES `ship`, recipe `ship`; found family `ship` (4) | ship_model.gd: White Ship (three-master, elven) or fishing boat; ship moored with gangway | partial (two models) | 1708 Upon the White Ship, 1711 Aboard the Ferry | FEAT.157, FEAT.175 |
| Dike / ditch / moat / trench | side_compose WORD_KINDS `ditch` (ditch, dyke, dike), side_hand MOUND_KINDS bank/ditch/gully; frame_land `lay_bridge_dikes`, `decks_over_dikes`; "Under the Dike 4957" mouth (mouth_land crawl kinds) | green mound (bank_mesh) only where the words or a hand line name one or floors step >= BANK_STEP; FIX.546 | partial: a mound, no moat water or earthwork model | 968 A Narrow Ditch (45 name hits; Rampart Road 1608-1610 are streets) | registry: ditch/trench "none" |
| Waterfall / falls / cascade | water_joins FALL_NAMES; falls.py (client's `death_kind` fall cells); water_falls.py; sea cliffs `sea_cliffs.py` (low sea cliff) ; ADR 0099 (place behind a waterfall seen only from inside) | falls as top-and-foot pair, curtain, pool let down (fall_beds) | partial | 259 In the Waterfall, 2093 A Waterfall (84 name hits) | FEAT.227, FEAT.206, FIX.121, FIX.418 |
| Ford / crossing / shallows | terrain SHALLOW, water_bake STREAM_WORDS/wade.py | wade, shallow water | done as terrain; no kind of its own | 158 Stream Crossing (101 hits) | none |
| Dam / weir / lock / watermill | none: registry `dam` = "none" (small_building) | nothing (a hand can `remove: baked:watermill@west#0`) | missing | 2652 A Cultivated Dam, 6367 A Natural Weir (16 hits) | none |

### B.4 Buildings and settlements

| kind | recognised | drawn | state | examples | open tickets |
|---|---|---|---|---|---|
| Free-standing house (open world) | ADRs 0062, 0085, 0134, 0146: hand `house_model` (258 rooms, 115 spaces: Village_Timber 32, House_Ruined 22, Timbered_House 21, Small_Cabin 21, Hobbit_Stone_Cottage 19, Small_Shed 17, Tower_Small_Mannish 13, Hobbit_Thatched_Cottage 12); found.json family `house` (365); bake/land/house_solve.py, house_pads.py (FIX.668 pad = the land levelled in its own surface), town_houses.py (ADR 0128 no small cottages in cities), side_houses.py (rows of houses as a settlement side) | outside model on a levelled socket; inside as instance or miniature; working door leaves (house_door.gd, ADR 0079, FEAT.324) | partial: mid-flight; user rejected the pad on 2026-11-28 ("acceptance: broken") | 707/709 first houses; space:a-musty-old-room (6165) | FEAT.271, FIX.668 (stage fixing, acceptance broken), FIX.561, FIX.653, FIX.652, FEAT.116, FEAT.324 |
| Legend home | LayoutPlacement.legend_house/door_only (game); special_places.json `legend_homes` (181); family `legend` (172 spaces); LegendHouse; legend_home_way.gd | ordinary town house in the free cell across the side, door or open doorway; in a town with a `towns` look its solo stored plot house, its hidden door open once known; a legend garden there (fact `house.legend_garden`, one layout record read by bake and game) takes no plot and stays kit walls and gate under the open sky inside and out with no lid, its walls on the closed-side line; elsewhere its roofed kit house | partial: stored plot house in such a town, kit house elsewhere | Sari's House 108507 (Fornost), Derek's Alcove 116491 (Rivendell) | FIX.528 (giant cell house, open) |
| Hut / cabin / cottage / shack | name words (house/hut/cottage/cabin/shack/lodge 331 hits, 218 INDOORS); settlements `dunland_hut`, `hut_model`; recipes `building`; tents recipe `tent`, `orc_camp` | models: Dunland round house, hide tent, orc camp; kit walls inside | partial | 126 Inside a Hunter's Cabin | FEAT.276, FEAT.243 |
| Smial / hobbit hole | smial.HOLE_WORDS/HOME_WORDS (round doors alone make no hole of a place a room name calls an inn: smial.INN_WORDS/ROUND_WORDS); Settlements.is_smial, EdgeWays.house_stands; data/props/hobbit_holes.json; Region Shire only (ADR 0126) | turf hill over kit walls + model (smial.gd, smial_model.gd), front kept when entered | done | Bag End, Hobbiton | none |
| Barn / stable / shed / pen / corral | ROOFLESS_BUILDING_NAMES, ENCLOSURE_NAMES (MAPEDIT.1143) | roofless walls or fenced pen; model in open world (Small_Shed) | partial | 760 The Stables, 856 Inside the Barn (157 hits) | FEAT.172 (L-shaped stable yard) |
| Mill / windmill / smithy / forge | no rule of its own: instance TYPES mill -> recipe `building`; hand `suppress: windmill` x2; gem.run-down-mill (one) | stock building model | partial | 2334 Outside the Old Windmill, gem.run-down-mill | MAPEDIT.1110 (tower drawn where a mill is meant) |
| Inn / tavern / shop / market | MMapper flags SHOP; names (142 hits); guild words map_presentation.GUILD_* ; town kit frontage (TownKit) | town front, indoor props by flag set | partial | 12 Cobblers Market | none |
| Temple / chapel / shrine / altar | name words (52 hits); instance TYPES temple; ADR 0134 temples get models; black altar gems (5, `object_model` floor sockets) | model on socket; altar as object model | partial: only the "ancient black altar" is modelled | 1596 Temple to the Valar, Dark Chapel | FEAT.178 |
| Courtyard / yard / garden / orchard | found_family PATCH_WORDS (garden, orchard, yard, courtyard, allotment); layout GARDEN_WORDS; `ROOFLESS_OPEN_NAMES` yard/courtyard keep it open; `side_kinds low_wall` by hand (MAPEDIT.614 Ancient Gardens) | patch space (found `patch` 167); low garden wall; no courtyard model | partial | 1358 An Open Courtyard, 1686 Back Yard (69 hits) | FIX.561 (flat plate in a mansion's yards) |
| Palisade / stockade / fence / camp | side_bodies WALL_WORDS palisade; Settlements.palisaded_space; city_ring kind palisade; gem composed kits ("orc-camp", "dunlending-village", bake/sockets/gem_layout.py) | palisade ring (palisade_ring.gd), gates + gate towers (fence_doors.gd), kit pieces inside | done for two kits | 12998 In Front of a Palisade, Blackened Outpost 111503 | FEAT.243, FIX.604 |
| Ent / Entwash places, groves | recipe `ent_place`; instance TYPES ent_house, grove | green bay, huge trees framing the way | missing models (FEAT.250 open) | Wellinghall | FEAT.250 |
| Lighthouse / beacon | none: NOT_TOWER_WORDS only keeps lighthouse out of the tower rule; Elven_Lighthouse is an entrance fallback model | fallback model | partial | 1648, 1705 (6 hits) | none |

### B.5 Underground, caves, mouths, hazards

| kind | recognised | drawn | state | examples | open tickets |
|---|---|---|---|---|---|
| Cave mouth / cave entrance | bake/mouth_*.py: mouth kinds rock_face, outcrop, hump, fissure, bank, hole (MOUTHS); seats tried nearest first, graded (ADR 0132); mouth_frames.py DWARF_WORDS/CARVED_WORDS; room_words cave_mouth.*; ADR 0043 cliff/hill/under-rock facing the exit, funnel only hand-picked; ADR 0100 fixed seating ladder; 0101 modest; 0136 a room named as a cave is cave rock | raised rock face / knoll with the opening cut in it; stone ring only for a way down on flat ground | done (accepted) with open seats | Last Bridge, Under the Dike 4957 | FEAT.224, FEAT.226, FIX.636 |
| Cave / cavern / tunnel room | MMapper terrain CAVERN/TUNNEL (791 + 1111 rooms); bake/cave_shell/ (one rock shell, FEAT.212); instance TYPES cave, cave_system, mine, underground_hall | cave shell: chambers and passages on a wandering outline; waves in data/cave_shell_waves.json; hints become shape (ADR 0083, no archway objects) | partial: pilot, dormant until user accepts; ABR caves joined 0095 | Moria halls, goblin caves (35 rooms region goblin_caves) | FEAT.212 (open), FEAT.214, FEAT.176, FEAT.387 (parked), FEAT.302 |
| Mine / dwarven hall | way_openings.MINE_WORDS, mouth_frames DWARF_WORDS, ADR 0087 (Blue Mountains mines stay separate) / 0104 (one dressing per complex), FEAT.285 | dwarven kit; grand vs common floors (ADR 0074) | partial; Blue Mountains parked | 545 Abandoned Dwarven Mine | FEAT.285 (parked), FEAT.302 |
| Vast cavern / hall (special place class) | tools/special_places.py classes atmosphere, height, landmark, smob, vast, walls (thresholds 4,2,3,2,3,3); room_ceiling LARGE_WORDS | none of its own: ceiling raised, formations scaled (ADR 0091) | census only (FEAT.29 parked) | Great Hall of the Trolls 37345 (score 23.3) | FEAT.29 |
| Barrow / tomb / crypt / grave | found_family CAVE_WORDS; instance TYPES barrow, recipe `barrow`; hill_door.gd (earthen doorway in Hill_Bank_Grassy_Body); stairwell_model Ruined_Catacomb_Entrance (16 spaces) | grassy mound with a stone door; catacomb entrance model for ways down | partial | 662 The Bottom of a Dwarven Tomb, 798 Burial Chamber (181 hits) | none |
| Lair / den / nest / burrow / web | instance TYPES lair, nest; VARIANTS spider/wolf/bear..., recipes `lair`, `nest`; found `den` (15); stone_ring; registry burrow/den/pit "none" | hole or knob, webs in thicket, nest model (Hornet_Nest_Massive on 1 space) | partial | 1127 A Rat's Nest, 8173 An Eagle's Eyrie (75 hits) | FEAT.167 (litter) |
| Dungeon / prison / cell | name words only (43 hits) | cave/stone kit by terrain | no kind of its own | 4007 In a Prison Cell | none |
| Death trap | ADR 0013 -> 0081 -> 0142: fall death traps (flag + fall words) are NOT drawn: a cleft in the land and a skull post at the lip; no red/city texture/road; falls.py `walk_kind` (client SpaceRulesMap.death_kind: fall/fire/water/other) | skull post, cleft | done | Canyon Trail 6573 | FIX.623 (post buried), FIX.633 |
| Chasm / shaft of Unqalome (icy) | ice_coat.gd, shaft_liner.gd (a shaft seen down to its levels); layout_hand `lamp` x3 | spiral trail round a void on storeys -1, -5, -9, ice everywhere | partial | 60221 Unqalome | FIX.639 |
| Lava pool / fire | room_words lava_pool.NAMES; lava_pool.gd (red sheet + light) | red water sheet with light | done | 96690 Pool of Lava (11 hits) | none |
| Maze / lost | tools/found_gd/rooms/maze_rule.gd (same-name rooms with exits out of order), room_reading MAZE_WORDS | ground reading only (no maze piece) | partial | 112001 Tangled Maze | none |
| Gorge / canyon / ravine | bake/canyon_*.py, planes_faces CANYON_WORDS, abrupt_face.py (ADR 0054, 0102) | one gorge body, walls to the rim, dress of thorns/scree (canyon_dress) | partial (FEAT.227) | 2165 A Gorge (342 chasm-ish hits) | FEAT.227 |
| Cliff / ledge / sea cliff | words.py SHEER / CLIFF_WORDS; cliff_face; side_kinds `cliff`; sea_cliffs.py (FIX.597) | face of faceted rock, scree foot; sea cliff face to the water | done | 255 Bend in the Cliff Path | FIX.533 |
| Standing stone / cairn / statue / obelisk / circle | room_words prop words; FEAT.328 (done): landmark props keep size on the distance dial | prop (one, counted, readable far off) | partial: prop, no ring/circle setup | 456, 588, 1807 standing stones (census: 20 name hits for statue/monument/obelisk/circle) | FEAT.328 done; registry `mound`, `stake`, `pole` = "none" |

### B.6 Special places and models (see part D)

| kind | recognised | drawn | state | examples | open tickets |
|---|---|---|---|---|---|
| Gem: room_model | gems_hand.json `gem: room_model`, socket land/floor, rooms ON/ATOP/UNDER/AWAY/INSIDE | whole-place model; the room stands on marked spots (GemStand) | done for the crown (1 gem) | gem.weathertop-crown (4951) | FIX.629 (white boxes near Weathertop) |
| Gem: instance_front | `gem: instance_front`, `space` link | a model of the whole place outside, inside as instance; sides owned by the gem (ADR 0105) | done for 11 gems | Dunlending village 12998, Blackened Outpost 111503/111659/112378, Goblin-town (Wolf's Gate), Fornost 3373, Old Castle 5049, Troll Caves 119109 | FEAT.349, FEAT.352, FIX.604, MAPEDIT.1110/1112/1113/1116/1118/1129 |
| Gem: object_model | floor socket in an instance | a special thing in a normal room | done (black altars x5, tower stairs x2 `is_way: up`) | 101448 etc. altars; 10551803 Mirkwood tower stair | none |
| Gem: surround / miniature / mural | GEM_KINDS in hand_layers.py | nothing in the hand file today | missing (only schema) | none | FEAT.287 step 4 |


## C. Models: wall kits, architecture pieces, open requests

### C.1 Wall kits (assets/wallkits/<family>/*.glb)

Columns: W wall, H half wall, C corner, D door-leaf, G gate, P pillar (foot+shaft+head), Cr course/detail panel. x = present, - = absent.
`tools/found_gd/rooms/wall_kit_rule.gd` picks the family (CULTURE_KITS, ruined map line 296: dwarven->dwarven_ruined, elven->elven_ruined,
numenorean->numenorean_ruined, mannish->mannish_ruined; ROOFED_KITS picks elven_house / plain stone).

| family | W | H | C | D | G | P | Cr | other pieces |
|---|---|---|---|---|---|---|---|---|
| numenorean | x | x | x | x | x | x | wall-weathered | wall-pilaster, wall-arch-blind |
| mannish | x | x | x | x | x | x | wall-course, half-course | gate-leaf-iron, wall-buttress |
| elven | x | x | x | x | x | x | wall-course, half-course | gate-open; gate-wide in `assets/house_parts/elven` (halls cut in rock; `elven_house` takes it too) |
| dwarven | x | x | x | x (+iron leaf) | x | x | wall-course, half-course, wall-band | corner-broken, gate-ruined, wall-ruined, wall-ruined-b, wall-half-column, wall-niche (fullest kit, 19 glb) |
| dwarven_defiled | x | x | - | - | x | x | - | wall-chains, wall-frieze, wall-niche |
| orcish | x | x | - | x | x | x | wall-course, half-course | wall-eye, wall-shored |
| timber | x | x | - | gate-leaf | x | post-foot/shaft/head | wall-course, half-course | wall-braced |
| rough | x | x | - | - | x | - | wall-course | wall-variant |
| hewn | x | x | - | - | - | - | wall-band | |
| troll | x | x | - | - | x | - | - | wall-gouged, wall-sockets |
| elven_ruined | x | half-ruined | corner (broken) | - | gate (cracked arch) | pillar-stump | - | wall-b |
| elven_house | x | x | elven/corner | - | - | - | - | wall-plain (roofed houses), windows by `front` |
| elven_house_ruined | wall-ruined | - | - | - | - | - | - | wall-window-empty |
| low_walls | - | - | - | - | - | - | - | balustrade-run (Rivendell, Grey Havens), parapet-elven, parapet-mannish (parapets); earth-wall-crest and low-wall-elven are no longer drawn (house_parts/earth_walls/bank-crest and house_parts/rivendell/garden-wall stand for them) |
| eaves | - | - | - | - | - | - | - | eaves-hide, -shingle, -slate, -thatch, -turf (roof edges) |

Ruined walls outside wallkits: `numenorean_ruined` and `mannish_ruined` kits take props-pack pieces (Ruin_Wall_Numenorean_Run, Ruin_Wall_Mannish_*,
meshy-desolation-models), with the intact kit's gate/corner/half/pillars; there is no `numenorean_ruined` directory.

Missing against the fullest kit (dwarven, 19), by family:
- numenorean: no ruined set in the family dir (wall-ruined, corner-broken, gate-ruined, pillar-stump, wall-ruined-b: dwarven and elven have them),
  no wall-course/wall-band (it has weathered/pilaster/blind arch instead), no wall-niche, no gate-open, no iron door leaf.
- mannish: no ruined set in the dir (uses Ruin_Wall_Mannish_Run/Breach/Corner from the props pack), no niche.
- orcish/timber/rough/troll/hewn: no corner (rooms close with a post or with the neighbour); rough, hewn, troll have no door-leaf or pillar.
- NO family has: tower piece, battlement/merlon course, breach/gap wall, stair, balcony, drawbridge. Those exist only as whole props/buildings
  (C.2), outside the kit system.
- The numenorean piece count (11) is the thinnest "culture" kit that is also the Fornost kit; its ruined look is one props-pack run piece.

### C.2 Architecture models by role

id | status | used by | note. "UNPLACED" = recorded as installed, placed by nothing (kit file says so or no hit found).

#### Towers
- `building:numenorean-tower-intact` (p1_tower_intact) | installed | rule: bake/sockets/curtain_walls.py (numenorean-ashlar kit "tower"), bake/planes/building_fronts.py | round, 6 m x 14 m, crenellated top, small door.
- `building:tower-small-numenorean` (ks2_tower_small_numenorean) | installed | bake/planes/building_fronts.py, tools/house_waves.py | whole small tower 8 x 8.4 m, round-arched door, corbelled crenellated top.
- `building:tower-small-mannish` / `tower-small-elven` | installed | building_fronts.py, layout_hand | siblings.
- numenorean ruined tower shell (`mapedit_models_numenorean_tower_ruined_shell`, thing `building:numenorean-tower-ruined-shell` still "briefed") | installed as piece, 7.8 x 11 m, three storeys open, breach at foot | rule: building_fronts.py ("dunedain" ruined) | thing record is stale (status briefed, no model listed).
- `building:fornost-citadel` | installed | curtain_walls.py, gems_hand, murals.json, rules.json | SQUARE keep-tower, 16 x 18 m, broken crown, in a ring wall with an empty gateway.
- `building:roofless-watchtower` | installed | layout_hand, rules.json, building_fronts.py | 1 piece, small, Mannish.
- `building:stone-watchtower`, `overgrown-watchtower` | installed | layout_hand (hand only) | Mannish.
- `building:stonewatch-tower`, `amon-sul-tower-stump`, `amon-sul-tower-stump-tall` (stump-tall: rules.json) | installed | stonewatch + stump UNPLACED.
- `building:town-wall-corner-tower` | installed | curtain_walls.py, rules.json | grey Mannish town-wall kit tower.
- `building:dwarven-guard-tower` | installed | layout_hand, gems_hand; `dwarven-guard-tower-arched` modelled, not a record.
- `building:orc-corner-guard-tower-stairs` | installed | gems_hand. `building:tower-mill-rundown` (m1123 piece) | gems_hand row (Meshy).

#### Gatehouses, gates, arches
- `module:numenorean-gate-arch` (p1_gate_arch, 7.4 x 6.5 m, 4x5 m gateway) | installed | curtain_walls.py (numenorean-ashlar "gate"), building_fronts.py.
- `module:numenorean-arch-open` (m1119_numenorean_arch_open, 5.1 x 5.5 m, free-standing, no wall) | installed | UNPLACED ("waiting for its kinds, FEAT.178").
- `module:numenorean-wall-door` (p1_wall_door) | installed | UNPLACED.
- `building:old-castle-gatehouse` (square towers, open passage, portcullis stuck halfway, 14 x 14 x 10.4 m) | installed | curtain_walls.py ("grey castle" kit gate).
- `building:numenorean-gatehouse` | briefed, never made; the request row says "covered by installed pieces" (gate arch + towers).
- `module:numenorean-gate-arch-ruined` | briefed, "covered by installed pieces (duplicate check)".
- `module:stone-arch-mannish` / `stone-arch-elven` | installed | building_fronts.py.
- `building:timber-gatehouse`, `gatehouse-door` (entrance) | installed | UNPLACED. `module:palisade-gate-tower`, `dunland-palisade-gate`, `dunland-bronze-gate` | installed | settlements.gd / rules.
- `prop:stone-archway` (entrance_stone_archway), `grown-arch-*`, `root-arch` | installed | archway UNPLACED; grown/root arches hand/rule.
- `module:farm-gate-drystone`, `farm-court-wall-gate`, `gate-frame-timber` (rule+hand), `prop:field-gate-leaf` (rule) | farm gates: first two UNPLACED.
- door leaves `prop:door-leaf-studded-gate` (curtain_walls.py leaf), `door-leaf-stone-slab` (mouth_frames.py), `door-leaf-planks`, `door-leaf-iron-grate` UNPLACED.

#### Battlements, parapets, wall tops (the kit has none; whole props only)
- `m1123_battlement_crown_numenorean` (4.0 m straight crown, half merlon each end + one whole, pale grey ashlar, 2.03 m) | installed 2026-11-23 | UNPLACED: "slot (bake/side_pieces/battlements.py, side_kits.parapet()) is not built". No things record. THIS IS AN INTACT MERLON COURSE.
- `m1123_battlement_corner_numenorean` (1.2 m corner pier, 2.5 m, one merlon) | installed | UNPLACED, same slot.
- `m1123_battlement_mannish_ruined` (4 m, merlons fallen) | installed | UNPLACED. `m1123_breastwork_timber_stakes` | installed | UNPLACED.
- `mapedit_models_numenorean_battlement_ruined` (4 m, 0.92 m, half merlons fallen; thing `module:numenorean-battlement-ruined` "modelled") | installed as piece | UNPLACED.
- `prop:crenellated-mossy-wall` (single_wall_crenellated_mossy) | installed | rules.json (a wall, not a course).
- low_walls parapet-elven / parapet-mannish (wallkits) | in kit dir; parapet-elven used by the parapet rule, parapet-mannish by none (the house kit's old_stone battlement stands for it).

#### Houses incl. ruined / roofless
- `building:mannish-house-ruined` (p1_house_ruined, 7 x 6 x 7 m, collapsed upper floor, chimney) | installed | building_fronts.py, layout_hand, tools/house_models.py.
- `building:house-burned-shell-dunlending` | installed | building_fronts.py. `building:barn-collapsed-timber` | installed | UNPLACED.
- `building:fornost-barracks-roofless` (9.9 x 7.4 x 4 m hall, pale ashlar) | installed | curtain_walls.py, gems_hand.
- `building:ruined-village-mannish`, `mapedits_ruined_village_mannish` | installed | layout_hand. `ruined_village_street_mannish` (16 m street) | piece only.
- `building:dunedain-mansion-worn` (`mapedit_models_dunedain_mansion_worn`, 16 m, 2 storeys, pillared porch) | piece, no installed record | UNPLACED.
- intact houses (all Mannish/hobbit/Dunlending, town_houses.py / side_houses.py / house_models.py / layout_hand): timbered-house, tudor-cottage, medieval-cottage, cozy-cottage, village-house-timber-mannish, village-house-thatched-long (rules, tools only), town-house-bree-row, dunland-* (round-house, longhouse, chiefs-hall, cattle-byre, granary-raised), hobbit-* (9, hobbit_holes.json), farmstead-mannish, stables-wooden-hamlet.
- UNPLACED: gabled-timber-house, medieval-residential-house, moss-cottage (hand only in a mapedit), `village-palisaded-woodmen`, `gamma-house-way-station`, `trail-in-the-camp-gem`.
- No pale-stone (Numenorean) small house exists, ruined or intact (`building:town-house-arnor-stone` is only requested).

#### Castles, forts, citadels
- `building:old-castle-lone-lands-gem` (59.9 x 94.8 x 27.9 m, cut down to curtain remains) | installed | gems_hand. `castle-keep-grey` (29 x 38 x 20 m slate keep) | curtain_walls.py, gems_hand. `castle-wall-stair-grey` | curtain_walls.py. `castle-ruined-broken-road` | gems_hand, layout_hand.
- `building:minhiriath-castle-whole` | layout_hand. `building:fornost-citadel`, `fornost-square-well` | curtain_walls.py, gems_hand. `fornost_town` (walled town, 4 round corner towers; meshy-fornost-1123) | gems_hand row. `building:fornost-tile` | not-needed (rejected whole-model).
- `mapedit_models_numenorean_fort_ruined` (18 m fort, one round corner tower, south gatehouse; thing `building:numenorean-fort-ruined` "modelled") | rules.json.
- `building:weather-hills-pass-fortress`: "covered by an installed piece" (the ruined fort). `building:orc-war-camp-gem`, `goblin-town-wolfs-gate-gem`, `troll-caves-gem` | gems_hand.

#### Bridges and decks
- Placeholders/briefed only (13 `prop:bridge-*`: cavern-walkway, elven-ornate, fallen-trunk, ruined-stone, stone-arch, stone-bare, stone-multi-arch, web = placeholder; covered, drawbridge, log-deck, metal, natural-rock, plank, rope-suspension, tree-rope = briefed). Procedural bridges draw today.
- Real models: `building:last-bridge-three-arches` + `durins-bridge` (bridges.json), `prop:dwarven-causeway-span/corner` (bridges.json, bridge_model.gd), `weathered-wooden-box` = rope bridges Long/Mossy (bridges.json, rope_bridge_model.gd), `prop:wooden-pier` (rules.json). UNPLACED: `building:aqueduct-bridge-three-arch`, `hollow-oak-trunk-fallen-span`, `prop:landing-slab-water`, `ford-stepping-stones` (rejected).
- `prop:bridge-drawbridge` | briefed (Old Castle 3986), nothing made.

#### Stairs, balconies, wells
- `module:numenorean-stair-flight` (m1119) | UNPLACED. `castle-wall-stair-grey` | curtain_walls.py. `prop:trail-step-module`, `rough-bank-step-stone` (unplaced) | side steps. `prop:leaning-ladder`, `wooden-trapdoor-hatch` (unplaced).
- Balcony: nothing installed (`module:tower-balcony-stone-mannish` requested P3, Fornost 4026).
- Wells: `building:fornost-square-well` (square of flagstones + well under timber frame, 8x8 m) | curtain_walls.py, gems_hand. Fountains `fountain-grey-stone-town`, `fountain-white-carved` UNPLACED. No stand-alone well prop.

#### Ruins, rubble, columns, cave mouths
- Ruin walls: `ruin-wall-mannish-run` (wall_kit_rule.gd, curtain_walls.py, side_draw.gd), `ruin-wall-numenorean-run` (numenorean_ruined kit, curtain_walls.py), `ruin-wall-mannish-breach` (side_draw.gd), `ruin-doorway-mannish` (room_arches.gd), `ruin-wall-mannish-corner` UNPLACED, `ruin-wall-run-mannish` (urgent; city_ring.py), `numenorean-wall-ruined-run` piece (curtain_walls.py), `dry-stone-field-wall-broken` / `post-rail-fence-fallen` (side_draw.gd).
- Rubble: `prop:rubble-heap-dressed`, `charred-beams-heap`, `timber-debris-heap`, `amon-sul-fallen-blocks` (rules), `column-stump-ruin`: first/second/third/fifth UNPLACED.
- Columns: `prop:numenorean-column-intact` (5 m) UNPLACED ("waiting FEAT.178"); `numenorean-column-broken` briefed only; `numenorean-paving-slab` UNPLACED; `amon-sul-flagstones` palette.gd.
- Amon Sul set (rules.json): tower-stump-tall, arch-fragment, ring-wall, fallen-blocks, rune-stone. UNPLACED: cairn-burnt, ring-segment-low, flagstones (palette only), tower-stump.
- Cave mouths (mouth_frames.json, cave_mouth.gd = in use): cave-mouth-overhang-rock, rock-shoulder, rockface-cleft-mouth, rockface-doorway-dwarven/hewn, dwarven-tunnel-portal, natural-rock-arch, cave-door-iron/rockslab; `cave-door` (entrance, lantern) UNPLACED; `hill-entrance-timber-stone` (rule+hand), `hill-bank-grassy-body` (hill_door.gd), `ruined-catacomb-entrance` (hand), `stone-circle-tomb-entrance` (readings.json).
- Rejected: bank-cut-face-strip, bank-notched-lip, ford-stepping-stones.

#### Dwarven halls furnishing (FEAT.285, the Blue Mountains)
- Catalogues `data/props/meshy_kits/bm-crafts-1130.json` (`bmc_*`, 10 work pieces) and `bm-halls-1130.json` (`bmh_*`, 32 pieces); things `prop:bm-*`.
- Drawn in any room dwarves built (the `dwarven` look of rules.json): column (square pillar), lamp (pedestal lamp), anvil, altar, workbench, banner (mountain banner), bread_shelf, cloth_bolts, weapon_rack (axe rack), cart (iron-bar cart), hearth (great fireplace), well, clock (standing clock), torch (iron bracket), jewel_case (gem shelf).
- Every inn (registry flag set `mob:RENT`): `ale_barrels`.
- Named looks and new kinds, by hand lines in data/overlays/readings.json (Blue Mountains rooms): throne obsidian/ebony, column obsidian, chair fur, table feast, table mushroom, trough quench, shelf boots, shelf books, counter marble, tool_rack smith, fountain grey_stone / white_carved (kept town fountains, reused); wall_lantern, drafting_desk, ore_bin, iron_stacks, coal_bin, grinding_wheel, armour_display, gem_chandelier, crimson_drapery, stone_jewel_tree, stone_bowl_lamp, gem_stalactite, travel_gear_wall.
- Open: a words facet so the neutral pieces (feast table, drafting desk, drapes, high seat, fur chair, boot shelf, travel gear, wall lantern) reach rooms elsewhere whose words name them. Find them: `python3 tools/asset_find.py WORDS --culture dwarven` (skill indemma-curate-rooms).

#### Grey Havens furnishings (FEAT.851)

The hand entries in `data/overlays/readings.json` pick the `havens-furnishings` kit for these rooms.

- Harlond has a tower standard (1649), auction table with scales (1654), fish counter (1663), cloth samples (1687), canopy bed (17870) and draped windows (101443).
- Forlond has a clothes rail and scissors counter (1737), marble relief (1761), crystal instrument (1762), redwood benches and table (1764), pipe cabinet and velvet settle (1776).

#### Tally of "installed but placed by nothing" (things records with an installed model, no non-registry hit)
About 60 of ~234 installed model rows (23 buildings, ~12 modules, ~25 props) incl. all 5 eaves kits, the Numenorean set (arch-open, stair, wall-door, end-half, column, paving), the three m1123 battlement pieces, mapedit_models battlement/mansion. The asset list generated after each release bake (`tools/asset_list.py`) is the per-piece room count.

### C.3 docs/model-requests.md: still requested / modelled-not-installed (227 non-final rows; only architecture roles listed)

Numenorean / Dunedain ruins (Fornost family):
- modelled 2026-11-15, installed as pieces but thing records still "briefed": numenorean-tower-ruined-shell (P2), numenorean-wall-ruined-run (P2), numenorean-battlement-ruined (P2), numenorean-fort-ruined (P2), dunedain-mansion-worn (P2).
- "covered by installed pieces (duplicate check)": numenorean-gatehouse, numenorean-wall-ruined-corner-end, numenorean-gate-arch-ruined, numenorean-column-broken, numenorean-hall-ruined (P2), weather-hills-pass-fortress.
- requested: numenorean-stair-flight-ruined (P3), numenorean-paving-slab-broken (P3), numenorean-arch-ruined (P3), numenorean-plinth-statue-base (P3), numenorean-plinth-broken (P3), town-house-arnor-stone (P3), town-gate-ring (P2, every walled town), castle-gate-overgrown-plain (P1, Broken Road, feasibility "fits with a rework"), module:city-wall-breach (P2, wanted by laptop pack-1119), module:tower-balcony-stone-mannish (P3, Fornost 4026), module:battlement-ruined-crenellated (picture prompt written, Fornost 116945), building:amon-sul-crown-whole (P2, render picked), module:timber-archway-burnt (P3), prop:thermal-pool-basin (P3, Fornost baths 3915), prop:bridge-drawbridge (briefed, Old Castle 3986).
Mannish ruins (desolation batch 2026-11-19, now installed): ruin-wall run/breach/corner, ruin-doorway, dry-stone-field-wall-broken, post-rail-fence-fallen, barn-collapsed-timber, house-burned-shell-dunlending, charred-beams-heap, timber-debris-heap, tree-burned-trunk (row text still "requested, waiting"). Still open: ruined-ridge-wall-run (P3), stone-arch-ruined (dropped), ruined-village-street-mannish (modelled, P1), village-hamlet-two-entrances (modelled).
Dwarven/Elven: dwarven-elven-architecture (P2), ruined-dwarven-elven-pieces (P2), wall-ruin-pieces-dwarven-elven (P3), elven-wall-ruined-run (P2), elven-hall-ruined (P2), elven-hall (prompt written), temple-elven (prompt written), house-elven-village (P3), elven-bridge (P2), icon:elven-village (P2), dwarven-causeway-ruined-span (P2, two rows), dwarven-causeway-whole (P2), dwarven-guard-tower-arched (modelled P1), town-house-elven/dwarven/mannish (P3), mannish-town-hall-inn (P2), module:hobbit-wall-kit (P3).
Orc/troll/other: orc-hut-tent (prompt written), orc-fort-ruined (P3), orc-palisade-crooked-banded-gate and orc-palisade-gate (P2), orcish-rock-corner-post (P3), troll-hewn-wall / troll-opening (P3; troll kit has wall + gate already), warg-pen-fence (P3), silvan-talan-flet (P2), tree-trunk-hull-through (P2), tree-lookout-platform-woodsman (modelled P2), shelter-leaning-logs-woodsman (modelled P1), ent-hall-rock-bay (P2, model gap).
Bridges: bridge-narrow-weathered-stone (P2), bridge-narrow-rope-plank (P3), bridge-two-logs-lashed (P3), wrought-iron-railing-run (P3), raised-platform-deck (P3).
Walls/gates generic: rough-stone-wall-set (P2), dry-stone-wall-kit-pieces (P2), post-rail-fence-pieces (P3), palisade-kit-pieces (dropped), portal-front (dropped), wall-alcove-niche (P3), ditch-trench-cut (P3), village-entrance-icon (P2).
Not architecture (about 140 rows): trees (10 prompts written), light-LOD trees/plants (`light:*` ~35), cave formations (17 P1 stalagmite/stalactite/column/flowstone/rubble rows), mobs (~15), small props (~60, mostly 1-5 rooms).


## D. Special objects (gems, special places)

**Decision (what becomes one).** Three inputs, no single marker decides (ADR 0129): the census tools/special_places.py (FEAT.29: classes
atmosphere, height, landmark, smob, vast, walls on 4,690 rooms, ranked, 290 read by a paid reading), the user's own map edits (MAPEDIT.964 altars,
MAPEDIT.178 tower, 1089 camp), and a prominence ranking (fame and lore, highlight of the area, size in rooms, prominent mobs; the Carrock
with 2-3 rooms and no mobs is a must-have). The hand row is `data/overlays/gems_hand.json` (18 rows today): id, socket (land/floor/surface/span),
gem kind (room_model, object_model, surround, instance_front, miniature, mural), `rooms` with each room's place on the gem (on, atop, under,
away, inside), `cells`, piece (an installed piece of data/props/imported_pieces.json whose `gem` block gives size, floor, sink, marked spots; the
bake never opens a model), `base` (pad, sunk, set_in), `replaces` (sides, props), `curtain`, `parts`, `exits`, `accepted` (a fit check waiver by
name and date), reason, author. `GemSchema.gem_fault()` holds every row. ADR 0082: a gate in a mountainside is an ENTRANCE with a prominent leaf, not
a whole generated block on a pad (the Wolf's Gate). ADR 0093: a summit room that is a landmark building is drawn inside that building's model
(Durin's Tower, FIX.627). ADR 0131: read both rooms' words and the door name before drawing a way in.

**Build.** One model or several parts. Default for a compact building: one Meshy model (close to reality, muted and worn, triangle cap by complexity,
ADR 0454/0078, reuse first ADR 0058; a model that needs rescaling counts as new, ADR 0111). For a LARGE open-world place: parts inside one icon
(ADR 0088, model-process.md "Big places: build from parts"): each major building (keep, gatehouse, tower) its own picture and model; straight walls from
a wall kit (`bake/sockets/curtain_walls.py`: kits grey-castle, numenorean-ashlar; towers, gate, stairs, broken runs, laid by the bake from the gem row's
`curtain`); the best quality goes to the face the player stands before (gate/entrance); one part tried first. Composed gems (a palisade ring
with kit pieces inside, bake/sockets/gem_layout.py KITS orc-camp and dunlending-village) list WHICH pieces and the bake places them once. Reason: Meshy gives one
2048 px texture whatever the polycount (Old Castle: 95 m, 19,614 triangles, melted gate). Houses use the same rule at small scale (FEAT.271: outside
model plus a separate inside, ADR 0085; no outside kit walls, ADR 0134; the inside from kits and textures, never a hollow generated model).
Movable door leaves are cut from the model (tools/gem_leaves.py, FEAT.324, gem_leaves.gd; "the bake decides the look, the game only the state").

**Seating on the land.** FEAT.287 (done, step 1): the SOCKET = a level bed (bake/sockets/socket_bed.py, socket_fit.py, gem_nodes.py). The bed takes ~100% of
its rooms' cells on flat land, 80% in the mountains (socket_bed MOUNTAIN_SHARE 0.8), the rim eases the land into the bed. Fit check R1-R7 before
drawing (drawn in place and not squeezed; big enough at its share; no water in the bed; every way in reaches the bed height within the walk limit
= stair rule, then a listed climb; grid fit); a failing gem is NOT drawn and the bake names room, rule, numbers (surface.json `sockets.fails`).
Height rule (ADR 0103, user 2026-11-22): the bed stands where the HEIGHT READINGS put it, never dropped to the foot of its ways; an AWAY gem (no room of
its own in the solve) gets a pseudo-room NODE in the height solve (gem_nodes.py) and, since FEAT.349 (open), its own bed plate plus an approach corridor
per entering room. Bases: `pad` (levelled), `sunk` (crown), `set_in` (a gate or cave set into a hill, height_class hill/rock/city). FIX.668/ADR 0146: the
house pad is the land levelled under the model in the land's own surface, not a green plate. ADR 0105: a room with a special model or icon handles ALL its
sides; no seating slab, no kit walls in front. ADR 0036: a city's walls and gates are the city's own.

**Entrance.** `exits` on the row (side, way gate/opening/door, size, leaf, `main`); bake/sockets/gem_fronts.py: the way into a space whose outside is a gem
gets no separate doorway piece (bare gap, the gem's own model draws the door); HIDDEN outside doors stay hidden (ADR 0129); leaves hung from the cut
model (FIX.604: gem gates hung no leaf, needs-review). Instance entrances in general: ADR 0044 (every underground place an instance), 0046 (first-class,
researched each), 0023 (instance over miniature), bake/planes/sites.py + instance_rules.py recipes (section 0).

**Recurring failure classes (with tickets).**
1. Icon of the wrong kind or size for what the words say: "village, not a cottage" (MAPEDIT.1116), "tower where a mill is meant" (1110), "4-storey
   cottage that almost never fits" (1129), "north is a ruined 1.5-roomer, not a village" (1118); all linked in FEAT.287 "map edits of this class"
   (open). Root: type choice from stock models by a coarse type; FEAT.276 (build from the reading's parts) and ADR 0129 (generic model by exit pattern) are the fix.
2. Icon spans several rooms / does not fit the cells (MAPEDIT.1113, 1112, 903 "icon breaks terrain", 501): fit check R1/R2, FEAT.130, FEAT.216 (a miniature
   seated, ~90% of its space).
3. Flat plate / pad where the model does not cover its footprint, or hangs in air, or tears terrain: FIX.561 (mansion yards), FIX.668 and ADR 0146
   (house pad; user acceptance on 2026-11-28 "broken"), FIX.629 (white boxes and a floating platform at Weathertop), FIX.652.
4. Height: gem dropped to its ways or floating above land: ADR 0103; FEAT.349 (own bed), FIX.596 (verifier red, ground and heights disagree).
5. Neighbour sides and walls fight the gem (kit walls, slab in front, seen from inside as a box): ADR 0105, ADR 0093, FIX.627 (38004 box in a void:
   landed but kit walls remained "seen from inside"), FIX.652/653 (house model of another layer shows through; miniature walls only for the room the
   character is in).
6. Doors: no leaf or open when hidden, wrong door count (FIX.604, MAPEDIT.1089), FIX.632 (no baked leaf in Hobbiton, Bree), FEAT.324.
7. Hand specs overwritten by a package apply (FIX.560 castle keep, tent camp, small elven tower lost) and unlaid fronts "room has no plate" (FIX.562).
8. Models arrive broken or textureless (FIX.628 black blocky models in the Grey Mountains, FIX.630 flat creature textures, FIX.634 black bones).
9. Scale: city-scale gems make neighbours tower over them (FEAT.352, keep-back rule, waits on the new Fornost model), distance dial FEAT.297.
10. Process: preview bakes deadlock, one bake worker at a time, hand rows moved by a later spec (ADR 0140/0051).
Open parent tickets: FEAT.287 done (steps 2-5 not: floor sockets and mechanic B, instance fronts for houses, surface sockets, playable area),
FEAT.349, FEAT.352, FEAT.29 (parked census), FEAT.328 (landmark props: done), FEAT.178 (one list of models wanted), FEAT.255 (landmark model over a
group of rooms, Great Causeway), FEAT.285 (Blue Mountains, parked).


### Entrances: why placing a way in is hard (the coordinator, 2026-11-28)

Full write-up with the failure table: `storage/blocks-1128/ENTRANCES-why.md` beside the checkouts (blocks B3 and B11 of
`storage/blocks-1128/BLOCKS.md`).

- Recurring classes: door or mouth under the land (FIX.665); model floating (FIX.648, FIX.595); mouth standing proud or a
  lone mound (census: 7 proud, 5 raised alone); opening too big or sill off the floor (MAPEDIT.1284, 1240, 1241); mouth not
  touching its cliff (MAPEDIT.1231, FIX.645); wrong or stand-in model (FIX.526, MAPEDIT.229); door point off the room side
  (MAPEDIT.1244); house on water (FIX.659); ladder outside the room (MAPEDIT.1293).
- Cause: about five stages each decide a part on their own picture of the land: sites/specs/found (which room, which
  frame), edges (way, door, closed), mouths (bake/planes/mouth_land.py seat and pocket, mouth_relief, mouth_frames/mouth_choice,
  sized by the model, not the room), building fronts / house pads / sockets / gems (a second seating path whose fit rules
  can silently refuse a hand model), and frame_land / ladders (ADR 0100). The mouth seat reads the land before it is
  final, the two seating paths use different functions, a hand model choice has three spellings with none authoritative,
  a refusal leaves no record, and the game silently falls back (box house, small closed rock, plinth).
- Fix at the source (proposed): one seat function on the final land for every way-in model (sill at the room's floor on
  that side, opening clamped to the face, level pad, never on water, door point on the room side); one authoritative hand
  record per entrance (room, side, model, position) that pickers obey and fit rules never refuse, an impossible one a bake
  error; a map-wide census that fails the landing; the game draws only what the bake recorded.


## E. Gaps and drift

**Kinds the names clearly have but no dedicated rule handles** (census of 30,035 room names; counts are name hits, several overlap):

| name words | rooms | what exists | gap |
|---|---|---|---|
| tunnel, mine, passage, corridor | 1,588 | terrain TUNNEL kit, cave shell | no distinction mine shaft / corridor / hall |
| cave, cavern, lair, den | 1,040 | cave shell, mouths | lair interiors not special |
| garden, orchard, field, farm | 1,437 (1,283 FIELD) | cover, field fences | no farm/orchard kind except readings cover |
| cliff, ledge, crag, overhang | 481 | cliff faces | fine |
| ruin, crumbling, burnt | 468 | desolation + RUINED_KITS | open ruined-kit tickets (FEAT.151, 241, 244) |
| spring, pool, pond, lake, fountain | 354 | water bake | fountain/cistern object missing |
| well, shaft, pit, hole, sinkhole | 344 | way props, stone ring | FEAT.272; well not a prop (registry) |
| house, hut, cottage, cabin | 331 | house models | in flight |
| chasm, gorge, ravine, crevice | 342 | canyon rules | FEAT.227 |
| tower | 183 | tower fronts, wall top, watch | tower tops/interiors (FEAT.322 parked); four recognisers disagree |
| crypt, tomb, barrow, grave | 181 | barrow recipe | no tomb/crypt dressing model |
| stair, ladder, steps | 216 | ways | FEAT.272 |
| tree, flet, talan, branch | 180 (mostly "branch" of a trail) | perch, story words | few real tree rooms; registry flet "none" |
| barn, stable, shed, pen | 157 | roofless/enclosure | stable yard FEAT.172 |
| inn, tavern, shop, market | 142 | town fronts | none |
| throne/library/armoury/barracks/council | 130 | none | hall interiors are plain rooms |
| bridge | 138 | rich | see table |
| gate, gatehouse, portcullis | 106 | rich | see table |
| camp, tent, encampment | 117 | camp recipes | |
| ford, crossing | 101 | terrain | none |
| fall(s), cascade, rapids | 84 | falls | FEAT.227 |
| web, nest, hive, eyrie | 75 | lair/nest recipes | registry |
| pier, dock, quay, wharf, jetty | 73 | decks | open defects |
| courtyard, yard, quad, cloister, bailey | 69 | patch/open names | no courtyard setup (wall ring + ground) |
| balcony, terrace, porch, roof(top) | 65 | OPEN_PLACE_NAMES low wall | no balcony model or overhang |
| mill, windmill, smithy, forge, foundry | 65 | stock building | no mill/forge kind |
| temple, chapel, shrine, altar | 52 | models for 5 altars | |
| prison, dungeon, cell | 43 | none | |
| dike/moat/trench/barricade | 45 | mound only | no moat water, no barricade |
| statue/obelisk/monument/standing stone | 20 | FEAT.328 props | circles/henges not set |
| dam/weir/lock/aqueduct | 16 | none | missing |
| lava/furnace | 11 | lava pool | |
| lighthouse/beacon | 6 | fallback model | |
| maze | 8 | maze_rule only | |
| arena | 2 | none | |

Also in data/props/registry.json: 139 prop kinds decided "none" (clearly worth drawing, NO builder): moss (22 props), mound (20), tower (20, small_building),
crack (16), burrow (14), pit (11), stake, hooks, anthill, guano, inscription, litter, pole, compost, ditch, brazier, pedestal, dam, flet, gazebo, winch,
plough, mine_track, ore...

**Drift between recognisers (same idea, different regexes), all candidates for FEAT.274 or a vocab owner.**
- "Wall top": bake frame_land WALL_TOP_WORDS (ramparts, battlements, parapets, wall walks, WALLS) vs side_kits BATTLEMENT_WORDS (battlement, wall walk,
  crenellation, rampart) vs game MapPresentation.WALL_TOP_WORDS (city wall, town wall, battlement(s), rampart(s), parapet(s), wall walk(s)) vs
  Settlements.OPEN_PLACE_NAMES vs story STORY_WORDS vs side_bodies WALL_WORDS stone. Examples of the disagreement: the bake rule takes any "wall" in a
  name ("Marble Wall", "Narrow Walls" need hand False entries), the game's needs CITY terrain and a storey under it, "Rampart Road" (1608-1610) matches the bake regex
  (the BESIDE guard only covers "wall street/road/lane/way"), while "Atop the City Wall" is also an OPEN_PLACE ("atop"). FEAT.322 says retire the game's rule
  into the bake; bake/side_pieces/battlements.py does not exist yet.
- "Tower": found family `tower` (33) vs instance TYPES tower vs building_fronts TOWER_PICKS vs ROOFLESS_BUILDING_NAMES `tower`, `watchtower` vs
  WATCH_WORDS vs NOT_TOWER_WORDS vs registry `tower` "none". 183 name hits.
- "Gate": five gate regexes (GATE_NAME, STREET_NAME contains gates, FORT_DOOR_WORDS, FENCE_WORDS, readings_sides GATE_WORDS, WORDS['gate'] in instance_rules).
- "Ruin": entrance_models.RUIN_WORDS, layout_placement.RUIN_WORDS (cottage, house, hut!), room_borders.RUIN_WORDS, room_ways.RUIN_WORDS,
  side_compose ruined_wall, desolation_words.json.
- "Cliff": at least six lists (words.py, room_words cave_mouth.CLIFF_WORDS, step_words rows, side_compose, instance_rules WORDS cliff, BANK_NAMES).
- Game-side decisions that ADR 0041/0042 say belong to the bake and still run at play time: wall_top, earth_wall_top, watch_platform,
  open_place, roofless_building, legend_house, spiral_stair, maze_rule (FIX.446; FEAT.322 asks wall_top be retired).

**Kinds a room has that no rule or ticket owns at all:** balcony/overhang as a structure, courtyard as a walled ground, dam/weir/lock, moat, barricade,
fountain/cistern, prison cells, mill/forge/smithy interiors, throne room/hall furnishing beyond props, circle/henge, mine track. Everything else above
has at least a rule or a ticket.

**Unverified in this pass:** (a) whether each "done" row looks right today (no pictures were opened; the user's own acceptance notes are cited where the
ticket has them: FIX.668 "acceptance 2026-11-28: broken", FIX.560/FIX.604 stage notes); (b) hand-file counts are distinct entries read from the JSON, not
rooms resolved against the current map; 

## F. Fornost ruins and the Old Castle

Context: the picture batch 2026-11-28-fornost-ruins asked for eight pictures (021 numenorean-wall-battlement,
022 wall-breach, 023 wall-ruined-corner, 024 gateway-empty, 025 tower-crown, 026 fornost-house-roofless, 027 old-castle-gate-tower, 028 old-castle-citadel-tower)
and says "the pieces already installed are the intact numenorean kit plus ruined battlement, tower shell, wall run, small fort".

Existing pieces that fit (pale ashlar, installed):
- Walls: kit `numenorean` (wall, half, corner, pilaster, arch-blind, weathered, door-leaf, gate, pillars); `p1_wall_ashlar_straight/corner/end_half` + `p1_wall_door`; ruined: `Ruin_Wall_Numenorean_Run` (the `numenorean_ruined` kit wall; side_draw.gd, curtain_walls.py) and `mapedit_models_numenorean_wall_ruined_run` (4 m x 2.3 m, broken top, fallen blocks; curtain_walls.py).
- Gate: `p1_gate_arch` (curtain_walls.py numenorean-ashlar), `m1119_numenorean_arch_open`; the grey (not pale) `icons_old_castle_gatehouse` is the only gatehouse with towers.
- Towers: `p1_tower_intact` (round 6 x 14 m), `ks2_tower_small_numenorean`, `numenorean_tower_ruined_shell` (round 7.8 x 11 m, open storeys, breach at foot; wired only for ruined "dunedain" fronts), `fornost_citadel` (square keep).
- Buildings: `fornost_barracks_roofless`, `fornost_square_well`, `numenorean_fort_ruined` (18 m), `dunedain_mansion_worn`, `p1_house_ruined` (Mannish, timber-look), `castle_keep_grey`, `castle_wall_stair_grey`.
- Small: `numenorean_column_intact`, `column_stump_ruin`, `rubble_heap_dressed`, `numenorean_paving_slab`, `amon_sul_fallen_blocks`, `m1119_numenorean_stair_flight`.
The bake's `curtain_walls.py` already has a "numenorean-ashlar" kit (wall/tower/gate/corner/leaf) and a "grey castle" kit (stair, gatehouse, keep).

Claims checked against the catalogue:
1. "An intact merlon row (battlement course without wall) is missing": REFUTED in part. `m1123_battlement_crown_numenorean` (4 m straight crown, half merlon each end, 2.0 m) and `m1123_battlement_corner_numenorean` (1.2 m corner pier) are installed since 2026-11-23, pale grey ashlar, a tower-top crown. They are placed by nothing: slot `bake/side_pieces/battlements.py` / `side_kits.parapet()` "is not built" (the file bake/side_pieces/battlements.py does not exist). What is missing is the wiring, plus a course sized for a WALL walk (the crown is a tower-top section; `p1_wall_ashlar_straight` carries its own parapet walkway). Ruined course: `numenorean_battlement_ruined` installed, also unplaced.
2. "A Numenorean wall breach is missing": CONFIRMED for Numenorean. The only breach is `ruin-wall-mannish-breach` (Mannish, 4 x 4.15 m, side_draw.gd). Numenorean has only run pieces ("broken top, fallen blocks"), no gap. Request `module:city-wall-breach` (P2) is open; BATCH item 022 asks for it.
3. "A small pale roofless house is missing": CONFIRMED. Roofless/ruined houses are `p1_house_ruined` (Mannish timber, 8 m), `fornost_barracks_roofless` (a 9.9 x 7.4 hall, too large for a house), `roofless_watchtower` (a tower), `house_burned_shell_dunlending` (Dunlending). No pale-ashlar small house, roofed or ruined; `building:town-house-arnor-stone` is only requested. BATCH item 026.
4. "A castle gate with drawbridge over a ditch is missing": CONFIRMED. `icons_old_castle_gatehouse` has square towers, passage and portcullis but no bridge or ditch; `prop:bridge-drawbridge` is briefed, nothing made (the 13 `prop:bridge-*` thing records are placeholders/briefs). The whole-model `old-castle-lone-lands-gem` had its melted gate cut out (the gatehouse part replaced it). The ditch ("dike") is terrain, not a model. BATCH item 027 asks for the gate tower, not a bridge span; a drawbridge model stays unrequested in the batch.
5. "A tall round citadel tower with a balcony is missing": CONFIRMED. Round towers: `p1_tower_intact` (14 m, no balcony, small door), `numenorean_tower_ruined_shell` (11 m, no balcony), `ks2_tower_small_numenorean` (8.4 m). The citadel `fornost_citadel` is SQUARE (16 x 18 m), contradicting the rooms' "circular tower" (4024) with a balcony "fifty feet wide" (4026). Balcony model: `module:tower-balcony-stone-mannish` requested P3, nothing installed. BATCH item 028.
Also missing for the same place and unmentioned by the batch: Numenorean ruined corner (BATCH 023 covers it; `numenorean-wall-ruined-corner-end` was closed as "covered", but Ruin_Wall_Numenorean_Run has no corner piece, Mannish corner is unplaced), empty gateway (024), ruined gate arch (closed as "covered by installed pieces" though one-jamb-standing exists nowhere), tower-top crown (025; the m1123 crown above may already be that), a thermal-pool basin (3915), and the numenorean-column-broken / paving-broken / plinth items.

Plain consequence: of the five claimed gaps, one (intact merlon row) already exists as installed-but-unwired; the other four are real. Wiring work
(no model): battlements slot, `numenorean-arch-open`, `numenorean-stair-flight`, `numenorean-column-intact`, `numenorean-paving-slab`,
`numenorean-battlement-ruined`, `dunedain-mansion-worn` are all installed and unplaced.

Caveats: usage = textual match by piece key; a piece drawn only through a generic path I did not search (e.g. rules in src/ naming a kind, not the key) would show as UNPLACED. `bake/side_pieces/battlements.py` named by the kit file does not exist (checked by the grep only; no file listing of bake/ beyond hits).

Decisions so far (the user, 2026-11-28; MAPEDIT.1107, ADR 0147):
- The ruins are an instance; the Old Castle stays its own instance inside it, its icon on the castle hill (217,-28), the
  hill west of the town icon, close to the city but not part of it. The citadel part of the Fornost town icon goes: the
  castle on its cliff is the citadel the town's rooms describe.
- Picture batch 2026-11-28-fornost-ruins (knowledge `generations/image-batches/`): needed as new models: 022 Numenorean
  wall breach, 026 small pale roofless house, 027 the Old Castle's gate with drawbridge over the ditch, 028 the citadel's
  round tower with its balcony. Dropped as covered: 021 (the intact merlon row exists: m1123_battlement_crown_numenorean
  and its corner pier, unplaced), 023 ruined corner (intact corner plus ruined runs), 024 empty gateway (the kit gate arch
  without leaves), 025 tower crown (the kit tower has one).
- Code, not models: a battlement rule (FEAT.322's missing bake/side_pieces/battlements.py): the merlon row on wall tops and along the
  outer side of battlement rooms (On the Battlements 102606), the ruined row where the words say ruined (Ruined
  Battlements 102615); both ways in get explicit hand entrance records (116704 -> 116769 west; Sloping Path 3985 east into
  the castle).


Step 2, the outside (2026-11-28, MAPEDIT.1107, ADR 0155): four models of the batch installed (catalogue
data/props/meshy_kits/fornost-ruins-1128.json: fr1128_wall_breach 022, fr1128_house_roofless 026, fr1128_old_castle_gate 027b,
fr1128_citadel_tower 028; claims 2, 3 and 5 above are now met, claim 4's drawbridge is the bake's ditch with an installed plank deck).
Two hand rows in data/overlays/gems_hand.json, both built from parts, both facing west (turn 90):
- `gem.fornost-old-castle` on the hill cell (217,-28), bed 15 m at 20 (the castle hill LH.6's height): the gate wall across the
  front, the dike dug 2.5 under the bed along it (`ditch`, socket_fit.ditch_part()) with single_rope_bridge_mossy as the deck on the
  arch's line, the citadel tower in the north-east corner, the numenorean-ashlar curtain (two in five runs ruined) on the other sides,
  the front corners and the tower's corner `bare` (bake/sockets/curtain_walls.py). No way in from the world: the space's front 116642 north is
  no exit of the map; its south wall stays wall. The town icon `gem.fornost-town` lost its citadel part.
- `gem.fornost-ruins` on (216,-27) and (216,-28), bed 11 x 31 m offset 1.5 west at the floor of its way in: the city wall along the
  west and north faces with the north-west corner (3957), the breach (3958) in the west face, the open way in from 116704 east (exit
  table, `at` 8, an opening, no leaf), three roofless houses, fallen blocks; east and south open toward the hill.
Entrances (hand records, the gem exit tables): 116704 east -> the ruins, side W, an opening, no door. The Old Castle: none from the
world; inside the ruins instance the Sloping Path 3985 east to the drawbridge 3986 is the instance's own way (its built drawbridge,
bridges.json `drawbridge`, over 3988 Below the Drawbridge, frame_land.lay_bridge_dikes()); left to the inside job.
Since 2026-12-31 (MAPEDIT.1829) both rows and the town's stand in new sizes: the castle in the middle of a higher hill further west
(`LH.6` and the laid ground `GP.2` of land_hand.json, which also holds the dike before its gate), the ruins at half size, the town wider
to the east. The castle and the ruins name their walls as parts and have no `curtain` and no `ditch`; the sizes and the reasons are in the rows.
Still open for the inside job: the battlement rule (bake/side_pieces/battlements.py does not exist; m1123 crown pieces unplaced), ruined walls
and roofless houses inside the ruins instance, the general "hand model never refused" fit rule.
