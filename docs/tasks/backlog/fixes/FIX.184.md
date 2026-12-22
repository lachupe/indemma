---
id: "FIX.184"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.184"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.184 — Street lamps of neighbouring rooms stand side by side across the shared border (Fornost Market Square)
## Goal and scope

The user (2026-10-14, in-game screenshot at Market Square, Fornost, map room 119803): "Two lamps from two different
rooms end up right next to each other. Is this in the descs or not?"

Answer: **not in the descriptions.** None of the five rooms' descriptions mentions a lamp. Every Market Square street
room has its own MUME *object line* for a street-lamp, saved in the map's `contents` (adra.xml), and each room draws
its own lamp from that line. One lamp per room is justified by the game; two lamps 3-4 m apart across a shared
border is a placement artefact of ours.

| Room (map id / server id) | Name | Object line (saved contents) |
|---|---|---|
| 119803 / mume:7690034 | Market Square (the Crown's sign) | "There is an old street-lamp on the border of the street." |
| 3885 / mume:5444094 (north) | Market Square | "There is an old street-lamp on the border of the street." |
| 3890 / mume:6856793 (east) | At the Well | "There is an old street-lamp on the border of the street." |
| 3920 / mume:16077080 (west) | Western End of Market Square | "There is a lit street-lamp on the border of the street, illuminating the area." |
| 3926 / mume:13131583 (south) | The Crown of Arnor Inn | none (indoors) |

The live capture of 2026-10-14 (`captures/live/all-2026-10-14-230826.log`, MMapper.Room.Contents) carries the same
lines, and `data/items/items.json` lists both lines with ~16 rooms each: the whole of Fornost's square is lit by
one street-lamp object per room.

Owned paths for the fix: `src/runtime/rooms/map_props.gd` (approach placement), `data/props/rules.json` (`lamp` kind), a new
or extended props smoke.

## Cause

Provenance of each lamp: neither description, reading, seeded scatter nor hand overlay. No entry for these rooms
in `data/overlays/*.json` or the user's data has a lamp; `readings_props.json` only adds a hearth (3926) and the red
signpost (3890). Each lamp is a **words prop from the room's saved contents**:

1. `RoomProps` (`tools/found_gd/rooms/room_props.gd`, SOURCES includes "contents") matches the rule `lamp-seen`
   (`data/props/rules.json` ~3750, `contents`: `\b(?:street-?lamps?|lamp-?posts?|lamps?|lanterns?)\b(?! lies)`) on the
   object line, giving kind `lamp`. ("A large torch lies here among the dust." is kept out by `(?! lies)`.)
2. The `lamp` kind (`data/props/rules.json:1172`) has `"place": "approach"`, drawn as the rustic lamp post.
3. `MapProps.find_slot()` (`src/runtime/rooms/map_props.gd:964`) for "approach" takes `approach_slots()`
   (`map_props.gd:1318`): beside every open side, `normal * APPROACH + tangent * +/-APPROACH_ASIDE`, with
   `APPROACH = 6.3` and `APPROACH_ASIDE = 3.2` (`map_props.gd:39-40`). On a 16 m cell that is 1.7 m in from the
   border, 3.2 m to either side of the way through. The order is shuffled by a per-room seed (`slot_seed()`), so it
   is stable per room but blind to the neighbour.
4. Nothing looks across the border. `built_across()` (`map_props.gd:755`) dedupes only kinds whose words name a side
   (a way through); "on the border of the street" names no side, so it is not read as an edge either — the edge
   placement comes purely from `approach`.

So when two neighbouring street rooms both pick their slot beside the shared opening, and the same aside (the
tangent of opposite sides runs opposite, so the asides land on the same world line: a 1 in 2 chance once both chose
that side), the two posts stand 1.7 + 1.7 = **3.4 m apart facing each other across the border**. The corner
fallback (`quadrant_slots` at CORNER 6.3) gives the same 3.4 m. In the square four street rooms (119803 and its
north, east and west neighbours) each have a lamp and three or four open sides, so at least one such pair is likely.
Which neighbour the screenshot shows was not measured (no runtime probe was run); it is one of 3885, 3890 or 3920.

## Proposed fix

- Keep one lamp per room (the object line is real), but make lamp placement border-aware: before taking an approach
  or corner slot, read the props the neighbour across that side places (as `built_across()` reads
  `overlay.room_props()` of `catalogue.layout.beside()`), and if the neighbour also has a `lamp`, either
  (a) prefer this room's sides that have no lamp-bearing neighbour, or
  (b) the lower-numbered room keeps the side and the other takes the opposite side / opposite aside, or
  (c) enforce a minimum world distance (say 8 m) between lamp posts of adjacent rooms.
- Option (a)+(c) as a fallback is the smallest: a new `spacing` field on the `lamp` kind in rules.json, honoured by
  `find_slot()` for approach candidates against neighbour lamps' slots. Since each room's slot is deterministic per
  seed, the neighbour's slot can be recomputed without building it, or the rooms built first can register their
  lamp's world position.
- Do not merge two rooms' lamps into one: the user should see a lamp in every room where MUME has one.

## Acceptance

- At Fornost's Market Square (119803, 3885, 3890, 3920) no two lamp posts of adjacent rooms stand closer than the
  chosen spacing; each of the four rooms still shows its own lamp.
- Lamps elsewhere keep their placement unless they conflict with a neighbour's (props_golden only changes where a
  conflict is resolved; the changed rooms are listed in the handoff).
- Hand-placed (`at`) lamps are never moved.

## Validation

- A focused check (extend `tests/props_smoke.gd` or a new mapless smoke): two adjacent street rooms each with a
  street-lamp object line; assert the two lamp posts' world distance >= the spacing for every seed in a small range.
- `tools/quick_gate.sh props_smoke props_golden_smoke` (update `tests/props_golden.txt` deliberately, with the diff
  explained).
- Live look at Market Square, Fornost, after the fix (user).

## Decisions and evidence

- Investigation 2026-10-14 (branch records/lamps-horse-info): room text and contents from /home/db/mume/adra.xml
  (room 119803 at line ~712429); overlays searched: spaces, found, readings, readings_props, readings_materials; the
  user's app data has no overlay entries for these rooms.

## Handoff / resume

### 2026-10-15 night-props (branch night/props)

Measured (headless probe, the shipped layers): the screenshot's pair is **119803 and its west neighbour 3920**: lamps at
world (3529.7, 131.2) and (3526.3, 131.2), 3.4 apart across their border. 3885's and 3890's lamps were 13+ away.

Fix (option (a)+(c) of the proposal, as a rule field):
- `data/props/rules.json` `lamp`: `"spacing": 8.0`; its `indoor` entry (a lantern hung at a wall) `"spacing": 0.0`.
- `src/runtime/rooms/map_props.gd`: `spaced_slot()` / `spaced_from()` / `spaced_spots()`. A kind with a `spacing` keeps that
  far from where the same kind stands in the rooms beside it and at its corners **with a lower number** (they choose
  first). The neighbours' places are worked out as their own build would choose them (same seed, same candidates,
  recursively their own lower neighbours), not read from what happens to be built, so the result does not depend on
  build order. Where no slot keeps the spacing the lamp stands as before (each room keeps its lamp). Hand-placed
  (`at`) lamps never move. `in_stairwell()` answers false with no room built (the prediction runs without a view).
- Limit: the prediction does not know a lower room's scatter/frontage/other props; where they pushed that room's lamp
  to a later candidate, the higher room may keep clear of the wrong spot. Not seen in the fixture or at Fornost.

Result: Fornost's square: every room keeps its lamp, closest pair now 16.0. Props golden unaffected (it records what
rooms hold, not where build() stands them). Lamps move only in rooms with a lower-numbered lamp room beside/at a
corner whose predicted lamp is within 8; those rooms were not counted map-wide.

Validation: new `tests/lamp_spacing_smoke.gd` (24 pairs and 8 squares of street rooms, each with the object line; with
the spacing 0 pairs closer than 8, closest 10.09; with spacing 0 the same rooms give 37 pairs closer, closest 3.40;
with `--map=` Fornost's four rooms): pass, 13 checks.

Look at (user): Market Square, Fornost (119803) and Western End of Market Square (3920), also 3885 and 3890.

Proposed changelog: FIX.184 Street lamps of neighbouring rooms no longer stand side by side across their border
(Fornost's Market Square): each room keeps its own lamp, at least 8 from the next room's.

### Earlier

Updated: 2026-10-14
Commit: records/lamps-horse-info (record only)
Implemented: nothing (investigation and record)
Validation: none run; static reading of the code paths above
Next action: implement the border-aware lamp spacing
Blockers / unverified: which neighbour the screenshot shows (no placement probe run)
Proposed TODO / changelog text: FIX.184 street lamps of neighbouring rooms no longer stand side by side across a shared border.

Closed 2026-10-25 by the user ("Close FIX.159, 144 and 132; close fix 231 and 184").

### 2026-12-16 — lamps first

A market room's stalls, counter, crates and barrels (FEAT.612) took every slot far enough from the neighbours' lamps,
so its lamp fell back to 7.25 from the next room's (lamp_spacing_smoke). The user: "Lamps first". Recorded as
[ADR 0395](../../../adr/0395-prop-kinds-with-a-spacing-choose-their-slot-before-a-room-s-other-loos.md): kinds with a
`spacing` choose their slot before a room's other loose props, one rule (PropPlan.spaced_first) in MapProps.build and
the bake's prop plan. Lands with a bake.
