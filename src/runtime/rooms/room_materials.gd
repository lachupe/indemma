class_name RoomMaterials
extends RefCounted

const SWAPPED: Array[String] = ["wall", "wall_half", "wall_detail", "gate"]
const SHADES: Array[Color] = [Color(0.955, 0.95, 0.93), Color.WHITE, Color(1.04, 1.035, 1.01)]

static func dress(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var look: Dictionary = view.shell_facts.floor if view.shell_facts != null else MaterialFacts.floor_look(catalogue, overlay, view.id)
	if not dress_floor(view, str(look[MaterialFacts.FLOOR])):
		dress_street(view, str(look[MaterialFacts.STREET]))
	elif look[MaterialFacts.FLOOR] == "rock" and TypedRead.flag(look, FloorLook.SMOOTH_ROCK):
		RoomAttach.set_floor_fact(view, FloorLook.SMOOTH_ROCK, true)
	dress_culture_floor(view, str(look[MaterialFacts.CULTURE]), str(look[MaterialFacts.VARIANT]), look[MaterialFacts.CLOSED] as Vector4)
	dress_floor_walls(view, look[MaterialFacts.CLOSED] as Vector4)

static func dress_floor(view: MapRoomView, floor: String) -> bool:
	if floor.is_empty() or not view.floor_laid:
		return false
	var kind: int = FloorLook.kind_of_floor(floor)
	var held: int = int(view.floor_inputs.get("terrain_type", 0))
	var drawn: int = RoomFloors.drawn_kind(held, floor)
	if drawn != held:
		RoomAttach.set_floor_fact(view, "terrain_type", drawn)
	RoomAttach.set_floor_fact(view, "floor_kind", kind)
	view.set_meta("floor_kind", kind)
	return true

static func dress_culture_floor(view: MapRoomView, culture: String, variant: String, closed: Vector4) -> bool:
	var look: int = CultureFloors.look_of(culture, variant)
	if look == 0 or not GraphicsSettings.culture_floors() or not view.floor_laid:
		return false
	if int(view.floor_inputs.get("terrain_type", 0)) != GroundKinds.TYPES["CITY"]:
		return false
	var kind: Variant = view.floor_inputs.get("floor_kind")
	if kind != null and int(kind) != 0:
		return false
	var picture: Texture2D = CultureFloors.picture_of(culture, variant)
	if picture != null:
		RoomAttach.set_floor_fact(view, "culture_floor_picture", picture)
		var scale: Vector2 = CultureFloors.picture_scale(culture, variant)
		RoomAttach.set_floor_fact(view, "culture_floor_tile", scale.x)
		RoomAttach.set_floor_fact(view, "culture_floor_level", scale.y)
	RoomAttach.set_floor_fact(view, "culture_floor", look)
	RoomAttach.set_floor_fact(view, "floor_walls", closed)
	view.set_meta("culture_floor", look)
	return true

static func dress_floor_walls(view: MapRoomView, closed: Vector4) -> void:
	if not view.floor_laid or int(view.floor_inputs.get("terrain_type", 0)) != GroundKinds.TYPES["CITY"]:
		return
	RoomAttach.set_floor_fact(view, "wall_grime_sides", closed)
	RoomAttach.set_floor_fact(view, "wall_grime", closed != Vector4.ZERO and not bool(view.floor_inputs.get("weathered", false)))

static func dress_street(view: MapRoomView, floor: String) -> int:
	var kind: int = FloorLook.kind_of_floor(floor)
	if kind == 0 or view.sky != BakedRooms.OPEN or view.terrain != "CITY":
		return 0
	if not view.floor_laid or int(view.floor_inputs.get("terrain_type", 0)) != GroundKinds.TYPES["CITY"]:
		return 0
	RoomAttach.set_floor_fact(view, "floor_kind", kind)
	view.set_meta("floor_kind", kind)
	return kind

static func dress_made(view: MapRoomView, side: int, made: Node, across: Dictionary, nobody: bool) -> void:
	if made == null or view.shell_facts == null:
		return
	var own: Dictionary = view.shell_facts.own
	if own.is_empty() and across.is_empty():
		return
	var walls: Array[Node] = made.find_children("*", "MeshInstance3D", true, false)
	if made is MeshInstance3D:
		walls.push_front(made)
	for node: Node in walls:
		var wall := node as MeshInstance3D
		var piece: String = CaveKit.piece_of(wall.mesh)
		if not piece in SWAPPED or wall.name == "Mouth":
			continue
		var materials: Dictionary
		if piece == "gate":
			if not CaveKit.kit_of(wall.mesh).is_empty():
				continue
			materials = own if not str(own.get(MaterialFacts.LOOK, "")).is_empty() or str(across.get(MaterialFacts.LOOK, "")).is_empty() else across
		else:
			var inward: bool = wall.transform.basis.z.dot(view.normals[side]) > 0.0
			materials = own if inward else across
			var behind: Dictionary = across if inward else own
			var bare: bool = false
			if not inward and nobody and own.has(MaterialFacts.WEARS):
				materials = {MaterialFacts.WEARS: WallKits.outside_kit(str(own[MaterialFacts.WEARS])), MaterialFacts.ROOFED: own.get(MaterialFacts.ROOFED, false)}
				bare = WallKits.bare_outside(str(own[MaterialFacts.WEARS]))
			dress_in_kit(wall, piece, WallKits.face_kit(str(materials.get(MaterialFacts.WEARS, "")), bool(behind.get(MaterialFacts.ROOFED, false))), bare)
		dress_piece(view, wall, piece, materials)

static func dress_in_kit(wall: MeshInstance3D, piece: String, kit: String, bare: bool = false) -> void:
	if kit.is_empty() or (CaveKit.kit_of(wall.mesh) == kit and not bare):
		return
	var family: String = CaveKit.family_of(wall.mesh)
	if family != WallKits.base(kit):
		return
	var built: Mesh = CaveKit.mesh(WallKits.PLAIN if bare and piece == "wall_detail" else piece, family, kit,
		"" if bare else WallPieceFacts.vary_key_of(wall))
	if built == null or CaveKit.kit_of(built).is_empty():
		return
	wall.mesh = built
	wall.set_meta("wall_kit", kit)
	RoomGroundFrame.refit_course(wall)

static func dress_piece(view: MapRoomView, wall: MeshInstance3D, piece: String, materials: Dictionary) -> void:
	if materials.is_empty():
		return
	var look: String = str(materials.get(MaterialFacts.LOOK, ""))
	var tint: Color = BakedRooms.tint(view.catalogue_of(), view.id, "culture_tint") if bool(materials.get(MaterialFacts.BY_CULTURE, true)) \
		else materials[MaterialFacts.TINT] as Color
	var in_kit: bool = wall.has_meta("wall_kit")
	var shade: int = 1 + absi(hash(wall.position.snapped(Vector3.ONE * 0.01))) % 3
	var material: ShaderMaterial
	if not look.is_empty():
		var built: Mesh = WallPieces.mesh(piece, look)
		if built == null:
			return
		wall.mesh = built
		WallPieceFacts.set_kind(wall, piece)
		RoomGroundFrame.refit_course(wall)
		material = view.shaded_material(built, shade) if WallPieces.is_model(built) \
			else WallPieces.material(look, view.kit_tint * SHADES[shade - 1], view.kit_saturation)
	elif tint != Color.WHITE or in_kit:
		material = view.shaded_material(wall.mesh, shade, tint)
	else:
		return
	wall.material_override = material
	wall.set_meta("opaque_material", material)
	WallPieceFacts.set_look(wall, look if not look.is_empty() else "kit" if in_kit and tint == Color.WHITE else "tint")
