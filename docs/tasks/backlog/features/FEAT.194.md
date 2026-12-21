---
id: "FEAT.194"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.194 — Rope mechanics: tie a rope, see it hang, climb simply
## Goal and scope

The user, 2026-11-03, on "A sturdy rope has been tied here and descends below." and "A sturdy rope is hanging from above." (2 rooms each): this is rope mechanics. A player can tie a rope, which simplifies climbing.

Today: both lines are live lines of kind `rope` in data/items/room_objects.json (not loot, not a baked prop).

Design to settle:
- Draw a rope down the climb (below, or from above) while the line is in the live room contents.
- Climbing exits that need a rope or a climb check show the rope as the easy way; the click-to-move and walk tools prefer it.
- The actions: tie (carried rope, at a climb exit), untie, climb; the commands come from the help files (FEAT.187 audit) and a live check.
- Carried rope is an inventory item: a "Tie rope" verb in its menu where a tie is possible.

## Acceptance

- A room with the line shows the rope; taking or untying it removes the drawing; the way down or up is marked as easy to climb.

## Validation

A rule test (line to direction); a live look at one of the 2 rooms with the user's say.

## Handoff / resume

Updated: 2026-11-03 (play-test session)
Commit: none
Implemented: only the data classification (live_lines, kind rope)
Validation: none
Next action: after the ARCH.22b folder split, a worker reads the rope commands in the help files and designs the drawing; src/ waits
Blockers / unverified: the folder split; the tie and climb commands

## Refresh 2026-12-22

The wait for the folder split (ARCH.22b) is over: src/runtime and src/shared stand on main. The rest of the "Next action" can start.
