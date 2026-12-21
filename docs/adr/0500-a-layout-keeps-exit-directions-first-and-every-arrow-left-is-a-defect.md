# 0500 — A layout keeps exit directions first, and every arrow left is a defect
Status: accepted
Date: 2026-12-21; decisions of 2026-10-10 to 2026-11-10   Decided by: the user
Tags: layout, exits, directions, miniatures, map-edits   Tickets: FEAT.140, MAPEDIT.541

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "Exit directions are most critical. Sizes of the halls may affect some layouts for sure, but directions, visibility of the tunnels ... is
  important." (2026-10-29)
- "If there is an arrow - there is most likely something to fix." and "No rule of 10, even rule of 1" (2026-10-10)
- "Follow the exits, place the layer one level below, visible and with diagonal connectors" (2026-11-10)

## Decision
**Precedence in any derived or generated layout** (from 0014)
1. Exit directions are hard. A compass exit may get longer, never sideways or diagonal. An up exit goes up, a down exit down. Exceptions
   backed by the description are explicit and inspectable.
2. Sight lines along tunnels and corridors stay straight.
3. Heights come from the text.
4. Hall sizes come last: a hall grows only if its doors and corridors stay straight.
- Loops, corridors, crosses, halls with doors and stair runs are rigid shapes placed first. Only big features (shafts, huge halls) bend
  whole corridors. No room falls out of its shape.
- "Exits drawn as their direction" is reported after snapping to cells.

**Places in layers** (from 0045)
- City steps, Riverbluff and the like are laid out by their exits: the lower layer one level below, visible, joined by diagonal connectors,
  following the user's advice in the individual tickets.

**Arrows** (from 0097)
- An exit drawn as an arrow because its rooms are not neighbours is a defect to analyse, never an accepted state.
- Any displacement counts: an exit longer than one cell is cut (`space.cut` 2).
- Fix each with the least change for the same gain: move one room into a free neighbouring cell, or squash a room or a short line; else a
  space in a free slot. Leave it only with a stated reason (one-way, maze, random or magic exit, deliberate cut).
- The finder is an offline tool that proposes. Accepted placements are stored in the shipped layers with the arrow they remove as evidence
  and an undo. The game draws them as stated.
- Every layout change reports its arrows per area and by cause as the headline number. Candidates are ranked by arrows removed, and the
  arrows left are listed as to-do items.

## Why
Directions and tunnel sight lines are what a player reads; hall size is secondary. (from 0014) An arrow shows the layout failed to put
joined rooms side by side. (from 0097)

## Consequences
Whether a space is a miniature or an instance: ADR 0502. Ways between rooms not stacked: ADR 0506. Outdoor heights: ADR 0018,
0203. Old cells of moved rooms: ADR 0187, 0281.

## Replaces
- 0014, 0045, 0097: decisions carried whole. Dropped: the Moria preview and Dunland village examples.

## Sources
The coordinator's notes of the dates above; FEAT.140; MAPEDIT.541.
