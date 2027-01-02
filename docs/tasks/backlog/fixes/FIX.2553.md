---
id: "FIX.2553"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2553 — Bridge across the Fissure 5110: black hairlines and an open corner in the flat rock face to the cave
## Goal and scope

Request: a line of FIX.2533, seen in the pictures of 2027-01-02: "5110: black seams in the rock panels".
Outcome: the rock face round the opening from 5110 to the cave has no black lines and closes at its corner.

What is known: the face belongs to neither side kit nor side pieces. side_pieces.bin holds pieces for 5110 south and west only
(house_parts/fornost/wall and corner); 5110 north and east are open exits without pieces. By exclusion the face is the cave
shell's end at 5111 and 5109 (bake/cave_shell). Seen from 5110 at eye height: upright hairlines left and right of the opening,
a level one near its top, and a wider black line, floor to ceiling, in the corner of the two faces. Not yet known: whether the
lines are cracks between shell tiles or faces that do not meet. Wrong light (FIX.2551) is not the cause of an open corner.

Also to decide there: the words of 5110 speak of a hewn passage within a fissure, yet its closed sides stand as Fornost masonry.

Fact and owner: the cave shell's faces, bake/cave_shell.

## Acceptance

- From 5110 no black line shows in the rock face to the north or the east, nor in the corner between them.
- The bridge, the chasm and the ways through stay as they are.

## Validation

Capture rooms: 5110
Eyes to the north and to the east.

## Handoff / resume

Updated: 2027-01-02
Next action: read the shell's faces at the line 5110/5111 and say which edges are not shared.
