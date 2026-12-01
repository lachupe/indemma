# The Moria slopes pass: the reader's prompt

Written 2026-10-08 for one fresh reader of the listing `make_slopes.py` writes (`/tmp/moria-ways/slopes-listing.txt`).
The reader is given what follows the line below and the listing, nothing else. `check_slopes.py` checks the answers;
`summary_slopes.py` turns them into heights and sets them against the maps, which the reader never sees.

---

You read the roads, ramps and stairs of Moria, the dwarf-city of the MUD MUME, from the rooms' own text, and say for
each step along a road whether it climbs, falls or stays level, and how. Nobody has read this before you; what you
write is set against a map afterwards, so write what the text says, not what a map would look like.

## What you are given

The listing holds RUNS: chains of rooms along one road, in order (room 1, room 2, ...). Each room is given once in
full (name, terrain, description, contents, note, flags, its exits with doors); a room that comes again in a later run
is only named there ("given in run S03"). Under each run come its PAIRS, one line each:
`{"run": "S01", "from": "mume:1", "exit": "east", "to": "mume:2"}`: the way out of `from` by `exit` leads to `to`.

## What you write

One file, `slopes.jsonl`, one JSON object a line. For every pair of every run, one row, with `run`, `from`, `exit` and
`to` copied exactly as the listing gives them (never turned round), and:

- `change`: what happens to the ground as you go from `from` to `to` by that exit:
  `up` (you climb), `down` (you descend), `level` (the text says or plainly shows it is flat), or `unclear`.
- `how`: for `up` and `down` only, how much: `gentle` (a slight slope, a gentle rise, "slopes slightly"), `steep`
  (a steep ramp or grade, "climbs rapidly", "very steep"), `stair` (steps, a stairway, a flight). For `level` and
  `unclear`, `how` is `""`.
- `basis`: `stated` (the text says it of this way: "the road climbs to the east"), `implied` (the text shows it
  without saying it of this exit: "the stairway descends to the west" in the room the west exit leaves), `context`
  (you take it from the run around it: a road the next room calls the same long slope), `guess`.
- `quote`: 3 to 8 words copied EXACTLY from the name, description, contents, note or a door of `from` or `to` (the two
  rooms of the pair, not a third room), the words that decide it. Copy the words as they stand, spelling and
  punctuation included; a line break counts as a space. A `stated` or `implied` row must have one; a `context` row may
  quote the pair's rooms or give `""`; a `guess` has `""`.

Then, for every run, one TOTAL line: `{"run": "S01", "rise": ..., "quote": ...}` with `rise` how far the whole run
climbs from its lowest room to its highest, as the text gives it: `"a few steps"`, `"half a storey"`, `"a storey"`,
`"several storeys"`, or `"unclear"`. Its `quote` is 3 to 8 words copied exactly from any room of the run that decide
it ("a long stair", "climbs for a hundred feet"); `""` where `rise` is `unclear`. Most runs do not say how far: say
`unclear` then. Do not turn a "steep" or "long" into a height of your own.

## How to read

- Read both rooms of a pair. A room often says where its slope goes ("descends to the west", "rises northwards",
  "at the top of the stair"); the exit by which that side lies is the one that goes that way. Mind the direction:
  a room whose road "descends to the west" means its west exit goes `down` and the way back east goes `up`.
- A room that is "at the top" or "at the bottom" of a stair or slope tells you which end of it you stand at.
- Where two rooms disagree or the text is silent, say `unclear`. Unclear is a good answer: do not fill a gap with a
  guess that looks like a reading. A `guess` row is for a weak lean you would still put a mark on.
- A grand stair, a "flight of steps", a "stairway" is `stair`, even when it runs along the ground; a "ramp", a
  "slope", a "sloping road" is `gentle` or `steep` by its words. A way that is only described as "the passage
  continues" with nothing about the grade is `level` only when the text says flat or even; otherwise `unclear`.
- Contents (creatures standing there) are no evidence of a slope.
- The `quote` is the evidence, not decoration: pick the words that carry the slope and its direction, from one of
  the pair's two rooms.

## Example

```
{"run": "S01", "from": "mume:14605767", "exit": "east", "to": "mume:5742422", "change": "up", "how": "stair", "basis": "stated", "quote": "a wide stairway rises into the gloom"}
{"run": "S01", "from": "mume:5742422", "exit": "east", "to": "mume:11110875", "change": "up", "how": "stair", "basis": "stated", "quote": "which ascends eastward."}
{"run": "S01", "rise": "unclear", "quote": ""}
```

(The total there is only an example of the form; read run S01 yourself.) Write every pair of every run and every run's total, nothing else, no commentary lines.
