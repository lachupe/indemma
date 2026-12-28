---
status: current
checked: 2026-12-24
---
# Scanned surfaces on the wall kits (FEAT.743)

The wall kits' models have one colour picture for a whole piece. The kits in `data/props/wall_surfaces.json` are drawn with scanned stone and
plaster over it: `WallSurfaces.dressed()` finds the kit picture in the table's `maps`, reads the scan in the background (`KitLoad.late()`) and
gives the material `palette_scan.gdshader` when it is there. A picture without a map keeps the relief read from its colour.

## What decides which texel is which material

`tools/wall_surfaces.py maps` makes one map a picture from the models alone, on their own texture coordinates:

| Channel | Holds | From |
| --- | --- | --- |
| red, green | how far the surface leans along the face and up it | the round of a stone within a few centimetres of its edge, uneven; carving, from the picture's light and dark |
| blue | occlusion | the distance to the nearest hard edge |
| alpha, in sevenths | 0 the picture alone, 1 to 4 stone, 5 and 6 dressed stone, 7 the field | below |

- Triangles that meet at under 40 degrees are one surface: one stone. A mesh's seam within a face is no edge.
- A surface of 0.12 square units, 0.28 wide and more or less upright is stone; the rest (mouldings, ribs, lattice, tops) is dressed stone.
- The field is what stands at the depth most of the front or back stands at, between the two heights the table gives. It is plaster on the elven kits.
- Blue panes keep their picture.
- Neighbouring stones get different numbers and each number shifts the scan, so no grain runs across a joint. A stone cut by the end of a wall
  piece has the same number at both ends and goes on in the next piece.

## How it is drawn

The scan lies by world position on the main axis of each facet, so a long wall does not repeat piece by piece. Its tile is a whole share of a room and
of a storey: the window's moving origin does not move it. The kit's colour, tint, shade and saturation stay; the scan, graded to a mean of half
grey, multiplies them. Normal, roughness and occlusion come from the scan and the map.

| | Reads of a picture a pixel |
| --- | --- |
| Before, Fine ground on | 1, and up to 14 more within 10 units, 8 to 26 |
| Before, Fine ground off | 1 |
| Scanned, Fine ground on | 4, and 3 more within 16 units |
| Fine ground off now (Minimum and Laptop presets) | 1: the scan is neither drawn nor loaded |

`WallSurfaces.follow_ground_fine()` changes the walls when the setting changes.

Draw calls are the same: one material for a mesh, look and shade, as before. Video memory: 8 MB for the three layers once, 1.4 MB for each map in use.
A see-through wall (`Palette.faded()`) shows the kit's picture without the scan; a cut wall (`Palette.cut()`) keeps it.

## Remake

Each ambientCG set's 1K JPG files in a folder named by its id: `python3 -I tools/wall_surfaces.py pack FOLDER`, then
`python3 -I tools/wall_surfaces.py maps`. The layers' `make` fields are those of `assets/house_materials/README.md`.
A further kit: a row in `maps` for each picture, a row in `wears`, a scan if none fits, and `maps assets/wall_surfaces NAME`.
