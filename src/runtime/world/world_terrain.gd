extends Node3D


const SHADER: Shader = preload("res://src/runtime/world/shaders/world_terrain_sampled.gdshader")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LandPaintScript = preload("res://src/runtime/map/land_paint.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const Ring0TilesScript = preload("res://src/runtime/world/ring0_tiles.gd")
const LandRingsScript = preload("res://src/runtime/world/land_rings.gd")
const RAMP_NEAR: float = 200.0
const RAMP_FAR: float = 600.0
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
var _near_window: NearWindow = null
var _said_local: Dictionary[String, bool] = {}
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
var _mask_whole_key: String = ""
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
var materials_unseen: Callable
var far_levels: FarLevelsWindow = null
var _far_bound: String = ""
var land_detail: String = ""
var _ring0_cut: String = ""
var _ring0_sub: int = RING0_SUB
var ring0_tiles: Node3D = null
var _followed := Vector2.INF
var way_out := Vector2.INF
var _land_catalogue: MapCatalogue
var _ground_maps: Dictionary[String, Texture] = {}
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
	water.levels_changed.connect(land_changed_in.bind("the water levels"))
	textures = GroundTextures.new(self)
	discovery = GroundDiscovery.new(self)
	ways.stats = stats
	takeup.stats = stats
	takeup.ways = ways
	takeup.adopt_chain = textures.adopt_chain
	takeup.bind_mask = textures.bind_mask
	takeup.mask_changed = mask_taken
	takeup.hold_base = hold_base
	takeup.spaces_index = GroundDiscovery.spaces_index

func configure(loaded: WorldSurfaceScript, window: MapWindow, others: Array[ShaderMaterial]) -> void:
	surface = loaded
	origin = window.origin
	_window = weakref(window)
	_cuts = {}
	_cuts_version += 1
	_cuts_pushed = []
	_holes_key = []
	window.surround.terrain = self
	window.surround.land_inputs = null
	_near_bound = -1
	_horizon = window.horizon
	_mask_key = ""
	takeup.reset_mask()
	_base_later = {}
	textures.reset_detail()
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
	takeup._base_table = null
	meter = _horizon.meter
	_horizon.ground_wait = takeup.base_pending
	if not _horizon.ground_started.is_connected(seek_base):
		_horizon.ground_started.connect(seek_base)
		_horizon.level_made.connect(drop_built)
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
	RoomAttach.bind_floor_maps(window.catalogue, _ground_maps)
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
	var made: Dictionary = _pictures if not _pictures.is_empty() and _pictures["surface"] == surface else {}
	_pictures = {}
	land_inputs = made["inputs"] if made.has("inputs") else LandInputsFile.open(surface.bake_dir)
	window.surround.land_inputs = land_inputs
	var made_noise: Variant = made.get("noise")
	var made_paint: Variant = made.get("paint")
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
		var noise: Image = made_noise if made_noise is Image else LandBind.noise_image()
		noise_texture = ImageTexture.create_from_image(noise)
		GpuReadback.keep_image(noise_texture, noise)
		RenderingServer.global_shader_parameter_set("sea_noise", noise_texture)
		RenderingServer.global_shader_parameter_set("cover_tables", LandBind.tables_texture())
	FrameBudget.end(&"terrain.noise")
	FrameBudget.begin(&"terrain.bind")
	LandBind.surface(bound, surface, Vector2(origin.x, origin.y))
	water.configure(surface, window.catalogue, origin)
	FrameBudget.end(&"terrain.bind")
	var palette: Dictionary = land_inputs.palette if land_inputs != null else {}
	open_far_levels()
	LandBind.land(materials, surface, noise_texture, palette)
	_owned_key = ""
	LandBind.owned(materials, false)
	textures.mask_texture = null
	textures.room_fields = null
	land_window.forget_detail()
	textures.sight_texture = null
	LandBind.sight(materials, false, Vector4i.ZERO)
	FrameBudget.begin(&"terrain.paint")
	if made_paint is LandPaintScript and (made_paint as LandPaintScript).read_for(surface):
		paint = made_paint
	else:
		paint.take(surface)
	FrameBudget.end(&"terrain.paint")
	stats["paint_ms"] = paint.load_ms
	LandBind.paint(materials, paint.near_texture)
	stats["configure_ms"] = Time.get_ticks_msec() - started
	FrameBudget.begin(&"terrain.push")
	push()
	land_changed()
	FrameBudget.end(&"terrain.push")

const RING0_SUB: int = 4

static func ring_mesh(index: int, sub: int) -> ArrayMesh:
	var spacing: float = LandRingsScript.spacing(index)
	var grid: int = LandRingsScript.grid(index)
	var mesh := ArrayMesh.new()
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, ring0_arrays(grid, spacing, sub) if index == 0 else LandRingsScript.arrays(grid, spacing, LandRingsScript.hole(index)))
	var extent: float = spacing * grid
	mesh.custom_aabb = AABB(Vector3(-extent / 2.0, -REACH, -extent / 2.0), Vector3(extent, REACH * 2.0, extent))
	return mesh

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	var looks: Dictionary[ShaderMaterial, Dictionary] = {
		MaterialLibrary.shaded(SHADER): {"heavy": true, "feature": FeatureGroups.LAND_MAP},
		LandBakeScript.VARIANT_MATERIALS["LAND_SAMPLED LAND_LIT"]: {"heavy": true, "device": true, "feature": FeatureGroups.LAND_NATURAL}}
	for material: ShaderMaterial in looks:
		for index: int in [0, LandRingsScript.LEVELS - 1]:
			var ring := MeshInstance3D.new()
			ring.mesh = ring_mesh(index, RING0_SUB)
			ring.material_override = material
			drawn.append({"piece": ring, "needs": looks[material]})
	return drawn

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

static func ground_surface_maps() -> Dictionary[String, Texture]:
	if not BakeFolder.ground_surface_on() or RenderPath.method() == "gl_compatibility":
		return {}
	var pictures: Dictionary[String, Texture] = {}
	for parameter: String in LandTable.GROUND_MAPS:
		var path: String = LandTable.GROUND_MAPS[parameter]
		if ResourceLoader.exists(path):
			pictures[parameter] = load(path) as Texture
	return LandBind.ground_maps(pictures)

func build_rings() -> void:
	Prof.begin("terrain.build_rings")
	var started: int = Time.get_ticks_msec()
	var vertices: int = 0
	_ground_maps = ground_surface_maps()
	_ring0_sub = ring0_sub_of(GraphicsSettings.live_land_mesh())
	_land_lit = GraphicsSettings.effective_land_light() == "natural"
	var placer: Shader = LandBakeScript.variant("LAND_SAMPLED", _land_lit)
	for index: int in range(LandRingsScript.LEVELS):
		var spacing: float = LandRingsScript.spacing(index)
		var mesh: ArrayMesh = ring_mesh(index, _ring0_sub)
		var extent: float = spacing * LandRingsScript.grid(index)
		var material := ShaderMaterial.new()
		material.shader = placer
		material.set_shader_parameter("atlas_amount", atlas_amount)
		LandBind.ring(material, spacing, LandRingsScript.coarse(index), extent / 2.0,
			SKIRT_FINE if index == 0 else minf(spacing * 1.5, SKIRT_MOST), index == 0)
		material.set_shader_parameter("ring0_step", spacing / float(_ring0_sub))
		LandBind.ground([material], _ground_maps)
		var ring := MeshInstance3D.new()
		ring.name = "Ring%d" % index
		ring.mesh = mesh
		ring.material_override = material
		DrawReach.none(ring)
		add_child(ring)
		rings.append(ring)
		materials.append(material)
		vertices += mesh.surface_get_array_len(0)
	land_window.bind_to(materials)
	stats["rings_ms"] = Time.get_ticks_msec() - started
	stats["vertices"] = vertices
	Prof.end("terrain.build_rings")

func _process(_delta: float) -> void:
	FrameBudget.begin(&"land")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	stats["mask_frame_most_us"] = maxi(int(stats.get("mask_frame_most_us", 0)), takeup._frame_work_us)
	takeup._frame_work_us = 0
	var budget: FrameBudget = FrameBudget.shared()
	if budget == null or not budget.yield_scenery():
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
	follow_settings()
	if not _preparing.is_empty() and (budget == null or not budget.yield_scenery()):
		prepare_mask()
	follow_way_holes()
	if not visible:
		LandBakeScript.frame(self, true)
		return
	textures.update_detail(budget)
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

func follow_settings() -> void:
	if GraphicsSettings.hand_ground_fine(materials):
		WallSurfaces.follow_ground_fine()
		land_changed()
	var next_water: int = GraphicsSettings.hand_water(_water_handed)
	if next_water != _water_handed:
		if next_water % 2 != _water_handed % 2:
			land_changed()
		_water_handed = next_water
		if is_inside_tree():
			WaterShaders.sync_tree(get_tree(), WaterShaders.ssr_active())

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
		var spacing: float = LandRingsScript.spacing(0)
		var sub: int = ring0_sub_of(cut)
		if sub != _ring0_sub:
			_ring0_sub = sub
			var mesh := ArrayMesh.new()
			GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, ring0_arrays(LandRingsScript.grid(0), spacing, sub))
			mesh.custom_aabb = rings[0].mesh.custom_aabb
			rings[0].mesh = mesh
		materials[0].set_shader_parameter("ring0_step", spacing / float(RING0_SUB if tiled else sub))
		materials[0].set_shader_parameter("ring_half", LandRingsScript.half(0, tiled))
		if _followed != Vector2.INF:
			_centre = Vector2.INF
			follow_point(_followed)
	if ring0_tiles != null:
		var ground: GroundHeight = near_ground()
		ring0_tiles.use_ground(ground, Vector2(origin.x, -origin.y) * Grid.SIZE)
		if ring0_tiles.waiting():
			var budget: FrameBudget = FrameBudget.shared()
			var left: int = budget.take(Ring0TilesScript.BUILD, MapWindow.PRIORITY_FILL) if budget != null else FrameBudget.SLICE_CAP_USEC
			if left > 0:
				var started: int = Time.get_ticks_usec()
				ring0_tiles.build_step(started + left)
				FrameBudget.charge(Ring0TilesScript.BUILD, Time.get_ticks_usec() - started)
	var standing: GroundHeight = near_ground()
	if standing != null:
		standing.ring0_tiled = ring0_tiles != null

func land_changed() -> void:
	if land_bake != null:
		land_bake.changed()

func land_changed_in(cells: Array[Rect2], source: String) -> void:
	if land_bake == null:
		return
	var region: Array[Rect2] = []
	for rect: Rect2 in cells:
		region.append(cells_xz(rect, origin))
	var before: int = int(land_bake.stats["requeued"])
	land_bake.changed_in(region)
	if not _said_local.has(source) and not cells.is_empty():
		_said_local[source] = true
		print("WorldTerrain: the first local land change from %s: cells %s, world xz %s, %d units queued" % [source, cells,
			region, int(land_bake.stats["requeued"]) - before])

static func cells_xz(cells: Rect2, at: Vector3i) -> Rect2:
	var west: float = (cells.position.x - float(at.x)) * Grid.SIZE
	var north: float = -(cells.end.y - float(at.y)) * Grid.SIZE
	return Rect2(west, north, cells.size.x * Grid.SIZE, cells.size.y * Grid.SIZE)

static func grounds_cells(texels: Rect2i, west: int, north: int) -> Rect2:
	return Rect2(west + texels.position.x - 0.5, north - texels.end.y + 0.5, texels.size.x, texels.size.y)

func mask_taken(whole: bool, cells: Rect2) -> void:
	if whole:
		land_changed()
	elif cells.has_area():
		var region: Array[Rect2] = [cells]
		land_changed_in(region, "the room mask's arrival")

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
	var near: NearWindow = NearWindow.of(ground)
	var before: Vector4 = near.rect() if near == _near_window else Vector4.ZERO
	if near.follow(cell) or _near_bound != near.version:
		var moved: bool = before.w > 0.5 and _near_bound == near.version - 1
		_near_bound = near.version
		_near_window = near
		for each: ShaderMaterial in materials:
			near.bind(each)
		if water != null and water.material != null:
			near.bind(water.material)
		paint.follow(ground, surface)
		LandBind.paint(materials, paint.near_texture)
		if moved:
			land_changed_in(LandHeight.near_changed(before, near.rect()), "the near window")
		else:
			land_changed()

func follow_point(at: Vector2) -> void:
	_followed = at
	var snapped: Vector2 = LandRingsScript.centre(0, at)
	if snapped == _centre:
		return
	_centre = snapped
	var tiled: bool = ring0_tiles != null
	if tiled:
		ring0_tiles.show_square(Ring0TilesScript.tile_of(at))
	var previous := Vector4.ZERO
	var world := Vector2(global_position.x, global_position.z)
	for index: int in range(rings.size()):
		var centre: Vector2 = LandRingsScript.centre(index, at, tiled)
		var square: Rect2 = LandRingsScript.square(index, at, tiled)
		rings[index].position = Vector3(centre.x, 0.0, centre.y)
		materials[index].set_shader_parameter("inner", previous)
		materials[index].set_shader_parameter("ring_centre", centre + world)
		previous = Vector4(square.position.x + world.x, square.position.y + world.y, square.end.x + world.x, square.end.y + world.y)

const HOLE_ROUND: float = 0.6
var _cuts: Dictionary = {}
var land_window := LandWindow.new()
var _cuts_version: int = 0
var _cuts_pushed: Array = []
var _holes_key: Array = []
var _holes_seen: Array = []
var _floors_seen: Array = []
var _floors_drawn: String = ""
var _floor_cuts_key: Array = []
var _window: WeakRef = null

func set_cuts(by: StringName, rects: Array[Rect2], rounded: bool = false) -> void:
	if store_cuts(by, rects, rounded):
		push_cuts()

func store_cuts(by: StringName, rects: Array[Rect2], rounded: bool = false) -> bool:
	if rects.is_empty():
		if not _cuts.has(by):
			return false
		_cuts.erase(by)
	else:
		_cuts[by] = [rects.duplicate(), rounded]
	_cuts_version += 1
	count("cuts_set_" + str(by))
	return true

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

func cuts_for_shader() -> LandCutGrid:
	var all: Array = []
	for by: StringName in _cuts:
		var rounded: bool = bool(_cuts[by][1])
		for plan: Rect2 in _cuts[by][0]:
			all.append([global_of(plan), HOLE_ROUND if rounded else 0.0])
	return LandCutGrid.of(all)

func push_cuts() -> void:
	var seen: Array = [_cuts_version, global_position, origin]
	if seen == _cuts_pushed:
		return
	_cuts_pushed = seen
	land_window.set_cuts(cuts_for_shader())

func follow_way_holes() -> void:
	var window: MapWindow = _window.get_ref() as MapWindow if _window != null else null
	if window == null:
		return
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue) if window.catalogue != null else null
	if policy != null and not policy.secrets_changed.is_connected(_secret_found):
		policy.secrets_changed.connect(_secret_found)
	var layout: MapLayout = window.catalogue.layout if window.catalogue != null else null
	var layout_at: Array = [layout.get_instance_id() if layout != null else 0, layout.version if layout != null else 0]
	var seen: Array = [window.get_instance_id(), window.views_serial, LandHoles.version, window.origin, layout_at]
	if seen == _holes_seen and not _holes_key.is_empty():
		push_cuts()
		return
	_holes_seen = seen
	var floors: Array = [held_floors_drawn(), layout_at]
	if floors != _floor_cuts_key:
		_floor_cuts_key = floors
		var rects: Array[Rect2] = []
		if layout != null:
			rects = floor_cuts(held_rooms(), layout.ground.land_draws, window.floor_drawn, layout.rect_of)
		store_cuts(&"floors", rects)
	var key: Array = [LandHoles.marked_ids(window.views), LandHoles.version, window.origin]
	if key != _holes_key:
		_holes_key = key
		var plan: Array[Rect2] = []
		for world: Rect2 in LandHoles.of_views(window.views):
			plan.append(plan_of(world))
		set_cuts(&"ways", plan, true)
		var houses: Array[Rect2] = []
		for world: Rect2 in HouseInside.openings(window.views):
			houses.append(plan_of(world))
		set_cuts(&"houses", houses)
	else:
		push_cuts()

static func floor_cuts(held: Dictionary[String, bool], land_draws: Callable, floor_drawn: Callable, rect_of: Callable) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for id: String in held:
		if not GroundTextures.left_to_land(bool(land_draws.call(id)), held, id, floor_drawn):
			rects.append(rect_of.call(id))
	return rects

func held_rooms() -> Dictionary[String, bool]:
	if land_inputs == null:
		return {}
	return land_inputs.held_in(MapLayout.WORLD)

func floor_drawn(id: String) -> bool:
	var window: MapWindow = _window.get_ref() as MapWindow if _window != null else null
	return window != null and window.floor_drawn(id)

func held_floors_drawn() -> String:
	var window: MapWindow = _window.get_ref() as MapWindow if _window != null else null
	var seen: Array = [] if window == null else [window.get_instance_id(), window.views_serial, land_inputs]
	if not seen.is_empty() and seen == _floors_seen:
		return _floors_drawn
	_floors_seen = seen
	var drawn := PackedStringArray()
	for id: String in held_rooms():
		if floor_drawn(id):
			drawn.append(id)
	_floors_drawn = ",".join(drawn)
	return _floors_drawn

func _secret_found(_id: String, _direction: String) -> void:
	_holes_key = []

func map_xz(middle: Vector2) -> Vector2:
	return Vector2((middle.x - origin.x) * MapRoomView.SIZE, -(middle.y - origin.y) * MapRoomView.SIZE)

func follow(catalogue: MapCatalogue, window: MapWindow, id: String) -> void:
	if surface == null or not surface.loaded or catalogue == null or not catalogue.room_table.has(id):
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
		FrameBudget.begin(&"land.follow_mask")
		update_mask(catalogue, window)
		FrameBudget.end(&"land.follow_mask")
		textures.update_detail(window.budget if window.budget.play_turn.is_valid() else null)
		if _centre == Vector2.INF:
			follow_point(focus_xz)
	elif _horizon != null:
		_horizon.set_land_over(false)
	push()

var owned_image: Image
var _owned_key: String = ""
func show_owned(catalogue: MapCatalogue) -> void:
	var ground: GroundHeight = catalogue.layout.ground
	if ground == null or not ground.owns_any() or land_inputs == null:
		if not _owned_key.is_empty():
			owned_image = null
			_owned_key = ""
			LandBind.owned(materials, false)
		return
	var key: String = str(land_inputs.get_instance_id())
	if key == _owned_key:
		return
	_owned_key = key
	var started: int = Time.get_ticks_usec()
	set_cuts(&"plates", land_inputs.plate_cuts)
	var image: Image = land_inputs.owned()
	owned_image = image
	LandBind.owned(materials, true)
	stats["owned_cells"] = image.get_data().count(255)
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
	var whole_key: String = "%d|%d|%d|%d|%s|%s" % [catalogue.get_instance_id(), catalogue.layout.get_instance_id(), level,
		catalogue.layout.version, ground, window.horizon.kept_level(0).get("ground_version", "none")]
	var key: String = "%s|%d" % [whole_key, policy.map_revision]
	if key == _mask_key:
		textures.update_sight(catalogue)
		return
	var started: int = Time.get_ticks_msec()
	var started_usec: int = Time.get_ticks_usec()
	var same_frame: bool = whole_key == _mask_whole_key
	_mask_key = key
	_mask_whole_key = whole_key
	_build_us = 0
	FrameBudget.begin(&"land.owned")
	show_owned(catalogue)
	FrameBudget.end(&"land.owned")
	rooms_drawn = level == 0 or ground
	if rooms_drawn:
		FrameBudget.begin(&"land.base")
		keep_base(catalogue, window)
		FrameBudget.end(&"land.base")
	count("base_us", Time.get_ticks_usec() - started_usec)
	takeup.mask_texels = takeup.base.texels if rooms_drawn else 0
	takeup.mask_cells = takeup.mask_texels / (MASK_TEXELS * MASK_TEXELS)
	var local: bool = same_frame and not takeup.whole_pending()
	var cells: Array[Rect2] = []
	for rect: Rect2i in takeup.base.dirty:
		if rect.has_area():
			cells.append(grounds_cells(rect, surface.west, surface.north))
	var handed: int = Time.get_ticks_usec()
	FrameBudget.begin(&"land.upload")
	textures.upload_grounds()
	takeup.request_mipmaps()
	textures.bind_mask()
	FrameBudget.end(&"land.upload")
	count("upload_us", Time.get_ticks_usec() - handed)
	stats["mask_ms"] = Time.get_ticks_msec() - started
	count("mask_us", Time.get_ticks_usec() - started_usec)
	count("mask_updates")
	takeup._frame_work_us += Time.get_ticks_usec() - started_usec - _build_us
	textures.update_sight(catalogue)
	if local:
		land_changed_in(cells, "the grounds")
	else:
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
	if far_levels != null:
		far_levels.release()
	LandBakeScript.drop(self)
	QuitClock.mark("the land's jobs drained")

func count(key: String, by: int = 1) -> void:
	stats[key] = int(stats.get(key, 0)) + by

func prepare_base(catalogue: MapCatalogue, window: MapWindow) -> void:
	if visible or surface == null or not surface.loaded or catalogue == null or window.horizon.kept_level(0).is_empty():
		return
	_preparing = {"catalogue": catalogue, "window": window}

var _preparing: Dictionary = {}

func progress() -> Vector2i:
	return Vector2i.ZERO if _preparing.is_empty() and _base_later.is_empty() else Vector2i(0, 1)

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
		land_changed()


var land_inputs: LandInputsFile
var land_texture: Texture2DArray
var country: Image
var _pictures: Dictionary = {}

static func land_pictures(loaded: WorldSurfaceScript, inputs: LandInputsFile) -> Dictionary:
	if loaded == null or not loaded.loaded:
		return {}
	return {"surface": loaded, "inputs": inputs, "noise": LandBind.noise_image(), "paint": LandPaintScript.read(loaded)}

func take_pictures(made: Dictionary) -> void:
	_pictures = made

func show_country() -> void:
	land_texture = LandBind.land_of(land_inputs) if land_inputs != null else null
	if land_texture != null:
		LandBind.land_inputs(materials, land_texture)
	var on: bool = land_texture != null and _land_catalogue != null and _land_catalogue.layout != null and _land_catalogue.layout.has_land()
	if on:
		country = land_inputs.country()
	LandBind.country(materials, on, on and land_inputs.has_rock())
	land_changed()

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
			row_sides[row] = catalogue.layout.room_rows.secret_sides(id)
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
	table.rank_count = catalogue.room_table.size()
	table.stats = {"rooms": count, "of": "level"}
	return table

func keep_base(catalogue: MapCatalogue, window: MapWindow) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if takeup.base_key(catalogue, window.horizon.kept_level(0)) != takeup._mask_base_key \
			or takeup.base.mask.size() != surface.width * surface.height * MASK_TEXELS * MASK_TEXELS:
		if policy.enabled and takeup._base_configured_at != policy.configured_at:
			drop_mask()
		if window.horizon.kept_level(0).is_empty() and not takeup._built.is_empty():
			return
		if not takeup.take_built(catalogue, window.horizon.kept_level(0), window.horizon.room_ranks.bind(catalogue)):
			make_base(catalogue, window)
			return
	if takeup._mask_revision == policy.map_revision:
		return
	if takeup._base_configured_at != policy.configured_at:
		if not discovery.reconcile(catalogue):
			drop_mask()
			make_base(catalogue, window)
		return
	discovery.add_discoveries(catalogue, true)

func make_base(catalogue: MapCatalogue, window: MapWindow) -> void:
	if ask_later(catalogue, window):
		return
	_base_later = {}
	build_mask_base(catalogue, window, true)

func drop_mask() -> void:
	if takeup.base.mask.is_empty():
		return
	takeup.jobs.bump(GroundTakeup.GROUND_JOBS)
	takeup.forget_mask()
	takeup._whole = [true, true, true]
	if land_bake != null:
		(land_bake as LandBakeScript).forget()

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
	if not result is Dictionary:
		push_warning("WorldTerrain: the job of the land's base failed: no rooms are drawn on the land until the next try")
		_base_later = {}
		return
	takeup._built = result
	if _base_later.is_empty():
		return
	var later: Dictionary = _base_later
	_base_later = {}
	var catalogue: MapCatalogue = later["catalogue"]
	var window: MapWindow = later["window"]
	if not is_instance_valid(catalogue) or not is_instance_valid(window) or not is_same(window.catalogue, catalogue):
		return
	_mask_key = ""
	if visible:
		update_mask(catalogue, window)
	else:
		prepare_base(catalogue, window)

func mask_ready() -> bool:
	return takeup._mask_ready

func reset_mask() -> void:
	takeup.reset_mask()
	_mask_key = ""

var _base_later: Dictionary = {}

func ask_later(catalogue: MapCatalogue, window: MapWindow) -> bool:
	var record: Dictionary = window.horizon.kept_level(0)
	if not record.has("kinds") or (record["indices"] as Dictionary).size() <= MapHorizon.SPREAD_ROOMS:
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
	if input != null:
		seek_base(input.table)

var atlas_amount: float = 0.0

func set_atlas_amount(amount: float) -> void:
	if is_equal_approx(amount, atlas_amount):
		return
	atlas_amount = amount
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("atlas_amount", amount)
	water.material.set_shader_parameter("atlas_amount", amount)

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
	var placer: Shader = LandBakeScript.variant("LAND_SAMPLED", on)
	for each: ShaderMaterial in materials:
		each.shader = placer

var _land_lit: bool = false

func open_far_levels() -> void:
	if far_levels != null:
		far_levels.release()
	far_levels = FarLevelsWindow.open(str(surface.get("bake_dir")))
	_far_bound = ""
	if far_levels == null:
		for each: ShaderMaterial in materials:
			each.set_shader_parameter("far_tiles", PackedInt32Array([0, 0, 0]))

func follow_far_levels(centre: Vector2) -> void:
	if far_levels == null:
		return
	far_levels.follow(centre, Vector2(origin.x, origin.y))
	var key: String = far_levels.key()
	if key == _far_bound:
		return
	_far_bound = key
	for each: ShaderMaterial in materials:
		far_levels.bind(each)

static func lift(point_height: float, character_height: float, distance: float, near: float = RAMP_NEAR, far: float = RAMP_FAR) -> float:
	var ramp: float = 1.0 if far <= near else smoothstep(near, far, distance)
	return (point_height - character_height) * ramp
