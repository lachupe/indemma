class_name GroundProducer
extends RefCounted
const LapSpy_ground_producer = preload("res://tools/lap_spy.gd")

const LAND: String = "ground|land"
const WATER: String = "ground|water"
const KEYS: PackedStringArray = [LAND, WATER]
const LIFT_SHADE: float = 0.35
const CREASE: float = 0.9999
const ROUND_SIDES: int = 32
const INPUTS: StringName = &"inputs"

static func produce(sink: RoomSink, key: String, input: Dictionary) -> Dictionary:
	LapSpy_ground_producer.lap("ground_producer:13")
	var record: Dictionary = {"params": input.get("params", {}), "hidden": bool(input.get("hidden", false)),
		"transform": Transform3D(Basis.from_scale(input.get("scale", Vector3.ONE)), Vector3(0.0, float(input.get("lift", 0.0)), 0.0)),
		"relief": input.has("relief")}
	LapSpy_ground_producer.lap("ground_producer:16")
	var arrays: Array = [] if input.has("relief") else flat_arrays(input.get("rectangles", []), float(input.get("height", 0.0)),
		input.get("round_holes", []))
	LapSpy_ground_producer.lap("ground_producer:18")
	var batch: Dictionary = sink.add(RoomSink.GROUND, key, arrays, record)
	LapSpy_ground_producer.lap("ground_producer:19")
	if input.has("relief"):
		LapSpy_ground_producer.lap("ground_producer:20")
		var holes: Array[Rect2] = []
		LapSpy_ground_producer.lap("ground_producer:21")
		holes.assign(input.get("holes", []))
		LapSpy_ground_producer.lap("ground_producer:22")
		batch[INPUTS] = [input["relief"], holes, 0.0, input.get("raises", PackedFloat32Array()), input.get("edge", PackedFloat32Array())]
	LapSpy_ground_producer.lap("ground_producer:23")
	return batch

static func complete(batch: Dictionary) -> void:
	LapSpy_ground_producer.lap("ground_producer:26")
	if RoomSink.whole(batch) or not batch.has(INPUTS):
		LapSpy_ground_producer.lap("ground_producer:27")
		return
	LapSpy_ground_producer.lap("ground_producer:28")
	var inputs: Array = batch[INPUTS]
	LapSpy_ground_producer.lap("ground_producer:29")
	batch["arrays"] = relief_arrays(inputs[0], inputs[1], inputs[2], inputs[3], inputs[4])

static func flat_arrays(rectangles: Array, height: float, round_holes: Array = []) -> Array:
	LapSpy_ground_producer.lap("ground_producer:32")
	var vertices := PackedVector3Array()
	LapSpy_ground_producer.lap("ground_producer:33")
	var normals := PackedVector3Array()
	LapSpy_ground_producer.lap("ground_producer:34")
	var indices := PackedInt32Array()
	LapSpy_ground_producer.lap("ground_producer:35")
	for rectangle: Rect2 in rectangles:
		LapSpy_ground_producer.lap("ground_producer:36")
		var at: int = vertices.size()
		LapSpy_ground_producer.lap("ground_producer:37")
		vertices.append_array(PackedVector3Array([Vector3(rectangle.position.x, height, rectangle.position.y),
			Vector3(rectangle.end.x, height, rectangle.position.y), Vector3(rectangle.end.x, height, rectangle.end.y),
			Vector3(rectangle.position.x, height, rectangle.end.y)]))
		LapSpy_ground_producer.lap("ground_producer:40")
		for k: int in range(4):
			LapSpy_ground_producer.lap("ground_producer:41")
			normals.append(Vector3.UP)
		LapSpy_ground_producer.lap("ground_producer:42")
		indices.append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))
	LapSpy_ground_producer.lap("ground_producer:43")
	var quarter: int = ROUND_SIDES / 4
	LapSpy_ground_producer.lap("ground_producer:44")
	var floor_bounds := Rect2(-8.0, -8.0, 16.0, 16.0)
	LapSpy_ground_producer.lap("ground_producer:45")
	for hole: Rect2 in round_holes:
		LapSpy_ground_producer.lap("ground_producer:46")
		if not hole.has_area() or not floor_bounds.encloses(hole):
			LapSpy_ground_producer.lap("ground_producer:47")
			continue
		LapSpy_ground_producer.lap("ground_producer:48")
		var centre: Vector2 = hole.get_center()
		LapSpy_ground_producer.lap("ground_producer:49")
		var rx: float = hole.size.x * 0.5
		LapSpy_ground_producer.lap("ground_producer:50")
		var rz: float = hole.size.y * 0.5
		LapSpy_ground_producer.lap("ground_producer:51")
		var corners: Array[Vector2] = [
			Vector2(hole.end.x, hole.end.y),
			Vector2(hole.position.x, hole.end.y),
			Vector2(hole.position.x, hole.position.y),
			Vector2(hole.end.x, hole.position.y),
		]
		LapSpy_ground_producer.lap("ground_producer:57")
		for q: int in range(4):
			LapSpy_ground_producer.lap("ground_producer:58")
			var at: int = vertices.size()
			LapSpy_ground_producer.lap("ground_producer:59")
			vertices.append(Vector3(corners[q].x, height, corners[q].y))
			LapSpy_ground_producer.lap("ground_producer:60")
			normals.append(Vector3.UP)
			LapSpy_ground_producer.lap("ground_producer:61")
			for k: int in range(quarter + 1):
				LapSpy_ground_producer.lap("ground_producer:62")
				var angle: float = TAU * float(q * quarter + k) / float(ROUND_SIDES)
				LapSpy_ground_producer.lap("ground_producer:63")
				vertices.append(Vector3(centre.x + cos(angle) * rx, height, centre.y + sin(angle) * rz))
				LapSpy_ground_producer.lap("ground_producer:64")
				normals.append(Vector3.UP)
			LapSpy_ground_producer.lap("ground_producer:65")
			for k: int in range(quarter):
				LapSpy_ground_producer.lap("ground_producer:66")
				indices.append_array(PackedInt32Array([at, at + 2 + k, at + 1 + k]))
	LapSpy_ground_producer.lap("ground_producer:67")
	var arrays: Array = []
	LapSpy_ground_producer.lap("ground_producer:68")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_ground_producer.lap("ground_producer:69")
	arrays[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_ground_producer.lap("ground_producer:70")
	arrays[Mesh.ARRAY_NORMAL] = normals
	LapSpy_ground_producer.lap("ground_producer:71")
	arrays[Mesh.ARRAY_INDEX] = indices
	LapSpy_ground_producer.lap("ground_producer:72")
	return arrays

static func raise_shade(standing: float, raises: PackedFloat32Array, local: Vector2) -> float:
	LapSpy_ground_producer.lap("ground_producer:75")
	return (standing + (GroundHeight.raised_lift_at(raises, local) if raises.size() == 9 else 0.0)) * LIFT_SHADE

static func sharpen(vertices: PackedVector3Array, normals: PackedVector3Array, shades: PackedVector2Array,
		indices: PackedInt32Array) -> void:
	LapSpy_ground_producer.lap("ground_producer:79")
	for at: int in range(0, indices.size(), 3):
		LapSpy_ground_producer.lap("ground_producer:80")
		var a: int = indices[at]
		LapSpy_ground_producer.lap("ground_producer:81")
		var b: int = indices[at + 1]
		LapSpy_ground_producer.lap("ground_producer:82")
		var c: int = indices[at + 2]
		LapSpy_ground_producer.lap("ground_producer:83")
		var normal: Vector3 = (vertices[c] - vertices[a]).cross(vertices[b] - vertices[a]).normalized()
		LapSpy_ground_producer.lap("ground_producer:84")
		if minf(normals[a].dot(normal), minf(normals[b].dot(normal), normals[c].dot(normal))) > CREASE:
			LapSpy_ground_producer.lap("ground_producer:85")
			continue
		LapSpy_ground_producer.lap("ground_producer:86")
		for k: int in range(3):
			LapSpy_ground_producer.lap("ground_producer:87")
			var corner: int = indices[at + k]
			LapSpy_ground_producer.lap("ground_producer:88")
			indices[at + k] = vertices.size()
			LapSpy_ground_producer.lap("ground_producer:89")
			vertices.append(vertices[corner])
			LapSpy_ground_producer.lap("ground_producer:90")
			normals.append(normal)
			LapSpy_ground_producer.lap("ground_producer:91")
			if not shades.is_empty():
				LapSpy_ground_producer.lap("ground_producer:92")
				shades.append(shades[corner])

static func relief_arrays(relief: PackedFloat32Array, holes: Array[Rect2], drop: float, raises: PackedFloat32Array,
		land_edge: PackedFloat32Array) -> Array:
	LapSpy_ground_producer.lap("ground_producer:96")
	var lines: Array = ReliefMaths.relief_lines(holes)
	LapSpy_ground_producer.lap("ground_producer:97")
	var cuts: Array[Rect2] = lines[2]
	LapSpy_ground_producer.lap("ground_producer:98")
	var cut: bool = not cuts.is_empty()
	LapSpy_ground_producer.lap("ground_producer:99")
	var xs: PackedFloat32Array = lines[0]
	LapSpy_ground_producer.lap("ground_producer:100")
	var zs: PackedFloat32Array = lines[1]
	LapSpy_ground_producer.lap("ground_producer:101")
	var count: int = int(round(Grid.SIZE / ReliefMaths.RELIEF_STEP)) + 1
	LapSpy_ground_producer.lap("ground_producer:102")
	var lifted: bool = relief.size() >= ReliefMaths.LIFT_AT + 9
	LapSpy_ground_producer.lap("ground_producer:103")
	var eased: bool = not land_edge.is_empty()
	LapSpy_ground_producer.lap("ground_producer:104")
	var standing: float = relief[ReliefMaths.LIFT_AT + 9] if relief.size() > ReliefMaths.LIFT_AT + 9 else 0.0
	LapSpy_ground_producer.lap("ground_producer:105")
	var vertices := PackedVector3Array()
	LapSpy_ground_producer.lap("ground_producer:106")
	var normals := PackedVector3Array()
	LapSpy_ground_producer.lap("ground_producer:107")
	var shades := PackedVector2Array()
	LapSpy_ground_producer.lap("ground_producer:108")
	var indices := PackedInt32Array()
	LapSpy_ground_producer.lap("ground_producer:109")
	var ring: int = count + 2
	LapSpy_ground_producer.lap("ground_producer:110")
	var heights := PackedFloat32Array()
	LapSpy_ground_producer.lap("ground_producer:111")
	if not cut:
		LapSpy_ground_producer.lap("ground_producer:112")
		heights.resize(ring * ring)
		LapSpy_ground_producer.lap("ground_producer:113")
		for row: int in range(ring):
			LapSpy_ground_producer.lap("ground_producer:114")
			for column: int in range(ring):
				LapSpy_ground_producer.lap("ground_producer:115")
				heights[row * ring + column] = GroundHeight.room_ground_at(relief, land_edge,
					Vector2(-8.0 + (column - 1) * ReliefMaths.RELIEF_STEP, -8.0 + (row - 1) * ReliefMaths.RELIEF_STEP))
	LapSpy_ground_producer.lap("ground_producer:117")
	for row: int in range(zs.size()):
		LapSpy_ground_producer.lap("ground_producer:118")
		for column: int in range(xs.size()):
			LapSpy_ground_producer.lap("ground_producer:119")
			var point := Vector2(xs[column], zs[row])
			LapSpy_ground_producer.lap("ground_producer:120")
			var height: float
			LapSpy_ground_producer.lap("ground_producer:121")
			if not cut:
				LapSpy_ground_producer.lap("ground_producer:122")
				var at: int = (row + 1) * ring + column + 1
				LapSpy_ground_producer.lap("ground_producer:123")
				height = heights[at]
				LapSpy_ground_producer.lap("ground_producer:124")
				normals.append(Vector3(heights[at - 1] - heights[at + 1], 2.0 * ReliefMaths.RELIEF_STEP,
					heights[at - ring] - heights[at + ring]).normalized())
			else:
				LapSpy_ground_producer.lap("ground_producer:127")
				height = GroundHeight.room_ground_at(relief, land_edge, point)
				LapSpy_ground_producer.lap("ground_producer:128")
				normals.append(Vector3(GroundHeight.room_ground_at(relief, land_edge, point - Vector2(ReliefMaths.RELIEF_STEP, 0.0))
					- GroundHeight.room_ground_at(relief, land_edge, point + Vector2(ReliefMaths.RELIEF_STEP, 0.0)), 2.0 * ReliefMaths.RELIEF_STEP,
					GroundHeight.room_ground_at(relief, land_edge, point - Vector2(0.0, ReliefMaths.RELIEF_STEP))
					- GroundHeight.room_ground_at(relief, land_edge, point + Vector2(0.0, ReliefMaths.RELIEF_STEP))).normalized())
			LapSpy_ground_producer.lap("ground_producer:132")
			vertices.append(Vector3(point.x, height, point.y))
			LapSpy_ground_producer.lap("ground_producer:133")
			if lifted:
				LapSpy_ground_producer.lap("ground_producer:134")
				shades.append(Vector2(height - GroundHeight.room_lift_at(relief, point) + raise_shade(standing, raises, point), 0.0))
			elif eased:
				LapSpy_ground_producer.lap("ground_producer:136")
				shades.append(Vector2(GroundHeight.room_relief_at(relief, point), 0.0))
	LapSpy_ground_producer.lap("ground_producer:137")
	var width: int = xs.size()
	LapSpy_ground_producer.lap("ground_producer:138")
	for row: int in range(zs.size() - 1):
		LapSpy_ground_producer.lap("ground_producer:139")
		for column: int in range(width - 1):
			LapSpy_ground_producer.lap("ground_producer:140")
			var centre := Vector2((xs[column] + xs[column + 1]) * 0.5, (zs[row] + zs[row + 1]) * 0.5)
			LapSpy_ground_producer.lap("ground_producer:141")
			var open: bool = false
			LapSpy_ground_producer.lap("ground_producer:142")
			for hole: Rect2 in cuts:
				LapSpy_ground_producer.lap("ground_producer:143")
				open = open or hole.has_point(centre)
			LapSpy_ground_producer.lap("ground_producer:144")
			if open:
				LapSpy_ground_producer.lap("ground_producer:145")
				continue
			LapSpy_ground_producer.lap("ground_producer:146")
			var a: int = row * width + column
			LapSpy_ground_producer.lap("ground_producer:147")
			var b: int = a + 1
			LapSpy_ground_producer.lap("ground_producer:148")
			var c: int = a + width + 1
			LapSpy_ground_producer.lap("ground_producer:149")
			var d: int = a + width
			LapSpy_ground_producer.lap("ground_producer:150")
			indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
	LapSpy_ground_producer.lap("ground_producer:151")
	if ReliefMaths.built_floor(relief):
		LapSpy_ground_producer.lap("ground_producer:152")
		sharpen(vertices, normals, shades, indices)
	LapSpy_ground_producer.lap("ground_producer:153")
	if drop > 0.0:
		LapSpy_ground_producer.lap("ground_producer:154")
		var laid: int = vertices.size()
		LapSpy_ground_producer.lap("ground_producer:155")
		for index: int in range(laid):
			LapSpy_ground_producer.lap("ground_producer:156")
			vertices.append(vertices[index] - Vector3(0.0, drop, 0.0))
			LapSpy_ground_producer.lap("ground_producer:157")
			normals.append(normals[index])
			LapSpy_ground_producer.lap("ground_producer:158")
			if lifted or eased:
				LapSpy_ground_producer.lap("ground_producer:159")
				shades.append(shades[index])
		LapSpy_ground_producer.lap("ground_producer:160")
		var faces: int = indices.size()
		LapSpy_ground_producer.lap("ground_producer:161")
		for index: int in range(faces):
			LapSpy_ground_producer.lap("ground_producer:162")
			indices.append(indices[index] + laid)
	LapSpy_ground_producer.lap("ground_producer:163")
	var arrays: Array = []
	LapSpy_ground_producer.lap("ground_producer:164")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_ground_producer.lap("ground_producer:165")
	arrays[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_ground_producer.lap("ground_producer:166")
	arrays[Mesh.ARRAY_NORMAL] = normals
	LapSpy_ground_producer.lap("ground_producer:167")
	if lifted or eased:
		LapSpy_ground_producer.lap("ground_producer:168")
		arrays[Mesh.ARRAY_TEX_UV2] = shades
	LapSpy_ground_producer.lap("ground_producer:169")
	arrays[Mesh.ARRAY_INDEX] = indices
	LapSpy_ground_producer.lap("ground_producer:170")
	return arrays
