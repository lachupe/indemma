class_name HillDoor
extends RefCounted
const LapSpy_hill_door = preload("res://tools/lap_spy.gd")

static func earthen(path: String) -> bool:
	LapSpy_hill_door.lap("hill_door:5")
	var paths: Dictionary = ImportedPieces.column("path")
	LapSpy_hill_door.lap("hill_door:6")
	for piece: String in paths:
		LapSpy_hill_door.lap("hill_door:7")
		if str(paths[piece]) == path:
			LapSpy_hill_door.lap("hill_door:8")
			return bool(ImportedPieces.value(piece, "earthen", false))
	LapSpy_hill_door.lap("hill_door:9")
	return false

const BANK: String = "next_hill_bank_grassy_body"
const BANK_HIGH: float = 1.5
const BANK_INTO: float = 0.5
const DOOR_SHARE := Vector2(0.5, 0.75)
const DARK_IN: float = 0.3
const BANK_SINK: float = 0.4

static func bank_shell(made: PortalIcon, path: String, across: float, deep: float, catalogue: MapCatalogue, outside: String, saturation: float) -> void:
	LapSpy_hill_door.lap("hill_door:19")
	made.refresh_extent()
	LapSpy_hill_door.lap("hill_door:20")
	if not earthen(path) or not catalogue.room_table.has(outside):
		LapSpy_hill_door.lap("hill_door:21")
		return
	LapSpy_hill_door.lap("hill_door:22")
	var middle: Vector3 = made.extent.get_center()
	LapSpy_hill_door.lap("hill_door:23")
	var bank: Mesh = NatureMeshes.mesh(BANK)
	LapSpy_hill_door.lap("hill_door:24")
	if bank != null:
		LapSpy_hill_door.lap("hill_door:25")
		var bounds: AABB = bank.get_aabb()
		LapSpy_hill_door.lap("hill_door:26")
		var fit: float = minf(across / maxf(bounds.size.x, 0.01), made.extent.size.y * BANK_HIGH / maxf(bounds.size.y, 0.01))
		LapSpy_hill_door.lap("hill_door:27")
		var front := Vector3(bounds.get_center().x, bounds.position.y, bounds.end.z)
		LapSpy_hill_door.lap("hill_door:28")
		made.add_piece(bank, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * fit),
			Vector3(middle.x, made.extent.position.y - BANK_SINK, made.extent.position.z + made.extent.size.z * BANK_INTO))
			* Transform3D(Basis(), -front), made.model_material(bank.surface_get_material(0)), "Mound")
		LapSpy_hill_door.lap("hill_door:31")
		var opening := Vector2(made.extent.size.x * DOOR_SHARE.x, made.extent.size.y * DOOR_SHARE.y)
		LapSpy_hill_door.lap("hill_door:32")
		var doorway: BoxMesh = ShapeLibrary.make_box(Vector3(opening.x, opening.y, 0.2))
		LapSpy_hill_door.lap("hill_door:33")
		made.add_piece(doorway, Transform3D(Basis(), Vector3(middle.x, made.extent.position.y + opening.y * 0.5, middle.z + DARK_IN)),
			OpeningDark.volume(doorway, Vector3.BACK), "Mouth")
		LapSpy_hill_door.lap("hill_door:35")
		return
	LapSpy_hill_door.lap("hill_door:36")
	var shape: Dictionary = PortalIcon.barrow_shape(across, deep)
	LapSpy_hill_door.lap("hill_door:37")
	var ground: Color = catalogue.layout.ground.ground_colour(outside)
	LapSpy_hill_door.lap("hill_door:38")
	var material: ShaderMaterial = Palette.shade(null, ground, saturation, 0.0, Palette.DETAIL_NONE)
	LapSpy_hill_door.lap("hill_door:39")
	var mound: MeshInstance3D = made.add_piece(PortalIcon.mound_mesh(shape),
		Transform3D(Basis(), Vector3(middle.x, 0.0, middle.z - float(shape["face"]))), material, "Mound")
	LapSpy_hill_door.lap("hill_door:41")
	mound.set_meta("faded_material", MaterialLibrary.faded_model(material, Palette.FADE_OPACITY))
