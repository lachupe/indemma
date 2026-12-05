class_name GroundHeight
extends RefCounted

# The one ground-height function (docs/tasks/archive/height-field/SPEC.md section 2, FEAT.55 C1): how high the ground stands at
# a point of the world, which the floors, the land, the ways, the lids and the figures all read instead of working it
# out each their own way. One instance is made when the layout reads the land (LayoutLand.set_land()) and is held by
# the layout (MapLayout.ground); views reach it through their layout.
#
# What it reads, by what the data has (`source`):
#   FINE    data/world/height_fine.bin (WorldSurface.fine): FINE_PER_CELL points a cell, read on the TRIANGLES of the land's
#           own mesh (R1, design/render.md 2.2): ring 0's vertices stand on the grid's points, each quad of four is cut
#           along the diagonal its parity says (a checkerboard: WorldTerrain.ring_arrays()), and at() is the plane of the
#           triangle the point is in, so the ground is exactly what is drawn. Nothing is added to it.
#   SAMPLER a test's made-up land: a callable (x, y of a cell) -> height, bilinear between the cells' middles.
#   NONE    no land: the sea's level, 0.
# Outside the box it is 0.0, the sea's level; inside, the edge's value continues to the box's edge (clamped).
#
# Frames: the world's is the grid. An instance's or a patch's has no land: at() answers the floor of the room whose
# rectangle holds the point on the storey asked, or NAN where there is none.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

enum Source { NONE, SAMPLER, FINE }

## How far from a deck's middle (world units) the water under it is looked for (deck_water_of()).
const DECK_WATER_REACH: float = 4.0

var source: Source = Source.NONE
var surface: WorldSurfaceScript = null
var _sampler: Callable = Callable()
var _layout: WeakRef = null
## The fine grid read, and its points to a cell (FINE_PER_CELL).
var _image: Image = null
var _per: int = 1
var _west: int = 0
var _north: int = 0
var _wide: int = 0
var _deep: int = 0
## The near texture (NearWindow): copied from the fine grid round the camera, and put in the middle again as it moves.
var near := NearWindow.new()
## The cliffs (the bake's cuts.bin, WorldSurface.cuts): an R8 image of the fine grid, bit 0 a cut between a point and the one east of it,
## bit 1 between it and the one south, bits 2-4 and 5-7 where along those edges it crosses. A quad of the grid that a cut splits stands
## on either side of the cut's line at its sub-point place (split_height()), and ring 0's finer mesh draws the face along that line
## (WorldTerrain.ring0_arrays()): a cliff is a real face on the cut's curve, not stretched triangles across the jump nor the lattice's
## staircase (root C, review 2026-10-18 points 5 and 26). Null without cuts; then nothing is split.
var _cuts: Image = null
## Whether ring 0 is drawn as world-fixed tiles (Graphics > Land mesh "Adaptive", WorldTerrain.ring0_tiles): 4x4 only in
## the lattice quads a cut crosses, their open edges folded (Ring0Tiles.folded()), so drawn_ring0() reads that mesh.
var ring0_tiled: bool = false

func _init(layout: MapLayout = null) -> void:
	_layout = weakref(layout) if layout != null else null

## Reads the land of `loaded` (a WorldSurface): its fine grid. A surface without one is no land (WorldSurface.load_file() refuses
## a bake without height_fine.bin, BAKE.15): the ground is then the sea's level, as with none.
func attach(loaded: WorldSurfaceScript) -> void:
	_forget()
	surface = loaded
	if loaded == null or not loaded.loaded or loaded.fine == null:
		return
	_west = loaded.west
	_north = loaded.north
	source = Source.FINE
	_image = loaded.fine
	_per = WorldSurfaceScript.FINE_PER_CELL
	_cuts = loaded.cuts
	_wide = loaded.width
	_deep = loaded.height
	near.feed(_image, _cuts, _per, _west, _north, _wide, _deep)

## Reads a made-up land: `sampler` called with a cell's x and y gives its height.
func attach_sampler(sampler: Callable) -> void:
	_forget()
	if sampler.is_valid():
		source = Source.SAMPLER
		_sampler = sampler

func _forget() -> void:
	_land_rooms_of = null
	source = Source.NONE
	surface = null
	_sampler = Callable()
	_image = null
	_cuts = null
	near.reset()

## A copy of this ground that reads the same land and nothing attach() or _forget() change after (a load of the land re-attaches
## this one in place): for a worker (RoomBorders' plans, FEAT.91 package 13). at() in the world frame only; it shares the images,
## which nothing writes once loaded, and a sampler's callable.
func frozen() -> GroundHeight:
	var copy := GroundHeight.new()
	copy.source = source
	copy._sampler = _sampler
	copy._image = _image
	copy._cuts = _cuts
	copy._per = _per
	copy._west = _west
	copy._north = _north
	copy._wide = _wide
	copy._deep = _deep
	# The land rooms the bake marked (baked_land_room()): a worker's RoomBorders reads them (land_neighbour()).
	copy._land_rooms = land_room_ids()
	return copy

func has_land() -> bool:
	return source != Source.NONE

func has_fine() -> bool:
	return source == Source.FINE

## Whether the surface owns the ground of a cell of the world frame (cell x east, y north): the solved surface's, which the
## land draws as one piece with no room's plate, band or face over it (WorldSurface.owns(), land_holds()). Only
## on the fine grid: a made-up land owns nothing.
func owns(cell: Vector2i) -> bool:
	return source == Source.FINE and surface != null and surface.owns(cell)

## The style of the hand's massif a room is in (WorldSurface.massif_rooms: "sheer", "stepped", "spires"), "" for none: its land is
## plateaus parted by cut faces (tools/massifs.py, FEAT.71), and the drawers strew no boulders on it.
func massif_style(room_id: String) -> String:
	return str(surface.massif_rooms.get(room_id, "")) if surface != null else ""

## The terrains whose floor is built or dug, not open ground: a house's floor, a tunnel's, a cavern's, the bottom of the
## water. Such a room of the grid keeps its plate (the bake lays the land at its floor over its whole rectangle, so the
## plate's sides meet at() by construction); every other room of the grid is the land's (tools/surface_bake.py's own).
const PLATE_TERRAINS: Array[String] = ["INDOORS", "TUNNEL", "CAVERN", "UNDERWATER"]

## Whether a room's floor is built or dug (PLATE_TERRAINS) by its PLACE kind: a natural place the map calls INDOORS (PlaceFloor: 8551
## Below a Ledge, a mountainside under the sky) is its land's, never a built floor (root B, review 2026-10-18 point 7). The bake reads
## the same (world_bake.natural_places()). A room a hand marks `built_floor` (MapLayout.hand_built_floor()) is a built floor whatever
## its terrain: a miniature's raised terrace (The Great Gates, 17903, the user 2026-10-21: "built floor, own plate"), which lays its
## plate at its own floor over the miniature's flat land, as a building of it does, and its ways' ends stand on that floor. A room a hand
## stands a building model over (MapLayout.house_floor()) is the land's (FIX.668).
static func built_floor(map: MapLayout, id: String) -> bool:
	if map.hand_built_floor(id):
		return true
	# A room a building model stands over is the land's, levelled under the model (MapLayout.house_floor(), FIX.668): no plate of its own.
	if map.house_floor(id):
		return false
	var terrain: String = map.terrain_of(id)
	if not terrain in PLATE_TERRAINS:
		return false
	if not map.natural_terrain(id).is_empty():
		return false
	return true

## Whether a room is a building's (a hut, a house, a shanty), whatever its floor: a built floor plate of its own (built_floor()) or the
## land levelled under a hand's building model (MapLayout.house_floor()). The one test of "a building stands here" for what keeps
## off buildings (Placement.keep_clear_of_buildings(): the big rocks of Hidden Islet, 4336, through the Shanty's wall, review E10).
static func building(map: MapLayout, id: String) -> bool:
	return built_floor(map, id) or map.house_floor(id)

## Whether the land is the room's ground (one ground, 2026-10-17 part D): a room of the world's storey 0 in a cell the bake
## owns, not a deck the grid does not hold (a bridge's: is_fixed()), and open ground -- fields, woods, hills, mountains,
## roads, a settlement's streets, water and shallows, a squeezed room, a room with a way down. The land draws its ground;
## no floor plate, band body, face, soil skirt or plinth is built for it, and the land is not cut under it. Only bridge
## decks and built or dug floors (PLATE_TERRAINS) keep a plate.
func land_holds(id: String) -> bool:
	var map: MapLayout = layout()
	if map == null or not owns_any() or not map.rooms.has(id) or map.frame_of(id) != MapLayout.WORLD or map.storey_of(id) != 0:
		return false
	return surface_answer(map.version, "r" + id, func() -> bool:
		var cell: Vector3i = map.cell_of(id)
		# A room of a miniature standing on the land: its terrace is the land's (tools/surface_bake.py owned_cells(), review 2026-10-18 E1,
		# E3, E4, E10), the land draws its floor and the room lays no plate over it (the raised flat square with straight dark sides, the
		# floor flickering against the land at one height); a building of it keeps its floor, the land giving way to it. One over a cellar
		# keeps the miniature's own ground (LocalSpaceRoot.build_ground()).
		# A land room of the bake (FEAT.118) is the land's at its level; a building of it keeps its own floor plate, walls and roof
		# at the floor the bake solved for it (fine_floor()), the land meeting the plate's edge (P2).
		if baked_land_room(id):
			return owns(Vector2i(cell.x, cell.y)) and not built_floor(map, id)
		if map.realised(id) and not LayoutLand.miniature_on_land(map, map.space_of(id)):
			return false
		# A room of it lifted off its ground (a loft, the top of a kiln, a perch up a tree) stands over the land, not on it: it lays
		# its own floor at its height (land_under_lift()). Held, it had none: the land drew its ground a storey under the body
		# (MAPEDIT.121-122, 7811 Top of Kiln and 7812 Rocky Hillock, 2026-10-25: "the floor is not rendered at all").
		if lifted_off_land(map, id):
			return false
		return owns(Vector2i(cell.x, cell.y)) and not is_fixed(id) and not built_floor(map, id))

## How far off its miniature's ground a room may stand and still be the land's (land_holds()): a step, not a storey.
const LIFT_OFF_LAND: float = 0.25

## Whether a room is a room of a miniature standing on the land, lifted off that miniature's ground by more than LIFT_OFF_LAND
## (band_lift(): a storey of the miniature over its entrance's, a hand's or the solve's raising of it).
static func lifted_off_land(map: MapLayout, id: String) -> bool:
	return map.realised(id) and absf(float(map.lifted.lifts.get(id, 0.0))) > LIFT_OFF_LAND \
		and LayoutLand.miniature_on_land(map, map.space_of(id)) and (map.ground == null or not map.ground.baked_land_room(id))

## Whether the bake made a realised room of a miniature a land room of its own (FEAT.118: its space's `land` says "rooms", and
## heights.json's entry for the room says `land`): the bake solved its floor with the land round it, at its level, and the
## land draws its ground -- held, never lifted, never a plate. Without the bake's word the room stands on its miniature's seat.
func baked_land_room(id: String) -> bool:
	if surface == null or source != Source.FINE:
		return _land_rooms.has(id)
	var entry: Variant = surface.room_heights.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("land", false))

## The land rooms of the loaded bake (baked_land_room()), kept for a frozen() copy, which has no surface: read once a surface.
var _land_rooms: Dictionary = {}
var _land_rooms_of: Object = null
func land_room_ids() -> Dictionary:
	if surface == null or source != Source.FINE:
		return _land_rooms
	if _land_rooms_of != surface:
		_land_rooms = {}
		for id: Variant in surface.room_heights:
			var entry: Variant = surface.room_heights[id]
			if entry is Dictionary and bool((entry as Dictionary).get("land", false)):
				_land_rooms[str(id)] = true
		_land_rooms_of = surface
	return _land_rooms

## Whether the land runs on under a lifted room of a miniature standing on it (lifted_off_land()) in a cell the bake owns: the
## room lays its own floor over it, as a bridge's deck stands over its river (land_under_deck()), and the land is neither cut
## under it nor given up for a plate, for the rooms of the miniature's ground in the same cell stand on it.
func land_under_lift(id: String) -> bool:
	var map: MapLayout = layout()
	if map == null or not owns_any() or not map.rooms.has(id) or map.frame_of(id) != MapLayout.WORLD or map.storey_of(id) != 0:
		return false
	return surface_answer(map.version, "l" + id, func() -> bool:
		var cell: Vector3i = map.cell_of(id)
		return lifted_off_land(map, id) and owns(Vector2i(cell.x, cell.y)))

## Whether the land draws the ground under a room that stands over it (root B, review 2026-10-18 point 8): a bridge's deck (is_fixed())
## of the world's storey 0 in a cell the bake owns. The deck is a bridge over the land (its room view's deck), not a plate in place of
## it: the land runs on under it -- the river's bed at the river's level, a gorge's walls -- and the reaches draw the water there, so
## no hole is cut in the land and no floor is laid under the deck.
func land_under_deck(id: String) -> bool:
	var map: MapLayout = layout()
	if map == null or not owns_any() or not map.rooms.has(id) or map.frame_of(id) != MapLayout.WORLD or map.storey_of(id) != 0:
		return false
	return surface_answer(map.version, "d" + id, func() -> bool:
		var cell: Vector3i = map.cell_of(id)
		return is_fixed(id) and owns(Vector2i(cell.x, cell.y)))

## Whether the land draws the ground of a room's cell: land_holds(), land_under_deck() or land_under_lift().
func land_draws(id: String) -> bool:
	return land_holds(id) or land_under_deck(id) or land_under_lift(id)

## The rectangle, in cells of the frame the room is drawn in (x east, y north, MapLayout.rect_of()), that a room's own floor plate is drawn
## over: the one rule for where the ground round it (the world's land, a frame's land and surround) gives way to it (FIX.893). In the world,
## a room of storey 0 whose ground the land does not draw (land_draws(): a built or dug floor, a lifted room's); in another frame (an
## instance, a city drawn apart), every room, which lays its own floor there. The plate (MapTerrain's TerrainSurface) stands on the room's
## view at that rectangle whatever frame the room was authored in: a room a hand placed in a miniature's own frame off its cell
## (layout_hand.json `local`, the Prancing Pony's 117079 in Bree's frame, [243.23, 243.9] in cells 243 and 244) draws its plate there, not
## over its cells. Cut by the cells it touches, the strip of cell 244 east of 243.9 had neither ground nor plate: the backdrop's flat blue.
## The plate reaches a hair past it (MapTerrain.FLOOR_SKIRT), so a cut of exactly this rectangle leaves no gap. An empty Rect2 for a room
## that lays no plate: one the world's land draws, one of the world off storey 0, an unknown one.
func plate_rect(id: String) -> Rect2:
	var map: MapLayout = layout()
	if map == null or not map.rooms.has(id):
		return Rect2()
	if map.frame_of(id) == MapLayout.WORLD and (map.storey_of(id) != 0 or land_draws(id)):
		return Rect2()
	return map.rect_of(id)

## plate_rect() of every room drawn in `frame` on `storey` that lays a plate, by id: what the ground of that frame takes its holes from
## (the world's land: plate_rects() with the defaults; a frame's surround: its own id and storey). Worked out on each call from the layout.
func plate_rects(frame: StringName = MapLayout.WORLD, storey: int = 0) -> Dictionary[String, Rect2]:
	var result: Dictionary[String, Rect2] = {}
	var map: MapLayout = layout()
	if map == null:
		return result
	for key: Variant in map.rooms:
		var id: String = str(key)
		if map.frame_of(id) != frame or map.storey_of(id) != storey:
			continue
		var rect: Rect2 = plate_rect(id)
		if rect.has_area():
			result[id] = rect
	return result

## Whether any cell is owned at all (the switch's state: false for MUME_SURFACE=off and for a land with no fine grid).
func owns_any() -> bool:
	return source == Source.FINE and surface != null and surface.owned_cells > 0

## One answer kept for each (layout version, key) of land_holds(): worked out once a room,
## from any thread (a room builds on a worker as the window draws it).
var _surface_mutex := Mutex.new()
var _surface_known: Dictionary = {}
var _surface_version: int = -1

func surface_answer(version: int, key: String, compute: Callable) -> bool:
	_surface_mutex.lock()
	if version != _surface_version:
		_surface_known = {}
		_surface_version = version
	var known: Variant = _surface_known.get(key)
	_surface_mutex.unlock()
	if known != null:
		return bool(known)
	var answer: bool = bool(compute.call())
	_surface_mutex.lock()
	if version == _surface_version:
		_surface_known[key] = answer
	_surface_mutex.unlock()
	return answer

## Whether the ground is the fine grid, which the near texture is cut from.
func has_grid() -> bool:
	return source == Source.FINE

func layout() -> MapLayout:
	return _layout.get_ref() as MapLayout if _layout != null else null

# --- The function ---------------------------------------------------------------------------------------------------

## How high the ground stands at (x, z), world units from cell (0, 0)'s middle (x = east * 16, z = -north * 16), in
## `frame`. On the storey asked (`storey`) for a frame with no land.
func at(x: float, z: float, frame: StringName = MapLayout.WORLD, storey: int = 0) -> float:
	if frame != MapLayout.WORLD:
		return _floor_at(x, z, frame, storey)
	return land_at_point(x, z)

## at() for a window-local point: `xz` from the window's origin cell, whose middle is (0, 0) (-Z is north).
func at_local(xz: Vector2, origin: Vector3i, frame: StringName = MapLayout.WORLD, storey: int = 0) -> float:
	return at(xz.x + origin.x * Grid.SIZE, xz.y - origin.y * Grid.SIZE, frame, storey)

## The ground at a cell's middle (the cell's own x and y): what land_at() was.
func at_cell(cell: Vector3i) -> float:
	return at(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)

## The ground at a cell's middle: the land's where it has land, else `fallback`'s (a test's surface), else at().
func cell_middle(cell: Vector2i, fallback: WorldSurfaceScript = null) -> float:
	return fallback.height_at(cell.x, cell.y) if fallback != null and not has_land() else at_cell(Vector3i(cell.x, cell.y, 0))

## The meta on a bridge's view and on its river's (BridgeArch.apply()): {"rise", "origin", "along", "length"} in the view's own frame.
const DECK_ARCH: StringName = &"deck_arch"

## The share of a bridge's rise at `t` along its deck: 0 at the ends and outside them, 1 at the middle (sin squared).
static func deck_profile(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	var s: float = sin(PI * t)
	return s * s

## How far a bridge's deck stands over its level at the world's `point`, by the DECK_ARCH record on `view`: 0 without one.
static func deck_lift(view: Node3D, point: Vector3) -> float:
	if view == null or not view.has_meta(DECK_ARCH):
		return 0.0
	var record: Dictionary = view.get_meta(DECK_ARCH)
	var length: float = float(record.get("length", 0.0))
	if length <= 0.0:
		return 0.0
	var from: Vector3 = view.global_transform.affine_inverse() * point - Vector3(record.get("origin", Vector3.ZERO))
	return float(record.get("rise", 0.0)) * deck_profile(from.dot(record.get("along", Vector3.RIGHT)) / length + 0.5)

# --- A room's own ground (ReliefHeight) -----------------------------------------------------------------------------
# `relief` is TerrainFacts.relief_of()'s array, `edge` its land_edge(), `local` a point in the room's own frame (east, south of its middle).
## How high the room's ground stands at `local` over its floor, eased down to the land at its edge.
static func room_ground_at(relief: PackedFloat32Array, edge: PackedFloat32Array, local: Vector2) -> float: return ReliefHeight.ground_height(relief, edge, local)
## room_ground_at() as the floor's mesh draws it at `at`: read at the corners of its triangle (RELIEF_STEP).
static func room_drawn_at(relief: PackedFloat32Array, edge: PackedFloat32Array, at: Vector2) -> float: return ReliefHeight.drawn_height(relief, edge, at)
## The room's ground at `local` before any easing to the land: its hills and its lift.
static func room_relief_at(relief: PackedFloat32Array, local: Vector2) -> float: return ReliefHeight.relief_height(relief, local)
## How far a raised room's ground stands off its floor at `local`, hills left out; the hills alone are room_hills_at().
static func room_lift_at(relief: PackedFloat32Array, local: Vector2) -> float: return ReliefHeight.lift_height(relief, local)
static func room_hills_at(relief: PackedFloat32Array, local: Vector2) -> float: return ReliefHeight.hill_height(relief, local)
## The floor worker's and the main thread's shared lines (RoomRelief.deferred_height()); whether a room's floor is the grid's
## (TerrainFacts.grid_floor()) and a grid edge read at `at` (grid_height()); a raised room's nine `raises` at `local` (MapElevation.lift_at()).
static func room_deferred_at(inputs: Array, at: Vector2) -> float: return RoomRelief.deferred_height(inputs, at)
static func room_on_grid(layout: MapLayout, id: String) -> bool: return TerrainFacts.grid_floor(layout, id)
static func grid_edge_at(edge: PackedFloat32Array, at: Vector2) -> float: return TerrainFacts.grid_height(edge, at)
static func raised_lift_at(raises: PackedFloat32Array, local: Vector2) -> float: return MapElevation.lift_at(raises, 0, local)
## The baked surface at a cell (WorldSurface.height_at()), its baked heights as a cache key; then the layout's elevation written, emptied, a ray met with its floor (LayoutLand).
static func surface_cell(surface: WorldSurfaceScript, x: int, y: int) -> float: return surface.height_at(x, y)
static func surface_stamp(surface: WorldSurfaceScript) -> int: return surface.baked_heights().get_instance_id()
static func write_elevation(layout: MapLayout, solved: Dictionary) -> void: LayoutLand.apply_elevation(layout, solved)
static func drop_elevation(layout: MapLayout) -> void: LayoutLand.clear_elevation(layout)
static func floor_ray(layout: MapLayout, active: StringName, start: Vector3, direction: Vector3, origin: Vector3i, room: String) -> Vector3: return LayoutLand.ray_floor(layout, active, start, direction, origin, room)

## The height of a quad of the grid's triangles at `f` (0 to 1 each way) in it: corners 00 north-west, 10 north-east, 01
## south-west, 11 south-east. An `even` quad (the sum of its north-west corner's indices even) is cut north-west to
## south-east (00-11), an odd one north-east to south-west (10-01), as WorldTerrain.ring_arrays() cuts the mesh and
## world_terrain.gdshader's tri_lerp() reads it.
static func triangle_height(h00: float, h10: float, h01: float, h11: float, f: Vector2, even: bool) -> float:
	if even:
		if f.x >= f.y:
			return h00 + f.x * (h10 - h00) + f.y * (h11 - h10)
		return h00 + f.y * (h01 - h00) + f.x * (h11 - h01)
	if f.x + f.y <= 1.0:
		return h00 + f.x * (h10 - h00) + f.y * (h01 - h00)
	return h11 + (1.0 - f.x) * (h01 - h11) + (1.0 - f.y) * (h10 - h11)

## The world frame's ground at (x, z): the triangles of the grid's points round it (FINE).
func land_at_point(x: float, z: float) -> float:
	match source:
		Source.NONE:
			return 0.0
		Source.SAMPLER:
			# Bilinear between the cells' middles: exact at a cell's middle.
			var cell_x: float = x / Grid.SIZE
			var cell_y: float = -z / Grid.SIZE
			var i0: int = floori(cell_x)
			var j0: int = floori(cell_y)
			var fx: float = cell_x - i0
			var fy: float = cell_y - j0
			if fx < 0.0001 and fy < 0.0001:
				return float(_sampler.call(i0, j0))
			if fx > 0.9999 and fy > 0.9999:
				return float(_sampler.call(i0 + 1, j0 + 1))
			var low: float = lerpf(float(_sampler.call(i0, j0)), float(_sampler.call(i0 + 1, j0)), fx)
			var high: float = lerpf(float(_sampler.call(i0, j0 + 1)), float(_sampler.call(i0 + 1, j0 + 1)), fx)
			return lerpf(low, high, fy)
	var east: float = x / Grid.SIZE
	var north: float = -z / Grid.SIZE
	var half: float = 0.5
	if east < _west - half or east > _west + _wide - half or north > _north + half or north < _north - _deep + 1 - half:
		return 0.0
	var per: float = float(_per)
	# Texel (i, j) stands at the cell coordinates west - 0.5 + (i + 0.5) / per, north + 0.5 - (j + 0.5) / per.
	var p := Vector2((east - (_west - half)) * per - 0.5, ((_north + half) - north) * per - 0.5)
	var corner: Vector2 = p.floor()
	var f: Vector2 = p - corner
	var x0: int = clampi(int(corner.x), 0, _wide * _per - 1)
	var y0: int = clampi(int(corner.y), 0, _deep * _per - 1)
	var x1: int = clampi(int(corner.x) + 1, 0, _wide * _per - 1)
	var y1: int = clampi(int(corner.y) + 1, 0, _deep * _per - 1)
	var h := PackedFloat32Array([_image.get_pixel(x0, y0).r, _image.get_pixel(x1, y0).r, _image.get_pixel(x0, y1).r, _image.get_pixel(x1, y1).r])
	var even: bool = ((int(corner.x) + int(corner.y)) & 1) == 0
	if _cuts != null:
		return split_height(h, cut_bits(x0, y0), cut_bits(x1, y0), cut_bits(x0, y1), f, even)
	return triangle_height(h[0], h[1], h[2], h[3], f, even)

## The cut bits of a point of the fine grid (cuts.bin): 1 a cut to the east, 2 to the south; 0 without cuts or off the grid.
func cut_bits(i: int, j: int) -> int:
	if _cuts == null or i < 0 or j < 0 or i >= _cuts.get_width() or j >= _cuts.get_height():
		return 0
	return int(roundf(_cuts.get_pixel(i, j).r * 255.0))

## The ground at `f` (0..1 east, 0..1 south) of a quad of the grid's points (h: 00 north-west, 10 north-east, 01 south-west, 11
## south-east) where cuts may cross it (the bits of its north-west, north-east and south-west points; bits 2-4 / 5-7 the crossing's place
## along the east / south edge, (q + 0.5) / 8). Its corners joined by edges no cut crosses make groups; the cut line runs between the
## crossings (a corner both of whose edges are cut is cut off by the line between them, two opposite cut edges by the line across),
## and a point takes its side's group: that group's corners weighted as the quad's bilinear weights, so the land is continuous along
## every edge with the next quad and the face is the line itself. A quad no cut splits: its triangles (triangle_height()).
## world_terrain.gdshader's split_height() is the same rule.
static func split_height(h: PackedFloat32Array, b00: int, b10: int, b01: int, f: Vector2, even: bool) -> float:
	var top: bool = (b00 & LandCodecs.CUT_EAST) != 0
	var bottom: bool = (b01 & LandCodecs.CUT_EAST) != 0
	var left: bool = (b00 & LandCodecs.CUT_SOUTH) != 0
	var right: bool = (b10 & LandCodecs.CUT_SOUTH) != 0
	if not (top or bottom or left or right):
		return triangle_height(h[0], h[1], h[2], h[3], f, even)
	var group := PackedInt32Array([0, 1, 2, 3])
	# Joining by the open edges, twice round so that a chain of three settles.
	for _pass: int in range(2):
		if not top:
			var g: int = mini(group[0], group[1]); group[0] = g; group[1] = g
		if not bottom:
			var g: int = mini(group[2], group[3]); group[2] = g; group[3] = g
		if not left:
			var g: int = mini(group[0], group[2]); group[0] = g; group[2] = g
		if not right:
			var g: int = mini(group[1], group[3]); group[1] = g; group[3] = g
	if group[0] == group[1] and group[1] == group[2] and group[2] == group[3]:
		return triangle_height(h[0], h[1], h[2], h[3], f, even)
	var ct := Vector2(LandCodecs.east_crossing(b00), 0.0)
	var cb := Vector2(LandCodecs.east_crossing(b01), 1.0)
	var cl := Vector2(0.0, LandCodecs.south_crossing(b00))
	var cr := Vector2(1.0, LandCodecs.south_crossing(b10))
	var region: int = -1
	if top and left and same_side(f, ct, cl, Vector2(0.0, 0.0)):
		region = group[0]
	elif top and right and same_side(f, ct, cr, Vector2(1.0, 0.0)):
		region = group[1]
	elif left and bottom and same_side(f, cl, cb, Vector2(0.0, 1.0)):
		region = group[2]
	elif right and bottom and same_side(f, cr, cb, Vector2(1.0, 1.0)):
		region = group[3]
	elif top and bottom and not left and not right:
		region = group[0] if same_side(f, ct, cb, Vector2(0.0, 0.0)) else group[1]
	elif left and right and not top and not bottom:
		region = group[0] if same_side(f, cl, cr, Vector2(0.0, 0.0)) else group[2]
	else:
		var iso: Array[bool] = [top and left, top and right, left and bottom, right and bottom]
		for c: int in range(4):
			if not iso[c]:
				region = group[c]
		if region < 0:
			var lowest: float = INF
			for c: int in range(4):
				if h[c] < lowest:
					lowest = h[c]
					region = group[c]
	var w: Array[float] = [(1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y]
	var total: float = 0.0
	var sum: float = 0.0
	for c: int in range(4):
		if group[c] == region:
			total += w[c]
			sum += w[c] * h[c]
	if total < 1e-6:
		for c: int in range(4):
			if group[c] == region:
				return h[c]
	return sum / total

## Whether `p` lies on the same side of the line a-b as `c` (on the line: with c).
static func same_side(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d: Vector2 = b - a
	return (d.x * (p.y - a.y) - d.y * (p.x - a.x)) * (d.x * (c.y - a.y) - d.y * (c.x - a.x)) >= 0.0

# --- Ring 0's cliffs as drawn (world_terrain.gdshader's ring0_snap()) ------------------------------------------------
# Ring 0's vertices stand RING0_STEP apart (WorldTerrain.FINEST / RING0_SUB) and a cut's line crosses a lattice edge at (q + 0.5) / 8
# of it, never on a vertex: at() steps on the line, but a mesh with its vertices where they were made joins the two sides across the
# small quad the line crosses, a slope half a unit wide (2026-10-19, "Why things float", cause B). So a vertex of a small quad a cut
# line with a step crosses stands ON the line, at its own side's height there: every small quad the line crosses has its corners on
# the line, and the face is vertical. ring0_vertex() is the shader's rule, drawn_ring0() the mesh it makes.

## Ring 0's vertex spacing (WorldTerrain.FINEST / RING0_SUB), and how far a vertex goes to the end its lines share (a small quad's
## diagonal): farther, it takes its nearest line's nearest point.
const RING0_STEP: float = 0.5
const RING0_REACH: float = 0.7072
## How far either side of a cut line its two heights are read, as a share of the lattice quad.
const SIDE_READ: float = 0.005

## The texel indices of the lattice quad's north-west point under world (x, z) (the quad land_at_point() reads there), unclamped.
func quad_index(x: float, z: float) -> Vector2:
	var per: float = float(_per)
	return Vector2((x / Grid.SIZE - (_west - 0.5)) * per - 0.5, ((_north + 0.5) + z / Grid.SIZE) * per - 0.5)

## The world (x, z) of texel (i, j) of the fine grid.
func texel_xz(i: int, j: int) -> Vector2:
	var per: float = float(_per)
	return Vector2(((i + 0.5) / per + _west - 0.5) * Grid.SIZE, -((_north + 0.5) - (j + 0.5) / per) * Grid.SIZE)

## The cut lines of lattice quad (i, j) that have a step (the two sides' heights differ), as [a, b] in world (x, z): the line round
## each corner both of whose edges are cut, else the line across two opposite cut edges (split_height()'s regions).
func quad_cut_lines(i: int, j: int) -> Array:
	var b00: int = cut_bits(i, j)
	var b10: int = cut_bits(i + 1, j)
	var b01: int = cut_bits(i, j + 1)
	var top: bool = (b00 & LandCodecs.CUT_EAST) != 0
	var bottom: bool = (b01 & LandCodecs.CUT_EAST) != 0
	var left: bool = (b00 & LandCodecs.CUT_SOUTH) != 0
	var right: bool = (b10 & LandCodecs.CUT_SOUTH) != 0
	if not (top or bottom or left or right):
		return []
	var ct := Vector2(LandCodecs.east_crossing(b00), 0.0)
	var cb := Vector2(LandCodecs.east_crossing(b01), 1.0)
	var cl := Vector2(0.0, LandCodecs.south_crossing(b00))
	var cr := Vector2(1.0, LandCodecs.south_crossing(b10))
	var lines: Array = []
	if top and left: lines.append([ct, cl])
	if top and right: lines.append([ct, cr])
	if left and bottom: lines.append([cl, cb])
	if right and bottom: lines.append([cr, cb])
	if lines.is_empty() and top and bottom: lines.append([ct, cb])
	if lines.is_empty() and left and right: lines.append([cl, cr])
	var w: int = _image.get_width()
	var d: int = _image.get_height()
	var h := PackedFloat32Array([_image.get_pixel(clampi(i, 0, w - 1), clampi(j, 0, d - 1)).r, _image.get_pixel(clampi(i + 1, 0, w - 1), clampi(j, 0, d - 1)).r,
		_image.get_pixel(clampi(i, 0, w - 1), clampi(j + 1, 0, d - 1)).r, _image.get_pixel(clampi(i + 1, 0, w - 1), clampi(j + 1, 0, d - 1)).r])
	var even: bool = ((i + j) & 1) == 0
	var corner: Vector2 = texel_xz(i, j)
	var size: float = Grid.SIZE / float(_per)
	var result: Array = []
	for line: Array in lines:
		var a: Vector2 = line[0]
		var b: Vector2 = line[1]
		var mid: Vector2 = (a + b) * 0.5
		var n: Vector2 = (b - a).orthogonal().normalized() * SIDE_READ
		var one: float = split_height(h, b00, b10, b01, (mid + n).clamp(Vector2.ZERO, Vector2.ONE), even)
		var other: float = split_height(h, b00, b10, b01, (mid - n).clamp(Vector2.ZERO, Vector2.ONE), even)
		if absf(one - other) > 0.01:
			result.append([corner + a * size, corner + b * size])
	return result

## Where ring 0 draws its vertex made at world (x, z), and how high: Vector3(x, height, z). The cut lines with a step that cross one
## of the small quads round the vertex (each in its lattice quad) take it onto them: one line, the vertex's nearest point of it; more,
## the end they share (a polyline's joint on a lattice edge, or the corner lines' meeting), else the nearest. Its height is its own
## side's, read just off the line toward where it was made. No such line: where it was made, at at(). world_terrain.gdshader's
## ring0_snap() and ring0_height(). `snap` false: where it was made (the mesh before 2026-10-19).
func ring0_vertex(x: float, z: float, snap: bool = true) -> Vector3:
	if not snap:
		return Vector3(x, land_at_point(x, z), z)
	var q: Vector2 = quad_index(x, z)
	var xs: Array[int] = [floori(q.x + 1e-4)]
	var zs: Array[int] = [floori(q.y + 1e-4)]
	if absf(q.x - roundf(q.x)) < 1e-4:
		xs.append(xs[0] - 1)
	if absf(q.y - roundf(q.y)) < 1e-4:
		zs.append(zs[0] - 1)
	var v := Vector2(x, z)
	var size: float = Grid.SIZE / float(_per)
	var count: int = 0
	var ends: Array[Vector2] = []
	var keep: Array[bool] = [true, true]
	var best: float = INF
	var nearest := v
	for i: int in xs:
		for j: int in zs:
			var corner: Vector2 = texel_xz(i, j)
			var low := Vector2(maxf(v.x - RING0_STEP, corner.x), maxf(v.y - RING0_STEP, corner.y))
			var high := Vector2(minf(v.x + RING0_STEP, corner.x + size), minf(v.y + RING0_STEP, corner.y + size))
			for line: Array in quad_cut_lines(i, j):
				var a: Vector2 = line[0]
				var b: Vector2 = line[1]
				if not segment_meets_rect(a, b, low, high):
					continue
				if count == 0:
					ends = [a, b]
				else:
					for e: int in range(2):
						keep[e] = keep[e] and (ends[e].distance_to(a) < 1e-3 or ends[e].distance_to(b) < 1e-3)
				count += 1
				var p: Vector2 = Geometry2D.get_closest_point_to_segment(v, a, b)
				if v.distance_to(p) < best:
					best = v.distance_to(p)
					nearest = p
	if count == 0:
		return Vector3(x, land_at_point(x, z), z)
	var on: Vector2 = nearest
	if count > 1 and keep[0] and v.distance_to(ends[0]) <= RING0_REACH:
		on = ends[0]
	elif count > 1 and keep[1] and v.distance_to(ends[1]) <= RING0_REACH:
		on = ends[1]
	var read: Vector2 = on + (v - on).normalized() * 1e-3 if v.distance_to(on) > 1e-5 else v
	return Vector3(on.x, land_at_point(read.x, read.y), on.y)

## Whether the segment a-b meets the rectangle low-high (edges included): Liang-Barsky.
static func segment_meets_rect(a: Vector2, b: Vector2, low: Vector2, high: Vector2) -> bool:
	var t0: float = 0.0
	var t1: float = 1.0
	var d: Vector2 = b - a
	for axis: int in range(2):
		var start: float = a[axis]
		var step: float = d[axis]
		if absf(step) < 1e-9:
			if start < low[axis] - 1e-6 or start > high[axis] + 1e-6:
				return false
			continue
		var ta: float = (low[axis] - 1e-6 - start) / step
		var tb: float = (high[axis] + 1e-6 - start) / step
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
		if t0 > t1:
			return false
	return true

## The height ring 0's mesh draws at world (x, z): its small quads' triangles (WorldTerrain.ring0_arrays(), each cut along its lattice
## quad's diagonal) with their vertices where ring0_vertex() stands them, the land's `base` and footprints left out. NAN where only a
## face (a triangle seen edge on) is over the point. Where folds put two triangles over it, the one nearer at().
## `snap` false: the vertices where they were made (the mesh before 2026-10-19).
func drawn_ring0(x: float, z: float, snap: bool = true) -> float:
	if ring0_tiled:
		return drawn_tiled(x, z, snap)
	var g := Vector2(floorf((x - 1.0) / RING0_STEP), floorf((z - 1.0) / RING0_STEP))
	var best: float = NAN
	var target: float = land_at_point(x, z)
	var cache: Dictionary = {}
	for dj: int in range(-2, 3):
		for di: int in range(-2, 3):
			var c := Vector2(g.x + di, g.y + dj)
			var corners: Array[Vector3] = []
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var key: Vector2 = c + k
				if not cache.has(key):
					cache[key] = ring0_vertex(1.0 + key.x * RING0_STEP, 1.0 + key.y * RING0_STEP, snap)
				corners.append(cache[key])
			# The small quad's lattice quad's parity (WorldTerrain.ring0_arrays()).
			var centre := Vector2(1.0 + (c.x + 0.5) * RING0_STEP, 1.0 + (c.y + 0.5) * RING0_STEP)
			var lq: Vector2 = quad_index(centre.x, centre.y).floor()
			var tris: Array = [[0, 1, 3], [0, 3, 2]] if ((int(lq.x) + int(lq.y)) & 1) == 0 else [[0, 1, 2], [1, 3, 2]]
			for tri: Array in tris:
				var h: float = _in_triangle(corners[tri[0]], corners[tri[1]], corners[tri[2]], Vector2(x, z))
				if not is_nan(h) and (is_nan(best) or absf(h - target) < absf(best - target)):
					best = h
	return best

## Whether lattice quad (i, j) of the fine grid is cut: one of its four edges (Ring0Tiles.tile_cuts()).
func quad_cut(i: int, j: int) -> bool:
	return (cut_bits(i, j) & 3) != 0 or (cut_bits(i, j + 1) & 1) != 0 or (cut_bits(i + 1, j) & 2) != 0

## Whether ring 0's tiles cut lattice quad (i, j) 4x4: it or one of its eight neighbours is cut (Ring0Tiles.tile_cuts(); FIX.268:
## a wandering cut's face leans into the quads beside it, and the lattice's two triangles there missed at() by up to 20).
func quad_refined(i: int, j: int) -> bool:
	for dj: int in range(-1, 2):
		for di: int in range(-1, 2):
			if quad_cut(i + di, j + dj):
				return true
	return false

## drawn_ring0() for ring 0 drawn as tiles (Ring0Tiles.tile_arrays()): the lattice quads round (x, z), each the lattice's
## two triangles where neither it nor a neighbour is cut (quad_refined()), else its 4x4 cut with the points of an edge whose quad beyond is uncut folded to
## an end of it (Ring0Tiles.folded(), the same rule), the vertices where ring0_vertex() stands them.
func drawn_tiled(x: float, z: float, snap: bool = true) -> float:
	var best: float = NAN
	var target: float = land_at_point(x, z)
	var size: float = Grid.SIZE / float(_per)
	var step: float = size / 4.0
	var here: Vector2 = quad_index(x, z).floor()
	var cache: Dictionary = {}
	# quad_refined() of the 5 x 5 quads round (x, z) from the 7 x 7 quads' own cuts, each read once
	var own := PackedByteArray()
	own.resize(49)
	for oj: int in range(7):
		for oi: int in range(7):
			own[oj * 7 + oi] = 1 if quad_cut(int(here.x) + oi - 3, int(here.y) + oj - 3) else 0
	var refined := PackedByteArray()
	refined.resize(25)
	for rj: int in range(5):
		for ri: int in range(5):
			var any: int = 0
			for dj: int in range(3):
				for di: int in range(3):
					any |= own[(rj + dj) * 7 + ri + di]
			refined[rj * 5 + ri] = any
	for dj: int in range(-1, 2):
		for di: int in range(-1, 2):
			var i: int = int(here.x) + di
			var j: int = int(here.y) + dj
			var corner: Vector2 = texel_xz(i, j)
			var even: bool = ((i + j) & 1) == 0
			var tris: Array = []
			var at: int = (dj + 2) * 5 + di + 2
			if refined[at] == 0:
				var points: Array[Vector2] = [corner, corner + Vector2(size, 0.0), corner + Vector2(0.0, size), corner + Vector2(size, size)]
				tris = [[points[0], points[1], points[3]], [points[0], points[3], points[2]]] if even \
					else [[points[0], points[1], points[2]], [points[1], points[3], points[2]]]
			else:
				var open := [refined[at - 5] == 0, refined[at + 5] == 0, refined[at - 1] == 0, refined[at + 1] == 0]
				for sj: int in range(4):
					for si: int in range(4):
						var a: Vector2i = _tile_folded(si, sj, even, open)
						var b: Vector2i = _tile_folded(si + 1, sj, even, open)
						var c: Vector2i = _tile_folded(si, sj + 1, even, open)
						var d: Vector2i = _tile_folded(si + 1, sj + 1, even, open)
						for tri: Array in ([[a, b, d], [a, d, c]] if even else [[a, b, c], [b, d, c]]):
							if tri[0] != tri[1] and tri[1] != tri[2] and tri[0] != tri[2]:
								tris.append([corner + Vector2(tri[0]) * step, corner + Vector2(tri[1]) * step, corner + Vector2(tri[2]) * step])
			for tri: Array in tris:
				var made: Array[Vector3] = []
				for p: Vector2 in tri:
					if not cache.has(p):
						cache[p] = ring0_vertex(p.x, p.y, snap)
					made.append(cache[p])
				var h: float = _in_triangle(made[0], made[1], made[2], Vector2(x, z))
				if not is_nan(h) and (is_nan(best) or absf(h - target) < absf(best - target)):
					best = h
	return best

## Ring0Tiles.folded() for a point (si, sj) of a cut quad, `open` its north, south, west and east edges' quads uncut.
static func _tile_folded(si: int, sj: int, even: bool, open: Array) -> Vector2i:
	if ((si == 0 or si == 4) and (sj == 0 or sj == 4)) or (si > 0 and si < 4 and sj > 0 and sj < 4):
		return Vector2i(si, sj)
	if sj == 0:
		return Vector2i(0 if even else 4, 0) if open[0] else Vector2i(si, sj)
	if sj == 4:
		return Vector2i(0 if even else 4, 4) if open[1] else Vector2i(si, sj)
	if si == 0:
		return Vector2i(0, 0) if open[2] else Vector2i(si, sj)
	return Vector2i(4, 0) if open[3] else Vector2i(si, sj)

## drawn_ring0() where a cut line may have moved ring 0's vertices round (x, z) (a cut bit in the lattice quads within a small quad's
## reach), else at() itself, which ring 0's half-unit triangles draw to within the grid's bilinear bend. The base and footprints left
## out, as drawn_ring0(). What LandHeight.drawn_at() stands the walker on (BUGHUNT 1.3: it read the 2-unit lattice and no cuts, and
## at 8418 stood 21.56 where the face is drawn at 24.78).
func ring0_at(x: float, z: float) -> float:
	if _cuts != null:
		# A vertex moves at most RING0_REACH, so only a small quad within that and a step of the point can draw it moved.
		var reach: float = RING0_STEP + RING0_REACH
		var low: Vector2 = quad_index(x - reach, z - reach).floor()
		var high: Vector2 = quad_index(x + reach, z + reach).floor()
		# A quad's cuts are the bits of its own point and its east and south neighbours (quad_cut_lines()).
		for j: int in range(int(low.y), int(high.y) + 2):
			for i: int in range(int(low.x), int(high.x) + 2):
				if cut_bits(i, j) & 3 != 0:
					var drawn: float = drawn_ring0(x, z)
					return drawn if not is_nan(drawn) else land_at_point(x, z)
	return land_at_point(x, z)

static func _in_triangle(a: Vector3, b: Vector3, c: Vector3, at: Vector2) -> float:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(at.x - a.x, at.y - a.z)
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-6:
		return NAN
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var w: float = (v0.x * v2.y - v2.x * v0.y) / den
	if u < -1e-5 or w < -1e-5 or u + w > 1.0 + 1e-5:
		return NAN
	return a.y + u * (b.y - a.y) + w * (c.y - a.y)

## at() on a square lattice: `count` x `count` points `step` apart from (x, z) = `origin`, east and south, row by row
## from the north-west one. The points of the grid round it are read once, not four times a point (a floor's mesh).
func lattice(origin: Vector2, step: float, count: int) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(count * count)
	if source != Source.FINE:
		for j: int in range(count):
			for i: int in range(count):
				result[j * count + i] = land_at_point(origin.x + i * step, origin.y + j * step)
		return result
	var per: float = float(_per)
	var last_x: int = _wide * _per - 1
	var last_y: int = _deep * _per - 1
	# Each column's and row's two texels and weight; the patch is the texels between the least and the most.
	var cx0 := PackedInt32Array()
	var cxf := PackedFloat32Array()
	var ry0 := PackedInt32Array()
	var ryf := PackedFloat32Array()
	var inside_x := PackedByteArray()
	var inside_y := PackedByteArray()
	for k: int in range(count):
		var east: float = (origin.x + k * step) / Grid.SIZE
		var px: float = (east - (_west - 0.5)) * per - 0.5
		cx0.append(floori(px))
		cxf.append(px - floorf(px))
		inside_x.append(1 if east >= _west - 0.5 and east <= _west + _wide - 0.5 else 0)
		var north: float = -(origin.y + k * step) / Grid.SIZE
		var py: float = ((_north + 0.5) - north) * per - 0.5
		ry0.append(floori(py))
		ryf.append(py - floorf(py))
		inside_y.append(1 if north <= _north + 0.5 and north >= _north - _deep + 0.5 else 0)
	var min_x: int = clampi(cx0[0], 0, last_x)
	var max_x: int = clampi(cx0[count - 1] + 1, 0, last_x)
	var min_y: int = clampi(ry0[0], 0, last_y)
	var max_y: int = clampi(ry0[count - 1] + 1, 0, last_y)
	var patch_w: int = max_x - min_x + 1
	var patch := PackedFloat32Array()
	patch.resize(patch_w * (max_y - min_y + 1))
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			patch[(y - min_y) * patch_w + (x - min_x)] = _image.get_pixel(x, y).r
	for j: int in range(count):
		var y0: int = clampi(ry0[j], 0, last_y) - min_y
		var y1: int = clampi(ry0[j] + 1, 0, last_y) - min_y
		for i: int in range(count):
			if inside_x[i] == 0 or inside_y[j] == 0:
				result[j * count + i] = 0.0
				continue
			var x0: int = clampi(cx0[i], 0, last_x) - min_x
			var x1: int = clampi(cx0[i] + 1, 0, last_x) - min_x
			var q := PackedFloat32Array([patch[y0 * patch_w + x0], patch[y0 * patch_w + x1], patch[y1 * patch_w + x0], patch[y1 * patch_w + x1]])
			var even_q: bool = ((cx0[i] + ry0[j]) & 1) == 0
			if _cuts != null:
				var gx: int = x0 + min_x
				var gy: int = y0 + min_y
				result[j * count + i] = split_height(q, cut_bits(gx, gy), cut_bits(x1 + min_x, gy), cut_bits(gx, y1 + min_y), Vector2(cxf[i], ryf[j]), even_q)
				continue
			result[j * count + i] = triangle_height(q[0], q[1], q[2], q[3], Vector2(cxf[i], ryf[j]), even_q)
	return result

## The floor of the room whose rectangle holds (x, z) on `storey` in a frame with no land: NAN where none does.
func _floor_at(x: float, z: float, frame: StringName, storey: int) -> float:
	var map: MapLayout = layout()
	if map == null:
		return NAN
	var point := Vector2(x / Grid.SIZE, -z / Grid.SIZE)
	for id: String in SpaceNesting.members_of(map, frame):
		if map.frame_of(id) == frame and map.storey_of(id) == storey and map.rect_of(id).has_point(point):
			return room_floor(id)
	return NAN

# --- Floors ---------------------------------------------------------------------------------------------------------
# The rooms' heights (the refactor of 2026-10-17, part B): every floor, raising, band and edge point is read here, and
# nowhere else (tests/architecture_smoke.gd's height_source check). The layout keeps only the data the spaces' solve and
# the miniatures' seating wrote (MapLayout.lifted.lifts, land.elevation); what a room's floor IS is said only here (FIX.366: LayoutLand.baked_floor()).

## A world-frame room's floor from the grid and heights.json (SPEC section 2): the bake's fixed floor where the grid does not hold the room (a
## bridge's deck: heights.json `fixed`; a room atop a gem: its socket's), at its middle on storey 0, heights.json's floor off it. NAN where none.
func baked_floor(id: String) -> float:
	if source != Source.FINE:
		return NAN
	var map: MapLayout = layout()
	if map == null or map.frame_of(id) != MapLayout.WORLD:
		return NAN
	var fixed: Variant = surface.room_fixed.get(id) if surface != null else null
	if fixed is Dictionary and (fixed as Dictionary).has("floor"):
		return float((fixed as Dictionary)["floor"])
	if surface != null and not is_nan(surface.atop_floor(id)):     # on the gem's floor over its bed (FEAT.287: the land is the bed, under it)
		return surface.atop_floor(id)
	if surface != null and surface.water_decks.has(id):     # a dock's or pier's deck (FIX.481: at the bed under it, 709 stood under its water)
		return float(surface.water_decks[id])
	if map.storey_of(id) == 0:
		# A room of water stands at its reach's level: the land under it is the bed the bake let down (water.json).
		var level: float = reach_level(id)
		if not is_nan(level):
			return level
		var middle: Vector2 = map.rect_of(id).get_center()
		return at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
	# The bake's entry for a room off storey 0 names its storey; one without ({"floor", "sides", ...}) is of a room the layout has since put
	# on another storey (RoomPositions.place_cellars(): 761 Dank Grove under 610), off the land at its new cell until the bake reads the move.
	var entry: Variant = surface.room_heights.get(id) if surface != null else null
	if entry is Dictionary and (entry as Dictionary).has("floor") and int((entry as Dictionary).get("storey", 0)) == map.storey_of(id):
		return float((entry as Dictionary)["floor"])
	return NAN

## Whether the bake carved room `id`'s bed at wading depth for a room the game wades (water.json `waded`, MapTerrain.waded()).
func waded(id: String) -> bool:
	return surface != null and source == Source.FINE and surface.water_waded.has(id)

## The level of the reach a room of water belongs to (water.json `rooms`, WorldSurface.water_level_of()): its floor, the water's
## surface; NAN for any other room, and without the fine grid.
func reach_level(id: String) -> float:
	if surface == null or source != Source.FINE:
		return NAN
	return surface.water_level_of(id)

## The reach a room of water belongs to (water.json `rooms`: one body of water, its level its rooms' floor), 0 for any other room
## and without the fine grid. Two rooms of one reach are swum between (GroundWays.plan()).
func reach_of(id: String) -> int:
	if surface == null or source != Source.FINE:
		return 0
	return int(surface.water_rooms.get(id, 0))

## baked_floor() off the room's storey (room_floor()'s terms: the callers add a storey's LEVEL_HEIGHT themselves), NAN
## where the bake does not say, and for a room of a miniature, which stands where its miniature does.
func fine_floor(id: String) -> float:
	if source != Source.FINE:
		return NAN
	var map: MapLayout = layout()
	if map == null or (map.realised(id) and not baked_land_room(id)):
		return NAN
	var drawn: float = baked_floor(id)
	if is_nan(drawn):
		return NAN
	var storey: int = map.storey_of(id)
	return drawn - storey * Grid.LEVEL_HEIGHT if storey != 0 else drawn

## The ground under a room of the world's frame at the middle of its rectangle (at()); 0 for a room of another frame,
## whose frame stands on the land as a whole, and without land.
func land_under(id: String) -> float:
	var map: MapLayout = layout()
	if map == null or not has_land() or map.frame_of(id) != MapLayout.WORLD:
		return 0.0
	var middle: Vector2 = map.rect_of(id).get_center()
	return at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)

## How high the ground stands under a room, off the floor of its level: the bake's floor, a miniature's room's ground
## (its baked floor less its lift), else the land at its middle. The part of room_floor() that is not raise_of().
func ground_under(id: String) -> float:
	var drawn: float = fine_floor(id)
	if not is_nan(drawn):
		return drawn
	var stood: float = SpaceGround.seated_floor(self, LayoutLand.baked_floor(self, id), id)
	return land_under(id) if is_nan(stood) else stood - raise_of(id)

## THE room's stand height, off its storey's level: the bake's floor for the world and a miniature's rooms (LayoutLand.baked_floor()), else
## the land under it and its own raising (a raised room of an instance).
func room_floor(id: String) -> float:
	var drawn: float = fine_floor(id)
	if not is_nan(drawn):
		return drawn
	var map: MapLayout = layout()
	if map == null:
		return 0.0
	var stood: float = SpaceGround.seated_floor(self, LayoutLand.baked_floor(self, id), id)
	return land_under(id) + raise_of(id) if is_nan(stood) else stood

## room_floor() with the storey's level: the height a figure stands at in the room's frame.
func stand_height(id: String) -> float:
	var map: MapLayout = layout()
	return room_floor(id) + (map.storey_of(id) * Grid.LEVEL_HEIGHT if map != null else 0.0)

## How much higher room a's floor stands than b's.
func floor_gap(a: String, b: String) -> float:
	return room_floor(a) - room_floor(b)

## How far a room stands off its level by the spaces' solve, in room units (a raised or sunk room of an instance, a
## miniature's storey band); 0 for a room the bake stands.
func raise_of(id: String) -> float:
	if not is_nan(fine_floor(id)):
		return 0.0
	var map: MapLayout = layout()
	if map == null:
		return 0.0
	if not map.lifted.lifts.is_empty() and map.lifted.lifts.has(id):
		return map.lifted.lifts[id]
	if map.land.elevation.is_empty():
		return 0.0
	return map.land.elevation.get(id, 0.0)

## How far a room stands off the floor its storey band starts from in the frame drawn (a miniature's storey, a perch
## over its foot), 0 for any other room. Two rooms stand beside each other only on one band (same_band()).
func band_lift(id: String) -> float:
	var map: MapLayout = layout()
	return map.lifted.lifts.get(id, 0.0) if map != null and not map.lifted.lifts.is_empty() else 0.0

## Whether two rooms stand on one band of their storey: their lifts within half a storey of the smaller, at its scale.
func same_band(a: String, b: String) -> bool:
	var map: MapLayout = layout()
	if map == null or map.lifted.lifts.is_empty():
		return true
	var la: float = map.lifted.lifts.get(a, 0.0)
	var lb: float = map.lifted.lifts.get(b, 0.0)
	if la == lb:
		return true
	return absf(la - lb) < Grid.LEVEL_HEIGHT * 0.5 * minf(map.scale_of(a), map.scale_of(b))

## How high a room of an open space stands over its miniature's entrance where it is drawn (band_lift()); 0 otherwise.
func open_lift(id: String) -> float:
	var map: MapLayout = layout()
	if map == null or not map.in_open_space(id):
		return 0.0
	return band_lift(id)

## How far a room of a miniature stands over the miniature's entrance in the space's own units, as the spaces' solve
## raised it; 0 for any other room (was RectIndex.open_lift()).
func entrance_lift(id: String) -> float:
	var map: MapLayout = layout()
	if map == null:
		return 0.0
	var space: StringName = map.space_of(id)
	if space == MapLayout.WORLD or not map.frames.spaces.has(space) \
			or not (bool(map.frames.spaces[space].get("open", false)) or map.miniature_space(space)):
		return 0.0
	var in_town: bool = map.drawn_frame(map.frames.spaces[space]["parent"]) != MapLayout.WORLD
	return relative_elevation(map, id, in_town) - relative_elevation(map, SpaceEntries.front_into(map.frames.spaces[space]), in_town)

## A room's elevation as a miniature's rooms are raised over each other. In a town's frame (`in_town`) a hand line is the
## room's own floor in that frame, kept by Storeys.frame_hand_floors(), so it raises no other room of its building.
func relative_elevation(map: MapLayout, id: String, in_town: bool) -> float:
	if in_town and str(map.elevation_record(id).get("origin", "")) == "hand":
		return 0.0
	return float(map.land.elevation.get(id, 0.0))

## How far inside its rectangle a way's end stands in a room the land does not hold (a built floor, a space's room), in
## units, and inside the stand area's rim in one it does (the bake's plate, surface.json).
const EDGE_INSET: float = 3.0
const RIM_INSET: float = 0.3

## Where a way leaves room `id` toward `target` (a room id; "" for the middle of `side`, Grid.SIDES: 0 west, 1 north,
## 2 east, 3 south), in world units of the room's frame, on the ground: from the room's middle toward the target, at the
## rim of its stand area where the land holds the room (the bake's plate, RoomGround), EDGE_INSET inside its rectangle
## otherwise; at() there where the land holds the room, its stand height otherwise. The two ends of a way between two
## rooms are their edge points facing each other (GroundWays).
func edge_point(id: String, side: int, target: String = "") -> Vector3:
	var map: MapLayout = layout()
	if map == null:
		return Vector3.ZERO
	var rect: Rect2 = map.rect_of(id)
	var middle: Vector2 = rect.get_center()
	var offset := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) if side >= 0 and side < 4 else Vector2.ZERO
	var toward: Vector2 = map.rect_of(target).get_center() - middle if not target.is_empty() and map.rooms.has(target) else offset
	if toward.length() < 0.0001:
		toward = offset if offset != Vector2.ZERO else Vector2.RIGHT
	var heading: Vector2 = toward.normalized()
	# Out to the rectangle's edge along the heading, in units.
	var reach: float = INF
	if absf(heading.x) > 0.0001:
		reach = minf(reach, rect.size.x * 0.5 / absf(heading.x))
	if absf(heading.y) > 0.0001:
		reach = minf(reach, rect.size.y * 0.5 / absf(heading.y))
	reach *= Grid.SIZE
	var land: bool = land_holds(id)
	var from: Vector2 = middle * Grid.SIZE
	if land:
		var plate: Variant = surface.plates.get(id) if surface != null else null
		if plate is Dictionary and (plate as Dictionary).has("rim") and (plate as Dictionary).has("c") and ((plate as Dictionary)["rim"] as Array).size() == PlateRim.BEARINGS:
			var radii: Array = (plate as Dictionary)["rim"]
			var centre: Array = (plate as Dictionary)["c"]
			from = Vector2(float(centre[0]), float(centre[1])) * Grid.SIZE
			var rim: float = PlateRim.radius_toward(PackedFloat32Array(radii), heading.angle())
			reach = minf(reach - RIM_INSET, rim - RIM_INSET)
		else:
			reach -= EDGE_INSET
	else:
		reach -= EDGE_INSET
	var point: Vector2 = from + heading * maxf(reach, 0.0)
	var x: float = point.x
	var z: float = -point.y
	return Vector3(x, at(x, z) if land else stand_height(id), z)

## Whether the bake gives the room a floor of its own that the grid does not hold (a bridge's deck: heights.json `fixed`).
func is_fixed(id: String) -> bool:
	return surface != null and surface.room_fixed.has(id)

## How far the middle of the deck of bridge `id` rises over its ends, 0 for a level deck and every other room: the bake's verdict
## (heights.json `fixed[id].arch`, bake/settle.py arch_verdicts() on the final land, BAKE.5): a deck held at a bank that
## cannot rise and short of its clearance over the river arches until it clears it (BridgeArch draws the deck so and gives the
## walk its height); its ends stay on the roads.
func deck_arch(id: String) -> float:
	var fixed: Variant = surface.room_fixed.get(id) if surface != null else null
	return float((fixed as Dictionary).get("arch", 0.0)) if fixed is Dictionary else 0.0

## The highest water surface (water.bin's reaches) within `reach` world units of (x, z), world frame; NAN where there is none or no fine grid.
func water_near(x: float, z: float, reach: float) -> float:
	if surface == null or source != Source.FINE or surface.water_chunks.is_empty():
		return NAN
	var per: float = float(_per)
	var ci: int = roundi((x / Grid.SIZE - (_west - 0.5)) * per - 0.5)
	var cj: int = roundi(((_north + 0.5) + z / Grid.SIZE) * per - 0.5)
	var r: int = ceili(reach / (Grid.SIZE / per))
	return surface.water_level_in(ci - r, ci + r, cj - r, cj + r)

## The drawn water at a deck's middle (water.bin, the one level the bake decided); NAN where there is none, and without the fine grid.
func deck_water_of(id: String) -> float:
	var map: MapLayout = layout()
	if map == null or map.frame_of(id) != MapLayout.WORLD:
		return NAN
	var middle: Vector2 = map.rect_of(id).get_center()
	return water_near(middle.x * Grid.SIZE, -middle.y * Grid.SIZE, DECK_WATER_REACH)

# --- In a built room ---

## The terrains of water a body swims in (MapPresentation.water_kind() "swim"), stood in at the water's surface (in_room()).
const SWUM_TERRAINS: Array[String] = ["WATER", "RAPIDS"]

## How high the ground stands under `local` in `room`, for anything that has to stand on it: the
## room's props and the people in it. Level ground, and a room that is not a map room, give 0.
## As the floor's mesh draws it (room_drawn_at()): room_ground_at() between its points.
## Once the floor's mesh has its surface, read off the grid it was laid on (grid_height(), the mesh's own points, the
## lines its holes add included); before that, while a worker makes its arrays, as that grid will read
## (deferred_height(), from the arguments the worker has), so a room built in steps stands on what it will be laid on.
##
## The one ground under a point of a room, for placing, walking and tests alike: a cave shell's own floor where the room draws one
## (CaveRoomField, attached by the game's drawing only, so the bake's steps never see one), else the floor or land below.
## GroundHeight.in_room() was a second query beside this one; tests read this one while placement read that (FIX.792).
static func in_room(room: Node, local: Vector3) -> float:
	var field: CaveRoomField = CaveRoomField.of(room)
	if field != null:
		return field.floor_at(local.x, local.z)
	var drawn: float = drawn_in_room(room, local)
	var swum: float = swum_level(room, local)
	return maxf(drawn, swum) if not is_nan(swum) else drawn

## The ground in_room() reads before the water: the land where the view holds its catalogue or the land it kept (KEPT_LAND),
## else its floor's grid. A view lets go of its catalogue once built (MapRoomView), and figures then stood on the old relief
## off the land (BUGHUNT-2026-10-19 1.1).
static func drawn_in_room(room: Node, local: Vector3) -> float:
	if room == null:
		return 0.0
	# A room the surface owns stands on the land itself: GroundHeight.at() under the point, off the room's floor.
	if room.get("surfaced") == true and room.get("_catalogue") != null:
		var layout: MapLayout = (room.get("_catalogue") as MapCatalogue).layout
		var placed: Transform3D = RectIndex.room_transform(layout, str(room.get("id")))
		var world: Vector3 = placed * Vector3(local.x, 0.0, local.z)
		return layout.ground.at(world.x, world.z) - placed.origin.y
	if room.get("surfaced") == true and room.has_meta(KEPT_LAND):
		var kept: Dictionary = room.get_meta(KEPT_LAND)
		var land: GroundHeight = kept.get("ground") as GroundHeight
		var at_placed: Transform3D = kept.get("placed", Transform3D.IDENTITY)
		var point: Vector3 = at_placed * Vector3(local.x, 0.0, local.z)
		return land.at(point.x, point.z) - at_placed.origin.y
	if not RoomGroundFacts.of(room).has_relief():
		return 0.0
	var at := Vector2(local.x, local.z) * RoomGroundFacts.of(room).relief_scale
	var mesh: Variant = room.get_meta("floor_mesh") if room.has_meta("floor_mesh") else null
	if mesh is ArrayMesh and (mesh as ArrayMesh).has_meta("floor_grid"):
		return RoomRelief.grid_height((mesh as ArrayMesh).get_meta("floor_grid"), at)
	if mesh is ArrayMesh and (mesh as ArrayMesh).has_meta(RoomRelief.FLOOR_INPUTS):
		return RoomRelief.deferred_height((mesh as ArrayMesh).get_meta(RoomRelief.FLOOR_INPUTS), at)
	return ReliefHeight.drawn_height(RoomGroundFacts.of(room).relief, RoomGroundFacts.of(room).land_edge, at)

## The meta Placement.keep_land() leaves on a surfaced view: {"ground": its GroundHeight, "placed": its room transform}.
const KEPT_LAND: StringName = &"placement_land"

## The water's surface in a surfaced room of water too deep to stand in (SWUM_TERRAINS: swum, MapPresentation.water_kind()) under
## `local` (the room's frame), off the room's own floor: the water's drawn sheet there (water_sheet()), which slopes down a river
## between its steps, else its reach's level (baked_floor(): such a room's floor is the water's surface); not the bed the bake let
## down under it, which its floor's grid draws. A swimmer under the Nen-i-Sul bridge (5375) stood 0.4 under the river's 1.70, on its
## bed; one at 8197 River, the flume, stood on its reach's level over the water ramped down round it (2026-10-21). Shallows are
## waded on their bed. NAN for any other room.
static func swum_level(room: Node, local: Vector3 = Vector3.ZERO) -> float:
	if room == null or room.get("surfaced") != true:
		return NAN
	var ground: GroundHeight = null
	var placed := Transform3D.IDENTITY
	var id: String = str(room.get("id"))
	if room.get("_catalogue") != null:
		var layout: MapLayout = (room.get("_catalogue") as MapCatalogue).layout
		ground = layout.ground
		placed = RectIndex.room_transform(layout, id)
	elif room.has_meta(KEPT_LAND):
		var kept: Dictionary = room.get_meta(KEPT_LAND)
		ground = kept.get("ground") as GroundHeight
		placed = kept.get("placed", Transform3D.IDENTITY)
	var map: MapLayout = ground.layout() if ground != null else null
	if map == null or not map.rooms.has(id) or not map.terrain_of(id) in SWUM_TERRAINS:
		return NAN
	# A pool or a creek's run alone among the land is waded on its bed, which the bake carved shallow for it (water.json `waded`,
	# MapTerrain.waded(): the user, 2026-10-21, FIX.45 at 5939), not swum at its level 0.7 over it.
	if ground.waded(id):
		return NAN
	var level: float = ground.reach_level(id)
	if is_nan(level):
		return NAN
	var world: Vector3 = placed * Vector3(local.x, 0.0, local.z)
	var drawn: float = ground.water_sheet(world.x, world.z, id)
	return (drawn if not is_nan(drawn) else level) - placed.origin.y

## The water's drawn sheet (WorldSurface.water_sheet_at()) at (x, z), world frame, of the reach of room of water `id` and those its
## water runs into, or at its nearest water point where (x, z) is on its bank; NAN where none of its water is near, without the fine
## grid, or for a room not of water.
func water_sheet(x: float, z: float, id: String) -> float:
	var reach: int = reach_of(id)
	if reach <= 0:
		return NAN
	var at: Vector2 = quad_index(x, z)
	return surface.water_sheet_at(at.x, at.y, reach)
