---
id: "FIX.973"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.973 — Unfound secret door may be drawn as found: the hidden closure equals the found one on all 149 faces
## Goal and scope

From the Bake reshaping coordinator, 2026-12-07 (edges port findings), verbatim:

"Game fault candidate, secret doors: in the edge table the closure a character sees who has NOT found a secret door
("*".hidden on a face's runs) equals the found closure on all 149 faces with a secret exit across the six proof cuts.
Cause as read in the Godot step: the boundary is asked again with secrets hidden, but each door's record is kept from
before, so the second answer never differs; if the game draws `hidden` for an unfound door, an unfound secret door is
drawn as found. NOT yours to fix yet: needs ONE LOOK in the game at an unfound secret door (a picture; the laptop's
shots session does it when sessions restart); the Python port writes what Godot writes today; a fix goes into the
Python owner after the switch."

Fact and owner: <to read once the look confirms it; the fix goes into the Python edges owner after the switch>

## Acceptance

- One picture in the game of an unfound secret door shows whether it is drawn as found.
- If it is: the edges owner (Python, after the switch) writes the hidden closure from the door records as hidden.

## Validation

The look first; then the edges tests of the Python owner.

## Decisions and evidence

- Not to fix before the look; the Python port writes what Godot writes today.

## Handoff / resume

Updated: 2026-12-07 Europe/Riga
Commit: none yet
Implemented: nothing
Validation: none
Next action: one look in the game at an unfound secret door (the laptop's shots session)
Blockers / unverified: unverified until the look
