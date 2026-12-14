---
status: current
checked: 2026-10-30
---
# Map layout

Where every room of MMapper's map is drawn: the grid, the overlay that says how a room looks and where a hand moved it,
rooms as rectangles, and the local spaces (towns, houses, towers, caves) drawn as frames of their own. What a built room
looks like is in [room-rendering.md](room-rendering.md); the ground under it in [ground-and-ways.md](ground-and-ways.md).

## File map

| Path | Role |
|---|---|
| `src/shared/core/grid.gd` | `Grid`: a cell is 16 units, a level 4.6, the four sides in the order every per-side array uses |
| `src/shared/map/map_catalogue.gd` | `MapCatalogue`: the map read (rooms, exits, cells, infomarks), room fingerprints and keys, made on the loader thread |
| `src/shared/map/map_overlay.gd` | `MapOverlay`: the layered overlay, `resolve()` of a room's fields, `DEFAULTS` (the shipped layers) |
| `src/shared/map/overlay_schema.gd` | `OverlaySchema`: sections, room fields (`FIELDS`), space fields (`SPACE_FIELDS`), valid values, `SCHEMA` 3 |
| `src/shared/map/overlay_keys.gd` | `OverlayKeys`: room keys in a file (`mume:`, `mm:`, `local:`) bound to map ids on read, made portable on write |
| `src/shared/map/overlay_io.gd` | `OverlayIO`: the layer stack read, a file checked, schema 2 converted, a save of only what differs |
| `src/shared/map/map_layout.gd` | `MapLayout`: the placement service; frames, rectangles, `apply_spaces()`, `realise()`, `seat_vertical()` |
| `src/shared/map/rect_index.gd` | `RectIndex`: rectangle maths, `beside()`, `across()`, `pick()`, `adjacent()`, transforms |
| `tools/found_gd/layout/room_positions.gd` | `RoomPositions`: a hand's `position`, `size` and `scale` applied; stale positions; the detached-group rule (L-4) |
| `tools/found_gd/layout/layout_placement.gd` | `LayoutPlacement`: each space's local layout, its kind and model (`describe()`), fit, footprint, display, transform |
| `tools/found_gd/layout/space_entries.gd` | `SpaceEntries`: a hand's entry over the rules' (`resolve_entry()`), `give_way()`, side doors at other ways in |
| `src/shared/map/space_doors.gd` | `SpaceDoors`: the state of the ways into the spaces (side doors, way doors, Portals, main ways); `SpaceEntries` writes it, `layout.doors` holds it, MapLayout's readers answer from it |
| `tools/found_gd/layout/space_nesting.gd` | `SpaceNesting`: spaces of a frame, members, claims of footprint cells, holes |
| `tools/found_gd/layout/storeys.gd` | `Storeys`: which storeys of a space are drawn, spaces over or under their anchor, shafts |
| `tools/found_gd/layout/space_rules.gd`, `src/map/space_rules_{map,frames}.gd`, `space_rules_finds.gd` | `SpaceRules`: the rules that find spaces on a whole map, and their cache |
| `src/runtime/world/local_space_root.gd` | `LocalSpaceRoot`: one space as its parent frame draws it: model, lids, rock, footprint ground |
| `src/runtime/rooms/portal_icon.gd` | `PortalIcon`: the model a space is drawn as from outside |
| `tools/found_gd/layout/room_layout.gd` | `RoomLayout`: the places in a room that are not props: stairwells, people's spots, prop slots |
| `src/runtime/world/exit_lines.gd`, `src/runtime/features/far_ways.gd` | Lines for exits that jump across the map; stairs and doorways instead of lines inside places |
| `src/runtime/world/chimney_shaft.gd`, `src/runtime/map/chimney_levels.gd`, `tools/found_gd/ways/spiral_stair.gd`, `src/runtime/rooms/spiral_stair_steps.gd` | Durin's Chimney and the Endless Stair, built in code |
| `tools/found_gd/layout/rule_settings.gd`, `data/world/rule_settings.json` | The tunable numbers: `miniature_floor`, `max_stretch`, `inside_rooms`, `house_max_rooms` ... |
| `data/overlays/regions.json` | Shipped: 21 regions and the 43 areas assigned to them |
| `data/overlays/layout_hand.json` | Shipped: hand spaces and corrections of the rules' spaces; hand `way_models` |
| `data/overlays/found.json` | Shipped: what the rules and the layout found, read in place of running them ([map-knowledge.md](map-knowledge.md#the-found-layer)) |
| `data/overlays/*.json` (the rest) | Generated layers from the readings and the relief reading, and the Pandora seed (`pandora_seed.json`); never edited by hand |
| `tools/find_spaces.gd`, `tools/geo.gd` | Print every space of a map; run the editor's commands from the shell ([editor-and-map-edits.md](editor-and-map-edits.md)) |

## The grid and the catalogue

MMapper owns the integer grid and the room graph. `Grid.SIZE` is 16 units a cell, `Grid.LEVEL_HEIGHT` 4.6 units a level,
`Grid.SIDES` is `west, north, east, south` and `Grid.OFFSETS` the step to each neighbour (MMapper's y points north).
`MapRoomView` keeps aliases of these.

`MapCatalogue` reads the export on the loader thread and makes `layout` (a `MapLayout`) over its own rooms and cells.
Every room of the map is in it, also with Discovery mode on; the views ask `DiscoveryPolicy` what they may draw.

**Room keys.** In a file a room is named by its identity (ADR 0255, FIX.915), never by the map file's hash nor by its words:

- `mume:<server id>` wherever MUME gave the room an id;
- `mm:<MMapper id>` for a room MUME gave none: the id MMapper keeps across saves and exports of one map. It holds within the
  map's lineage (`data/world/map_lineage.json`, `MapCatalogue.check_lineage()`); another player's map, MMapper's
  `map compact-ids` or File > Merge's merged-in rooms break it, and such a key is reported unplaced
  (`MapCatalogue.unresolved_keys`, a load warning; `tests/hand_edits_hold_smoke.gd` fails on one).

One maker, `MapCatalogue.stable_key()` (mirrored by `bake/shared/keys.py` `overlay_keys()`). The room's fingerprint
(`MapCatalogue.room_fingerprint()`: the first twelve hex characters of the SHA-256 over its name, its description as the XML
holds it, its terrain, the initials of its exits sorted and, for each, the name of the room its first `<to>` leads to; MMapper
computes the same for its export's `fingerprint` attribute) only reads an old `fp:` key, written before FIX.915.

In memory everything is keyed by the map file's id. `OverlayKeys.bind_*()` translate on read and `portable_*()` on
write, also inside a space's id or a position's frame (`house:2447` in memory is `house:mm:2447` in the file). A key this
map cannot resolve is kept for a map that can.

## The overlay

The map says what a room is; the overlay says how it looks and where a hand moved it. A reimport replaces the first and
keeps the second. Sections (`OverlaySchema.GROUPS`): `terrain`, `regions`, `areas`, `rooms`, `spaces`.

A room's fields resolve in four levels, each overriding the one before field by field (`MapOverlay.resolve()`):

```text
built-in default  <  terrain  <  region (via the room's area)  <  room
```

**Layers.** `MapOverlay.DEFAULTS` lists the shipped files, lowest first (the generated list is [overlay-layers.md](overlay-layers.md)): `found.json` (kept apart as `MapOverlay.found`,
never merged), `regions.json`, the seeds (`pandora_seed.json`: Pandora's first positions; the relief climbs and
`relief_scale.json`), the generated readings layers (sides, props, water, skies, places, light, mist, ground, place,
materials, ceilings, envelopes, climbs), `readings.json`, `layout_hand.json`, `readings_places_over.json`. Pandora seeds
positions only: a reading or a hand line wins over every seed line, field by field. The user's file is
last and is the one edited. `OverlayIO.load_files()` lays each over the one before field by field; a save writes only
what differs from the layers under it (`OverlayIO.difference()`). Each generated layer's writer is named beside its
constant in `overlay_schema.gd`; [map-knowledge.md](map-knowledge.md#the-generated-layers) covers them.

**Schema 3.** `position.at` is the centre of the room's rectangle in cells (floats); `size.cells` is `[w, h]`, each
from `MapLayout.ROOM_SIZE_MIN` 0.25 to `ROOM_SIZE_MAX` 6; `scale` is how large its contents are drawn. A schema-2 file
is converted as it is read (`OverlayIO.convert_v2()`: a sized room's centre moved by half its growth, or marked
`"grow": "ne"`) and written back as 3.

**Checked as read.** Every field of a room (`OverlaySchema.FIELDS`) and of a space (`SPACE_FIELDS`) has a value kind;
a bad value or an unknown field is reported, not silently ignored. Placed things carry `at`, `facing`, `scale`
(`PLACEMENT_KEYS`) inside a room's ±8 frame (`ROOM_HALF`).

**Unsaying a layer.** For a space's `display`, `icon` or `scale`, the edited file may write `"auto"`
(`OverlaySchema.AUTO`): the field is taken as unsaid, so the fit decides, though a layer under says it. A save writes
`"auto"` only over a layer that says the field.

**Provenance.** Every placed thing and space carries `origin` (`words`, `reading`, `hand`, `seeded` for things;
`rule`, `hand`, `pandora` for spaces) and `evidence`. `MapOverlay.field_sources()` says which layer each resolved value
came from (`tests/overlay_provenance_smoke.gd`).

The editor's commands and the file watcher are in [editor-and-map-edits.md](editor-and-map-edits.md).

## Regions

A region is a named look several areas share. `regions.json` assigns each of the 43 areas of the current export to one
of 21 regions (anduin, angmar, barrow_downs, bree, dol_guldur, dunland, eriador, fangorn, goblin_caves, grey_havens,
isengard, lorien, mirkwood, misty_mountains, moria, old_forest, rivendell, rohan, shire, trollshaws, valinor).
Ordinary country shares one ground and palette and differs in detail; Moria and the goblin caves, Mirkwood and Dol
Guldur, and Lórien keep looks of their own.

The region fields that shape the world:

- `palette` and `saturation`: every asset-pack mesh is drawn through one shader that pulls a texture towards its own
  brightness before tinting, so the region decides the colour of its part of the world (`Palette.shade()`);
- `accents`: small things left lying about, at most two a room and most rooms none (`RoomSeeding`), seeded and kept
  as props ([props-and-figures.md](props-and-figures.md));
- `culture`: who built there (walls, gates, lamps; `MapRoof.is_elven()`); `sky` where no rule can tell a delving from
  a cellar ([water-sky-weather.md](water-sky-weather.md#what-is-over-a-room)).

Procedural looks are seeded from the room's stable key, so a wood does not rearrange itself after a re-export.

## Rooms as rectangles

A room is a rectangle in its frame: centre `centre_of()`, size `dims_of()`, on a storey `storey_of()`, its floor
`elevation` off that storey. With no lines a room is its MMapper cell at size 1 by 1. Its contents keep their positions
in the room's own ±8 frame and are drawn at `scale_of()`: a hand's `scale`, else `min(1, sqrt(w * h))`.

`MapLayout` keeps, per frame, an index from each cell to the rooms whose rectangle overlaps it. Over it (`RectIndex`):

| Question | Answer |
|---|---|
| `rect_of(id)`, `storey_of(id)`, `scale_of(id)` | the rectangle in its frame, its storey, its contents' scale |
| `beside(id, side)` | rooms of the same frame and storey band whose rectangle reaches within `BESIDE_GAP` (0.02 cells) past that side and shares at least `BESIDE_OVERLAP` (0.25), or half the shorter side |
| `across(id, side)` | the room the exit that way leads to, where it is beside |
| `above(id)`, `below(id)` | rooms stacked over or under on the same rectangle |
| `taken_by(rect, frame, storey)`, `is_free()` | who overlaps a rectangle; refusals ask this |
| `pick(active, hit)` | the room drawn at a world point, spaces' rooms included |
| `adjacent(from, to, side)` | whether a step between two rooms is walked rather than jumped |
| `cell_of(id)` | the centre's cell: for the minimap, the rules and old tests |

Two floors are in one band when they are within half a level (`RectIndex.same_band()`); a loft over its hall is
allowed. `units()` is the one conversion from cells to units.

**Hand positions.** `RoomPositions.place_by_hand()` applies each world room's `position` and `size`; a room of a space
stands by its `local` {space, at} (`LayoutPlacement.lay_out()`), a size there saying "in": "local" (SpaceSchema.place_in(), put_place()).
Where a re-export or a rule moved the room under a hand's line, the line is not applied and is listed in
`stale_positions` with its reason (`MapOverlay.DEAD_REASONS`: `frame_rejected`, `frame_undefined`, `room_not_in_frame`,
`moved_by_map`); the editor offers `mstale move|keep|drop`.

**On rectangles.** A room drawn over a rectangle other than a cell is drawn stretched over it; what stands in it keeps
its shape at the room's scale (`LocalSpaceRoot.unstretch_by()`), and its people stand, and the camera closes in, at
`MapWindow.drawn_scale()`. A side is built a piece per cell against whoever stands across it
([room-rendering.md](room-rendering.md#what-bounds-a-side)). The way between two rooms beside each other crosses at
the middle of the stretch they share (`RectIndex.way_crossing()`), moved off it by the pair's own small seeded shift,
at most `CROSSING_SHIFT` (2 units), between two one-cell rooms of open country (`crossing_shift()`); both rooms' road
ends, the opening and the exit's marker stand there. A road through a room eases from crossing to crossing and
meanders (`road_line.gdshaderinc`, `MapTerrain.road_line()`), the same lines on the floor and on the land. The window
holds the rooms whose rectangle meets a square of `reach` units round the body's room, same frame and storey, nearest
first (`MapWindow`, `MapLayout.near_point()`).

**The rules' moves.** With rules applied, `place_detached()` (rule L-4) moves a small group MMapper drew away from the
room it opens onto to where its exits say; `place_cellars()` and `place_treetops()` do the same for cellars and rooms up
a tree; `LayoutLand.place_under_bridges()` (L-2b) puts a river under its bridge. With no rules and no hand the layout is
MMapper's grid.

## Frames and local spaces

Every room belongs to one frame. `MapLayout.WORLD` (`&""`) is MMapper's grid less the rooms of local spaces. A local
space is a set of rooms with an anchor (the room of the parent it is entered from, the side, and the member it leads
to) and a footprint (where it stands in the parent, in room units from the anchor's middle). The parent of a space is
the frame of its anchor, so nesting follows from where it is entered. Neighbours are found within a frame only.

`frame_of(id)` is the frame a room is drawn in; `space_of(id)` the space that holds it; `editing_space_of(id)` its
group, else its space.

**Displays** (`MapLayout.DISPLAYS`):

| Display | What it is |
|---|---|
| `portal` | an instance: a frame of its own, drawn from outside as a model (`PortalIcon`), from inside alone |
| `miniature` | its rooms are rectangles of the frame it is entered from (`realise()`), smaller, beside that frame's rooms; its local layout stays the frame its lines are authored in |
| `hidden` | no way in from the world (the Halls of Awaiting, Valinor): drawn only from inside |
| `group` | no frame: a set of rooms the editor moves and scales together; nothing in the layout reads it (`settle_groups()`) |
| `legendhome` | an instance of which nothing is drawn outside but a door in each side it is entered by, a hatch at a way up or down, and where the cell across its main way's side is free the town's own roofed house filling that cell (`LegendHouse`: the wall kit of its builders' roofed rooms, the street's palette, the town's lid; elven in Rivendell; the user, 2026-10-25: "just doors looks dull, when there IS place for the houses", "I mean the normal city roofed houses"); else takes no cell (`LayoutPlacement.door_only()`, `legend_house()`) |

A space entered by a way up or down is a frame of its own whatever its display: it stands over or under its anchor on a
storey the window does not draw. Big cities, big zones and heavy underground places are instances by hand entries in
`spaces.json`, with the miniatures inside them as rectangles of the instance's frame (`tests/big_places_smoke.gd`).

### Groups, macros and the relax solver

A group exists for editing: `sdraw group` (`GeometryOps.group_space()`) writes what `realise()` drew as room lines in the
frame round the miniature (centre, storey, size, a `scale` only where `scale_of()` would not give it, a loft's lift as
`elevation`), each `origin: macro`; `geo normalise SPACE` runs it as a script. `msquash`, `mpack` and `sscale` on a group
write sizes and centres in one diff through `GeometryOps.place_rects()`, every rectangle checked first. `mrelax X0 Y0 X1
Y1` (`geo relax`) lays rooms out again inside a box with `RelaxSolver`: rooms keep within 0.25 to 1 cells, ways across
pull their rooms together, overlaps are pushed apart; the result is kept only where it is no worse than the start or the
rooms as they stand (fewer overlaps, then fewer ways apart, then fewer rooms squeezed), and lines are written `origin:
relax`. Refused above 300 rooms, across two frames, or for a miniature's rooms (normalise first). The commands are in
[editor-and-map-edits.md](editor-and-map-edits.md).

### Where spaces come from

`SpaceRules` find spaces on the whole map, in the order they claim rooms: `special` (no exit reaches it), `displaced`
(a part left after cutting exits of `CUT` cells or more, measured |dx|+|dy|+|dz|, nested to any depth), `tower`,
`keep`, `house` (a `MapBuildings` group of at most `house_max_rooms`), `cave`, `perch` (one room of open ground over or
under its foot, the two drawn as one small miniature), `compact` (built or dug rooms left in the world, found last so
that the houses and caves among them nest in it), the places behind doors (`enclosed`), and `one place` merging pieces
of one place. The header of `space_rules.gd` has each rule.

A load reads the rules' result from `found.json` where it holds for the map, the rules and the layers
(`SpaceRules.for_load()`); otherwise the rules run and their result is cached in `user://cache/spaces`, keyed by the
map's hash, the rules' version and sources (`SpaceRules.SOURCES`) and the skies the overlay states. Nothing found is
written to an overlay. [map-knowledge.md](map-knowledge.md#the-found-layer) has the found layer's refresh.

**Hand over rule.** The overlay's `spaces` section is laid over what the rules found field by field
(`SpaceEntries.resolve_entry()`). `state: rejected` takes a space out and is remembered; a hand's own space entered from
the same anchor into the same room, or holding nearly the same rooms, stands in for the rules' (`give_way()`). A rules'
space stores its `rule` and `seed`, not its members, with `add` and `remove` for a hand's changes.

### The streets first, then what hangs off them

The user's rules for laying out a place (2026-10-03/04):

- **Main streets, roads and trails are the skeleton**: "make main streets flow uninterrupted. this is the geometry. if
  something does not fit, it has to be squeezed in. squeezed if 1 room, miniature if more. instance if very crowded", and
  "the same applies to the general map as well. main roads, main trails". They run cell to cell with no jump; what hangs
  off them is packed in by size, in the same fix, not deferred to a later pass.
- **A gap is closed by moving whole sections together**, using the space between them and squeezing inner rooms; a room
  stretched over a gap is the last resort, and said so (Fornost, 2026-10-04: stretching "beats exit arrows but is the
  wrong fix").
- **Squeezed rooms share the space they are given**: the rooms of the storey in view divide the cell or footprint (two
  rooms half each), keeping their order and the sides they meet on, with one shared wall between neighbours, not small
  boxes in corners (Fornost's Guild of Warriors, 2026-10-04). A hand can adjust the split.

### The layout of one map

`LayoutPipeline.load()` runs the stages in order ([world-streaming.md](world-streaming.md#loading-a-map)); the layout's
part is `MapLayout.apply_spaces(section, rules, positions)`:

1. Everything the last layout worked out is dropped, so nothing stale is read.
2. Each entry is resolved; groups are set apart. The smallest space naming a room holds it. Each space's main way
   (`SpaceEntries.settle_front()`, read as `MapLayout.front_way()`) is the one its records name while it leads into a
   room the space holds, else the first way that does, else none (drawn only from inside): a room leaving the space,
   or gone from the map, takes the way with it, never the space. Its parent is the stored `parent`, else the space
   holding the room it is entered from (`SpaceEntries.parent_of()`). A space left with no room of its own, or whose
   parents run in a circle, is dropped with a warning and the rest settled again.
3. Each space's **local layout** (`LayoutPlacement.lay_out()`): rooms joined by level exits form a storey; storey 0, at
   its MMapper cells, is chosen by the frame's numbers (`frame.base`, an MMapper cell: the storey with a room there,
   else the one nearest it on its level; `LayoutPlacement.frame_numbers()`), stored when the editor makes the space or
   changes its rooms, seeded from the room its way leads into until then; no room decides it (FEAT.83 step 2). Up and
   down exits stack storeys `LEVEL_HEIGHT` apart, the room a way leads up to over the room it leaves from; within a
   storey rooms keep their MMapper offsets. A storey that cannot stack keeps the level its ways give it, beside the
   others, and the reason is recorded (`Storeys.storey_level()`). A room's `local` (its place in the space holding it)
   applies over its `position`; one naming another space is stale.
4. Hand positions and the rules' moves (above), before any footprint is fitted.
5. `LayoutPlacement.place_spaces()`: every space in `placing_order()` (outermost first; then those whose footprint a
   hand stated; then larger before smaller; the id only to break a tie) is described, fitted and placed on its
   anchor's level; then the side doors (`place_side_doors()`), then `realise()` makes every miniature's rooms
   rectangles of the frame they are entered from.
6. `MapElevation.solve()` and `LayoutLand.apply_elevation()` stand each space again once heights are known
   (`stand_spaces()`): on the land of its footprint's cells, or on its anchor room's floor where it stands inside
   that room or a hand says `stands: anchor`; `realise()` runs again after it. A miniature standing on the land of its
   footprint then stands on the level the bake gave it (heights.json `level` of its rooms, `LayoutLand.space_level()`, FIX.366: the
   front room's baked floor, or the land under its rooms; the bake lays the land at it under every room of the space), and a room of it lifted
   off that ground lays its own floor over the land (`GroundHeight.lifted_off_land()`, MAPEDIT.120-124).
7. `LayoutPipeline.commit()`, on the main thread: `seat_vertical()` seats each space entered by a way up or down so its
   way back stands right over or under the anchor's way (`RoomLayout`'s `exit:up` / `exit:down`).

**The fit and the display** (`LayoutPlacement.place()`): the fit grows a rectangle of free cells out from the anchor's
side (a cell the space's own rooms left counts as free; a room or a footprint of the parent does not) and keeps the one
giving the largest scale, capped at 1. Then, unless a hand states `display`:

- a scale of at least `miniature_floor` (0.25) is a **miniature**, stretched up to `max_stretch` (2) along its longer
  side to fill its footprint, unless a hand gave the scale; otherwise a **portal**;
- with no free cell beyond the side, a building of at most `inside_rooms` (6) rooms at `inside_floor` (0.2) or more is a
  miniature standing inside the anchor room against that side;
- a tower stays a tower model; a delving (mostly under rock) is drawn as its mouth; a place found behind doors is an
  instance;
- but a delving or a place behind a door whose rooms fit at full size in at most `model_cells` by `model_cells` (2)
  cells is a miniature at 1, walked in place;
- a turned miniature stands unturned where that keeps at least half its scale;
- the rules' house or behind-a-door space whose rooms already stand alone on their own MMapper cells beside its front
  room, entered across that side, its inner ways across sides as drawn, no room of it placed by hand, is no space
  (FEAT.119, `LayoutPlacement.stands_in_world()`, decided before placement): its rooms are rooms of the world
  (`MapLayout.in_world`), a loft or cellar stacked by the world's rules; such a space drawn at full size otherwise, and
  every cave, is an instance. A hand's display,
  scale or footprint keeps it a space.

A hand's footprint takes its cells whatever stands there; an overlap with an earlier footprint is a warning.

**The kind and model** (`LayoutPlacement.describe()`): three storeys or more of at most two rooms is a tower, mostly
under rock a cave, twelve rooms or more a gate, else a house; the rules' `kind` and a hand's `icon` win. A portal from a
forest room into the wood's rooms is a `thicket` (`forest_entrance()`). A hand may give `model` (a `res://...glb`),
`model_height`, `model_scale`, `model_shift`, `stairwell_model` and `outside: none`. `PortalIcon` builds each icon
from the CC0 kits and falls back to plain shapes where a kit is missing.

### Storeys drawn

The window draws one storey of a frame. For a miniature, `Storeys.shown_storeys()` gives the storeys drawn with the body
in it: the entrance's storey; with the body on or above it, from the entrance's up to the body's (a building cut open at
the body's storey); on a storey under the entrance's (a cellar), that one alone, open to the sky. A space's `below`
says more: `seen` draws its lower storeys under a see-through floor from outside (the wreck under the Shallow Gulf);
`shown` draws, with the body inside, the storeys under it down to the lowest, so a shaft is seen down its void.

### Drawing a space

`LocalSpaceRoot` is a child of the window for each space of the drawn frame whose anchor the window holds. A portal is
its `PortalIcon` on the footprint (`MapLayout.footprint_transform()`). A miniature's rooms are built by the window as
its own rooms; the root keeps, in the miniature's own frame, the lids of its buildings, the rock over a cave drawn in
place (`build_cap()`, a door cut where its way in is a door), the closed masses in its holes and the footprint's
ground, which meets the land along a wandering line. What is over the room the body is in comes off (`update_lids()`).
A space entered by a way up or down is marked at the anchor's stairwell by the head of a stair or the rim of a shaft,
by the room's own kind of way. Deathtraps are never drawn; the room beside one says DEATH at the exit
(`MapLayout.deathtrap()`). What surrounds an instance is in
[world-streaming.md](world-streaming.md#the-instance-surround).

`SpaceEntries.place_side_doors()` stands a model at a portal's other ways in from open ground (in the cell across the
side where it is free, else inside the room against that side); a hand's `entrances` add more. Every way in is drawn
(FEAT.83 step 8, "Every way in, not one-ways out though"): from any frame the room outside is drawn in, into a tunnel
or a building as a cave's mouth or a hut, into open land, a street or water as a small muted waymark standing in the room beside the way, taking no cell and leaving the side open
(`PortalIcon.build_waymark()`, `MapLayout.side_models_of()`). A
way from under a roof or under rock is the room's own doorway or opening (a way in from open water, WATER or RAPIDS, always has the muted waymark, a hand's plain entry or none at all: the user, FIX.434, 2026-11-10, "a rule draws the muted waymark for any way in from a WATER room"; a hand's own icon or model still wins), a way up or down its stair, a
miniature's other way is walked in place (`SpaceEntries.drawn_look()`: Portal looks `door`, `stairwell`); only a hidden
place and a hand's plain way in (not from water) look `none`.

### Walking in and out

`RectIndex.crossing(from, to)` names a step into or out of a space. A step through a miniature's door is walked when
the two doors are drawn within a room's size of each other, facing, at most two storeys apart, with nothing drawn
between them (`drawn_across()`, `main_door()`); the body keeps the size of the room it leaves until it passes the
smaller room's door. Any other way in is a jump: the body is put in the room at once and the camera glides after it.

**Exits that jump across the map.** Where MMapper drew a room away from its neighbour, `ExitLines` draws a thin ochre
line from the side's middle to the far room, an arrowhead where that room is outside the window or the way has none
back. No line for a crossing into a space, a RANDOM or SPECIAL exit, or a maze. Inside a place drawn apart no exit draws
a line unless **Map > Exit lines inside places** is ticked (`FarWays`, `user://exit-lines.cfg`): a far way is its
stair, shaft or doorway with a label saying where it leads. Exits one to three cells off are drawn as trodden paths
([ground-and-ways.md](ground-and-ways.md#trodden-paths)).

## Places in a room

`RoomLayout` holds the places in a room that are not props, each in the room's own frame (east and north of its middle,
in room units, with a facing) with a default: the stairwells (`exit:up` north-east, `exit:down` north-west unless the
room's way says otherwise, `placed_ways()`), where the player, the mobs' ring, the group and the loot stand, a keeper's
spot, and the prop slots. A room's `place` field moves one, as a hand moves a prop. Ways up and down themselves are in
[ground-and-ways.md](ground-and-ways.md#ways-up-and-down).

## The land around the rooms

The land between the rooms is baked from a Middle-earth heightmap bent to MMapper's cells
([bake-pipeline.md](bake-pipeline.md)) and drawn round the camera; rooms of the world stand on it and a space stands on
the ground under its footprint. The rooms of a compact space stand level in their own frame, out of the land's heights.
[ground-and-ways.md](ground-and-ways.md) has the runtime half.

## Named places

- **The East Gate of Moria** (`gate:hand:great-gates`, spaces.json): a miniature at scale 1 on the cell west of A Rocky
  Path (16292), `stands: anchor` on the road's floor, holding the Threshold of Moria (16350, the east 0.625 of the cell)
  and The Great Gates (17903, the west 0.375) side by side. The Threshold's hand `climb` lays the marble stair up to
  the terrace (`RoomWaysBuilder.ledge_stair()`); the gate is Moria's outside at 17903's west door, a side door a hand
  may stand at a room of a miniature (`SpaceEntries.place_side_doors()`). `tests/great_gates_smoke.gd`.
- **Durin's Tower** (`tower:hand:durins-tower`): a portal of one room (38004), entered south from Upon the Peak of
  Zirakzigil (38005), drawn as `Durins_Tower.glb`; its way down is Moria's top room, Beneath the Tower (38942).
- **Durin's Chimney**: `ChimneyLevels` names Moria's storeys that are the Chimney's and the tower's one point, the same
  on every level (`AXIS_ROOM`, `AXIS_FROM`: three cells south of the Endless Stair's column); `ChimneyShaft` draws (with `ChimneyDepths`: the shaft's two cliffs and their layers of ledges, broken bridge stubs,
  tunnel mouths and stair runs above and below the level, one warm light below; matte stone), for the body's storey, the pocket cut out of the instance's
  rock, wandering walls hanging into the dark, and the one tower (`moria_durins_chimney_tower` sections) rising through
  it. `tests/chimney_shaft_smoke.gd`.
- **Spiral stairs** (`SpiralStair`, `SpiralStairSteps`; the Endless Stair, MAPEDIT.17): a room whose name calls it a
  stair, whose words say it spirals or winds, with a way up and down and at most one along the ground, is a quarter turn
  round a newel in one corner of its cell (the user's sketch, 2026-10-25): a few wedge steps with a small rise filling
  the square, the corner past their arc rock, the cell's sides rough rock seen from inside; four designs by rotation,
  the next quarter each storey, counterclockwise going up. No walls of its own, no way pieces; its spots and ways stand on the steps (`SpiralStair.lay_places()` from `RoomLayout.resolve()`). Applied in
  this round to the Endless Stair's rooms alone (`SpiralStair.APPLIED_NAMES`); the foot (38236) and the landing (38003)
  stay rooms. The Chimney is hidden from inside the stair's shaft.
- **Ruined catacomb entrances**: sixteen spaces under a ruin carry `stairwell_model` `Ruined_Catacomb_Entrance.glb`,
  and eleven rooms whose way down is their own carry `way_models` `{"down": "ruined_catacomb_entrance"}`
  (`RoomWaysBuilder.way_head()`). `tests/catacomb_entrance_smoke.gd`.

## Contracts

1. The overlay never changes the map: a reimport keeps every hand line, and a key that does not resolve is kept
   (`OverlayKeys.bind_*()`, `tests/overlay_keys_smoke.gd`).
2. With no spaces and no lines the layout is MMapper's grid: every room in `WORLD` at its own cell, size 1
   (`MapLayout`, `tests/rectangles_smoke.gd`).
3. A room is in exactly one frame; neighbours are found within a frame only (`MapLayout.frame_of()`, `beside()`).
4. A size outside 0.25 to 6 cells is refused (`RectIndex.valid_dims()`); a rectangle another room of the same band
   takes is refused (`is_free()`).
5. Nothing the rules find is written to an overlay; hand changes are one line each and deleting the line reverts them
   (`SpaceRules`, `MapLayout.apply_spaces()`).
6. A save writes only what differs from the layers under it (`OverlayIO.difference()`); generated layers are never
   edited by hand (their writers in `overlay_schema.gd`).
7. Placing is in `placing_order()`, so renaming a space never moves its neighbours (`tests/layout_order_smoke.gd`).
8. A miniature stands unturned and its rooms are rectangles of the frame round it (`LayoutPlacement.place()`,
   `MapLayout.realise()`).
9. Deathtraps are never drawn (`MapLayout.deathtrap()`).
10. The minimap stays MMapper's grid; nothing here changes it.

## How to verify

| Test | Tier | What |
|---|---|---|
| `tests/grid_smoke.gd` | fast | `Grid` equals the room view's constants |
| `tests/local_spaces_synthetic_smoke.gd` | fast | spaces on made-up maps: stacking, fit, display, crossings |
| `tests/layout_order_smoke.gd` | fast | the placing order and the stand on the floor |
| `tests/space_model_smoke.gd` | fast | a space's outside drawn as a model file |
| `tests/space_rules_cache_smoke.gd` | fast | the rules' cache key |
| `tests/layout_pipeline_smoke.gd` | map | the load's stages in order |
| `tests/local_spaces_smoke.gd` | map | spaces on the real map (`@full` nightly) |
| `tests/rectangles_smoke.gd` | map | the rectangle index against the cell answers |
| `tests/overlay_keys_smoke.gd` | map | fingerprints, keys, stale positions |
| `tests/room_moves_smoke.gd`, `tests/relax_smoke.gd` | map | hand moves, groups, `mrelax` |
| `tests/big_places_smoke.gd` | map | the big places as instances |
| `tests/great_gates_smoke.gd`, `tests/chimney_shaft_smoke.gd`, `tests/catacomb_entrance_smoke.gd` | map | the named places |
| `tests/overlay_provenance_smoke.gd` | map | where each value came from |

`tools/find_spaces.gd -- --map=PATH [--rules] [--census] [--fresh]` prints every space of a map, one line each.

## History

- `git show docs-archive-d6:docs/room-rectangles.md`
- `git show docs-archive-d6:docs/local-spaces.md`
- `git show docs-archive-d6:docs/catacomb-entrances.md`
- `git show docs-archive-d6:docs/durins-chimney-and-tower.md`
- `git show docs-archive-d6:docs/great-gates.md`
- `git show docs-archive-d6:docs/endless-stair-proposal.md`
- `git show docs-archive-d6:docs/guide/authoring.md`
