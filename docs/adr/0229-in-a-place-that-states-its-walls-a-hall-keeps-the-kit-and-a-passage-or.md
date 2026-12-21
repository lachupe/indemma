# 0229 — In a place that states its walls, a hall keeps the kit and a passage or mine is cut rock
Status: accepted, revised in part by 0456
Date: 2026-12-03   Decided by: the user (via the coordinator)
Tags: kits, walls, caves   Tickets: FIX.816

## The user's words
The question, as the coordinator put it: "(a, Fable recommended) halls keep the dwarven kit, passages and mines become cut rock;
(b) all cut rock; (c) all kit".

> yes, agree

That is (a). On duplicates, in the same exchange:

> I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.

## Context
FIX.816 step 2 made `MasonryRule.cut_in_rock()` the source of cut rock: in a tunnel or a cavern, the readings' worked walls that they call
hewn rock, or a people's tunnel whose words say it was dug, are rock cut by hand (`hewn`). Fable's call B (2026-12-03) held that back
wherever the place states its own walls (a complex, a region's `masonry`): Moria's rooms read as hewn rock kept the dwarven kit until
the user answered. This records the answer.

## Decision
- In a place that states its walls (a complex, `ComplexRule`; a region's `masonry`, as Moria's worked dwarven halls), a tunnel or cavern
  that is a **hall** keeps the place's kit. A tunnel or cavern that is a **passage or a mine** is asked `MasonryRule.cut_in_rock()` like
  any tunnel of a place that states nothing: cut rock where its readings say hewn rock or its words say it was dug, drawn rough or
  finished as step 2 draws it (`MasonryRule.drawer()`).
- A place that states nothing keeps step 2's rule: every tunnel and cavern is asked `cut_in_rock()`.
- A hand's masonry on the room itself still wins over both.
- Hall or passage: `MasonryRule.way_through()`: a room is a passage or a mine when its name names a passage and no chamber
  (`masonry_rule.PASSAGE_NAME` without `masonry_rule.CHAMBER_NAME`), is a corridor's (`MapBuildings.CORRIDOR_NOUNS`: a hallway, a
  passageway, a gallery) or names a mine (`masonry_rule.DUG_WORDS`); any other room is a hall. A road or an avenue is not a passage:
  Moria's are its people's built ways (a named one, Durin's Way, is drawn finished by `drawer()`).
  No new word list: the project had no owner of "hall or passage" in the readings (they record walls, floors and builders, no room
  kind) nor in the room kinds (docs/current/room-kinds.md: "no distinction mine shaft / corridor / hall"; MMapper's terrain does not
  tell them apart in Moria, where halls, roads and tunnels are each INDOORS, CAVERN and TUNNEL). The nearest were the cave shell's own
  chamber-or-passage split (bake/cave_shell/rooms.py `is_chamber()`, `WORD_CHAMBER`, `WORD_PASSAGE`): its lists moved into
  data/vocab/room_words.json, the split into the owner (`MasonryRule.chamber()`, `passage_named()`), and the shell now reads it from
  the found layer's record (found.json `facts.chamber`), so the two never part; and the corridor nouns MapBuildings already owns,
  read through it.
- One owner: the rule lives in `MasonryRule.in_rock()` and `of()` (registry row `room.masonry`); the bake's Python reads the record and
  decides neither cut rock nor chamber itself.

## Why
The user agreed with Fable's recommendation: the dwarves' halls are built and keep their kit; the ways and mines between them are rock
they cut. The user's word on duplicates is why the chamber split moved into the owner instead of being copied beside the shell's.

## Consequences
Refines [0218](0218-a-proven-cave-is-dressed-as-a-cave-in-a-stone-cutting-complex-as-cut-r.md) and
[0104](0104-one-wall-dressing-per-complex.md): within a complex, a passage or mine its readings call hewn is the people's cut rock
rather than the complex's kit. Indoor rooms (MMapper INDOORS) are outside `cut_in_rock()` as in step 2. NEEDS a found refresh (it
writes `facts.chamber`) and the bake.

## Sources
FIX.816 (steps 1-3); the coordinator's message relaying the user's words, 2026-12-03; Fable's night plan, call B
(storage, fable-1203-night PLAN.md).
