class_name CampOutside

const PATH: String = "res://data/render/camp_outsides.json"
const QUIET_HOUSE: String = "farmhouse-stone-kept-0.0.front"
const QUIET_HOUSE_PLOT := Vector2(16.4, 12.0)

static func stand(icon: PortalIcon, record: Dictionary) -> bool:
	var row: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), str(record.get("id", "")))
	if row.is_empty() or str(record.get("icon", "")) != TypedRead.text(row, "icon"):
		return false
	for entry: Variant in TypedRead.arr(row, "houses"):
		var spec: Dictionary = TypedRead.dict_of(entry)
		var at: Array = TypedRead.arr(spec, "at")
		house(icon, TypedRead.text(spec, "design"), Vector2(TypedRead.num_of(at[0]), TypedRead.num_of(at[1])), TypedRead.num(spec, "turn"), TypedRead.num(spec, "scale"))
	for entry: Variant in TypedRead.arr(row, "pieces"):
		place(icon, TypedRead.dict_of(entry))
	return not icon.pieces.is_empty()

static func quiet_house(icon: PortalIcon, across: float, deep: float) -> bool:
	return house(icon, QUIET_HOUSE, Vector2.ZERO, 180.0, minf(across / QUIET_HOUSE_PLOT.x, deep / QUIET_HOUSE_PLOT.y))

static func house(icon: PortalIcon, design: String, at: Vector2, turn: float, grown: float) -> bool:
	var plan: Dictionary = JsonFile.fixed(HouseKitCrown.PLAIN_FOLDER + design + ".json")
	if plan.is_empty():
		push_warning("CampOutside: the house design %s does not load" % design)
		return false
	var body := HouseKitCrown.Pour.new()
	var panes := HouseKitCrown.Panes.new(str(icon.space), true)
	HouseKitCrown.append_plan(plan, Vector3.ZERO, body, HouseKitCrown.Pour.new(), panes)
	var seat := Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis.from_scale(Vector3.ONE * grown), Vector3(at.x, 0.0, at.y))
	for kind: String in body.kinds:
		var mesh: ArrayMesh = body.mesh_of(kind)
		if mesh.get_surface_count() > 0:
			DrawReach.cast(icon.add_piece(mesh, seat, body.material_of(kind), "Camp"))
	if not panes.poses.is_empty():
		var glass: MultiMeshInstance3D = panes.node()
		glass.transform = seat
		icon.add_child(glass)
	if not body.waits.is_empty():
		HouseKitCrown.await_parts(icon, body.waits)
	return true

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	var named: Dictionary[String, bool] = {}
	for row: Variant in TypedRead.dict_of(JsonFile.fixed(PATH)).values():
		for entry: Variant in TypedRead.arr(TypedRead.dict_of(row), "pieces"):
			named[TypedRead.text(TypedRead.dict_of(entry), "piece")] = true
	for piece: String in named:
		for each: Array in parts_of(piece):
			var shape: Mesh = each[0]
			var source: Material = each[2]
			var view := MeshInstance3D.new()
			view.mesh = shape
			view.material_override = MaterialLibrary.faded_model(source, PortalIcon.FADE_OPACITY)
			drawn.append({"piece": view})
	return drawn

static func parts_of(piece: String) -> Array[Array]:
	var found: Array[Array] = []
	var body: Mesh = NatureMeshes.mesh(piece)
	if body == null:
		return found
	add_meshes(body, Transform3D.IDENTITY, found)
	for leaf: Variant in GemLeaves.parts(piece).values():
		var hung: Dictionary = TypedRead.dict_of(leaf)
		var shut: Mesh = hung.get("mesh")
		var lies: Transform3D = hung.get("at", Transform3D.IDENTITY)
		add_meshes(shut, lies, found)
	return found

static func place(icon: PortalIcon, spec: Dictionary) -> void:
	var piece: String = TypedRead.text(spec, "piece")
	var found: Array[Array] = parts_of(piece)
	if found.is_empty():
		push_warning("CampOutside: the piece %s does not load" % piece)
		return
	var bounds := AABB()
	for each: Array in found:
		var shape: Mesh = each[0]
		var placed: Transform3D = each[1]
		var box: AABB = placed * shape.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0 or bounds.size.z <= 0.0:
		return
	var at: Array = TypedRead.arr(spec, "at")
	var size: Array = TypedRead.arr(spec, "size")
	var stretch := Vector3(TypedRead.num_of(size[0]), TypedRead.num_of(size[1]), TypedRead.num_of(size[2])) / bounds.size
	var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var seat := Transform3D(Basis(Vector3.UP, deg_to_rad(TypedRead.num(spec, "turn"))), Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1]))) \
		* Transform3D(Basis.from_scale(stretch), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -foot)
	for each: Array in found:
		var shape: Mesh = each[0]
		var placed: Transform3D = each[1]
		var source: Material = each[2]
		var view: MeshInstance3D = icon.add_piece(shape, seat * placed, icon.model_material(source), "Camp")
		view.set_meta("faded_material", MaterialLibrary.faded_model(source, PortalIcon.FADE_OPACITY))

static func add_meshes(mesh: Mesh, at: Transform3D, found: Array[Array]) -> void:
	var holder := MeshInstance3D.new()
	holder.mesh = mesh
	PortalIcon.model_meshes(holder, at, found)
	holder.free()
