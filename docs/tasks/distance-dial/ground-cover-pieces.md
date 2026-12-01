# Ground cover pieces under the dial (from the Land and skins session, 2026-11-16)

Input for FEAT.298. "Rank" = thins by rank and shrinks; "size" = shrinks only, count fixed; "fixed" = not on the dial.

| # | Piece | Behaviour | Why |
|---|---|---|---|
| 1 | Growing grain stalk clumps | rank + size | stand on the furrow ridges; rank removes some along a ridge, survivors shrink, positions stay on the fixed ridges |
| 2 | Stubble (harvested grain) | rank + size | as 1 |
| 3 | Sheaf stooks and haycocks (models, every 4th ridge) | size + a light rank: the number may grow with distance too, but much less than a forest's (the user, 2026-11-16) | they say "harvested" from afar; a field of many small stooks still reads as harvested |
| 4 | Vegetable beds (models) and leaf clumps between | rank + size | beds keep their ridge positions |
| 5 | Vine rows (models end to end on every 2nd ridge) | height only, no rank, fixed spacing | a gap or a shorter piece breaks the row that reads as a vineyard |
| 6 | Orchard apple trees (grid along the row direction) | rank + size | planted at the finest spacing; rank thins it evenly |
| 7 | Plant models in accent patches (heather, gorse, nettles, brambles, reeds, elanor, niphredil, thicket...) | rank + size | stay inside the fixed patch masks |
| 8 | Stand-in clumps for accents without a model (thistles, roses, wildflowers, clover, weeds, bracken, thorns) | rank + size | as 7 |
| 9 | Counted pieces (stumps, fallen trees 1/3/6 per cell; "few" accents, one or two) | size only | the count comes from the reading and must not change with distance |
| 10 | Accent stones and boulders | small stones rank + size; mid boulders size only | the few boulders are "the rocky field" from afar |
| 11 | Ground tufts (grass blades, heather tufts, marsh-edge reeds, small stones on scree/gravel) | rank + size | the main fill, the most numerous, the first to thin |

## Fixed, never on the dial
- Patch masks (accent patches, the "few" blob), furrow and row spacing and direction, field edges and margins, the
  room-centre blend (radial core 0.3, reach 0.7). These say WHERE things are; changing them makes the ground swim, and the
  CPU twin in `cover_plan.gd` must equal the shader (`cover_ground.gdshaderinc`).
- Clearances: 2.5 units round a room's middle (CLEAR_MIDDLE), paths, water, slopes over 0.7, rooms with their own floor.
  Figure-scale play space.
- The ground textures' tiling (3.2 and 13.7 units). The finer near layer fades by pixel size, not by the dial.

## Mechanism (Land and skins' proposal)
- Plan each 2x2-cell chunk ONCE at the finest level (`cover_plan.gd`, about 1.6 ms per cell on a worker, cached by focus);
  never re-plan per frame. Density becomes "per area at the finest rank".
- A rank per instance in INSTANCE_CUSTOM; `cover_clutter.gdshader` chooses size and which ranks show from uniforms.
- Today the shader's shrink uses the camera distance (between 3/4 of the reach and the reach). FEAT.298 switches it to
  the dial's value: distance from the FIGURE plus zoom (FEAT.294).
- ThinkPad budgets are counts per view (near tier 12k clumps, 220 models): more ranks far away needs new numbers (FEAT.300).
