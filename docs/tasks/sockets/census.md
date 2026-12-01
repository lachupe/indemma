# Gem census: every place on the map that should be a gem (2026-11-22)

Read against main `ef78fe98e` on branch `feat/gems-global`. No bake, no money. Sources: the open MAPEDIT tickets that
ask for an instance, a special model, a broken icon or a "special place" (229 open tickets scanned, prefiltered by their
words), found.json's instance icons on slopes, and the design note's own candidates (rockspire, FEAT.350 catacombs,
Rivendell and waterfall places). Each row gives the place, its rooms, the socket kind and the rooms' place (design note
section 1), the user's words, what builds it, and its grade. Design calls made tonight are "decided by Fable, 2026-11-22
(the user may overturn)".

Grades:
- **ROW**: a row is in `data/overlays/gems_hand.json` and passes `tools/gem_fit.py` (the dry fit) on the last bake. It
  rides the next landing bake.
- **READY**: an installed piece or kit fits. It needs only a row (and a `gem` block on the piece).
- **NEAR**: it fits after a hint, a scale near the band's edge, a second cell, or one fact checked in the model.
- **MODEL**: a new generated model is needed (a row in `docs/model-requests.md`; no credits tonight).
- **DESIGN**: it waits for a later build step: `under`, `inside`, `span`, `surface`, water (S9), camera (S4), atop areas (S8).

## Counts

| | count |
|---|---|
| open MAPEDIT tickets scanned | 229 (of 484 open) |
| gem candidates among them | 80 tickets plus FEAT.350 and FEAT.271, about 55 places once same-place tickets are merged |
| ROW (added tonight, gem_fit LAID) | 3 places, 4 tickets (562, 178, 947 + 573); 1071 taken out again (below) |
| READY | 17 tickets (after the 3 rows; 1071 back here) |
| NEAR | 20 tickets plus FEAT.350 (Caras Galadhon 906 moved here: see below) |
| MODEL | 22 tickets plus FEAT.271 |
| DESIGN | 18 tickets |
| found.json instance icons with a footprint | 169 (their front room not a cave or a hole) |
| of them entered from hills or mountains (a slope) | 28 (21 without the `path` icons); 2 of them are gems now (1089, 178) |

## Rows added tonight (dry fit on the last bake: arch `ef78fe98e` world)

| Row | Ticket | Place | Builder | gem_fit |
|---|---|---|---|---|
| `gem.savage-garden` | MAPEDIT.562 | the ruined castle of the Broken Road north of Before the Gates 15759 on (376,-96); 15759 north (front, S side), 15757 west (E side) | `icons_castle_ruined_broken_road` (14 m; gem block added: doors 90 front gates, 180 the round tower's side door, read from the model's elevations) | LAID: level 9.77, scale 1.07, turn 180 (the gates face 15759, the tower door 15757) |
| `gem.dwarven-guard-tower` | MAPEDIT.178 | dwarven guard tower east of End of the Worn Trail 87 on (34,-45) | `mapedit_models_dwarven_guard_tower_arched` (made for 178; gem block: door 90, the arched entrance) | LAID: level 48.59, scale 1.30 (the band's top), turn 90 (its entrance to 87 in the west). One cell: (35,-45) is the river Nan Duin (264), refused R3/R4 with two cells |
| `gem.small-encampment` | MAPEDIT.947, 573 | the Dunlending encampment on (317,-180); 12862 north (front, S side), 12864 east (W side) | kit `dunlending-village` | LAID: level 6.91, size auto 15.0 (scale 1.04), turn 0; the kit's round house (7.9 m) finds no quadrant off the two gate lanes and is left out (listed `dropped`) rather than shrunk to 0.65 |

Taken out again tonight: `gem.orkish-outpost` (MAPEDIT.1071, kit `orc-camp` on (577,-81), dry fit LAID at scale 1.29). The
coordinator, 2026-11-22: it must keep the skull-gate models the user praised ("There are just two nice gates, but no camp icon"):
the way-in models `Entrance_Skull_Gate` (meshy-entrances, pack-1119's hand line on space:orkish-outpost). A drawn gem hides its
space's way-in models (GemStand.fronted_way(), MAPEDIT.1089), and the kit's ring takes its gate only from the culture
(Settlements.ring_gate_model()). **To build first**: a per-exit gate piece in the row (`exits[].gate`, carried by
socket_bed.gates_of() into the sockets row, read by PalisadeRing.build() per gate, with that model's width, height, depth and
opening), the skull gate given those measures, pictures. Then the row comes back unchanged plus `"gate": "<skull gate>"` on its
ways 111338 west and 112245 east.

Tried and left out tonight: `gem.caras-galadhon` (MAPEDIT.906, `icons_caras_galadhon_city`, its gem block is kept on the
piece): REFUSED R3/R4, the space's footprint (440,-157) is A Deep Fosse 21824 (SHALLOW water). It needs a free cell for
the city (north of the fosse) first: NEAR.

The doors of the three piece gems were read from orthographic elevations of their models (a small renderer, not yet a
tool: S5's `gem_sheet.py` will measure them). The scale's door floor is skipped (bearings only, as the crown's block).

## READY (an installed piece or kit fits; a row is the only work)

| Ticket | Place; rooms (cell) | Socket / place | The user | Builder |
|---|---|---|---|---|
| 1071 | orc outpost east of the Shrouded Forest on (577,-81): 111338 W (front), 111596 S, 112245 E (hidden door from 112244) | land / away | "no camp icon or so in the room to the east" | kit `orc-camp` (LAID at 1.29), but its skull gates must stay: waits for a per-exit gate piece (see above) |
| 1003 | hidden orkish outpost: Giant Pile of Garbage 114101 (483,-155), Falling Ridge 114098 S; space `hidden-orkish-outpost` has no footprint | land / away | "this one too" | kit `orc-camp` on a half cell (share 0.5): check R10 (0.5 x 16 leaves 7 units, under the band's 0.7 of 11.6) |
| 999 | Dol Guldur rockspire east of Stone Bridge 115363; space `rough-cavern` on (516..517,-152), mountains | land / away | "to the east is actually a literal rockspire" | `m1119_dol_guldur_rockspire` 8.9 x 9.7 x 30, its gate on the front (read: door 90). Waits for S4 (a 30 m needle hides rooms behind it, the eye can sit in it) |
| 392 | farm north of Trail past a Small Farmhouse 11995: space `inside-a-small-barn` on (234,-156), four ways in (11993 N front, 11995 E, 12015 W, 12016 S) | land / away | "Render a model of a village with two entrances" | `mapedit_models_village_hamlet_two_entrances` 10 x 10: two passages for four ways: check which sides in the model, two ways become openings in its yard wall |
| 739 + 699 | Stoor village: Ledge Overlooking a Settlement 5409 (297,-85), Gate to the Valley 5427 (295,-88); 5409 on a ledge | land / away | "I know we even generated an icon!" | `mapedit_models_stoor_village_valley` 11.5 x 10.1; no found.json space found for its ways: the cell comes from the rooms |
| 837 | ruined mill between By an Old Mill 16946 and Dry Streambed 16947 (439.5,-173) | land / away | "not a mill model" | `icons_watermill_ruined_stone` 14 x 8.4 |
| 891, 895, 890 | Inside a Tree 121459 (209,-114), Stand of Trees 121458; Hollow 12495 (271,-177) | land / away | "actually a hollow trunk icon" | `mapedits_b_tree_trunk_giant_chamber` 10.3; 890 `trees_1119_ancient_giant` |
| 344 | tomb stone circles on On the Top of a Hill 17445 (183,-120), ways down | land / on | "circles of stones marking exits down" | `mapedits_b_stone_circle_tomb_entrance` 7.8 |
| 356 | Within a Massive Hornet Nest 121787 (207,-100) | land / away (up a tree) | "a massive nest, not a watchtower" | `mapedits_hornet_nest_massive` 3.3 x 4 |
| 206 | Tree-top Outpost 111024 (55,-54) | land / away | "similar to that one ... east of lorien" | `instance_mallorn_talan` 6.5 |
| 1118 | ruined 1.5-room place north of Brush 12193 (274,-169) | land / away | "not a village, its some ruined 1.5 roomer" | `mapedit_models_ruined_village_street_mannish` 15.8 x 7.1 |
| 459 | Minhiriath castle: centre (233,-174), 5 x 5 cells; way in east from At the Old Well 99279 | land / away (5 x 5 bed) | "this whole place got to be an instance!" | `m1119_minhiriath_castle_whole` 59.9 x 49.5 x 26.8: the biggest land gem; check R4 over 25 cells |

## NEAR (a hint, a scale near the band's edge, a second cell, or one fact in the model)

| Ticket | Place; rooms (cell) | Socket / place | The user | Builder and the gap |
|---|---|---|---|---|
| 906 | Caras Galadhon north of End of a Forest Road 21821 (440,-158) | land / away | "much better icon of the city is needed!" | `icons_caras_galadhon_city` (gem block on the piece): the footprint is the fosse (R3/R4); place the city north of it first |
| 706, 708, 1112, 707, 1113 | the Last Bridge fort: Before the Gate 5567 (320,-73), Mitheithel 5557, Ruined Gatehouse 5579 (319,-67), Old Courtyard 5583 | land / away, 2-3 cells | "this whole place is a ruined castle or fort" | `mapedit_models_numenorean_fort_ruined` 17.8 x 17.3: two cells or scale 0.85 |
| 683 | old castle of the Lone Lands: Castle Yard 5047 (265,-82), a room above | land / away, yard-up atop | "ruined castle, with rubble and castle walls" | the same fort piece; the room above waits for S8 |
| 668 | Left Wing of a Dunadan Mansion 4765 (233,-72) | land / away | "we need a model of dunadan mansion" | `mapedit_models_dunedain_mansion_worn` 15.9 x 9.8 (scale 0.94) |
| 1038 | farm: Farmyard 104579 (498,-88) | land / away | "needs a better icon ... shows more spacing" | `mapedits_farmstead_mannish` 18.2 x 16.3 (scale 0.82) |
| 1029 | Beorn's house between Backyard 10341 and Lead-in to a House 10343 (498.5,-39) | land / away, 2 cells | "the house is in the middle between this and room 2w" | `urgent_village_house_thatched_long` 10.9 x 5.6 (no Beorn's house model) |
| 519, 354 | ruined town: Field in Front of the Ruins 120597 (214,-106), Entrance to the Ruins 120599 | land / away | "NOT round. replace the model" | 519: the ruined street 15.8 x 7.1; 354: `mapedits_ruined_village_mannish` 25.9 (two cells) |
| 362 | village south of Secluded Hills 120663 (210,-101) | land / away | "not a cottage, but a small village" | `mapedits_village_small_cluster_mannish` 22 x 16.9: two cells (scale 0.65 in one is under the band) |
| 1012 | orc fortress east of Smelly Plains 9096 (479,-58) | land / away | "east is a FORTRESS, not a village" | kit `orc-camp` with the fort's words (a second ring, a watchtower `outpost_watchtower_hide_roof`): a kit hint row, or the requested `orc-fort-ruined` model |
| 842 | fallen hollow oak: By a Huge, Fallen Oak Trunk 108027, A Narrow Trunk 109119 | land, several cells / on | "hollow trunk lying on the ground ... opened ends in two rooms" | `icons_hollow_oak_trunk_fallen_span` 36 x 8.6 (the two end rooms on one row first) |
| 524 | Greenway temple: In Front of an Ancient Temple 120738, Entrance 120745 | land / away, base sunk | "footing is a flat grey slab sticking out" | `mapedits_temple_ancient_stone` 18.4 x 17.2 (scale 0.82) |
| 211 | Up in a Tree 1119 (60,-51) | land / atop | "a better model for this up the tree room type" | `mapedit_models_tree_lookout_platform_woodsman` on a tree: a composition, S8 for the atop area |
| 588 + 195 | Inside a Tree 553 (40,-53), Grove of Rowans 554 | land / away | "it has to be a tree, likely old one" | `single_tree_hollow_old` 5.2 |
| 1023 | Old Hobbit Mill 9714 (503,-59), Wheel Room 9715 | land / away | "How is this wheel a mill?? We have a mill model!" | the town kit's watermill is no installed piece: install it with a gem block |
| 758 | Forest by the Temple Wall 103154 (324,-74) | land / away | "same dark chapel model here to the east" | the chapel model west of it: its piece id to find |
| FEAT.350 | 11 catacomb entrances (101155 and ten more), the 4574 cellar | land / on, base sunk, object gems | (Fable) "all 11 seated on a level sunk bed, one drawer" | `ruined_catacomb_entrance` 1.65 x 1.9: on gems of one small piece each |

## MODEL (a new generated model; requests wait for the user's yes)

| Ticket | Place; rooms (cell) | The user | Gap |
|---|---|---|---|
| 1089 round 2 | the Blackened Outpost (590,-70) | Q2: "a generated model later" | the generated orc camp: `docs/model-requests.md` `building:orc-war-camp-gem` (written tonight) |
| 1017, 1115, 254, 1116, 719 | village fronts: Small Village from A Ridge in the Fields 8896 (491,-71); Village Entrance 4682 (244,-71); Flattened Grasses 110537 (63,-90); Entrance to a Hidden Village 12112 (281,-166); Steep-walled Gully 117818 (235,-50) | "we need a proper icon"; "its a village not a cottage" | `building:village-entrance-icon` (FEAT.177). Stopgap: the hamlet piece or the kits |
| 229, 1068 | L-shaped houses: Way Station's Stable 113720 (79,-67,-1); Hidden Courtyard 107213 (561,-88) | "no L letter house ... Generate a model" | `building:gamma-house-way-station` |
| 1129 | Bee-keeper's Abode 9576 (504,-68) | "a small house in a small village" | a small house (FEAT.116's size rule) |
| 476 | Tharbad chief's house: Master Road 11509 (211,-197) | "special model ... this is a chiefs house" | `building:tharbad-chiefs-mansion` |
| 635, 1110 | mill west of Before a Large Mill 117336 (210,-60) | "West is THE mill" | `building:windmill-tower-mill-rundown` |
| 1019 | Atop the Carrock 9606 (496,-58, storey 1) | "much, much higher and special" | a Carrock model; atop (S8) |
| 1014 | On Top of the Huge Rock 22650 (478,-66, storey 1) | "may space be found for the actual rock?" | a plain huge rock; atop (S8) |
| 993 | Dol Guldur guard towers: Under a Guard Tower 115505 (515,-166) | "special models for this towers" | a black Dol Guldur tower (the ks2 towers are 8 m; a retexture needs a yes) |
| 672, 726, 725 | Ruins of a Citadel 4574 (234,-81), Crypts 4599 | "generate new model" | a ruined citadel |
| 530 | Eregion temple: Alkarambar 12344, Sanctuary 12345 | "instance behind a fine elven temple model" | an elven temple |
| 66 | Angmar citadel, Gates to the Citadel 102823 | "a complete rework as the Witch-king's seat" | "some time later" |
| 539 | Breach in the Crumbling Wall 13264 from Hollin Road 12640 | "south lacks proper entrance and instance icon" | a breach in a ruined city wall, on a cliff top |
| 964 | black altar in A Domed Chamber 101448 (384,-104) | "black altar ... is very important!" | an altar (floor socket) |
| 814 | Inside the Tree Trunk 109563 (248,-161), two back-to-back ways | "Make it one, place exactly in the middle" | `building:tree-trunk-hull-through` |
| FEAT.271 | free-standing houses, huts and cabins (707 A Hunting Cabin, 709 On a Dock) | "a model from the outside and an instance inside" | a small stone-and-sod hut |

## DESIGN (waits for a later step)

| Ticket | Place | Waits for |
|---|---|---|
| 1016 | Cellar 9204 (489,-68,-1) and the rooms below it | `under` |
| 757 + 1147 | The Last Bridge 5549 (319,-77), banks 5548, 5550, the river room 5774 below | `span` and `under` (`opening_last_bridge` 27.3 x 7 is installed) |
| 761 | On the Great Causeway 12133 (279,-170) | `span` (left as the bridges draw it: the user, 2026-11-15) |
| 165, 579, 1100 | rooms below bridges: 15549 (374,-94), 13671 (327,-193), 8552 (458,-38) | `span` and `under` |
| 226 + 227 | Natural Chimney 113725, Small Shelf 113726, Rocky Deadend 113001 (Tower Hills) | `surface` (a drawing on the rock wall) and the entrance code (FEAT.224) |
| 485 | Inside the North Gate of Tharbad 11543 (213,-187) | `inside` and the camera (S4) |
| 501 | Tharbad city: The North-South Road 11603, South Gate 11602 (2 x 2 cells) | a city gem; parked by the user; no model |
| 903 | Rivendell east of Rapids in the River Bruinen 6969 (385,-76) | S9: falls and rapids, the bridge as a span, two land gems |
| 1102 | Entrance to a Tree Village 11313 (216,-165), rooms a storey or two above the forest | atop (S8) |
| 324 | Dunland lodge instance (13763, 13764, 13767) with a bridge over a stream | instance water (FEAT.231); `next_dunland_chiefs_hall` exists |
| 714, 715, 619 | Tower at the Gate 17856, 17860; Crumbling Battlement 116945 | `surface` (battlements) |
| 1124 | Highland Boulders 98193 (459,-168) | `under` |

The design note's own candidates: the **rockspire** (999, READY above, but S4 first), the **FEAT.350 catacombs** (NEAR),
**Rivendell** (903, S9), and **places hidden behind waterfalls** (the standing rule: an instance drawn only inside, a real
falling waterfall and a dark opening outside; no gem until S9 brings water edits).

## Instance icons on slopes (found.json, front room in hills or mountains)

These are drawn by `PortalIcon` + `ModelFooting` today (draped or levelled on read ground): each is a land gem once a
model or kit fits. 28 spaces; the two marked are gems now.

| Space | Icon | Front way | Note |
|---|---|---|---|
| blackened-outpost | town | 111503 east | gem (1089) |
| hall-of-heroes-2 | tower | 87 east | gem tonight (178) |
| abandoned-watchtower | tower | 17760 north | a tower piece (ks2 towers) |
| durin-s-tower | tower | 38005 south | mountains; a dwarven tower |
| narrow-goat-trail, stone-walled-corridor-2 | tower | 113169 north, 112849 north | hills |
| barracks | dark_tower | 7642 north | mountains |
| fortress | gate | 6559 north | hills |
| a-prison-cell, camp-in-the-rolling-hills | gate | 10969 north, 117802 east | the camp: kit `orc-camp` or `dunlending-village` by its words |
| an-abandoned-hut, an-abandoned-mountain-cabin, broken-hilltop, trail-to-a-farm | hut | 7816 east, 8228 east, 112939 south, 9723 south | FEAT.271's hut model |
| inside-the-hut | door | 8344 west | FEAT.271 |
| ranger-outpost, the-east-gate-of-moria | house | 2164 north, 16292 west | Moria's East Gate is a cave mouth, not a gem |
| foyer, gware-s-retreat-home, wooden-foyer-home | legend_home | 2160 south, 2101 north, 2016 south | player homes: leave as they are |
| entangled-trees | thicket | 111371 east | |
| before-the-top-of-the-hill, dry-gulch, lightly-wooded-hills, mound-above-the-forest, shaded-dry-gulch, the-cliff-trail, the-glacier | path | | a path icon is a way, not a place: no gem |

## Next (in order, no money)

1. After the landing bake: `tools/gem_shots.py` for the three new rows; the verifier judges them on the whole place.
2. Rows for 1003 (half cell: R10 first), 837, 891/895, 344, 356, 206, 1118 (READY), each through `gem_draft.py` and
   `gem_fit.py`; the piece gems need their `gem` block (size per axis and door bearings read from the model's elevations).
3. 999 and 459 after S4 (camera) and a look at R4 over 25 cells.
4. S5's `gem_sheet.py` replaces tonight's hand-read door bearings.

## Landing 4b17906d8 and after (2026-11-22, branch feat/gems-fornost)

**Why the three new rows drew nothing there.** 562, 178 and 947 were LAID by the surface but NOT DRAWN: R6 on the final land
(`the bed on the final land stands 1.15 / 1.50 / 1.64 off its level`). The passes after the surface (the side land's notches on a way
from a lower neighbour, the banks) cut into the part of the bed toward the way in; the dry fit cannot see that (it needs the final land).
So the verifier saw the old drawings (the gate icon at 562, the hamlet at 947). Fixed at the source: an AWAY gem's bed is held at its
level after the surface (`socket_fit.bed_mask()` keeps the side land and the banks off it, `hold_beds()` is the last word before R6).
Needs the next landing bake to be seen.

**Doors measured** (the user: exits "a bit off"; offsets along the side in metres, the gem's own frame, model at its installed size;
the way in now ends at the measured door, `socket_bed.measured_at()`, where before it ended at the side's middle):

| Gem | Door | Measured | Was assumed | Off by |
|---|---|---|---|---|
| gem.savage-garden (562) | the shut front gates (+Z) | 1.40 m left of the middle (east offset -1.40), 2.4 wide | the middle | 1.40 m |
| gem.savage-garden (562) | the round tower's door | on the model's -X side at z +4.05, 0.75 wide | listed at bearing 180 (the +X side): the wrong side | a whole side: the way from 15757 met a plain wall |
| gem.dwarven-guard-tower (178) | the arched entrance (+Z) | 0.45 m off the middle, 1.8 wide | the middle | 0.45 m |
| gem.fornost | the south gatehouse (+Z) | 1.44 m east of the middle (on the bed: 1.44 off), passage about 0.75 | (new) | - |
| orc war camp (1089 round 2) | front gate / back gate / left gap / right gap | 0.02 / 0.06 / 0.13 / 0.09 m off the middles | (new) | - |
| gem.dunlending-village, gem.small-encampment, gem.blackened-outpost (kit) | ring gates | placed by the bake toward each entering room (`gates_of()`) | | 0 by construction |
| gem.weathertop-crown | four gateways in the drum | the rooms stand atop: no approach ends at a door | | - |

562's turn: with the tower door on its true side the turn is 270 (both ways meet a door): the round four-storey tower and its door face
Before the Gates 15759 (the user's "a proper tower icon here ... multi storey tower"), the shut gates face 15757 in the east.

**Fornost** (FIX.308; the user, 2026-11-22: "try to place existing fornost model ... replace 2 rooms including the fornost cell and old
fornost cell"): `gem.fornost`, the Hi3D tile of 2026-10-30 (keep/hi3d/fornost-v30, 298,239 triangles, kept whole; data/things
building:fornost-tile now `use`) installed as `icons_fornost_tile` (20.33 x 15.0 m), one bed over (217,-28) and (218,-28): its row's
`space` the town (space:fornost-erain) and `also` the Old Castle (space:the-old-castle), a new row field (GemSchema, hand_layers,
gem_fronts, WorldSurface.socket_of_space(), gem_nodes). The only land way in is 3373 north (the town's gate; the castle is entered
from the ruins, far off). gem_fit: LAID, scale 1.0, turn 180, bed 21.3 x 16.0. Land: LH.6 (the castle's granite hill on (217,-28))
taken out, the model brings its own hill. The city rule holds: the gem is the outside icon only. A bed node's ways now come only
from rooms beside the gem's cells (`gem_nodes.beside()`): Fornost's far portals (its ruins, 20 cells off) are no ways to the bed.

**The generated orc camp (1089 round 2), a general orc camp.** Installed (`icons_orc_war_camp`, 12 x 12 x 5.17 m, 18,681 triangles,
kept whole). As made it has four measured openings: shut gates in the front and back walls, an open gap in each side wall (the right
wall was asked solid). The user, 2026-11-22: "This way the kit becomes usable for other places. Has 4 exits": each row picks its turn and
plugs the openings its exits leave (the row's `plug`: `[{"door": "<opening's name>"}]`, a run of palisade logs, `m1121_gate_palisade`,
stood in it at its measured place, never squeezed; R5 and the turn see only the open ones; bake/socket_bed.py plug_openings(),
plug_parts()). `gem.blackened-outpost` now uses it: turn 90 (front gate 111503, back gate 111659, right gap 112378), the left gap plugged;
gem_fit LAID, scale 0.98.

The census's other orc camps:

| Place | Land ways in (sides) | Fits the camp model? |
|---|---|---|
| MAPEDIT.1071 orkish outpost (577,-81) | 3: 111338 west (E), 111596 south (N), 112245 east (W) | yes, with one plug (S); not placed: the user praised its skull gates ("two nice gates"), the row stays out (2026-11-22) |
| MAPEDIT.1003 hidden orkish outpost | 2: 114027 north (S), 114098 south (N) | no: its space has no footprint cell; the free half cell (share 0.5, 8 units) is under the model's least size (0.7 x 12) |
| MAPEDIT.1012 orc fortress east of 9096 | - | no: "a FORTRESS, not a village"; a fort model (`orc-fort-ruined`, requested) |
| space:trail-in-the-camp (511,-155), Dol Guldur | 1: 115247 north (S) | the look would fit (three plugs), but MAPEDIT.993 asks special models for its guard towers there: left to that ticket; 2026-11-22: the generated camp (study docs/gem-studies/trail-in-the-camp.md) is installed as icons_trail_in_the_camp but not placed, no row: its 2.25 m gate fails the fit (scale 1.16 needed for the 2.6 m troll height) and it fills 81% of the bed on x |
| space:the-zaugurz-outpost, space:orkish-camp, space:barracks | caves and a dark tower | no: drawn as caves / a tower by their words |

## Landing s1122i (2026-11-22): what the pictures showed, and fixes (branch fix/gems-s1122i)

- **gem.fornost taken out** (the user, in the game: "It looks real crappy", "does not look like it has proper size", "the road does a
  strange turn"): the tile filled 63% of its bed's width at scale 1.0, 4.86 m tall, its gatehouse 0.75 m wide 1.44 m off the middle.
  The old drawing is back (space:the-old-castle, space:fornost-erain) with LH.6, the castle's granite hill. The model stays installed
  (icons_fornost_tile), its things record `rejected for use`. `gem_spec check` now FAILs such a model before any row: footprint fill
  under 85% of the bed, a gate under 2.0 m or a door under 1.0 m at the row's scale, a height under its class's least.
- **gem.dunlending-village** stood only a gate leaf: its parts had been deleted by my edit of 947's row (the first match of a text
  edit); with no piece and no parts GemStand stood nothing, not even the ring. Parts restored; GemStand stands a ring alone; a composed
  row with neither parts nor a kit is refused by the schema.
- **gem.small-encampment (947)** had no ring: a row naming a kit took the kit's parts but not its enclosure, so no gates and no lanes
  (a fence across the west way). resolve() now takes the kit's enclosure; the row keeps the kit's parts.
- **gem.savage-garden (562)**: the gates face 15757 as measured, but 15757's own side stood its secret door's rock screen in front of
  them. A way into a drawn piece gem now hangs no leaf on the room's side (PalisadeRing.holds_door(): the gem draws that door).
