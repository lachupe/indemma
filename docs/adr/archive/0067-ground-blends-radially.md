# 0067 — Grounds blend radially from room centres over a regional ground; fields keep strict borders
Status: superseded by 0498
Date: 2026-11-16   Decided by: the user
Tags: land-cover, ground, art   Tickets: FEAT.290

## The user's words
> do both

(on the regional ground and the room patch.)

## Decision
- The blend is radial from each room's centre: the room's own ground is pure within about 0.3 of the room size and mixes
  with the neighbours further out by distance to their centres; corners mix all four rooms.
- A regional ground, worked out by the bake from the rooms around each cell, runs through; a room's own ground shows as a
  patch round its centre, sized by how sure and how wide the words are (whole room = most of the room).
- Patches and accent tints fade toward the regional ground with camera distance.
- Crop fields keep straight, strict borders (an edge band of about 0.05) and a narrow headland strip between plots.
- Recognition comes from pattern plus 3D ground detail, not colour; ground textures need the character the mountain
  textures have.

## Why
The first look was patchy and bright and could not be read by colour.

## Consequences
Supersedes [0066](0066-ground-blend-edge-bands.md).

## Sources
The coordinator's notes, 2026-11-16.
