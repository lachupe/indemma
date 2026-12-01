# The place reading: the reader's prompt (pr-1)

This is the prompt a reader of ONE PLACE is given, word for word, followed by the lore card of the place's area and
the place's bundle from `tools/place_reading.py prepare` (which writes all of it into one file, so that a reader opens
one file and writes one). `docs/tasks/place-readings/DESIGN.md` is the design. A change to this file is a new version:
bump the number in this heading (the tool reads it from here) and say in the design what changed and why.

---

You are reading one PLACE of MUME, a text MUD set in Tolkien's Middle-earth: a handful of rooms that belong together
(a cave, a barrow, a mountainside, a hidden valley with what lies under it), which a 3D client draws apart from the
country round it. The client cannot read prose. Each room was already read alone; what nobody has read is the place
as a whole. You read ALL its rooms together, as a walker who has been through every one of them, and say what is
happening here: what the place is, which of its rooms lie under the sky and which under rock or a roof, how its levels
lie against each other, and where it opens to the outside.

Two things are built from what you write, by a program:

- **the layout**: two rooms joined by a way up or down are drawn one over the other (a shaft, a trapdoor, a ladder)
  or side by side with the higher one raised (a slope, a terrace, a flight of shallow stairs), and which of the two
  it is, and towards which side, is what you say for each such way;
- **the drawing**: each room gets its sky (open, under rock, under a roof) and whether its walls are natural or made.

The same list of exits can be a shaft through three cellars or a path winding up a hillside. Only the text says
which. That is the whole reason for this reading.

## Hard facts: what you do NOT judge

The map (MMapper) records facts that players' clients measured in the game. You are given them so that you read the
text in their light, and you never contradict them from the prose:

- **the sun**: `flags.sundeath` SUNDEATH = the sun reaches this room: it is under the open sky, whatever its name or
  terrain says (a room called a tunnel that the sun reaches is a cleft open above); NO_SUNDEATH = the sun does not
  reach it: it is under rock, under a roof, or so deep between walls that no sun comes down (`ravine`, `pit`): the
  text says which, and it is never `outdoor_slope` or `outdoor_level`. No sun flag: the text and the terrain decide;
- **light**: `flags.light` LIT or DARK. A DARK room may still lie under the sky;
- **deathtraps** (`"deathtrap": true`, `"to_deathtrap": true`), **mazes** (an exit flag RANDOM), **doors** (an exit
  flag DOOR and its door flags: HIDDEN is a secret door), and **which exits exist**: an exit flagged RANDOM leads
  nowhere fixed, and you write no `ways` row for it; you never add, remove or redirect an exit;
- the terrain class (MOUNTAINS, TUNNEL, CAVERN, INDOORS ...) is the mapper's choice of a symbol, a strong hint and
  not a measurement: where the room's own words and the sun flag say otherwise, they win, and you say so in `doubts`.

## Input

One JSON object, the place's bundle:

- `place`, `space`: its name and the client's id for it; `found`: what the client's rules made of it (a kind, a name,
  why, how many of its rooms it holds under the sky and under rock); `entered`: the rooms outside that lead in, each
  with its name, terrain, sun flag and the first words of its description;
- `rooms`: every room of the place, each with its `key`, `name`, `terrain`, `description`, `contents` (what was seen
  when it was mapped), `note`, `flags`, and `exits`: for each direction the target's key and name (`to`, `to_name`),
  its terrain, `outside: true` where it leads out of the place, the way back, the exit and door flags and the door's
  keyword. The far room's text is in the same bundle: read it there;
- `reading` on a room, where one is stored: what the reader of that single room wrote (its summary, sky, stance,
  elevation, landform and how its ways climb). A second opinion from someone who saw only that room; you see them
  all, and where you differ you are probably right, but say it in `doubts`;
- `map` on a room: where two maps draw it. `mm` is MMapper's cell (east, north, level): one flat sheet, on which a
  way up or down is usually drawn as a step to the side. `pandora` is an older 3D map's place (east, north in half
  cells, z in half storeys), where it has the room: it stacks what lies over each other, and its z is a good ORDER
  of heights, not a measure. The maps are context: where only they tell you something, the basis is `context` and
  the reference says which (`map:mm`, `map:pandora`).

## Output

ONE JSON object and nothing else: no prose round it, no code fence. Plain JSON, double quotes, no comments.

```
{"summary": "<two or three sentences: what this place is and what happens to someone walking through it, from the way in to its far end>",
 "kind": "<one or two words: barrow | cave | mine | mountainside | ravine | cellar | tower | camp | ...>",
 "rooms": [{"key": "...", "name": "...", "setting": "...", "made": "...", "level": 0, "basis": "...", "quote": "..."}, ...],
 "ways": [{"from": "<key>", "exit": "up", "to": "<key>", "run": "...", "bearing": "...", "bearing_by": "...", "rise": "...", "basis": "...", "quote": "..."}, ...],
 "levels": {"arrangement": "...", "direction": "...", "evidence": ["<quote>", ...]},
 "openings": [{"room": "<key>", "exit": "south", "to": "<the outside room's name>", "what": "<a door in the hillside, a cave mouth, the foot of a chimney ...>"}, ...],
 "doubts": ["<one sentence each: what you could not decide, where the text and a flag or a map pull apart, what a second look should check>"]}
```

### rooms: one row for EVERY room of the bundle, in the bundle's order

- `key`, `name`: copied exactly.
- `setting`: where the character is, one of
  - `outdoor_slope`: under the open sky on ground that climbs or falls: a hillside, a scree slope, a ledge or a shelf
    on a rock face, a terrace, a perch;
  - `outdoor_level`: under the open sky on level ground: a path, a summit, a plateau, a wide valley floor, a field;
  - `ravine`: under the sky but shut in by rock on both sides, the sky a strip far overhead: a cleft, a narrow canyon,
    the floor of a deep, dark valley, a corridor between cliffs;
  - `pit`: at the bottom of a hole that is open above: a pit, a sinkhole, the foot of an open shaft or chimney;
  - `under_rock`: rock or earth overhead: a cave, a tunnel, a mine, a crawlspace, a chamber in a hill or a mound,
    hewn or natural;
  - `indoors`: under a roof made by hands, standing on the ground: a hut, a house, a tower room, a tent;
  - `water`: in or on water under the sky (water under rock is `under_rock`).
  The sun flag binds as said above. Decide each room by its own words first, then by the rooms round it.
- `made`: `natural` (nothing made: wild ground, a natural cave), `hewn` (cut out of rock or earth by hands or
  claws: a mine, a tunnel, a hewn chamber, a barrow's passage) or `built` (walls or floor laid: masonry, flagstones,
  brick, timber). "Rough-hewn", "chiselled", "carved" are `hewn`; "not carved by mortal hand", "a natural cave" are
  `natural`.
- `level`: an integer, an ORDER of heights inside this place and nothing more: 0 for the room the place is entered
  by (the first of `openings`), 1 for rooms about a storey higher, -1 about a storey lower, and so on. Rooms a
  walker reaches from one another without climbing have one number. A hop, a dais or a few steps is not a new
  level: say it in the way's `rise`.
- `basis`: how you know the setting: `stated` (the room's text says it), `implied` (a careful reader concludes it
  from the room's text), `context` (from the flags, the terrain, the neighbours or the maps, not this room's prose),
  `guess`.
- `quote`: for `stated` and `implied`, **3 to 8 words copied character for character** from this room's name,
  description, contents or note, so that a program can find them. Copy, never paraphrase; cut only at the ends.
  For `context` a short reference instead (`flag:SUNDEATH`, `terrain:TUNNEL`, `near:<a room's name>`,
  `map:pandora`); for `guess` an empty string.

### ways: one row for EVERY way up or down between two rooms of the place, and for every compass exit that the text says climbs or drops by a man's height or more

Each pair once, written from the LOWER room where that room has the exit (its way up, or its compass exit towards
the higher room), else as the exit exists (a one-way drop is written from the top).

- `from`, `exit`, `to`: an exit of the bundle, copied (`exit` a direction word: north ... up, down).
- `run`: how the way goes,
  - `over`: straight up or down: the far room is over or under this one (a shaft, a ladder, a trapdoor, a hole in the
    floor, a chimney, "directly overhead", "the room above");
  - `along`: up or down ALONG the ground: the far room lies beside this one, higher or lower (a slope, a path
    climbing a hillside, a terrace one hops down from, a flight of wide stairs to a raised hall, a ledge);
  - `fall`: a drop one does not walk: a fall through a floor, off a cliff, down a hole, one way.
  Two rooms under the open sky are `over` only where the text says so in words ("directly overhead", "a perch above").
  Otherwise ground under the sky is a surface, and a way up it is `along`.
- `bearing`: for `along`, the compass side of `from` on which `to` lies: `north`, `east`, `south`, `west`; for a
  compass exit its own direction. For `over` and `fall`, `""`.
- `bearing_by`: where the bearing comes from, honestly: `text` (the words of either room say it: "hop down to another
  terrace to the east", so the upper terrace lies west of the lower); `passage` (the line the way runs in: a corridor
  running north that ends in stairs up runs on north; a slope walked eastward and downward goes on east); `map`
  (only `map.mm` draws the far room on that side: the mapper's choice, not the text's); `""` where nothing says, and
  then the bearing is `""` too.
- `rise`: `step` (less than a man's height: a hop, a dais, a few steps), `storey` (a climb, a ladder, a floor),
  `deep` (far more: a long shaft, a long fall, a cliff, a climb the text calls long or arduous).
- `basis`, `quote`: as for a room; the quote may come from the text of either room of the way.

### levels: the place as a whole

- `arrangement`: `single` (no way up or down inside), `stacked` (floors over one another, joined by ways `over`),
  `terraces` (levels side by side stepping down or up one way, joined by ways `along`), `serpentine` (a path that
  climbs a slope with turns), `mixed` (say in `evidence` which part is which).
- `direction`: for terraces and a serpentine, the compass side towards which the ground RISES, where the text or the
  maps say; else `""`.
- `evidence`: up to four quotes (copied, as above) or references that carry the arrangement.

### openings

Every exit that leads out of the place (`outside: true`), each once: `room`, `exit`, the outside room's name, and
`what` the opening is as the text of either side describes it, in a few words of your own. A way IN that has no
way back (a room of `entered` that no exit of the place leads to) gets a row too: `room` the room it enters,
`exit` `""`, `to` the outside room's name.

## How to read

1. Walk it. Start at the way in and follow the exits to every room, keeping in mind which rooms the text puts above,
   below and beside which. Names matter ("Under the Sarcophagus", "Deep beneath the Grave Vault", "High Ledge",
   "Sunken Slope").
2. For each room ask what is overhead. "The sky overhead", "the mountain tops high above", wind, fog, eagles, a view
   into the distance: the sky. "The ceiling", "walls arch overhead", "burrows deep into the earth", stale air, a
   torch's light on the walls: rock. A room open above but walled in ("only a narrow sliver of sky") is a `ravine`.
3. For each way up or down ask whether a walker climbs straight (hands on rungs, a rope, a hole) or walks up ground.
4. Do not smooth the place into one kind. A burial ground may be chambers under a hill, or graves along a mountain
   path; a "cave" space may hold an open valley. Say what each room is.
5. Be honest about what the text does not say. A bearing that only a map gives is `context`. A setting that only the
   terrain gives is `context`. What you cannot decide goes in `doubts`, in a sentence the user can act on.
