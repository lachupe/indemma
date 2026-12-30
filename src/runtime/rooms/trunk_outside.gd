class_name TrunkOutside

const NODE: String = "TrunkOutside"
const FIELD: String = "trunk_outside"
const SINK: float = 0.3

static func of(catalogue: MapCatalogue, id: String) -> Dictionary:
	return BakedRooms.record(catalogue, id, FIELD) if catalogue != null and not id.is_empty() else {}

static func drawer_of(catalogue: MapCatalogue, id: String) -> String:
	return str(of(catalogue, id).get("drawer", ""))

static func placed(box: AABB, record: Dictionary, ground: float) -> Transform3D:
	var at: Array = record.get("at", [0.0, 0.0, 0.0])
	var size: Array = record.get("size", [box.size.x, box.size.y, box.size.z])
	var stretch := Vector3(float(size[0]) / maxf(box.size.x, 0.001), float(size[1]) / maxf(box.size.y, 0.001), float(size[2]) / maxf(box.size.z, 0.001))
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var foot := Vector3(float(at[0]), ground + float(at[1]) - SINK, float(at[2]))
	return Transform3D(Basis(Vector3.UP, float(record.get("yaw", 0.0))) * Basis.from_scale(stretch), foot) * Transform3D(Basis.IDENTITY, -base)

static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var record: Dictionary = of(catalogue, view.id)
	if record.is_empty() or str(record.get("drawer", "")) != view.id:
		return
	var piece: String = str(record.get("piece", ""))
	var mesh: Mesh = NatureMeshes.mesh(piece) if not piece.is_empty() else null
	if mesh == null:
		push_warning("TrunkOutside: the trunk model %s of room %s is not loaded" % [piece, view.id])
		return
	var at: Array = record.get("at", [0.0, 0.0, 0.0])
	var ground: float = float(Placement.view_ground(view).call(Vector3(float(at[0]), 0.0, float(at[2]))))
	var model := MeshInstance3D.new()
	model.name = NODE
	model.mesh = mesh
	model.transform = placed(mesh.get_aabb(), record, ground)
	for surface: int in range(mesh.get_surface_count()):
		var source := mesh.surface_get_material(surface) as StandardMaterial3D
		model.set_surface_override_material(surface, Palette.loose(Palette.shade(source, PlantColours.lean(source, view.kit_tint, RegionTint.of(view.region)), view.kit_saturation)))
	model.set_meta("decorative", true)
	view.add_child(model)

static func show_up(view: MapRoomView, inside: bool) -> void:
	var model := view.get_node_or_null(NODE) as Node3D if view != null else null
	if model != null:
		model.visible = not inside
