---
id: "MAPEDIT.109"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.109"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.109 — Fornost Erain's legend homes hidden, each one small house by its way in where there is room

## Request

Request: the user, 2026-10-25, verbatim, looking at a capture of Arnor Lane in the Fornost Erain instance
(space:fornost-erain, FIX.135's captures): "On your first screenshot, there are some rooms merged together. Someones chambers,
someones livingroom etc etc. This are all legendhomes, same as in rivendell. Mark them as such and hide them. They only blow
the city area up, they were never in the original design."
Rooms / stable keys: the 31 homes below, by map id in adra.xml (`tools/place_by_hand/fornost_legend_homes.json` keys them).
Expected result: every player house of Fornost Erain drawn as Rivendell's are (MAPEDIT.71, `mapedit8_legend_homes.json`):
an instance of its own of which nothing is drawn outside but a door in the side it is entered by (a hatch at a way up or
down), taking no cell of the city.
Linked: FIX.135 (the Arnor Lane cells, closed by this), MAPEDIT.71 and 72 (Rivendell's legend homes and the compaction after).

## Reading

The rule (the user, 2026-10-18, Rivendell): "I actually always give the entrance room as legendhome. If there are rooms
deeper, they are legendhome. Sometimes as in greys case there may be a oneway out". A legend home here is a room named for a
person or plainly private (a home, a bedchamber, "its owner"), behind a door off a street, with the rooms reached only
through it. Public places with a possessive name stay: Olly's Tavern, the Ranger's Guild, Gordun's Animal Market, the Scout
Trainer's Room, the Commandant's Office, the King's Armoury, the City Council's Meeting Room, the Prison Keeper's Chamber,
the Circular Temple, Arvedui's Memoir Chamber (a royal memorial off the barracks' hall).

The Great Hall (104211) is Pedrag's, not a public hall: its words end "a minstrel ... singing Pedrag's favourite songs about
the mysteries of Arda", and its only ways are the door to Arnor Lane and the door to Pedrag's Chamber.

## The homes (31), the room each is entered from, why

| Space | Rooms | Entered from | Why |
|---|---|---|---|
| space:pedrag-s-home | 104211 The Great Hall, 104212 Pedrag's Chamber | 104201 Arnor Lane, west | Pedrag's hall and chamber (above) |
| space:utgbald-s-home | 102596 A Nice Garden, 102597 Utgbald's Livingroom, 102598 Utgbald's Bedroom | 3895 Guild Street, north | "Utgbald who lives here" |
| space:sylan-s-home | 18849 The Foyer, 18850 Hall of Trophies, 18851 Sylan's Quarters | 3893 The Small, Well-tended Gardens, north | "this elegant home", Sylan's father's statue |
| space:a-domed-chamber-2 | 104208 A Domed Chamber, 104209 A Cluttered Studyroom, 104210 A Cozy Bedchamber | 104201 Arnor Lane, east | a private home behind lion doors, its owner's trophies |
| space:ticar-s-home-2 | 18852 Ticar's Home, 18853 Alchemy Laboratory, 18854 The Courtyard | 3893, south | "Ticar's own private garden" (18854 was drawn in the world, not the city) |
| space:inner-sanctum-of-aquiles | 102591 Inner Sanctum of Aquiles | 3897 Guild Street, north | "Aquiles, the legend from Eriador, who keeps this home" |
| space:aratha-s-domed-chamber-2 | 108500 Aratha's Domed Chamber | 102573 Garden Road, east | one private room |
| space:babai-s-sleeping-chamber | 103260 Babai's Sleeping Chamber | 102573 Garden Road, north | one private room |
| space:a-decorative-garden | 102594 A Decorative Garden, 102595 Zack's Armoury | 102572 Garden Road, north | "Zack, the owner of this garden ... his home" |
| space:entrance-hall-4 | 102627 Entrance Hall, 102628 Rhand's Private Bedroom | 102570 Ancient Gardens, north | "in eternal watch for their master" |
| space:staub-s-home | 102617 Staub's Home | 102569 Arassuil's Way, west | "the simple home of an old dwarf" |
| space:avid-s-residence | 102592 Avid's Residence | 102574 Guild Street, west | "This home obviously belongs to ..." |
| space:a-stone-hall | 95150 A Stone Hall, 95151 Astroc's Bedroom | 3892 The Circular Temple, north | Astroc's hall and bedroom |
| space:a-dwarven-hall-2 | 102618..102626 (A Dwarven Hall, A Large Armoury, Khazdul's Guest Room, A Dwarven Hallway, Meeting Room, Khozdul's Bedroom, Khazdul's Bed Chamber, Basement Entrance, Cosy Livingroom) | 102571 Old Ruins, down (a hatch) | Khazdul's home; FIX.78 had put its rooms two storeys under the town |
| space:miriath-s-stable-2 | 119734 Miriath's Stable, 119735 White-Stoned House, 119736 Flowery Terrace | 3852 Small Pond under the Cliff, north | "the home"; 119736 was drawn in the world |
| space:feera-s-private-library | 98654 Feera's Private Library | 17891 Among the Bookshelves, west | a private library behind a door off the public one |
| space:logazor-s-private-chamber | 108504 | 108501 A Bend in Arnor Lane, west | one private room |
| space:obbah-s-corner | 108505 | 108501, north | one private room |
| space:oriza-s-villa | 108506 | 108502 Arnor Lane, north | one private room |
| space:sari-s-house | 108507 | 108503 Arnor Lane, north | one private room |
| space:arvegil-s-stone-hall | 110127 | 104228 Arnor Lane, west | one private room |
| space:radar-s-keep | 111255 | 113504 Arnor Park, west | "citizens have built small houses ... at the borders of the wild park" |
| space:razputin-s-den | 110128 | 113504 Arnor Park, south | as Radar's |
| space:a-secluded-garden | 108508 A Secluded Garden, 108509 A Simple Building at the Garden's Edge, 110156 The Bottom Floor of the Tower, 113521 Inside the White Tower | 108503 Arnor Lane, east | a private garden, its stable and a white tower home |
| space:an-ornate-entrance-hall | 108511 | 104207 The End of Arnor Lane, south | a hall of its owner's trophies |
| space:well-kept-stable-3 | 116492 Well-kept Stable, 119855 Stone-lined Chamber | 104206 Arnor Lane, east | a private stable with a locked cellar on the lane of homes |
| space:front-entrance-of-a-tower | 19 rooms 113505..113520, 113535, 113536, 116164 (the tower, Dawnborn's Shelter, the Dwarven Training Home, Brewer's Brewery) | 113504 Arnor Park, east | one household's tower with the dwarves' homes under it |
| space:a-hunting-lodge-2 | 18858 A Hunting Lodge, 18859 Crowded Pantry, 18860 Master Bedroom | 3879 Wall Street, west | "this private home" |
| space:tranquil-garden | 119733 Tranquil Garden | 3851 Ruined Park under the High Cliff, west | a gated garden "hidden away from the world", of Miriath's building round |
| space:foyer-2 | 95164 Foyer, 95165 Study, 95166 Bedroom | 3914 Entrance to the Thermal Baths, up (a hatch) | "the owner of this house is a man of simplistic pleasure" |
| space:a-long-hallway (the rules' space, kept) | 102530..102538 | 3910 The King's Road, east | the shared home of Night, Graug and Tumeric |

Seen and left in the city (not plainly a home): 3932 The Entrance Hall with 17888 The Living Chamber and 17889 The Bed Chamber
off the Guild of Warriors, and 102590 A Warmaster's Bedchamber up from it (could be a home off the guild; the guild is
public); 116183 Dreary Glade and 116184 Ascending Stairway behind the Circular Temple.

## Edit and acceptance

Batch / shared handoff: alone, branch mapedit/fornost-legendhomes.
Authoring frame / displayed frame: space:fornost-erain; each home its own instance (display "instance", family "legend",
its front Portal `look: door`, as MAPEDIT.71's), parent derived from the room it is entered from (Astroc's: the Circular
Temple's miniature).
Edit / owned layer entries (data/overlays/layout_hand.json):
- new spec `tools/place_by_hand/fornost_legend_homes.json` (tag fornost-legend-homes): the 30 homes above as hand spaces with
  their rooms; the rules' space:a-long-hallway drawn as a legend home (its nine rooms the rules' own, FIX.64's room lines in
  it kept); the rules' spaces of the same rooms turned down, as Rivendell's were (space:the-great-hall, the-foyer,
  a-domed-chamber, ticar-s-home, aratha-s-domed-chamber, entrance-hall-3, a-dwarven-hall, miriath-s-stable,
  the-bottom-floor-of-the-tower, well-kept-stable, hallway, hallway-2, a-hunting-lodge); Arnor Park (113504) a room of the
  city in the cell its instance's door held, (222,-3).
- taken out of the older specs and the layer (their lines as at eaca46713): `fornost.json` (2026-10-03/04, TODO 2.1b redo)
  the room lines of 102591, 103260, 102594, 102595, 102592, 102617, 95150, 95151, 108504..108509, 110127, 108511 and the
  spaces space:a-nice-garden-2 (the hand miniature), the-great-hall, a-domed-chamber, the-foyer, ticar-s-home (the squeezed
  fronts), a-long-hallway (its icon), arnor-park (the instance, left with the park alone) and
  entrance-to-the-thermal-baths-2 (the stack over 3914, left with 3914 alone, which stands in its cell as before);
  `fornost_houses.json` (2026-10-11, FIX.135) the lines of 108500 and 98654 and the rejection of space:aratha-s-domed-chamber;
  `fornost_city.json` (2026-10-04, FIX.78) the nine Dwarven Hall lines and the rejection of space:a-dwarven-hall.
- the library's upper storey without Feera's room now stacks over its entrance (3917): the base of 17890 and 17891 moved
  from (220,-4,1) and (219,-4,1) to (220,-2,1) and (219,-2,1); their FIX.135 hand lines (fornost-houses) keep their places,
  and the layer's `was` of the two is the new base, so hand_edits_hold_smoke sees no lost place (was: the old cells).
- tests/big_places_smoke.gd: 108500 and 98654 out of the list of rooms drawn in Fornost's own frame.
Undo: `git revert` of the branch's commit; or by hand: drop the spec and its tagged entries from the layer, and put back the
three specs' lines from `git show eaca46713:tools/place_by_hand/<spec>.json` (the layer's removed entries are kept beside the
checkout in storage/tmp/fornost-legendhomes/removed_layer_entries.json).
Dependencies / unresolved choices: none. Not changed: legend homes in other cities (below).

## Result and handoff

Geometry acceptance: every home's rooms are out of Fornost's frame (`footprint_by` none, display legendhome); only two rooms
of the city moved: 113504 Arnor Park (out of its instance into the frame at 222,-3) and 3914 (out of its stack, same cell).
No hand line went stale (geo.gd lost: nothing in Fornost).
Freed cells: the cells round Arnor Lane the homes held are now empty. (220,-4) and (218,-4) are filled by the window's
vacated masses (closed buildings standing in a cell a room of the frame left, MapWindow.build_mass()), so the Great Hall's
and Garden Road's doors stand in a building front; (219,-4), (222,-4) and the south half of (223,-4) are open ground inside the
town's walls; the cells north of Garden Road (215..217,-3, 220,-3) and the Arnor Lane homes' row (220..225,-1..-2) were at the
town's edge and are simply gone. Closing the inner gaps would mean moving Guild Street's whole row (a MAPEDIT.72-style
compaction), not done without the user's word.
Focused checks / batch quick gate: see the branch's handoff.
Found refresh: not needed (hand spaces only; no bake: spaces are client side).
Visual acceptance: off-screen captures before/after (from above, rooms labelled) in storage/tmp/fornost-legendhomes/; the user's
look pending.

## Round 2: one small house where there is room (the user, 2026-10-25)

Request: the user, verbatim, with a screenshot of a walled yard whose homes were only door arches in its walls: "Actually What
I wanted to say about legendhomes - just doors looks dull, when there IS place for the houses. Like on the screenshot. Just one
"house" icon would be fully enough. It may still be an instance. Also the same applies to rivendell."

Edit: a display rule for every legend home, not data (tools/found_gd/layout/layout_placement.gd: legend_house(), LEGEND_HOUSE = 0.6 cell):
where the cell across the side of the room it is entered from is free (no room, no footprint, not a face it climbs to, not
inside a miniature's frame, no hand fit), one small house (PortalIcon "house", the instances' house models, palette of the
room outside, its door to the room) stands in that cell against the side and claims it; the side keeps the home's door
(SpaceEntries.place_side_doors()); the home stays an instance, entered through that door. Where the cell is taken, or the way in
is up or down, it is the door or the hatch as before. Placing order decides between two homes wanting one cell: the first
placed gets the house, the other its door.
Result (the shipped layers): Fornost Erain 15 houses, 15 doors (Pedrag's, the Domed Chamber's, Radar's, Razputin's, the Arnor
Park tower's, Ticar's and others whose cell a street or another home's house holds; Khazdul's and the Baths' home are hatches);
Rivendell's frame 31 houses, 19 doors; the path over the Bruinen 6 houses; the treehouses (a miniature's frame) and the guilds'
stacks stay doors. The freed cells Fornost's homes left now mostly hold their houses on their own paved ground; the vacated
masses (closed buildings) still fill the rest of the holes.
Tests: tests/legend_home_smoke.gd's contract now has both cases (three synthetic homes with a free cell are houses claiming
that cell with a small model, one by a crowded street and the cellar keep the door and the hatch).
Captures: storage/tmp/fornost-legendhomes/houses/ beside the checkout, before (doors) and after (houses), Fornost's Arnor
Lane from above (near, wide, labelled) and obliquely, and Rivendell's residency street from above (labelled) and obliquely.
Still open for the user: the three larger Fornost choices (Khazdul's Dwarven Hall, the Arnor Park tower, the home over the
Thermal Baths) are kept as legend homes until the user says otherwise.

## Other cities (listed, not changed)

Rooms named for a person in the rules' city spaces, not in a legend home (tools: rooms_where.gd --spaces, a possessive-name
pass; homes with plain names are not caught):
- Bree (space:bree): 8 likely one-room homes: 117684 Clint's Small House, 117691 Harry's Manor, 119384 Sonlayr's Hall, 119385
  Cebol's Shelter, 119401 Gilgamel's Sanctuary, 119462 Sapo's Smial, 119479 Scylhiun's Shelter, 119755 Theilthol's House;
  unsure 117687 Seer's Lodging (with a cemetery and crypt behind); public: workshops, Ranger's Retreat, Curlybraid's Beauty Salon.
- Grey Havens (space:the-grey-havens): likely 3 homes, about 6 rooms: Armazac's (1761 Armazac's Entrance, 1762 Laboratory,
  1777 Armazac's Home Sweet Home), 101436 Doyok's Sanctuary (with 101438 Sihir's Winery, 1694, 1695 round it), 119419 Limp's
  Serene Garden; public: Cirdan's Home and Private Spring, the Ranger's Home (a trainer), shops.
- Tharbad (space:tharbad): none by name.
- Rivendell: left as the user placed them on 2026-10-18: 8054 Naril's Chambers, 8063 Naril's Library, 8065/8066 Magnolia's
  rooms, 96872 Magica's Beautiful Gazebo, 110004 Eur's Chamber, 110005 Cashel's Entwined Cottage.

## Status (2026-10-25, round 3, partial: stopped for budget)

The user, verbatim: "Oh, no. I did not mean the cottage houses. I mean the normal city roofed houses"; and "In rivendell the
houses are also not of elven architecture. They should be just like the rest of elven roofed houses".
Done: the house is no longer the PortalIcon cottage. src/runtime/rooms/legend_house.gd (LegendHouse) builds the town's own roofed
house filling the free cell (LEGEND_HOUSE = 1.0): walls of the entrance room's wall kit under a roof (elven walls in
Rivendell show), the street's palette, and a MapRoof lid; LocalSpaceRoot.configure() builds it for a legend_house record.
legend_home_smoke updated (walls and one lid, no icon) and green before the last one-line change (the lid's anchor is now the
street room). Captures (not labelled): storage/tmp/fornost-legendhomes/houses2/after-*.png.
Left: (1) Rivendell's lids are still thatch/shingle/slate, not the elven roof: MapRoof.is_elven() reads place_culture() of
the anchor, and Rivendell's street rooms have no area. Next step: pass the street's culture in the lid's cluster
(WallKitRule.culture_of(street.materials, street.culture)) as `"culture"`, and have MapRoof.choose_covering() take
`cluster.culture == ELVEN_CULTURE` as elven. (2) Check Fornost's look in houses2, label the captures, run quick_gate
(legend_home_smoke, editor_help_smoke, hand_edits_hold_smoke, local_spaces_smoke, big_places_smoke, scripts_compile).
(3) The three bigger Fornost choices (Khazdul's hall, the Arnor Park tower, the Baths' home) still wait for the user.

## Round 3 finished (2026-10-26): Rivendell's elven lids

Edit: src/runtime/rooms/legend_house.gd passes the builders' culture to its lid as the cluster's `culture`; MapRoof.choose_covering()
takes `cluster.culture == ELVEN_CULTURE` as elven beside is_elven(). The culture is the street's (its readings' over its
area's region's, WallKitRule.culture_of()), else the town's (LegendHouse.town_culture(): the first culture an area or region
states among the rooms of the street's frame). Several Rivendell residency-street rooms (101332, 101334, 101336) have no area
and no reading, so the town fallback is needed there. Where the home's entrance room has no `wall_kit`, the walls take the
builders' roofed kit (WallKitRule.kit_for(): elven_house in Rivendell; nothing for Fornost's numenorean or empty streets, so
Fornost is unchanged). LegendHouse is in the rooms layer (tests/architecture_layers.txt, new on main).
Result: every one of Rivendell's legend houses resolves elven (27 checked by a temporary print in a capture run); Fornost's
look is as round 3 (thatch, shingle, slate by the area; plain walls).
Test: tests/legend_home_smoke.gd: the river house's street says `culture: elven` with no area, and its lid is elven; the
other houses' lids are not.
Captures (off-screen, labelled): storage/tmp/houses2/ on the Arch desktop, rivendell-top, -oblique, -wide and fornost-top-near,
-top-wide, -oblique (`*-labelled.png`; raw/ the unlabelled ones).
Seen, not changed: the Rivendell keep's own house model (the brown pyramid lid by 8045) is not a legend house; the doorway
arch of street room 101332 is the street's dark stone, as that street room has no culture of its own.
Waiting for the user: the three larger Fornost homes (Khazdul's Dwarven Hall, the Arnor Park tower, the home over the Thermal
Baths); Bree's and the Grey Havens' homes (listed above), not started.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
