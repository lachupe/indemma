extends Node3D

# The land and the sea between and around MUME's rooms, made from the world surface (WorldSurface,
# docs/current/ground-and-ways.md, "The land on screen") rather than painted: a clipmap of LEVELS rings round the point the camera
# looks at, each a square grid of vertices twice as far apart as the ring inside it, so the land is
# fine where it is looked at and coarse far off, with the same few vertices wherever the camera goes.
# Each ring is raised in its shader to the surface's heights, with detail of its own away from the
# rooms, and coloured by what the land is (the baked classes), how high it stands and how steep it is
# (shaders/world_terrain.gdshader). The distant map's tiles and the horizon's landmarks stand on the
# same heights (world_surface.gdshaderinc), and this node hands every one of those materials where the
# character is.
#
# Where the layout stands the rooms on the land (MapLayout.set_land(), phase 2), everything here
# stands at its own height, the rooms around the character included, and the mountains keep their size
# as they are approached. Without that (phase 1) the rooms built in detail kept a flat level: nearer
# than RAMP_NEAR to the character's room nothing was lifted, and past RAMP_FAR everything stood at its
# height over the character's own -- which made the mountains shrink on the way up to them. The
# whole-map view lifts everything alike either way. Drawn on the world's level 0 and on the levels over
# it, under the platforms and lofts stacked over their ways up, where it draws the ground floor's rooms
# as on the ground (FIX.22, below); under the ground there is no land.
#
# This file is the node: the rings, the camera's follow, the shader uniforms and the mask's keys (update_mask()). What
# it draws level 0 from is its helpers' (docs/current/architecture.md, "Split files"): the base kept, the jobs and their take-up
# (GroundTakeup, `takeup`), the roads' offsets (SecretWays, `ways`), the textures (GroundTextures, `textures`) and the
# base brought up to date an increment at a time (GroundDiscovery, `discovery`). What reads the window and the distant
# map to decide which base stands stays here: keep_base(), build_mask_base(), level_rows(), hold_base(), ask_later().

const SHADER: Shader = preload("res://src/runtime/world/shaders/world_terrain.gdshader")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LandPaintScript = preload("res://src/runtime/map/land_paint.gd")
const SettledLandScript = preload("res://src/shared/map/settled_land.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const Ring0TilesScript = preload("res://src/runtime/world/ring0_tiles.gd")
## The mountains' surface (mountain_surface.gdshaderinc): the rock, scree and snow pictures (assets/mountain/README.md),
## by shader parameter. They are the store's "mountain" pack (tools/store.sh pull, docs/setup.md): without it the land
## draws its old flat rock and snow, with one warning. MUME_MOUNTAIN_SURFACE=off draws the old ones too, to compare.
const MOUNTAIN_MAPS: Dictionary[String, String] = {
	"ms_rock_map": "res://assets/mountain/rock_albedo_height.png",
	"ms_scree_map": "res://assets/mountain/scree_albedo_height.png",
	"ms_normal_map": "res://assets/mountain/mountain_normals.png",
	"ms_snow_map": "res://assets/mountain/snow_normal.png",
}
## The lowland's ground surface (ground_surface.gdshaderinc): the grass, brush and forest floor pictures as two layered
## textures (assets/ground/README.md), the store's "ground" pack; without it the land draws its old grass and wood, with
## one warning. MUME_GROUND_SURFACE=off draws the old ones too, to compare.
const GROUND_MAPS: Dictionary[String, String] = {
	"gs_albedo_map": "res://assets/ground/ground_albedo_height.webp",
	"gs_normal_map": "res://assets/ground/ground_normals.webp",
}
## The window's farthest corner is about 192 units from its middle.
const RAMP_NEAR: float = 200.0
const RAMP_FAR: float = 600.0
## Quads across a ring, and the rings' spacings in world units (design/render.md section 2.1, R1). Ring 0 is the fine grid
## itself: its vertices stand on the grid's points, FINEST (2) units apart, GRID_FINE (192) quads across (384 units, as
## the finest ring was); ring 1 is NEXT_SPACING (8, every fourth point), and each ring after is twice the last's.
const GRID: int = 96
const GRID_FINE: int = 192
const FINEST: float = 2.0
const NEXT_SPACING: float = 8.0
## Rings: the coarsest, 2^(LEVELS - 2) times NEXT_SPACING, covers the whole box from anywhere in it.
const LEVELS: int = 8
## The fine points stand at texel centres, odd world units from a cell's middle (a cell spans -8 .. 8, its points -7, -5
## .. 7): every ring's vertices stand at LATTICE + n * spacing, which is the grid's points for ring 0 and every fourth,
## eighth .. of them for the rings out.
const LATTICE: float = 1.0
## How far the shader drops a ring's skirt (the loop of vertices round its edge, flagged in the vertex colour): ring 0's
## and 1.5 spacings for the rest, at most SKIRT_MOST.
const SKIRT_FINE: float = 2.0
const SKIRT_MOST: float = 24.0
## How far the land may be lifted or sunk by the shader, for the boxes the renderer culls by.
const REACH: float = 340.0
## Texels of the mask to a cell each way: the land gives way to a room's rectangle (MapLayout.rect_of())
## texel by texel, a texel marked where rooms' rectangles cover the whole of it (mark_rect()), so the land runs
## on under a floor to the half cell and never leaves a gap. Two, as the surface's heights have (world.json, texels_per_room),
## which tools/world_bake.py lays level under a rectangle by the same rule. The shader reads the mask's
## own size, so GroundRaster.MASK_TEXELS, which this is, is the one place to change it (four would follow the editor's
## quarter-cell snap).
const MASK_TEXELS: int = GroundRaster.MASK_TEXELS

## The surface the land stands on; handed on to the take-up, which works the base out over its box.
var surface: WorldSurfaceScript:
	set(value):
		surface = value
		takeup.surface = value
## One material per ring (their spacing and inner squares differ), every one standing on the surface.
var materials: Array[ShaderMaterial] = []
## NearWindow.version as last handed to the materials.
var _near_bound: int = -1
var rings: Array[MeshInstance3D] = []
## Every material that stands on the surface: the rings' and the distant map's and the horizon's.
var bound: Array[ShaderMaterial] = []
var origin := Vector3i.ZERO
## A surface is loaded and the character is in the world's frame: the tiles and the horizon are
## lifted.
var active: bool = false
## The rooms stand on the land (MapLayout.has_land()): heights are the land's own, with no ramp.
var absolute: bool = false
var overview: bool = false
var level: int = 0
var focus_xz := Vector2.ZERO
var focus_height: float = 0.0
var noise_texture: ImageTexture
## The bake's paint of the ground (R6, LandPaint), handed to every ring.
var paint: LandPaintScript = LandPaintScript.new()
var _mask_key: String = ""
## The time of the base worked out whole in update_mask(), left out of the frame's work on the mask
## (GroundTakeup._frame_work_us).
var _build_us: int = 0
## Where the rings are centred, snapped, so they are moved only when that changes.
var _centre := Vector2.INF

## The rooms of the world's level 0 not built in detail are drawn by the land, as ground in their colours (FIX.22):
## the distant map's tiles were flat squares of colour set into holes in the land, with ruler edges, a patchwork of
## flat tiles in steps from far out and flat squares of grey, brown and lavender below a storey. The land gives way
## only to the rooms built in detail (update_detail()), and draws the others' grounds from room_grounds, one texel a
## cell of the box -- the colour the room's tile has in rgb, its ground's kind in a (ROOM_KIND_STEP * (terrain_type
## + 1), 0 where no room is drawn: none, a room not discovered, a deathtrap) -- blended from cell to cell along a
## bent line, with its relief and its light, and the roads of room_roads (the tile's widths, west, north, east,
## south, ROAD_STEP to a unit). MapHorizon leaves those tiles undrawn (set_land_over()).
const ROOM_KIND_STEP: int = GroundRaster.ROOM_KIND_STEP
const ROAD_STEP: float = GroundRaster.ROAD_STEP
## Where each of a cell's roads crosses into the room beside it (room_offsets, beside room_roads): along its side from
## the side's middle, as the floor's road_offsets has it (MapTerrain.road_leaves()), OFFSET_STEP to a unit about
## OFFSET_ZERO. A room of one whole cell's own; OFFSET_ZERO for any other, whose roads the land draws from its middle
## cell's middle as before.
const OFFSET_STEP: float = 16.0
const OFFSET_ZERO: int = GroundRaster.OFFSET_ZERO
## Whether the land draws the rooms of level 0 (the level drawn is 0, or the ground floor is shown under a storey).
var rooms_drawn: bool = false
## The window's distant map, which says what is built in detail (MapHorizon.hidden_ids, hidden_tiles).
var _horizon: MapHorizon
var _grid: bool = false
var _grid_soft: bool = false
## What Graphics > Water handed to the water last (GraphicsSettings.hand_water()); -1 before the first.
var _water_handed: int = -1
## The land baked round the camera for ring 0 (LandBake, Graphics > Land detail), null where it draws live.
var land_bake: Node = null
## Graphics > Land detail as last set up ("" before the first frame).
var land_detail: String = ""
## Ring 0's cut (Graphics > Land mesh) as last applied ("" before the first frame: the mesh build_rings() made is the 4x4),
## and the cut its one mesh has. "adaptive" draws it as world-fixed tiles (Ring0Tiles), the one mesh hidden.
var _ring0_cut: String = ""
var _ring0_sub: int = RING0_SUB
var ring0_tiles: Node3D = null
## The point the rings last followed (follow_point()), in this node's XZ.
var _followed := Vector2.INF
## Where the way out of the instance the character is in leads (LandBake.way_out()), Vector2.INF in the world.
var way_out := Vector2.INF
## The map whose layout's settled floors the land is drawn with (show_settled(), R.3 P1b): its layout's land sampler,
## a SettledLand, says how.
var _land_catalogue: MapCatalogue
## What the land shown last hid for Discovery: [SettledLand.generation, map_revision, configured_at] (show_settled()).
var _hidden_key := Vector3i(-1, -1, -1)
## How long the rings, the noise and the mask took, and how many vertices the rings hold.
var stats: Dictionary = {}

# The ground's parts, each the owner of what it holds (read and set through them, no forwarders here):
# takeup = GroundTakeup (src/runtime/ground/ground_takeup.gd), textures = GroundTextures, discovery = GroundDiscovery, ways = SecretWays.
var takeup := GroundTakeup.new()
var textures: GroundTextures
var discovery: GroundDiscovery

## The water of the solved surface's reaches, a child, in this node's frame.
var water: WaterReachesScript

func _init() -> void:
	name = "WorldTerrain"
	visible = false
	water = WaterReachesScript.new()
	add_child(water)
	textures = GroundTextures.new(self)
	discovery = GroundDiscovery.new(self)
	# The roads' offsets and the take-up count into the land's counters; the take-up is given what it needs of the
	# world as Callables (GroundTakeup's header).
	ways.stats = stats
	takeup.stats = stats
	takeup.ways = ways
	takeup.adopt_chain = textures.adopt_chain
	takeup.bind_mask = textures.bind_mask
	takeup.hold_base = hold_base
	takeup.spaces_index = GroundDiscovery.spaces_index
	takeup.foot_of = GroundDiscovery.foot_of

## Takes up a loaded surface for a window, after every map load: the window, its origin and its
## distant map are new each time. `others` are the other materials that stand on the surface.
func configure(loaded: WorldSurfaceScript, window: MapWindow, others: Array[ShaderMaterial]) -> void:
	surface = loaded
	origin = window.origin
	_window = weakref(window)
	_cuts = {}
	_cuts_version += 1
	_cuts_pushed = []
	_holes_key = []
	# Every map gets a new window (StartupWatch): its surround stands its views on this land (InstanceSurround.front_height()).
	window.surround.terrain = self
	_near_bound = -1
	_horizon = window.horizon
	_mask_key = ""
	takeup._mask_base_key = ""
	textures._detail_key = ""
	textures._sight_key = ""
	textures.sight_marks = {}
	textures.sight_on = false
	_preparing = {}
	takeup._asking = null
	# The jobs here go one at a time with the new distant map's batch, in its lane (GroundJobs). A job of the map
	# before still at work is in the lane before: it is let finish first, so that none of the land's jobs for this map
	# runs beside it (a few ms of the load's own frame, and only where a map is loaded over one whose ground was still
	# being made). The new batch, started just before this, may have run beside it: the two share known_roads() alone.
	if not is_same(takeup.ground_jobs, _horizon.ground_jobs):
		takeup.jobs.drain()
		takeup.ground_jobs = _horizon.ground_jobs
	# A job for the map before is dropped, and the base worked out for this one goes to the land whole.
	takeup.jobs.bump(GroundTakeup.GROUND_JOBS)
	takeup.jobs.bump(GroundTakeup.GROUND_BASE)
	takeup._base_asked = null
	takeup._built = {}
	takeup._base_table = null
	# The distant map makes its level 0 from the load's table on a worker (MapHorizon.start_batch()): the base is made
	# from the same table by a job started with it (seek_base(); one after the other, in the lane), and the level is
	# kept back until both are there (base_pending()).
	meter = _horizon.meter
	_horizon.ground_wait = takeup.base_pending
	if not _horizon.ground_started.is_connected(seek_base):
		_horizon.ground_started.connect(seek_base)
		_horizon.level_made.connect(drop_built)
	takeup._mask_ready = false
	takeup._mask_whole = false
	takeup.base.forget_changes()
	takeup._mask_chain = PackedByteArray()
	textures._mask_bound = null
	takeup._whole = [true, true, true]
	_centre = Vector2.INF
	active = false
	visible = false
	absolute = surface != null and surface.loaded and window.catalogue != null and window.catalogue.layout.has_land()
	FrameBudget.begin(&"terrain.rings")
	if rings.is_empty():
		build_rings()
	FrameBudget.end(&"terrain.rings")
	bound = []
	bound.append_array(materials)
	bound.append_array(others)
	bound.append(water.material)
	if surface == null or not surface.loaded:
		for each: ShaderMaterial in bound:
			each.set_shader_parameter("world_on", 0.0)
		return
	var started: int = Time.get_ticks_msec()
	_land_catalogue = window.catalogue
	_land_overlay = window.overlay
	var made_noise: Variant = _pictures.get("noise")
	var made_paint: Variant = _pictures.get("paint")
	FrameBudget.begin(&"terrain.settled")
	show_settled()
	FrameBudget.end(&"terrain.settled")
	FrameBudget.begin(&"terrain.country")
	show_country()
	FrameBudget.end(&"terrain.country")
	FrameBudget.begin(&"terrain.textures")
	surface.textures()
	FrameBudget.end(&"terrain.textures")
	FrameBudget.begin(&"terrain.noise")
	if noise_texture == null:
		var noise: Image = made_noise if made_noise is Image else noise_image()
		noise_texture = ImageTexture.create_from_image(noise)
		GpuReadback.keep_image(noise_texture, noise)     # the walker reads it back for the land's height (Walker.land_now()), no GPU
		# Handed once (a global texture set again sets up every material reading it anew): the sea rooms' noise (terrain.gdshader's
		# sea_noise, TODO FIX.112), and the cover's kind tables for the land (cover_codecs.gdshaderinc cover_table(), FIX.572).
		RenderingServer.global_shader_parameter_set("sea_noise", noise_texture)
		RenderingServer.global_shader_parameter_set("cover_tables", CoverCodecs.tables_texture())
	FrameBudget.end(&"terrain.noise")
	FrameBudget.begin(&"terrain.bind")
	for each: ShaderMaterial in bound:
		surface.bind(each)
		each.set_shader_parameter("world_origin", Vector2(origin.x, origin.y))
	water.configure(surface, window.catalogue, origin)
	FrameBudget.end(&"terrain.bind")
	var palette: Dictionary = palette_for(window.overlay)
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_classes", surface.classes_texture)
		# The sea apart from the lakes (FEAT.54): null leaves the shader's white default, all the water the sea.
		each.set_shader_parameter("world_sea_mask", surface.sea_mask_texture)
		# The faces' kinds (FEAT.91 package 6) and the land cover (FEAT.290): both the bake's, the shader only draws them
		surface.bind_faces_and_cover(each)
		each.set_shader_parameter("noise_map", noise_texture)
		# How far the land lies under its own heights: LAND_UNDER is defined once (TerrainFacts), and LandHeight's copy
		# reads it too (R.3 P1; the shader's default was the same number written out).
		each.set_shader_parameter("base", -TerrainFacts.LAND_UNDER)
		for key: String in palette:
			each.set_shader_parameter(key, palette[key])
	owned_texture = null
	_owned_key = ""
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("owned_on", false)
	textures.mask_texture = null
	textures.grounds_texture = null
	textures.roads_texture = null
	textures.offsets_texture = null
	textures.detail_texture = null
	textures.sight_texture = null
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("sight_on", false)
	# R6: the ground's paint (LandPaint, land_paint.gdshaderinc).
	FrameBudget.begin(&"terrain.paint")
	if made_paint is LandPaintScript and (made_paint as LandPaintScript).read_for(surface):
		paint = made_paint
	else:
		paint.take(surface)
	FrameBudget.end(&"terrain.paint")
	stats["paint_ms"] = paint.load_ms
	for each: ShaderMaterial in materials:
		paint.bind(each)
	stats["configure_ms"] = Time.get_ticks_msec() - started
	FrameBudget.begin(&"terrain.push")
	push()
	land_changed()
	FrameBudget.end(&"terrain.push")

## The land's colours: the land ones are MapRoomView.COLORS, the rest data/world/bake.json's palette but for the mountains'
## rock, scree and snow (E26b, the user 2026-10-18: "may be grey needs to be a bit darker?"): the rock darker (it is the
## mountains' ground of the shipped layers, data/overlays/regions.json, and MapTerrain.CLIFF_ROCK), the heights' rock less
## pale, the scree a lighter, warmer grit and the snow whiter, so that the three stand apart (world_terrain.gdshader's
## mountain_rock()).
const PALETTE: Dictionary = {
	"grass_color": "6a7357", "meadow_color": "6f7659", "brush_color": "646c55", "forest_color": "485c45",
	"marsh_color": "5d6752", "rock_color": "62625e", "high_rock_color": "83837d", "scree_color": "85806e", "snow_color": "d8d9d4",
	"shore_color": "89857f", "water_color": "3e4f57", "river_color": "212e2b", "road_color": "7b6f57",
	"deep_sea_color": "2f5372",
}
## Which of the land's colours are a terrain's ground: the rooms lay theirs in the overlay's terrain
## colours (data/overlays/regions.json, `terrain`), greyer than MapRoomView.COLORS, and the land beside
## them in COLORS stood a shade greener and brighter than every field on it. A meadow is a field's grass
## a shade lighter, as PALETTE has it, and a marsh a room of shallows' colour turned as its ground is
## (terrain.gdshader, MARSH_TURN).
const PALETTE_TERRAINS: Dictionary = {
	"grass_color": "FIELD", "brush_color": "BRUSH", "forest_color": "FOREST", "rock_color": "MOUNTAINS",
}
const MEADOW_TURN := Color(1.047, 1.026, 1.023)
const MARSH_TURN := Color(1.08, 1.06, 0.89)

## PALETTE as colours, the grounds taken from the overlay's terrain colours where it has them.
static func palette_for(overlay: MapOverlay) -> Dictionary:
	var result: Dictionary = {}
	for key: String in PALETTE:
		result[key] = Color(str(PALETTE[key]))
	var terrains: Dictionary = overlay.terrains() if overlay != null else {}
	for key: String in PALETTE_TERRAINS:
		var patch: Dictionary = terrains.get(PALETTE_TERRAINS[key], {})
		if patch.has("ground_color"):
			result[key] = Color(str(patch["ground_color"]))
	if (terrains.get("FIELD", {}) as Dictionary).has("ground_color"):
		result["meadow_color"] = (result["grass_color"] as Color) * MEADOW_TURN
	if (terrains.get("SHALLOW", {}) as Dictionary).has("ground_color"):
		result["marsh_color"] = Color(str(terrains["SHALLOW"]["ground_color"])) * MARSH_TURN
	return result

## Ring `index`'s vertex spacing, and how many quads it has across.
static func ring_spacing(index: int) -> float:
	return FINEST if index == 0 else NEXT_SPACING * pow(2.0, index - 1)

static func ring_grid(index: int) -> int:
	return GRID_FINE if index == 0 else GRID

## The spacing a ring's outer band eases to: the next ring's; the coarsest, which has none, eases to twice its own.
static func ring_coarse(index: int) -> float:
	return ring_spacing(index + 1) if index + 1 < LEVELS else ring_spacing(index) * 2.0

## A ring's mesh arrays (design/render.md 2.1): `grid` quads across, vertices `spacing` apart from -half to +half on x and
## z (y 0), each quad cut along a diagonal that alternates by the parity of its global point index (a checkerboard,
## isotropic, so a cliff does not lean one way), as GroundHeight.at() reads the grid's triangles: quad (i, j) is cut
## north-west to south-east (corners 00 and 11) where i + j is even, north-east to south-west where it is odd. A ring's
## centre always stands at LATTICE + 2 * spacing * m, so its vertex i is global point 2m + i - grid / 2, of the parity of i,
## wherever the ring is (the fine points' parity is i + j of the grid's image: the same, tests/ground_height_smoke.gd).
## Round the edge a skirt: a second loop of the border's vertices (vertex colour red 1) at the same place, which the shader
## drops, with a quad to each edge vertex facing both ways, so a crack to the next ring shows the ring's own colour.
## VERTEX, COLOR and INDEX of the arrays.
static func ring_arrays(grid: int, spacing: float) -> Array:
	var side: int = grid + 1
	var half: float = spacing * grid * 0.5
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	vertices.resize(side * side)
	colours.resize(side * side)
	for j: int in range(side):
		for i: int in range(side):
			vertices[j * side + i] = Vector3(i * spacing - half, 0.0, j * spacing - half)
			colours[j * side + i] = Color(0.0, 0.0, 0.0, 1.0)
	var indices := PackedInt32Array()
	indices.resize(grid * grid * 6)
	var at: int = 0
	for j: int in range(grid):
		for i: int in range(grid):
			var a: int = j * side + i  # north-west
			var b: int = a + 1  # north-east
			var c: int = a + side  # south-west
			var d: int = c + 1  # south-east
			var tris: Array[int]
			# Clockwise seen from above, which is the front of a face.
			if ((i + j) & 1) == 0:
				tris = [a, b, d, a, d, c]
			else:
				tris = [a, b, c, b, d, c]
			for k: int in range(6):
				indices[at + k] = tris[k]
			at += 6
	# The skirt: the four sides' border vertices again, along each side.
	var border: Array[PackedInt32Array] = []
	for edge: int in range(4):
		var line := PackedInt32Array()
		for k: int in range(side):
			match edge:
				0: line.append(k)  # north
				1: line.append(grid * side + k)  # south
				2: line.append(k * side)  # west
				3: line.append(k * side + grid)  # east
		border.append(line)
	for line: PackedInt32Array in border:
		var first: int = vertices.size()
		for k: int in range(side):
			vertices.append(vertices[line[k]])
			colours.append(Color(1.0, 0.0, 0.0, 1.0))
		for k: int in range(side - 1):
			var p: int = line[k]
			var q: int = line[k + 1]
			var dp: int = first + k
			var dq: int = first + k + 1
			indices.append_array(PackedInt32Array([p, q, dp, q, dq, dp, p, dp, q, q, dp, dq]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

## How finely ring 0 cuts each lattice quad (RING0_SUB x RING0_SUB small quads): where a cliff's cut line crosses a quad, its vertices
## stand on their side of the line (the shader's split_height(), GroundHeight.split_height()), so the face follows the cut's curve to
## a quarter of a quad, not the lattice's staircase (review 2026-10-18 point 26).
const RING0_SUB: int = 4

## Ring 0's mesh: the fine grid's lattice quads, each cut into RING0_SUB x RING0_SUB small quads along its own parity's diagonal (as
## ring_arrays()' quads are cut, so where no cut crosses the small triangles lie on the quad's two and the land is as the lattice
## draws it), one continuous surface: the shader stands every vertex at the ground of its quad (split_height()), whose cut line is a
## face between two vertices a quarter quad apart. The skirt round the edge as ring_arrays()'s. VERTEX, COLOR and INDEX.
## `sub` is Graphics > Land mesh's (RING0_SUB unless chosen coarser).
static func ring0_arrays(grid: int, spacing: float, sub: int = RING0_SUB) -> Array:
	var half: float = spacing * grid * 0.5
	var side: int = grid * sub + 1
	var step: float = spacing / float(sub)
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	vertices.resize(side * side)
	colours.resize(side * side)
	var black := Color(0.0, 0.0, 0.0, 1.0)
	for j: int in range(side):
		for i: int in range(side):
			vertices[j * side + i] = Vector3(i * step - half, 0.0, j * step - half)
			colours[j * side + i] = black
	var indices := PackedInt32Array()
	indices.resize(grid * sub * grid * sub * 6)
	var n: int = 0
	for j: int in range(grid * sub):
		var parent_j: int = j / sub
		for i: int in range(grid * sub):
			var a: int = j * side + i
			var b: int = a + 1
			var c: int = a + side
			var d: int = c + 1
			# Clockwise seen from above, which is the front of a face (ring_arrays()); the diagonal of the lattice quad it is of.
			if ((i / sub + parent_j) & 1) == 0:
				indices[n] = a; indices[n + 1] = b; indices[n + 2] = d
				indices[n + 3] = a; indices[n + 4] = d; indices[n + 5] = c
			else:
				indices[n] = a; indices[n + 1] = b; indices[n + 2] = c
				indices[n + 3] = b; indices[n + 4] = d; indices[n + 5] = c
			n += 6
	# The skirt: each border segment's two copies again, dropped by the shader (vertex colour red).
	var segments: Array[Vector2i] = []
	for k: int in range(side - 1):
		segments.append(Vector2i(k, k + 1))
		segments.append(Vector2i((side - 1) * side + k, (side - 1) * side + k + 1))
		segments.append(Vector2i(k * side, (k + 1) * side))
		segments.append(Vector2i(k * side + side - 1, (k + 1) * side + side - 1))
	for seg: Vector2i in segments:
		var dp: int = vertices.size()
		vertices.append(vertices[seg.x])
		colours.append(Color(1.0, 0.0, 0.0, 1.0))
		vertices.append(vertices[seg.y])
		colours.append(Color(1.0, 0.0, 0.0, 1.0))
		var dq: int = dp + 1
		indices.append_array(PackedInt32Array([seg.x, seg.y, dp, seg.y, dq, dp, seg.x, dp, seg.y, seg.y, dp, dq]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

## The rings, once: an ArrayMesh for each (ring_arrays()), ring 0 on the fine grid's points, the rest NEXT_SPACING, then
## twice the last apart.
## A surface's pictures by shader parameter (`paths`, res:// paths), read by build_rings() once for all the rings; empty
## when the environment variable `switch` says off or a file of the store's pack `pack` is not installed (then a warning
## that ends with `without`, what the land draws instead). Empty on Compatibility too, the web's renderer (FEAT.154 S-c):
## its land shader has neither surface (MOUNTAIN_SURFACE and GROUND_SURFACE are Forward+ and Mobile only), so the packs
## would load for nothing.
static func surface_maps(paths: Dictionary[String, String], switch: String, pack: String, without: String) -> Dictionary[String, Texture]:
	var maps: Dictionary[String, Texture] = {}
	if OS.get_environment(switch).to_lower() == "off" or RenderPath.method() == "gl_compatibility":
		return maps
	for parameter: String in paths:
		var path: String = paths[parameter]
		var texture: Texture = load(path) as Texture if ResourceLoader.exists(path) else null
		if texture == null:
			push_warning("WorldTerrain: %s is missing (the store's \"%s\" pack, tools/store.sh pull): %s" % [path, pack, without])
			return {}
		maps[parameter] = texture
	return maps

## The mountain surface's pictures (MOUNTAIN_MAPS); off with MUME_MOUNTAIN_SURFACE=off.
static func mountain_surface_maps() -> Dictionary[String, Texture]:
	return surface_maps(MOUNTAIN_MAPS, "MUME_MOUNTAIN_SURFACE", "mountain", "the mountains keep their old flat rock and snow")


## The ground surface's pictures (GROUND_MAPS); off with MUME_GROUND_SURFACE=off; a short array said loudly (CoverCodecs.checked_ground()).
static func ground_surface_maps() -> Dictionary[String, Texture]:
	return CoverCodecs.checked_ground(surface_maps(GROUND_MAPS, "MUME_GROUND_SURFACE", "ground", "the land keeps its old grass and wood"))


func build_rings() -> void:
	Prof.begin("terrain.build_rings")   # Tracy zones when profiling (src/shared/core/prof.gd)
	var started: int = Time.get_ticks_msec()
	var vertices: int = 0
	var mountain_maps: Dictionary[String, Texture] = mountain_surface_maps()
	var ground_maps: Dictionary[String, Texture] = ground_surface_maps()
	# Ring 0 cut as Graphics > Land mesh has it now (ring0_cut_frame() cuts it again only on a change): before, it was cut 4x4
	# here and, the setting being "adaptive" by default (its one quad a cell, the tiles drawing over it), cut again at once in
	# the first frame, the 4x4 cut's 76 ms thrown away in the view's frame (PERF.54).
	_ring0_sub = ring0_sub_of(GraphicsSettings.live_land_mesh())
	for index: int in range(LEVELS):
		var spacing: float = ring_spacing(index)
		var grid: int = ring_grid(index)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ring0_arrays(grid, spacing, _ring0_sub) if index == 0 else ring_arrays(grid, spacing))
		var extent: float = spacing * grid
		mesh.custom_aabb = AABB(Vector3(-extent / 2.0, -REACH, -extent / 2.0), Vector3(extent, REACH * 2.0, extent))
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("spacing", spacing)
		material.set_shader_parameter("coarse", ring_coarse(index))
		material.set_shader_parameter("ring_half", extent / 2.0)
		material.set_shader_parameter("skirt_depth", SKIRT_FINE if index == 0 else minf(spacing * 1.5, SKIRT_MOST))
		material.set_shader_parameter("split_on", index == 0)
		material.set_shader_parameter("ring0_step", spacing / float(_ring0_sub))
		material.set_shader_parameter("mountain_surface_on", not mountain_maps.is_empty())
		for parameter: String in mountain_maps:
			material.set_shader_parameter(parameter, mountain_maps[parameter])
		material.set_shader_parameter("ground_surface_on", not ground_maps.is_empty())
		for parameter: String in ground_maps:
			material.set_shader_parameter(parameter, ground_maps[parameter])
		var ring := MeshInstance3D.new()
		ring.name = "Ring%d" % index
		ring.mesh = mesh
		ring.material_override = material
		DrawReach.none(ring)
		add_child(ring)
		rings.append(ring)
		materials.append(material)
		vertices += mesh.surface_get_array_len(0)
	stats["rings_ms"] = Time.get_ticks_msec() - started
	stats["vertices"] = vertices
	Prof.end("terrain.build_rings")

## Tiling noise for the land's detail and colours, made once: mottling in red, cells in green, ridges
## in blue, grain in alpha.
static func noise_image(size: int = 256) -> Image:
	var layers: Array[Image] = []
	for kind: int in range(4):
		var noise := FastNoiseLite.new()
		noise.seed = 1729 + kind
		match kind:
			0:
				noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
				noise.fractal_type = FastNoiseLite.FRACTAL_FBM
				noise.fractal_octaves = 4
				noise.frequency = 8.0 / size
			1:
				noise.noise_type = FastNoiseLite.TYPE_CELLULAR
				noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
				noise.frequency = 16.0 / size
			2:
				noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
				noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
				noise.fractal_octaves = 4
				noise.frequency = 6.0 / size
			3:
				noise.noise_type = FastNoiseLite.TYPE_VALUE
				noise.frequency = 64.0 / size
		layers.append(noise.get_seamless_image(size, size))
	var channels: Array[PackedByteArray] = []
	for layer: Image in layers:
		layer.convert(Image.FORMAT_L8)
		channels.append(layer.get_data())
	var data := PackedByteArray()
	data.resize(size * size * 4)
	for index: int in range(size * size):
		data[index * 4] = channels[0][index]
		data[index * 4 + 1] = channels[1][index]
		data[index * 4 + 2] = channels[2][index]
		data[index * 4 + 3] = channels[3][index]
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	image.generate_mipmaps()
	return image

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"land")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	# The mask's work of the frame before, then the mipmaps made since taken up.
	stats["mask_frame_most_us"] = maxi(int(stats.get("mask_frame_most_us", 0)), takeup._frame_work_us)
	takeup._frame_work_us = 0
	meter.begin()
	takeup.jobs.poll(1)
	meter.end()
	Prof.begin("terrain.show_settled")
	show_settled()
	Prof.end("terrain.show_settled")
	# The distant map's tiles of level 0 are left undrawn wherever the land draws those rooms (FIX.22).
	if _horizon != null:
		_horizon.set_land_over(rooms_drawn and active and is_visible_in_tree() and surface != null and surface.loaded)
		# The grid the tiles drew over the rooms, drawn by the land over the rooms it draws.
		var grid: bool = bool(_horizon.material.get_shader_parameter("grid_enabled"))
		var grid_soft: bool = bool(_horizon.material.get_shader_parameter("grid_soft"))
		if grid != _grid or grid_soft != _grid_soft:
			_grid = grid
			_grid_soft = grid_soft
			for each: ShaderMaterial in materials:
				each.set_shader_parameter("room_grid", grid)
				each.set_shader_parameter("room_grid_soft", grid_soft)
	GraphicsSettings.hand_ground_fine(materials)
	_water_handed = GraphicsSettings.hand_water(_water_handed)
	if not _preparing.is_empty():
		prepare_mask()
	follow_way_holes()
	if not visible:
		LandBakeScript.frame(self, true)     # (FIX.580: the bake compiles and bakes while the land is hidden)
		return
	textures.update_detail()
	var viewport: Viewport = get_viewport()
	var camera: Camera3D = viewport.get_camera_3d() if viewport != null else null
	if camera == null:
		return
	# The rings follow what the camera looks at: the point on the level under the middle of the view.
	var eye: Transform3D = camera.global_transform
	var ahead: Vector3 = -eye.basis.z
	var point: Vector3 = eye.origin
	if ahead.y < -0.05:
		point = eye.origin + ahead * ((global_position.y + focus_height - eye.origin.y) / ahead.y)
	follow_point(Vector2(point.x, point.z) - Vector2(global_position.x, global_position.z))
	follow_near(Vector2(point.x, point.z) - Vector2(global_position.x, global_position.z))
	water.follow(Vector2(point.x, point.z) - Vector2(global_position.x, global_position.z))
	LandBakeScript.frame(self, false)

## Ring 0's one mesh's cut for a Land mesh choice: "adaptive" (the tiles) keeps it hidden, as the lattice.
static func ring0_sub_of(cut: String) -> int:
	return 1 if cut == "adaptive" else int(cut)

## Graphics > Land mesh applied where it changed: ring 0's one mesh cut again, or the tiles (Ring0Tiles) made or freed, and
## the bake set up again on it; then the tiles' builds of this frame.
func ring0_cut_frame() -> void:
	if rings.is_empty():
		return
	var cut: String = GraphicsSettings.live_land_mesh()
	if cut != _ring0_cut:
		_ring0_cut = cut
		land_detail = ""
		var tiled: bool = cut == "adaptive"
		if tiled and ring0_tiles == null:
			ring0_tiles = Ring0TilesScript.new()
			ring0_tiles.name = "Ring0Tiles"
			add_child(ring0_tiles)
			ring0_tiles.setup(materials[0])
		elif not tiled and ring0_tiles != null:
			ring0_tiles.queue_free()
			ring0_tiles = null
		rings[0].visible = not tiled
		var spacing: float = ring_spacing(0)
		var sub: int = ring0_sub_of(cut)
		if sub != _ring0_sub:
			_ring0_sub = sub
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ring0_arrays(ring_grid(0), spacing, sub))
			mesh.custom_aabb = rings[0].mesh.custom_aabb
			rings[0].mesh = mesh
		# The tiles' vertices of a cut quad stand a quarter quad apart, as the 4x4 mesh's.
		materials[0].set_shader_parameter("ring0_step", spacing / float(RING0_SUB if tiled else sub))
		materials[0].set_shader_parameter("ring_half", Ring0TilesScript.square_half() if tiled else spacing * ring_grid(0) / 2.0)
		if _followed != Vector2.INF:
			_centre = Vector2.INF
			follow_point(_followed)
	if ring0_tiles != null:
		var ground: GroundHeight = near_ground()
		ring0_tiles.use_ground(ground, Vector2(origin.x, -origin.y) * Grid.SIZE)
		ring0_tiles.build_step()
	var standing: GroundHeight = near_ground()
	if standing != null:
		standing.ring0_tiled = ring0_tiles != null

## The land's inputs changed (the near window, the masks, the classes, the country, the paint): the bake bakes again.
func land_changed() -> void:
	if land_bake != null:
		land_bake.changed()

## The layout's GroundHeight where it reads a grid, the fine one or today's coarse heights (the near texture is cut from
## it), else null.
func near_ground() -> GroundHeight:
	if surface == null or not surface.loaded or _land_catalogue == null or _land_catalogue.layout == null:
		return null
	var ground: GroundHeight = _land_catalogue.layout.ground
	return ground if ground != null and ground.has_grid() else null

## The land's height as it is drawn now (LandHeight), the CPU copy of the land shader's: from its own material, images and
## surface; null where the land is not drawn (not in the tree or hidden, no surface, no material). `catalogue` is the map
## whose layout's fine ground the vertices are snapped on. The one place a LandHeight is made from the land's state
## (ARCH.13): Walker.land_now() asks here, and the map camera and the click read the field it feeds (Walker.drawn_field()).
func land_snapshot(catalogue: MapCatalogue) -> LandHeight:
	if not is_inside_tree() or not visible or surface == null or not surface.loaded or materials.is_empty():
		return null
	var material: ShaderMaterial = materials[0]
	var made := LandHeight.new()
	made.heights = surface.heights
	var ground: GroundHeight = near_ground()
	if ground != null and ground.near.texture != null:
		made.near = ground.near.image
		made.near_rect = ground.near.rect()
	made.box = _shader_value(material, "world_box", made.box)
	made.origin = _shader_value(material, "world_origin", made.origin)
	made.on = float(_shader_value(material, "world_on", 0.0)) > 0.5
	made.focus = _shader_value(material, "world_focus", made.focus)
	made.focus_height = _shader_value(material, "world_focus_height", 0.0)
	made.ramp_near = _shader_value(material, "world_ramp_near", 200.0)
	made.ramp_far = _shader_value(material, "world_ramp_far", 600.0)
	made.base = _shader_value(material, "base", made.base)
	made.node_y = global_position.y
	# Ring 0's land as drawn: the owned cells (no `base` there) and the fine land its vertices are snapped on (BUGHUNT 1.3).
	if bool(_shader_value(material, "owned_on", false)):
		made.owned = owned_image
	var land_ground: GroundHeight = catalogue.layout.ground if catalogue != null else null
	made.ground = land_ground if land_ground != null and land_ground.has_fine() else null
	return made

## A uniform of the land's material, or `otherwise` where it was never set (the shader's default).
static func _shader_value(material: ShaderMaterial, name: String, otherwise: Variant) -> Variant:
	var value: Variant = material.get_shader_parameter(name)
	return otherwise if value == null else value

## Puts the near texture round the point the rings follow (`at`, in this node's XZ), and hands the rings' materials and the water's sheet the window when it moved (SPEC section 1: re-centred once the camera is 24 cells from its middle).
func follow_near(at: Vector2) -> void:
	var ground: GroundHeight = near_ground()
	if ground == null:
		return
	var cell := Vector2(at.x / Grid.SIZE + origin.x, -at.y / Grid.SIZE + origin.y)
	if ground.near.follow(cell) or _near_bound != ground.near.version:
		_near_bound = ground.near.version
		for each: ShaderMaterial in materials:
			ground.near.bind(each)
		if water != null and water.material != null: ground.near.bind(water.material)  # (the sheet's shore is this fine land's: FIX.372)
		# R6: the paint's near window, the same points as the heights' (LandPaint).
		paint.follow(ground, surface)
		for each: ShaderMaterial in materials:
			paint.bind(each)
		land_changed()

## Centres the rings on a point, in this node's XZ: each on its own spacing twice over, so a ring's
## vertices always fall on the next coarser ring's, and tells each ring the square the finer one
## covers.
func follow_point(at: Vector2) -> void:
	_followed = at
	var lattice := Vector2.ONE * LATTICE
	var snapped := ((at - lattice) / (FINEST * 2.0)).floor() * FINEST * 2.0 + lattice
	if snapped == _centre:
		return
	_centre = snapped
	var previous := Vector4.ZERO
	var world := Vector2(global_position.x, global_position.z)
	for index: int in range(rings.size()):
		var spacing: float = ring_spacing(index)
		var centre := ((at - lattice) / (spacing * 2.0)).floor() * spacing * 2.0 + lattice
		var half: float = spacing * ring_grid(index) / 2.0
		if index == 0 and ring0_tiles != null:
			# Ring 0 as tiles: the square of whole tiles round the point's tile, which moves a tile at a time.
			var tile: Vector2i = Ring0TilesScript.tile_of(at)
			centre = Ring0TilesScript.square_centre(tile)
			half = Ring0TilesScript.square_half()
			ring0_tiles.show_square(tile)
		rings[index].position = Vector3(centre.x, 0.0, centre.y)
		materials[index].set_shader_parameter("inner", previous if index > 0 else Vector4.ZERO)
		materials[index].set_shader_parameter("ring_centre", centre + world)
		previous = Vector4(centre.x - half, centre.y - half, centre.x + half, centre.y + half) \
			+ Vector4(global_position.x, global_position.z, global_position.x, global_position.z)

## A point of the map (cells) in this node's xz.
# --- The land's cuts (ADR 0247, fact way.land_hole) ---------------------------------------------------------------------------
## The most cuts the land's shader takes (world_terrain.gdshader's land_cuts): the nearest the character are kept.
const MOST_CUTS: int = 16
## How near a plate's edge must lie to a cell's edge for the plate to stand on whole cells (show_owned()); else it is cut by its rectangle.
const CELL_EDGE: float = 0.01
## How much of a way's opening's smaller half its corners are rounded by (the shader's land_cut_round).
const HOLE_ROUND: float = 0.6
## The cuts by their owner's key (set_cuts()): [rectangles in plan units, rounded].
var _cuts: Dictionary = {}
## Bumped by set_cuts().
var _cuts_version: int = 0
## What was handed to the materials last: [the cuts as handed, global_position, origin]; handed again only when it changes.
var _cuts_pushed: Array = []
## The window's marked rooms (LandHoles.marked_ids()) and the marks' version (LandHoles.version) the ways' holes were gathered for (follow_way_holes()).
var _holes_key: Array = []
## How many cuts the shader could not hold at the last cuts_for_shader() (cuts_dropped()).
var _cuts_over: int = 0
var _window: WeakRef = null

## THE one way to cut the land (the land discards inside, the shader's land_cuts): `rects` in the map's plan units (cells,
## x east, y north, as MapLayout.rect_of(); any rectangle, not only whole cells), set under the key `by` (each caller its own
## key: &"ways", the ways down's openings in surfaced rooms, LandHoles), replacing what that key set before; an empty array drops
## them. `rounded`: corners rounded and the edge wandering inward (a way's opening), else sharp (a plate drawn off its cells). Set
## when the window builds or changes, never each frame: it is handed to the materials only when it changed.
func set_cuts(by: StringName, rects: Array[Rect2], rounded: bool = false) -> void:
	if rects.is_empty():
		if not _cuts.has(by):
			return
		_cuts.erase(by)
	else:
		_cuts[by] = [rects.duplicate(), rounded]
	_cuts_version += 1
	push_cuts()

## The rectangles key `by` cut (set_cuts()), in plan units; empty for none.
func cuts_of(by: StringName) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _cuts.has(by):
		rects.assign(_cuts[by][0])
	return rects

## How many cuts the land's materials hold now (the shader's land_cut_count).
func cuts_drawn() -> int:
	return 0 if materials.is_empty() else int(materials[0].get_shader_parameter("land_cut_count"))

## The plan rectangle (cells, y north) of a rectangle `xz` in Godot's global frame (x, z), by this land's origin and position.
func plan_of(xz: Rect2) -> Rect2:
	var a := Vector2((xz.position.x - global_position.x) / Grid.SIZE + origin.x, origin.y - (xz.end.y - global_position.z) / Grid.SIZE)
	return Rect2(a, xz.size / Grid.SIZE)

## The global rectangle (x, z) of a plan rectangle `plan` (plan_of()'s inverse).
func global_of(plan: Rect2) -> Rect2:
	var a := Vector2((plan.position.x - origin.x) * Grid.SIZE + global_position.x, (origin.y - plan.end.y) * Grid.SIZE + global_position.z)
	return Rect2(a, plan.size * Grid.SIZE)

## The cuts as the shader takes them: [PackedVector4Array land_cuts, PackedFloat32Array land_cut_round, count], the nearest
## focus_xz first, at most MOST_CUTS.
func cuts_for_shader() -> Array:
	var all: Array = []
	var focus := Vector2(focus_xz.x + global_position.x, focus_xz.y + global_position.z)
	for by: StringName in _cuts:
		var rounded: bool = bool(_cuts[by][1])
		for plan: Rect2 in _cuts[by][0]:
			var world: Rect2 = global_of(plan)
			all.append([world.get_center().distance_squared_to(focus), world, HOLE_ROUND if rounded else 0.0])
	all.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var rects := PackedVector4Array()
	var rounds := PackedFloat32Array()
	rects.resize(MOST_CUTS)
	rounds.resize(MOST_CUTS)
	for at: int in range(mini(all.size(), MOST_CUTS)):
		var world: Rect2 = all[at][1]
		rects[at] = Vector4(world.position.x, world.position.y, world.end.x, world.end.y)
		rounds[at] = float(all[at][2])
	# More cuts than the shader holds: the farthest go uncut (their land drawn whole over their wells), said once per count, never
	# dropped in silence (Fable's review of FIX.879): the nearest stay, as the camera sees them.
	var over: int = maxi(all.size() - MOST_CUTS, 0)
	if over != _cuts_over:
		_cuts_over = over
		if over > 0:
			push_warning("WorldTerrain: %d land cuts, the shader holds %d: the %d farthest (nearest dropped %.0f m from the focus) drawn uncut"
				% [all.size(), MOST_CUTS, over, sqrt(float(all[MOST_CUTS][0]))])
	return [rects, rounds, mini(all.size(), MOST_CUTS)]

## The land's cut by the plates `plates` (GroundHeight.plate_rects(): id -> its plate's rectangle in cells, x east, y north): [the cells a
## plate covers whole {Vector2i: true}, cut by the mask (show_owned()), and the rectangles of the plates drawn off their cells, cut by
## themselves (set_cuts(&"plates"))]. The one rule of where the world's land gives way to the plates (fact land.plate_cut, FIX.893),
## which the drawn check (tools/plate_cut_check.gd) asks too.
static func plate_cut(plates: Dictionary[String, Rect2]) -> Array:
	var whole: Dictionary = {}
	var partial: Array[Rect2] = []
	for id: String in plates:
		var rect: Rect2 = plates[id]
		var low := Vector2i(roundi(rect.position.x + 0.5), roundi(rect.position.y + 0.5))
		var high := Vector2i(roundi(rect.end.x - 0.5), roundi(rect.end.y - 0.5))
		if rect.position.distance_to(Vector2(low) - Vector2(0.5, 0.5)) >= CELL_EDGE \
				or rect.end.distance_to(Vector2(high) + Vector2(0.5, 0.5)) >= CELL_EDGE:
			partial.append(rect)
			continue
		for x: int in range(low.x, high.x + 1):
			for y: int in range(low.y, high.y + 1):
				whole[Vector2i(x, y)] = true
	return [whole, partial]

## Whether the land is cut at `point` (cells, x east, y north) by plate_cut()'s answer `cut`.
static func cut_at(cut: Array, point: Vector2) -> bool:
	if (cut[0] as Dictionary).has(Vector2i(roundi(point.x), roundi(point.y))):
		return true
	for rect: Rect2 in cut[1]:
		if rect.has_point(point):
			return true
	return false

## How many cuts the last cuts_for_shader() left out (more than MOST_CUTS): 0 when every cut is drawn.
func cuts_dropped() -> int:
	return _cuts_over

## Hands the cuts to the rings' materials, only when they or the land's frame changed.
func push_cuts() -> void:
	var seen: Array = [_cuts_version, global_position, origin, focus_xz.snapped(Vector2(64.0, 64.0))]
	if seen == _cuts_pushed:
		return
	_cuts_pushed = seen
	var shaded: Array = cuts_for_shader()
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("land_cuts", shaded[0])
		each.set_shader_parameter("land_cut_round", shaded[1])
		each.set_shader_parameter("land_cut_count", shaded[2])

## The ways down's openings of the window's surfaced rooms as the land's cuts under &"ways" (LandHoles.of_views()): gathered again only
## when the window's rooms or the marks changed (a key of three numbers a frame), handed on only when the land's frame moved.
func follow_way_holes() -> void:
	var window: MapWindow = _window.get_ref() as MapWindow if _window != null else null
	if window == null:
		return
	# A hidden way down found shows its well at once (RoomExits.cover_until_found(), on the same signal): gathered again the frame after.
	var policy: DiscoveryPolicy = window.catalogue.discovery if window.catalogue != null else null
	if policy != null and not policy.secrets_changed.is_connected(_secret_found):
		policy.secrets_changed.connect(_secret_found)
	var key: Array = [LandHoles.marked_ids(window.views), LandHoles.version, window.origin]
	if key != _holes_key:
		_holes_key = key
		var plan: Array[Rect2] = []
		for world: Rect2 in LandHoles.of_views(window.views):
			plan.append(plan_of(world))
		set_cuts(&"ways", plan, true)
	else:
		push_cuts()

func _secret_found(_id: String, _direction: String) -> void:
	_holes_key = []

func map_xz(middle: Vector2) -> Vector2:
	return Vector2((middle.x - origin.x) * MapRoomView.SIZE, -(middle.y - origin.y) * MapRoomView.SIZE)

## After a room step: where the character stands, and which rooms the land gives way to.
func follow(catalogue: MapCatalogue, window: MapWindow, id: String) -> void:
	if surface == null or not surface.loaded or catalogue == null or not catalogue.rooms.has(id):
		return
	var layout: MapLayout = catalogue.layout
	# Where the room is: the middle of its rectangle (MapLayout.rect_of()), and the land under all of it,
	# which the bake lays level there -- for a room of one cell its cell's middle and texels, as before.
	var rect: Rect2 = layout.rect_of(id)
	var middle: Vector2 = rect.get_center()
	level = layout.storey_of(id)
	active = window.active_frame == MapLayout.WORLD
	focus_xz = map_xz(middle)
	focus_height = height_under(rect)
	# Over the ground as well as on it: a platform up a tree or a loft stacked over its way up
	# (MapLayout.place_detached()) stands a storey over the land and the ground floor's rooms, which the
	# distant map draws under it. Under the ground there is no land. On level 0 the land draws the rooms not
	# built in detail from the distant map's batch (FIX.22): while that is made over frames after a load
	# (MapHorizon.building) the land waits for it, and comes with it (MapHorizon.level_made).
	visible = active and level >= 0 and not (level == 0 and window.horizon.building)
	var out: String = "" if active else LandBakeScript.way_out(catalogue, id)
	way_out = Vector2.INF if out.is_empty() else map_xz(layout.rect_of(out).get_center())
	if visible:
		update_mask(catalogue, window)
		textures.update_detail()
		if _centre == Vector2.INF:
			follow_point(focus_xz)
	elif _horizon != null:
		_horizon.set_land_over(false)
	push()

## The cells the land is the ground of, one texel a cell of the box (R2): the cells the surface owns (WorldSurface.owns())
## whose room, if any, builds no plate (GroundHeight.land_holds()): the land lies at its heights there, with no `base`
## under a plate. Kept for the shader as `world_owned`; again only when the layout changed.
var owned_texture: ImageTexture
## owned_texture's image, for the CPU copy of the land (LandHeight.owned); null while owned_on is off.
var owned_image: Image
var _owned_key: String = ""
func show_owned(catalogue: MapCatalogue) -> void:
	var ground: GroundHeight = catalogue.layout.ground
	if ground == null or not ground.owns_any():
		if owned_texture != null or not _owned_key.is_empty():
			owned_texture = null
			owned_image = null
			_owned_key = ""
			for each: ShaderMaterial in materials:
				each.set_shader_parameter("owned_on", false)
		return
	var key: String = "%d|%d" % [catalogue.layout.get_instance_id(), catalogue.layout.version]
	if key == _owned_key:
		return
	_owned_key = key
	var started: int = Time.get_ticks_usec()
	var bytes := PackedByteArray()
	bytes.resize(surface.width * surface.height)
	var marked: int = 0
	# The plates of the world's rooms (GroundHeight.plate_rects(), fact land.plate_cut: the one rule for where the land gives way to a
	# room's own floor; FIX.893): a cell a plate covers whole is cut here, by the mask, a texel a cell; a plate drawn off its cells (a room a
	# hand placed off its cell, a stretched one) leaves the cells it only touches to the land and is cut by its own rectangle (set_cuts(),
	# the one cutter of the land), so no strip of a cell has neither ground nor plate (the backdrop's flat blue).
	var cut: Array = plate_cut(ground.plate_rects())
	var whole: Dictionary = cut[0]
	var partial: Array[Rect2] = []
	partial.assign(cut[1])
	set_cuts(&"plates", partial)
	for index: int in range(surface.owned.size()):
		if surface.owned[index] == 0:
			continue
		if not whole.has(Vector2i(surface.west + index % surface.width, surface.north - index / surface.width)):
			bytes[index] = 255
			marked += 1
	var image := Image.create_from_data(surface.width, surface.height, false, Image.FORMAT_R8, bytes)
	owned_image = image
	if owned_texture == null:
		owned_texture = ImageTexture.create_from_image(image)
	else:
		owned_texture.update(image)
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_owned", owned_texture)
		each.set_shader_parameter("owned_on", true)
	stats["owned_cells"] = marked
	stats["owned_us"] = Time.get_ticks_usec() - started

## Marks the texels (MASK_TEXELS to a cell) inside the rectangle of a room of the world on the level
## drawn, or the ground of a space's footprint (LocalSpaceRoot), again only when the level, the map or the layout of the spaces
## changed. With Discovery mode on only what is drawn: the rooms discovered, taken in one at a time as
## they are, and the footprints whose way in is known. The rooms the eyes see just now are not in it: they come apart
## (update_sight()), and a look out of the eyes hands the land none of this again.
func update_mask(catalogue: MapCatalogue, window: MapWindow) -> void:
	meter.begin()
	Prof.begin("terrain.update_mask")
	update_mask_now(catalogue, window)
	Prof.end("terrain.update_mask")
	meter.end()

func update_mask_now(catalogue: MapCatalogue, window: MapWindow) -> void:
	# Over the ground the ground floor's rooms give the land way only where the distant map draws them.
	var ground: bool = level > 0 and window.horizon.ground_below.visible
	var policy: DiscoveryPolicy = catalogue.discovery
	var key: String = "%d|%d|%d|%d|%s|%s|%d" % [catalogue.get_instance_id(), catalogue.layout.get_instance_id(), level,
		catalogue.layout.version, ground, window.horizon.kept_level(0).get("ground_version", "none"), policy.map_revision]
	if key == _mask_key:
		textures.update_sight(catalogue)
		return
	var started: int = Time.get_ticks_msec()
	var started_usec: int = Time.get_ticks_usec()
	_mask_key = key
	_build_us = 0
	show_owned(catalogue)
	# The land draws the ground floor's rooms on level 0 and on a storey over it where the distant map shows the ground
	# floor under it; both are level 0's base (keep_base()), which is kept whatever level is drawn. Elsewhere -- a storey
	# with no ground floor kept under it -- the land gives way to nothing but the rooms the eyes see (update_sight()): it
	# has the empty mask (bind_mask()), and the base's is kept for the way back.
	rooms_drawn = level == 0 or ground
	if rooms_drawn:
		keep_base(catalogue, window)
	count("base_us", Time.get_ticks_usec() - started_usec)
	takeup.mask_texels = takeup.base.texels if rooms_drawn else 0
	takeup.mask_cells = takeup.mask_texels / (MASK_TEXELS * MASK_TEXELS)
	var handed: int = Time.get_ticks_usec()
	textures.upload_grounds()
	# The mipmaps say how near rooms are, for the shader's calm: worked out on a worker (request_mipmaps()), and the mask
	# handed to the land when they come (take_mipmaps()).
	takeup.request_mipmaps()
	textures.bind_mask()
	count("upload_us", Time.get_ticks_usec() - handed)
	stats["mask_ms"] = Time.get_ticks_msec() - started
	count("mask_us", Time.get_ticks_usec() - started_usec)
	count("mask_updates")
	takeup._frame_work_us += Time.get_ticks_usec() - started_usec - _build_us
	textures.update_sight(catalogue)
	land_changed()

## Everything the land's ground has waiting brought to its end at once, on the main thread: the grounds handed over, and
## the mask's mipmaps worked out and taken up (the tests, and _exit_tree()); never in play, where it would stall a frame.
func settle_ground() -> void:
	textures.upload_grounds()
	takeup.request_mipmaps()
	var rounds: int = 0
	while takeup.jobs.pending() > 0 and rounds < 64:
		takeup.jobs.drain()
		takeup.jobs.poll(1 << 30)
		rounds += 1

func _exit_tree() -> void:
	# A quit that ends without the free (QuitExit) does not wait: the process ends with the jobs (1.4 s, 2026-10-16).
	if QuitExit.planned():
		QuitClock.mark("the land's jobs left running (the process ends without the free)")
		return
	takeup.jobs.drain(false)
	QuitClock.mark("the land's jobs drained")

## Adds to one of the counters in `stats` the perf probe reads (tools/perf_probe.gd, per leg): mask_builds (the mask's
## base worked out over the whole level, build_mask_base()), paint_offsets_calls, mask_updates (the mask handed to the
## land again), and base_us and mask_us, the microseconds the base's upkeep and the whole of update_mask() took. Step 4:
## upload_us (update_mask()'s handing over: the grounds, the mipmaps asked for), mip_jobs and mip_whole_jobs (the mask's
## mipmaps asked of a worker, over tiles or whole), mip_us (the workers' time at them), mask_uploads and takeup_us (the
## chain taken up and handed to the land), grounds_uploads, grounds_whole and grounds_texels (the grounds, roads and
## offsets handed over, whole or by the texel), images_made and textures_made (an Image or ImageTexture made: the first
## time only), and mask_frame_most_us, the most main-thread time any frame gave the mask (update_mask() but for a base
## worked out whole, and the take-up).
func count(key: String, by: int = 1) -> void:
	stats[key] = int(stats.get(key, 0)) + by

## The mask for the world's ground floor, worked out ahead while the land is not drawn -- the body in an instance or
## under the ground -- once the ground floor's batch is made (MapHorizon.prefetch()): the first step out into the
## world then finds it made, as update_mask() keys it. It was that step's largest part after its distant map.
##
## In the frame after (prepare_mask()), so that the start-up monitor shows it running. It worked out the roads'
## offsets first, a slice a frame (0.31 s of the 0.39-0.42 s it took in one frame, review of 2026-09-30); they come
## with the load now (LayoutResult.ground, take_ground(); docs/current/world-streaming.md, "Level 0 residency") and the base build
## looks them up.
func prepare_base(catalogue: MapCatalogue, window: MapWindow) -> void:
	if visible or surface == null or not surface.loaded or catalogue == null or window.horizon.kept_level(0).is_empty():
		return
	_preparing = {"catalogue": catalogue, "window": window}

## The ground floor's mask to be worked out ahead (prepare_base()): the map and the window; empty when none is.
var _preparing: Dictionary = {}

## Whether the ground floor's mask is being worked out ahead (prepare_base()), for the start-up monitor
## (StartupMonitor), read only: (0, 1) while it waits for its frame; (0, 0) while none is.
func progress() -> Vector2i:
	return Vector2i.ZERO if _preparing.is_empty() else Vector2i(0, 1)

## Works out the ground floor's mask asked for ahead (prepare_base()), whole, in this frame. The land drawn meanwhile
## works out its mask itself (update_mask()).
func prepare_mask() -> void:
	var catalogue: MapCatalogue = _preparing["catalogue"]
	var window: MapWindow = _preparing["window"]
	_preparing = {}
	if not is_instance_valid(catalogue) or not is_instance_valid(window) or catalogue.layout == null:
		return
	if visible or window.horizon.kept_level(0).is_empty():
		return
	var kept_level: int = level
	level = 0
	update_mask(catalogue, window)
	level = kept_level

## The texels of the mask's box a rectangle in cells of the world holds the middle of (the cell c spanning
## [c - 0.5, c + 0.5), half-open as the cells are), `per_cell` texels to a cell each way, rows from the north:
## as a Rect2i of columns and rows, empty where the rectangle misses the box. tools/world_bake.py's
## rect_texels() is the same rule, so the land the bake lays level under a room is the land cut here.
func texels_of(rect: Rect2, per_cell: int) -> Rect2i:
	var first_i: int = maxi(0, ceili((rect.position.x - surface.west + 0.5) * per_cell - 0.5))
	var end_i: int = mini(surface.width * per_cell, ceili((rect.end.x - surface.west + 0.5) * per_cell - 0.5))
	var first_j: int = maxi(0, floori((surface.north + 0.5 - rect.end.y) * per_cell - 0.5) + 1)
	var end_j: int = mini(surface.height * per_cell, floori((surface.north + 0.5 - rect.position.y) * per_cell - 0.5) + 1)
	return Rect2i(first_i, first_j, maxi(end_i - first_i, 0), maxi(end_j - first_j, 0))

## Marks the texels of a mask over the surface's box (`bytes`) that rooms' rectangles cover whole, by the rule of the
## base's mask for rooms alone (GroundRaster.mark_in()). How many were not marked yet.
##
## Overlap, never gap (R2e): a texel is marked only where rooms' rectangles cover the whole of it, together if not
## one alone (GroundRaster.cover_bits(), `partial` keeping what the rectangles marked so far cover of a texel they do
## not fill), so the land gives way only where a floor is surely drawn; a texel a rectangle covers part of keeps its
## land, which lies under the floor there. Marked where its middle was held, a texel half under a room of 0.75 left the
## other half, where no floor is, open to the sky under the land: "any gaps make it look broken and silly". For
## rectangles of whole cells, or on the half cell, the same texels as before.
## `value` is what a texel is marked with: 255 for a room's, FOOTPRINT_MARK for a portal's footprint.
func mark_rect(bytes: PackedByteArray, rect: Rect2, into: Variant = null, value: int = 255) -> int:
	var partial: Dictionary = into if into is Dictionary else takeup.base.partial
	return GroundRaster.mark_in(bytes, rect, partial, surface.west, surface.north, surface.width, surface.height, value)

## What the mask marks a texel of a portal's footprint that meets the land along a wandering line with
## (LocalSpaceRoot.blends_with_land()): a shade under a room's 255, which the shader tells apart
## (world_terrain.gdshader's FOOTPRINT_TOP) to round the corners of the hole as the footprint's ground rounds them.
const FOOTPRINT_MARK: int = GroundRaster.FOOTPRINT_MARK
## A texel's sixteen points, four each way at the middles of its sixteenths, all covered; and a footprint that meets
## the land along its wandering line, in what the footprints cover of a texel (GroundRaster's).
const COVER_ALL: int = GroundRaster.COVER_ALL
const FOOT_BLEND: int = GroundRaster.FOOT_BLEND

## Draws the land with the classes of the layout the map holds now (R.3 P1b): the layout's land sampler, a SettledLand,
## lays the forest band's ground and the standing miniatures' own once after each time the layout's spaces moved, and the
## surface shows that copy as its `shown_classes` and its texture, which every material standing on the surface reads. The
## heights are the grid's (SPEC section 2): no floor is stamped into them. Each frame, so that a layout laid out again is
## taken up with it; a pointer compare when nothing changed.
func show_settled() -> void:
	if surface == null or not surface.loaded or _land_catalogue == null or _land_catalogue.layout == null:
		return
	var layout: MapLayout = _land_catalogue.layout
	if not layout.has_land():
		return
	var settled: SettledLandScript = LayoutLand.settled_land(layout)
	if settled == null:
		return
	# Discovery: a standing miniature none of whose rooms is entered stays the bake's land (SettledLand.hide()). Only
	# when what is discovered or the layout changed: two int compares a frame otherwise.
	var policy: DiscoveryPolicy = _land_catalogue.discovery
	var key := Vector3i(settled.generation, policy.map_revision, policy.configured_at)
	if key != _hidden_key:
		_hidden_key = key
		var hiding: Dictionary[StringName, bool] = {}
		if policy.enabled:
			for miniature: Dictionary in settled.footprints():
				var space: StringName = miniature["space"]
				if not (_land_catalogue.layout.space(space).get("members", []) as Array).any(
						func(id: Variant) -> bool: return policy.mapped(str(id))):
					hiding[space] = true
		var shown_before: Image = settled.shown_classes()
		if settled.hide(hiding) and settled.shown_classes() == shown_before and surface.shown_classes == shown_before:
			surface.refresh()
	if surface.show_classes(settled.shown_classes()):
		stats["settled"] = settled.laid.duplicate()
		if country_texture != null:
			show_country()
		land_changed()

# --- The mountains' ground on the land round their rooms (TODO FIX.82, MAPEDIT.10) --------------------------------------
# "An open green valley instead of a mountainside" (the user, 2026-10-05, in the Redhorn Pass, 15257): the land between
# the rooms is coloured by what the bake knows of it -- wood, marsh, water, roads -- and by its height and steepness
# alone, scree from 70 and rock from 95 or where it is steep. The Redhorn's road climbs from 50 to 126 between cells of
# open land at 60 to 120, sloping gently where the bake laid the footing of the road: grass, beside rooms whose own
# ground is the mountains' rock. So the land takes the mountains' ground from the rooms: round every room of MOUNTAINS
# on the world's ground storey the land is rock, scree and sparse grass (world_terrain.gdshader's world_country), whole
# to the cells beside it and fading out over COUNTRY_REACH cells, along a line the land's own noise breaks.

## How far from a room of the mountains the land is still the mountains' ground, in cells (all of it beside the room).
const COUNTRY_REACH: float = 3.6
## The country as the land's shader reads it (country_image()) and its image (the near grass's, CoverClutter: no GPU read back).
var country_texture: ImageTexture
var country: Image

## How much of the mountains' ground each cell of `loaded`'s box is, one texel a cell (L8, 255 all of it): a cell holding a
## room of MOUNTAINS of the world's frame on its ground storey all of it; a cell holding any other room that is drawn
## none (its own ground is its own, and the land meets it in the land's colours as before; a fall's cell is open land); a cell of open land by how far it is from
## the nearest mountain room's cell, all within one cell (the diagonal too) and none from COUNTRY_REACH. By the map and
## the layout alone -- every room, found or not, as the land's heights are: a mountainside is rock whether or not its
## trail is known.
static func country_image(catalogue: MapCatalogue, loaded: WorldSurfaceScript, on_layout: MapLayout = null) -> Image:
	var wide: int = loaded.width
	var deep: int = loaded.height
	var values := PackedByteArray()
	values.resize(wide * deep)
	var layout: MapLayout = on_layout if on_layout != null else catalogue.layout
	var rooms := PackedByteArray()
	rooms.resize(wide * deep)
	var mountains: Array[Vector2i] = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD:
			continue
		var cell: Vector3i = layout.cell_of(id)
		var at := Vector2i(cell.x - loaded.west, loaded.north - cell.y)
		if cell.z != 0 or at.x < 0 or at.y < 0 or at.x >= wide or at.y >= deep:
			continue
		# A fall (a deathtrap) is never drawn: its cell is open land, the mountains' where it lies among them. Bottom
		# of a Crevice (15252), INDOORS on the map, lay as a square of grass between the Redhorn Pass's rooms.
		if layout.deathtrap(id):
			continue
		if catalogue.field(id, "terrain", "FIELD") == "MOUNTAINS":
			mountains.append(at)
			rooms[at.y * wide + at.x] = 2
		elif rooms[at.y * wide + at.x] == 0:
			rooms[at.y * wide + at.x] = 1
	var reach: int = ceili(COUNTRY_REACH)
	for at: Vector2i in mountains:
		for dy: int in range(-reach, reach + 1):
			for dx: int in range(-reach, reach + 1):
				var x: int = at.x + dx
				var y: int = at.y + dy
				if x < 0 or y < 0 or x >= wide or y >= deep or rooms[y * wide + x] == 1:
					continue
				var share: float = 1.0 - smoothstep(1.5, COUNTRY_REACH, Vector2(dx, dy).length())
				values[y * wide + x] = maxi(values[y * wide + x], roundi(share * 255.0))
	return Image.create_from_data(wide, deep, false, Image.FORMAT_L8, values)

## The two pictures show_country() hands the rings, made by land_pictures() on the loader's thread (PERF.54) and given here before
## configure() (take_pictures()): {"catalogue", "overlay", "surface", "country": Image, "rock": Image or null}. Used once, where they
## were made of the map, the overlay and the land show_country() draws; else it makes them itself, in the frame.
var _pictures: Dictionary = {}

## The mountains' country (country_image()) and the regions' rock (RegionRock.region_rock_image()) of the map laid out on `layout`, as
## show_country() wants them, or {} where it would draw none. Pure: reads the map, the layout, the overlay and the land, writes
## nothing, so a loader's thread may make them before `layout` is the catalogue's (StartupWatch, LayoutPipeline.Options.land_prep).
static func land_pictures(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay, loaded: WorldSurfaceScript) -> Dictionary:
	if catalogue == null or layout == null or loaded == null or not loaded.loaded or not layout.has_land():
		return {}
	var palette: Dictionary = palette_for(overlay)
	return {"catalogue": catalogue, "overlay": overlay, "surface": loaded, "country": country_image(catalogue, loaded, layout),
		"rock": RegionRock.region_rock_image(catalogue, overlay, loaded, palette["rock_color"], null, layout), "noise": noise_image(),
		"paint": LandPaintScript.read(loaded)}

## Keeps land_pictures()' result for the next show_country().
func take_pictures(made: Dictionary) -> void:
	_pictures = made

## Hands the land's rings the mountains' country of the map (country_image()) and the regions' rock (region_rock_image()), or none.
func show_country() -> void:
	var on: bool = surface != null and surface.loaded and _land_catalogue != null and _land_catalogue.layout != null \
		and _land_catalogue.layout.has_land()
	if on:
		var made: Dictionary = _pictures
		_pictures = {}
		if made.is_empty() or made["catalogue"] != _land_catalogue or made["overlay"] != _land_overlay or made["surface"] != surface:
			made = land_pictures(_land_catalogue, _land_catalogue.layout, _land_overlay, surface)
		country = made["country"]
		country_texture = ImageTexture.create_from_image(country)
		var rock: Image = made["rock"]
		region_rock_texture = ImageTexture.create_from_image(rock) if rock != null else null
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("country_on", on)
		if on:
			each.set_shader_parameter("world_country", country_texture)
		each.set_shader_parameter("region_rock_on", on and region_rock_texture != null)
		if on and region_rock_texture != null:
			each.set_shader_parameter("world_region_rock", region_rock_texture)
	land_changed()

# --- The regions' rock (FEAT.91 package 14): RegionRock.region_rock_image(), handed to the rings by show_country() ---------------
## The regions' rock as the land's shader reads it (region_rock_image()).
var region_rock_texture: ImageTexture
var _land_overlay: MapOverlay

## The ground's height under a rectangle of the world: GroundHeight.at() at its middle once the layout reads the land;
## else the mean of the heights' texels it holds the middle of, and the height at its middle where it holds none, the
## sea's level outside the box.
func height_under(rect: Rect2) -> float:
	var read: GroundHeight = _land_catalogue.layout.ground if _land_catalogue != null and _land_catalogue.layout != null else null
	if read != null and read.has_land():
		var centre: Vector2 = rect.get_center()
		return read.at(centre.x * Grid.SIZE, -centre.y * Grid.SIZE)
	var texels: Rect2i = texels_of(rect, surface.texels)
	if texels.has_area():
		var total: float = 0.0
		for j: int in range(texels.position.y, texels.end.y):
			for i: int in range(texels.position.x, texels.end.x):
				total += surface.heights.get_pixel(i, j).r
		return total / (texels.size.x * texels.size.y)
	var middle: Vector2 = rect.get_center()
	return GroundHeight.surface_cell(surface, roundi(middle.x), roundi(middle.y))

## The base of the mask, and the grounds, roads and offsets the land draws the rooms of level 0 by (FIX.22), worked out
## over the whole of level 0 here, on the main thread: its rooms (with Discovery mode on, those discovered), then the
## footprints standing on it (those whose way in is known). Level 0 is the only floor the land draws rooms of -- on the
## ground, and on a storey over it where the distant map draws the ground floor under it -- so this is kept whatever
## level is drawn ("the zero level ... should be always kept in memory", the user, 2026-09-30): what is discovered later
## is taken in a room or a space at a time (add_discoveries()), and only another map, layout or ground floor
## (base_key()) or Discovery mode switched works it out again. `ground` is kept for the callers.
##
## The pass itself is GroundRaster.build(), the one a worker runs from the load's table (request_base();
## docs/current/world-streaming.md, "Level 0 residency"): here it is given the level's rows as the layout and the distant map's record have
## them just now (level_rows()), the DiscoveryPolicy's own knowledge, this thread's answer for a road's offsets
## (answer_offsets(), of offsets_of()) and no mipmaps, which a worker makes after (request_mipmaps()). The way where no
## worker's base stands (keep_base()): no table, a layout taken up a room at a time since, a result gone stale.
##
## A room or a footprint marks the mask's texels by GroundRaster.texel_value(), from what the rooms cover of a texel
## together and what the rooms and the footprints cover together, whatever order they came in; and each cell's ground,
## roads and offsets are those of the room or footprint that ranks first there (GroundRaster.Base.paint()), as the order of
## a whole pass had it: footprints over rooms, a room painted apart (not of one whole cell, or with a road through a
## secret door) over one of one whole cell, and a later room of the level over an earlier one. So a room or a space
## taken in on its own, at any time, leaves the same bytes as a whole pass would (tests/ground_model_smoke.gd).
func build_mask_base(catalogue: MapCatalogue, window: MapWindow, ground: bool) -> void:
	var build_started: int = Time.get_ticks_usec()
	Prof.begin("terrain.build_mask_base")
	count("mask_builds")
	rooms_drawn = level == 0 or ground
	var record: Dictionary = window.horizon.kept_level(0)
	var bare := PackedByteArray()
	var input: GroundRaster.BaseInput = takeup.base_input(catalogue, level_rows(catalogue, window.horizon, record, bare), false)
	input.bare = bare
	takeup._asking = catalogue
	takeup.take_base(GroundRaster.build(input), catalogue, record, window.horizon.room_ranks.bind(catalogue), false)
	_build_us += Time.get_ticks_usec() - build_started
	Prof.end("terrain.build_mask_base")

## The rooms of level 0 as rows for a base worked out here (build_mask_base()): MapHorizon.rooms_on(catalogue, 0) in
## the map's order, each with its rectangle as the layout has it now, its rank (MapHorizon.room_ranks()) and the
## colour, kind and roads its tile has in the distant map's batch of level 0 (`record`, MapHorizon.make_rooms()). A
## room the record has no tile of -- every room where no batch is kept -- cuts its hole and nothing of it is painted:
## its byte of `bare`, sized here, is 1. With Discovery mode on a room not entered is no part of the base, and its row
## is left empty but for its id. The table knows no levels and no rows by id, and is kept by nobody.
static func level_rows(catalogue: MapCatalogue, horizon: MapHorizon, record: Dictionary, bare: PackedByteArray) -> GroundModel.GroundTable:
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = catalogue.discovery
	var hidden: bool = policy.enabled
	var visited: Dictionary = policy.visited
	var ids: PackedStringArray = horizon.rooms_on(catalogue, 0)
	var ranks: Dictionary[String, int] = horizon.room_ranks(catalogue)
	var count: int = ids.size()
	var rects := PackedVector2Array()
	var row_colours := PackedColorArray()
	var row_kinds := PackedByteArray()
	var row_roads := PackedColorArray()
	var row_secret := PackedByteArray()
	var row_sides := PackedByteArray()
	var row_ranks := PackedInt32Array()
	rects.resize(count * 2)
	row_colours.resize(count)
	row_kinds.resize(count)
	row_roads.resize(count)
	row_secret.resize(count)
	row_sides.resize(count)
	row_ranks.resize(count)
	bare.resize(count)
	var painted: bool = record.has("kinds")
	var indices: Dictionary = record["indices"] if painted else {}
	var colours: PackedColorArray = record["colours"] if painted else PackedColorArray()
	var roads: PackedColorArray = record["roads"] if painted else PackedColorArray()
	var kinds: PackedByteArray = record["kinds"] if painted else PackedByteArray()
	var secret: Dictionary = record["secret_roads"] if painted else {}
	var secrets: bool = not secret.is_empty()
	for row: int in range(count):
		var id: String = ids[row]
		if hidden and not visited.has(id):
			continue
		var rect: Rect2 = layout.rect_of(id)
		rects[row * 2] = rect.position
		rects[row * 2 + 1] = rect.size
		if secrets and secret.has(id):
			row_secret[row] = 1
			row_sides[row] = GroundModel.secret_sides(catalogue, id)
		if not painted:
			bare[row] = 1
			continue
		var slot: int = int(indices.get(id, -1))
		if slot < 0:
			bare[row] = 1
			continue
		row_ranks[row] = ranks[id]
		row_colours[row] = colours[slot]
		row_kinds[row] = kinds[slot]
		row_roads[row] = roads[slot]
	var table := GroundModel.GroundTable.new()
	table.catalogue = catalogue
	table.layout = layout
	table.version = layout.version
	table.ids = ids
	table.rects = rects
	table.colours = row_colours
	table.kinds = row_kinds
	table.roads = row_roads
	table.secret = row_secret
	table.secret_sides = row_sides
	table.ranks = row_ranks
	table.rank_count = catalogue.rooms.size()
	table.stats = {"rooms": count, "of": "level"}
	return table

## Brings the base up to what is discovered: worked out whole where it is for something else (base_key()), else the
## discoveries since taken in (add_discoveries()), or, after the profile's knowledge was read again with the mode as it
## was (DiscoveryPolicy.configure()), what it adds (reconcile()).
func keep_base(catalogue: MapCatalogue, window: MapWindow) -> void:
	var policy: DiscoveryPolicy = catalogue.discovery
	if takeup.base_key(catalogue, window.horizon.kept_level(0)) != takeup._mask_base_key \
			or takeup.base.mask.size() != surface.width * surface.height * MASK_TEXELS * MASK_TEXELS:
		# A worker's, where one was made for this ground floor and still stands (take_built()), brought up to what was
		# discovered since below; one asked for and let wait (defer_base()), the base kept staying drawn until it
		# comes; else worked out here.
		var waiting: bool = not _base_later.is_empty() and takeup._built.is_empty() and takeup.jobs.busy(GroundTakeup.GROUND_BASE)
		if waiting and takeup._base_asked != null and takeup._base_asked.configured_at == policy.configured_at:
			return
		if not takeup.take_built(catalogue, window.horizon.kept_level(0), window.horizon.room_ranks.bind(catalogue), not waiting):
			if _defer and ask_later(catalogue, window):
				return
			_defer = false
			_base_later = {}
			build_mask_base(catalogue, window, true)
			return
		_defer = false
	if takeup._mask_revision == policy.map_revision:
		return
	if takeup._base_configured_at != policy.configured_at:
		if not discovery.reconcile(catalogue):
			build_mask_base(catalogue, window, true)
		return
	discovery.add_discoveries(catalogue, true)

## The mask of a storey with no ground floor under it: nothing marked.
func empty_mask() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(surface.width * surface.height * MASK_TEXELS * MASK_TEXELS)
	return bytes

## The base's mask by its name before step 8, which tests of other packages read (a forwarder for one round).
var _mask_base: PackedByteArray:
	get:
		return takeup.base.mask

## The main thread's time for the ground's work a frame, the distant map's (configure()).
var meter := GroundModel.FrameMeter.new()

## The distant map started its level 0 from `table` on a worker (MapHorizon.ground_started, or found so at
## take_ground()): the base is asked of a worker too, unless the base kept already stands for that table.
func seek_base(table: GroundModel.GroundTable) -> void:
	if table == null:
		return
	meter.begin()
	takeup.request_base(table)
	meter.end()

## On the main thread (jobs.poll()): a worker's base come (GroundRaster.build()), held until keep_base() asks for it;
## one let wait while the base kept stayed drawn (ask_later()) is taken up now, where the land is drawn, else at the
## next update_mask().
func hold_base(result: Variant) -> void:
	takeup._base_asked = null
	if result is Dictionary:
		takeup._built = result
	if _base_later.is_empty():
		return
	var later: Dictionary = _base_later
	_base_later = {}
	var catalogue: MapCatalogue = later["catalogue"]
	var window: MapWindow = later["window"]
	if not is_instance_valid(catalogue) or not is_instance_valid(window) or not is_same(window.catalogue, catalogue):
		return
	# Should it no longer stand (the mode switched again meanwhile), the next is let wait too.
	_defer = true
	_mask_key = ""
	if visible:
		update_mask(catalogue, window)

## Says that the next base to be worked out whole may be asked of a worker while the base kept stays drawn, instead of
## being worked out on this thread in the frame that wants it: for a switch of Discovery mode by hand
## (MapExplorer.toggle_discovery()), where the land showing the old mode's rooms for a few frames more costs
## nothing and the frame that worked the base out was 70-360 ms long.
func defer_base() -> void:
	_defer = true

var _defer: bool = false
## The map and the window a base let wait is for (ask_later()), {} for none.
var _base_later: Dictionary = {}

## Asks a worker for the base the ground floor kept wants now, from its record's rows (MapHorizon.ground_table()), and
## lets the base kept stay as it is until it comes (hold_base()). Whether it was let wait: not for a small level,
## which is worked out here in no time, nor without a base to draw meanwhile, a record or the load's offsets.
func ask_later(catalogue: MapCatalogue, window: MapWindow) -> bool:
	var record: Dictionary = window.horizon.kept_level(0)
	if not record.has("kinds") or (record["indices"] as Dictionary).size() <= MapHorizon.SPREAD_ROOMS \
			or takeup.base.mask.size() != surface.width * surface.height * MASK_TEXELS * MASK_TEXELS or not takeup._mask_ready:
		return false
	var table: GroundModel.GroundTable = window.horizon.ground_table(catalogue)
	if table == null:
		return false
	var policy: DiscoveryPolicy = catalogue.discovery
	var asked: bool = takeup._base_asked != null and is_same(takeup._base_asked.table, table) \
		and takeup._base_asked.configured_at == policy.configured_at and takeup.jobs.busy(GroundTakeup.GROUND_BASE)
	if not asked and not takeup.request_base(table):
		return false
	_base_later = {"catalogue": catalogue, "window": window}
	count("base_deferred")
	return true

## The distant map's level 0 is made (MapHorizon.level_made, after whoever takes the base up at that): a worker's base
## still held is let go where the base kept stands for the level as it is -- made again with the same rooms, say for
## another origin -- and nothing will ask for it.
func drop_built(made_frame: StringName, made_level: int) -> void:
	if made_frame != MapLayout.WORLD or made_level != 0 or takeup._built.is_empty() or _horizon == null:
		return
	var catalogue: MapCatalogue = _horizon._kept_catalogue
	if catalogue != null and takeup.base_key(catalogue, _horizon.kept_level(0)) == takeup._mask_base_key:
		takeup._built = {}

# The roads' offsets, their cache and the load's input (SecretWays, src/runtime/ground/secret_ways.gd), read through `ways`.
var ways := SecretWays.new()

## Takes up the ground's input a load worked out (LayoutResult.ground; docs/current/world-streaming.md, "Level 0 residency"), after
## LayoutPipeline.commit() and configure(): the roads' offsets of level 0 are then looked up, not worked out on this
## thread (offsets_of()). Null forgets it. Main thread.
##
## Where the distant map is making its level 0 from the load's table on a worker just now (the load's start), the base
## is asked of a worker too, from the same table (seek_base(); step 7).
func take_ground(input: GroundModel.GroundInput) -> void:
	ways._ground = input
	ways._ground_key = "" if input == null or input.layout == null else SecretWays.offsets_key_for(input.catalogue, input.layout)
	if input != null and _horizon != null:
		seek_base(_horizon.making_table())

## The whole-map view draws no room in detail, so everything may stand at its height.
## How strongly the areas are drawn from far out, 0 to 1 (world_terrain.gdshader's area_amount; CameraController
## area_amount()). Set on the rings' materials only when it changes.
var area_amount: float = 0.0

func set_area_amount(amount: float) -> void:
	var now: float = snappedf(clampf(amount, 0.0, 1.0), 0.01)
	if is_equal_approx(now, area_amount):
		return
	area_amount = now
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("area_amount", area_amount)

## The Zones over the areas' tint (FEAT.6 b-e; world_terrain.gdshader's zone_map, zones_on, zone_hover): the map of the
## cells' Zones (ZoneMap.image(), null for none), and the Zone under the pointer (its number, 0 for none). Set on the
## rings' materials only when they change.
var zone_texture: Texture2D = null
var zone_hover: int = 0

func set_zones(texture: Texture2D) -> void:
	if texture == zone_texture:
		return
	zone_texture = texture
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("zone_map", texture)
		each.set_shader_parameter("zones_on", texture != null)

func set_zone_hover(number: int) -> void:
	if number == zone_hover:
		return
	zone_hover = number
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("zone_hover", number)

func set_overview(on: bool) -> void:
	if on == overview:
		return
	overview = on
	push()

## Hands every material standing on the surface where the character is.
func push() -> void:
	var on: float = 1.0 if active and surface != null and surface.loaded else 0.0
	for each: ShaderMaterial in bound:
		each.set_shader_parameter("world_on", on)
		each.set_shader_parameter("world_focus", focus_xz)
		each.set_shader_parameter("world_focus_height", 0.0 if absolute else focus_height)
		each.set_shader_parameter("world_ramp_near", 0.0 if overview or absolute else RAMP_NEAR)
		each.set_shader_parameter("world_ramp_far", 0.0 if overview or absolute else RAMP_FAR)

## Where the character stands, each frame, for the cutaway along the line of sight: off in first person, as much as
## `strength` (0 to 1, CameraController.land_cut()), third person's (`low`, ThirdPersonCamera.cut()) or the high view's.
func look(at: Vector3, camera: Camera3D, on: bool, strength: float = 1.0, low: bool = false) -> void:
	var orthographic: float = 1.0 if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 0.0
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("look_at", at)
		ThirdPersonCamera.cut(each, low)
		each.set_shader_parameter("cutaway", clampf(strength, 0.0, 1.0) if on else 0.0)
		each.set_shader_parameter("orthographic", orthographic)

## How dark the land is drawn, and from where: as the distant map is (MapHorizon.set_darkness).
func set_darkness(value: float, point: Vector3, reach: float) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("darkness", value)
		each.set_shader_parameter("focus", Vector2(point.x, point.z))
		each.set_shader_parameter("reach", maxf(reach, 1.0))

## The open sky's light on the land, as on the distant map (MapHorizon.set_tint).
func set_tint(value: Color) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("sky_tint", Vector3(value.r, value.g, value.b))

## The light the rooms are lit by (MapLighting.flat_light()), which the land is drawn in wholly: it lies
## round the rooms, and a colour of it must come out as the same colour on their ground does.
func set_light(light: Dictionary) -> void:
	set_land_lit(bool(light.get("natural", false)))
	for each: ShaderMaterial in materials:
		MapHorizon.apply_light(each, light, 1.0)
		if _land_lit:
			each.set_shader_parameter("relief_share", float(light.get("relief", 0.0)))

## Graphics > Land light (FEAT.382 C): the rings drawn by the land's lit variant (LAND_LIT: the renderer lights the land as a room)
## or by its own unshaded light (Map). Ring 0 while the bake draws it is the bake's to change (LandBake.set_lit()). The lit
## variant is made the first time Natural is asked for, and compiles then.
func set_land_lit(on: bool) -> void:
	if on == _land_lit:
		return
	_land_lit = on
	if on and _lit_shader == null:
		_lit_shader = LandBakeScript.variant("LAND_LIT")
	var full: Shader = _lit_shader if on else SHADER
	for each: ShaderMaterial in materials:
		if land_bake == null or each != land_bake.live:
			each.shader = full
	if land_bake != null:
		land_bake.set_lit(on, full)

var _land_lit: bool = false
var _lit_shader: Shader = null

## How far a point is lifted, the shader's world_lift(): its height over the character's, eased in
## from `near` to `far` units from the character's room.
static func lift(point_height: float, character_height: float, distance: float, near: float = RAMP_NEAR, far: float = RAMP_FAR) -> float:
	var ramp: float = 1.0 if far <= near else smoothstep(near, far, distance)
	return (point_height - character_height) * ramp
