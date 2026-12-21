# 0498 — Ground and plants come from the room's words, blend from room centres and carry an amount
Status: accepted
Date: 2026-12-21; decisions of 2026-11-15 to 2026-12-02   Decided by: the user
Tags: land-cover, ground, readings, growth, placement, art   Tickets: FEAT.196, FEAT.249, FEAT.290, FEAT.298, FEAT.306, MAPEDIT.1194, FIX.798

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "Amount is per installation, from the words" (2026-11-17)
- "keep the grass etc, note it down, close the ticket" (2026-12-02, Bald Hills 5911, whose name says bald and whose description says clad in
  grass, moss and young conifers)

## Decision
**What grows and lies there**
- The ground's detail (plains, fields, grass, flowers, rock types, road kinds and their blends, culture floors) comes from the existing
  readings. The user is told if they need extending. (from 0065)
- Where a room's name and description disagree about land cover or growth, the description wins. A name fact (Bald, Forested, Thorny,
  Barren) applies only when the words name no cover or growth. Order: hand, words, name, default table. (from 0211)
- Rooms with no ground words take the neighbours' ground, then the area default. (from 0065)
- No seasons except snow. The existing snow handling stays untouched. (from 0065)
- Rock types: all 11 families plus scree. Earth types (sand, dunes and more) too; dunes are rippled sand. (from 0065)
- Stooks and haycocks stand on harvested fields. (from 0065)

**How much**
- Every installation carries an amount from its words: `counted(n)` is exactly n, near and far, never multiplied and never dropped by a
  budget first; few; many; littered (loads all over the room, far more than the old scatter cap). (from 0072)
- Named plants are patches, like marsh pools. The whole room only when the words say the whole field is covered. A passing mention gives
  small but noticeable patches. (from 0065)

**Who places it**
- One placing function for cover pieces (area or mask, clear places, density row, seed to ranked poses), its numbers data rows, so that
  trees can use it later. (from 0072)
- A neighbour's side effect (forest thinning toward a plain) is read by ground, cover and trees from one falloff. A room's kind is never
  assumed to run uniform to its edge. (from 0072)

**How grounds blend** (from 0067)
- Radially from each room's centre: the room's own ground is pure within about 0.3 of the room size and mixes further out by distance to the
  neighbours' centres. Corners mix all four rooms.
- A regional ground, worked out by the bake from the rooms around each cell, runs through. A room's own ground is a patch round its centre,
  sized by how sure and how wide the words are (whole room: most of the room).
- Patches and accent tints fade toward the regional ground with camera distance.
- Crop fields keep straight, strict borders (an edge band of about 0.05) and a narrow headland strip between plots.
- Recognition comes from pattern plus 3D ground detail, not colour. Ground textures need the character the mountain textures have.

## Why
The first look was patchy and bright and could not be read by colour. (from 0067) The description is the fuller, more specific text.
(from 0211)

## Consequences
Bald Hills keeps its grass, moss and young conifers. (from 0211) What may stand on walking areas and ways: ADR 0503. Country
roads and town paving: ADR 0076, 0385. The same words-over-name order for summits: ADR 0443.

## Replaces
- 0065, 0067, 0072, 0211: decisions carried whole. Dropped: FIX.798's step number and the closing of MAPEDIT.1194.

## Sources
The tickets above; the coordinator's notes of the dates above; fact row `land.growth`.
