class_name HillDoor
extends RefCounted

static func earthen(path: String) -> bool:
	for entry: Variant in NatureKit.imported_pieces().values():
		if entry is Dictionary and str((entry as Dictionary).get("path", "")) == path:
			return bool((entry as Dictionary).get("earthen", false))
	return false

const BANK: String = "next_hill_bank_grassy_body"
const BANK_HIGH: float = 1.5
const BANK_INTO: float = 0.5
const DOOR_SHARE := Vector2(0.5, 0.75)
const DARK_IN: float = 0.3
const BANK_SINK: float = 0.4

static func bank_shell(made: PortalIcon, path: String, across: float, deep: float, catalogue: MapCatalogue, overlay: MapOverlay,
		outside: String, saturation: float) -> void:
	made.refresh_extent()
	if not earthen(path) or not catalogue.rooms.has(outside):
		return
	var middle: Vector3 = made.extent.get_center()
	var bank: Mesh = NatureKit.mesh(BANK)
	if bank != null:
		var bounds: AABB = bank.get_aabb()
		var fit: float = minf(across / maxf(bounds.size.x, 0.01), made.extent.size.y * BANK_HIGH / maxf(bounds.size.y, 0.01))
		var front := Vector3(bounds.get_center().x, bounds.position.y, bounds.end.z)
		made.add_piece(bank, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * fit),
			Vector3(middle.x, made.extent.position.y - BANK_SINK, made.extent.position.z + made.extent.size.z * BANK_INTO))
			* Transform3D(Basis(), -front), made.model_material(bank.surface_get_material(0)), "Mound")
		var opening := Vector2(made.extent.size.x * DOOR_SHARE.x, made.extent.size.y * DOOR_SHARE.y)
		var doorway: BoxMesh = ShapeLibrary.make_box(Vector3(opening.x, opening.y, 0.2))
		made.add_piece(doorway, Transform3D(Basis(), Vector3(middle.x, made.extent.position.y + opening.y * 0.5, middle.z + DARK_IN)),
			OpeningDark.volume(doorway, Vector3.BACK), "Mouth")
		return
	var shape: Dictionary = PortalIcon.barrow_shape(across, deep)
	var ground: Color = catalogue.layout.ground.ground_colour(outside)
	var material: ShaderMaterial = Palette.shade(null, ground, saturation, 0.0, Palette.DETAIL_NONE)
	var mound: MeshInstance3D = made.add_piece(PortalIcon.mound_mesh(shape),
		Transform3D(Basis(), Vector3(middle.x, 0.0, middle.z - float(shape["face"]))), material, "Mound")
	mound.set_meta("faded_material", Palette.faded(material))
