# 0600 — A gate you walk through opens like a house: its lid comes off
Status: accepted
Date: 2026-12-29   Decided by: the user
Tags: rendering, gates   Tickets: FEAT.902, MAPEDIT.485

## Evidence
The user, 2026-12-29, about standing under Tharbad's north gate: "I think we need to handle such places as other homes. There should be a
ceiling, a lid, which then "hides"". Earlier the same day: "When entering the nice, massive gate. The actual gate disappears. Feels
awkward."

## Context
The gate tower was one model faded as a whole to the see-through opacity while the character stood under it or it stood in the camera's
way. Standing under it, the gate all but vanished, and its front still lay over the figure.

## Decision
A gate, gatehouse or tower passage the character walks through is shown as a house is.
- Character outside: the whole gate, solid; see-through only while it stands between the camera and the character.
- Character inside: the lid (everything above the passage's ceiling, the vault with it) is not drawn. The walls below it stay, closed by
  finished stone tops, with their leaves and ironwork. A wall is see-through only while it stands between the camera and the character, at
  the house walls' opacity. Nothing but the lid goes away whole.

## Why
The user wants such places handled as other homes.

## Consequences
For gates this replaces MAPEDIT.485's wish that the gateway's model turn transparent when the character enters it. Tharbad's north gate is
built so (`SideKitDraw.OPEN_FORMS`, `tools/house_lab/city_towers.py`). Other gate rooms with something drawn over the way are not yet
built so.

## Sources
FEAT.902, MAPEDIT.485, `docs/current/room-rendering.md`.
