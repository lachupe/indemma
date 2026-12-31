class_name CaveStream
extends MeshInstance3D
const LapSpy_cave_stream = preload("res://tools/lap_spy.gd")

const COURSES: JSON = preload("res://data/props/cave_streams.json")
const META: StringName = &"cave_stream"
const ACROSS: Array[float] = [-1.0, -0.78, 0.0, 0.78, 1.0]
const PACE: float = 1.2
const BANK_SINK: float = 0.06

var _faces := PackedVector3Array()
var _map: WeakRef
var _opening: String
var _reverse: String

static func attach(view: MapRoomView, map: MapCatalogue, field: CaveRoomField, file: TileStore) -> void:
	LapSpy_cave_stream.lap("cave_stream:16")
	var frame: String = file.frame_of[view.id]
	LapSpy_cave_stream.lap("cave_stream:17")
	var course := TypedRead.dict(TypedRead.dict_of(COURSES.data), frame)
	LapSpy_cave_stream.lap("cave_stream:18")
	if course.is_empty() or map.layout.cell_of(view.id).z != TypedRead.int_of(course, "storey"):
		LapSpy_cave_stream.lap("cave_stream:19")
		return
	LapSpy_cave_stream.lap("cave_stream:20")
	var patches := TypedRead.dict(TypedRead.dict(file.frames, frame), "secrets")
	LapSpy_cave_stream.lap("cave_stream:21")
	lay(view, field, OverlayKeys.stable_key(map, view.id), course, map, patches)

static func lay(view: MapRoomView, field: CaveRoomField, key: String, course: Dictionary, map: MapCatalogue, patches: Dictionary) -> void:
	LapSpy_cave_stream.lap("cave_stream:24")
	var start := TypedRead.arr(course, "start")
	LapSpy_cave_stream.lap("cave_stream:25")
	var origin := TypedRead.arr(course, "origin")
	LapSpy_cave_stream.lap("cave_stream:26")
	if field == null or start.size() != 5 or origin.size() != 2:
		LapSpy_cave_stream.lap("cave_stream:27")
		return
	LapSpy_cave_stream.lap("cave_stream:28")
	var centre := Vector2(field.to_rock.origin.x, field.to_rock.origin.z)
	LapSpy_cave_stream.lap("cave_stream:29")
	var offset := centre - Vector2(TypedRead.num_of(origin[0]), TypedRead.num_of(origin[1]))
	LapSpy_cave_stream.lap("cave_stream:30")
	var parts: Array[CaveStream] = []
	LapSpy_cave_stream.lap("cave_stream:31")
	for row: Dictionary in TypedRead.arr(course, "runs"):
		LapSpy_cave_stream.lap("cave_stream:32")
		var sections := TypedRead.arr(row, "sections")
		LapSpy_cave_stream.lap("cave_stream:33")
		if sections.is_empty():
			LapSpy_cave_stream.lap("cave_stream:34")
			continue
		LapSpy_cave_stream.lap("cave_stream:35")
		var first := start
		LapSpy_cave_stream.lap("cave_stream:36")
		start = sections.back()
		LapSpy_cave_stream.lap("cave_stream:37")
		if TypedRead.text(row, "room") != key:
			LapSpy_cave_stream.lap("cave_stream:38")
			continue
		LapSpy_cave_stream.lap("cave_stream:39")
		var way := TypedRead.text(row, "through")
		LapSpy_cave_stream.lap("cave_stream:40")
		var opening := view.id + ":" + way
		LapSpy_cave_stream.lap("cave_stream:41")
		var patch := TypedRead.dict(patches, opening)
		LapSpy_cave_stream.lap("cave_stream:42")
		if not way.is_empty() and (map == null or not patch.has("other")):
			LapSpy_cave_stream.lap("cave_stream:43")
			continue
		LapSpy_cave_stream.lap("cave_stream:44")
		var strip := CaveStream.new()
		LapSpy_cave_stream.lap("cave_stream:45")
		if not strip.build(field, centre, offset, first, sections, not way.is_empty()):
			LapSpy_cave_stream.lap("cave_stream:46")
			strip.free()
			LapSpy_cave_stream.lap("cave_stream:47")
			continue
		LapSpy_cave_stream.lap("cave_stream:48")
		if not way.is_empty():
			LapSpy_cave_stream.lap("cave_stream:49")
			strip.watch(map, opening, patch)
		LapSpy_cave_stream.lap("cave_stream:50")
		parts.append(strip)
		LapSpy_cave_stream.lap("cave_stream:51")
		view.add_child(strip)
	LapSpy_cave_stream.lap("cave_stream:52")
	if not parts.is_empty():
		LapSpy_cave_stream.lap("cave_stream:53")
		view.set_meta(META, parts)

func watch(map: MapCatalogue, opening: String, patch: Dictionary) -> void:
	LapSpy_cave_stream.lap("cave_stream:56")
	_map = weakref(map)
	LapSpy_cave_stream.lap("cave_stream:57")
	_opening = opening
	LapSpy_cave_stream.lap("cave_stream:58")
	_reverse = TypedRead.text(patch, "other") + ":" + TypedRead.text(patch, "back", BakedRooms.opposite(opening.get_slice(":", 1)))
	LapSpy_cave_stream.lap("cave_stream:59")
	DiscoveryPolicy.of(map).secrets_changed.connect(_on_secrets)
	LapSpy_cave_stream.lap("cave_stream:60")
	_on_secrets("", "")

func _on_secrets(_id: String, _direction: String) -> void:
	LapSpy_cave_stream.lap("cave_stream:63")
	var map := _map.get_ref() as MapCatalogue
	LapSpy_cave_stream.lap("cave_stream:64")
	visible = map != null and CaveSecretFaces.known(map, _opening) and CaveSecretFaces.known(map, _reverse)

static func section(field: CaveRoomField, offset: Vector2, values: Array, in_patch: bool) -> PackedVector3Array:
	LapSpy_cave_stream.lap("cave_stream:67")
	var line := PackedVector3Array()
	LapSpy_cave_stream.lap("cave_stream:68")
	if values.size() != 5:
		LapSpy_cave_stream.lap("cave_stream:69")
		return line
	LapSpy_cave_stream.lap("cave_stream:70")
	var middle := Vector2(TypedRead.num_of(values[0]), TypedRead.num_of(values[1])) - offset
	LapSpy_cave_stream.lap("cave_stream:71")
	var across := Vector2(TypedRead.num_of(values[2]), TypedRead.num_of(values[3]))
	LapSpy_cave_stream.lap("cave_stream:72")
	var local := middle / field.stretch
	LapSpy_cave_stream.lap("cave_stream:73")
	var level := field.floor_at(local.x, local.y) + TypedRead.num_of(values[4])
	LapSpy_cave_stream.lap("cave_stream:74")
	for share: float in ACROSS:
		LapSpy_cave_stream.lap("cave_stream:75")
		var at := (middle + across * share) / field.stretch
		LapSpy_cave_stream.lap("cave_stream:76")
		if maxf(absf(at.x), absf(at.y)) > Grid.SIZE * 0.5 or (not in_patch and field.depth_at(at.x, at.y) <= 0.0):
			LapSpy_cave_stream.lap("cave_stream:77")
			return PackedVector3Array()
		LapSpy_cave_stream.lap("cave_stream:78")
		var height := minf(level, field.floor_at(at.x, at.y) - BANK_SINK) if absf(share) == 1.0 else level
		LapSpy_cave_stream.lap("cave_stream:79")
		line.append(Vector3(at.x, height, at.y))
	LapSpy_cave_stream.lap("cave_stream:80")
	return line

static func crosses_rock(field: CaveRoomField, previous: PackedVector3Array, line: PackedVector3Array) -> bool:
	LapSpy_cave_stream.lap("cave_stream:83")
	for i: int in range(line.size()):
		LapSpy_cave_stream.lap("cave_stream:84")
		var length := line[i] - previous[i]
		LapSpy_cave_stream.lap("cave_stream:85")
		var steps := ceili((Vector2(length.x, length.z) * field.stretch).length() / (CaveRoomField.STEP * 0.5))
		LapSpy_cave_stream.lap("cave_stream:86")
		for step: int in range(1, steps):
			LapSpy_cave_stream.lap("cave_stream:87")
			var at := previous[i].lerp(line[i], float(step) / steps)
			LapSpy_cave_stream.lap("cave_stream:88")
			if field.depth_at(at.x, at.z) <= 0.0:
				LapSpy_cave_stream.lap("cave_stream:89")
				return true
	LapSpy_cave_stream.lap("cave_stream:90")
	return false

func build(field: CaveRoomField, centre: Vector2, offset: Vector2, start: Array, sections: Array, in_patch: bool) -> bool:
	LapSpy_cave_stream.lap("cave_stream:93")
	var previous := section(field, offset, start, in_patch)
	LapSpy_cave_stream.lap("cave_stream:94")
	if previous.is_empty():
		LapSpy_cave_stream.lap("cave_stream:95")
		return false
	LapSpy_cave_stream.lap("cave_stream:96")
	var first := previous[2]
	LapSpy_cave_stream.lap("cave_stream:97")
	for values: Array in sections:
		LapSpy_cave_stream.lap("cave_stream:98")
		var line := section(field, offset, values, in_patch)
		LapSpy_cave_stream.lap("cave_stream:99")
		if line.is_empty() or (not in_patch and crosses_rock(field, previous, line)):
			LapSpy_cave_stream.lap("cave_stream:100")
			return false
		LapSpy_cave_stream.lap("cave_stream:101")
		for i: int in range(1, line.size()):
			LapSpy_cave_stream.lap("cave_stream:102")
			_faces.append_array(PackedVector3Array([previous[i - 1], line[i - 1], line[i], previous[i - 1], line[i], previous[i]]))
		LapSpy_cave_stream.lap("cave_stream:103")
		previous = line
	LapSpy_cave_stream.lap("cave_stream:104")
	var direction := previous[2] - first
	LapSpy_cave_stream.lap("cave_stream:105")
	var flow := (Vector2(direction.x, direction.z) * field.stretch).normalized() * PACE
	LapSpy_cave_stream.lap("cave_stream:106")
	var corners := Vector4(flow.x, flow.y, flow.x, flow.y)
	LapSpy_cave_stream.lap("cave_stream:107")
	mesh = ribbon(_faces)
	LapSpy_cave_stream.lap("cave_stream:108")
	name = "CaveStream"
	LapSpy_cave_stream.lap("cave_stream:109")
	layers = RenderLayers.ROCK_LAYER
	LapSpy_cave_stream.lap("cave_stream:110")
	set_meta(StandClear.WALKABLE, true)
	LapSpy_cave_stream.lap("cave_stream:111")
	DrawReach.none(self)
	LapSpy_cave_stream.lap("cave_stream:112")
	WaterShaders.bind_surface(self, water(centre, field.stretch, corners))
	LapSpy_cave_stream.lap("cave_stream:113")
	return true

static func ribbon(faces: PackedVector3Array) -> ArrayMesh:
	LapSpy_cave_stream.lap("cave_stream:116")
	var normals := PackedVector3Array()
	LapSpy_cave_stream.lap("cave_stream:117")
	normals.resize(faces.size())
	LapSpy_cave_stream.lap("cave_stream:118")
	normals.fill(Vector3.UP)
	LapSpy_cave_stream.lap("cave_stream:119")
	var arrays: Array
	LapSpy_cave_stream.lap("cave_stream:120")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_cave_stream.lap("cave_stream:121")
	arrays[Mesh.ARRAY_VERTEX] = faces
	LapSpy_cave_stream.lap("cave_stream:122")
	arrays[Mesh.ARRAY_NORMAL] = normals
	LapSpy_cave_stream.lap("cave_stream:123")
	var made := ArrayMesh.new()
	LapSpy_cave_stream.lap("cave_stream:124")
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_cave_stream.lap("cave_stream:125")
	return made

static func water(centre: Vector2, stretch: Vector2, flow: Vector4) -> ShaderMaterial:
	LapSpy_cave_stream.lap("cave_stream:128")
	return MaterialLibrary.shaded_with(WaterShaders.surface_shader(), {
		"map_origin": centre, "room_scale": stretch, "flow_north": flow, "flow_south": flow,
		"room_look": true, "shallow_share": 0.4, "depth_reach": 32.0, "foam_gain": 1.0, "caustics": 0.25
	})

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_cave_stream.lap("cave_stream:134")
	var piece := MeshInstance3D.new()
	LapSpy_cave_stream.lap("cave_stream:135")
	piece.mesh = ribbon(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]))
	LapSpy_cave_stream.lap("cave_stream:136")
	WaterShaders.bind_surface(piece, water(Vector2.ZERO, Vector2.ONE, Vector4.ZERO))
	LapSpy_cave_stream.lap("cave_stream:137")
	return [{"piece": piece}]

static func water_y(view: MapRoomView, at: Vector2) -> float:
	LapSpy_cave_stream.lap("cave_stream:140")
	if not view.has_meta(META):
		LapSpy_cave_stream.lap("cave_stream:141")
		return NAN
	LapSpy_cave_stream.lap("cave_stream:142")
	var streams: Array[CaveStream] = view.get_meta(META)
	LapSpy_cave_stream.lap("cave_stream:143")
	for stream: CaveStream in streams:
		LapSpy_cave_stream.lap("cave_stream:144")
		var height := stream.surface_y(at)
		LapSpy_cave_stream.lap("cave_stream:145")
		if not is_nan(height) and height > CaveRoomField.of(view).floor_at(at.x, at.y):
			LapSpy_cave_stream.lap("cave_stream:146")
			return height
	LapSpy_cave_stream.lap("cave_stream:147")
	return NAN

func surface_y(at: Vector2) -> float:
	LapSpy_cave_stream.lap("cave_stream:150")
	if not visible:
		LapSpy_cave_stream.lap("cave_stream:151")
		return NAN
	LapSpy_cave_stream.lap("cave_stream:152")
	for i: int in range(0, _faces.size(), 3):
		LapSpy_cave_stream.lap("cave_stream:153")
		var height := GroundHeight.height_in_triangle(_faces[i], _faces[i + 1], _faces[i + 2], at)
		LapSpy_cave_stream.lap("cave_stream:154")
		if not is_nan(height):
			LapSpy_cave_stream.lap("cave_stream:155")
			return height
	LapSpy_cave_stream.lap("cave_stream:156")
	return NAN
