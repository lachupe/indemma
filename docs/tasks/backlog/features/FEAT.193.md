---
id: "FEAT.193"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.193 — Mirkwood webs that engulf an exit: the exit is blocked until burned
## Goal and scope

The user, 2026-11-03: "Foul webs span across Mirkwood, engulfing the exit south with their complex patterns." (9 rooms; one line per direction: down, east, north, south, up, west) is area-specific and important: the web blocks the exit until the player burns it.

Today: the six lines are live lines of kind `exit_block` in data/items/room_objects.json (not a loot heap, not a baked prop).

Related (the user, 2026-11-03, may be dynamic): "Thick cobwebs cover the tunnel, ensnaring you in their sticky strands." (2 rooms) is a live line of kind `web_hazard`: webs that ensnare whoever walks in, not tied to one exit. It shares the web drawing and the burn action; the ensnare effect itself comes from the game's messages.

Also (the user, 2026-11-03): "Clinging to some rocks, a web spans the chasm." (1 room, Unqalome) is printed only while the silky web item is attached there, so it is a live line of kind `attached_web`: drawn from the live contents (a web across the chasm), gone when the web is taken or removed. The item itself is the lootable silky web.

Design to settle:
- Draw a web across the named exit (the direction is in the line), in the room and on the neighbour's side, while the line is present in the live room contents; a baked prop only for the map's rooms that always have it would go stale once burned.
- The exit is shown as blocked (the walk and the click-to-move refuse it, with the reason), and the room's action menu offers the way through: burn the web (the command and the fire source need a help-file and live check; MUME's own word first, e.g. `burn web`).
- Burning removes the web at once and for the room until it regrows (a timer from the live reply).
- The map knows the cost: a route planner treats the exit as blocked unless the player carries fire.

## Acceptance

- In a Mirkwood room with the line the exit is drawn webbed and blocked; after burning it the exit is open and the web is gone.
- Walking tools do not path through a webbed exit unless asked.

## Validation

A rule test (line to exit direction); a live look in one of the 9 rooms with the user's say (spiders around: Idwar is low level, never fight them).

## Handoff / resume

Updated: 2026-11-03 (play-test session)
Commit: none
Implemented: only the data classification (live_lines, kind exit_block)
Validation: none
Next action: after the ARCH.22b folder split, a worker checks the burning command in the help files and designs the web; src/ waits
Blockers / unverified: the folder split; the burn command and fire source; the regrow time

## Refresh 2026-12-22

The wait for the folder split (ARCH.22b) is over: src/runtime and src/shared stand on main. The rest of the "Next action" can start. FEAT.658 (webs and spider places) holds the look of the webs.
