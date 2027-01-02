extends WindowHook

const COLOUR := Color(0.83, 0.86, 0.87)
const MAGIC_COLOUR := Color(0.74, 0.74, 0.88)
const MAGIC_GLINT := Color(0.80, 0.88, 0.95)
const MAGIC_SHIMMER: float = 1.0
const OPACITY: float = 0.32
const INNER: float = 0.35
const REACH: float = 2.0
const CREST: float = 3.6
const SINK: float = 0.3
const PIECES: int = 16
const WANDER: float = 2.1
const PATCHY: float = 0.7
const CREST_VARY: float = 0.4
const REACH_VARY: float = 0.3
const OVERLAP: float = 3.0
const DRIFT: float = 0.18
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
const NIGHT_GONE: float = 0.1
const DAY_FULL: float = 0.6
const FOG_GONE: float = 0.55
const NEAR_FROM: float = 4.0
const NEAR_TO: float = 16.0
const NEAR_LEAST: float = 0.2

var shown: bool = true
var sides: Array[Dictionary] = []
var build_count: int = 0
var mesh_instance := MeshInstance3D.new()

var _mesh := ArrayMesh.new()
var _material := ShaderMaterial.new()
var _seen := WindowSeen.new()
const MAZE: int = 1
const MIST: int = 2

var _misted: Array[String] = []
var _kinds: Dictionary[String, int] = {}
var _rooms: Array[String] = []
var _built: int = -1
var _maze: Dictionary[String, Array] = {}

var place_sides: Array[Dictionary] = []
var place_instance := MeshInstance3D.new()
var lighting: MapLighting = null
var _place_mesh := ArrayMesh.new()
var _place_material: ShaderMaterial
var _place_rooms: Array[String] = []
var _place_on: bool = true
var _fade: float = -1.0
var _mist: Dictionary[String, Dictionary] = {}

const SHADER: Shader = preload("res://src/runtime/world/shaders/maze_mist.gdshader")
const EDGE_THIN_SHADER: Shader = preload("res://src/runtime/world/shaders/mist_edge_thin.gdshader")
const Drawn = preload("res://src/runtime/world/maze_mist.gd")

static func warm_drawn() -> Array[Dictionary]:
	var piece: Drawn = Drawn.new()
	piece.lay_warm_sheets()
	return [{"piece": piece}]

func lay_warm_sheets() -> void:
	one_sheet(_mesh)
	one_sheet(_place_mesh)

func _init() -> void:
	name = "MazeMist"
	mesh_instance.name = "Mist"
	mesh_instance.mesh = _mesh
	DrawReach.none(mesh_instance)
	mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_material.shader = SHADER
	_material.set_shader_parameter("colour", MAGIC_COLOUR)
	_material.set_shader_parameter("glint", MAGIC_GLINT)
	_material.set_shader_parameter("shimmer", MAGIC_SHIMMER)
	_material.set_shader_parameter("opacity", OPACITY)
	_material.set_shader_parameter("drift", DRIFT)
	_material.set_shader_parameter("overlap", OVERLAP / Grid.SIZE)
	mesh_instance.material_override = _material
	mesh_instance.visible = false
	add_child(mesh_instance)
	place_instance.name = "PlaceMist"
	place_instance.mesh = _place_mesh
	DrawReach.none(place_instance)
	place_instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_place_material = _material.duplicate() as ShaderMaterial
	_place_material.set_shader_parameter("colour", COLOUR)
	_place_material.set_shader_parameter("shimmer", 0.0)
	_place_material.set_shader_parameter("opacity", 0.0)
	_place_material.set_shader_parameter("near_from", NEAR_FROM)
	_place_material.set_shader_parameter("near_to", NEAR_TO)
	_place_material.set_shader_parameter("near_least", NEAR_LEAST)
	place_instance.material_override = _place_material
	place_instance.visible = false
	add_child(place_instance)

func _process(_delta: float) -> void:
	FrameBudget.begin(&"maze_mist")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if place_allowed() != _place_on:
		_seen.forget()
	if _seen.due(window) and stale(window):
		rebuild()
	mesh_instance.visible = shown and window.details_shown and not sides.is_empty()
	var fade: float = place_fade_now()
	if absf(fade - _fade) > 0.002 or (fade == 0.0) != (_fade == 0.0):
		_fade = fade
		_place_material.set_shader_parameter("opacity", fade)
	place_instance.visible = shown and window.details_shown and not place_sides.is_empty() and _fade > 0.0

static func random_sides(map: MapCatalogue, id: String) -> Array[bool]:
	var found: Array[bool] = [false, false, false, false]
	if not map.room_table.has(id):
		return found
	var exits: Dictionary = map.room_table.exits(id)
	for side: int in range(Grid.SIDES.size()):
		found[side] = "RANDOM" in (exits.get(Grid.SIDES[side], {}) as Dictionary).get("flags", [])
	return found

static func has_random(map: MapCatalogue, id: String) -> bool:
	return random_sides(map, id).has(true)

static func random_all_round(map: MapCatalogue, id: String) -> bool:
	return not random_sides(map, id).has(false)

func is_maze(id: String) -> bool:
	return BakedRooms.maze(_seen.catalogue, id)

static func place_fade(daylight: float, fog: float, setting: float) -> float:
	return smoothstep(NIGHT_GONE, DAY_FULL, daylight) * (1.0 - smoothstep(0.0, FOG_GONE, fog)) * clampf(setting, 0.0, 1.0)

func place_fade_now() -> float:
	if lighting == null:
		return place_fade(1.0, 0.0, 1.0)
	return place_fade(float(lighting.hours.get("daylight", 1.0)), float(lighting.mix.get("fog", 0.0)), lighting.ground_mist_scale())

func place_allowed() -> bool:
	return lighting == null or lighting.ground_mist_scale() > 0.0

static func mist_of(map: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if overlay == null or not map.room_table.has(id):
		return {}
	var mist: Variant = overlay.resolve(map, id).get("mist")
	if not mist is Dictionary or float((mist as Dictionary).get("density", 0.0)) <= 0.0:
		return {}
	if BakedRooms.look_sky(map, id) != BakedRooms.OPEN:
		return {}
	return mist

static func mist_sides(map: MapCatalogue, id: String, wanted: Variant) -> Array[bool]:
	var found: Array[bool] = [false, false, false, false]
	for side: int in range(Grid.SIDES.size()):
		if wanted is Array:
			found[side] = Grid.SIDES[side] in (wanted as Array)
		elif str(wanted) == "water":
			found[side] = is_water(map, id)
			for across: Variant in map.layout.beside(id, side):
				found[side] = found[side] or is_water(map, str(across))
		else:
			found[side] = true
	return found

static func is_water(map: MapCatalogue, id: String) -> bool:
	return map.room_table.has(id) and BakedRooms.water_terrain(map, id, "FIELD") in Vocab.terrain("water_and_under")

func place_mist(id: String) -> Dictionary:
	if not _mist.has(id):
		_mist[id] = mist_of(_seen.catalogue, _seen.overlay, id)
	return _mist[id]

func sides_random(id: String) -> Array:
	if not _maze.has(id):
		_maze[id] = random_sides(_seen.catalogue, id)
	return _maze[id]

func building() -> bool:
	return _seen.behind(self)

func stale(window: MapWindow) -> bool:
	if _seen.differs(window) or place_allowed() != _place_on:
		return true
	if _seen.rooms_moved and misted_of(window) != _misted:
		return true
	return _seen.views_moved and built_count(window) != _built

func kind_of(id: String) -> int:
	var kind: int = _kinds.get(id, -1)
	if kind < 0:
		kind = (MAZE if is_maze(id) else 0) | (0 if place_mist(id).is_empty() else MIST)
		_kinds[id] = kind
	return kind

func misted_of(window: MapWindow) -> Array[String]:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var found: Array[String] = []
	for id: String in window.desired:
		if kind_of(id) != 0 and policy.mapped(id):
			found.append(id)
	return found

func built_count(window: MapWindow) -> int:
	var count: int = 0
	for id: String in _rooms:
		if window.views.has(id):
			count += 1
	for id: String in _place_rooms:
		if window.views.has(id):
			count += 1
	return count

func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if not is_same(window.catalogue, _seen.catalogue):
		_maze.clear()
	if not is_same(window.catalogue, _seen.catalogue) or not is_same(window.overlay, _seen.overlay):
		_mist.clear()
		_kinds.clear()
	_seen.take(window)
	_misted = misted_of(window)
	_rooms.clear()
	_place_rooms.clear()
	_place_on = place_allowed()
	for id: String in _misted:
		if (_kinds[id] & MAZE) != 0:
			_rooms.append(id)
		if _place_on and (_kinds[id] & MIST) != 0:
			_place_rooms.append(id)
	_built = built_count(window)
	sides.clear()
	var by_middle: Dictionary[Vector3i, Dictionary] = {}
	for id: String in _rooms:
		var place: Transform3D = window.placement(id)
		var random: Array = sides_random(id)
		for side: int in range(NORMALS.size()):
			if not random[side]:
				continue
			var normal: Vector3 = NORMALS[side]
			var along := Vector3(-normal.z, 0.0, normal.x)
			var half: float = Grid.SIZE * 0.5
			var from: Vector3 = place * (normal * half - along * half)
			var to: Vector3 = place * (normal * half + along * half)
			var key := Vector3i(((from + to) * 2.0).round())
			if by_middle.has(key):
				var shared: Dictionary = by_middle[key]
				(shared["rooms"] as Array).append(id)
				shared["boundary"] = false
				continue
			var entry: Dictionary = {"rooms": [id], "boundary": true, "from": from, "to": to, "side": side}
			by_middle[key] = entry
			sides.append(entry)
	place_sides.clear()
	var by_middle_place: Dictionary[Vector3i, Dictionary] = {}
	for id: String in _place_rooms:
		var place: Transform3D = window.placement(id)
		var mist: Dictionary = place_mist(id)
		var density: float = clampf(float(mist.get("density", 0.0)), 0.0, 0.5)
		var wanted: Array[bool] = mist_sides(_seen.catalogue, id, mist.get("sides", "all"))
		var random: Array = sides_random(id)
		for side: int in range(NORMALS.size()):
			if not wanted[side] or random[side]:
				continue
			var normal: Vector3 = NORMALS[side]
			var along := Vector3(-normal.z, 0.0, normal.x)
			var half: float = Grid.SIZE * 0.5
			var from: Vector3 = place * (normal * half - along * half)
			var to: Vector3 = place * (normal * half + along * half)
			var key := Vector3i(((from + to) * 2.0).round())
			if by_middle.has(key):
				continue
			if by_middle_place.has(key):
				var shared: Dictionary = by_middle_place[key]
				(shared["rooms"] as Array).append(id)
				shared["boundary"] = false
				shared["density"] = maxf(float(shared["density"]), density)
				shared["crest"] = maxf(float(shared["crest"]), place_crest(density))
				continue
			var entry: Dictionary = {"rooms": [id], "boundary": true, "from": from, "to": to, "side": side, "density": density,
				"crest": place_crest(density)}
			by_middle_place[key] = entry
			place_sides.append(entry)
	draw(window)
	draw_sides(window, place_sides, _place_mesh)
	build_count += 1

const PLACE_TALL: float = 1.0
const PLACE_THICK: float = 0.3

static func place_crest(density: float) -> float:
	return CREST * (1.0 + PLACE_TALL * clampf(density / PLACE_THICK, 0.0, 1.0))

func draw(window: MapWindow) -> void:
	draw_sides(window, sides, _mesh)

func draw_sides(window: MapWindow, entries: Array[Dictionary], mesh: ArrayMesh) -> void:
	mesh.clear_surfaces()
	if entries.is_empty():
		return
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	for entry: Dictionary in entries:
		var id: String = (entry["rooms"] as Array)[0]
		var scale: float = window.drawn_scale(id)
		var place: Transform3D = window.placement(id)
		var view: MapRoomView = window.views.get(id)
		var normal: Vector3 = NORMALS[int(entry["side"])]
		var along := Vector3(-normal.z, 0.0, normal.x)
		var out: Vector3 = place.basis * normal
		out.y = 0.0
		out = out.normalized()
		var strength: float = float(entry.get("density", 1.0)) * (1.0 if bool(entry["boundary"]) else INNER)
		var half: float = Grid.SIZE * 0.5
		var first: int = points.size()
		var past: float = OVERLAP / Grid.SIZE
		for step: int in range(PIECES + 1):
			var share: float = lerpf(-past, 1.0 + past, float(step) / PIECES)
			var local: Vector3 = normal * half + along * lerpf(-half, half, share)
			var on_side: Vector3 = normal * half + along * lerpf(-half, half, clampf(share, 0.0, 1.0))
			var ground: float = DrawnGround.in_room(view, on_side) * scale if view != null else 0.0
			var edge: Vector3 = place * local + Vector3.UP * ground
			var wobble: Vector3 = wobble_at(edge)
			edge += out * wobble.x * WANDER * scale
			var crest: float = float(entry.get("crest", CREST)) * (1.0 + wobble.y * CREST_VARY) * scale
			var reach: float = REACH * (1.0 + wobble.z * REACH_VARY) * scale
			var patch: float = 0.5 + 0.5 * wobble_at(edge * 0.45 + Vector3(31.0, 0.0, 17.0)).x
			var here: float = strength * (1.0 - PATCHY + PATCHY * smoothstep(0.15, 0.85, patch))
			var feet: Vector3 = Vector3.DOWN * SINK * scale
			points.append_array([edge + out * reach + feet, edge + Vector3.UP * crest, edge - out * reach + feet])
			uvs.append_array([Vector2(share, 0.0), Vector2(share, 1.0), Vector2(share, 0.0)])
			for corner: int in range(3):
				colours.append(Color(1.0, 1.0, 1.0, here))
		for step: int in range(PIECES):
			var a: int = first + step * 3
			var b: int = a + 3
			indices.append_array([a, b, a + 1, a + 1, b, b + 1, a + 1, b + 1, a + 2, a + 2, b + 1, b + 2])
	sheets(mesh, points, uvs, colours, indices)

static func sheets(mesh: ArrayMesh, points: PackedVector3Array, uvs: PackedVector2Array, colours: PackedColorArray,
		indices: PackedInt32Array) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)

static func one_sheet(mesh: ArrayMesh) -> void:
	sheets(mesh, PackedVector3Array([Vector3.ZERO, Vector3.UP, Vector3.RIGHT]), PackedVector2Array([Vector2.ZERO, Vector2.UP, Vector2.RIGHT]),
		PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]), PackedInt32Array([0, 1, 2]))

static func wobble_at(point: Vector3) -> Vector3:
	var x: float = point.x * 0.37
	var z: float = point.z * 0.37
	return Vector3(sin(x * 1.3 + z * 0.7) * 0.6 + sin(x * 0.45 - z * 1.9 + 1.7) * 0.4,
		sin(x * 0.9 - z * 1.1 + 0.4) * 0.5 + sin(x * 2.1 + z * 0.35 + 2.9) * 0.5,
		sin(x * 1.7 + z * 1.4 + 4.1))

func sides_of(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in sides:
		if id in (entry["rooms"] as Array):
			found.append(entry)
	return found

func place_sides_of(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in place_sides:
		if id in (entry["rooms"] as Array):
			found.append(entry)
	return found
