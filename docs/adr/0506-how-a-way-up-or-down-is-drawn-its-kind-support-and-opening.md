# 0506 — How a way up or down is drawn: its kind, support and opening
Status: accepted
Date: 2026-12-21; decisions of 2026-10-11 to 2026-12-17   Decided by: the user (0185 via the coordinator; the pier under FIX.1200 by its worker)
Tags: ways, bridges, ladders, caves, layout, bake   Tickets: FIX.795, FIX.879, FIX.1000, FIX.1200, FIX.1207, FEAT.272, MAPEDIT.1293, MAPEDIT.1296

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "ONE stair going up, no exit down really needed, just an arrow" (2026-10-11).
- "this ladder down, could it be attached on the side of the bridge? WE should do this for all bridges with exit down, really".
- "Always a ladder (Recommended)", "Rock face climb (Recommended)", "Cut real holes (Recommended)": options the user chose in December.

## Decision
**Rooms that are not stacked** (from 0098)
- One stair or path in the lower room, at the side or corner facing the upper room, climbing toward it, about a third of the old width. The
  upper room builds nothing and shows only the arrow.
- Prefer a real drop between the two rooms over a gentle rise. The flight meets the floors' gap. Border ledges and existing stairs gain no
  second flight. Outdoor heights follow ADR 0018 and 0203.

**Climbed ways: climb, ladder, rope, rope ladder**
- The kind the words name is kept. Lack of a support never turns it into stairs, a slope, a hole or a trapdoor. (from 0408)
- It stands against the first of: a hand's or entrance's model on the way, or the far room's frame front beside the room; a cliff or wall
  face of the room's sides; the tree of a room up a tree; a deck's side. It moves there, its back to the support, and the record's `support`
  says which. A hand's place keeps its spot. (from 0228)
- With no support it stands free at its spot, `branch: "free"`. (from 0408)
- A hand's choice, or words naming another kind (stairs, a hatch, a hole), decide as before. (from 0408)
- A climb or a hole up with nothing drawn overhead and no model of its own is a rock face with hand-holds, in the room and on the shaft rim
  alike, never a rope, frame, slab or railed landing in the air. Overhead is read from what the way leads into: both rooms under open sky
  and the far one with none of `overhead_marks` (data/props/way_shapes.json). Trapdoors, ropes, rope ladders, ladders, trees and ways with a
  model keep their look, as does every way under a roof. (from 0426)
- "In the ground" means a way down: a sentence that names only the other side never makes a way up a hole; a sentence naming no side still
  does. (from 0426)

**From a deck** (from 0228)
- A bridge: a ladder beside the deck, at its end on the bank (a hand's bare point chooses end and edge), just past the edge. Its foot is on
  the bank where the land under its whole line is no higher than the foot, else on a pier at the river's surface.
- Through the deck only where the words name a hatch, a trapdoor or a hole. Stairs or a slope named by words or hand are a flight on the
  bank. Where no ladder can drop beside the deck, a flight on the bank stands (`branch: "no support"`).
- A tree deck: a ladder or rope beside it, never a slope or flight taken from the lower room's words (the user, 2026-12-04).
- A pier or dock over water: a ladder past the end it runs out to, or the water side nearest a hand's bare point, whatever the deck's width
  and never a column through it, its foot on the water or on ground that stands higher (FIX.1200).
- A deck less than 1.0 over its water: the way still ends on the surface, and the ladder goes on under it until it is 1.0 long or stands on
  the bed. Onto a bank less than 1.0 under the deck there is no ladder (the adviser, 2026-12-22, from the user's "ladder would be better";
  FIX.1426).

**In caves**
- Two cave rooms side by side with no passage in the rock, on two storeys, or on one storey where the floors differ and the way is closed (a
  one-way, a ladder, a climb, a door): a ladder against the lower room's wall up through its ceiling, and the arrow in the
  upper room (`branch: "climb at side"`). Never steps in rock. A hand naming a kind that is no climb keeps its plain way. Where the way is behind a door and the words name a slope, a
  sloping side passage runs behind the closed door instead, where its line stays clear. (from 0228)
- A way up opens the rock ceiling over its own footprint, as a way down opens the floor. A hidden one stays uncut. The bake writes the spot;
  the game searches for none and cuts no second hole. A hand's place, a way over the ground and an off-deck way keep the game's path. (from
  0185)

**In the land**
- A way down in a room whose ground the land draws is seen through a real hole cut at its opening, with its well, lining and stairs or
  ladder. No painted opening. (from 0247)

The material of a stair and stair models that stand in for a way: ADR 0330.

## Why
A ladder in the open or half in stone is not a way, two pieces for one exit confuse the direction, and the room's words are the spec.

## Consequences
- The room under a bridge follows ADR 0108. Front stairs' footing: ADR 0497.
- Open: FEAT.272's rules for choosing kinds, whose ADR is to supersede 0098's part. The look of the ladder beside a deck (FIX.795).

## Replaces
- 0098, 0185, 0247, 0426: decisions carried whole. Dropped from 0247: "until it lands, the painting stays" (built).
- 0228: carried with both amendments. Dropped: the free-standing fallback for climbed ways (replaced by 0408).
- 0408: carried whole. Dropped: counts of changed ways.

## Sources
The tickets above; bake/ways/way_lean.py, bake/ways/deck_ends.py `deck_of()`, src/runtime/rooms/way_mouth.gd; fact rows `way.kind`,
`way.vertical`, `way.land_hole`, `way.open_air_face`.
