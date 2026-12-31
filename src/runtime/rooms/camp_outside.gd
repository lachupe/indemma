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
		house(icon, TypedRead.text(spec, "design"), Vector2(TypedRead.num_of(at[0]), TypedRead.num_of(at[1])), TypedRead.num(spec, "turn"), TypedRead.num(spec, "scale"), MiniatureMeshes.UNSEEN)
	for mesh: Mesh in outside_meshes(str(record.get("id", "")), row):
		var source: Material = mesh.surface_get_material(0)
		var view: MeshInstance3D = icon.add_piece(mesh, Transform3D.IDENTITY, icon.model_material(source), "Camp")
		view.set_meta("faded_material", MaterialLibrary.faded_model(source, PortalIcon.FADE_OPACITY))
	return not icon.pieces.is_empty()

static func quiet_house(icon: PortalIcon, across: float, deep: float) -> bool:
	return house(icon, QUIET_HOUSE, Vector2.ZERO, 180.0, minf(across / QUIET_HOUSE_PLOT.x, deep / QUIET_HOUSE_PLOT.y))

static func house(icon: PortalIcon, design: String, at: Vector2, turn: float, grown: float, unseen: float = 0.0) -> bool:
	var plan: Dictionary = JsonFile.fixed(HouseKitCrown.PLAIN_FOLDER + design + ".json")
	if plan.is_empty():
		push_warning("CampOutside: the house design %s does not load" % design)
		return false
	var body := HouseKitCrown.Pour.new()
	body.unseen = unseen / grown
	var panes := HouseKitCrown.Panes.new(str(icon.space), true)
	HouseKitCrown.append_plan(plan, Vector3.ZERO, body, HouseKitCrown.Pour.new(), panes)
	var seat := Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis.from_scale(Vector3.ONE * grown), Vector3(at.x, 0.0, at.y))
	var poured: bool = not body.waits.is_empty()
	for kind: String in body.kinds:
		var mesh: ArrayMesh = body.mesh_of(kind)
		if mesh.get_surface_count() > 0:
			poured = true
			DrawReach.cast(icon.add_piece(mesh, seat, body.material_of(kind), "Camp"))
	icon.add_glass(panes, seat)
	if not body.waits.is_empty():
		HouseKitCrown.await_parts(icon, body.waits)
	return poured

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	var rows: Dictionary = TypedRead.dict_of(JsonFile.fixed(PATH))
	for id: String in rows:
		for mesh: Mesh in outside_meshes(id, TypedRead.dict(rows, id)):
			var view := MeshInstance3D.new()
			view.mesh = mesh
			view.material_override = MaterialLibrary.faded_model(mesh.surface_get_material(0), PortalIcon.FADE_OPACITY)
			drawn.append({"piece": view})
	return drawn

static func parts_of(piece: String) -> Array[Array]:
	var found: Array[Array] = []
	var body: Mesh = NatureMeshes.mesh(piece)
	if body == null:
		return found
	add_meshes(body, Transform3D.IDENTITY, found)
	var leaves: Dictionary = GemLeaves.parts(piece)
	for named: String in leaves:
		var hung: Dictionary = TypedRead.dict(leaves, named)
		var shut: Mesh = hung.get("mesh")
		var lies: Transform3D = hung.get("at", Transform3D.IDENTITY)
		var from: int = found.size()
		add_meshes(shut, lies, found)
		for at: int in range(from, found.size()):
			found[at][3] = named
	return found

static func seated(spec: Dictionary) -> Array[MiniatureMeshes.Part]:
	var piece: String = TypedRead.text(spec, "piece")
	var found: Array[Array] = parts_of(piece)
	var parts: Array[MiniatureMeshes.Part] = []
	if found.is_empty():
		push_warning("CampOutside: the piece %s does not load" % piece)
		return parts
	var bounds := AABB()
	for each: Array in found:
		var shape: Mesh = each[0]
		var placed: Transform3D = each[1]
		var box: AABB = placed * shape.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0 or bounds.size.z <= 0.0:
		return parts
	var at: Array = TypedRead.arr(spec, "at")
	var size: Array = TypedRead.arr(spec, "size")
	var stretch := Vector3(TypedRead.num_of(size[0]), TypedRead.num_of(size[1]), TypedRead.num_of(size[2])) / bounds.size
	var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var seat := Transform3D(Basis(Vector3.UP, deg_to_rad(TypedRead.num(spec, "turn"))), Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1]))) \
		* Transform3D(Basis.from_scale(stretch), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -foot)
	for each: Array in found:
		var part := MiniatureMeshes.Part.new(piece, str(each[3]) if each[3] != "" else MiniatureMeshes.BODY, each)
		part.placed = seat * part.placed
		part.shrink = maxf(stretch.x, maxf(stretch.y, stretch.z))
		parts.append(part)
	return parts

static func outside_meshes(id: String, row: Dictionary) -> Array:
	return MiniatureMeshes.of(id, func() -> Array[MiniatureMeshes.Part]:
		var parts: Array[MiniatureMeshes.Part] = []
		for entry: Variant in TypedRead.arr(row, "pieces"):
			parts.append_array(seated(TypedRead.dict_of(entry)))
		return parts)

static func add_meshes(mesh: Mesh, at: Transform3D, found: Array[Array]) -> void:
	var holder := MeshInstance3D.new()
	holder.mesh = mesh
	PortalIcon.model_meshes(holder, at, found)
	holder.free()
