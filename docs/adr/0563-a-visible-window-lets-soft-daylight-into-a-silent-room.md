# 0563 — A visible window lets soft daylight into a silent room
Status: accepted
Date: 2026-12-26   Decided by: the user via the coordinator
Tags: rendering, art   Tickets: FIX.1949

## Evidence
2026-12-26, to the question whether a visible window should let some daylight into a room whose words say nothing about
light, asked with the recommendation below: "Would be great".

## Context
A roofed room took daylight only from its own words or from an open roof. A room with a window in its wall and no word
about light stayed as dim as a closed one.

## Decision
By day a visible window gives a soft daylight, weaker than in a room whose words say it is sunlit. A room the game marks
as dark stays dark. Hidden ways never count. The order is: dark gives none; the room's own words decide next; an open
roof gives daylight; else a visible window gives the soft one. By night the window gives nothing, the sun rules and the
sky backdrop are unchanged, and a soft window does not count as seeing outside. A window into another room gives none.

## Why
The recommendation the user accepted. No further reason was recorded.

## Consequences
`MapLighting.own_daylight` decides the order. `RoomGlazing.seen` owns whether a room has a window (registry row
`room.visible_window`): a building plan's glazing or a kit wall's window piece. The strength is the lighting's existing
share for daylight through a cave mouth (`MOUTH_SHARE` in `src/runtime/render/map_lighting.gd`), times the hour's
daylight. The coordinator ruled two points the user was not asked:

- The soft light is never stronger than what a room whose words call it sunlit gets. In the shared world such a room
  gets only the roofed ambient, so the window share is added in instanced frames alone.
- A window is one the player really sees. The windows `RoomWindows` draws sit in the outer face of the wall and do not
  show inside, so they give no light. Giving those rooms an inner side is a separate matter.

## Sources
FIX.1949; `src/runtime/rooms/room_glazing.gd`; `src/runtime/render/map_lighting.gd`; the coordinator's notes, 2026-12-26.
