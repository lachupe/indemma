# 0505 — Who owns a side: one wall a stretch, buildings and special rooms first, one ring round a town
Status: accepted
Date: 2026-12-21; decisions of 2026-11-05 to 2026-12-16   Decided by: the user (0036, 0105, 0127, 0234 with the coordinator); the coordinator (0403) and the Stabilization session (0402) on the user's reports
Tags: sides, walls, bake, kits, cities, miniatures, special-places, houses   Tickets: FEAT.67, FEAT.230, FEAT.271, FEAT.633, FIX.532, FIX.793, FIX.799, MAPEDIT.1453

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "there might be a miniature or instance logo behind. In this case the miniatore or instance should always take ownership though"
- "Double walls. or actually quadrupple of walls" (116335)
- "It is in general always a ring, except for exceptions: piers, harbours, ferries, places where descriptions literally state that there is
  some opening and exit out."

## Decision
**One owner a stretch** (from 0234)
- Each stretch of a side's line has one owner, chosen before anything is laid (`side_stretches.plan()`, fact row `side.stretch_owner`).
  Every other key lays round it. Nothing laid is taken away afterwards; the check after laying (T10) only fails, it never mends.
- Each key offers candidate stones by a pure function of its key. Only the owners' candidates are laid, by one writer. City ring towers and
  gates take part in the same plan. A ring's gate side keeps its kit door; a stone ring's gate side lays no enclosure course.
- The plan and its check read one cover (`islands()`): a hole shorter than half a cell counts as its own course's.
- Precedence: a miniature or instance (its logo or entrance front) behind a stretch always owns it, over a wall kit, city ring, cave mouth
  or any other key (a plain door or way in owns only the stretch it hangs in: 0531). Then a kit wall, a room drawn smaller than its cell, a built line before a heap course, a two-face edge before a lone
  face, the lower key.
- A key owns nothing where it has no reason to lay: a plot model's or mouth's span, a free arch's enclosure, a kit way whose modules cannot
  stand clear of the ways, or where its candidates stand nothing. A key left with nothing is held `stretch`, proven by `covered()`.
- Only reasons in `side_checks.ROOM_DRAWN` (`sea_cliff`) leave a side to the room's own builder.

**One wall a slot** (from 0403)
- One structural module stands in each slot: the owner face's (a whole file's, else the face the doorway's piece is built for), in its own
  half of the line.
- The other room's side is that wall's inner finish: a lining, its own piece as a flat veneer on the line, never a second module. A whole
  file is finished all round and takes none. T10 fails two structural modules at one slot. Linings decide no gap.

**Finishes** (from 0402)
- What dresses a wall's face (half-timbered upper storey, plinth, gable) is a finish of the piece that owns the stretch, chosen where the
  owner is decided. No runtime layer lays its own course on a side line. TownFacades stays deleted.
- Bree's upper storey returns as the town house kit's finish (FEAT.633), only on faces the bake marks a town house's street face.
  RoomWindows keeps its ground-floor windows.

**Special rooms** (from 0105)
- A room with a special icon or model lets it handle all its exits and sides. No kit walls in front and no grey seating slab.
- Decide per case whether it is an object in the room or a model that takes the room over; either way the special room handles its exits.
- Every other room keeps the two-sided rule: both rooms are checked for an exit.
- Where a building's model does not cover a side, the land's course closes the rest (ADR 0215, item 4).

**Buildings, cities, rings** (from 0127 unless marked)
- Every building has its own walls. The city wall is an extra layer: one ring round the whole place, higher and different in look, not on
  every room.
- Every town, village and camp has a ring even when its words name no wall; the words choose only its kind (stone, palisade, ruin).
- The ring is left out only at piers, harbours, ferries and places whose words state an opening out. These exceptions are assigned
  separately. (last sentence from 0105)
- The ring still stands where a special room touches the town's outside. (from 0105)
- A city's walls, gates and entrances belong to its icon or miniature. Side pieces put nothing on city sides. Paths: undecided. (from 0036)
- Seen from outside, a miniature's outer walls define its exits: the gates and openings where its ways leave.

## Why
One owner decided in one place removes the double wall at its source. A second layer on a line it does not own is a double wall by
construction.

## Consequences
- The wall is thinner on the lining's side. A doorway's centred arch stands proud of it (about 0.64 against 0.2), left for a follow-up.
  (from 0403)
- Related: ADR 0041 (the bake decides every side), 0135 (a settlement's side on the open land), 0331 (a piece's variant).

## Alternatives considered
A rule after laying that lays the loser again where stones fell: refused, since it lays twice and then deletes. (from 0234)

## Replaces
- 0036, 0105, 0127: decisions carried whole.
- 0234: carried. Dropped: step-by-step build notes of FIX.793 S4b and lists of deleted functions.
- 0402, 0403: carried. Dropped: the cause study's counts.

## Sources
The tickets above; bake/side_pieces/side_stretches.py, side_kits.py, city_ring.py; docs/contracts/facts.json.
