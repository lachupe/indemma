extends Node3D


const SHADER: Shader = preload("res://src/runtime/world/shaders/world_terrain.gdshader")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LandPaintScript = preload("res://src/runtime/map/land_paint.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const Ring0TilesScript = preload("res://src/runtime/world/ring0_tiles.gd")
const MOUNTAIN_MAPS: Dictionary[String, String] = {
	"ms_rock_map": "res://assets/mountain/rock_albedo_height.png",
	"ms_scree_map": "res://assets/mountain/scree_albedo_height.png",
	"ms_normal_map": "res://assets/mountain/mountain_normals.png",
	"ms_snow_map": "res://assets/mountain/snow_normal.png",
}
const GROUND_MAPS: Dictionary[String, String] = {
	"gs_albedo_map": "res://assets/ground/ground_albedo_height.webp",
	"gs_normal_map": "res://assets/ground/ground_normals.webp",
}
const RAMP_NEAR: float = 200.0
const RAMP_FAR: float = 600.0
const GRID: int = 96
const GRID_FINE: int = 192
const FINEST: float = 2.0
const NEXT_SPACING: float = 8.0
const LEVELS: int = 8
const LATTICE: float = 1.0
const SKIRT_FINE: float = 2.0
const SKIRT_MOST: float = 24.0
const REACH: float = 340.0
const MASK_TEXELS: int = GroundRaster.MASK_TEXELS

var surface: WorldSurfaceScript:
	set(value):
		surface = value
		takeup.surface = value
var materials: Array[ShaderMaterial] = []
var _near_bound: int = -1
var rings: Array[MeshInstance3D] = []
var bound: Array[ShaderMaterial] = []
var origin := Vector3i.ZERO
var active: bool = false
var absolute: bool = false
var overview: bool = false
var level: int = 0
var focus_xz := Vector2.ZERO
var focus_height: float = 0.0
var noise_texture: ImageTexture
var paint: LandPaintScript = LandPaintScript.new()
var _mask_key: String = ""
var _build_us: int = 0
var _centre := Vector2.INF

const ROOM_KIND_STEP: int = GroundRaster.ROOM_KIND_STEP
const ROAD_STEP: float = GroundRaster.ROAD_STEP
const OFFSET_STEP: float = 16.0
const OFFSET_ZERO: int = GroundRaster.OFFSET_ZERO
var rooms_drawn: bool = false
var _horizon: MapHorizon
var _grid: bool = false
var _grid_soft: bool = false
var _water_handed: int = -1
var land_bake: Node = null
var land_detail: String = ""
var _ring0_cut: String = ""
var _ring0_sub: int = RING0_SUB
var ring0_tiles: Node3D = null
var _followed := Vector2.INF
var way_out := Vector2.INF
var _land_catalogue: MapCatalogue
var _hidden_key := Vector3i(-1, -1, -1)
var stats: Dictionary = {}

var takeup := GroundTakeup.new()
var textures: GroundTextures
var discovery: GroundDiscovery

var water: WaterReachesScript

func _init() -> void:
	name = "WorldTerrain"
	visible = false
	water = WaterReachesScript.new()
	add_child(water)
	textures = GroundTextures.new(self)
	discovery = GroundDiscovery.new(self)
	ways.stats = stats
	takeup.stats = stats
	takeup.ways = ways
	takeup.adopt_chain = textures.adopt_chain
	takeup.bind_mask = textures.bind_mask
	takeup.hold_base = hold_base
	takeup.spaces_index = GroundDiscovery.spaces_index
	takeup.foot_of = GroundDiscovery.foot_of

func configure(loaded: WorldSurfaceScript, window: MapWindow, others: Array[ShaderMaterial]) -> void:
	surface = loaded
	origin = window.origin
	_window = weakref(window)
	_cuts = {}
	_cuts_version += 1
	_cuts_pushed = []
	_holes_key = []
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
	if not is_same(takeup.ground_jobs, _horizon.ground_jobs):
		takeup.jobs.drain()
		takeup.ground_jobs = _horizon.ground_jobs
	takeup.jobs.bump(GroundTakeup.GROUND_JOBS)
	takeup.jobs.bump(GroundTakeup.GROUND_BASE)
	takeup._base_asked = null
	takeup._built = {}
	takeup._base_table = null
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
		GpuReadback.keep_image(noise_texture, noise)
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
		each.set_shader_parameter("world_sea_mask", surface.sea_mask_texture)
		surface.bind_faces_and_cover(each)
		each.set_shader_parameter("noise_map", noise_texture)
		each.set_shader_parameter("base", -ReliefMaths.LAND_UNDER)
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

const PALETTE: Dictionary = {
	"grass_color": "6a7357", "meadow_color": "6f7659", "brush_color": "646c55", "forest_color": "485c45",
	"marsh_color": "5d6752", "rock_color": "62625e", "high_rock_color": "83837d", "scree_color": "85806e", "snow_color": "d8d9d4",
	"shore_color": "89857f", "water_color": "3e4f57", "river_color": "212e2b", "road_color": "7b6f57",
	"deep_sea_color": "2f5372",
}
const PALETTE_TERRAINS: Dictionary = {
	"grass_color": "FIELD", "brush_color": "BRUSH", "forest_color": "FOREST", "rock_color": "MOUNTAINS",
}
const MEADOW_TURN := Color(1.047, 1.026, 1.023)
const MARSH_TURN := Color(1.08, 1.06, 0.89)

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

static func ring_spacing(index: int) -> float:
	return FINEST if index == 0 else NEXT_SPACING * pow(2.0, index - 1)

static func ring_grid(index: int) -> int:
	return GRID_FINE if index == 0 else GRID

static func ring_coarse(index: int) -> float:
	return ring_spacing(index + 1) if index + 1 < LEVELS else ring_spacing(index) * 2.0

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
			var a: int = j * side + i
			var b: int = a + 1
			var c: int = a + side
			var d: int = c + 1
			var tris: Array[int]
			if ((i + j) & 1) == 0:
				tris = [a, b, d, a, d, c]
			else:
				tris = [a, b, c, b, d, c]
			for k: int in range(6):
				indices[at + k] = tris[k]
			at += 6
	var border: Array[PackedInt32Array] = []
	for edge: int in range(4):
		var line := PackedInt32Array()
		for k: int in range(side):
			match edge:
				0: line.append(k)
				1: line.append(grid * side + k)
				2: line.append(k * side)
				3: line.append(k * side + grid)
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

const RING0_SUB: int = 4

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
			if ((i / sub + parent_j) & 1) == 0:
				indices[n] = a; indices[n + 1] = b; indices[n + 2] = d
				indices[n + 3] = a; indices[n + 4] = d; indices[n + 5] = c
			else:
				indices[n] = a; indices[n + 1] = b; indices[n + 2] = c
				indices[n + 3] = b; indices[n + 4] = d; indices[n + 5] = c
			n += 6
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

static func mountain_surface_maps() -> Dictionary[String, Texture]:
	return surface_maps(MOUNTAIN_MAPS, "MUME_MOUNTAIN_SURFACE", "mountain", "the mountains keep their old flat rock and snow")


static func ground_surface_maps() -> Dictionary[String, Texture]:
	return CoverCodecs.checked_ground(surface_maps(GROUND_MAPS, "MUME_GROUND_SURFACE", "ground", "the land keeps its old grass and wood"))


func build_rings() -> void:
	Prof.begin("terrain.build_rings")
	var started: int = Time.get_ticks_msec()
	var vertices: int = 0
	var mountain_maps: Dictionary[String, Texture] = mountain_surface_maps()
	var ground_maps: Dictionary[String, Texture] = ground_surface_maps()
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

func _process(_delta: float) -> void:
	FrameBudget.begin(&"land")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	stats["mask_frame_most_us"] = maxi(int(stats.get("mask_frame_most_us", 0)), takeup._frame_work_us)
	takeup._frame_work_us = 0
	meter.begin()
	takeup.jobs.poll(1)
	meter.end()
	Prof.begin("terrain.show_settled")
	show_settled()
	Prof.end("terrain.show_settled")
	if _horizon != null:
		_horizon.set_land_over(rooms_drawn and active and is_visible_in_tree() and surface != null and surface.loaded)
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
		LandBakeScript.frame(self, true)
		return
	textures.update_detail()
	var viewport: Viewport = get_viewport()
	var camera: Camera3D = viewport.get_camera_3d() if viewport != null else null
	if camera == null:
		return
	var eye: Transform3D = camera.global_transform
	var ahead: Vector3 = -eye.basis.z
	var point: Vector3 = eye.origin
	if ahead.y < -0.05:
		point = eye.origin + ahead * ((global_position.y + focus_height - eye.origin.y) / ahead.y)
	follow_point(Vector2(point.x, point.z) - Vector2(global_position.x, global_position.z))
	follow_near(Vector2(point.x, point.z) - Vector2(global_position.x, global_position.z))
	water.follow(Vector2(point.x, point.z) - Vector2(global_position.x, global_position.z))
	LandBakeScript.frame(self, false)

static func ring0_sub_of(cut: String) -> int:
	return 1 if cut == "adaptive" else int(cut)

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

func land_changed() -> void:
	if land_bake != null:
		land_bake.changed()

func near_ground() -> GroundHeight:
	if surface == null or not surface.loaded or _land_catalogue == null or _land_catalogue.layout == null:
		return null
	var ground: GroundHeight = _land_catalogue.layout.ground
	return ground if ground != null and ground.has_grid() else null

func land_snapshot(catalogue: MapCatalogue) -> LandHeight:
	if not is_inside_tree() or not visible or surface == null or not surface.loaded or materials.is_empty():
		return null
	var material: ShaderMaterial = materials[0]
	var made := LandHeight.new()
	made.heights = surface.heights
	var ground: GroundHeight = near_ground()
	if ground != null and NearWindow.of(ground).texture != null:
		made.near = NearWindow.of(ground).image
		made.near_rect = NearWindow.of(ground).rect()
	made.box = _shader_value(material, "world_box", made.box)
	made.origin = _shader_value(material, "world_origin", made.origin)
	made.on = float(_shader_value(material, "world_on", 0.0)) > 0.5
	made.focus = _shader_value(material, "world_focus", made.focus)
	made.focus_height = _shader_value(material, "world_focus_height", 0.0)
	made.ramp_near = _shader_value(material, "world_ramp_near", 200.0)
	made.ramp_far = _shader_value(material, "world_ramp_far", 600.0)
	made.base = _shader_value(material, "base", made.base)
	made.node_y = global_position.y
	if bool(_shader_value(material, "owned_on", false)):
		made.owned = owned_image
	var land_ground: GroundHeight = catalogue.layout.ground if catalogue != null else null
	made.ground = land_ground if land_ground != null and land_ground.has_fine() else null
	return made

static func _shader_value(material: ShaderMaterial, name: String, otherwise: Variant) -> Variant:
	var value: Variant = material.get_shader_parameter(name)
	return otherwise if value == null else value

func follow_near(at: Vector2) -> void:
	var ground: GroundHeight = near_ground()
	if ground == null:
		return
	var cell := Vector2(at.x / Grid.SIZE + origin.x, -at.y / Grid.SIZE + origin.y)
	if NearWindow.of(ground).follow(cell) or _near_bound != NearWindow.of(ground).version:
		_near_bound = NearWindow.of(ground).version
		for each: ShaderMaterial in materials:
			NearWindow.of(ground).bind(each)
		if water != null and water.material != null: NearWindow.of(ground).bind(water.material)
		paint.follow(ground, surface)
		for each: ShaderMaterial in materials:
			paint.bind(each)
		land_changed()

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
			var tile: Vector2i = Ring0TilesScript.tile_of(at)
			centre = Ring0TilesScript.square_centre(tile)
			half = Ring0TilesScript.square_half()
			ring0_tiles.show_square(tile)
		rings[index].position = Vector3(centre.x, 0.0, centre.y)
		materials[index].set_shader_parameter("inner", previous if index > 0 else Vector4.ZERO)
		materials[index].set_shader_parameter("ring_centre", centre + world)
		previous = Vector4(centre.x - half, centre.y - half, centre.x + half, centre.y + half) \
			+ Vector4(global_position.x, global_position.z, global_position.x, global_position.z)

const MOST_CUTS: int = 16
const CELL_EDGE: float = 0.01
const HOLE_ROUND: float = 0.6
var _cuts: Dictionary = {}
var _cuts_version: int = 0
var _cuts_pushed: Array = []
var _holes_key: Array = []
var _cuts_over: int = 0
var _window: WeakRef = null

func set_cuts(by: StringName, rects: Array[Rect2], rounded: bool = false) -> void:
	if rects.is_empty():
		if not _cuts.has(by):
			return
		_cuts.erase(by)
	else:
		_cuts[by] = [rects.duplicate(), rounded]
	_cuts_version += 1
	push_cuts()

func cuts_of(by: StringName) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _cuts.has(by):
		rects.assign(_cuts[by][0])
	return rects

func cuts_drawn() -> int:
	return 0 if materials.is_empty() else int(materials[0].get_shader_parameter("land_cut_count"))

func plan_of(xz: Rect2) -> Rect2:
	var a := Vector2((xz.position.x - global_position.x) / Grid.SIZE + origin.x, origin.y - (xz.end.y - global_position.z) / Grid.SIZE)
	return Rect2(a, xz.size / Grid.SIZE)

func global_of(plan: Rect2) -> Rect2:
	var a := Vector2((plan.position.x - origin.x) * Grid.SIZE + global_position.x, (origin.y - plan.end.y) * Grid.SIZE + global_position.z)
	return Rect2(a, plan.size * Grid.SIZE)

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
	var over: int = maxi(all.size() - MOST_CUTS, 0)
	if over != _cuts_over:
		_cuts_over = over
		if over > 0:
			push_warning("WorldTerrain: %d land cuts, the shader holds %d: the %d farthest (nearest dropped %.0f m from the focus) drawn uncut"
				% [all.size(), MOST_CUTS, over, sqrt(float(all[MOST_CUTS][0]))])
	return [rects, rounds, mini(all.size(), MOST_CUTS)]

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

static func cut_at(cut: Array, point: Vector2) -> bool:
	if (cut[0] as Dictionary).has(Vector2i(roundi(point.x), roundi(point.y))):
		return true
	for rect: Rect2 in cut[1]:
		if rect.has_point(point):
			return true
	return false

func cuts_dropped() -> int:
	return _cuts_over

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

func follow_way_holes() -> void:
	var window: MapWindow = _window.get_ref() as MapWindow if _window != null else null
	if window == null:
		return
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue) if window.catalogue != null else null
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

func follow(catalogue: MapCatalogue, window: MapWindow, id: String) -> void:
	if surface == null or not surface.loaded or catalogue == null or not catalogue.rooms.has(id):
		return
	var layout: MapLayout = catalogue.layout
	var rect: Rect2 = layout.rect_of(id)
	var middle: Vector2 = rect.get_center()
	level = layout.storey_of(id)
	active = window.active_frame == MapLayout.WORLD
	focus_xz = map_xz(middle)
	focus_height = height_under(rect)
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

var owned_texture: ImageTexture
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

func update_mask(catalogue: MapCatalogue, window: MapWindow) -> void:
	meter.begin()
	Prof.begin("terrain.update_mask")
	update_mask_now(catalogue, window)
	Prof.end("terrain.update_mask")
	meter.end()

func update_mask_now(catalogue: MapCatalogue, window: MapWindow) -> void:
	var ground: bool = level > 0 and window.horizon.ground_below.visible
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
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
	rooms_drawn = level == 0 or ground
	if rooms_drawn:
		keep_base(catalogue, window)
	count("base_us", Time.get_ticks_usec() - started_usec)
	takeup.mask_texels = takeup.base.texels if rooms_drawn else 0
	takeup.mask_cells = takeup.mask_texels / (MASK_TEXELS * MASK_TEXELS)
	var handed: int = Time.get_ticks_usec()
	textures.upload_grounds()
	takeup.request_mipmaps()
	textures.bind_mask()
	count("upload_us", Time.get_ticks_usec() - handed)
	stats["mask_ms"] = Time.get_ticks_msec() - started
	count("mask_us", Time.get_ticks_usec() - started_usec)
	count("mask_updates")
	takeup._frame_work_us += Time.get_ticks_usec() - started_usec - _build_us
	textures.update_sight(catalogue)
	land_changed()

func settle_ground() -> void:
	textures.upload_grounds()
	takeup.request_mipmaps()
	var rounds: int = 0
	while takeup.jobs.pending() > 0 and rounds < 64:
		takeup.jobs.drain()
		takeup.jobs.poll(1 << 30)
		rounds += 1

func _exit_tree() -> void:
	if QuitExit.planned():
		QuitClock.mark("the land's jobs left running (the process ends without the free)")
		return
	takeup.jobs.drain(false)
	QuitClock.mark("the land's jobs drained")

func count(key: String, by: int = 1) -> void:
	stats[key] = int(stats.get(key, 0)) + by

func prepare_base(catalogue: MapCatalogue, window: MapWindow) -> void:
	if visible or surface == null or not surface.loaded or catalogue == null or window.horizon.kept_level(0).is_empty():
		return
	_preparing = {"catalogue": catalogue, "window": window}

var _preparing: Dictionary = {}

func progress() -> Vector2i:
	return Vector2i.ZERO if _preparing.is_empty() else Vector2i(0, 1)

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

func texels_of(rect: Rect2, per_cell: int) -> Rect2i:
	var first_i: int = maxi(0, ceili((rect.position.x - surface.west + 0.5) * per_cell - 0.5))
	var end_i: int = mini(surface.width * per_cell, ceili((rect.end.x - surface.west + 0.5) * per_cell - 0.5))
	var first_j: int = maxi(0, floori((surface.north + 0.5 - rect.end.y) * per_cell - 0.5) + 1)
	var end_j: int = mini(surface.height * per_cell, floori((surface.north + 0.5 - rect.position.y) * per_cell - 0.5) + 1)
	return Rect2i(first_i, first_j, maxi(end_i - first_i, 0), maxi(end_j - first_j, 0))

func mark_rect(bytes: PackedByteArray, rect: Rect2, into: Variant = null, value: int = 255) -> int:
	var partial: Dictionary = into if into is Dictionary else takeup.base.partial
	return GroundRaster.mark_in(bytes, rect, partial, surface.west, surface.north, surface.width, surface.height, value)

const FOOTPRINT_MARK: int = GroundRaster.FOOTPRINT_MARK
const COVER_ALL: int = GroundRaster.COVER_ALL
const FOOT_BLEND: int = GroundRaster.FOOT_BLEND

func show_settled() -> void:
	if surface == null or not surface.loaded or _land_catalogue == null or _land_catalogue.layout == null:
		return
	var layout: MapLayout = _land_catalogue.layout
	if not layout.has_land():
		return
	var settled: SettledLand = SettledLand.of(layout)
	if settled == null:
		return
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(_land_catalogue)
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


const COUNTRY_REACH: float = 3.6
var country_texture: ImageTexture
var country: Image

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

var _pictures: Dictionary = {}

static func land_pictures(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay, loaded: WorldSurfaceScript) -> Dictionary:
	if catalogue == null or layout == null or loaded == null or not loaded.loaded or not layout.has_land():
		return {}
	var palette: Dictionary = palette_for(overlay)
	return {"catalogue": catalogue, "overlay": overlay, "surface": loaded, "stamp": layout_stamp(layout),
		"country": country_image(catalogue, loaded, layout),
		"rock": RegionRock.region_rock_image(catalogue, overlay, loaded, palette["rock_color"], null, layout), "noise": noise_image(),
		"paint": LandPaintScript.read(loaded)}

func take_pictures(made: Dictionary) -> void:
	_pictures = made

static func layout_stamp(layout: MapLayout) -> PackedInt64Array:
	var drawn := PackedStringArray()
	for room: String in layout.rects.realised:
		if layout.rects.realised[room] == MapLayout.WORLD:
			drawn.append("%s@%s" % [room, layout.cell_of(room)])
	drawn.sort()
	return PackedInt64Array([layout.get_instance_id(), layout.places.version, layout.surface_version, layout.elevation_version,
		"|".join(drawn).hash()])

static func pictures_hold(made: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay, loaded: WorldSurfaceScript) -> bool:
	return not made.is_empty() and made["catalogue"] == catalogue and made["overlay"] == overlay and made["surface"] == loaded \
		and catalogue.layout != null and made["stamp"] == layout_stamp(catalogue.layout)

func show_country() -> void:
	var on: bool = surface != null and surface.loaded and _land_catalogue != null and _land_catalogue.layout != null \
		and _land_catalogue.layout.has_land()
	if on:
		var made: Dictionary = _pictures
		_pictures = {}
		if not pictures_hold(made, _land_catalogue, _land_overlay, surface):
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

var region_rock_texture: ImageTexture
var _land_overlay: MapOverlay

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

static func level_rows(catalogue: MapCatalogue, horizon: MapHorizon, record: Dictionary, bare: PackedByteArray) -> GroundTable:
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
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
			row_sides[row] = catalogue.layout.ground.secret_sides(id)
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
	var table := GroundTable.new()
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

func keep_base(catalogue: MapCatalogue, window: MapWindow) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if takeup.base_key(catalogue, window.horizon.kept_level(0)) != takeup._mask_base_key \
			or takeup.base.mask.size() != surface.width * surface.height * MASK_TEXELS * MASK_TEXELS:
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

func empty_mask() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(surface.width * surface.height * MASK_TEXELS * MASK_TEXELS)
	return bytes

var _mask_base: PackedByteArray:
	get:
		return takeup.base.mask

var meter := FrameMeter.new()

func seek_base(table: GroundTable) -> void:
	if table == null:
		return
	meter.begin()
	takeup.request_base(table)
	meter.end()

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
	_defer = true
	_mask_key = ""
	if visible:
		update_mask(catalogue, window)

func defer_base() -> void:
	_defer = true

var _defer: bool = false
var _base_later: Dictionary = {}

func ask_later(catalogue: MapCatalogue, window: MapWindow) -> bool:
	var record: Dictionary = window.horizon.kept_level(0)
	if not record.has("kinds") or (record["indices"] as Dictionary).size() <= MapHorizon.SPREAD_ROOMS \
			or takeup.base.mask.size() != surface.width * surface.height * MASK_TEXELS * MASK_TEXELS or not takeup._mask_ready:
		return false
	var table: GroundTable = window.horizon.ground_table(catalogue)
	if table == null:
		return false
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var asked: bool = takeup._base_asked != null and is_same(takeup._base_asked.table, table) \
		and takeup._base_asked.configured_at == policy.configured_at and takeup.jobs.busy(GroundTakeup.GROUND_BASE)
	if not asked and not takeup.request_base(table):
		return false
	_base_later = {"catalogue": catalogue, "window": window}
	count("base_deferred")
	return true

func drop_built(made_frame: StringName, made_level: int) -> void:
	if made_frame != MapLayout.WORLD or made_level != 0 or takeup._built.is_empty() or _horizon == null:
		return
	var catalogue: MapCatalogue = _horizon._kept_catalogue
	if catalogue != null and takeup.base_key(catalogue, _horizon.kept_level(0)) == takeup._mask_base_key:
		takeup._built = {}

var ways := SecretWays.new()

func take_ground(input: GroundInput) -> void:
	ways._ground = input
	ways._ground_key = "" if input == null or input.layout == null else SecretWays.offsets_key_for(input.catalogue, input.layout)
	if input != null and _horizon != null:
		seek_base(_horizon.making_table())

var area_amount: float = 0.0

func set_area_amount(amount: float) -> void:
	var now: float = snappedf(clampf(amount, 0.0, 1.0), 0.01)
	if is_equal_approx(now, area_amount):
		return
	area_amount = now
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("area_amount", area_amount)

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

func push() -> void:
	var on: float = 1.0 if active and surface != null and surface.loaded else 0.0
	for each: ShaderMaterial in bound:
		each.set_shader_parameter("world_on", on)
		each.set_shader_parameter("world_focus", focus_xz)
		each.set_shader_parameter("world_focus_height", 0.0 if absolute else focus_height)
		each.set_shader_parameter("world_ramp_near", 0.0 if overview or absolute else RAMP_NEAR)
		each.set_shader_parameter("world_ramp_far", 0.0 if overview or absolute else RAMP_FAR)

func look(at: Vector3, camera: Camera3D, on: bool, strength: float = 1.0, low: bool = false) -> void:
	var orthographic: float = 1.0 if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 0.0
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("look_at", at)
		ThirdPersonCamera.cut(each, low)
		each.set_shader_parameter("cutaway", clampf(strength, 0.0, 1.0) if on else 0.0)
		each.set_shader_parameter("orthographic", orthographic)

func set_darkness(value: float, point: Vector3, reach: float) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("darkness", value)
		each.set_shader_parameter("focus", Vector2(point.x, point.z))
		each.set_shader_parameter("reach", maxf(reach, 1.0))

func set_tint(value: Color) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("sky_tint", Vector3(value.r, value.g, value.b))

func set_light(light: Dictionary) -> void:
	set_land_lit(bool(light.get("natural", false)))
	for each: ShaderMaterial in materials:
		MapHorizon.apply_light(each, light, 1.0)
		if _land_lit:
			each.set_shader_parameter("relief_share", float(light.get("relief", 0.0)))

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

static func lift(point_height: float, character_height: float, distance: float, near: float = RAMP_NEAR, far: float = RAMP_FAR) -> float:
	var ramp: float = 1.0 if far <= near else smoothstep(near, far, distance)
	return (point_height - character_height) * ramp
