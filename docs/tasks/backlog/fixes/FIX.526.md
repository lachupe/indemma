---
id: "FIX.526"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.797"
superseded_by: "FIX.797"
closed: "2026-12-12"
---

# FIX.526 — The Moria-gate stone used as every rock-wall way in; set high on the slope with nothing beyond (113001 Rocky Deadend)
## Goal and scope

The user, 2026-11-15, on Rocky Deadend 113001 (the Tower Hills, by the Grey Havens), with a picture: "Ouch, the stone with moria
gate entrance should not be used everywhere. Also the entrance is a few meters high and nothing in the room to the west".
Picture: `keep/finds/user-pictures/2026-11-15-rocky-deadend-113001-moria-stone.webp` (in keep/, beside the repo).

113001's words: "The vertical walls surrounding this deadend to the east, south and west leave no means to move in those
directions. An expanse of rolling hills stretch outwards to the north ... The ground here is littered with scree and boulders".
Exits: north, [west] (a hidden way). Panel: "Drawn: scree and boulders · inlay west: boulder stone · cliff west as slope ·
boulders"; "Missing: east cliff drawn as slope (DISAGREE) · south cliff drawn as slope (DISAGREE) · walled enclosure (no sides)
· moss and weeds on the rocks".

What the picture shows, three faults:
1. **The look:** the hidden way west is a big square block of veined grey stone with the West-gate of Moria's arch and tracery
   carved in its face. The user has seen this stone elsewhere: it is used as a general way-in look and must not be. The
   Moria-gate carving belongs to the West-gate of Moria alone. A plain hidden way in a rock wall takes a plain look: a crack,
   a recessed opening or a shut rough stone leaf (PortalIcon build_inset(), MAPEDIT.90). Or nothing visible, since it is hidden.
2. **The height:** the block stands a few meters up, on top of the slope behind the boulders. Its door's sill is far above the
   room's floor, so the way west is out of reach.
3. **Beyond:** nothing is drawn in the room to the west, where the way leads.

Related: the cliffs east, south and west are drawn as slopes (the panel's DISAGREE lines) where the words say vertical walls, so
the way in is set into a slope rather than a wall's foot. That may be part of fault 2.

Class (AGENTS.md principle 1): find where the Moria-gate stone is chosen. The likely source is a frame model or inlay pick by kind
("boulder stone"). Make it a named place's model only, used by the West-gate of Moria's own rooms and never by a kind. Count the
rooms that draw it before and after. A way in set into a wall stands at the wall's foot, sill at the room's floor; a rule test
over all inset or inlay ways covers this.

## Acceptance

- The Moria-gate stone is drawn only at the West-gate of Moria (a contract test forbids it anywhere else). Count before/after.
- 113001's hidden way west is a plain way in at the foot of the west wall, sill at the floor, in a look its words allow (scree,
  boulders, rock).
- No inset or inlay way stands with its sill more than a step above the room's floor (a rule test over the shipped ways).
- The room west of 113001 is drawn, or the ticket says why not.

## Validation

The two rule tests and the count; quick_gate. After landing, tools/verify_tickets.py capture of 113001 and three other rooms
that drew the stone before.

## Decisions and evidence

Filed from the user's picture; the model's source is not traced yet.

## Handoff / resume

Updated: 2026-11-15
Commit: none
Implemented: nothing
Validation: none
Next action: find what picks the Moria-gate stone for "inlay west: boulder stone" and count its rooms
Blockers / unverified: the source

## Covered by FIX.797 (2026-12-02)

This defect is one case of root-cause ticket FIX.797, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.797's proof must cover: when FIX.797 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.797

The Moria-gate way-in stone is one of the model-per-place cases (113001 Rocky Deadend); recheck that room when FIX.797 lands. Closed 2026-12-11 in the Track C triage: duplicate of FIX.797.
