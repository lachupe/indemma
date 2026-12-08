---
id: "FIX.1005"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1005 — Regression: in the Blue Mountains halls (Kizdin Crafts) far walls are lit bright white while the near floor is dark; dungeon objects to remove
## Goal and scope

The user, 2026-12-08 evening, report from the client (request ade157a1ebf3e3dffce486cd88492d83, room Kizdin Crafts,
mume:9982930, space:the-dwarven-halls-of-the-blue-mountains, storey -3), verbatim: "there is some issue with lightning
of the background, remove objects in a dungeon". In chat: "I added new ticket, pull it. Important regression".

The full request, the picture reading and the camera are in [MAPEDIT.1370](../mapedits/MAPEDIT.1370.md) (filed by the
inbox as a map edit; this record owns it). Picture: <keep>/finds/request-pictures/MAPEDIT.1370.webp.

What the picture shows: underground, the near floor is dark with torch light, while far walls and columns of other rooms
stand bright white, as if lit by daylight; a round light pool lies on untiled ground at the lower left. Far rooms in a
dungeon should be dark (or not drawn), never lit white. Find which landing brought it (a regression) and fix that cause.

## Acceptance

- In the Blue Mountains halls, rooms away from the player are not lit brighter than the player's room; no white walls
  in the dark.
- The objects the user asks to remove are named with the user before anything is removed.

## Handoff / resume

Updated: 2026-12-08
Next action: bisect against the landings of 12-07/12-08 (far rings, PERF.14 dressing, FEAT.556 safe start, launcher
graphics) in the halls; ask the user which objects to remove.
