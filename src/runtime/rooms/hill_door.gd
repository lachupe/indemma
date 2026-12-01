class_name HillDoor
extends RefCounted
# A way into a hill (P1.7 openings, §2b0; the user, 2026-11-05: where the entrance is IN a hill high enough, a hill-type
# entrance, not an extra cave or house in front): a hand's `model` of a space that is an earthen doorway (its imported
# entry says `"earthen": true`, data/props/imported_pieces.json) stands as the place's shell (LocalSpaceRoot.build_shell())
# in the face of a turf mound, the barrow's (PortalIcon.barrow_shape(), mound_mesh()), so that it sits IN the hill and
# never as a free block on the flat. Outside the Shire only by hand: a hobbit-hole is SmialModel's.

## Whether the model file at `path` is an earthen doorway: the imported piece whose file it is says so.
static func earthen(path: String) -> bool:
	for entry: Variant in NatureKit.imported_pieces().values():
		if entry is Dictionary and str((entry as Dictionary).get("path", "")) == path:
			return bool((entry as Dictionary).get("earthen", false))
	return false

## The Meshy grassy bank the doorway is set into (Hill_Bank_Grassy_Body, 2026-11-07: 9.5 wide, 4 tall at the back, a flat
## earth face on its front), BANK_HIGH times the doorway's height and no wider than the place; missing, the barrow's mound
## stands in, in the ground colour (the user of round 3: it read as a small low mound).
const BANK: String = "next_hill_bank_grassy_body"
const BANK_HIGH: float = 1.5
## How far into the bank's face the doorway's middle stands, as a share of the doorway's depth: its frame in the earth.
const BANK_INTO: float = 0.5
## The dark in the doorway's passage: as wide and high as these shares of the doorway model, this far behind its middle.
const DOOR_SHARE := Vector2(0.5, 0.75)
const DARK_IN: float = 0.3
## How far the bank's foot goes under the doorway's floor, its skirt in the land.
const BANK_SINK: float = 0.4

## Measures the shell `made` stood from `path` (its extent, the model's alone), and where the model is an earthen
## doorway puts the bank behind it (BANK), the doorway's middle in its face and a dark in its passage, or, the bank
## missing, the turf mound (the barrow's) in the ground colour of the room `outside` the place is entered from (as the
## shell's ground plate), its skirt sunk under the land round it.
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
		# Turned as a model is (its front, +Z, to the room), its front face at the doorway's middle.
		var front := Vector3(bounds.get_center().x, bounds.position.y, bounds.end.z)
		made.add_piece(bank, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * fit),
			Vector3(middle.x, made.extent.position.y - BANK_SINK, made.extent.position.z + made.extent.size.z * BANK_INTO))
			* Transform3D(Basis(), -front), made.model_material(bank.surface_get_material(0)), "Mound")
		# The doorway's passage goes through the model: a dark just behind its middle, as a cave mouth's (1048 showed the sky
		# through it, round 17). The bank stands alone: the barrow's mound drawn behind it, raised and broadened, ran over the
		# room (round 18) or lay as a flat pale disc (round 19); a rounder hill needs its own model.
		var opening := Vector2(made.extent.size.x * DOOR_SHARE.x, made.extent.size.y * DOOR_SHARE.y)
		var doorway: BoxMesh = ShapeLibrary.make_box(Vector3(opening.x, opening.y, 0.2))
		made.add_piece(doorway, Transform3D(Basis(), Vector3(middle.x, made.extent.position.y + opening.y * 0.5, middle.z + DARK_IN)),
			OpeningDark.volume(doorway, Vector3.BACK), "Mouth")
		return
	var shape: Dictionary = PortalIcon.barrow_shape(across, deep)
	var ground: Color = GroundEdges.ground_colour(catalogue, overlay, outside)
	var material: ShaderMaterial = Palette.shade(null, ground, saturation, 0.0, Palette.DETAIL_NONE)
	var mound: MeshInstance3D = made.add_piece(PortalIcon.mound_mesh(shape),
		Transform3D(Basis(), Vector3(middle.x, 0.0, middle.z - float(shape["face"]))), material, "Mound")
	mound.set_meta("faded_material", Palette.faded(material))
