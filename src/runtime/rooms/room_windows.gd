class_name RoomWindows
extends RefCounted

const WINDOW_SHADER: Shader = preload("res://src/runtime/world/shaders/window_glow.gdshader")

const UNINHABITED_WORDS: PackedStringArray = [
	"ruin", "abandoned", "burned", "burnt", "haunted", "crypt", "tomb", "barrow",
	"catacomb", "mausoleum", "grave", "shed", "outhouse", "barn", "cellar",
	"dungeon", "prison", "sewer", "collapsed", "wreck", "desolate", "charred",
]
const LIVELY_WORDS: PackedStringArray = [
	"inn", "tavern", "pub", "pony", "lounge", "hall", "guild", "gatehouse",
	"watchtower", "guard", "smithy", "forge", "bakery", "shop", "market",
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
	if catalogue == null or not catalogue.rooms.has(id):
		return false
	if BakedRooms.look_sky(catalogue, id) != BakedRooms.ROOFED or BakedRooms.flag(catalogue, id, "cave"):
		return false
	var text: String = room_text(catalogue, id)
	for word: String in UNINHABITED_WORDS:
		if text.contains(word):
			return false
	return true

static func lit_chance(catalogue: MapCatalogue, id: String) -> float:
	var text: String = room_text(catalogue, id)
	for word: String in LIVELY_WORDS:
		if text.contains(word):
			return 0.92
	return 0.72

static func open_outside(catalogue: MapCatalogue, id: String, side: int) -> bool:
	if catalogue == null or catalogue.layout == null:
		return false
	if not ExitRule.of_room(catalogue.rooms, id, Grid.SIDES[side]).is_empty():
		return false
	var neighbours: Array = catalogue.layout.beside(id, side)
	if neighbours.is_empty():
		return false
	for other: Variant in neighbours:
		var other_id: String = str(other)
		if other_id != id and catalogue.rooms.has(other_id) and BakedRooms.look_sky(catalogue, other_id) == BakedRooms.OPEN:
			return true
	return false

static func reach_along() -> float:
	return WINDOW_WIDTH * 0.9 + SHUTTER_GAP

static func reach_up() -> float:
	return WINDOW_HEIGHT * 0.5 + TRIM_REACH

static func wall_holds(facts: Dictionary, along: float, middle_y: float) -> bool:
	if not TypedRead.flag(facts, "drawn") or not TypedRead.flag(facts, "walled") or TypedRead.flag(facts, "outside_model"):
		return false
	if TypedRead.num(facts, "foot", INF) > middle_y - reach_up() or TypedRead.num(facts, "top", 0.0) < middle_y + reach_up():
		return false
	var from: float = along - reach_along()
	var to: float = along + reach_along()
	var spans: Array = TypedRead.arr(facts, "stretches").duplicate()
	spans.sort_custom(func(a: Variant, b: Variant) -> bool: return TypedRead.num(TypedRead.dict_of(a), "from") < TypedRead.num(TypedRead.dict_of(b), "from"))
	var reached: float = from
	for span: Dictionary in spans:
		if TypedRead.text(span, "kind") != "wall" or TypedRead.num(span, "from") > reached + 0.01:
			continue
		reached = maxf(reached, TypedRead.num(span, "to"))
		if reached >= to:
			return true
	return false

static func outer_face(facts: Dictionary) -> float:
	var half: float = Grid.SIZE * 0.5
	var inner: float = half
	for span: Dictionary in TypedRead.arr(facts, "stretches"):
		inner = minf(inner, TypedRead.num(span, "face", half))
	return 2.0 * half - inner

static func slots(room: MapRoomView, catalogue: MapCatalogue) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if room == null or room.miniature or catalogue == null or catalogue.layout == null:
		return found
	if HouseKitCrown.owns_room(room.id):
		return found
	if not MapLayout.unit_room(catalogue.layout, room.id) or not inhabited(catalogue, room.id):
		return found
	var chance: float = lit_chance(catalogue, room.id)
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
			var rng := RandomNumberGenerator.new()
			rng.seed = ("%s|win|%d|%d" % [room.id, side, idx]).hash()
			var lit: float = 1.0 if rng.randf() <= chance else 0.0
			var warm: float = rng.randf()
			found.append({"side": side, "along": along, "at": normal * out + tangent * along + Vector3.UP * middle_y,
				"yaw": atan2(normal.x, normal.z), "normal": normal, "tangent": tangent, "lit": lit, "warm": warm, "sx": 1.0, "sy": 1.0})
	return found

static func build(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var placements: Array[Dictionary] = slots(room, catalogue)
	var trim_xforms: Array[Transform3D] = []
	for p: Dictionary in placements:
		_add_window_trim(trim_xforms, Basis(Vector3.UP, TypedRead.num(p, "yaw")), p["at"], p["normal"], p["tangent"], 1.0, 1.0, true)
	if placements.is_empty():
		return
	var frame_mesh: BoxMesh = MaterialLibrary.shapes().box(Vector3(WINDOW_WIDTH + 0.14, WINDOW_HEIGHT + 0.14, FRAME_DEPTH))
	var frame_batch := MultiMesh.new()
	frame_batch.transform_format = MultiMesh.TRANSFORM_3D
	frame_batch.mesh = frame_mesh
	frame_batch.instance_count = placements.size()
	var pane_mesh: QuadMesh = MaterialLibrary.shapes().quad(Vector2(WINDOW_WIDTH, WINDOW_HEIGHT))
	var pane_batch := MultiMesh.new()
	pane_batch.transform_format = MultiMesh.TRANSFORM_3D
	pane_batch.use_custom_data = true
	pane_batch.mesh = pane_mesh
	pane_batch.instance_count = placements.size()
	for i: int in range(placements.size()):
		var p: Dictionary = placements[i]
		var sx: float = TypedRead.num(p, "sx", 1.0)
		var sy: float = TypedRead.num(p, "sy", 1.0)
		var basis := Basis(Vector3.UP, TypedRead.num(p, "yaw", 0.0)) * Basis.from_scale(Vector3(sx, sy, 1.0))
		var at: Vector3 = p["at"]
		var normal: Vector3 = p["normal"]
		frame_batch.set_instance_transform(i, Transform3D(basis, at))
		pane_batch.set_instance_transform(i, Transform3D(basis, at + normal * (FRAME_DEPTH * 0.5 + 0.015)))
		pane_batch.set_instance_custom_data(i, Color(TypedRead.num(p, "lit", 0.0), TypedRead.num(p, "warm", 0.5), 0.0, 0.0))
	var frames := MultiMeshInstance3D.new()
	frames.name = "RoomWindowFrames"
	frames.multimesh = frame_batch
	frames.material_override = Palette.shade(MaterialLibrary.standard(Color(0.20, 0.15, 0.11), 0.85), Color.WHITE, 0.85, 0.0, Palette.DETAIL_TIMBER)
	DrawReach.none(frames)
	DrawReach.camera_end(frames, REACH)
	room.add_child(frames)
	var panes := MultiMeshInstance3D.new()
	panes.name = "RoomWindowPanes"
	panes.multimesh = pane_batch
	panes.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
	DrawReach.none(panes)
	DrawReach.camera_end(panes, REACH)
	room.add_child(panes)
	if not trim_xforms.is_empty():
		var trim_mat: ShaderMaterial = Palette.shade(MaterialLibrary.standard(Color(0.23, 0.17, 0.12), 0.82), Color.WHITE, 0.85, 0.0, Palette.DETAIL_TIMBER)
		add_batch(room, "RoomWindowShutters", MaterialLibrary.shapes().box(Vector3.ONE), trim_xforms, trim_mat)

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

static func add_batch(room: MapRoomView, label: String, mesh: Mesh, xforms: Array[Transform3D], mat: Material) -> void:
	if xforms.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = xforms.size()
	for i: int in range(xforms.size()):
		batch.set_instance_transform(i, xforms[i])
	var view := MultiMeshInstance3D.new()
	view.name = label
	view.multimesh = batch
	view.material_override = mat
	DrawReach.none(view)
	DrawReach.camera_end(view, REACH)
	room.add_child(view)
