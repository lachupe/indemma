# 0563 — A visible window lets soft daylight into a silent room
Status: accepted, revised in part by 0585 (Moria rooms marked dark whose words name a window or shaft to the outside)
Date: 2026-12-26   Decided by: the user via the coordinator
Tags: rendering, art   Tickets: FIX.1949

## Evidence
2026-12-26, to the question whether a visible window should let some daylight into a room whose words say nothing about
light, asked with the recommendation below: "Would be great".

## Context
A roofed room took daylight only from its own words or from an open roof. A room with a window in its wall and no word
about light stayed as dim as a closed one.

## Decision
By day a visible window gives a soft daylight. It is less than daylight from the room's words or an open roof, which
show the room the outside; a window does not. A room the game marks
as dark stays dark. Hidden ways never count. The order is: dark gives none; the room's own words decide next; an open
roof gives daylight; else a visible window gives the soft one. By night the window gives nothing, the sun rules and the
sky backdrop are unchanged, and a soft window does not count as seeing outside. A window into another room gives none.

## Why
The recommendation the user accepted. No further reason was recorded.

## Consequences
`MapLighting.own_daylight` decides the order. `RoomGlazing.seen` owns whether a room has a window (registry row
`room.visible_window`): a building plan's glazing or a kit wall's window piece. The window takes the room's ambient
light `WINDOW_SHARE` (0.6, `src/runtime/render/map_lighting.gd`) of the way from the roofed fill to the open sky's
ambient, times the hour's daylight. The coordinator chose 0.6 on 2026-12-27 from pictures at 0.35, 0.6 and 0.85. The
coordinator ruled two points the user was not asked:

- The soft light stays below the open sky's ambient, adds no sun and shows no sky or backdrop. It is not bounded by the
  light inside a sunlit room: a roofed room whose words call it sunlit has the same ambient and sun on its own surfaces
  as a closed room (its fill from the sky lights only the ground seen outside), so by day a room with a window is lit
  more strongly inside than a sunlit one. What the sunlit room has more is the sight of the outside.
- The window share is added in instanced frames alone. In the shared world a roofed room keeps the roofed fill.
- A window is one the player really sees. The windows `RoomWindows` draws sit in the outer face of the wall and do not
  show inside, so they give no light. Giving those rooms an inner side is a separate matter.

## Amendment 2026-12-28: stated daylight is never dimmer than a window

Decided by: the user, 2026-12-28, asked with the pictures whether a visible window or a described light should brighten a room the game
keeps too dim: "would be great". Proposed by the Bugfixing session. Ticket: FIX.2126.

Changed: the first ruling above let a room with a window be lit more strongly inside than a room whose words call it
sunlit. In an instanced frame a room with daylight from its words or from an open roof now takes at least the window
share by day, window or not. It still shows the sky outside. There is one number, `WINDOW_SHARE`. The shared world, DARK
rooms, rooms whose words call them dim, dappled or dark, and the night are unchanged.

Why: a room described as sunlit was darker by day than a room that only has a window, which is backwards.

## Sources
FIX.1949; `src/runtime/rooms/room_glazing.gd`; `src/runtime/render/map_lighting.gd`; the coordinator's notes, 2026-12-26.
