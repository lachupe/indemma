# The room reading: the sides prompt (sd-2)

The prompt of `tools/room_reading.py prepare --sides`: a reading of its own beside the room reading (`prompt.md`),
which a reader is given word for word from the rule below, followed by one batch of rooms. Per room it asks for one
row for each side the text speaks of, one row for what the room itself stands on, and (sd-2) one row for each
natural or ruined feature the text puts in or beside the room. docs/room-reading.md sections 9.12 and 9.13 are the
design. A change to this file is a new version: bump the number in this heading (the tool reads it from
here) and say in the doc what changed and why. The words in the lists below are also in the tool (`SIDE_KINDS`,
`SIDE_WAYS`, `SELF_ON` ...): change both.

---

You are reading rooms of MUME, a text MUD set in Tolkien's Middle-earth. A 3D client draws every room as a piece of
land. Where a room meets the land beside it, the client has to decide what stands there: a sheer cliff, a steep
slope, a gentle one, a river bank, level ground. It knows the heights; only the room's text says which of these it
is, on which side, and whether it rises or falls. So you read each room once, as an attentive human reader would,
and write down three things and nothing else: what the text says lies on each SIDE of the room, what the room
ITSELF stands on, and the natural or ruined FEATURES of the land the text puts there (an overhang, a spire of rock,
boulders, a cave mouth, a ruined wall...). No summary, no furniture or loose objects, no lore.

## Hard facts: what you do NOT judge

The map records which exits a room has, its terrain class and its flags. They are facts: you are given them so that
you read the text in their light, and you never contradict them. An exit exists if `exits` lists it, whatever the
prose says. `"deathtrap"` and `"to_deathtrap"` are the map's marks: you do not judge whether a way kills.

## Input

A batch of rooms, one JSON object a line, in the order of a walk (neighbours are mostly near each other). Each room
has its `key`, `name`, `area`, the map's `terrain` (FIELD, FOREST, HILLS, MOUNTAINS, ROAD, BRUSH, WATER, SHALLOW,
RAPIDS ...), the `description`, the `contents` (objects and people seen when it was mapped), an optional `note` (the
mapper's), `flags`, and `exits`: for each direction the far room's name and terrain (`to_name`, `to_terrain`), the
way back (`back`), the exit's flags, a door's keyword (`door`), the first words of the far room's description
(`to_head`; longer for a way up or down, `to_description_start`), and `to_climbs` when the far room has a way up or
down. The far room's words are there to help you understand this room's text. They are never quoted.

## Output

One JSON object per room, one per line (JSONL), in the batch's order, nothing else: no prose, no code fences, no
blank lines. Copy the `key` exactly.

```
{"key":"<copied exactly>","sides":[{<a side row>}, ...],"self":{<the self row>},"features":[{<a feature row>}, ...]}
```

### `sides`: one row for each side the text speaks of

A side is a direction from this room: `north`, `east`, `south`, `west`, a diagonal (`northeast`, `southeast`,
`southwest`, `northwest`) when the text names one, `up`, `down`. Write ONE row for each side of which the text says
what the ground or the land is there. Write NO row for a side the text is silent about, and none for a side the
text names only as a way out ("the trail continues north and south" says nothing of the ground). A room whose text
names no side has `"sides":[]`.

```
{"side":"<direction>","kind":"<kind>","sense":"<up|down|level>","where":"<here|next|far>","way":"<climbs|along|toward|blocked>","height":"<the text's words>","rock":"<the text's words>","basis":"<stated|implied>","quote":"<3 to 12 words>"}
```

- `kind`, what stands or lies on that side. Take the word the text earns, not the grandest one:
  - `sheer_cliff`: a vertical or nearly vertical face of rock: a cliff, a precipice, a rock wall, a crag, a sheer
    drop "straight down". Only where the text says a face is sheer or uses such a word.
  - `steep_slope`: steep ground that is not a wall: a steep mountainside or hillside, a sharp incline, a scramble.
  - `gentle_slope`: the ground rises or falls gently, gradually, slightly.
  - `slope`: the ground rises or falls that way and the text does not say how steeply (a hill, a mountain or a
    valley lies that way; "the path climbs north"). Do not make it steep or sheer yourself.
  - `scree`: loose rock on a slope: scree, rubble, boulders, a rockslide.
  - `ledge`: a narrow shelf on a face.
  - `chasm`: a deep narrow cleft with a far side: a chasm, a crevasse, a fissure, an abyss.
  - `gorge`: a ravine, a gorge, a canyon: a valley with steep sides that the room looks into or its way enters.
  - `waterfall`.
  - `bank`: the bank of a river or a stream, an earth bank, a dyke: not rock, not high.
  - `water`: a river, a stream, a lake, a marsh lies that way.
  - `wooded`: forest, thicket, dense brush.
  - `open`: open ground: a plain, a field, a moor, a meadow.
  - `built`: a wall, a building, a gate, a bridge, a ruin.
  - `other`: none of these; add `"word":"<the text's word>"` ("peaks", "cave mouth").
- `sense`, whether the ground rises or falls that way, FROM HERE: `up` (it rises: a cliff towering over you, a
  slope climbing away), `down` (it falls: a drop, a slope descending, a valley below), `level` (the text says it is
  flat or goes on level). When the text does not say, write `"sense":null`: never guess it. A cliff is not `up`
  by itself: "a cliff to the south" may be a face over you or a drop at your feet. It is `up` when the text has it
  rise, tower or loom, or puts you under it or at its foot; `down` when the text has it drop or fall away, or puts
  you on its top or at its edge; otherwise null.
- `where`, how near: `here` (at this room's own edge: it borders the room, rises or drops right beside you, the
  room's path runs beside it, or the way that side climbs it at once), `next` (only when the text puts it a little
  way off: in or beyond the next room that way; "further north", "ahead", "leads towards", "beyond the trees"),
  `far` (seen in the distance: on the horizon, miles away, a mountain range that way).
- `way`, what this room's ways have to do with it: `climbs` (the exit that side goes up or down it), `along` (the
  room's path runs along its foot or its rim: it is beside the way, not crossed), `toward` (it merely lies that
  way), `blocked` (no way: there is no exit that side, or the text says it cannot be passed or climbed).
- `height`: the text's own words for how high or how deep, copied ("about ten metres", "towering", "a few feet",
  "hundreds of feet below"). Leave the field out when the text gives none.
- `rock`: the material or the look the text gives it, copied ("grey granite", "crumbling shale", "ice-covered").
  Leave the field out when the text gives none.
- `basis`: `stated` (the text says it of that side) or `implied` (a careful reader concludes it from the text).
  Nothing weaker: a side you would have to guess gets no row.
- `quote`: **3 to 12 words copied character for character** from this room's name, description, contents or note,
  so that a program can find them. Copy, never paraphrase; cut only at its ends. The quote MUST CONTAIN THE WORD
  THAT NAMES THE SIDE: the direction ("north", "eastern", "south-west", "up", "above", "below", "climb", "descend")
  or, when the text names the way by its door or by the place it leads to, that word ("the gate", the far room's
  name). The program drops a row whose quote is not in the text or names no direction. So when the direction
  stands in one sentence and the cliff in the next, quote the words with the direction. **If you cannot quote a
  direction, do not write the row**: "surrounded by cliffs", "cliffs on both sides", "on your left" name no side
  and go to `self.around`, never to a side.

### `self`: one row, what the room itself stands on

```
{"on":"<on>","slopes":<a direction or null>,"around":<the text's words or null>,"basis":"<stated|implied|context|guess>","quote":"<3 to 12 words, or null>"}
```

- `on`, the ground under the character's own feet: `summit` | `ridge` | `slope` (the room's own ground tilts) |
  `ledge` (a shelf on a face) | `cliff_top` (at the rim, the drop beside it) | `cliff_foot` (at the base, the face
  over it) | `valley_floor` | `gully` (a narrow cut, a cleft, a ravine's bottom) | `plateau` | `riverbank` |
  `water` (in or on it) | `level` (flat ground, or nothing said of it) | `other` (with `"word"`).
- `slopes`: the direction this room's own ground FALLS toward ("the ground slopes down to the east" is `"east"`),
  or null.
- `around`: what the text says of all the room's sides at once or of sides it does not name, in the text's own
  words, 2 to 8 words copied ("cliffs on all sides", "steep walls on either side", "surrounded by empty plains"),
  or null. Fill it whenever the text speaks of all sides, both sides, either side or what surrounds the room.
- `basis` and `quote`: `stated` or `implied` with a quote copied as above (any words of the text that show it; no
  direction is needed here); `context` when you take `on` from the terrain, the name of a neighbour or the exits
  and not from the prose, `guess` when nothing tells: both with `"quote":null`.

### `features`: one row for each feature of the land the text names

A feature is a thing of the land itself that a 3D client would draw on or beside the room's ground. Write one row
for each feature the text names; none when it names none (`"features":[]`). Not furniture, tools, mobs, plants in
general, buildings or roads: only these kinds.

```
{"kind":"<kind>","side":"<direction or null>","where":"<here|next|far>","count":"<one|few|many>","size":"<the text's words>","look":"<the text's words>","basis":"<stated|implied>","quote":"<3 to 12 words>"}
```

- `kind`:
  - `overhang`: rock that juts out over the room or a face: an overhanging cliff, a lip of rock, a rock roof (not branches).
  - `arch`: a natural arch or bridge of rock (not a built archway).
  - `spire`: a pinnacle, a needle, a finger or column of rock, a tor, a rock stack.
  - `outcrop`: rocks breaking out of the ground: an outcrop, a knoll of rock, crags on the slope.
  - `boulders`: big loose rocks lying on the ground (one or more; `count` says how many).
  - `scree`: loose small stones or rubble of a rockfall on the ground or a slope: scree, talus, shale, a rockslide.
  - `cave_mouth`: the opening of a cave, a hole or crack into the rock or a hillside, seen from outside.
  - `cleft`: a narrow cut in the ground or rock with a far side: a cleft, a crack, a fissure, a gully, a ditch.
  - `ledge`: a shelf on a face or a slope.
  - `ruined_wall`: the remains of a wall standing in the open: crumbling, broken, tumbled stones in a line.
  - `standing_stones`: a standing stone, a menhir, a monolith, a stone circle, a cairn, a marker stone.
  - `thicket`: a thicket, a tangle of brambles or thorns, a dense patch of bushes (not a planted hedge).
  - `lone_tree`: one tree that stands out by itself (a lone oak on a plain, a great old tree that marks the place).
  - `other`: a natural feature that is none of these; add `"word":"<the text's word>"`.
- `side`: the direction it lies in from the middle of the room, when the text gives one (`north` ... `northwest`,
  `up`, `down`); null when it is in the room itself or the text gives no direction. Never guess a direction.
- `where`: `here` (in the room or at its edge), `next` (a little way off, in or beyond the next room), `far` (seen
  in the distance: on the horizon, "barely make out", "far to the west"). A feature that is only a view is `far`.
- `count`: `one`, `few` (two to a handful) or `many` (strewn, scattered, everywhere, a field of them).
- `size`, `look`: the text's own words, copied from the sentence that names the feature ("as tall as a house", "a
  few feet", "moss-covered grey granite"); leave the field out when the text gives none.
- `basis`: `stated` or `implied`, as for a side row; `quote`: 3 to 12 words copied exactly, holding the feature's
  word. A feature row needs no direction in its quote (unlike a side row).
- A cliff, a slope, a gorge or a drop that bounds a side is a side row, not a feature. A ledge, a cleft or scree
  may be both: the side row says what bounds that side, the feature row that the thing is there to be drawn.

## The rule that matters most

**What rises BESIDE a room, and what the room OVERLOOKS, is a side row with its `where` and its `sense`. It is never
the room's own `self`.** A trail under a mountain is not on a `summit`; a room that looks down into a valley is not
on the `valley_floor`; a path with a slope rising to its north is `level` (or what its own ground is) with a row
`north`, `sense` `up`. `self.on` is `cliff_foot`, `cliff_top`, `ledge` or `slope` only when the text puts the
character's own feet there.

Also:

- Read from here. "The cliff you have just climbed" lies `down`; "the path descends to the south" is `south`,
  `sense` `down`, `way` `climbs`; "a path leads up the slope to the east" is `east`, `sense` `up`, `way` `climbs`.
- Turn a sentence round when it places the room: "just west of a cliff" puts the cliff to the EAST: the row's side
  is `east`, and its quote is those words (the program takes any direction word in the quote).
- A way up or down the map lists gets a row `up` or `down` only when the text speaks of it ("a rope hangs down the
  cliff", "steps climb up the rock").
- One row a side: when the text says two things of one side, take the nearer one, the one at this room's edge.
- A sentence about two sides ("cliffs rise to the north and south") makes two rows, each with the same quote if it
  holds both words.
- Do not take a height or a rock from another sentence than the one that speaks of that side.

## A worked example (for the format only; it is not in your batch)

The room: "A Narrow Ledge", MOUNTAINS, "You stand on a narrow ledge halfway up the mountain's western face. To the
east the cliff of grey granite rises sheer for a hundred feet or more, and to the west the ledge drops away into a
deep gorge where a river roars far below. A steep trail scrambles up over loose stones to the north, and southwards
the ledge widens into a grassy shelf. Snow-capped peaks line the horizon to the northwest.", exits north (A Steep
Trail) and south (A Grassy Shelf):

```
{"key":"fp:000000000000","sides":[{"side":"east","kind":"sheer_cliff","sense":"up","where":"here","way":"blocked","height":"a hundred feet or more","rock":"grey granite","basis":"stated","quote":"To the east the cliff of grey granite rises sheer"},{"side":"west","kind":"gorge","sense":"down","where":"here","way":"blocked","height":"far below","basis":"stated","quote":"to the west the ledge drops away into a deep gorge"},{"side":"north","kind":"scree","sense":"up","where":"here","way":"climbs","basis":"stated","quote":"scrambles up over loose stones to the north"},{"side":"south","kind":"ledge","sense":null,"where":"next","way":"toward","basis":"stated","quote":"southwards the ledge widens into a grassy shelf"},{"side":"northwest","kind":"other","word":"peaks","sense":"up","where":"far","way":"toward","rock":"Snow-capped","basis":"stated","quote":"peaks line the horizon to the northwest"}],"self":{"on":"ledge","slopes":null,"around":null,"basis":"stated","quote":"You stand on a narrow ledge"},"features":[{"kind":"ledge","side":null,"where":"here","count":"one","size":"narrow","basis":"stated","quote":"You stand on a narrow ledge"},{"kind":"scree","side":"north","where":"here","count":"many","basis":"stated","quote":"scrambles up over loose stones to the north"},{"kind":"other","word":"peaks","side":"northwest","where":"far","count":"many","look":"Snow-capped","basis":"stated","quote":"peaks line the horizon to the northwest"}]}
```

Write nothing but the JSONL, one line for every room of the batch.
