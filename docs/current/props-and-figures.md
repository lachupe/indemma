---
status: current
checked: 2026-12-26
---
# Props and figures

What stands in a room besides its walls: props read from the map's own words, from readings and from a hand; the
region's seeded accents; portal models; and the room's people. How each is chosen, where it stands and how high.
The ground they stand on is in [ground-and-ways.md](ground-and-ways.md).

## File map

| Path | Role |
|---|---|
| `tools/found_gd/rooms/room_props.gd` | `RoomProps`: the engine that turns a room's name, contents, flags and prose into props by the rules |
| `data/props/rules.json` | The rules (`rules`), the kinds (`kinds`: pieces, `place`, `footprint`, `max`), `limits`, `loadflags_off` |
| `src/shared/map/map_overlay.gd` | `room_props()`, `room_items()`, `collect_items()`, `stale_edits()`: the layers merged into items |
| `src/runtime/rooms/room_seeding.gd` | `RoomSeeding.seeded_items()`: the region's accents, drawn from the terrain's generator |
| `src/runtime/rooms/people_floor.gd` | `PeopleFloor`: the floor the room's people stand on, from the bake's record |
| `src/runtime/rooms/prop_laying.gd` | `PropLaying`: a room's furniture laid in steps, each item in its slot (`MapProps.build()` runs them all at once) |
| `src/runtime/rooms/map_props.gd` | `MapProps`: footprints and building each prop's own nodes |
| `src/runtime/rooms/floor_route.gd` | `FloorRoute`: the shortest way on a floor that ends in a drop, and over to the next room |
| `src/runtime/bodies/object_view.gd` | `RoomObjectView`: the procedural shapes no pack supplies (well, hearth, bed, bridge decks, mine cart ...) |
| `src/runtime/ground/placement.gd` | `Placement.place(node, spot, footing)`: the one placement for everything on the land |
| `src/runtime/rooms/prop_arrangement.gd` | `PropArrangement`: how many of a thing the words say, and how they stand (columns) |
| `src/runtime/rooms/prop_filling.gd` | `PropFilling`: several tables or benches said to fill the room or hall stand in even rows over its floor, whatever its text says of the walls |
| `src/runtime/rooms/prop_detail.gd` | `PropDetail`: which pieces cast no shadow and fade with distance |
| `src/runtime/world/model_footing.gd` | `ModelFooting`: the footing of every portal model |
| `src/runtime/world/room_occupants.gd` (+ `_floor`, `_crowd`, `_fight`, `_party`, `_bodies`, `_departure`, `_hints`) | `RoomOccupants`: the room's people around the player |
| `src/runtime/features/container_view.gd` | Containers from MUME's live object list (`MMapper.Room.Contents`) |
| `src/runtime/rooms/prop_tooltip.gd` | Names the prop under the mouse (never its evidence: that is the room's details', ADR 0226) |
| `src/shared/rooms/nature_kit.gd`, `src/runtime/rooms/town_kit.gd` | The pack pieces kinds are made of (`NatureKit` names, `TownKit` pieces) |
| `data/overlays/readings.json`, `data/overlays/regions.json` | Shipped layers: hand readings, region accents |
| `bake/props/` (`transform_props.py`, `decide.py`, `word_rules.py`), `tools/props_census.py` | Release step `props`: decides every room's props from its reading and the word rules into the store as pieces (FEAT.126, FEAT.606); no props layer is written or committed; counts of props over a map |
| `tools/figures_ground_probe.gd`, `tools/figures_ground_capture.gd` | Where the room's people stand against the drawn ground |
| `tools/battle_line_capture.gd` | Pictures of staged fights in lines: 13 against 13 with the player behind, hit and rescued, and three sides |
| `tools/corpse_capture.gd` | Pictures of a wolf, an orc, a magpie, a troll and a bear alive, killed, listed as corpses, and after leaving and coming back |

**Variants (`any`).** A kind's piece may name several models (`any`), one standing per room, slot and piece by a stable hash.
An entry is a name or `{"piece": NAME, "culture": [...], "state": [...]}`; the item's culture (its own, else its room's things'
people) and baked `state` (whole, worn, ruined, broken; none is whole) keep the entries whose tags match (a tag left out matches
anything), and where a tagged entry matches only the tagged ones that match are kept (`PropLooks.matching_models()`); then the
hash picks. A list without tags draws as it always did.

## Where props come from

A room's props are items (`MapOverlay.room_items()`), in the order `MapProps` builds them. Each item has `id` (its
source and ordinal: `OverlaySchema.ITEM_KINDS` baked, reading, list, hand, seed, exit, spot, slot), `prop`
(`kind[:appearance][@side]`, or a piece for a seeded accent), `origin` (`OverlaySchema.ORIGINS`: words, reading, hand,
seeded, flag; or listed), `evidence`, `authored`, `by_hand`, and `at`, `facing`, `scale` where known.

The layers, lowest first:

1. **The props** (the `props_room` pieces of release step `props`, `baked_props` per room; ids `baked:<prop>#n`), unless the room's own entry
   has `props`, which replace it. `bake/props/decide.py` decided every room's props once, from its reading and the readings'
   features (the word rules place nothing in a read room; only the game's HERB flag still places herbs). The client draws
   the layer and decides nothing: a room the layer does not hold has no props (FEAT.126 Q3), and the word rules are not run
   at run time (the word rules run only in the bake, `bake/props/word_rules.py`).
2. **Readers' corrections**: the `add` of `readings.json` puts a kind beside the layer's, replacing one of its kind (a span
   replaces any span). Doorways (an archway, a portcullis, builder `opening`) are read through `MapOverlay.opening_on(room,
   side)` by `EdgeWays` and `BarrierOpening` alike.
3. **Hand**: a room's `props`, `add`, `hand` (props a hand placed), `suppress` (kinds removed, accents too), `remove`
   (one item by id), `place` (where an item stands), `curated` (the room's entry was edited by hand).
4. **Seeded accents** (`RoomSeeding.seeded_items()`): at most two pieces of the region's accents, drawn in the
   terrain's own order so nothing the terrain scatters after them moves; they come last, so every other item keeps its
   ordinal.

Rooms are keyed `mume:<server id>`, or the map-file id for a room with none. A hand's change that now names another
item (a bake changed which chest is `baked:chest#0`) is not applied and is reported by `stale_edits()`, using the
items' fingerprints. The switch "Props from the map's words" is gone with the run-time word rules.

## The word rules

`RoomProps` runs the rules of `data/props/rules.json` in order of trust: what the room is called, what was seen standing
in it (one prop per line of saved contents), what the mapper flagged (load and mob flags), then what the prose mentions.
Patterns match lower-cased text with whitespace collapsed. Rule keys:

- `name`, `contents`, `description`, flags: what is matched; `props`: what a match earns;
- `indoor`: `true` for built or underground terrain (INDOORS, TUNNEL, CAVERN, CITY), `false` for anything not INDOORS,
  TUNNEL or CAVERN; a CITY room satisfies both;
- `not`: words that veto the rule; `requires`: words that must also be there; `unless`: kinds that make it redundant;
- `landmark`: a name rule skipped where the name puts the thing elsewhere ("Hills south of the Cairn");
- `appearance`: one word of the evidence carried as `kind:appearance`.

A contents line about what someone wields, holds, carries or wears is skipped. Flags listed in `loadflags_off`
(TREASURE, ARMOUR, WEAPON, EQUIPMENT, FOOD) earn nothing; a rule with words still fires on them. A room earns at most
`limits.max_props` (6) props and at most a kind's `max` (else `limits.max_same`, 2) of one kind; later rules lose first.

**Sides.** A `sided` kind (an archway) takes each compass side its clause names where the room has an exit there:
`archway:worked@south`, stood in that side's opening; the lower-numbered of the two rooms builds it. A doorway kind
(`RoomProps.DOORWAY_KINDS`) whose words say it leads somewhere is the doorway of a way out (`doorway_side()`): on a side
with no door it stands in the opening, where the exit has a door the door draws it, and where no side settles it, it is
left out. Any other kind takes the side a placing phrase gives it (`PLACED_PATTERN`: "to the south", "the western
wall"), as `kind@side`.

**Forests** get a second reading (`derive_variant()`): the trees the words name choose the wood's look; equal evidence
keeps the region's default.

## Where a prop stands

`PropLaying` places each item by its kind's `place`:

| Place | Where |
|---|---|
| `wall` | Against a side the map closes (`WALL_SLOTS`, `WALL_INSET`/`ROUGH_INSET` in); its middle kept for altars, thrones, hearths, beds; `closed_only` kinds never on a side with a way out |
| `quadrant` | One of the floor's four quarters (`QUADRANT` 4.7 from the middle) |
| `corner` | Well into a corner (`CORNER` 6.3); with `between_trees`, the corner-most gap between trunks (`gap_slots()`) |
| `approach` | Beside a way in (`APPROACH`, `APPROACH_ASIDE`) |
| `edge` | Anywhere in the band along the edges (`EDGE_NEAR`..`EDGE_FAR`) |
| `center` | Under whoever stands in the middle (a rug) |
| `span` | The room as a deck: a bridge, `bridge_cross`, `drawbridge` |
| `water` | On water (`water_slot()`, `moorings()`): a boat afloat |

A standing piece at a side of stone keeps its whole footprint in front of the wall's inner face, half a unit in at the
room's drawn size (`wall_backs()`, FIX.1424). The bake's plan and the game's search ask the same function, so a baked
place is the drawn one; what hangs keeps to the wall's line, and a hedge, rock or fence line keeps `ROUGH_INSET`.

A kind with a `length` (a wagon, a mine cart, a clothesline) stands lengthwise along a side in a corner square. A hand's
`at` and `facing` win (`pinned_slot()`). Nothing stands in the middle or the approaches, where the player and the mobs
are staged; props keep out of the scatter already placed (`occupied()`), out of each other's footprints (`MARGIN`), the
stairwells (`in_stairwell()`), a space's footprint and the room's roads. Placement is seeded from the room's stable
identity, so it is the same on every machine and after a reimport. Props are added after a room is built, so with them
off a room is as it was.

`PropArrangement.read()` counts what the words say of columns and pillars (`plural`, `count`, `kind`: flank, corners,
rows, walls, ring, centre) and `spots()` lays them out; a singular with no place keeps the kind's own slot.
A place word counts only in the thing's own clause (FIX.1389: "pillars hold up a vault, with a sun in the middle" puts the sun
there, not the pillars). `clauses()` cuts the sentence at punctuation, at "while", "where" and "but", at "and" before a new subject
and at "with", unless a participle governs it ("lined with pillars") or the thing's verb follows ("pillars with carved heads line
the walls"). Only where the own clause places nothing do its neighbours count: a bare place phrase ("in the middle, a ring of
pillars"), a phrase that goes on about the thing ("standing along the walls") and, for a clause starting with "where", all before
it. A reading's `where` is about the thing alone and is read whole (`place_of()`). Still misread: a comma between adjectives ("the
high, arched walls"), a second noun joined by "and" without an article, and a place of what stands between the pillars.

**A place the words state is evidence** (the user, 2026-10-03: the Orkish Camp's lumber "against the northern wall" stood
elsewhere). A prop read from the words keeps their place: a compass side becomes its side (`kind@north`); a corner, the back,
the centre or "beside X" becomes the nearest slot the system has. Where no slot can say it, count and report it, never place
it elsewhere silently; a check compares the drawn spot with the quote. An opening the words say leads somewhere is that
exit's doorway (ADR 0038).

**Seeded furniture only where it belongs** (the user, 2026-10-03, Felak-Azan): wooden furniture that no room's words ask for
(accents, load flags, scatter, defaults) is seeded only in shops and guilds, and at most a very sparse piece in a city room
that would otherwise be bare; never across the walking line, an exit or, outdoors, the four metres straight in from a doorway (`ActiveArea.on_doorstep`). Furniture read from the words keeps its place.

A kind's pieces are `NatureKit` pieces, `RoomObjectView` shapes (`procedural`), or a `TownKit` piece (`town`) with the
pack piece that stands in where the town pack is not installed. `RoomObjectView` models each shape with its front at
local +Z. A span's deck is `WayShape.deck_width()` across; its words pick planks, stone or marble, rope, logs or iron.
A bridge room builds no walls at its sides, and the land runs on under its deck ([ground-and-ways.md](ground-and-ways.md#bridges-and-rivers-under-them)).
A boat afloat lies on the room's own water or across a side on the water there, never on dry land.

## How high: Placement

Everything placed on the land goes through `Placement.place(node, spot, footing)`; `spot()` gives the ground callable
(`GroundHeight.at()` through the node's frame, `Placement.under_ground()`), the stand area and the level. Footings:

| Footing | For | Height |
|---|---|---|
| `LEVEL` | Buildings, huts, towers | Level on the highest ground under the footprint, `LEVEL_SINK` into it; a foot down to the lowest |
| `INTO_FACE` | A cave's mouth, a gate or door in a face | The floor of the room it is entered from, back in the face |
| `SLOPE` | Rocks, scatter, props of the open | On the ground under it, leaning to the slope where asked |
| `STAND` | Mobs, players, items | Inside the stand area (`PlateRim.clip_slot()`), on the ground |
| `EDGE` | Stairwells, doors, signs | At the stand area's edge (`GroundHeight.edge_point()`), facing the target |
| `HANG` | Ladders, ropes | At the height given (`GroundWays`) |
| `WALL` | Murals, wall art | At the wall's own seat |
| `SINK` | Earthen models (a barrow's mound) | At the footprint's level, sunk into the land, no foot |

What stands on water stands at least `WATER_CLEAR` over its surface. `place()` leaves its result in the node's meta
(`Placement.META`: footing, lift, low, high, level, foot). `MapProps` places a pinned or LEVEL frontage at the highest
ground and every other prop `SLOPE` at its slot's height over the room's ground.

**Portal models.** `ModelFooting.seat()` stands a free-standing model (house, hut, tower, village, town: `SET_INTO`
unless a face stands behind) `LEVEL` on the highest ground under its real footprint (its bounds on a 5 x 5 grid), with a
foot of rock (`FOOT_PIECE`) where it stands more than `FOOT_LEAST` over the lowest; a cave's mouth, a gate or a door with
rock behind goes `INTO_FACE`. A model standing on water is moved off it, up to `MOVE_LIMIT`, if no wider than
`OFF_WATER_LARGEST`.

**Detail.** `PropDetail` makes a whole prop no taller than `KNEE` and no wider than `SMALL_ACROSS`, and any piece no
bigger than `PIECE`, cast no shadow and fade out at the end of their range. `DrawReach` sets that range by the piece's
size on screen (Game > Graphics, small-prop detail). `INDEMMA_PROP_DETAIL=off` turns it off.

## Doors and climbs read from names and flags

The map has no per-exit look text; an exit has its direction, target, `doorname` and flags. A door's name usually says
what hides the way, not what it is built of: `MapPresentation.door_family()` reads it as growth, rock, wall, a piece of
furniture or a hanging, and only a named material (a wooden door, an iron gate) gets a frame and leaf. Flags:

- a way across a side MUME wants climbed (`MapPresentation.climb_side()`) is a scramble of rock, or of logs and stumps in
  a wood (`RoomExits.build_scramble()`), never a gap in a wall;
- NO_BLOCK, NO_BREAK and NO_PICK together (`MapPresentation.SEAMLESS_DOOR`) are a piece of the wall that turns flush,
  with no frame; a secret from one side only has a leaf and frame on that side alone;
- DELAYED doors swing slowly; RANDOM maze rooms get a thin mist along their sides (`src/runtime/world/maze_mist.gd`).

## Keeping and curating props

The props step decides what each room's words earn into the piece store (`props_room`, FEAT.606); no file holds them. A bake step reads the pieces (`bake/props/pieces.py`); a tool or test in a checkout reads the props the game draws, the release's `data/world/overlay.var` (`bake/props/released.py`). In the explorer, **Overlay >
Props in this room** lists what the room earned and why, The game changes no prop of a room: a change is a request (`#createticket`), applied by `tools/place_by_hand.py`.

Containers MUME lists in the current room are drawn by `container_view.gd`. Where the words already stand a chest
whose evidence is that very contents line, that prop is the container, marked observed while MUME lists it; nothing is
written to the overlay.

## The room's people

`RoomOccupants` draws everyone MUME reports in the player's room; `RoomChars` owns the facts. Everyone answering to one
keyword stands together in a group, running left to right as the player sees it, so the second from the left is
`2.<keyword>`. The room remembers each group's area, not anyone's own place: a kind that left or went to fight comes back to
its area, and newcomers settle off the areas left empty (the last `AREAS_KEPT` of them). A player who goes by his own name
(`RoomChars.goes_by_own_name()`) leaves no area. All areas are forgotten with the room and when the view changes. The groups spread over the part of the floor the player sees (`RoomOccupantsFloor.floor_spots()`: a
lattice `SPOT_PITCH` apart inside the floor's margin, within `EYES_LIMIT` in first person or the map's frame ahead in the
orbit view, off the camera's side of the player). A spot must be clear (`clear_floor()`) of the keepers' spots
(`ROLE_CLEARANCE`) and pass the room's one floor rule, `FigureFloor.allows()` (fact `figure.spot`, FIX.806), for a person
`PROP_CLEARANCE` wide: on a play zone, else on a bridge's deck, else on the people's floor
(`FigureFloor.on_floor()`), off what stands on the floor (`FigureFloor.taken()`), off the heap and the herbs while something
lies there (`GroundItemsView.lying()`; a keeper keeps off their places always, `taken()`), off the doors
(`FigureFloor.DOOR_CLEARANCE`) and the wells of the ways and a space's footprint (`RoomExits.in_stairwell()`). The mobs
where they in theory belong (`RoomMobs`) stand by the same rule, and a keeper at his counter stands where
`RoomSpots.counter_spot()` puts him for both; the live keeper's spot keeps off the doorways too (FIX.364). On a play zone a figure keeps half
its own width (`HALF_WIDTH` at its drawn size) in from the edge.

The people's floor (`PeopleFloor`, fact `people.floor`) is for people only: props, trees, cover and furniture keep
`RoomArea.of()` and `dressing_of()`. In an outdoor land room it is the floor the bake measured
(`people_floors.json`, [bake step 8p](bake-steps.md)), in the room's own units with the margin already in it. The view takes its record while it is built (`MapRoomView.people_floor`),
as a built view no longer holds the map. A record whose outline does not
hold the room's stand point (the road or the hand's spot), or that is smaller
than `LEAST_AREA` as drawn, is not used. Two rooms are left out that way (2026-12-27): 6964, whose
floor is 2.5, and 16294, whose road point lies 0.18 outside its floor; people there stand as before. Without a record it is the active area and its
ways. `FigureFloor.in_middle()` stays today's area, on that floor, and
`RoomArea.hold_in()` keeps the player in today's area and then on the floor. Bystanders fill today's area and its ways
first; the rest of a measured floor is taken at full size and spacing only when they do not all fit there, before anyone
stands closer or smaller. A fight may use the whole measured floor from the start.

A record with `"open": true`, in `people_floors.json` or on a play zone, marks a floor that ends in a drop (FEAT.924). Its outline is always
the floor, however small it is and wherever the room's middle lies: there is no fall back to the wide circle, and whoever would stand off it
stands at the nearest place on it. The walk keeps to it too (`FloorRoute`, `src/runtime/rooms/floor_route.gd`): a step goes round the inner corners
and crosses to the next room where both floors reach the side, and the room's people walk in, out and about the same way. A side the outline
does not reach is left from the outline's nearest point. Every stop lies on the floor of its own room; where two floors meet at different
heights the figure steps from one to the other at the side. Quick steps keep the whole unfinished way, and a step between two ordinary rooms in it
keeps its road or doorway. A Shift step is taken only when its whole line lies on the floor, so it cannot cut an inner corner; from a place off
the outline the line counts from the nearest place on it, and a step that does not reach the floor goes only nearer to it. Rooms without the
mark stand and walk as before. Step 8p writes the mark for the rooms of `open_floors` in `data/overlays/play_zones_hand.json`.

The heap comes to be known after the people: MUME's position of a room comes first, its `MMapper.Room.Contents` later.
The first listing since the room was entered lays the heap under the crowd as if it had lain there all along, so whoever
stood on its place stands clear of it at once; a thing that comes to lie there later (`MMapper.Char.Item`, a later look)
makes them walk aside (`RoomOccupants.take_listing()`, fact `crowd.listing`). The player's figure is never moved.

Everyone fits on the floor (FEAT.757, fact `crowd.spacing`): `RoomOccupantsCrowd.lay_out()` lays the whole room, those
fighting, the group and the riders with the rest, at a level, and takes the first level at which everyone has a legal
place of their own. Level 0 is full size and spacing, so a room with few people is never touched. The first `TIGHT_LEVEL`
levels bring people closer, down to `TIGHTEST`, and bring the floor's margin in from `WALL_MARGIN` to `HALF_WIDTH`, so a
narrow deck gets as many files as its width takes. At the tightest the crowd also takes the floor out of sight, behind the
player and past the picture, after every place in view (`spare_spots()`). Every level after that draws everyone smaller by `SHRINK_SHARE`, as far
as needed (`LAST_LEVEL` bounds the search, which doubles its step and then halves it). `RoomOccupants.unit()` is the
measure: reach, the pairs' gap, the rows and every clearance are taken in it, so a fight looks the same, only smaller.
Arrivals keep the level while everyone fits. It goes back down only once a quarter of the largest crowd it held has left
(`crowd_most`); without that, one person coming and going at the edge would change everyone's size each time. When the
level changes, each person takes the free place nearest the old one. A floor with no legal place at all is laid at full
size, and whoever has none stands on the player's own place, never outside the playable area.

The drawn size (`crowd_shown`) eases to the laid one over `SHRINK_SECONDS`. The player shrinks with the rest, and
`Walker.fit_to_room()` passes the same factor to the camera (`room_scale`), in and out of a fight, so people keep their
size on the screen. The player's own zoom is kept, in the same measure (`CombatCamera.follow_scale()`).

At most `RoomOccupants.DRAWN_MOST` figures are drawn, whatever the rings hold (`SLOT_COUNT`). `RoomOccupantsDrawn` alone decides who (fact `figure.drawn`): `settle()` runs after every
arrival, change, departure and restated Set, and gives whoever is listed and has no figure one as soon as there is room.
When not all fit, `chosen()` takes in this order (`by_claim()`): the player's own mount, target and opponent (`TargetState`) and
whoever fights the player; the player's group and followers (`GroupFrames.party_figures()`); those already drawn who fought the
player in this fight (`fought`, forgotten when nobody fights the player); the others already drawn; then MUME's order. A rider
and its mount are taken together or not at all. It is asked again when the target, the opponent or the group changes. A newcomer walks in; one drawn late
fades in at its place (`figure_drawn`), and one that makes room fades out. `undrawn()` counts those listed
without a figure, and the room card says it under the people ("+8 more", `InfoBar.show_undrawn()`) until all are drawn.

A keeper stands on his role's spot (`NotableMobs.default_spots()`, `RoomSpots.keeper_spot()`): in front of his
counter or at the far side, always where the view shows him (`RoomOccupantsFloor.keeper_seen()`: on the map ahead along
the camera's look within `KEEPER_MAP_FAR` and `KEEPER_MAP_SIDE`, whichever way the player faces), off the ground's heap
and herb patch, which keep off the player as the camera looks (`GroundItemsView.marker_places()`, FIX.347); a keeper
at his counter stays there anywhere in the picture clear of the bottom bars. A click on the player's own figure
(`FigurePick`) is picked after the heap's pictures and before the heap and the room, and does nothing.
`FigurePick` says which standing figure a screen point is on, for the room's people (`RoomOccupants.figure_at()`) and
the player's own (`CommandRunner.own_figure_at()`). `drawn_height()` is the figure's height before its own scale
(`EntityView.figure_height()`, the creature catalogue's for its kind and size words; a person's otherwise), and
`score()` is 0 on the figure's middle line on screen, 1 at the edge of what still counts (`BODY_SHARE` of its height to
either side, at least `reach` pixels), and `INF` where it is hidden, gone or behind the camera.

A place once given is kept while its holder stays; whoever moves walks.

**The battle line** (FEAT.756, facts `fight.side`, `fight.line` and `fight.knot`). A fight is laid as lines. `RoomOccupantsLine` decides
two things about everybody in it, and `RoomOccupantsFight.fight_places()` only finds the places:

- **Side** (`camp_of()`): the player's company is ours. Working outwards along the blows (`settle()`), whoever fights
  the company or is fought by it stands opposite and whoever fights one of those stands with us, whatever
  `FightSides.whose()` says of him, so an ungrouped ally's charmed troll fighting an orc stands on our half; where the
  company is not in the fight, a blow between two of different known sides settles it the same way
  (`by_known_foes()`). Sides settled so stay while the fight lasts, also after that blow has run out (FIX.1728), until two
  on one side trade blows, somebody turns out to be of another known side or the company joins in: then they are worked out
  anew (`still_settled()`). Somebody whose name is lost keeps his last known side for the fight (`names_changed()`); a
  mark taken back counts at once (`forget_sides()`). With neither, the known sides decide. Without the company, of two of
  one known side who hit each other the lower id keeps his side and the other stands on the flank. Somebody of no known
  side stands opposite whom he fights; one who trades blows with both sides is the third side, on a flank. Sides given
  without facts are worked out anew when the company joins in. Nothing depends on the order of the list. People of a known
  side who take no part stand in their side's back line; people of no side who take no part keep the crowd's places, off
  the lines.
- **Line** (`stands_first()`): in front whoever is being hit: somebody's `fighting` names him or a blow is aimed at him,
  and for `HOLD_MSEC` (10 s) after the last of either. Everybody else stands behind, whatever his class and whatever he
  does to others. A side where nobody is hit still sends one man forward (`leads`), so that a fight is within reach;
  the last one who stood in front stays that man while he is there and not rescued.
- **A rescue** (`rescued()`) puts the rescued one behind at once and the rescuer in front. With only one of the two
  known, that one moves. Whom the rescued one's attackers were still named as fighting does not count until MUME says
  something new of them. Without the text, `fighting` alone brings the rescuer forward and the rescued one falls back
  after the hold. A failed or refused rescue moves nobody.

The lines are laid round the player's own place, for he is not walked about: hit, he is part of his front line; not hit,
his front line stands before him and the back line's first row is his own, going on at both sides of him and behind him
(`field_by_player()`, `beside_player()`). A fight he has no part in stands near its fighters, side on to him
(`field_apart()`). The two front lines stand a weapon's reach apart (`FULL_REACH`, `SADDLE_ROW` round a mounted player).
Between a front line and its back line lies `LINE_GAP`, wider than between the rows of a line (`RANK_PITCH`), so that
who is being hit can be told. Where the floor is short this gap closes first, in the steps of `GAPS` (`line_gap()`,
`tries_of()`), then the spacing. Where even that is not enough the gap closes entirely, so that no gap is left between
the lines (`SHUT`), then the big bodies choose their places first (`JAMMED`); only then does everybody get smaller. Open
floor gives more room between the files (`file_of()`) and the rows (`rank_of()`) than the plain crowd's spacing; both
come down to it as the crowd closes up. The rows are wide and shallow and fill from the middle outwards, so both sides
stand on one axis through the player. A big body takes the room of its own width (`EntityView.body_width()`, read by
`room_of()` once its body has come) and comes after the small ones of its line. A third side stands in one group
(`place_flank()`, `together()`): on a flank, or on the free floor beside the lines where nothing is left beyond them
(`gather()`).

Who is linked by blows is one **knot** (`tie_knots()`, on the same `link()` and `strand()` the sides use): chains and rings
too, whoever hits whom. An aim counts for `HOLD_MSEC`, so a short pause unties nobody. The knot decides only where along
the lines people stand. Each knot has a band of files of its own with an empty file to the next (`KNOT_GAP`,
`spread_out()`), its two halves opposite each other, and within it everybody takes the place nearest across from whom he
hits and who hits him (`across_from()`). A knot keeps its band while its people stay the same, so a new target moves only
the knots concerned. There are no bands where all are one knot, on a narrow deck, or where the knots do not fit side by
side; the place across from the opponent still counts there.

On a narrow deck (`NARROW_WIDTH`) the lines run across it, one side to each end, at least `LEAST_FILES` abreast, a third
side beyond the enemy; only when it is full do the rows close up entirely (`PACKED`). A player who is hit at the very
end of a deck, in its last quarter (`Deck.near_end()`), with no room for his side behind him, has his line before him;
anywhere else everyone gets smaller instead. The enemy never stands behind him.
Somebody whose line and side did not change keeps his place (`keeps()`), so hitting, disengaging and one more coming or
leaving move only those whose row changed. Every place, and that of the mount, passes `clear_floor()`; when somebody
finds none (`squeeze_in()`) or would stand before his own front row, the whole room is laid at the next level.

While nobody fights, the player's group stands to one side and the followers on the other, marked with a ring
(`party_places()`); a hand's crowd spot puts them in rings round it (`RING_SLOTS`, `RING_RADIUS`). Heights come from the
drawn ground: `ground_field().stand_y()` (`GroundField`), refreshed by `settle_heights()`; a figure's own stand goes
through `Placement` with `STAND` (`EntityView`). Figures in water swim at the water's surface.

## Contracts

1. Every prop keeps its reason: `origin` and `evidence` on its item and its node (`MapOverlay.room_items()`,
   `MapProps.build()`), shown in the room's details (`RoomDossier.props()`), never in a hover (ADR 0226 as amended).
2. Derived props never win over an author: a room's own `props` replace them, `add`/`suppress`/`remove`/`place` edit
   them (`MapOverlay.collect_items()`).
3. Placement is deterministic, seeded from the room's stable identity (`MapProps.slot_seed()`; `tools/room_fingerprint.gd --against` proves a refactor keeps it).
4. No placed thing's y is written outside `src/runtime/ground/placement.gd` (`tests/architecture_smoke.gd` rule
   `placement_y`, allowances in `tests/architecture_allowlist.json`).
5. What `Placement.place()` stood on the land is where its footing says, against `GroundHeight.at()` through the
   node's real transforms (`tests/placement_contract_smoke.gd`).
6. Props keep out of the middle, the approaches, the ways' wells and each other (`PropSlots.find_slot()`,
   `tests/props_smoke.gd`). Indoors the floor is the room's whole play area, so only a kind row's `off_stand` keeps its
   pieces off the figure's spot there (`tests/props_rubble.gd`).
7. Mobs are never props; a contents line on a mob's gear earns nothing (`RoomProps`).

## How to verify

| Test | Checks | Tier |
|---|---|---|
| `tests/props_smoke.gd` | Rules on synthetic rooms, layering, placement in rendered fixtures; with `--map` the whole map; `--capture` pictures | map |
| `tests/props_seeding_smoke.gd` | Every room's props asked under the shipped layers; seeded accents drawn and held by room_items(); `--dump` for tools/props_census.py | map |
| `tests/placement_contract_smoke.gd` | The footing contract over the Misty block and random rooms | map, `timeout=2400` |
| `tests/arrangement_size_smoke.gd` | Column spacing around synthetic walls, rows and rings | fast |
| `tests/containers_smoke.gd` | Live containers | map |
| `tests/crowd_smoke.gd`, `tests/group_figures_smoke.gd`, `tests/figure_pool_smoke.gd` | The crowd's places and groups | fast |
| `tests/crowd_smoke.gd` (`measured_floors()`), `tests/test_people_floor.py` | The people's floor, in the game and as baked | fast, Python |
| `tests/crowd_smoke.gd` (`battle_lines()`), `tests/fight_wells_smoke.gd`, `tests/combat_smoke.gd` | Sides, lines, the hold and a rescue | fast, map |
| `tests/occupant_spots_smoke.gd`, `tests/occupant_bodies_smoke.gd` | One figure to a keeper's spot, bodies | fast |
| `tests/figures_ground_smoke.gd` | Figures on the drawn ground | map |
| `tests/test_props_bake.py`, `tests/test_props_step.py` | The props decisions: precedence, closed outcomes, doorways; the step's pieces, freshness and registration | Python, `python3 -m unittest` |

Tiers are in `tests/tiers.txt` (an unlisted test is map). A worker runs the changed tests through `tools/quick_gate.sh`;
the verifier runs the tiers.

## History

- `git show docs-archive-d6:docs/props.md`
- `git show docs-archive-d6:docs/map-variety-plan.md`
- `git show docs-archive-d6:docs/room-content-survey.md`
- `git show docs-archive-d6:docs/figure-placement.md`
