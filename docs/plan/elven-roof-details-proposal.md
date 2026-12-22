# Elven roof details: struts, chimney, arched eave (FEAT.633, proposal)

Status: proposal of 22 December 2026. Nothing here is built. The user sees the roof of [ADR 0530](../adr/0530-elven-roofs-are-steep-with-a-slight-curve.md) first and then says which of the three they want.

The ideas come from the picture the user named, a commercial set of tabletop houses. Its models, outlines and textures are not copied. All measures below follow from our own parts:
the wall is 4.15 m high in bays of 4 m, the eave reaches 1.3 m past the room's side, its lip lies 0.4 m over the wall's top.

## Parts

| Part (slot) | Measure in metres | Triangles, at most | What it is |
|---|---|---|---|
| `eave_strut` | 0.14 wide, 2.2 high, 1.1 out | 120 | One slender bow of pale carved wood. Its foot sits on the wall 1.9 m over the floor, its head under the eave |
| `eave_strut_corner` | the same, 1.55 out on the diagonal | 150 | The same bow at an outer corner |
| `elven_chimney` head, course, foot | shaft 0.8 x 0.8, course 1.0 high | 250, 60, 150 | A narrow plastered shaft with a small open crown. The foot is cut to a steep slope |
| `eave_arch` | 4.0 wide, clear arch 2.6 wide, 0.9 high | 600 | Replaces two eave runs over a door. The lip runs up and round in a low arch, with a cheek that closes the cut tiles |

No new material: `carved_wood` and `white_plaster` exist, so the store's material pack stays as it is.

## 1. Struts (recommended first)

- One at each joint of two bays under an eave, one at each outer corner, one under each foot of a gable's verge. None in a bay with a door or an open way.
- The planned map has 97 eave sides and 89 gables: about 480 struts under eaves and 180 under verges. A side of 16 m gets at most five, 600 triangles.
- They hang on the wall and never reach the floor, so nobody walks into one. The picture's struts stand on the ground. Ours would then block streets and need a bake.
- Change: rows in `tools/house_lab/block_roof.py`, one entry each in `parts.json`, one function each in `tools/blender/elven_parts.py`.
- Open: the planner does not know doors today. It can read the ways of a side from the baked edges, as the walls do.

## 2. Chimney

- One for a room whose words name a hearth, a fireplace, an oven, a kitchen or a forge. Never by chance, so an elven street does not smoke everywhere.
- It stands on the slope away from the front, 2 m from the ridge, and ends 1.2 m over the ridge.
- The kit's stack already lays a head, a course that repeats and a foot. It takes shafts from 1.0 m, so the elven one needs an entry of its own.
- Open: whether a room's fireplace stands under it. The stack should take the place of the fireplace where the room has one.

## 3. Arched eave over a door (last, the dearest)

- Only the overhang is cut, from the lip to 0.2 m before the wall. The attic stays closed and the arch needs no change to the wall.
- The roof is laid as strips that must stay convex. The strip over the door splits into two sides and a few pieces along the arch.
- It needs the door's place on the side, as the struts do. A door less than 2 m from a corner keeps the straight eave.
- Seen from far off the outline must show the arch too, or it jumps at about 30 m.
- A balcony door on an upper storey is the same case. Balconies themselves are not part of this.

## Order and proof

1. Struts, then a picture of one Harlond street from eye height.
2. Chimney, then a picture of the row from above.
3. The arch, on one door in Harlond first.

Each step is an export of `elven_roofs.json` and new part files, without a bake. `test_family_parts` and `test_house_parts` get the rules: a strut's head touches the eave and its foot the wall, no strut
stands before a way, an arch lies over its door.
