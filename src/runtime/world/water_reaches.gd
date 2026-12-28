extends Node3D


const FALL_SHADER: Shader = preload("res://src/runtime/world/shaders/waterfall.gdshader")
const CRASH_SHADER: Shader = preload("res://src/runtime/world/shaders/water_crash.gdshader")
const REACH_TERRAINS: Array[String] = ["WATER", "RAPIDS", "SHALLOW"]
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const REACH: int = 3
const BUILD_PER_FRAME: int = 1
const UNIT: float = 2.0
const CASCADE_LEAST: float = 0.3
const FALL_LEAST: float = 1.2
const SHORE_DIP: float = 0.12
const SHORE_DIP_MOST: float = 0.6
const FALL_ROWS: int = 8
const FALL_PUSH: float = 0.6
const FALL_SINK: float = 0.2
const FALL_TINT := Color(0.40, 0.47, 0.48, 1.0)
const ROLL_BACK: float = 1.6
const ROLL_OVER: float = 0.03
const ROLL_ROWS: int = 2
const LIP_WANDER: float = 0.45
const FOOT_SPREAD: float = 0.12
const FOOT_SPREAD_MOST: float = 1.0
const RUN_BASE: float = 0.3
const RUN_PER_DROP: float = 0.12
const RUN_PACE_MOST: float = 0.4
const RUN_PER_RAMP: float = 0.8
const CASCADE_FOAM: float = 0.6
const CRASH_MARGIN: float = 8.0

var surface: WorldSurfaceScript = null
var catalogue: MapCatalogue = null
var origin := Vector3i.ZERO
var material: ShaderMaterial
var fall_material: ShaderMaterial
var cascade_material: ShaderMaterial
var crash_material: ShaderMaterial
var chunks: Dictionary = {}
var _wanted: Array[Vector2i] = []
var _focus := Vector2i(-99999, -99999)
var _layout_key: String = ""
var _steps_by_chunk: Dictionary = {}
var _cascades_by_chunk: Dictionary = {}
var _pace := PackedFloat32Array()
var _group := PackedInt32Array()
var _parted: Dictionary = {}
var _sheets: Dictionary = {}
var _cell_drawn: Dictionary = {}
var _gravel: Dictionary = {}
var _cell_beyond: Dictionary = {}
var stats: Dictionary = {"chunks": 0, "quads": 0, "falls": 0, "build_us": 0, "most_build_us": 0}

func _init() -> void:
	name = "WaterReaches"
	material = ShaderMaterial.new()
	WaterShaders.bind_reach(self, material)
	material.set_shader_parameter("sea_color", GroundKinds.SEA_COLOUR)
	material.set_shader_parameter("deep_sea_color", GroundKinds.DEEP_SEA_COLOUR)
	fall_material = MaterialLibrary.shaded(FALL_SHADER)
	cascade_material = MaterialLibrary.shaded_with(FALL_SHADER, {"opacity": 0.5, "speed": 2.2})
	crash_material = MaterialLibrary.shaded(CRASH_SHADER)

func configure(loaded: WorldSurfaceScript, map: MapCatalogue, window_origin: Vector3i) -> void:
	surface = loaded
	catalogue = map
	origin = window_origin
	clear()
	_steps_by_chunk = {}
	_cascades_by_chunk = {}
	_sheets = {}
	if not has_water():
		return
	_group = WaterSheet.groups(surface.water_levels.size() - 1, surface.water_steps)
	_parted = WaterSheet.apart(surface.water_steps)
	_pace = PackedFloat32Array()
	_pace.resize(surface.water_levels.size())
	for step: Variant in surface.water_steps:
		var from: int = int((step as Dictionary).get("upper", 0))
		if from > 0 and from < _pace.size():
			_pace[from] = minf(_pace[from] + float((step as Dictionary).get("drop", 0.0)) * RUN_PER_DROP, RUN_PACE_MOST)
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	for k: int in range(surface.water_falls.size()):
		var lip: Array = (surface.water_falls[k] as Dictionary).get("lip", [])
		if lip.is_empty():
			continue
		var key := Vector2i(int(lip[0][0]) / chunk, int(lip[0][1]) / chunk)
		var list: Array = _steps_by_chunk.get(key, [])
		list.append(k)
		_steps_by_chunk[key] = list
	for k: int in range(surface.water_steps.size()):
		var step: Dictionary = surface.water_steps[k]
		var lip: Array = step.get("lip", [])
		if lip.is_empty() or bool(step.get("fall", false)) or float(step.get("drop", 0.0)) < CASCADE_FOAM or not bool(step.get("across", true)):
			continue
		var key := Vector2i(int(lip[0][0]) / chunk, int(lip[0][1]) / chunk)
		var list: Array = _cascades_by_chunk.get(key, [])
		list.append(k)
		_cascades_by_chunk[key] = list

var mode: String = BakeFolder.water_mode()

func has_water() -> bool:
	return mode != "off" and surface != null and surface.loaded and not surface.water_chunks.is_empty()

func clear() -> void:
	for node: Variant in chunks.values():
		(node as Node).queue_free()
	chunks = {}
	_sheets = {}
	_wanted = []
	_focus = Vector2i(-99999, -99999)
	_cell_drawn = {}
	_gravel = {}
	_cell_beyond = {}
	RenderingServer.global_shader_parameter_set("water_level_rect", Vector4.ZERO)

func follow(at: Vector2) -> void:
	if not has_water() or catalogue == null or catalogue.layout == null or catalogue.layout.ground == null \
			or not catalogue.layout.ground.owns_any():
		if not chunks.is_empty():
			clear()
		return
	var layout_key: String = "%d|%d" % [catalogue.layout.get_instance_id(), catalogue.layout.version]
	if layout_key != _layout_key:
		_layout_key = layout_key
		clear()
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	var scene: Vector2 = at + Vector2(get_parent_node_3d().global_position.x, get_parent_node_3d().global_position.z) if get_parent_node_3d() != null else at
	var cell := Vector2(scene.x / Grid.SIZE + origin.x, -scene.y / Grid.SIZE + origin.y)
	var point := Vector2((cell.x - (surface.west - 0.5)) * 8.0 - 0.5, ((surface.north + 0.5) - cell.y) * 8.0 - 0.5)
	var focus := Vector2i(floori(point.x / chunk), floori(point.y / chunk))
	if focus != _focus:
		_focus = focus
		_wanted = []
		var keep: Dictionary = {}
		for dy: int in range(-REACH, REACH + 1):
			for dx: int in range(-REACH, REACH + 1):
				var key := focus + Vector2i(dx, dy)
				keep[key] = true
				if not chunks.has(key):
					_wanted.append(key)
		for key: Variant in chunks.keys():
			if not keep.has(key):
				(chunks[key] as Node).queue_free()
				chunks.erase(key)
				_sheets.erase(key)
		publish_levels(focus)
		_wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - focus).length_squared() > (b - focus).length_squared())
	var built: int = 0
	while not _wanted.is_empty() and built < BUILD_PER_FRAME:
		var key: Vector2i = _wanted.pop_back()
		build_chunk(key)
		built += 1
		if _wanted.is_empty():
			publish_levels(_focus)

const DRY: float = -10000.0
var level_texture: ImageTexture
func publish_levels(focus: Vector2i) -> void:
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	var span: int = (2 * REACH + 1) * chunk
	var i0: int = (focus.x - REACH) * chunk
	var j0: int = (focus.y - REACH) * chunk
	var values := PackedFloat32Array()
	values.resize(span * span)
	values.fill(DRY)
	var levels: PackedFloat32Array = surface.water_levels
	for dy: int in range(-REACH, REACH + 1):
		for dx: int in range(-REACH, REACH + 1):
			var key: Vector2i = focus + Vector2i(dx, dy)
			var runs: PackedInt32Array = surface.water_chunks.get(key, PackedInt32Array())
			var sheet: PackedFloat32Array = _sheets.get(key, PackedFloat32Array())
			var side: int = chunk + 1
			for k: int in range(0, runs.size(), 4):
				var row: int = (runs[k] - j0) * span
				var level: float = levels[runs[k + 3]]
				for i: int in range(runs[k + 1] - i0, runs[k + 1] + runs[k + 2] - i0):
					var at: float = level
					if not sheet.is_empty():
						var own: float = sheet[(runs[k] - key.y * chunk) * side + (i + i0 - key.x * chunk)]
						if not is_nan(own):
							at = own
					values[row + i] = at
	var image := Image.create_from_data(span, span, false, Image.FORMAT_RF, values.to_byte_array())
	if level_texture == null or level_texture.get_width() != span:
		level_texture = ImageTexture.create_from_image(image)
	else:
		level_texture.update(image)
	RenderingServer.global_shader_parameter_set("water_level_near", level_texture)
	RenderingServer.global_shader_parameter_set("water_level_rect", Vector4(surface.west - 0.5 + i0 / 8.0, surface.north + 0.5 - j0 / 8.0, span / 8.0, 1.0))

func build_all(at: Vector2) -> void:
	follow(at)
	while not _wanted.is_empty():
		build_chunk(_wanted.pop_back())
	publish_levels(_focus)

static func quad_sheets(labels: Array[int], levels: PackedFloat32Array, group: PackedInt32Array, parted: Dictionary) -> Array[int]:
	var lowest: float = INF
	var sheets_here: Dictionary = {}
	for r: int in labels:
		if r <= 0:
			continue
		lowest = minf(lowest, levels[r])
		var placed: bool = false
		for other: Variant in sheets_here.keys():
			if WaterSheet.joined(r, int(other), group, parted):
				if levels[r] < levels[int(other)]:
					sheets_here.erase(other)
					sheets_here[r] = true
				placed = true
				break
		if not placed:
			sheets_here[r] = true
	var drawn: Array[int] = []
	for low_reach: Variant in sheets_here:
		var reach: int = int(low_reach)
		if levels[reach] <= lowest + 0.02:
			drawn.append(reach)
	return drawn

static func corner_height(loaded: WorldSurfaceScript, reach: int, own: int, mine: bool, held: float, at: Vector2i) -> float:
	var height: float = held if mine or own <= 0 else NAN
	if is_nan(height):
		height = loaded.water_levels[reach]
	if own <= 0 and loaded.fine != null:
		var land: float = loaded.fine.get_pixel(clampi(at.x, 0, loaded.fine.get_width() - 1), clampi(at.y, 0, loaded.fine.get_height() - 1)).r
		height = maxf(minf(height, land - SHORE_DIP), height - SHORE_DIP_MOST)
	return height

static func drawn_level(loaded: WorldSurfaceScript, spot: Vector2, group: PackedInt32Array, parted: Dictionary) -> float:
	var first := Vector2i(floori(spot.x), floori(spot.y))
	var into: Vector2 = spot - Vector2(first)
	var labels: Array[int] = [loaded.reach_at(first.x, first.y), loaded.reach_at(first.x + 1, first.y),
		loaded.reach_at(first.x, first.y + 1), loaded.reach_at(first.x + 1, first.y + 1)]
	var level: float = NAN
	for reach: int in quad_sheets(labels, loaded.water_levels, group, parted):
		var heights: Array[float] = []
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var own: int = labels[corner.y * 2 + corner.x]
			var mine: bool = own > 0 and WaterSheet.joined(reach, own, group, parted)
			var at: Vector2i = first + corner
			heights.append(corner_height(loaded, reach, own, mine, loaded.sheet_height_at(at.x, at.y), at))
		var here: float = heights[0] + (heights[1] - heights[0]) * into.x + (heights[2] - heights[1]) * into.y if into.x >= into.y \
			else heights[0] + (heights[2] - heights[3]) * into.x + (heights[3] - heights[0]) * into.y
		if is_nan(level) or here > level:
			level = here
	return level

static func drawn_depth(ground: GroundHeight, x: float, z: float, group: PackedInt32Array, parted: Dictionary) -> float:
	if ground.land.surface == null:
		return 0.0
	var level: float = drawn_level(ground.land.surface, ground.quad_index(x, z), group, parted)
	return 0.0 if is_nan(level) else level - ground.at(x, z)

func point_scene(i: float, j: float) -> Vector2:
	var cell_x: float = float(surface.west) - 0.5 + (i + 0.5) / 8.0
	var cell_y: float = float(surface.north) + 0.5 - (j + 0.5) / 8.0
	return Vector2((cell_x - origin.x) * Grid.SIZE, -(cell_y - origin.y) * Grid.SIZE)

func gravel_at(x: int, y: int) -> bool:
	var key := Vector2i(x, y)
	if not _gravel.has(key):
		var layout: MapLayout = catalogue.layout
		_gravel[key] = false
		for id: String in layout.rooms_at(MapLayout.WORLD, Vector3i(x, y, 0)):
			if layout.storey_of(id) == 0 and BakedRooms.water_terrain(catalogue, id) in REACH_TERRAINS and RoomFloors.of(catalogue, id) == "gravel":
				_gravel[key] = true
				break
	return _gravel[key]

func cell_drawn(x: int, y: int) -> bool:
	var key := Vector2i(x, y)
	if _cell_drawn.has(key):
		return _cell_drawn[key]
	var drawn: bool = true
	var layout: MapLayout = catalogue.layout
	for id: String in layout.rooms_at(MapLayout.WORLD, Vector3i(x, y, 0)):
		if layout.storey_of(id) == 0 and BakedRooms.water_terrain(catalogue, id) in REACH_TERRAINS and not layout.ground.land_holds(id):
			drawn = false
			break
	_cell_drawn[key] = drawn
	return drawn

func cell_beyond(x: int, y: int) -> bool:
	var key := Vector2i(x, y)
	if not _cell_beyond.has(key):
		_cell_beyond[key] = sea_beyond(catalogue.layout, x, y) and LandRead.cell_sea(catalogue.layout, Vector3i(x, y, 0))
	return _cell_beyond[key]

const EDGE_BLEND: float = 0.5
const EDGE_WANDER: float = 0.2

func edge_blend(fx: float, fy: float) -> float:
	var cx: int = floori(fx)
	var cy: int = floori(fy)
	var nearest: float = INF
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if not cell_beyond(cx + dx, cy + dy):
				continue
			var ox: float = maxf(maxf(float(cx + dx) - fx, fx - float(cx + dx + 1)), 0.0)
			var oy: float = maxf(maxf(float(cy + dy) - fy, fy - float(cy + dy + 1)), 0.0)
			nearest = minf(nearest, Vector2(ox, oy).length())
	if is_inf(nearest):
		return 0.0
	var wander: float = EDGE_WANDER * sin(fx * 2.3 + fy * 1.1) * sin(fy * 1.9 - fx * 0.7)
	return 1.0 - clampf((nearest + wander) / EDGE_BLEND, 0.0, 1.0)

static func sea_beyond(layout: MapLayout, x: int, y: int) -> bool:
	for z: int in range(-1, 2):
		if not layout.rooms_at(MapLayout.WORLD, Vector3i(x, y, z)).is_empty():
			return false
	return true

func build_chunk(key: Vector2i) -> void:
	var started: int = Time.get_ticks_usec()
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	var size: int = chunk + 1
	var i0: int = key.x * chunk
	var j0: int = key.y * chunk
	var labels := PackedInt32Array()
	labels.resize(size * size)
	var sheet := PackedFloat32Array()
	sheet.resize(size * size)
	var any: bool = false
	for j: int in range(size):
		for i: int in range(size):
			var r: int = surface.reach_at(i0 + i, j0 + j)
			labels[j * size + i] = r
			sheet[j * size + i] = surface.sheet_height_at(i0 + i, j0 + j)
			any = any or r > 0
	var holder := Node3D.new()
	holder.name = "Water_%d_%d" % [key.x, key.y]
	add_child(holder)
	chunks[key] = holder
	if not any:
		return
	var levels: PackedFloat32Array = surface.water_levels
	_sheets[key] = sheet
	var west: int = surface.west
	var north: int = surface.north
	for cj: int in range(0, size, 8):
		for ci: int in range(0, size, 8):
			if not cell_drawn(west + (i0 + ci) / 8, north - (j0 + cj) / 8):
				for j: int in range(cj, mini(cj + 8, size)):
					for i: int in range(ci, mini(ci + 8, size)):
						labels[j * size + i] = 0
	var flows: PackedVector2Array = surface.water_flows
	var base: Vector2 = point_scene(i0, j0)
	var parent: Node3D = get_parent_node_3d()
	var shift := Vector2(parent.global_position.x, parent.global_position.z) if parent != null and parent.is_inside_tree() else Vector2.ZERO
	holder.position = Vector3(base.x - shift.x, 0.0, base.y - shift.y)
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	var index_of: Dictionary = {}
	var quads: int = 0
	for j: int in range(chunk):
		for i: int in range(chunk):
			var a: int = labels[j * size + i]
			var b: int = labels[j * size + i + 1]
			var c: int = labels[(j + 1) * size + i]
			var d: int = labels[(j + 1) * size + i + 1]
			if a == 0 and b == 0 and c == 0 and d == 0:
				continue
			for reach: int in quad_sheets([a, b, c, d], levels, _group, _parted):
				var g: int = _group[reach]
				var corner: Array[int] = []
				for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					var own: int = labels[q.y * size + q.x]
					var mine: bool = own > 0 and WaterSheet.joined(reach, own, _group, _parted)
					var vkey := Vector3i(q.x, q.y, g if mine or own <= 0 else -reach)
					if not index_of.has(vkey):
						index_of[vkey] = vertices.size()
						var height: float = corner_height(surface, reach, own, mine, sheet[q.y * size + q.x], Vector2i(i0 + q.x, j0 + q.y))
						var at: Vector2 = point_scene(i0 + q.x, j0 + q.y) - base
						vertices.append(Vector3(at.x, height, at.y))
						var flow: Vector2 = flows[reach] if reach < flows.size() else Vector2.ZERO
						var marsh: bool = reach < surface.water_marsh.size() and surface.water_marsh[reach] == 1
						var running: float = 0.0 if marsh else clampf((RUN_BASE if flow.length() > 0.01 else 0.0) + _pace[reach]
							+ absf(height - levels[reach]) * RUN_PER_RAMP, 0.0, 1.0)
						colours.append(Color(flow.x * 0.5 + 0.5, -flow.y * 0.5 + 0.5, running, 0.0 if marsh else 1.0))
						var look: int = own if own > 0 else reach
						var of_marsh: bool = look < surface.water_marsh.size() and surface.water_marsh[look] == 1
						var of_sea: bool = look < surface.water_sea.size() and surface.water_sea[look] == 1
						var cell_x: int = floori(float(surface.west) + (i0 + q.x + 0.5) / 8.0)
						var cell_y: int = floori(float(surface.north) + 1.0 - (j0 + q.y + 0.5) / 8.0)
						var beyond: bool = of_sea and cell_beyond(cell_x, cell_y)
						uvs.append(Vector2(1.0 if of_sea else 0.0, 1.0 if beyond else 0.0))
						uv2s.append(Vector2(edge_blend(float(surface.west) + (i0 + q.x + 0.5) / 8.0,
							float(surface.north) + 1.0 - (j0 + q.y + 0.5) / 8.0) if of_sea else 0.0,
							1.0 if not of_sea and not of_marsh and gravel_at(cell_x, cell_y) else 0.0))
					corner.append(index_of[vkey])
				indices.append_array(PackedInt32Array([corner[0], corner[1], corner[2], corner[0], corner[2], corner[3]]))
				quads += 1
	if quads > 0:
		var view := MeshInstance3D.new()
		view.name = "Sheets"
		view.mesh = sheets_mesh(vertices, colours, uvs, uv2s, indices)
		view.material_override = material
		DrawReach.none(view)
		view.set_meta("decorative", true)
		holder.add_child(view)
	var falls: int = 0 if mode == "sheets" else build_falls(key, holder, base, labels, size, i0, j0)
	var spent: int = Time.get_ticks_usec() - started
	stats["chunks"] = chunks.size()
	stats["quads"] = int(stats["quads"]) + quads
	stats["falls"] = int(stats["falls"]) + falls
	stats["build_us"] = int(stats["build_us"]) + spent
	stats["most_build_us"] = maxi(int(stats["most_build_us"]), spent)

func build_falls(key: Vector2i, holder: Node3D, base: Vector2, labels: PackedInt32Array, size: int, i0: int, j0: int) -> int:
	var made: int = 0
	var steep := SurfaceTool.new()
	var gentle := SurfaceTool.new()
	var crash := SurfaceTool.new()
	steep.begin(Mesh.PRIMITIVE_TRIANGLES)
	gentle.begin(Mesh.PRIMITIVE_TRIANGLES)
	crash.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_steep: bool = false
	var any_gentle: bool = false
	var any_crash: bool = cascade_foam(key, crash, base) > 0
	var levels: PackedFloat32Array = surface.water_levels
	for k: Variant in _steps_by_chunk.get(key, []):
		var step: Dictionary = surface.water_falls[int(k)]
		var lip_points: Array = step.get("lip", [])
		var foot_points: Array = step.get("foot", [])
		var upper: int = int(step.get("upper", 0))
		var lower: int = int(step.get("lower", 0))
		if upper <= 0 or lower <= 0 or upper >= levels.size() or lower >= levels.size():
			continue
		var top: float = levels[upper]
		var bottom: float = levels[lower]
		var drop: float = top - bottom
		var lip: Array[Vector2] = []
		for p: Variant in lip_points:
			var i: int = int(p[0])
			var j: int = int(p[1])
			if not cell_drawn(surface.west + i / 8, surface.north - j / 8):
				continue
			lip.append(Vector2(i, j))
		if lip.size() < 1:
			continue
		var feet: Dictionary = {}
		for p: Variant in foot_points:
			feet[Vector2i(int(p[0]), int(p[1]))] = true
		var tool: SurfaceTool = steep if drop >= FALL_LEAST else gentle
		var horizontal: float = UNIT + FALL_PUSH * clampf(drop / 3.0, 0.3, 1.0)
		var rows: int = FALL_ROWS if drop >= FALL_LEAST else 3
		var drawn_any: bool = false
		var chains: Array = lip_chains(lip)
		var rescue: int = -1
		var step_way: Array = step.get("way", [])
		if step_way.size() == 2 and bool(step.get("across", true)):
			var along := Vector3(float(step_way[0]), 0.0, -float(step_way[1])).normalized()
			var best: float = -2.0
			for c: int in range(chains.size()):
				var chain_way: Vector3 = chain_way_of(chains[c], feet)
				if chain_way == Vector3.ZERO:
					continue
				var dot: float = chain_way.dot(along)
				if dot >= 0.3:
					rescue = -1
					break
				if dot > best:
					best = dot
					rescue = c
		for c: int in range(chains.size()):
			var chain: Array[Vector2] = chains[c]
			var outs: Array[Vector3] = []
			for p: Vector2 in chain:
				var way: Vector2 = point_way(p, feet)
				outs.append(Vector3(way.x, 0.0, way.y))
			var mean_way := Vector3.ZERO
			for way: Vector3 in outs:
				mean_way += way
			mean_way = mean_way.normalized() if mean_way.length() > 0.01 else Vector3.ZERO
			for n: int in range(outs.size()):
				outs[n] = mean_way
			var tops: Array[Vector3] = []
			var spans: Array[float] = []
			var ways: Array[Vector3] = []
			var run: float = 0.0
			for n: int in range(chain.size()):
				var at: Vector2 = point_scene(chain[n].x, chain[n].y) - base
				var here := Vector3(at.x, top + 0.02, at.y)
				here += mean_way * (lip_hash(chain[n], 3) - 0.5) * 2.0 * LIP_WANDER
				if n > 0:
					run += Vector2(here.x - tops[tops.size() - 1].x, here.z - tops[tops.size() - 1].z).length()
				tops.append(here)
				spans.append(run)
				ways.append(outs[n])
			if ways.is_empty() or ways[0] == Vector3.ZERO:
				continue
			if not bool(step.get("across", true)):
				continue
			var flow: Vector2 = surface.water_flows[upper] if upper < surface.water_flows.size() else Vector2.ZERO
			if step_way.size() == 2:
				flow = Vector2(float(step_way[0]), float(step_way[1]))
			if flow.length() > 0.5:
				var mean := Vector3.ZERO
				for way: Vector3 in ways:
					mean += way
				if mean.normalized().dot(Vector3(flow.x, 0.0, -flow.y).normalized()) < 0.3 and c != rescue:
					continue
			var first_side: Vector3 = (tops[0] - tops[1]).normalized() if tops.size() > 1 else Vector3(ways[0].z, 0.0, -ways[0].x)
			var last_side: Vector3 = (tops[tops.size() - 1] - tops[tops.size() - 2]).normalized() if tops.size() > 1 else -first_side
			tops.insert(0, tops[0] + first_side * UNIT * 0.3)
			spans.insert(0, -UNIT * 0.3)
			ways.insert(0, ways[0])
			tops.append(tops[tops.size() - 1] + last_side * UNIT * 0.3)
			spans.append(run + UNIT * 0.3)
			ways.append(ways[ways.size() - 1])
			var half: float = run * 0.5 + UNIT * 0.3
			for n: int in range(spans.size()):
				spans[n] -= run * 0.5
			var spread: float = minf(FOOT_SPREAD * drop, FOOT_SPREAD_MOST)
			var widen: Array[Vector3] = []
			for n: int in range(tops.size()):
				widen.append(first_side * spread if n == 0 else (last_side * spread if n == tops.size() - 1 else Vector3.ZERO))
			for r: int in range(ROLL_ROWS + rows):
				var t0: float = float(r - ROLL_ROWS) / (ROLL_ROWS if r < ROLL_ROWS else rows)
				var t1: float = float(r + 1 - ROLL_ROWS) / (ROLL_ROWS if r < ROLL_ROWS else rows)
				for n: int in range(tops.size() - 1):
					var quad: Array[Vector3] = [sheet_point(tops[n], ways[n], t0, drop, horizontal) + widen[n] * maxf(t0, 0.0),
						sheet_point(tops[n + 1], ways[n + 1], t0, drop, horizontal) + widen[n + 1] * maxf(t0, 0.0),
						sheet_point(tops[n + 1], ways[n + 1], t1, drop, horizontal) + widen[n + 1] * maxf(t1, 0.0),
						sheet_point(tops[n], ways[n], t1, drop, horizontal) + widen[n] * maxf(t1, 0.0)]
					var ts: Array[float] = [t0, t0, t1, t1]
					var columns: Array[int] = [n, n + 1, n + 1, n]
					for corner: int in [0, 1, 2, 0, 2, 3]:
						var column: int = columns[corner]
						var grown: float = spread * maxf(ts[corner], 0.0)
						var x: float = spans[column] + (-grown if column == 0 else (grown if column == tops.size() - 1 else 0.0))
						var along_water: float = ROLL_BACK * (1.0 + ts[corner]) if ts[corner] < 0.0 else ROLL_BACK + top - quad[corner].y
						fall_vertex(tool, Vector2(x, along_water), Vector2(half + grown, drop + FALL_SINK + ROLL_BACK),
							-ways[n] if ts[corner] >= 0.0 else Vector3.UP, quad[corner])
			var mid: Vector3 = (tops[1] + tops[tops.size() - 2]) * 0.5
			var foot: Vector3 = fall_point(mid, ways[0], 1.0, drop, horizontal)
			foot.y = bottom
			WaterCrash.add(crash, foot, ways[0], run + UNIT + spread * 2.0, drop, int(chain[0].x) * 7919 + int(chain[0].y))
			any_crash = true
			drawn_any = true
		if not drawn_any:
			continue
		if drop >= FALL_LEAST:
			any_steep = true
		else:
			any_gentle = true
		made += 1
	for pair: Array in [[steep, any_steep, fall_material, "Falls"], [gentle, any_gentle, cascade_material, "Cascades"],
			[crash, any_crash, crash_material, "Crash"]]:
		if not bool(pair[1]):
			continue
		var view := MeshInstance3D.new()
		view.name = str(pair[3])
		view.mesh = GpuReadback.shown(pair[0] as SurfaceTool)
		view.material_override = pair[2]
		DrawReach.none(view)
		view.set_meta("decorative", true)
		if pair[0] == crash:
			view.extra_cull_margin = CRASH_MARGIN
		holder.add_child(view)
	return made

static func sheets_mesh(vertices: PackedVector3Array, colours: PackedColorArray, uvs: PackedVector2Array, uv2s: PackedVector2Array,
		indices: PackedInt32Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func fall_vertex(tool: SurfaceTool, uv: Vector2, uv2: Vector2, normal: Vector3, at: Vector3) -> void:
	tool.set_color(FALL_TINT)
	tool.set_uv(uv)
	tool.set_uv2(uv2)
	tool.set_normal(normal)
	tool.add_vertex(at)

static func warm_drawn() -> Array[Dictionary]:
	var fall := SurfaceTool.new()
	fall.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.DOWN]:
		fall_vertex(fall, Vector2.ZERO, Vector2.ZERO, Vector3.BACK, at)
	var crash := SurfaceTool.new()
	crash.begin(Mesh.PRIMITIVE_TRIANGLES)
	WaterCrash.add(crash, Vector3.ZERO, Vector3.BACK, UNIT, 1.0, 0)
	var sheets := MeshInstance3D.new()
	sheets.mesh = sheets_mesh(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]),
		PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), PackedInt32Array([0, 1, 2]))
	sheets.material_override = MaterialLibrary.shaded(WaterShaders.REACH_PLAIN)
	var drawn: Array[Dictionary] = [{"piece": sheets, "needs": {"feature": FeatureGroups.WATER_PLAIN}}]
	for pair: Array in [[fall, MaterialLibrary.shaded(FALL_SHADER)], [crash, MaterialLibrary.shaded(CRASH_SHADER)]]:
		var view := MeshInstance3D.new()
		view.mesh = GpuReadback.shown(pair[0] as SurfaceTool)
		view.material_override = pair[1]
		drawn.append({"piece": view})
	return drawn

func cascade_foam(key: Vector2i, crash: SurfaceTool, base: Vector2) -> int:
	var made: int = 0
	var levels: PackedFloat32Array = surface.water_levels
	for k: Variant in _cascades_by_chunk.get(key, []):
		var step: Dictionary = surface.water_steps[int(k)]
		var upper: int = int(step.get("upper", 0))
		var lower: int = int(step.get("lower", 0))
		var way: Array = step.get("way", [])
		if upper <= 0 or lower <= 0 or upper >= levels.size() or lower >= levels.size() or way.size() != 2:
			continue
		var middle := Vector2.ZERO
		var count: int = 0
		for p: Variant in step.get("lip", []):
			if cell_drawn(surface.west + int(p[0]) / 8, surface.north - int(p[1]) / 8):
				middle += point_scene(float(p[0]), float(p[1])) - base
				count += 1
		if count == 0:
			continue
		middle /= count
		var out := Vector3(float(way[0]), 0.0, -float(way[1])).normalized()
		if out == Vector3.ZERO:
			continue
		var foot := Vector3(middle.x, levels[lower], middle.y) + out * UNIT * 0.5
		WaterCrash.add(crash, foot, out, count * UNIT, levels[upper] - levels[lower], int(k))
		made += 1
	return made

static func lip_hash(p: Vector2, salt: int) -> float:
	return ValueHash.cell(int(p.x), int(p.y), salt)

static func chain_way_of(chain: Array, feet: Dictionary) -> Vector3:
	var way := Vector2.ZERO
	for p: Variant in chain:
		way += point_way(p as Vector2, feet)
	return Vector3(way.x, 0.0, way.y).normalized() if way.length() > 0.01 else Vector3.ZERO

static func point_way(p: Vector2, feet: Dictionary) -> Vector2:
	var way := Vector2.ZERO
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if feet.has(Vector2i(p) + d):
			way += Vector2(d)
	if way == Vector2.ZERO:
		for d: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if feet.has(Vector2i(p) + d):
				way += Vector2(d)
	return way

static func lip_chains(points: Array[Vector2]) -> Array:
	var left: Array[Vector2] = points.duplicate()
	var chains: Array = []
	while not left.is_empty():
		var start: int = 0
		var fewest: int = 99
		for n: int in range(left.size()):
			var beside: int = 0
			for m: int in range(left.size()):
				if m != n and left[n].distance_squared_to(left[m]) <= 2.01:
					beside += 1
			if beside < fewest:
				fewest = beside
				start = n
		var chain: Array[Vector2] = [left[start]]
		left.remove_at(start)
		while true:
			var best: int = -1
			var best_d: float = 2.01
			for m: int in range(left.size()):
				var d: float = chain[chain.size() - 1].distance_squared_to(left[m])
				if d <= best_d:
					best_d = d
					best = m
			if best < 0:
				break
			chain.append(left[best])
			left.remove_at(best)
		chains.append(chain)
	return chains

static func sheet_point(top: Vector3, out: Vector3, t: float, drop: float, horizontal: float) -> Vector3:
	if t < 0.0:
		return top + Vector3.UP * ROLL_OVER + out * ROLL_BACK * t
	return fall_point(top, out, t, drop, horizontal)

static func fall_point(top: Vector3, out: Vector3, t: float, drop: float, horizontal: float) -> Vector3:
	var fallen: float = (drop + FALL_SINK) * pow(t, 1.6)
	var lean: float = horizontal * (0.55 * sqrt(t) + 0.45 * t)
	return Vector3(top.x, top.y - fallen, top.z) + out * lean
