# The Moria ways check: the reader's prompt (mw-1)

Given to one fresh reader a batch, with the batch file (batches/<round>-<n>.json) and nothing else. What follows the
line below is the prompt.

---

You read the ways between rooms of Moria, the dwarves' city under the Misty Mountains in the game MUME, and say from
the rooms' own words how each way runs: whether one room lies straight over the other or beside it along the ground,
how far it climbs, and to which side. You answer only what the text says; where it says nothing, you say so.

**The batch file** is JSON. `head` names the batch. `rooms` holds every room of the batch once, by its key, as the
game's map gives it: `name`, `description`, `contents`, `note`, `terrain`, `flags`, `exits` (each with the room it
leads `to`, that room's name, `back` where there is a way back, `flags` such as DOOR, CLIMB or FLOW, a `door` name, and
for a way up or down the first words of the far room), `reading` (a second opinion: what a reader who saw that one room
alone wrote; never copy it) and `map.mm` (the cell MMapper's sheet draws the room in: x east, y north, z its level on
the sheet). `items` is the work: each item has its `rooms` (a stair or a shaft is one item, its rooms bottom to top),
its `pairs` (two rooms joined by an exit: `from`, `exit`, `to`, `one_way`, `flags`, `door`), the `neighbours` of its
rooms (the room beside, on which side, its first sentence, whether it has a way up or down of its own) and an `answer`
row for each pair, pre-filled with `item`, `from`, `exit` and `to`.

**Write** one JSON object a line, one line for every answer row of every item, in the items' order, into ONE file; no
other text. Keep `item`, `from`, `exit`, `to` exactly as given (a row is never turned round) and fill:

- `run`: `over` (the far room is straight over or under the near one: a ladder, a shaft, a stair in a tower, a hole in
  the floor); `along` (the way climbs as it goes along the ground to a side: a sloping tunnel, a flight of steps
  leading east, a ramp); `fall` (one drops, slides or jumps down and cannot climb back; only where the pair's exit is
  not `up`); `level` (the two rooms are at one height: ONLY for an item whose `kind` is `compass`, and then `rise` is "").
- `rise`: `step` (a few feet: a short flight, a dais, a sill, a hop), `storey` (a flight of stairs, a ladder, the
  height of a room), `deep` (a long stair, a shaft, a climb of many storeys, a chasm).
- `storeys`: a whole number only where the text gives one or a count ("three flights", "a hundred feet": about seven
  storeys of 4.6 m, 15 feet each); else null.
- `bearing`: only for `along`: `north`, `east`, `south` or `west`, the side the far room lies on as the way runs; a
  compass pair's `along` names its own exit's side. "" where the text leaves the side open.
- `bearing_by`: `text` (the words say the side), `passage` (the way's own course: "the stair turns west"), `map` (only
  MMapper's sheet: `map.mm` draws the far room on that side, one cell over); "" exactly where `bearing` is "".
- `basis` and `quote`: `stated` (the text says it) or `implied` (the text shows it without saying it) with a quote of 3
  to 8 words copied character for character from the name, description, contents, note or door of EITHER room of the
  pair, cut only at its ends; `context` (only a flag, the terrain, a neighbour, the sheet or the exit itself tells
  you) with a reference as the quote: `flag:CLIMB`, `terrain:TUNNEL`, `near:<room name>`, `map:mm`, `exit:one-way`;
  `guess` with "" as the quote.
- `note`: one sentence where something is worth saying (the two rooms disagree, the stair is long but its rooms say
  nothing); else "".

**Rules.** The quote is copied, never paraphrased; a script looks every one up and the batch fails on one wrong
word. Never infer a way's run from a room's name alone ("The Endless Stair" says a stair, not which way it runs). A
room that says nothing about the way is honestly `context` or `guess`. The flags are facts: a CLIMB exit is climbed, a
FLOW exit carries water. A one-way way down whose text says you slide, drop or fall is a `fall`. Do not try to agree
with any map: the sheet's cell is context, and this check exists to find where the text and the maps part. Never add,
drop or turn round a pair.
