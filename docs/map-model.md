---
status: current
checked: 2026-10-30
---
# How Indemma draws an MMapper map

For anyone who knows MMapper's maps and wonders why the 3D world stands rooms somewhere else, draws some of them
small, or puts a cave behind a doorway. Short on purpose; the current-state doc it summarises is `docs/current/map-layout.md`
("Frames and local spaces": spaces, frames, miniatures, instances; "Rooms as rectangles"). Copied into every
release as `MAP-MODEL.md` (`tools/release/build.sh`).

## 1. What stays MMapper's

The map file (`adra.xml`) is the truth for **which rooms and exits there are**, their names, descriptions, terrain and
flags. Indemma never writes it. The minimap and the large map keep MMapper's own grid: every room on its own
MMapper cell. Only the 3D world is laid out anew.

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

The minimap does not follow any of this: it stays on MMapper's grid.

## 3. Heights: storeys and the land

Indoors, rooms stand on storeys (4.6 units each). Outdoors they stand on **the land**, a heightmap baked from the
room descriptions ("a steep climb", "the peak"), MMapper's ups and downs, the user's Pandora map and Arda's elevation
data. The bake (`tools/world_bake.py`) is run by hand after layout changes; until then moved rooms stand on the old
land. A room may be **raised** above its land where its words or its ways say so. The client reads the land one cell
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

## 6. Layers: who decides what

What the game draws is MMapper's map with **overlay layers** on top, each able to say a room's position, size, sky,
climb, ways, props and more. Later layers win; the user's own overlay (edited in the game) wins over all.

**Written by a hand** (the user, or Claude on the user's word, through `tools/place_by_hand.py` and direct edits):

- `data/overlays/layout_hand.json`: positions and sizes, spaces with their anchor and footprint, an exit's spot. The main
  hand layer.
- `data/overlays/readings.json`: corrections to what the readings decided.
- `regions.json`, `sea_sides_hand.json`, `survey_curated.json`, `data/world/relief_hand.json`: smaller hand files.
- the user's overlay: the game's own editor (`docs/current/editor-and-map-edits.md`).

**Made by tools, never edited by hand** (run again after a change, the result reviewed and committed):

- `found.json`: what the rules found: the spaces, their models' cells, the spots their ways are seated on. The
  lowest layer. `tools/found_refresh.sh` keeps it current.
- `readings_*.json`: what the room descriptions say, read by models and turned into sides, props, water, skies,
  ceilings, climbs, ways, light, materials.
- `pandora.json`, `pandora_surface.json`: places laid out from the user's 2015 Pandora map (`tools/pandora_place.py`).
- `relief_climbs.json`, `relief_scale.json`: the relief reading's climbs and scale.

**Baked, pure precomputed data for drawing**: `data/world/height.bin`, `classes.bin`, `ground.bin`, `world.json` (the
land), and `relief.json` (the reading the bake reads); the terrain facts are `terrain_fact` pieces of the store, no file.

The room details window shows, for every field, its value and the layer or hand edit that decided
it; a value that is only MMapper's own, or a standing rule's, shows no source.

## 7. Editing the map, in practice

A request ("8559 and 8560 belong in the empty cell west of 8501") becomes a ticket in `docs/tasks/backlog/mapedits/`,
then hand lines in `spaces.json` with the request as their evidence, then the generated layers made again, then a
bake if heights change, then a look in the game. `docs/mapedit-requests.md` has the workflow.
