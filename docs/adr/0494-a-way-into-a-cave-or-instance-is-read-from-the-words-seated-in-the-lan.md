# 0494 — A way into a cave or instance is read from the words, seated in the land and kept modest
Status: accepted
Date: 2026-12-21; decisions of 2026-10-10 to 2026-12-16   Decided by: the user (0249 via the coordinator)
Tags: entrances, instances, caves, land, water, bake   Tickets: FEAT.224, FEAT.228, FIX.539, FIX.548, FIX.904, FIX.1173, MAPEDIT.25, MAPEDIT.90, MAPEDIT.330

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "instances ... need and deserve embedding into the world."; "There is no excuse" for a missing or unseated entrance beside a hill or
  cliff.
- "I do not want the entrance itself to be too big. I want it to be modest, but the land behind it to be big enough."

## Decision
**Read first**
- Before placing or styling a way into an instance or miniature (hand Portal, icon or model), read both rooms' descriptions and the exit's
  door name and flags, and quote them in the record. Derive what the entrance is cut into, its material and kind, where it stands and what
  surrounds it. Briefs say so, a capture review checks it, and entrances of the same area are checked too. (from 0131)
- Research per instance: its type, every entrance with kind and place, and a representation per type. Preferences: a cave mouth on solid
  rock; a palisade and gate for cities and villages; simple doors for houses and towers; for some a modelled building outside with the rooms
  drawn on entry. (from 0046)
- The bake shapes land, approach, walls and surroundings. Never an icon on unchanged land, never a guess by the game. This work is not
  parked behind refactors. (from 0046)

**Seat, in this order**
1. A hill, mountain or cliff in the neighbouring room: set the entrance into it; an existing high face is the mouth's back wall. (from 0100)
2. A cave mouth whose cell beyond is free in the world (the cave's rooms stand in their own frame): a proper entrance set into raised land,
   a hill, rock face or cliff, big or small as the cell allows, however flat the land round it. The raise follows the land's own rules,
   never a box. (from 0401)
3. On water or in an open flat room: raise the ground, add a hill or a cliff. (from 0100)
4. Last, a small closed rock with a very small black opening. (from 0100) A cave mouth takes it where the cell beyond is taken and the land
   is flat, drawn 1.5 to 2 times its size of 2026-12-16 so it reads as a cave's entrance. (from 0401)
- Never "nothing drawn" on land. When the land stage refuses a seat (`unlaid`), check the neighbour's land first. The warning list of
  `tools/entrance_report.py` goes to zero. (from 0100)
- A place entered from two rooms may stand on their border with a model that shows both entrances. (from 0100) Icons there: ADR 0158.
- Building fronts follow ADR 0163: outside the doorway, inside the room only as the bake's last resort.

**Limits** (from 0132)
- E12 (a mouth's land moves no point of another room's stand area or walk) and E21 (a pocket's rim steps at most the face height of its
  look, `mouth_land.rim_most()`) are hard verify rules. No hand or water seat bypasses them.
- 2026-12-23 (FIX.1382, the map-edit round's reading of E12): a one-way fall from a bank into the mouth's own room is no walk under E12.
  The fall's source room's stand area stays protected, and `moved_others` does not count the fall's strip. A pair of rooms with any
  other way between them keeps its walk.
- Within them prefer seats well inside the range, accept near the top, else a shallower pocket, else unlaid: the small rock, or at water the
  waterline rock.

**Size** (from 0101)
- The opening or frame is small. The land behind is sized from the opening: it covers its top and both sides with a margin, is flat where
  the frame touches, reads as land of the surroundings and is never huge.
- Hidden culverts and burrows may be crawl-size, about 2 units high. Under the Dike, 4957 east gets one. (from 0059)

**Form**
- A cave mouth is a rock face, a hill or an under-rock opening facing its exit. A hole only for a true down exit or a hand-picked list.
  Small caves of 1-2 rooms entered from open ground are always their own inside place behind the mouth. (from 0043)
- A gate in a mountainside is an entrance in the mountain wall with a prominent leaf, only its top lip and door showing, following the words
  (an orc gate: orc-hewn frame, studded doors). No generated mountainside block. Special models stand on the real land and bring no hill of
  their own. A gate that exists in the game has its leaf. (from 0082)

**At water**
- A mouth from water is always drawn, as high above the water as possible. (from 0132)
- With no pocket and the water room under a bridge's deck, it is a dark opening in the face of the bridge's stone abutment at the way's
  side, its sill at the water, never a rock standing in the water. Only `bake/planes/mouth_choice.py` decides it. With no bridge it stays
  the rock at the waterline. (from 0249)
- A place hidden behind a waterfall is an instance seen only from inside; none of its rooms is drawn outside. Outside the water really falls
  (water, spray, a pool), with at most a dark opening behind it. A way through falling water is never a door piece (7430 to 7457). Such
  places are hand entries, as 119476 and the rooms east and up of it; check that the fall draws. (from 0099)

## Why
The entrance is where the player meets an instance; icons drawn by rule contradicted what the rooms say.

## Consequences
Open: a bridge with a model, or in a place's own frame, has no abutment drawn, so the opening brings its own stone;
a deck lower than the opening is not read. (from 0249)

## Replaces
- 0043: carried. Dropped: "on flat ground at least a hump, preferably a proper rock formation", which seats 2 to 4 now decide (0100, 0401).
- 0046, 0059, 0082, 0099, 0101, 0131, 0132, 0249: decisions carried whole; examples and counts dropped.
- 0100: carried. Dropped: the squeeze-in of a building into a third of the parent room (withdrawn by ADR 0163); "tinier" for the last rock
  of a cave mouth on flat land (replaced by 0401).
- 0401: carried whole.

## Sources
The tickets above; bake/planes/mouth_relief.py, mouth_land.py and mouth_choice.py; fact rows `wayin.seat`, `wayin.look`, `wayin.drawn`.
