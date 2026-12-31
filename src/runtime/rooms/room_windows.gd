class_name RoomWindows
extends RefCounted
const LapSpy_room_windows = preload("res://tools/lap_spy.gd")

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
	LapSpy_room_windows.lap("room_windows:22")
	return RoomWords.joined(catalogue, id).to_lower()

static func inhabited(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_room_windows.lap("room_windows:25")
	if catalogue == null or not catalogue.room_table.has(id):
		LapSpy_room_windows.lap("room_windows:26")
		return false
	LapSpy_room_windows.lap("room_windows:27")
	if BakedRooms.look_sky(catalogue, id) != BakedRooms.ROOFED or BakedRooms.flag(catalogue, id, "cave"):
		LapSpy_room_windows.lap("room_windows:28")
		return false
	LapSpy_room_windows.lap("room_windows:29")
	var text: String = room_text(catalogue, id)
	LapSpy_room_windows.lap("room_windows:30")
	for word: String in UNINHABITED_WORDS:
		LapSpy_room_windows.lap("room_windows:31")
		if text.contains(word):
			LapSpy_room_windows.lap("room_windows:32")
			return false
	LapSpy_room_windows.lap("room_windows:33")
	return true

static func open_outside(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy_room_windows.lap("room_windows:36")
	if catalogue == null or catalogue.layout == null:
		LapSpy_room_windows.lap("room_windows:37")
		return false
	LapSpy_room_windows.lap("room_windows:38")
	if not catalogue.room_table.leads(id, Grid.SIDES[side]).is_empty() and not WayObject.reads_as_wall(catalogue, id, Grid.SIDES[side]) \
			and blind_to_way(catalogue, id, side).is_empty():
		LapSpy_room_windows.lap("room_windows:40")
		return false
	LapSpy_room_windows.lap("room_windows:41")
	var neighbours: Array = catalogue.layout.beside(id, side)
	LapSpy_room_windows.lap("room_windows:42")
	if neighbours.is_empty():
		LapSpy_room_windows.lap("room_windows:43")
		return false
	LapSpy_room_windows.lap("room_windows:44")
	for other: Variant in neighbours:
		LapSpy_room_windows.lap("room_windows:45")
		var other_id: String = str(other)
		LapSpy_room_windows.lap("room_windows:46")
		if other_id != id and catalogue.room_table.has(other_id) and BakedRooms.look_sky(catalogue, other_id) == BakedRooms.OPEN:
			LapSpy_room_windows.lap("room_windows:47")
			return true
	LapSpy_room_windows.lap("room_windows:48")
	return false

static func blind_to_way(catalogue: MapCatalogue, id: String, side: int) -> PackedStringArray:
	LapSpy_room_windows.lap("room_windows:51")
	var rooms := HouseDoor.walled_for(catalogue, WayRecords.side_row(catalogue, id, Grid.SIDES[side]))
	LapSpy_room_windows.lap("room_windows:52")
	if id not in rooms and not rooms.is_empty() and WayObject.reads_as_wall(catalogue, id, Grid.SIDES[side]):
		LapSpy_room_windows.lap("room_windows:53")
		return PackedStringArray()
	LapSpy_room_windows.lap("room_windows:54")
	return rooms

static func reach_along() -> float:
	LapSpy_room_windows.lap("room_windows:57")
	return WINDOW_WIDTH * 0.9 + SHUTTER_GAP

static func reach_up() -> float:
	LapSpy_room_windows.lap("room_windows:60")
	return WINDOW_HEIGHT * 0.5 + TRIM_REACH

static func wall_holds(facts: Dictionary, along: float, middle_y: float, reach: float = reach_along()) -> bool:
	LapSpy_room_windows.lap("room_windows:63")
	if not TypedRead.flag(facts, "drawn"):
		LapSpy_room_windows.lap("room_windows:64")
		return false
	LapSpy_room_windows.lap("room_windows:65")
	if TypedRead.num(facts, "foot", INF) > middle_y - reach_up() or TypedRead.num(facts, "top", 0.0) < middle_y + reach_up():
		LapSpy_room_windows.lap("room_windows:66")
		return false
	LapSpy_room_windows.lap("room_windows:67")
	return RoomBuild.wall_run(facts, along - reach, along + reach)

static func outer_face(facts: Dictionary) -> float:
	LapSpy_room_windows.lap("room_windows:70")
	var half: float = Grid.SIZE * 0.5
	LapSpy_room_windows.lap("room_windows:71")
	var inner: float = half
	LapSpy_room_windows.lap("room_windows:72")
	for span: Dictionary in TypedRead.arr(facts, "stretches"):
		LapSpy_room_windows.lap("room_windows:73")
		inner = minf(inner, TypedRead.num(span, "face", half))
	LapSpy_room_windows.lap("room_windows:74")
	return 2.0 * half - inner

static func faces_a_room(catalogue: MapCatalogue, id: String, side: int, from: float, to: float) -> bool:
	LapSpy_room_windows.lap("room_windows:77")
	var rect: Rect2 = catalogue.layout.rect_of(id)
	LapSpy_room_windows.lap("room_windows:78")
	var span: Vector2 = RectIndex.side_span(rect, side)
	LapSpy_room_windows.lap("room_windows:79")
	var cells: float = (span.y - span.x) / Grid.SIZE * (1.0 if side < 2 else -1.0)
	LapSpy_room_windows.lap("room_windows:80")
	var middle: float = (span.x + span.y) * 0.5
	LapSpy_room_windows.lap("room_windows:81")
	var low: float = minf(middle + from * cells, middle + to * cells)
	LapSpy_room_windows.lap("room_windows:82")
	var high: float = maxf(middle + from * cells, middle + to * cells)
	LapSpy_room_windows.lap("room_windows:83")
	for other: Variant in catalogue.layout.beside(id, side):
		LapSpy_room_windows.lap("room_windows:84")
		var other_id: String = str(other)
		LapSpy_room_windows.lap("room_windows:85")
		if other_id == id or not catalogue.room_table.has(other_id) or BakedRooms.look_sky(catalogue, other_id) == BakedRooms.OPEN:
			LapSpy_room_windows.lap("room_windows:86")
			continue
		LapSpy_room_windows.lap("room_windows:87")
		var shared: Vector2 = RectIndex.overlap_along(rect, catalogue.layout.rect_of(other_id), side)
		LapSpy_room_windows.lap("room_windows:88")
		if minf(high, shared.y) - maxf(low, shared.x) > MapLayout.RECT_EPSILON:
			LapSpy_room_windows.lap("room_windows:89")
			return true
	LapSpy_room_windows.lap("room_windows:90")
	return false

static func slots(room: MapRoomView, catalogue: MapCatalogue) -> Array[Dictionary]:
	LapSpy_room_windows.lap("room_windows:93")
	var found: Array[Dictionary] = []
	LapSpy_room_windows.lap("room_windows:94")
	if room == null or room.miniature or catalogue == null or catalogue.layout == null:
		LapSpy_room_windows.lap("room_windows:95")
		return found
	LapSpy_room_windows.lap("room_windows:96")
	if BuildingIndex.resolved(catalogue, "owners").has(room.id) or HouseKitCrown.owns_room(room.id):
		LapSpy_room_windows.lap("room_windows:97")
		return found
	LapSpy_room_windows.lap("room_windows:98")
	if not inhabited(catalogue, room.id):
		LapSpy_room_windows.lap("room_windows:99")
		return found
	LapSpy_room_windows.lap("room_windows:100")
	var stretch: Vector2 = catalogue.layout.dims_of(room.id) * catalogue.layout.ground.relief_scale(room.id)
	LapSpy_room_windows.lap("room_windows:101")
	var shape: Basis = RectIndex.shape_back(stretch)
	LapSpy_room_windows.lap("room_windows:102")
	var use: WindowLight.Use = WindowLight.use_of(catalogue, [room.id])
	LapSpy_room_windows.lap("room_windows:103")
	var half: float = Grid.SIZE * 0.5
	LapSpy_room_windows.lap("room_windows:104")
	for side: int in range(4):
		LapSpy_room_windows.lap("room_windows:105")
		if not open_outside(catalogue, room.id, side) or PropWallArt.kit_glazed(catalogue, room.id, side):
			LapSpy_room_windows.lap("room_windows:106")
			continue
		LapSpy_room_windows.lap("room_windows:107")
		var facts: Dictionary = RoomBuild.side(room, side)
		LapSpy_room_windows.lap("room_windows:108")
		var normal: Vector3 = room.normals[side]
		LapSpy_room_windows.lap("room_windows:109")
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_room_windows.lap("room_windows:110")
		var reach: float = reach_along() / (stretch.y if side % 2 == 0 else stretch.x)
		LapSpy_room_windows.lap("room_windows:111")
		var out: float = outer_face(facts) - FRAME_DEPTH * 0.5 / (stretch.x if side % 2 == 0 else stretch.y)
		LapSpy_room_windows.lap("room_windows:112")
		var offsets: Array[float] = OFFSETS_TWO
		LapSpy_room_windows.lap("room_windows:113")
		if reach >= OFFSETS_TWO[1]:
			LapSpy_room_windows.lap("room_windows:114")
			offsets = [0.0]
		LapSpy_room_windows.lap("room_windows:115")
		for idx: int in range(offsets.size()):
			LapSpy_room_windows.lap("room_windows:116")
			var along: float = offsets[idx]
			LapSpy_room_windows.lap("room_windows:117")
			var middle_y: float = DrawnGround.in_room(room, normal * (half - 0.8) + tangent * along) + WINDOW_BASE_Y
			LapSpy_room_windows.lap("room_windows:118")
			if not wall_holds(facts, along, middle_y, reach) or faces_a_room(catalogue, room.id, side, along - reach, along + reach):
				LapSpy_room_windows.lap("room_windows:119")
				continue
			LapSpy_room_windows.lap("room_windows:120")
			var light: Color = WindowLight.pane(room.id, use, WindowLight.Floor.GROUND, "", "%d|%d" % [side, idx])
			LapSpy_room_windows.lap("room_windows:121")
			found.append({"side": side, "blind": blind_to_way(catalogue, room.id, side), "along": along, "at": normal * out + tangent * along + Vector3.UP * middle_y,
				"yaw": atan2(normal.x, normal.z), "normal": normal, "tangent": tangent, "light": light, "shape": shape})
	LapSpy_room_windows.lap("room_windows:123")
	return found

static func build(room: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_room_windows.lap("room_windows:126")
	var runs: Dictionary[PackedStringArray, Array] = {}
	LapSpy_room_windows.lap("room_windows:127")
	for placement: Dictionary in slots(room, catalogue):
		LapSpy_room_windows.lap("room_windows:128")
		var rooms: PackedStringArray = placement["blind"]
		LapSpy_room_windows.lap("room_windows:129")
		if not runs.has(rooms):
			LapSpy_room_windows.lap("room_windows:130")
			var run: Array[Dictionary] = []
			LapSpy_room_windows.lap("room_windows:131")
			runs[rooms] = run
		LapSpy_room_windows.lap("room_windows:132")
		runs[rooms].append(placement)
	LapSpy_room_windows.lap("room_windows:133")
	for rooms: PackedStringArray in runs:
		LapSpy_room_windows.lap("room_windows:134")
		_stand(room, runs[rooms], rooms)

static func _stand(room: MapRoomView, placements: Array[Dictionary], blind_rooms: PackedStringArray) -> void:
	LapSpy_room_windows.lap("room_windows:137")
	var trim_xforms: Array[Transform3D] = []
	LapSpy_room_windows.lap("room_windows:138")
	for p: Dictionary in placements:
		LapSpy_room_windows.lap("room_windows:139")
		var trim: Array[Transform3D] = []
		LapSpy_room_windows.lap("room_windows:140")
		_add_window_trim(trim, Basis(Vector3.UP, TypedRead.num(p, "yaw")), Vector3.ZERO, p["normal"], p["tangent"])
		LapSpy_room_windows.lap("room_windows:141")
		var shaped := Transform3D(p["shape"] as Basis, p["at"])
		LapSpy_room_windows.lap("room_windows:142")
		for piece: Transform3D in trim:
			LapSpy_room_windows.lap("room_windows:143")
			trim_xforms.append(shaped * piece)
	LapSpy_room_windows.lap("room_windows:144")
	if placements.is_empty():
		LapSpy_room_windows.lap("room_windows:145")
		return
	LapSpy_room_windows.lap("room_windows:146")
	var frame_mesh: BoxMesh = MaterialLibrary.shapes().box(Vector3(WINDOW_WIDTH + 0.14, WINDOW_HEIGHT + 0.14, FRAME_DEPTH))
	LapSpy_room_windows.lap("room_windows:147")
	var poses: Array[Transform3D] = []
	LapSpy_room_windows.lap("room_windows:148")
	var frame_batch := MultiMesh.new()
	LapSpy_room_windows.lap("room_windows:149")
	frame_batch.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_room_windows.lap("room_windows:150")
	frame_batch.mesh = frame_mesh
	LapSpy_room_windows.lap("room_windows:151")
	frame_batch.instance_count = placements.size()
	LapSpy_room_windows.lap("room_windows:152")
	var pane_mesh: QuadMesh = MaterialLibrary.shapes().quad(Vector2(WINDOW_WIDTH, WINDOW_HEIGHT))
	LapSpy_room_windows.lap("room_windows:153")
	var pane_batch := MultiMesh.new()
	LapSpy_room_windows.lap("room_windows:154")
	pane_batch.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_room_windows.lap("room_windows:155")
	pane_batch.use_custom_data = true
	LapSpy_room_windows.lap("room_windows:156")
	pane_batch.mesh = pane_mesh
	LapSpy_room_windows.lap("room_windows:157")
	var pane_poses: Array[Transform3D] = []
	LapSpy_room_windows.lap("room_windows:158")
	var lights: Array[Color] = []
	LapSpy_room_windows.lap("room_windows:159")
	for i: int in range(placements.size()):
		LapSpy_room_windows.lap("room_windows:160")
		var p: Dictionary = placements[i]
		LapSpy_room_windows.lap("room_windows:161")
		var shape: Basis = p["shape"]
		LapSpy_room_windows.lap("room_windows:162")
		var basis: Basis = shape * Basis(Vector3.UP, TypedRead.num(p, "yaw", 0.0))
		LapSpy_room_windows.lap("room_windows:163")
		var at: Vector3 = p["at"]
		LapSpy_room_windows.lap("room_windows:164")
		var normal: Vector3 = p["normal"]
		LapSpy_room_windows.lap("room_windows:165")
		poses.append(Transform3D(basis, at))
		LapSpy_room_windows.lap("room_windows:166")
		frame_batch.set_instance_transform(i, poses[i])
		LapSpy_room_windows.lap("room_windows:167")
		pane_poses.append(Transform3D(basis, at + shape * normal * (FRAME_DEPTH * 0.5 + 0.015)))
		LapSpy_room_windows.lap("room_windows:168")
		lights.append(p["light"])
	LapSpy_room_windows.lap("room_windows:169")
	var laid: PackedFloat32Array = WindowLight.lay(pane_batch, pane_poses, lights)
	LapSpy_room_windows.lap("room_windows:170")
	var frames: MultiMeshInstance3D = DrawReach.batch(frame_batch, FarLevels.bias_of(poses))
	LapSpy_room_windows.lap("room_windows:171")
	frames.name = "RoomWindowFrames"
	LapSpy_room_windows.lap("room_windows:172")
	frames.material_override = Palette.shade(MaterialLibrary.standard(Color(0.20, 0.15, 0.11), 0.85), Color.WHITE, 0.85, 0.0, Palette.DETAIL_TIMBER)
	LapSpy_room_windows.lap("room_windows:173")
	DrawReach.none(frames)
	LapSpy_room_windows.lap("room_windows:174")
	DrawReach.camera_end(frames, REACH)
	LapSpy_room_windows.lap("room_windows:175")
	InsideOnly.blind(frames, blind_rooms, true)
	LapSpy_room_windows.lap("room_windows:176")
	room.add_child(frames)
	LapSpy_room_windows.lap("room_windows:177")
	var panes: MultiMeshInstance3D = DrawReach.batch(pane_batch, FarLevels.bias_of(poses))
	LapSpy_room_windows.lap("room_windows:178")
	panes.name = "RoomWindowPanes"
	LapSpy_room_windows.lap("room_windows:179")
	panes.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
	LapSpy_room_windows.lap("room_windows:180")
	DrawReach.none(panes)
	LapSpy_room_windows.lap("room_windows:181")
	DrawReach.camera_end(panes, REACH)
	LapSpy_room_windows.lap("room_windows:182")
	WindowLight.follow_night(panes, laid)
	LapSpy_room_windows.lap("room_windows:183")
	InsideOnly.blind(panes, blind_rooms, true)
	LapSpy_room_windows.lap("room_windows:184")
	room.add_child(panes)
	LapSpy_room_windows.lap("room_windows:185")
	if not trim_xforms.is_empty():
		LapSpy_room_windows.lap("room_windows:186")
		var trim_mat: ShaderMaterial = Palette.shade(MaterialLibrary.standard(Color(0.23, 0.17, 0.12), 0.82), Color.WHITE, 0.85, 0.0, Palette.DETAIL_TIMBER)
		LapSpy_room_windows.lap("room_windows:187")
		add_batch(room, "RoomWindowShutters", MaterialLibrary.shapes().box(Vector3.ONE), trim_xforms, trim_mat, blind_rooms)

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_room_windows.lap("room_windows:190")
	var panes := MeshInstance3D.new()
	LapSpy_room_windows.lap("room_windows:191")
	panes.mesh = ShapeLibrary.make_quad(Vector2(WINDOW_WIDTH, WINDOW_HEIGHT))
	LapSpy_room_windows.lap("room_windows:192")
	panes.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
	LapSpy_room_windows.lap("room_windows:193")
	return [{"piece": panes}]

static func _add_window_trim(out: Array[Transform3D], basis: Basis, at: Vector3, normal: Vector3,
		tangent: Vector3) -> void:
	LapSpy_room_windows.lap("room_windows:197")
	var w: float = WINDOW_WIDTH
	LapSpy_room_windows.lap("room_windows:198")
	var h: float = WINDOW_HEIGHT
	LapSpy_room_windows.lap("room_windows:199")
	var out_z: float = FRAME_DEPTH * 0.5 + 0.04
	LapSpy_room_windows.lap("room_windows:200")
	out.append(Transform3D(basis * Basis.from_scale(Vector3(w + 0.34, 0.13, 0.24)),
		at + normal * (out_z + 0.02) - Vector3.UP * (h * 0.5 + 0.09)))
	LapSpy_room_windows.lap("room_windows:202")
	out.append(Transform3D(basis * Basis.from_scale(Vector3(w + 0.30, 0.12, 0.20)),
		at + normal * out_z + Vector3.UP * (h * 0.5 + 0.09)))
	LapSpy_room_windows.lap("room_windows:204")
	var sw: float = w * 0.40
	LapSpy_room_windows.lap("room_windows:205")
	var sx_off: float = w * 0.5 + sw * 0.5 + SHUTTER_GAP
	LapSpy_room_windows.lap("room_windows:206")
	for side_sign: float in [-1.0, 1.0]:
		LapSpy_room_windows.lap("room_windows:207")
		var yaw_open: float = side_sign * 0.14
		LapSpy_room_windows.lap("room_windows:208")
		var sh_basis: Basis = basis * Basis(Vector3.UP, yaw_open) * Basis.from_scale(Vector3(sw, h + 0.04, 0.08))
		LapSpy_room_windows.lap("room_windows:209")
		out.append(Transform3D(sh_basis, at + normal * (out_z + 0.03) + tangent * (sx_off * side_sign)))

static func add_batch(room: MapRoomView, label: String, mesh: Mesh, xforms: Array[Transform3D], mat: Material,
		blind_rooms := PackedStringArray()) -> void:
	LapSpy_room_windows.lap("room_windows:213")
	if xforms.is_empty():
		LapSpy_room_windows.lap("room_windows:214")
		return
	LapSpy_room_windows.lap("room_windows:215")
	var batch := MultiMesh.new()
	LapSpy_room_windows.lap("room_windows:216")
	batch.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_room_windows.lap("room_windows:217")
	batch.mesh = mesh
	LapSpy_room_windows.lap("room_windows:218")
	batch.instance_count = xforms.size()
	LapSpy_room_windows.lap("room_windows:219")
	for i: int in range(xforms.size()):
		LapSpy_room_windows.lap("room_windows:220")
		batch.set_instance_transform(i, xforms[i])
	LapSpy_room_windows.lap("room_windows:221")
	var view: MultiMeshInstance3D = DrawReach.batch(batch, FarLevels.bias_of(xforms))
	LapSpy_room_windows.lap("room_windows:222")
	view.name = label
	LapSpy_room_windows.lap("room_windows:223")
	view.material_override = mat
	LapSpy_room_windows.lap("room_windows:224")
	DrawReach.none(view)
	LapSpy_room_windows.lap("room_windows:225")
	DrawReach.camera_end(view, REACH)
	LapSpy_room_windows.lap("room_windows:226")
	InsideOnly.blind(view, blind_rooms, true)
	LapSpy_room_windows.lap("room_windows:227")
	room.add_child(view)
