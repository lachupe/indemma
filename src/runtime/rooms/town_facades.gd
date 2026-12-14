class_name TownFacades
extends RefCounted

const EXCLUDED_CULTURES: PackedStringArray = ["elven", "silvan", "dwarven", "orc", "troll", "hobbit"]
const REACH: float = 110.0
const PLINTH_COLOR := Color(0.54, 0.52, 0.48)
const PLASTER_COLOR := Color(0.76, 0.72, 0.64)
const TIMBER_COLOR := Color(0.21, 0.15, 0.10)
const SLATE_COLOR := Color(0.24, 0.27, 0.32)
const POST_OFFSETS: Array[float] = [-7.55, -5.35, -1.85, 1.85, 5.35, 7.55]
const CORBEL_OFFSETS: Array[float] = [-6.4, -3.6, 0.0, 3.6, 6.4]
const BRACE_OFFSETS: Array[float] = [-6.45, 6.45]

static func applies(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	if room == null or room.miniature or catalogue == null or catalogue.layout == null:
		return false
	if not MapLayout.unit_room(catalogue.layout, room.id) or not RoomWindows.inhabited(catalogue, room.id):
		return false
	return not (room.culture.to_lower() in EXCLUDED_CULTURES)

static func faces_open(catalogue: MapCatalogue, id: String, side: int) -> bool:
	if catalogue == null or catalogue.layout == null:
		return false
	var neighbours: Array = catalogue.layout.beside(id, side)
	if neighbours.is_empty():
		return false
	for other: Variant in neighbours:
		var other_id: String = str(other)
		if other_id != id and catalogue.rooms.has(other_id) and BakedRooms.look_sky(catalogue, other_id) == BakedRooms.OPEN:
			return true
	return false

static func has_gable(room_id: String, side: int, closed: bool) -> bool:
	if closed:
		return true
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s|gable|%d" % [room_id, side]).hash()
	return rng.randf() < 0.55

static func _make_gable_prism() -> PrismMesh:
	var prism := PrismMesh.new()
	prism.left_to_right = 0.5
	prism.size = Vector3(4.48, 1.98, 1.04)
	return prism

static func build(room: MapRoomView, catalogue: MapCatalogue) -> void:
	if not applies(room, catalogue):
		return
	var stone_xforms: Array[Transform3D] = []
	var plaster_xforms: Array[Transform3D] = []
	var gable_xforms: Array[Transform3D] = []
	var timber_xforms: Array[Transform3D] = []
	var slate_xforms: Array[Transform3D] = []
	var half: float = Grid.SIZE * 0.5
	var chimney_placed: bool = false
	for side: int in range(4):
		if not faces_open(catalogue, room.id, side):
			continue
		var closed: bool = ExitRule.of_room(catalogue.rooms, room.id, Grid.SIDES[side]).is_empty()
		var normal: Vector3 = room.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var yaw: float = atan2(normal.x, normal.z)
		var basis := Basis(Vector3.UP, yaw)
		var ground_y: float = DrawnGround.in_room(room, normal * (half - 0.8))
		var base_at: Vector3 = normal * (half + 0.30) + Vector3.UP * ground_y
		if closed:
			stone_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(Grid.SIZE - 0.08, 0.20, 0.76)),
				base_at + normal * 0.28 + Vector3.UP * 0.08))
			stone_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(Grid.SIZE - 0.04, 0.88, 0.28)),
				base_at + normal * 0.10 + Vector3.UP * 0.44))
			stone_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(Grid.SIZE + 0.04, 0.12, 0.38)),
				base_at + normal * 0.14 + Vector3.UP * 0.90))
		else:
			for pier: float in [-6.8, 6.8]:
				stone_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(2.2, 0.90, 0.30)),
					base_at + normal * 0.10 + tangent * pier + Vector3.UP * 0.45))
		plaster_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(Grid.SIZE - 0.06, 1.40, 0.26)),
			base_at + normal * 0.10 + Vector3.UP * 3.52))
		timber_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(Grid.SIZE + 0.08, 0.22, 0.36)),
			base_at + normal * 0.14 + Vector3.UP * 2.80))
		timber_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(Grid.SIZE + 0.12, 0.20, 0.36)),
			base_at + normal * 0.14 + Vector3.UP * 4.20))
		for along: float in POST_OFFSETS:
			timber_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(0.22, 1.40, 0.32)),
				base_at + normal * 0.13 + tangent * along + Vector3.UP * 3.50))
		for along: float in [-7.55, 7.55]:
			timber_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(0.26, 2.74, 0.30)),
				base_at + normal * 0.08 + tangent * along + Vector3.UP * 1.37))
		for along: float in CORBEL_OFFSETS:
			timber_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(0.20, 0.28, 0.30)),
				base_at + normal * 0.12 + tangent * along + Vector3.UP * 2.58))
		for along: float in BRACE_OFFSETS:
			var lean: float = 0.56 if along < 0.0 else -0.56
			var brace_basis: Basis = basis * Basis(Vector3.FORWARD, lean) * Basis.from_scale(Vector3(0.16, 1.48, 0.28))
			timber_xforms.append(Transform3D(brace_basis, base_at + normal * 0.13 + tangent * along + Vector3.UP * 3.50))
		timber_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(Grid.SIZE + 0.20, 0.16, 0.44)),
			base_at + normal * 0.20 + Vector3.UP * 4.26))
		if has_gable(room.id, side, closed):
			gable_xforms.append(Transform3D(basis, base_at - normal * 0.24 + Vector3.UP * 5.23))
			timber_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(0.18, 1.88, 0.32)),
				base_at + normal * 0.16 + Vector3.UP * 5.20))
			timber_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(2.85, 0.16, 0.32)),
				base_at + normal * 0.16 + Vector3.UP * 4.78))
			var slope_l: Basis = basis * Basis(Vector3.BACK, 0.72) * Basis.from_scale(Vector3(3.32, 0.16, 2.15))
			var slope_r: Basis = basis * Basis(Vector3.BACK, -0.72) * Basis.from_scale(Vector3(3.32, 0.16, 2.15))
			var right_axis: Vector3 = basis.x
			slate_xforms.append(Transform3D(slope_l, base_at - right_axis * 1.18 - normal * 0.38 + Vector3.UP * 5.34))
			slate_xforms.append(Transform3D(slope_r, base_at + right_axis * 1.18 - normal * 0.38 + Vector3.UP * 5.34))
			var barge_l: Basis = basis * Basis(Vector3.BACK, 0.72) * Basis.from_scale(Vector3(3.38, 0.18, 0.14))
			var barge_r: Basis = basis * Basis(Vector3.BACK, -0.72) * Basis.from_scale(Vector3(3.38, 0.18, 0.14))
			timber_xforms.append(Transform3D(barge_l, base_at - right_axis * 1.18 + normal * 0.64 + Vector3.UP * 5.30))
			timber_xforms.append(Transform3D(barge_r, base_at + right_axis * 1.18 + normal * 0.64 + Vector3.UP * 5.30))
		if not chimney_placed:
			var rng_c := RandomNumberGenerator.new()
			rng_c.seed = ("%s|chimney" % room.id).hash()
			if rng_c.randf() < 0.65:
				chimney_placed = true
				var ch_side: float = -4.8 if rng_c.randf() < 0.5 else 4.8
				var ch_base: Vector3 = base_at - normal * 1.15 + tangent * ch_side
				stone_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(0.95, 2.55, 0.95)),
					ch_base + Vector3.UP * 5.80))
				stone_xforms.append(Transform3D(basis * Basis.from_scale(Vector3(1.16, 0.20, 1.16)),
					ch_base + Vector3.UP * 7.12))
	if plaster_xforms.is_empty():
		return
	var unit_box: BoxMesh = ShapeLibrary.make_box(Vector3.ONE)
	var stone_mat: ShaderMaterial = Palette.shade(MaterialLibrary.standard(PLINTH_COLOR, 0.86), room.kit_tint.lerp(Color.WHITE, 0.45), 0.35, 0.0, Palette.DETAIL_MASONRY)
	var plaster_mat: ShaderMaterial = Palette.shade(MaterialLibrary.standard(PLASTER_COLOR, 0.90), room.kit_tint.lerp(Color.WHITE, 0.65), 0.55, 0.0, Palette.DETAIL_PLASTER)
	var timber_mat: ShaderMaterial = Palette.shade(MaterialLibrary.standard(TIMBER_COLOR, 0.78), Color.WHITE, 0.85, 0.0, Palette.DETAIL_TIMBER)
	var slate_mat: ShaderMaterial = Palette.shade(MaterialLibrary.standard(SLATE_COLOR, 0.62), room.kit_tint.lerp(Color.WHITE, 0.55), 0.50, 0.0, Palette.DETAIL_SLATE)
	add_batch(room, "TownFacadeStone", unit_box, stone_xforms, stone_mat)
	add_batch(room, "TownFacadePlaster", unit_box, plaster_xforms, plaster_mat)
	add_batch(room, "TownFacadeGables", _make_gable_prism(), gable_xforms, plaster_mat)
	add_batch(room, "TownFacadeTimber", unit_box, timber_xforms, timber_mat)
	add_batch(room, "TownFacadeSlate", unit_box, slate_xforms, slate_mat)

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
