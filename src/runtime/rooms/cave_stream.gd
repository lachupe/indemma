class_name CaveStream
extends MeshInstance3D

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
	var frame: String = file.frame_of[view.id]
	var course := TypedRead.dict(TypedRead.dict_of(COURSES.data), frame)
	if course.is_empty() or map.layout.cell_of(view.id).z != TypedRead.int_of(course, "storey"):
		return
	var patches := TypedRead.dict(TypedRead.dict(file.frames, frame), "secrets")
	lay(view, field, OverlayKeys.stable_key(map, view.id), course, map, patches)

static func lay(view: MapRoomView, field: CaveRoomField, key: String, course: Dictionary, map: MapCatalogue, patches: Dictionary) -> void:
	var start := TypedRead.arr(course, "start")
	var origin := TypedRead.arr(course, "origin")
	if field == null or start.size() != 5 or origin.size() != 2:
		return
	var centre := Vector2(field.to_rock.origin.x, field.to_rock.origin.z)
	var offset := centre - Vector2(TypedRead.num_of(origin[0]), TypedRead.num_of(origin[1]))
	var parts: Array[CaveStream] = []
	for row: Dictionary in TypedRead.arr(course, "runs"):
		var sections := TypedRead.arr(row, "sections")
		if sections.is_empty():
			continue
		var first := start
		start = sections.back()
		if TypedRead.text(row, "room") != key:
			continue
		var way := TypedRead.text(row, "through")
		var opening := view.id + ":" + way
		var patch := TypedRead.dict(patches, opening)
		if not way.is_empty() and (map == null or not patch.has("other")):
			continue
		var strip := CaveStream.new()
		if not strip.build(field, centre, offset, first, sections, not way.is_empty()):
			strip.free()
			continue
		if not way.is_empty():
			strip.watch(map, opening, patch)
		parts.append(strip)
		view.add_child(strip)
	if not parts.is_empty():
		view.set_meta(META, parts)

func watch(map: MapCatalogue, opening: String, patch: Dictionary) -> void:
	_map = weakref(map)
	_opening = opening
	_reverse = TypedRead.text(patch, "other") + ":" + TypedRead.text(patch, "back", BakedRooms.opposite(opening.get_slice(":", 1)))
	DiscoveryPolicy.of(map).secrets_changed.connect(_on_secrets)
	_on_secrets("", "")

func _on_secrets(_id: String, _direction: String) -> void:
	var map := _map.get_ref() as MapCatalogue
	visible = map != null and CaveSecretFaces.known(map, _opening) and CaveSecretFaces.known(map, _reverse)

static func section(field: CaveRoomField, offset: Vector2, values: Array, in_patch: bool) -> PackedVector3Array:
	var line := PackedVector3Array()
	if values.size() != 5:
		return line
	var middle := Vector2(TypedRead.num_of(values[0]), TypedRead.num_of(values[1])) - offset
	var across := Vector2(TypedRead.num_of(values[2]), TypedRead.num_of(values[3]))
	var local := middle / field.stretch
	var level := field.floor_at(local.x, local.y) + TypedRead.num_of(values[4])
	for share: float in ACROSS:
		var at := (middle + across * share) / field.stretch
		if maxf(absf(at.x), absf(at.y)) > Grid.SIZE * 0.5 or (not in_patch and field.depth_at(at.x, at.y) <= 0.0):
			return PackedVector3Array()
		var height := minf(level, field.floor_at(at.x, at.y) - BANK_SINK) if absf(share) == 1.0 else level
		line.append(Vector3(at.x, height, at.y))
	return line

static func crosses_rock(field: CaveRoomField, previous: PackedVector3Array, line: PackedVector3Array) -> bool:
	for i: int in range(line.size()):
		var length := line[i] - previous[i]
		var steps := ceili((Vector2(length.x, length.z) * field.stretch).length() / (CaveRoomField.STEP * 0.5))
		for step: int in range(1, steps):
			var at := previous[i].lerp(line[i], float(step) / steps)
			if field.depth_at(at.x, at.z) <= 0.0:
				return true
	return false

func build(field: CaveRoomField, centre: Vector2, offset: Vector2, start: Array, sections: Array, in_patch: bool) -> bool:
	var previous := section(field, offset, start, in_patch)
	if previous.is_empty():
		return false
	var first := previous[2]
	for values: Array in sections:
		var line := section(field, offset, values, in_patch)
		if line.is_empty() or (not in_patch and crosses_rock(field, previous, line)):
			return false
		for i: int in range(1, line.size()):
			_faces.append_array(PackedVector3Array([previous[i - 1], line[i - 1], line[i], previous[i - 1], line[i], previous[i]]))
		previous = line
	var direction := previous[2] - first
	var flow := (Vector2(direction.x, direction.z) * field.stretch).normalized() * PACE
	var corners := Vector4(flow.x, flow.y, flow.x, flow.y)
	mesh = ribbon(_faces)
	name = "CaveStream"
	layers = RenderLayers.ROCK_LAYER
	set_meta(StandClear.WALKABLE, true)
	DrawReach.none(self)
	WaterShaders.bind_surface(self, water(centre, field.stretch, corners))
	return true

static func ribbon(faces: PackedVector3Array) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(faces.size())
	normals.fill(Vector3.UP)
	var arrays: Array
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = faces
	arrays[Mesh.ARRAY_NORMAL] = normals
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

static func water(centre: Vector2, stretch: Vector2, flow: Vector4) -> ShaderMaterial:
	return MaterialLibrary.shaded_with(WaterShaders.surface_shader(), {
		"map_origin": centre, "room_scale": stretch, "flow_north": flow, "flow_south": flow,
		"room_look": true, "shallow_share": 0.4, "depth_reach": 32.0, "foam_gain": 1.0, "caustics": 0.25
	})

static func warm_drawn() -> Array[Dictionary]:
	var piece := MeshInstance3D.new()
	piece.mesh = ribbon(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]))
	WaterShaders.bind_surface(piece, water(Vector2.ZERO, Vector2.ONE, Vector4.ZERO))
	return [{"piece": piece}]

static func water_y(view: MapRoomView, at: Vector2) -> float:
	if not view.has_meta(META):
		return NAN
	var streams: Array[CaveStream] = view.get_meta(META)
	for stream: CaveStream in streams:
		var height := stream.surface_y(at)
		if not is_nan(height) and height > CaveRoomField.of(view).floor_at(at.x, at.y):
			return height
	return NAN

func surface_y(at: Vector2) -> float:
	if not visible:
		return NAN
	for i: int in range(0, _faces.size(), 3):
		var height := GroundHeight.height_in_triangle(_faces[i], _faces[i + 1], _faces[i + 2], at)
		if not is_nan(height):
			return height
	return NAN
