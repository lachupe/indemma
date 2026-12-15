---
status: current
checked: 2026-12-15
---
# How Indemma draws the map

The map seed in `data/map/` defines the rooms, exits, descriptions, flags and grid coordinates.
A map exported from MMapper is an input to the import process. Both the client and the world bake
read the seed. The release includes this guide as `MAP-MODEL.md`.

## 1. Grid and 3D layout

The grid locates rooms on the map. The 3D layout can adjust their positions, sizes and heights to
represent the places described in the text. A connection to a separate MMapper identifies the
player's room by server ID.

## 2. A room is a rectangle, not a cell

In MMapper a room is one square of an integer grid. In Indemma a room is a **rectangle in a frame**: its middle
(east, north, in cells, floats allowed), its size (1 x 1 by default) and its storey. A cell is 16 units across; a
storey is 4.6 units tall.

So rooms can be:

- **moved**: MMapper's mappers often drew a room far from where its words put it, to keep a 2D map readable.
  In 3D an exit between rooms that do not touch is drawn as a line or an arrow (a "far way", a jump when walked).
  Moving rooms so their exits meet is most of the map editing.
- **squeezed**: two rooms in one cell, each a half (or a quarter), where MMapper had no room for them side by side.
- **stretched**: one room over two or three cells (a long hall, a balcony along a house).
- **stacked**: a room a storey over or under another (a room beneath a trail, a ledge below a crossing).

The minimap does not follow any of this: it uses the seed grid.

## 3. Heights: storeys and the land

Indoors, rooms stand on storeys (4.6 units each). Outdoors they stand on **the land**, a heightmap baked from the
room descriptions, exit directions, layout references and Arda elevation data. Layout changes that
affect the terrain take effect after the next bake. A room may be **raised** above its land where its words or its ways say so. The client reads the land one cell
at a time, so rooms that share a cell share its land.

## 4. Spaces: places drawn as one thing

A **space** is a group of rooms the world draws as one place: a hut, a tower, a cave, a keep, a town, Moria. It has an
**anchor** (the room outside it is entered from, and the side or the way up or down it is entered by) and a
**footprint** (the cells of the world it takes). Rules find most spaces from the map (roofed rooms on a street, a
dark group behind a long exit, a cave); a hand can add, change or remove one. From outside, a space is drawn one of
four ways (`display`):

| display | outside | inside |
|---|---|---|
| **portal** | one object in the world: a cave mouth, a gate, a tower, a hut, an icon or a model | nothing built until entered |
| **miniature** | the space's own rooms drawn small inside its footprint | the same rooms, walked as rooms of the frame around it |
| **instance** | a portal | a world of its own, its own frame, rooms at full size |
| **group** | drawn nowhere as one thing | its rooms are ordinary rooms of the frame around them |

`scale` is how small a miniature's rooms are drawn (0.33 = a third of a cell each). A miniature's rooms are
rectangles of the frame it is entered from; only an instance (or a hidden space) has a frame of its own.

## 5. Frames

A **frame** is a coordinate system rooms are placed in. The world is one frame; each instance is another (Moria's
halls, the Old Castle), entered through its portal. A room's position is always given in its own frame, so a room in an
instance can be moved without touching the world. Some groups of the world are laid out together and placed as one (their ids start with `patch:`: a town,
Goblin-town), still in the world's frame.

## 6. Layers and corrections

Overlays add positions, sizes, surfaces and objects to the seed. Some layers come from automated
analysis of room descriptions, others from reviewed edits. The bake turns the combined inputs
into world data for the client. Room details show the source of individual adjustments.

To report a discrepancy, view the affected room and enter `#createticket` followed by a description.
The report includes the room context. It does not change the map.
