# 0585 — In Moria a window or shaft to the outside gives daylight even in a room marked dark
Status: accepted
Date: 2026-12-28   Decided by: the user
Tags: caves, rendering, art   Tickets: FEAT.755

## Evidence
2026-12-28, asked whether rooms whose words describe shafts of daylight but which carry the game's dark mark should get light by day:
"per lore as far as i know, there are windows. So daylight shall reach the rooms." and "if there is a windows, there is light (at day time)".

## Context
1,349 of the 1,368 Moria rooms in the study carry the dark mark. Until now the mark meant no sunlight, whatever the words said (the user,
2026-10-04). Some of these rooms describe large shafts through the mountainside, and one is "flooded with daylight whenever the sun shines".

## Decision
In Moria, a room whose words give it a window or shaft to the outside, or daylight falling in, has daylight by day, also when the game marks
it dark. The light follows the hour and the weather and is gone at night.

A window into another hall or an unlit street gives none. Neither does a window that is sealed or destroyed, nor an air shaft that the words
call dark, narrow, blocked or endless. The books support a room's words and never add a window to a room that names none.

## Why
A window means light by day. The books describe Moria the same way: windows and light shafts near the mountainside, darkness deeper in.

## Consequences
- Revises, for these rooms only, "a room the game marks as dark stays dark" in [0563](0563-a-visible-window-lets-soft-daylight-into-a-silent-room.md) and the same rule in
  `tools/readings_light.py`. Every other dark room stays as it is.
- The rooms, their strength and their quotes are in [the Moria design](../plan/moria-design.md#daylight). The strengths are a proposal, not the user's.
- Today `MapLighting.own_daylight` returns no daylight for the mark before it looks at the words. The build needs a recorded daylight fact
  that is read first, with its quote. No room numbers in the client.
- Drawing only. Whether the sun harms a troll in a room stays the game's own business.
- Open: whether the same rule should hold outside Moria. Not asked.

## Sources
The room words; `src/runtime/render/map_lighting.gd`; `indemma-knowledge/readings/moria-voids-2026-12-28/`.
