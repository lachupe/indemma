# 0501 — Inside an instance touching rooms are separate buildings unless a hand says one_roof, and indoor rooms meet
Status: accepted, revised in part by 0621
Date: 2026-12-21; decisions of 2026-12-11 and 2026-12-19   Decided by: the user (0334's rules drawn by the coordinator from the user's words)
Tags: rooms, roofs, instances, layout   Tickets: MAPEDIT.1427, MAPEDIT.1428, MAPEDIT.1437, MAPEDIT.1438, MAPEDIT.1471

Note: Accepted (merges accepted decisions; no new decision).

Note 2026-12-29 (FEAT.896): the decision stands. Where an instance holds several houses, or touching rooms of one house that no way in
view joins, the hand's `one_roof` names its rooms instead: a list of room groups, and only rooms of one group are joined. No group
holds two rooms that only a hidden way links.

Note 2027-01-01 (FEAT.944): a hand may also join two rooms of one place by a row of its own, outside a town too, see 0621.

## Evidence
- "temple is special case - we know it is one building, we added them into one instance ourself" (2026-12-19). Asked further, the user
  confirmed that two huts or buildings are joined only by an explicit hand statement, never because they touch.
- "if we make this room smaller, there is no need to leave the gap to the room to the east" (2026-12-11).

## Context
The east priest's temple was drawn as a village of separate roofs. The rule that joined it also put two Dunlending huts under one roof.
Both have the same shape on the map, so no rule tells them apart.

## Decision
**Inside an instance**
- Roofed rooms standing beside each other are separate buildings, with or without a way between them (that way is a door between buildings).
  (from 0434)
- Rooms standing over each other on one rectangle are one building. (from 0434)
- A hand's `one_roof: true` on the instance's space line (layout_hand.json, through tools/place_by_hand.py) makes its roofed rooms standing
  beside each other one building under one roof. The Last Bridge Fortress with the east priest's temple has it. (from 0434)
- A room stands at full height unless a hand gives its scale. The world and miniatures keep the square-root rule. (from 0334)

**Indoor rooms meet**
- Indoor rooms on neighbouring cells of one storey meet, in every instance where a hand or the layout drew one smaller than its cell: the
  room whose side lies on the cell line grows to the narrowed one, never over a third room or off its cell
  (`RoomPositions.meet_neighbours()`). (from 0334)

**In the world**
- Rooms joined by ways are one building. Houses in a row are separate buildings with a party wall. (from 0434)

**Ceiling pictures**
- A scene (a dome, a painting) is laid once over its room, centred and turned with it. Only entries marked `repeat` (painted skies, tracery)
  tile. (from 0334)

## Why
The user made the temple one building. Explicit exceptions are preferred over broad rules. (from 0434) A half-cell hallway was made narrow
for its shape, not to be a smaller house. (from 0334)

## Consequences
An instance the user sees as one building needs a `one_roof` line. (from 0434) Open: a dome on the roof over a domed room. (from 0334)
Checked by tests/one_building_smoke.gd and tests/one_building_map_smoke.gd.

## Replaces
- 0334: full height, meeting rooms and ceiling pictures carried. Dropped: "roofed rooms side by side are one building" (replaced by 0434).
- 0434: carried whole.

## Sources
The tickets above; data/overlays/layout_hand.json; fact rows `building.one_roof`, `room.meets_neighbour`.
