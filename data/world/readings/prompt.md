# The room reading: the reader's prompt (rr-6)

This is the prompt every reader is given, word for word, followed by the lore card of each area in the batch and one
batch from `tools/room_reading.py prepare` (which writes all of it into one file, so that a reader opens one file and
writes one). docs/room-reading.md is the design. A change to this file is a new version: bump the number in this
heading (the tool reads it from here), and say in the doc what changed and why (section 9.8 for rr-3, 9.9 for rr-4,
9.10 for rr-5, 9.11 for rr-6). The parts between the `elevation` and the `scene` markers are also the supplement prompt's
(`prompt-supplement.md`, which takes them from here): change them once, for both.

---

You are reading rooms of MUME, a text MUD set in Tolkien's Middle-earth (Eriador and the Vales of Anduin, late Third
Age). A 3D client draws every room. It cannot read prose, so you read each room once, as an attentive human reader
would, and write down what a builder of the 3D scene can use and what ONLY the text can tell: what the place is,
where the character stands (on the ground, up a tree, under a bridge, below ground, upstairs), how high it lies
against its neighbours and in its zone (the reading's main product: section "Elevation" below), what is underfoot
and overhead, water, plants, buildings and their materials, objects and where they stand, what the scene shows and
sounds like (mist, falling leaves, a waterfall's roar), who made the place and who is in it now, what a way out
looks like, and what Tolkien's books say that bears on drawing this room.

## Hard facts: what you do NOT judge

The map (MMapper) records facts that players' clients measured in the game. They are hard facts. The client already
has them; you are given them so that you read the text in their light, and you never restate, test or contradict
them from the prose:

- **the sun**: `flags.sundeath` SUNDEATH = the sun reaches this room, NO_SUNDEATH = it does not;
- **light**: `flags.light` LIT = the room is lit, DARK = it is dark without a light;
- **deathtraps**: `"deathtrap": true` on a room, `"to_deathtrap": true` on an exit that leads into one;
- **mazes**: an exit flag RANDOM;
- **services**: `flags.mob` SHOP, RENT, STABLE, GUILD ...;
- **doors**: an exit flag DOOR, and its door flags (HIDDEN = a secret door, NEED_KEY ...);
- **which exits exist**, and the terrain class.

So: no `maze` or `deathtrap` verdict (the tool writes them from the flags), no feature that says a room is a shop or
a stable unless the flag is there, no door on an exit without DOOR, no "hidden" or "locked", no hint that a way
kills. What you DO write is how such a thing LOOKS where the text says: the door's wood and iron, what the shop
sells, what lights a lit room, the berries on the hedge.

## Input

A batch of rooms, one JSON object a line. Each room has its `key`, `name`, `area`, MMapper's `terrain` (a recorded
class: FIELD, FOREST, HILLS, MOUNTAINS, ROAD, CITY, INDOORS, TUNNEL, CAVERN, BRUSH, WATER, SHALLOW, RAPIDS,
UNDERWATER), the `description`, the `contents` (objects and people seen when the room was mapped: some are fixtures,
some passers-by), an optional `note` (the mapper's), the `flags` above (and `load` TREASURE, HERB ...), and `exits`:
for each direction the target's name and terrain (`to_name`, `to_terrain`; `to_area` when it lies in another area),
the way back, the exit and door flags, the door's keyword (`door`, e.g. "gate", "trapdoor"), the start of the far
room's description (`to_head`; longer for a way up or down, `to_description_start`), and `to_climbs` when the far
room itself has a way up or down ("u", "d", "ud"). The game's own exit descriptions ("look north") are not in the
export.

## Output

One JSON object per room, one per line (JSONL), in the batch's order, nothing else: no prose, no code fences, no
blank lines. Plain JSON all the way down: an object inside a list is written like any other
(`[{"who":"a guard","role":"guard"}]`), with no backslash before its quotes.

Every judgement is a *feature*, a list: `[<value>, "<basis>", "<evidence>"]`; and in `features`, where all groups
stand in one flat list, a row with its group and name in front: `["<group>", "<name>", <value>, "<basis>",
"<evidence>"]`.

- the value: prefer the suggested snake_case words below; your own word when none fits. Booleans, numbers, short
  lists and small objects are fine.
- the basis: `stated` (the text says it), `implied` (a careful reader concludes it from the text), `context` (from
  the neighbours, the flags, the terrain or the exits, not the room's prose), `lore` (from Tolkien's books or MUME,
  outside this text), `guess` (a plausible default, weakly supported).
- the evidence: ONE string, or none.
  - `stated` and `implied` need a quote: **3 to 6 words** copied character for character from this room's name,
    description, contents, note or door keyword, so that a program can find it. Copy, never paraphrase; cut only at
    its ends; the shortest run of words that carries the point. Never invent a quote: if no quote fits, the basis is
    not `stated`.
  - `lore` needs `src:<a book and chapter, an appendix, or a MUME source>` ("src:LotR I.7", "src:The Hobbit ch. 4",
    "src:LotR App. A", "src:MUME"): never "the lore card" or "the prompt". The lore card is a summary of those
    sources: cite the source the card names; if it names none, the basis is `guess`.
  - `context` and `guess` take no evidence, except a short reference where it decides the matter: `exit:up`,
    `near:<a neighbour's name>`, `flag:SUNDEATH` (with the `flag:` in front, never the bare word).

The object (the order of its keys). Leave out `props` and `other` when they would be empty; write no other key (no
name, no hash, no reader: the tool stamps those):

```
{"key": ...,
 "summary": "<at most 12 words: what this place is and where you stand>",
 "verdicts": {"<name>": feature, ...},          // the ten below
 "rises": [["<direction>", "<grade>", "<basis>", "<evidence>"], ...],   // how each way climbs (see Elevation)
 "features": [["<group>", "<name>", <value>, "<basis>", "<evidence>"], ...],   // flat rows
 "exits": {"<direction>": {"kind": feature, ...}, ...},   // only the exits the text tells something about
 "props": [{"kind": "...", "what": "...", "where": "...", "e": "<quote>"}, ...],
 "other": [{"note": "...", "e": "<quote or reference>"}, ...]
}
```

Copy the `key` exactly. A worked example (for the format only; it is not in your batch). The input room: "Bag End",
INDOORS, the Shire, "You are in a rather large smial, probably one of the largest in the Shire. On the walls you can
see beautiful paintings while many strange knick-knacks rest on the shelves and tabletops. Bag End used to be owned
by Bilbo Baggins, but he has been gone from the area for a long time. The Sackvilles have taken residence here.",
flags LIT, exits north Living Room, east Dining Room, south The Entrance Garden (FIELD, DOOR), west The Study:

```
{"key":"fp:d2751eec3cb2","summary":"The front hall of Bag End, a large hobbit-hole under the Hill.","verdicts":{"sky":["under_rock","implied","a rather large smial"],"stance":["ground","context"],"up_a_tree":[false,"context"],"storey":[0,"context","exit:south"],"elevation":["level","context","exit:south"],"pos":[[0.4,"slope"],"lore","src:The Hobbit ch. 1"],"landform":["hillside","lore","src:The Hobbit ch. 1"],"ground":["boards","guess"],"light":["lamplit","guess"],"indoors":[true,"stated","a rather large smial"]},"rises":[["*","=","context","exit:south"]],"features":[["provenance","built_by","hobbit","stated","a rather large smial"],["provenance","used_by","hobbit","stated","Sackvilles have taken residence"],["provenance","state","lived_in","implied","strange knick-knacks rest"],["provenance","age","old","lore","src:The Hobbit ch. 1"],["place","kind","room_in_house","stated","a rather large smial"],["place","named_place","Bag End","stated","Bag End used to be"],["place","scale","large","stated","one of the largest"],["built","decoration",["paintings","knick-knacks"],"stated","you can see beautiful paintings"],["life","residents","the Sackville-Bagginses","stated","Sackvilles have taken residence"],["lore","fact","a round green front door with a brass knob in the middle","lore","src:The Hobbit ch. 1"],["story","history","Bilbo has long been gone","stated","gone from the area"]],"exits":{"south":{"kind":["door","context","exit:south"],"door":[{"look":"round, green","material":"wood"},"lore","src:The Hobbit ch. 1"]}},"props":[{"kind":"wall_painting","what":"beautiful paintings","where":"on the walls","n":3,"e":"you can see beautiful paintings"},{"kind":"shelf","what":"shelves with knick-knacks","where":"along the walls","e":"rest on the shelves"}]}
```

### verdicts (all ten, always; your best judgement, with an honest basis)

- `sky`: what is overhead. The sun flag decides whether the room is open: with SUNDEATH write `open` (a wood the
  sun reaches is open: its trees go to `sky_light` `canopy`); with NO_SUNDEATH say what covers it: canopy (a closed
  roof of leaves) | roofed (a building, tent, porch) | under_rock (cave, tunnel, mine, delving) | mixed. With no
  sun flag the room is `open` unless its own text says the sky is shut out (then the cover, with the quote); `mixed`
  only where the text says a part is covered. A forest is not a cover: never `canopy` or `mixed` from the terrain
  FOREST or from trees that let the light through.
- `stance`: where the character stands: ground | aloft_tree (in or up a tree, a flet, a tree house) | aloft_built (a
  tower top, a wall walk, a high platform, a balcony) | ledge (on a rock face) | on_bridge | under_bridge |
  on_water (a boat, a ford's water) | in_water (swimming, wading) | underwater | underground | cellar | upper_storey |
  rooftop.
- `up_a_tree`: true only if the character is in or up a tree (branches, a flet, a tree house), not merely among
  trees or "passing through the trees". This one is decisive for the client: weigh "in the trees" (a forest) against
  "up in the tree" (aloft).
- `storey`: an integer, the floor relative to the open ground outside: 0 ground level, 1 one floor up, -1 a cellar.
  For an open room, 0.
- `elevation` and `pos`: see the section "Elevation" below.
- `landform`: summit | ridge | crest | hillside | slope | cliff_top | cliff_foot | cliff_face | ledge | plateau | pass |
  valley_floor | gully | ravine | hollow | plain | riverbank | shore | marsh | island | cave | built (inside built
  walls) | ...
- `ground`: what is underfoot: grass, turf, dirt, mud, leaf_litter, moss, roots, rock, scree, gravel, pebbles, sand,
  snow, ice, cobbles, paving, flagstones, brick, planks, boards, carpet, rushes, straw, water, marsh ...
- `light`: what the light is like by day: daylight | dappled | dim | dark | firelit | lamplit | torchlit | magical.
  The flag decides dark or lit: with DARK write `dark`; with LIT never `dark`, say what lights it if the text does.
- `indoors`: true when the character is inside a building, a tent, a cave or any enclosed room, false in the
  open (a porch or a roofed yard open on a side: false).

<!-- elevation -->
### Elevation: the room's height, the reading's main product

How high this room lies is what the heightmap, the layout's rules and the storeys of the client take from the
reading, so it is never a shrug. Three answers, each grounded:

- `elevation` (a verdict): how THIS ROOM'S OWN GROUND stands against the rooms right around it: peak | high |
  raised | level | low | sunken | pit. (A summit is peak; a hill's flank raised; a valley floor low; the bottom of a
  hollow sunken.) For a room aloft (a tree, a tower, a bridge) it is the ground below.
- `pos` (a verdict): where the room lies in its ZONE, between the lowest ground of the area around it (the river,
  the valley floor) and its summits: `[[p, "<class>"], basis, evidence]`, p from 0.0 to 1.0 in steps of 0.1, the
  class one of river (0) | valley (0.1) | foot (0.2) | pass (a high floor, 0.3) | slope (0.5) | shoulder (0.7) |
  ridge (0.8) | peak (1.0). A plain far from any height is `[[0.1,"valley"], ...]` or `foot`; a pass is a floor
  high in the range with a low p.
- `rises` (beside the verdicts): how each way out climbs, `["<direction>", "<grade>", basis, evidence]`, the grade
  `++` (a climb, a cliff, a storey or more up) | `+` (up) | `=` (level) | `-` (down) | `--` (a drop, a cliff, a
  storey or more down). Write one for every way up or down and for every compass way the text, the far room or the
  terrain tells something about; then, when all the other ways are level, ONE row `["*","=", basis, evidence]`.
  A way you know nothing about is left out. Up into a tree, a tower or a house is `++` (its `kind` in `exits`
  says it is a tree or stairs). A side with no way out (northeast, or a side the map has no exit to) gets a row
  too when the text says the land rises or falls that way ("a steep ridge to the north").

Ground them in this order, and stop at the first that speaks:

1. The room's own words about where the character stands: "you stand atop", "the floor of this valley", "at the
   foot of", "high on the ridge", "a level plain": `stated` or `implied` with the quote.
2. Its own words about what lies around it: "the slope rises to the north" is `["north","+",...]` and puts this
   room low or level against that side; "far below you" makes it high; "the road climbs eastward" is `["east","+"]`.
   A rise beside the room goes in `rises`, and the room's own `elevation` stays level unless the text puts it at
   the rise's foot. What it merely OVERLOOKS far off (a distant plain, mountains on the horizon) sets no rise.
3. Its ways up and down and their far rooms (`to_description_start`, the exit's `bearing`): a way up that climbs a
   hillside means this room is the lower one. `implied` with a quote, or `context` with `exit:up`.
4. Its neighbours: their names (Hilltop, Foot of the Hill, Valley Floor, Riverbank), terrain (FIELD beside
   MOUNTAINS is `+` that way; WATER, RAPIDS or SHALLOW beside you is lower, and a bank rises from it), `to_head`
   and `to_climbs`: `context` with `near:<the neighbour's name>`.
5. The zone (the area, its lore card, the run of the batch's rooms): for `pos` only, never for `elevation`.

`level` is a grounded answer, not a guess, when the text says flat, level, a plain, a meadow; or when the room has
no way up or down, every neighbour has the same flat terrain (FIELD, ROAD, CITY, BRUSH, SHALLOW) with no height in
its name, and the far rooms' first words say nothing of a climb: then `["level","context","near:all FIELD"]` (the
terrain they share) and `["*","=","context","near:all FIELD"]`. A ROAD hides the land: judge it by the neighbours'
terrain and the text; "the road continues" is no evidence in hills, "the road climbs" is. Water rooms are low,
`pos` river; along a river the way downstream is `-`, never `=` by default. `guess` is left for a room in HILLS or
MOUNTAINS on every side whose text says nothing of its height: one room in ten, not more.

A simile ("like the bottom of a bowl"), mud and damp ground are not elevation. A context reference points at a
neighbour's name or terrain or at an exit, never at what you yourself wrote for the neighbour.
<!-- /elevation -->

### features

Rows `["<group>", "<name>", value, basis, evidence]`. A name may repeat (two `lore` `fact` rows, several `position`
`landmark` rows). A room usually needs 8 to 20 rows; a bare room fewer.

**First, always, the four `provenance` rows**: whose work the place is, who is in it now, how it has fared. They
tell the renderer which materials, wear, clutter, light and decay to draw (an old dwarven hall now lived in by men
is dwarven stonework with mannish furniture). Judge them from the room's words first, then its neighbours and
contents, then lore; `guess` and `unknown` are fair.

- built_by: who made what the character stands in or on: natural (nothing made: wild land, a natural cave) |
  dwarven | elven_noldor | elven_sindar | elven_silvan | elven (which Elves is not known) | numenorean (the
  Dúnedain of Arnor and Gondor and the Númenóreans before them) | mannish_bree | mannish_dunlending |
  mannish_rohirrim | mannish_beorning | mannish_woodmen | mannish_hillmen | mannish (which Men is not known; or
  mannish_<people>) | hobbit | orcish | trollish | entish | unknown. In wild land with a made thing in it (a road, a
  bridge, a ruin, a camp) add a second built_by row for its maker: {"who": "numenorean", "what": "the old road"}.
- used_by: who uses or holds the place NOW, as the room, its contents and its mobs show it: exactly the built_by
  words for a people (trollish, orcish, dwarven, mannish_bree ...: not "troll" or "orcs"), and travellers | beasts |
  undead | none. A list when several do.
- state: thriving (busy, cared for, alive) | lived_in (in daily use) | worn (in use and showing it) | neglected
  (still used or lately left, uncared for) | abandoned (left, still standing) | ruined (broken, roofless, tumbled) |
  long_forgotten (nobody has come for an age: buried, overgrown, lost) | haunted | defiled (taken and fouled by its
  enemies) | untouched (wild land nobody shaped). Two rows when two apply.
- age: recent | old (generations) | ancient (an age of the world ago) | primeval (older than any people: the land
  itself, the first forests). Of what was built; for wild land, of the land or the wood.

**Then only what the text tells.** Every other row is `stated` or `implied` with its quote, or `lore` with its
source and bearing on THIS room. Write no `context` or `guess` rows here, and none that repeats a hard fact, the
terrain class, the area or its region. The groups and their names (and the scene rows, in their own section below):

- `place`: kind (wilderness, road, street, square, yard, garden, field, room_in_house, inn, shop, stable, hall,
  cave, tunnel, mine, ruin, camp, bridge, ford, tree_house, flet, tomb, shrine ...: this one row may be `context`),
  named_place (a proper name: "the Prancing Pony"), scale (cramped | small | medium | large | vast), shape (round,
  long, narrow, l_shaped ...), enclosure (open | walled | fenced | hedged | enclosed), part_of (the larger whole:
  "the Prancing Pony's ground floor"), layout (wings, alcoves, a raised platform, a gallery, a bar along one wall),
  width (of a street or path: narrow | medium | wide), bend ("bends from north to east").
- `position`: aloft_how (branches, flet, platform, ladder_top ...), under_what (a bridge, an overhang, the roots),
  exposed (true on a crest or ledge), dead_end (true when the text says the way ends here).
- `relief`: slope (the direction it rises and gentle | moderate | steep | sheer), rises_toward, falls_toward (compass
  directions), drop (a sheer drop nearby and its side), cliff (its side, above or below), cliff_material, cliff_height
  (low | a_storey | high | immense), steps_cut, climb_needed, hill_named.
- `sky_light`: canopy (closed | broken | open: the trees overhead, whatever the sun flag says), windows, shade (what
  shades it).
- `ground`: path (its kind and material: track, path, lane, road, street), path_axis (the directions it runs), wet,
  slippery, floor_material indoors (`cover` is a scene row).
- `water`: kind (river, stream, brook, pond, pool, lake, marsh, bog, spring, waterfall, rapids, well, fountain,
  ditch, moat), where (here | beside_<side> | below | above), flow (the direction it runs), depth, width, crossing (ford, bridge,
  stepping_stones, ferry), named (the Withywindle ...); `current` and `feature` are scene rows.
- `vegetation`: trees (species: willow, oak, ash, beech, birch, pine, fir, holly, mallorn ...), density (sparse |
  open | thick | impenetrable), age (young, old, ancient), undergrowth (brambles, ferns, bracken ...), grass,
  flowers, crops, hedges, dead_or_burnt, mood (the forest's temper: watchful, hostile, cheerful).
- `built`: structures (wall, fence, gate, tower, house, hut, bridge, stair, well, ruins, ring of stones, cairn ...),
  material (stone, dressed_stone, rough_stone, brick, timber, wattle, thatch, slate, marble ...), roof, ceiling
  (beams, vault, rock, low, high), walls_inside, windows, stairs, decoration, hearth (where).
- `senses`: season (one the text fixes), mood (ONE row for the feel of the place: peaceful, eerie, oppressive,
  cheerful, desolate, watched, threatened ...). No smells, and no temperature without a visible sign (frost, ice,
  steam go to `ground` and `ambience`).
- `life`: residents (who lives or works here), animals (horses, birds, insects ...), mobs_seen (from `contents`: a
  list of {"who", "role"}: role keeper | guard | resident | worker | animal | mount | monster | passer_by |
  player_like (a named adventurer, who will not be there again); add "n" or "threat": hostile | deadly only where
  the text shows it), activity (busy | quiet | crowded | deserted, and what goes on), signs_of_life (smoke, tracks,
  litter).
- `services`: ONLY in a room whose `flags.mob` has the service: what the shop sells, the keeper's name, the inn's
  sign. Herbs, berries and fruit to pick are `forage`.
- `hazard`: danger (one row per danger the text describes: {"what": cold | fall | drowning | trolls | undead | ...,
  "severity": nuisance | harm | deadly, "toward": a direction or null}), trap, magic, warning (a notice, a sign).
- `lore`: identity (the canonical place this room is: "Tom Bombadil's house", "Amon Sûl"), fact (at most two rows:
  a fact from the books that changes how THIS room is drawn, with its `src:`), contradiction (where the room's text
  and canon disagree; the text wins for drawing).
- `story`: history (what the text says happened here), quest_hint (a riddle, a key, a thing to find, something "you
  might search"), notable (a named person or thing that matters), contradiction (where the room's own text says two things that cannot both be true).

<!-- scene -->
### Scene rows: what a 3D scene shows and plays (sparse)

Rows like the others, `["<group>", "<name>", value, basis, evidence]`, but written ONLY when the room's own text (or
its note, or its contents) says so, `stated` or `implied` with one quote, and short values from the lists. Most
rooms have one or two, many none. Never from the terrain or the area: a forest is not falling leaves, a river is
not a roar.

- `light`: look, the light as the scene shows it (never a fact: the flags keep the sun and the dark): {"quality":
  dim | dappled | gloomy | bright | glowing, "source": when not the sun (torches, fire, hearth, lamps, glowing_fungus,
  lava, moonlight ...), "tint": (green, golden, red, grey ...), "from": a side}, only the keys the text gives.
- `ambience` (what a 3D scene shows and plays; only what the text says is here now):
  - fog: {"kind": mist | fog | haze | smoke | steam | dust, "density": light | thick, "where": ground | over_water |
    everywhere | a direction};
  - particles: falling_leaves | snow | rain | ash | pollen | spray | embers | fireflies | drips;
  - sound: {"source": water | waterfall | wind | birds | insects | bells | voices | forge | howling | creaking,
    "side": a direction or around, "loudness": faint | loud}, one row a sound;
  - wind: breeze | strong | gale.
- `ground` `cover` (lasting and visible): snow | ice | frost | mud | puddles | ash | fallen_leaves, or {"kind": "snow",
  "amount": patches | thin | deep}.
- `water` `current`: still | slow | fast | torrent; `water` `feature`: waterfall | rapids | whirlpool | spring | foam.
- `blocked`: one row per side the text closes and that is NOT an exit: `["blocked", "<direction>", "<by>", ...]`,
  by: cliff | wall | thorns | river | chasm | rubble | hedge | forest | water (or your own word).
- `view`: a named or notable landmark seen far off, one row each: `["view", "<direction, or far>", "<what>", ...]`
  ("the Misty Mountains", "a lonely tower").
- `height`: drop_below (small | high | very_high): how far the ground lies below a room aloft or on a bridge.
- `forage`: what grows here to be gathered, from the text or the note: `["forage", "herb" | "berries" | "fruit" |
  "nuts" | "mushrooms" | "roots" | "crop", "<the species>", ...]` ("athelas", "blackberries"). Never a `services`
  row.
<!-- /scene -->

### exits

Write an exit ONLY when the text of this room or of the far room tells something about it, and every way up or
down. An exit the text is silent about is left out (the client has it from the map). No `mentioned`, no `hidden`.

```
"north": {"kind": feature, "bearing": feature, "seen": feature, "door": feature, "danger": feature}
```

- `kind`: path, track, road, street, lane, alley, open_ground, doorway, door, gate, archway, passage, corridor,
  stairs, steps, ladder, rope_ladder, rope, climb, scramble, slope, ramp, tunnel, crawl, hole, trapdoor, chimney,
  window, bridge, ford, wade, swim, dive, jump, drop, tree_climb, branch, root, gap_in_hedge ...
How far a way climbs is in `rises`, not here.
- `bearing`: for a way up or down, the compass direction it leaves by when the text says ("the trail climbs
  north-east").
- `seen`: what the text says lies that way ("the garden gate", "a sheer drop").
- `door`: ONLY on an exit with the DOOR flag, and only how it looks where the text or lore says: {"look",
  "material"}; for a secret door (door flag HIDDEN) the look is how it is disguised: rock | bush | turf | slab |
  panel | ... .
- `danger`: fall | water | dark | monsters ... when the text warns of that way (never "death": the flag knows).

### props

Objects to place: `{"kind": ..., "what": "<the text's words>", "where": "<where in the room>", "e": "<quote>"}`;
add `"n": <count>` when more than one, `"text": "<the words>"` for a sign or an inscription whose words the room
gives (copied), and `"fixed": false` for things in `contents` that come and go (a passing
person, a dropped item). `kind` is one of the client's prop kinds where one fits: altar anvil archway banner barrel
bed bedroll beehive bench boat boulder bracken bread_oven bridge bush cage cairn camp campfire candle_stand cart
cauldron chair chest clothesline cobweb column counter crate crops crystals drying_herbs fence_run fish_rack flag
flowers ford fountain graves hay hearth hedge herbs ladder lamp lectern lilies log lumber millstone mine_cart
mushrooms notice palisade pews portcullis pot pottery reeds rubble rug ruins sarcophagus scarecrow shelf signpost
smithy spring stalagmites stall standing_stone statue stone_blocks stumps table target tent throne torch trough urn
vine wagon wall_painting well windmill workbench (any noun is fine when none fits).

### other

Only what matters and has no field (a side closed without an exit is `blocked`): a contradiction between the text and the flags or terrain (the flag still
wins), a connection to another room, something the client should know. `{"note": ..., "e": "<quote or reference>"}`.
Most rooms have none.

## Judging

- The time: MUME has no fixed year. Its calendar runs through the late Third Age, before the War of the Ring, and
  is regularly reset by about a thousand years. So take the present from the rooms themselves (who is there, what
  stands, what lies in ruin), never from a date; lore tells a place's history, not which moment of it MUME shows.
- Read the room in its batch: the neighbours' names, the ways up and down and their far rooms' first lines tell you
  about slopes, trees and heights. Words that name trees in a room's name do not by themselves put the character up
  one: decide from what the text says the character stands on.
- `storey` counts floors of a building from the floor at its entrance from the open ground; a room inside a house is
  storey 1 only when the text or a way up says it is upstairs. A hobbit-hole or cave entered from a hillside is 0.
- Prefer the room's own words to the terrain class, except for the hard facts above.
- An up or down exit in the open is usually a slope, a climb or a drop: judge its `kind` and its row in `rises`
  from both rooms' words.
- Lore never overrides the room's words. A lore row that would be the same for every room of the area is noise:
  leave it out.
- Be terse: short values, one short quote, nothing the map already says. Do not explain, and write nothing but the
  JSONL.
- Read the contents too: fixtures, signs and the people who keep the place belong in `props` and `life`.
