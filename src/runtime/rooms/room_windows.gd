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
	"""The rooms that see whole wall, windows and all, where the others see the way on this side."""
	var rooms := HouseDoor.walled_for(catalogue, WayRecords.side_row(catalogue, id, Grid.SIDES[side]))
	if id not in rooms and not rooms.is_empty() and WayObject.reads_as_wall(catalogue, id, Grid.SIDES[side]):
		return PackedStringArray()
	return rooms

static func reach_along() -> float:
	return WINDOW_WIDTH * 0.9 + SHUTTER_GAP

static func reach_up() -> float:
	return WINDOW_HEIGHT * 0.5 + TRIM_REACH

static func wall_holds(facts: Dictionary, along: float, middle_y: float) -> bool:
	if not TypedRead.flag(facts, "drawn"):
		return false
	if TypedRead.num(facts, "foot", INF) > middle_y - reach_up() or TypedRead.num(facts, "top", 0.0) < middle_y + reach_up():
		return false
	return RoomBuild.wall_run(facts, along - reach_along(), along + reach_along())

static func outer_face(facts: Dictionary) -> float:
	var half: float = Grid.SIZE * 0.5
	var inner: float = half
	for span: Dictionary in TypedRead.arr(facts, "stretches"):
		inner = minf(inner, TypedRead.num(span, "face", half))
	return 2.0 * half - inner

static func candidate(catalogue: MapCatalogue, id: String) -> bool:
	return not BuildingIndex.resolved(catalogue, "owners").has(id) and not HouseKitCrown.owns_room(id) \
		and MapLayout.unit_room(catalogue.layout, id) and inhabited(catalogue, id)

static func drawn_on(catalogue: MapCatalogue, id: String, side: int, wall: Dictionary) -> bool:
	if not candidate(catalogue, id) or not open_outside(catalogue, id, side):
		return false
	var middle_y: float = TypedRead.num(wall, "foot", INF) + WINDOW_BASE_Y
	return OFFSETS_TWO.any(func(along: float) -> bool: return wall_holds(wall, along, middle_y))

static func slots(room: MapRoomView, catalogue: MapCatalogue) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if room == null or room.miniature or catalogue == null or catalogue.layout == null:
		return found
	# The accepted building plan already cuts and frames its own glazing.
	# Its blank bays are deliberate too. Rejected plans keep the fallback.
	if not candidate(catalogue, room.id):
		return found
	var use: WindowLight.Use = WindowLight.use_of(catalogue, [room.id])
	var half: float = Grid.SIZE * 0.5
	for side: int in range(4):
		if not open_outside(catalogue, room.id, side):
			continue
		var facts: Dictionary = RoomBuild.side(room, side)
		var normal: Vector3 = room.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var out: float = outer_face(facts) - FRAME_DEPTH * 0.5
		for idx: int in range(OFFSETS_TWO.size()):
			var along: float = OFFSETS_TWO[idx]
			var middle_y: float = DrawnGround.in_room(room, normal * (half - 0.8) + tangent * along) + WINDOW_BASE_Y
			if not wall_holds(facts, along, middle_y):
				continue
			var light: Color = WindowLight.pane(room.id, use, WindowLight.Floor.GROUND, "", "%d|%d" % [side, idx])
			found.append({"side": side, "blind": blind_to_way(catalogue, room.id, side), "along": along, "at": normal * out + tangent * along + Vector3.UP * middle_y,
				"yaw": atan2(normal.x, normal.z), "normal": normal, "tangent": tangent, "light": light, "sx": 1.0, "sy": 1.0})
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
	"""One run of windows; `blind_rooms` see it only while standing inside."""
	var trim_xforms: Array[Transform3D] = []
	for p: Dictionary in placements:
		_add_window_trim(trim_xforms, Basis(Vector3.UP, TypedRead.num(p, "yaw")), p["at"], p["normal"], p["tangent"], 1.0, 1.0, true)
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
		var sx: float = TypedRead.num(p, "sx", 1.0)
		var sy: float = TypedRead.num(p, "sy", 1.0)
		var basis := Basis(Vector3.UP, TypedRead.num(p, "yaw", 0.0)) * Basis.from_scale(Vector3(sx, sy, 1.0))
		var at: Vector3 = p["at"]
		var normal: Vector3 = p["normal"]
		poses.append(Transform3D(basis, at))
		frame_batch.set_instance_transform(i, poses[i])
		pane_poses.append(Transform3D(basis, at + normal * (FRAME_DEPTH * 0.5 + 0.015)))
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
		tangent: Vector3, sx: float, sy: float, shutters: bool) -> void:
	var w: float = WINDOW_WIDTH * sx
	var h: float = WINDOW_HEIGHT * sy
	var out_z: float = FRAME_DEPTH * 0.5 + 0.04
	out.append(Transform3D(basis * Basis.from_scale(Vector3(w + 0.34, 0.13, 0.24)),
		at + normal * (out_z + 0.02) - Vector3.UP * (h * 0.5 + 0.09)))
	out.append(Transform3D(basis * Basis.from_scale(Vector3(w + 0.30, 0.12, 0.20)),
		at + normal * out_z + Vector3.UP * (h * 0.5 + 0.09)))
	if not shutters:
		return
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
