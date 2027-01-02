---
status: current
checked: 2026-12-21
---
# The ground and the ways

How the client stands every room, figure and piece on one ground, and how it draws the ways between rooms: ways up and
down over the ground, and exits drawn as trodden paths. This is the runtime half; how the land is baked is in
[bake-pipeline.md](bake-pipeline.md). Where a prop or a figure stands is in [props-and-figures.md](props-and-figures.md).

## File map

| Path | Role |
|---|---|
| `src/shared/map/world_surface.gd` | `WorldSurface`: reads `data/world/world.json` and the baked files on the loader thread; `owns()`, ledges, water, sea mask, textures |
| `src/shared/map/map_bake.gd` | `MapBake`: the bake that belongs to a map: its folder (`of_map()`), a file in it (`in_map()`), whether a surface was baked for the map (`fits()`) |
| `src/shared/map/height/ground_height.gd` | `GroundHeight`: the one ground-height function (`at()`), room floors (`room_floor()`, `stand_height()`), edge points, the near texture |
| `src/runtime/rooms/ground_field.gd` | `GroundField`: the one surface query (`surface()`, `stand_y()`): ground y, water y, kind, room |
| `src/runtime/ground/land_height.gd` | `LandHeight`: the CPU copy of the land shader's height, for the walker over free cells |
| `src/shared/map/height/room_ground.gd` | `RoomGround`: a room's stand area, the bake's plate from `surface.json` |
| `src/runtime/ground/room_relief.gd` | `RoomRelief`: the grid a built floor's mesh was laid on, kept and read back |
| `tools/found_gd/ground/ground_edges.gd` | `GroundEdges`: how a room's floor, a footprint's ground and the land meet (`join()`), colours and kinds |
| `src/shared/map/ground_table.gd`, `ground_raster.gd`, `src/runtime/ground/ground_takeup.gd` | The level-0 ground table, its raster for the land's shader, the take-up on the main thread |
| `tools/found_gd/ground/layout_land.gd` | `LayoutLand`: the land sampler, decks, rivers under bridges, raised rooms applied, `ray_floor()` |
| `tools/found_gd/ground/map_elevation.gd` | The spaces' solve: raised rooms of instances, patches and miniatures (none of the world's frame) |
| `src/runtime/world/settled_land.gd` | `SettledLand`: the layout's classes (forest band, miniatures' footprints, Discovery) over the surface |
| `tools/found_gd/ground/ground_ways.gd` | `GroundWays`: a way up or down between two rooms side by side, planned on the ground's profile |
| `src/runtime/rooms/ground_way_builder.gd` | `GroundWayBuilder`: builds a way's piece (stones, treads, ladder, rope, ledge) |
| `src/runtime/rooms/land_rock.gd` | `LandRock`: the rock a natural way, a face or a sea cliff is drawn in: the land's own at the room's cell (`land_inputs.bin`), in its side's face family's tone; off the land the dirt's tone; a prop model wears it whole or on the materials its record names (`land_rock` in `data/props/imported_pieces.json`) |
| `tools/found_gd/ways/room_ways.gd` | `RoomWays`: what a way up or down is (kind from the words, `data/props/ways.json`), where it stands in a room |
| `src/runtime/rooms/room_ways_builder.gd` | `RoomWaysBuilder`: the meshes of a way through a floor and the climb played on a figure |
| `tools/found_gd/ways/path_rules.gd`, `src/shared/map/path_record.gd` | `PathRules.find_all()`: exits drawn as trodden paths; `PathRecord` |
| `src/runtime/rooms/path_climbs.gd` | `PathClimbs`: the climbing piece of a steep path |
| `tools/found_gd/layout/relief_scale.gd` | `ReliefScale`: the mild miniature (`relief_scale` overlay field) |
| `src/runtime/world/world_terrain.gd`, `src/runtime/world/shaders/land.gdshader`, `land_lit.gdshader` | `WorldTerrain`: the land drawn as a clipmap round the camera; the near land reads the bake's place pictures, farther land the shipped far levels (`FarLevelsWindow`) |
| `src/runtime/world/land_place.gd`, `land_materials.gd`, `src/runtime/world/land_place_file.gd` | `LandPlace`: the place pictures of `land_place.N.bin` round the camera, the secrets not yet met patched out; `LandMaterials`: binds `land_look.dds`, `land_slope.dds` and `data/render/land_tiles.json` |
| `src/shared/map/land_bind.gd` | `LandBind`: binds the land's shared inputs (the noise among them), in the game and in the bake's harnesses |
| `src/runtime/world/tile_ring.gd`, `far_levels_window.gd`, `far_levels_file.gd` | Rings of tiles on the generic `TileRing`: the far levels' 5 x 5 for the 2- and 8-unit levels and the coarsest whole (`FarLevelsWindow`); `FarLevelsFile` reads the shipped parts |
| `bake/far/far_levels.py`, `bake/steps/far_tiles.gd`, `bake/far/far_levels_file.py`, `bake/shared/bc3.py` | The far step: the land painter (`bake/land_painter/`) drawn once for the three far levels, BC3 encoded, written as four parts (ADR 0312) |
| `src/runtime/map/land_paint.gd` | `LandPaint`: the surface's paint, read for the cover that grows along painted paths |
| `bake/surface/road_surfaces.py`, `data/vocab/road_words.json` | Each road room's surface and condition (FEAT.248), into `cover.bin`'s region texel |
| `bake/surface/cover_field.py` | The ground field (PERF.62): what the ground is at every point a unit apart (kinds and weights, states, bloom, accents), worked out once from `cover.bin` into `ground_field.bin`; tiles of 16 x 16 cells kept as pieces in the store, a tile made again only where a cell it reads changed |
| `bake/land_painter/road_surface.gdshaderinc` | `road_paint()`: a way drawn as its surface, meeting its land; the paint's routes and the rooms' road_line roads call it |
| `src/shared/world/shaders/world_surface.gdshaderinc` | The surface's heights for the distant map's tiles and the horizon |
| `src/runtime/rooms/soil_skirt.gd` | `SoilSkirt`: the curtain of soil under a plate's edge |
| `data/world/` | Inputs: `world.json`, `height_fine.bin`, `height.bin`, `classes.bin`, `heights.json`, `surface.json`, `water.json`, `paint*.bin`, `sea_mask.bin` ([bake-pipeline.md](bake-pipeline.md#outputs-and-their-readers)) |
| `data/props/ways.json` | The rules that read a way's kind from the rooms' words |
| `tools/capture_console.gd`, `tools/terrain_faults_probe.gd`, `tools/path_rules_report.gd` | Pictures of the land; the ground audit; what the path rules make of a map |

## One ground

The land is the ground of most of the world. A room of the world's storey 0 whose cell the bake owns stands on the land
and builds no ground of its own (`GroundHeight.land_holds()`): fields, woods, hills, mountains, roads, streets, water,
shallows. The land draws its ground; no floor plate, band body, face, soil skirt or plinth is built for it, and the land
is not cut under it.

A room keeps a **plate** of its own only where its floor is built or dug (indoors, tunnel, cavern,
underwater: `GroundHeight.built_floor()` reads the baked ground record), where a hand marks it `built_floor`, or where it
is a bridge's deck (`is_fixed()`). Under a deck the land runs on (`land_under_deck()`), and the reaches draw the water
there. A room up a tree (a fixed floor of kind `aloft`) lays no plate at all: the land draws under it whether or not the bake
owns its cell (`land_under_aloft()`). Rooms of instances, patches and miniatures stand in their own frames on their relief.

Without a fine grid (no `height_fine.bin`) nothing is owned (`owns_any()` false) and every room keeps its plate.

## Heights: GroundHeight

One instance is made when the layout reads the land (`LayoutLand.set_land()`) and held as `MapLayout.ground`. `at(x, z,
frame, storey)` reads, by `source`:

- `FINE`: `height_fine.bin`, `FINE_PER_CELL` points a cell, on the triangles of the land's own mesh (each quad cut along
  the diagonal its parity says, `triangle_height()`), so the answer is exactly what is drawn;
- `SAMPLER`: a test's made-up land;
- `NONE`: 0, the sea's level (also a surface without a fine grid: `WorldSurface.load_file()` refuses a bake without
  `height_fine.bin` or `height.detail_baked`, BAKE.15).

Outside the box the answer is 0; in a frame with no land it is the floor of the room whose rectangle holds the point on
the storey asked (`_floor_at()`), NAN where none does.

A room's height (`room_floor()`, off its storey; `stand_height()` with the storey's level): the bake's floor for the
world (`baked_floor()`: heights.json, `fixed` for a deck, or its plate's floor where surface.json gives the plate `slab`), a miniature's seated floor, else the land under it plus the
spaces' raising (`raise_of()`). `edge_point(id, side, target)` is where a way leaves a room: at the rim of its plate
where the land holds it, `EDGE_INSET` inside its rectangle otherwise. `GroundHeight` also cuts the **near texture**
(`NearWindow.NEAR_CELLS` square round the camera, recentred past `NearWindow.NEAR_RECENTRE`) that the land's shader reads, blended to the
coarse heights over `BLEND_CELLS`.

`RoomGround` gives a room the land holds its stand area: the bake's plate (`surface.json` `plates`: floor, centre, eight
radii, tilt), or a round `STUB` plate where the bake lists none. Stand content is clipped into it (`clip_slot()`); edge
content (ways, doors) stands at its rim. A built floor's height is read from the grid its mesh was laid on
(`RoomRelief.relief_grid()`, `keep_grid()`, `grid_height()`), never by working the relief function out again.

## The surface query

`GroundField.surface(x, z, y_hint)` answers what stands at a world point: `ground_y` (the drawn ground: a room's kept
grid, a deck where nearer the hint, a level floor, else the land as drawn through `LandHeight`), `water_y` (NAN where no
water is painted), `kind` (`LAND`, `BANK`, `SHALLOW`, `OPEN`, `DECK`, `UNDER_DECK`) and `room`. `stand_y()` is the height
a figure stands at. Where the water is painted is worked out from the floor material's own uniforms by a copy of the
shader's river branch (`river_margin()`, `course_reach()`, `water_rapids()`, `water_shore()`), and the instance sea
through the `sea` callable (`sea_at()`). Figures, walks, ground items, the first-person eye and click picks read it;
`RoomOccupants.ground_field()` and `Walker.ground_field()` build it with the window's views.

## Plates, edges and skirts

Where plates and footprints meet the land or each other, `GroundEdges.join(cell, side)` gives one answer from both sides
of an edge: `LAND` (the floor gives way to the land, `land_spans()`), `GROUND` (two grounds blend, the same colour warp
`cell_grounds()` / `foot_cell_grounds()` at the same height, `join_level()`) or `STRAIGHT`. A footprint joins a room or
another footprint as `GROUND` (`room_meets_foot()`, `feet_meet()`); its roads are the land's (`foot_roads()`). Rules come
from the map layer only (`SkyRule`, `RoomFacts`, `TerrainFacts`, `MapLayout`, `MapPresentation`), never a view.
`MapTerrain` and `LocalSpaceRoot` keep forwarders.

The land lies `SurfaceRank.LAND_UNDER` (0.3) under every plate. Every other surface that may lie at a walked height has one
rank of one step in `SurfaceRank` (FIX.796 step 4: `bake/shared/surface_rank.py` owns the values, `tools/gen_surface_rank.py`
writes `src/shared/map/height/surface_rank.gd`; read `SurfaceRank.offset(layer)`, never a private lift). A house's wall
foundation stands on its `FOUNDATION` layer, one step under the frame's land and two under its floor. A gate model that brings
its own floor (`floors` in `data/doorway_openings.json`, measured by `tools/doorway_openings.py`) is seated by
`bake/side_pieces/model_floor.py`: where that floor would lie among the layers of the walked floor, the model goes down until
its floor's top is on `MODEL_FLOOR`, under them all, and the room's floor is the one seen; a sill clearly over the floor stays. Where a plate's
drawn edge stands more than `SoilSkirt.EPSILON` over the ground across, the upper room hangs a **soil skirt** (`SoilSkirt`, built last in
`build_map_room()` into the room's `Ground`): it follows the floor's drawn, wandering edge, reaches `FOOT` under the lower
ground, fades from the ground's tint to earth and rock by vertex colour, and casts no shadow. Sides a face or a plinth
closes get none. Every vertical boundary piece stands on `RoomGroundFrame.foot_ground()`: the lower of its own ground and
the ground across, less a margin.

Every room view has a `Ground` child at the land's scale (`MapRoomView.ground`, `ground_basis()`), holding the floor,
faces, lips, plinths, ways and skirts; a side's pieces sit in a per-side holder that shows and hides with the side's wall
shell (`ground_side()`, `show_side()`).

## The land on screen

`WorldSurface` loads `world.json` and its files on the loader thread and makes the textures on the main thread
(`textures()`). It is laid only under the map it was baked for: most of `world.json`'s anchors must stand at the same
cells under the same names (`MapBake.fits()`), so a made-up map keeps a flat level. It also reads the ownership mask (`owns()`),
the water (`load_water()`), the massifs and the sea mask. Stage by stage, the files are
described in [bake-pipeline.md](bake-pipeline.md#outputs-and-their-readers).

`SettledLand` is the layout's land sampler object (`LayoutLand.set_land()`, `use_land()`). It no longer changes heights:
the grid is the drawn land. It holds the layout's classes: the forest band's ground under the band's cells
(`set_forest()`), the footprints of miniatures standing on the land with their own ground's class, and which of those
Discovery hides (`hide()`). `WorldTerrain` shows them as the surface's `shown_classes` (`WorldSurface.show_classes()`).

`WorldTerrain` draws the land as a clipmap of `LEVELS` (8) rings round the camera's point. Ring 0 is the fine grid
itself (`GRID_FINE` quads, `FINEST` = 2 units apart, cut as `GroundHeight.triangle_height()` reads); ring 1 is
`NEXT_SPACING` (8), each later ring twice the last; the coarsest covers the box. The shader raises each vertex to the
surface and colours it by class, height and steepness. A mask of `MASK_TEXELS` (2) texels a cell marks the rectangles of
level-0 rooms and footprints (`mark_rect()`); the land gives way only to rooms built in detail with a plate and draws
the rest itself, including their roads (the roads and offsets layers of `room_fields`). The owned layer of `world_land` (country, owned cells and regions' rock from `land_inputs.bin`, one array) tells the
shader which cells are the land's own ground (`show_owned()`). It is visible on level 0 and the levels over it (`visible = active and level >= 0`),
never underground or inside a local space. The cutaway leaves out land over the line of sight to the character in the
orbit views. The bake's paint reaches the land's shader already drawn in the place pictures; `LandPaint` reads `paint.bin`
and `paint_ways.bin` for the cover only.

`LandHeight` is the CPU copy of the shader's `land_height()` and the vertex lift, from the same images and uniforms;
`Walker.land_height()` hands it the land's images. The distant map's tiles and the horizon's landmarks stand on the same
heights through `world_surface.gdshaderinc`.

## Road surfaces

A way is drawn as what it is made of (FEAT.248). The bake decides, in the cover stage (`bake/surface/road_surfaces.py`, rules in its header),
each road room's surface (`cover_codecs.ROAD_SURFACES`: dirt, grassy, paved, cobbles, broken, white_stone, stony, gravel, rutted, sand,
mud) and condition (kept, worn, overgrown, ruined): the land reading's lc-3 `road.surface`, else the ways' words through
`data/vocab/road_words.json` (`ground.path` rows and the lc-3 quote; unmapped words counted in `cover.json`, never guessed), a street's
floor, the nearest along the road, the area's sure vote, the terrain's. They ride in `cover.bin`'s region texel (A bits 4-7 the surface,
0 none; R bits 5-6 the condition) of the room's cell and the two rings of cells round it, so the corridors between plates carry them.

### The land's pictures and ground field (PERF.62, PERF.216)

The game does not work out the land's look. The bake draws it: step `8n` writes `land_place.N.bin`, place pictures of the
near land (what lies at each point and its colour), and the far step writes `far_levels.0.bin` .. `far_levels.3.bin`
(BC3 tiles with an apron, ADR 0312). The land's shader reads the place pictures near the camera and the far levels
beyond, and lays the material layers of `land_look.dds` and `land_slope.dds` over them; the cutaway, cut faces, cover
and light stay live. Compatibility runs the same text without `land_slope`.

The painter is bake code (`bake/land_painter/`); no shader of the game includes it. `ground_field.bin`
(`bake/surface/cover_field.py`: kinds, states, bloom, accents a unit apart, tiles of 16 x 16 cells) is what the painter
reads of the ground; the game reads it for the cover and the side falloff.

The pictures are drawn with secret rooms and the rooms behind a secret way as plain land. `LandPlace` patches in what
`DiscoveryPolicy` says has been met. The land's other pictures (country, the regions' rock, owned cells, plate cuts,
the palette) are `land_inputs.bin`, read by `LandInputsFile` on the loader's thread.

The land draws no second road: the paint's routes (marked ways) and the rooms' road_line roads, both in the painter,
keep their lines and hand the distance from the middle to `road_paint()` (`road_surface.gdshaderinc`), which lays the surface's layer of
the ground array (ruts, a grass crown, broken paving's gaps), the condition (a bare shoulder, grass creeping in, gaps), the edge (soft
on earth, hard on paving, gravel spilling), the land's verge (a trodden verge into grass, sand drifting over, mud in a marsh, leaf
litter in a wood) and a relief normal (a sunken core, ruts, the picture's relief stronger on paving near the camera). A way the bake
gives no surface draws as its old kind (`road_fallback()`). An unmarked walk stays trodden grass; snow is laid after, as before.

## Spaces: raised rooms and mild miniatures

`MapElevation.solve()` runs in the layout's "elevation" stage (the bake's and the tools', never the game's) on the frames of the spaces
only: instances, patches and miniatures solved in their own frame. No pair of the world's frame is raised; a way up or
down between two rooms of the world is a constraint the bake enforces. Within a space's frame, an up or down exit between
two rooms MMapper drew side by side on one level raises the upper room; pairs are solved in groups by least squares,
the raising clamped to `HAND_REACH`, a hand's `elevation` taken as stated. `LayoutLand.apply_elevation()` stores the
result; `GroundHeight.raise_of()` reads it. An overlay `climb` entry (`OverlaySchema` field `climb`, `valid_climb()`) is
read by the solver's `read_climbs()` and by the bake.

`ReliefScale.apply()`, a step right after the spaces, gives a room its overlay `relief_scale` (`LOWEST` 0.70 to
`HIGHEST` 1.0) as its contents' scale: walls, props, doors and people draw that much smaller, the view shrinks east and
north about its cell's middle (`RectIndex.size_basis()`), and its ground keeps the land's scale. A group of such rooms
beside each other takes the cliff look; a lone one (`ReliefScale.lone()`) stands on no face of its own.

## Bridges and rivers under them

The layout (bake and tools) finds every bridge (`LayoutLand.bridges_among()`) and the decks MMapper drew in their
river's own cell (`find_decks()`, or found.json's stored banks, `decks_among()`). `LayoutLand.place_under_bridges()`
moves a river room MMapper drew away from its bridge into the bridge's cell at the river's level, on the bridge's
storey: water joined to water two cells apart on either side of a dry bridge room, or a bank room whose way up leads
onto the bridge. Its own MMapper cell is left to the minimap. found.json's `under` moves are used where they still hold
(`MapLayout.found_moves`). The river's dip and the banks' lift are the bake's heights.

Rooms walked under a deck (the Great Causeway's 95762, 95761, 95760, 99350) stand on their own ground: the bake lets all the dry land
of the deck's cell over their floor down to it (`bake/water/bridges_under.py` `open_under_decks()`), keeping a bank only where the deck's own
end or a way up onto the land beside meets that side (FEAT.120). A way the map gives no road can carry a hand's track: a room's
`trodden` (readings.json, per side the road style, said on either room of the way) draws it as a road of that style
(`MapPresentation.road()`); under the causeway it is the trail between the spans' column pairs. A room draws one deck
(`DeckShape.one_deck()`), a bridge model being that deck's look (`BridgeModel`).

## Ways up and down

`RoomWays` says what a way up or down is: one of `KINDS` (stairs, winding, ladder, rope, rope_ladder, trapdoor, slope,
climb, ...), read from the words of both rooms (`derive()`: the sentence about going that way first, the name over the
description), then the door name, the CLIMB flag and the terrain, by the rules of `data/props/ways.json`. A hand's kind
(the overlay's `ways`, `{"up": "ladder"}`) wins. A way through a floor stands in its own frame in a far corner or where
`RoomLayout.placed_ways()` puts it; its footprint is also what the ceiling opens over and props keep out of.
`RoomWaysBuilder` builds its meshes; `CLIMBED` kinds are climbed with the climbing clip.

A way between two rooms **side by side** within `REACH_CELLS` (2.5) in one frame is a way over the ground instead
(`GroundWays.applies()`). `GroundWays.plan()` takes the two rooms' edge points facing each other, samples the ground's
profile between them every `SAMPLE` (0.5) and chooses the piece (`choose()`):

1. a hand's kind (`HAND_PIECES`): `chosen_by` "hand";
2. the rooms' words where there is a face: `LADDER_WORDS` make a ladder, `LEDGE_WORDS` a ledge; "words";
3. the profile: a face taller than a ladder climbs (`ladder_most()`, `ladder_most_storeys` in `data/props/way_shapes.json`,
   about 8 units) takes a ledge, the switchback cut up it, never one tall ladder, however wide the rooms: the band the face
   holds decides (FIX.371); else a face steeper than `SHEER_GRADE`, or rooms narrower than `LEDGE_ROOM`, takes a ladder; a steep face with room takes a ledge; no face: a path
   up to `PATH_GRADE`, steps above it; "profile". A ledge the face holds no whole course for is a ladder ("no course").

Off the land a step at the middle takes steps up to `STAIR_MOST`, a ladder where the words say so, else nothing (the
room's own way). A deck's edge down to the room under it is a `rope`; a hand's stair model (`way_models`) is laid as a
`model` no steeper than `MODEL_GRADE`. Only up and down exits get a piece; a compass exit's way is the land.
In a room under rock a stair model takes the rock's look, unless its piece says what it is `made_of` (`imported_pieces.json`, `way`): wood stays wood.

A ledge's course (lanes zigzagging up the face, `LedgeShelf.LANE_GRADE`, `LEDGE_LANE_LONG`) is the bake's: `bake/ways/ground_between.py` plans it
once on the final land (release step 8s, `bake/ways/ledge_course.py`) and the game draws the record's `course`. Its lanes are a rock shelf
0.75 out from the face, each tread at its planned height, never on the height grid, which holds one height per point and so no stacked lanes; `against_face()` refuses a course buried in
the land or hanging off it, at a tread or on the shelf between two treads (FIX.1305). Its two legs (the record's `legs`), from each room's end of the way to the first and the last tread, follow the land:
no steeper than ground that is no face, never through rock, air or the shelf's own rock (`leg_walks()`). Where the first start of the lanes has no
such leg they start elsewhere on the face (`starts()`: the other side, along the band, more and shorter lanes), and on a face taller than a ladder climbs at last between the land's own
heights beside the way's line, where the foot or the rim slopes along the face (`face_ends()`, `lane_levels()`); else the way is a ladder ("no course"). So that lanes fit, the land's step
(`bake/planes/massifs.py` `lay_step()`) makes a face taller than a ladder climbs all along its line one whole face, past the ends of the rooms' other walked sides; the walks there stay as solved. At a turn the lower lane stands 1.15 farther out and
the upper lane's rock ends beside it; away from the turn the lower lane goes back under the upper one, whose underside thins, so that a figure's height (2.0) is free over
the treads but for the turn itself and the middle of lanes too short for both (`ledge_shelf.py`, its twin `LedgeShelf`, which the drawn section reads). No land is cut for a ledge (BAKE.102). A ladder on the land stands in stages against each face (`land_stages()`). `GroundWayBuilder` builds the
piece in the drawing room's `Ground`, the room at the pair's lower end (`drawer()`). A figure walks
the profile, or a ledge's foot leg, lanes and top leg (`WayShape.walked()`); only a ledge carries a course and legs (`as_piece()`).

## Trodden paths

`PathRules.find_all(layout, catalogue, overlay, surface)` runs once per layout, in the bake and the tools, after the spaces, the rivers under their
bridges and the elevation, before the ground's input. It sets
`MapLayout.paths`, read through `path_of(room, direction)`. A `PathRecord` holds `kind` (X, W, K, UNDER), `from`, `to`,
`dir`, `cells` (the free cells), `pivot` (a room id, `NO_PIVOT` ""), `crossings` (cell, side, offset), `enter_side`,
`rise`, `river`, `steep` and `climb`. A pair with a way back has one record.

No path is laid between two rooms that already meet: where any level exit of `a` (not RANDOM, not FALL; SPECIAL counts)
leads to `b` across the side it names, every exit from `a` to `b` is a step. The walker follows the exit walked (the
direction sent or pressed): that exit's path, else a straight step across its side, else, where the rooms meet by another
side (`Walker.meeting_side()`), a straight step by that one. With no direction known it takes the meeting side, else the
first path. A RANDOM or FALL exit walked is no step.

Pre-test: a shown compass exit of the world frame, both rooms on one storey and band, neither a deathtrap nor under
cover (terrain INDOORS, CAVERN, TUNNEL, UNDERWATER, or a sky not open). A **free cell** holds no room of that storey, no
footprint, claim, hole or model, and is not sea (`classes` water ≥ `SEA` 0.86). With g the exit's step and S = a + g:

- **UNDER**: a and b both water, two cells apart, a dry bridge room between: the channel runs under the deck.
- **X**: b beside a across a side square to g; S free, the cell beyond free or an open room: round the shared corner.
- **K**: b on the diagonal ahead; S free makes a one-cell W, S an open room (`open_room()`: one room, outdoors, not
  `PIVOT_BARRED`, no stated boundary or door on the two sides) a quarter turn at its corner.
- **W**: a breadth-first course over at most `MOST_FREE` (3) free cells, the first S, to a cell beside b; or the cells a
  hand names in `path_course`. Both rooms water: river channel.

Heights: a course is level while its rise is within `SHEER` (0.6) per free cell's length (`climbable()`), and each K
crossing within `GENTLE` (0.16). One that fails only the heights is kept with `steep` set; its `climb` (`climb_of()`) is
the steepest side crossing that touches a room, built by `PathClimbs` as a `GroundWays` piece reaching `ACROSS` into the
cell across. An up or down exit to a room 1 to 3 free cells aside on the same land, beyond `GroundWays` reach, is a
**sideways climb**: a steep W (`sideways_climb()`). A course keeps the middles of the sides it
crosses where its two end rooms are ROAD terrain and every step of it goes the exit's way (`road_in_line()`), or where a
hand's `path_course` says `{"east": "straight"}` (`crossing_offset()` otherwise). The free cells of a road in line are
painted at the width of each end room's road, graded between them; every other path at the trail's.

**A lane up a hillside** (`bake/ways/hill_lane.py`, fact `way.hill_lane`): two rooms of a town that meet on its hillside show one arrow at
the seam. A hand's `path_course.up` on the lower room lays a lane there instead: `points` (cells of the frame, from the foot
up, no heights), `width` (the clear walk) and `stairs` (the points a stair starts at, each running straight to the next). The
bake eases the bends, lays both edges on the hill and gives every tread one rise; the way down is the same line reversed.
Each room keeps the lane's floor clear (`lane_kept`). A course that falls, leaves its two rooms, turns back or puts a stair on
ground that tilts sideways stops the bake with its reason.

Drawing, behind `MapLayout.paths_drawn`: `MapPresentation.roads()` adds the arms on the floors (a's named side, b's
`enter_side`, a pivot's two); `GroundModel.path_rows()` and `GroundRaster` paint the free cells with the kind byte
`PATH_MARK` (no room, a path) and the roads' widths and offsets; `ExitLines` draws no line for a path. Discovery: a's
own arm always shows; the rest only when both rooms were entered and no unfound secret door lies on the way
(`MapPresentation.path_shown()`). The walker walks the course (`Walker` "The walk along a trodden path"): a's door at its
offset, the road line through each cell (`RoadLines.road_line()`), b's door; on rooms' ground in rooms, `LandHeight`
over free cells, level on a channel or under a bridge. Where a steep course crosses a ledge or ladder piece, the walker leaves
that line for the piece's own walked route (`WayShape.walked()`), climbing the faces of a ladder. Rivers: `MapLayout.register_paths()` and `waters_under()` open
the banks and run an UNDER path's water at river level.

## Contracts

1. One height function: what stands on the ground reads `GroundHeight.at()` or `GroundField`, never `floor_of`,
   `land_at` or a relief function again. `tests/architecture_smoke.gd` rule `place_read`, allowances in
   `tests/architecture_allowlist.json`.
2. A room the land holds builds no plate, band body, face, skirt or plinth (`GroundHeight.land_holds()`; `MapTerrain`,
   `MapRoomView.surfaced`).
3. The world's frame is never raised by the client; the spaces' solve leaves its pairs to the bake
   (`map_elevation.gd` header).
4. The CPU and the GPU read one land: `GroundHeight.triangle_height()` cuts quads as `WorldTerrain.ring_arrays()` and
   the shader's `tri_lerp()` do; `LandHeight` copies `land_height()`. `tests/ground_height_smoke.gd`,
   `tests/ground_field_smoke.gd`.
5. An edge gets the same join from both sides (`GroundEdges.join()`; `tests/ground_edges_smoke.gd`).
6. A way between two rooms side by side is planned the same from either end and drawn once, by the lower end's room
   (`GroundWays.plan()`, `drawer()`).
7. A ledge's course is the bake's (step 8s, on the final land), never planned again at load.
8. The path rules are pure and write only `MapLayout.paths`; two layouts may be classified on two threads
   (`PathRules.Context`).
9. Discovery hides every part of a course but a's own arm until both rooms are entered (`MapPresentation.path_shown()`,
   `PathClimbs`).
10. The surface is laid only under the map it fits (`MapBake.fits()`).

## How to verify

| Test | Checks | Tier |
|---|---|---|
| `tests/ground_height_smoke.gd` | `at()` on the triangles, room floors, edge points | map |
| `tests/ground_field_smoke.gd` | The query against the mesh; the shader water copy's constants | map |
| `tests/ground_edges_smoke.gd` | No edge whose join differs between its sides | map |
| `tests/ground_model_fixture_smoke.gd`, `tests/ground_model_smoke.gd` | The level-0 ground base on a fixture map and the live map: the base kept is the base worked out afresh, the paths turned on change only their own free cells (no recorded digests since PERF.62) | fast; map |
| `tests/ground_audit_smoke.gd` | The ground audit (piece feet, floor edges, figures and water) | map |
| `tests/soil_skirt_smoke.gd`, `tests/relief_scale_smoke.gd` | Skirts; mild miniatures | fast (relief_scale `own`) |
| `tests/elevation_frames_smoke.gd`, `tests/miniature_ground_smoke.gd` | The spaces' solve, no world room raised; the classes under miniatures on the land | map |
| `tests/ways_on_ground_smoke.gd`, `tests/ways_ends_smoke.gd`, `tests/way_placement_smoke.gd`, `tests/way_kit_smoke.gd`, `tests/ledge_rock_smoke.gd` | Ways over the ground, their ends, placement, kit pieces, ledge rock | map; `way_kit` fast |
| `tests/path_rules_smoke.gd`, `path_floors_smoke`, `path_land_smoke`, `path_walk_smoke`, `path_climbs_smoke`, `path_rivers_smoke` | Classifier, arms, land paint, the walk, climbs, channels | fast |
| `tests/under_bridge_smoke.gd`, `tests/exit_lines_smoke.gd` | Rivers under bridges; no line where a path is drawn | map |
| `tests/walk_ground_smoke.gd`, `tests/figures_ground_smoke.gd` | Walks and figures on the drawn ground | map |
| `tests/land_signatures_smoke.gd` | The reading and comparing of the land-loaded equivalence check (`tools/land_signatures.gd`) | fast |

The tiers are in `tests/tiers.txt` (an unlisted test is map). A worker runs the changed tests through
`tools/quick_gate.sh`; the verifier runs the tiers. `tools/terrain_faults_probe.gd` is the whole-map ground audit and
`tools/path_rules_report.gd` counts what the path rules make of a map; `tools/capture_console.gd` takes off-screen pictures
of the land, only when the user asks.

## History

- `git show docs-archive-d6:docs/ground-unification.md`
- `git show docs-archive-d6:docs/r2-ground-edges.md`
- `git show docs-archive-d6:docs/ledge-design.md`
- `git show docs-archive-d6:docs/path-rules.md`
- `git show docs-archive-d6:docs/world-surface.md`
- `git show docs-archive-d6:docs/ground-audit-2026-10-03.md`
