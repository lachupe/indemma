# 0617 — A bridge over a cave's open water looks out where that water goes on past its side
Status: accepted
Date: 2026-12-31   Decided by: the topic's architect (Ost-in-Edhil)
Tags: caves, bridges, water, bake   Tickets: FIX.2486

## Evidence
The architect's decision, 2026-12-31: "where the open water under a bridge continues across its side into a connected open-water room, open the
rock toward that water up to the deck room ceiling. ... Seal the roof and ends, keep outer sides, dry and underwater roofs closed. Derive from
geometry and connectivity, no room list."

## Context
ADR 0610 decision 2 opened the rock under a bridge, straight down to the water. From the two bridges of Ost-in-Edhil the water still could not be
seen: the bake stood a wall on their long sides, because they are under the ground, and past the side the rock left the water a neck a few
units wide. Looks out of 13361 to the north ended on rock at the side itself 82 times in 100, out of 13367 to the south 90 times.

## Decision
1. This replaces the last part of ADR 0610 decision 2, "The sides of the cut are rock, open only where the hollow goes on", for the sides named
   here. The rest of that decision stands.
2. Where the open water under a bridge goes on across one of the bridge's sides into another room of open water, joined to it there by a way
   with no door, the rock is open over the whole stretch of that side the other room lies along, but for the rock at its ends: from the
   water up to the edge of the bridge's ceiling, as far as the middle of the other room.
3. The roof over that opening is closed and ends at the side just over the edge of the bridge's ceiling (4.0 over the floor, the edge at 3.93).
   A ceiling of every finish closes an open side from that edge up, at least 0.35 high, so nobody on the water looks in over it. A dry cave
   under the bridge beside the water keeps its closed roof and stays shut from the water: the rock between them stands a little way in under
   the bridge, with an upright bank under its edge.
4. Every other side stays as it was: a side past which no such water lies, a way with a door or a hidden one, a room filled to its roof
   (UNDERWATER), a side it shares too little of with that room, and one beside which a room of the bridge's own storey stands. The rock on a
   closed side comes forward at its top to meet the bridge's ceiling, so that no look up passes between them.
5. A bridge under the ground that spans open water of the storey under it stands no wall on its long sides, as a bridge under the open sky does.
   Both halves belong together: the wall gone alone shows bare rock.
6. No list of rooms and no hand value: all of it follows from the rooms' cells, their terrain, the bridge fact and the ways.

## Why
A bridge over water is there to be looked out from; the words of both rooms speak of the water they span.

## Consequences
- On the map of 2026-12-31 the rule finds two sides: 13361 to the north and 13367 to the south, both toward 13386. The grotto 13385 beside the
  water loses a thin strip of floor at its closed end; no point of the water rooms one could walk is lost.
- Which rooms see each other (fact `cave.sights`), the ways and the walking lines do not change.
- Revises ADR 0610 in part (decision 2).

## Alternatives considered
Opening only the half of 13361's side that lies over the water: the bridge's other half would still look at rock with the same water behind it.

## Sources
FIX.2486, docs/plan/ost-in-edhil.md, facts `cave.deck_over_water`, `cave.water_past`.
