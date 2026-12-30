class_name RoomWindows
extends RefCounted

const WINDOW_SHADER: Shader = preload("res://src/runtime/world/shaders/window_glow.gdshader")

const UNINHABITED_WORDS: PackedStringArray = [
	"ruin", "abandoned", "burned", "burnt", "haunted", "crypt", "tomb", "barrow",
	"catacomb", "mausoleum", "grave", "shed", "outhouse", "barn", "cellar",
	"dungeon", "prison", "sewer", "collapsed", "wreck", "desolate", "charred",
]

const WINDOW_WIDTH: float = 1.24
const WINDOW_HEIGHT: float = 1.42
const FRAME_DEPTH: float = 0.44
const SHUTTER_GAP: float = 0.08
const TRIM_REACH: float = 0.16
const WINDOW_BASE_Y: float = 2.05
const OFFSETS_TWO: Array[float] = [-3.6, 3.6]
const REACH: float = 110.0

static func room_text(catalogue: MapCatalogue, id: String) -> String:
	return RoomWords.joined(catalogue, id).to_lower()

static func inhabited(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue == null or not catalogue.room_table.has(id):
		return false
	if BakedRooms.look_sky(catalogue, id) != BakedRooms.ROOFED or BakedRooms.flag(catalogue, id, "cave"):
		return false
	var text: String = room_text(catalogue, id)
	for word: String in UNINHABITED_WORDS:
		if text.contains(word):
			return false
	return true

static func open_outside(catalogue: MapCatalogue, id: String, side: int) -> bool:
	if catalogue == null or catalogue.layout == null:
		return false
	if not catalogue.room_table.leads(id, Grid.SIDES[side]).is_empty() and not WayObject.reads_as_wall(catalogue, id, Grid.SIDES[side]) \
			and blind_to_way(catalogue, id, side).is_empty():
		return false
	var neighbours: Array = catalogue.layout.beside(id, side)
	if neighbours.is_empty():
		return false
	for other: Variant in neighbours:
		var other_id: String = str(other)
		if other_id != id and catalogue.room_table.has(other_id) and BakedRooms.look_sky(catalogue, other_id) == BakedRooms.OPEN:
			return true
	return false

static func blind_to_way(catalogue: MapCatalogue, id: String, side: int) -> PackedStringArray:
	var rooms := HouseDoor.walled_for(catalogue, WayRecords.side_row(catalogue, id, Grid.SIDES[side]))
	if id not in rooms and not rooms.is_empty() and WayObject.reads_as_wall(catalogue, id, Grid.SIDES[side]):
		return PackedStringArray()
	return rooms

static func reach_along() -> float:
	return WINDOW_WIDTH * 0.9 + SHUTTER_GAP

static func reach_up() -> float:
	return WINDOW_HEIGHT * 0.5 + TRIM_REACH

static func wall_holds(facts: Dictionary, along: float, middle_y: float, reach: float = reach_along()) -> bool:
	if not TypedRead.flag(facts, "drawn"):
		return false
	if TypedRead.num(facts, "foot", INF) > middle_y - reach_up() or TypedRead.num(facts, "top", 0.0) < middle_y + reach_up():
		return false
	return RoomBuild.wall_run(facts, along - reach, along + reach)

static func outer_face(facts: Dictionary) -> float:
	var half: float = Grid.SIZE * 0.5
	var inner: float = half
	for span: Dictionary in TypedRead.arr(facts, "stretches"):
		inner = minf(inner, TypedRead.num(span, "face", half))
	return 2.0 * half - inner

static func faces_a_room(catalogue: MapCatalogue, id: String, side: int, from: float, to: float) -> bool:
	var rect: Rect2 = catalogue.layout.rect_of(id)
	var span: Vector2 = RectIndex.side_span(rect, side)
	var cells: float = (span.y - span.x) / Grid.SIZE * (1.0 if side < 2 else -1.0)
	var middle: float = (span.x + span.y) * 0.5
	var low: float = minf(middle + from * cells, middle + to * cells)
	var high: float = maxf(middle + from * cells, middle + to * cells)
	for other: Variant in catalogue.layout.beside(id, side):
		var other_id: String = str(other)
		if other_id == id or not catalogue.room_table.has(other_id) or BakedRooms.look_sky(catalogue, other_id) == BakedRooms.OPEN:
			continue
		var shared: Vector2 = RectIndex.overlap_along(rect, catalogue.layout.rect_of(other_id), side)
		if minf(high, shared.y) - maxf(low, shared.x) > MapLayout.RECT_EPSILON:
			return true
	return false

static func slots(room: MapRoomView, catalogue: MapCatalogue) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if room == null or room.miniature or catalogue == null or catalogue.layout == null:
		return found
	if BuildingIndex.resolved(catalogue, "owners").has(room.id) or HouseKitCrown.owns_room(room.id):
		return found
	if not inhabited(catalogue, room.id):
		return found
	var stretch: Vector2 = catalogue.layout.dims_of(room.id) * catalogue.layout.ground.relief_scale(room.id)
	var shape: Basis = RectIndex.shape_back(stretch)
	var use: WindowLight.Use = WindowLight.use_of(catalogue, [room.id])
	var half: float = Grid.SIZE * 0.5
	for side: int in range(4):
		if not open_outside(catalogue, room.id, side) or PropWallArt.kit_glazed(catalogue, room.id, side):
			continue
		var facts: Dictionary = RoomBuild.side(room, side)
		var normal: Vector3 = room.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var reach: float = reach_along() / (stretch.y if side % 2 == 0 else stretch.x)
		var out: float = outer_face(facts) - FRAME_DEPTH * 0.5 / (stretch.x if side % 2 == 0 else stretch.y)
		var offsets: Array[float] = OFFSETS_TWO
		if reach >= OFFSETS_TWO[1]:
			offsets = [0.0]
		for idx: int in range(offsets.size()):
			var along: float = offsets[idx]
			var middle_y: float = DrawnGround.in_room(room, normal * (half - 0.8) + tangent * along) + WINDOW_BASE_Y
			if not wall_holds(facts, along, middle_y, reach) or faces_a_room(catalogue, room.id, side, along - reach, along + reach):
				continue
			var light: Color = WindowLight.pane(room.id, use, WindowLight.Floor.GROUND, "", "%d|%d" % [side, idx])
			found.append({"side": side, "blind": blind_to_way(catalogue, room.id, side), "along": along, "at": normal * out + tangent * along + Vector3.UP * middle_y,
				"yaw": atan2(normal.x, normal.z), "normal": normal, "tangent": tangent, "light": light, "shape": shape})
	return found

static func build(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var runs: Dictionary[PackedStringArray, Array] = {}
	for placement: Dictionary in slots(room, catalogue):
		var rooms: PackedStringArray = placement["blind"]
		if not runs.has(rooms):
			var run: Array[Dictionary] = []
			runs[rooms] = run
		runs[rooms].append(placement)
	for rooms: PackedStringArray in runs:
		_stand(room, runs[rooms], rooms)

static func _stand(room: MapRoomView, placements: Array[Dictionary], blind_rooms: PackedStringArray) -> void:
	var trim_xforms: Array[Transform3D] = []
	for p: Dictionary in placements:
		var trim: Array[Transform3D] = []
		_add_window_trim(trim, Basis(Vector3.UP, TypedRead.num(p, "yaw")), Vector3.ZERO, p["normal"], p["tangent"])
		var shaped := Transform3D(p["shape"] as Basis, p["at"])
		for piece: Transform3D in trim:
			trim_xforms.append(shaped * piece)
	if placements.is_empty():
		return
	var frame_mesh: BoxMesh = MaterialLibrary.shapes().box(Vector3(WINDOW_WIDTH + 0.14, WINDOW_HEIGHT + 0.14, FRAME_DEPTH))
	var poses: Array[Transform3D] = []
	var frame_batch := MultiMesh.new()
	frame_batch.transform_format = MultiMesh.TRANSFORM_3D
	frame_batch.mesh = frame_mesh
	frame_batch.instance_count = placements.size()
	var pane_mesh: QuadMesh = MaterialLibrary.shapes().quad(Vector2(WINDOW_WIDTH, WINDOW_HEIGHT))
	var pane_batch := MultiMesh.new()
	pane_batch.transform_format = MultiMesh.TRANSFORM_3D
	pane_batch.use_custom_data = true
	pane_batch.mesh = pane_mesh
	var pane_poses: Array[Transform3D] = []
	var lights: Array[Color] = []
	for i: int in range(placements.size()):
		var p: Dictionary = placements[i]
		var shape: Basis = p["shape"]
		var basis: Basis = shape * Basis(Vector3.UP, TypedRead.num(p, "yaw", 0.0))
		var at: Vector3 = p["at"]
		var normal: Vector3 = p["normal"]
		poses.append(Transform3D(basis, at))
		frame_batch.set_instance_transform(i, poses[i])
		pane_poses.append(Transform3D(basis, at + shape * normal * (FRAME_DEPTH * 0.5 + 0.015)))
		lights.append(p["light"])
	var laid: PackedFloat32Array = WindowLight.lay(pane_batch, pane_poses, lights)
	var frames: MultiMeshInstance3D = DrawReach.batch(frame_batch, FarLevels.bias_of(poses))
	frames.name = "RoomWindowFrames"
	frames.material_override = Palette.shade(MaterialLibrary.standard(Color(0.20, 0.15, 0.11), 0.85), Color.WHITE, 0.85, 0.0, Palette.DETAIL_TIMBER)
	DrawReach.none(frames)
	DrawReach.camera_end(frames, REACH)
	InsideOnly.blind(frames, blind_rooms, true)
	room.add_child(frames)
	var panes: MultiMeshInstance3D = DrawReach.batch(pane_batch, FarLevels.bias_of(poses))
	panes.name = "RoomWindowPanes"
	panes.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
	DrawReach.none(panes)
	DrawReach.camera_end(panes, REACH)
	WindowLight.follow_night(panes, laid)
	InsideOnly.blind(panes, blind_rooms, true)
	room.add_child(panes)
	if not trim_xforms.is_empty():
		var trim_mat: ShaderMaterial = Palette.shade(MaterialLibrary.standard(Color(0.23, 0.17, 0.12), 0.82), Color.WHITE, 0.85, 0.0, Palette.DETAIL_TIMBER)
		add_batch(room, "RoomWindowShutters", MaterialLibrary.shapes().box(Vector3.ONE), trim_xforms, trim_mat, blind_rooms)

static func warm_drawn() -> Array[Dictionary]:
	var panes := MeshInstance3D.new()
	panes.mesh = ShapeLibrary.make_quad(Vector2(WINDOW_WIDTH, WINDOW_HEIGHT))
	panes.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
	return [{"piece": panes}]

static func _add_window_trim(out: Array[Transform3D], basis: Basis, at: Vector3, normal: Vector3,
		tangent: Vector3) -> void:
	var w: float = WINDOW_WIDTH
	var h: float = WINDOW_HEIGHT
	var out_z: float = FRAME_DEPTH * 0.5 + 0.04
	out.append(Transform3D(basis * Basis.from_scale(Vector3(w + 0.34, 0.13, 0.24)),
		at + normal * (out_z + 0.02) - Vector3.UP * (h * 0.5 + 0.09)))
	out.append(Transform3D(basis * Basis.from_scale(Vector3(w + 0.30, 0.12, 0.20)),
		at + normal * out_z + Vector3.UP * (h * 0.5 + 0.09)))
	var sw: float = w * 0.40
	var sx_off: float = w * 0.5 + sw * 0.5 + SHUTTER_GAP
	for side_sign: float in [-1.0, 1.0]:
		var yaw_open: float = side_sign * 0.14
		var sh_basis: Basis = basis * Basis(Vector3.UP, yaw_open) * Basis.from_scale(Vector3(sw, h + 0.04, 0.08))
		out.append(Transform3D(sh_basis, at + normal * (out_z + 0.03) + tangent * (sx_off * side_sign)))

static func add_batch(room: MapRoomView, label: String, mesh: Mesh, xforms: Array[Transform3D], mat: Material,
		blind_rooms := PackedStringArray()) -> void:
	if xforms.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = xforms.size()
	for i: int in range(xforms.size()):
		batch.set_instance_transform(i, xforms[i])
	var view: MultiMeshInstance3D = DrawReach.batch(batch, FarLevels.bias_of(xforms))
	view.name = label
	view.material_override = mat
	DrawReach.none(view)
	DrawReach.camera_end(view, REACH)
	InsideOnly.blind(view, blind_rooms, true)
	room.add_child(view)
