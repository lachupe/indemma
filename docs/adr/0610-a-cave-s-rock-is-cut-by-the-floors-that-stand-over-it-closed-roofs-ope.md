# 0610 — A cave's rock is cut by the floors that stand over it: closed roofs, open water under a bridge
Status: accepted, revised in part by 0617
Date: 2026-12-30   Decided by: the topic's architect (Ost-in-Edhil), after the user's yes to the layout that needs it
Tags: caves, bridges, water, bake   Tickets: FIX.2401

## Evidence
The user, 2026-12-30, asked whether the workshops of Ost-in-Edhil may move on condition that the rock over the water can be
opened: "Yes, this looks like exactly the right solution". The architect's assignment, 2026-12-30: "General water opening under
decks and adjoining banks with level exits, exact plane clipping and sealed dry roofs."

## Context
The rock shell knew its neighbours by the map's storey number. A bridge or a bank one storey up from a cave's water, but at
nearly its height, was treated as a room far above. The rock roof stayed shut over the water, and triangles that crossed a room's
side were kept or dropped whole, which left holes under dry rooms and splinters in the rooms above.

## Decision
1. The plane under a built room's floor cuts the rock below it exactly, on the room's rectangle. What stands above the plane is
   laid flat on it. A dry cave under a built room therefore keeps a closed roof, and no rock stands in the room.
2. Under a bridge (`room.bridge`) straight over a cave's open water, one storey up, the rock is open from the water up to the
   bridge, however low the water's own roof is. The rest of the bridge's rectangle has a rock top. The sides of the cut are rock, open only where the hollow goes on. A room filled with
   water to its roof (UNDERWATER) keeps its roof. (Revised in part by ADR 0617: the sides past which that water goes on.)
3. A built room that a level way joins to a cave, with floors less than half a storey apart, is beside that cave whatever storey
   the map gives it. This is asked of each way by itself: a second way into the same room from far below stays blind. The cave
   opens onto its side at its own floor, rock closes the step under the floor's edge, and no rock or hill stands in it above its
   floor. A built room of the cave's own storey keeps the shape it had.
4. The bake says which rooms of other storeys see each other through that open rock: a sheet of open water, the bridges over it and
   the rooms a level way joins to it (fact `cave.sights`). The game draws those rooms by name, never a whole storey, and hidden ways
   of the other storey stay rock (FIX.2412).
5. No list of rooms and no hand value: all of it follows from the rooms' heights, the terrain and the bridge fact.

## Why
Height decides what stands beside or over what in the game. The storey number is the map's way of drawing, and it differs from
the height as soon as a layout lifts a room.

## Consequences
- The same step under a hall of the cave's own storey (Moria 41094 beside 41091) is an older gap; FIX.2417 closes it the same way (fix/cave-shell-bake-1231, with the next bake).
- Corrected 2026-12-30 after the independent review: the low roof, the question asked of each way, and the unchanged own storey.
- On the map of 2026-12-30 rules 2 and 3 find no room yet. The layout that uses them, the workshops of Ost-in-Edhil, is a
  separate change by hand, after the review of this one.
- The bake's hole check still forgives edges under built rooms above; FIX.2407 narrows that.
- Refines ADR 0095 and FIX.1769. The two-dimensional field, the ribs and the walked ways stay as they were.

## Alternatives considered
Opening the roof over chosen rooms by a hand list: refused, the assignment asks for no room-specific code.

## Sources
FIX.2401, docs/plan/ost-in-edhil.md, FIX.2412, facts `cave.under_built`, `cave.deck_over_water`, `cave.level_with`, `cave.sights`.
