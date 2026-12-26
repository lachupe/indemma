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
`room.visible_window`). The strength is the lighting's existing share for daylight through a cave mouth (`MOUTH_SHARE`
in `src/runtime/render/map_lighting.gd`), times the hour's daylight.
Open: the windows drawn by `RoomWindows` sit in the outer face of the wall, so they are counted although a player inside
the room may not see them. Whether they should count was not put to the user.

## Sources
FIX.1949; `src/runtime/rooms/room_glazing.gd`; `src/runtime/render/map_lighting.gd`; the coordinator's notes, 2026-12-26.
