class_name RoomMaterials
extends RefCounted
## A room's walls and floor drawn in what the readings say they are made of (TODO Y.21, step 2; the layer
## OverlaySchema.READINGS_MATERIALS_LAYER, its rules MaterialRule), once the room is built (MapWindow.make_room()):
##
##   - each face of the kit's wall pieces round the room (MapRoomView.build_cave_boundary()) is drawn as the room it
##     looks into is made: the face towards this room in this room's walls, the face towards the room across in that
##     room's. Both rooms sharing a side build the same back-to-back pair and the window shows one copy
##     (MapWindow.update_owners()), so both copies must agree, and a wooden hut beside a stone street shows boards inside
##     and stone outside, whichever copy is shown. Timber, rough stone and earth swap the kit's piece for the same piece
##     of their own (WallPieces), every other kind keeps the kit's piece in its tint (MaterialRule.wall_tint());
##   - a room whose words state a floor takes it on any terrain (RoomFloors: the bake's record, bake/rooms/room_floors.py; terrain.gdshader's
##     `floor_kind`): planks, earth, rushes (earth tinted straw), cobbles, tiles, marble, rock, sand or gravel. The cave shell's rooms
##     keep the shell's rock.
##
##   - and each face is built of the wall kit of the room it looks into (WallKitRule, TODO FEAT.3: the elven and the
##     dwarven pieces), where that room wears one: the kit's piece for the family's, in the kit's own colours. A face of
##     a kit that yields beside a roof (the carved elven wall, WallKits.face_kit()) is the plain house wall where the
##     room behind the wall is roofed. The doorway, which belongs to both rooms, is built in the side's kit from the
##     start (side_kit(), MapRoomView.build_cave_boundary()) and left as built here.
##
## A room the layer does not name, beside rooms it does not name, is left exactly as built. Nothing here is darker than
## the kit's own (MaterialRule's tints are at least white).

## Where a room view's floor material is (RoomFloor.lay(), GroundCover.floor_material()).
const FLOOR_NODE: String = "Ground/TerrainSurface"
## The kit's pieces a wall is built of that a look swaps (WallPieces.PIECES); a cave's mouth and the rock spurs stay.
const SWAPPED: Array[String] = ["wall", "wall_half", "wall_detail", "gate"]
## The three middle shades of MapRoomView.SHADES, the worked stone's: a piece of a look a shade lighter or darker than the
## next, from a few shared materials.
const SHADES: Array[Color] = [Color(0.955, 0.95, 0.93), Color.WHITE, Color(1.04, 1.035, 1.01)]

static func dress(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var look: Dictionary = view.shell_facts.floor if view.shell_facts != null else floor_look(catalogue, overlay, view.id)
	if not dress_floor(view, str(look[FLOOR])):
		dress_street(view, str(look[STREET]))
	dress_culture_floor(view, str(look[CULTURE]), str(look[VARIANT]), look[CLOSED] as Vector4)
	dress_floor_walls(view, look[CLOSED] as Vector4)

static func own_wear(catalogue: MapCatalogue, overlay: MapOverlay, id: String, wall_kit: String, roofed: bool) -> Dictionary:
	var own: Dictionary = with_look(catalogue, id, {}) if overlay.resolve(catalogue, id).get("materials") is Dictionary else {}
	if not wall_kit.is_empty() or roofed:
		own[WEARS] = wall_kit
		own[ROOFED] = roofed
	return own

const FLOOR: String = "floor"
const STREET: String = "street"
const CULTURE: String = "culture"
const VARIANT: String = "variant"
const CLOSED: String = "closed"

static func floor_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var said: Variant = patch.get("materials")
	var bridge: bool = BakedRooms.flag(catalogue, id, "bridge")
	var bed: RoomFloor.Bed = RoomFloor.bridge_bed(catalogue, id)
	var floor: String = floor_on_ground(RoomFloors.of(catalogue, id), bridge, bed)
	return {FLOOR: floor, STREET: str(patch.get("street_floor", "")),
		CULTURE: floor_on_ground(BakedRooms.word(catalogue, id, "culture"), bridge, bed),
		VARIANT: str((said as Dictionary).get("floor_look", "")) if said is Dictionary else "", CLOSED: closed_sides(catalogue, id)}

static func floor_on_ground(floor: String, bridge: bool, bed: RoomFloor.Bed) -> String:
	return "" if bridge and bed == RoomFloor.Bed.DRY else floor

## The room's `materials`, from its own entry, or {}.
static func materials_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if id.is_empty() or not catalogue.rooms.has(id):
		return {}
	var found: Variant = overlay.resolve(catalogue, id).get("materials")
	return with_look(catalogue, id, (found as Dictionary).duplicate()) if found is Dictionary else {}

static func with_look(catalogue: MapCatalogue, id: String, materials: Dictionary) -> Dictionary:
	materials[LOOK] = BakedRooms.word(catalogue, id, "wall_look")
	materials[TINT] = BakedRooms.tint(catalogue, id, "wall_tint")
	materials[BY_CULTURE] = BakedRooms.flag(catalogue, id, "tint_by_culture")
	return materials

## The keys a room's wall kit and its being roofed are carried under beside its `materials` while its walls are
## dressed (dress(), across_materials()).
const WEARS: String = "_wall_kit"
const ROOFED: String = "_roofed"
const LOOK: String = "_look"
const FLOOR_KINDS_PATH: String = "res://data/floor_kinds.json"
const KEEPS_ITS_WATER: Array[int] = [GroundKinds.TYPES["UNDERWATER"], GroundKinds.TYPES["WATER"], GroundKinds.TYPES["SHALLOW"], GroundKinds.TYPES["RAPIDS"]]
const TINT: String = "_tint"
const BY_CULTURE: String = "_by_culture"

## What the rooms across a side are made of and wear: the `materials` of the first of `rooms` that has any, with the
## wall kit of the first that wears one (WEARS) and whether any is roofed (ROOFED), where one does or is; {} where
## none says anything.
static func wearing_of(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> Dictionary:
	var found: Dictionary = {}
	var kit: String = ""
	var roofed: bool = false
	for room: Variant in rooms:
		var id: String = str(room)
		if id.is_empty() or not catalogue.rooms.has(id):
			continue
		var patch: Dictionary = overlay.resolve(catalogue, id)
		if found.is_empty() and patch.get("materials") is Dictionary:
			found = with_look(catalogue, id, {})
		var wears: Dictionary = BakedRooms.kit(catalogue, id)
		var covered: bool = bool(wears["roofed"])
		if kit.is_empty():
			kit = str(wears["kit"])
		roofed = roofed or covered
	if not kit.is_empty() or roofed:
		found[WEARS] = kit
		found[ROOFED] = roofed
	return found


static func dress_floor(view: MapRoomView, floor: String) -> bool:
	if floor.is_empty():
		return false
	var surface: MeshInstance3D = view.get_node_or_null(FLOOR_NODE) as MeshInstance3D
	var material: ShaderMaterial = surface.material_override as ShaderMaterial if surface != null else null
	if material == null:
		return false
	var kind: int = kind_of_floor(floor)
	if not int(material.get_shader_parameter("terrain_type")) in KEEPS_ITS_WATER:
		material.set_shader_parameter("terrain_type", GroundKinds.TYPES["CITY"])
	material.set_shader_parameter("floor_kind", kind)
	view.set_meta("floor_kind", kind)
	return true

static func dress_culture_floor(view: MapRoomView, culture: String, variant: String, closed: Vector4) -> bool:
	var look: int = CultureFloors.look_of(culture, variant)
	if look == 0 or not GraphicsSettings.culture_floors():
		return false
	var surface: MeshInstance3D = view.get_node_or_null(FLOOR_NODE) as MeshInstance3D
	var material: ShaderMaterial = surface.material_override as ShaderMaterial if surface != null else null
	if material == null or int(material.get_shader_parameter("terrain_type")) != GroundKinds.TYPES["CITY"]:
		return false
	var kind: Variant = material.get_shader_parameter("floor_kind")
	if kind != null and int(kind) != 0:
		return false
	var picture: Texture2D = CultureFloors.picture_of(culture, variant)
	if picture != null:
		material.set_shader_parameter("culture_floor_picture", picture)
		var scale: Vector2 = CultureFloors.picture_scale(culture, variant)
		material.set_shader_parameter("culture_floor_tile", scale.x)
		material.set_shader_parameter("culture_floor_level", scale.y)
	material.set_shader_parameter("culture_floor", look)
	material.set_shader_parameter("floor_walls", closed)
	view.set_meta("culture_floor", look)
	return true

static func dress_floor_walls(view: MapRoomView, closed: Vector4) -> void:
	var surface: MeshInstance3D = view.get_node_or_null(FLOOR_NODE) as MeshInstance3D
	var material: ShaderMaterial = surface.material_override as ShaderMaterial if surface != null else null
	if material == null or int(material.get_shader_parameter("terrain_type")) != GroundKinds.TYPES["CITY"]:
		return
	material.set_shader_parameter("wall_grime_sides", closed)

static func closed_sides(catalogue: MapCatalogue, id: String) -> Vector4:
	var exits: Dictionary = catalogue.exits_of(id)
	var sides: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for side: int in range(4):
		sides[side] = 0.0 if exits.has(Grid.SIDES[side]) else 1.0
	return Vector4(sides[0], sides[1], sides[2], sides[3])

## A street under the open sky that is not paved (MaterialRule.street_floor(): packed earth, sand, gravel or cobbles where
## its words name them in a town whose streets are not paved): its floor's kind on the terrain shader, as a roofed
## floor's is set (dress_floor()). Returns the kind set, 0 where none was.
static func dress_street(view: MapRoomView, floor: String) -> int:
	var kind: int = kind_of_floor(floor)
	if kind == 0 or view.sky != BakedRooms.OPEN or view.terrain != "CITY":
		return 0
	var surface: MeshInstance3D = view.get_node_or_null(FLOOR_NODE) as MeshInstance3D
	var material: ShaderMaterial = surface.material_override as ShaderMaterial if surface != null else null
	if material == null or int(material.get_shader_parameter("terrain_type")) != GroundKinds.TYPES["CITY"]:
		return 0
	material.set_shader_parameter("floor_kind", kind)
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
			materials = own if not str(own.get(LOOK, "")).is_empty() or str(across.get(LOOK, "")).is_empty() else across
		else:
			var inward: bool = wall.transform.basis.z.dot(view.normals[side]) > 0.0
			materials = own if inward else across
			var behind: Dictionary = across if inward else own
			var bare: bool = false
			if not inward and nobody and own.has(WEARS):
				materials = {WEARS: WallKits.outside_kit(str(own[WEARS])), ROOFED: own.get(ROOFED, false)}
				bare = WallKits.bare_outside(str(own[WEARS]))
			dress_in_kit(wall, piece, WallKits.face_kit(str(materials.get(WEARS, "")), bool(behind.get(ROOFED, false))), bare)
		dress_piece(view, wall, piece, materials)

## The rooms of the frame in the cell across a long side's piece, among those beside the side (MapLayout.beside()).
static func across_cell_rooms(layout: MapLayout, id: String, cell: Vector3i, beside: Array) -> Array:
	var found: Array = []
	for room: Variant in layout.index_of(layout.frame_of(id)).get(cell, []):
		if room in beside:
			found.append(room)
	return found

## The `materials` of the first of `rooms` that has any, with what it wears (wearing_of()), or {}.
static func across_materials(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> Dictionary:
	return wearing_of(catalogue, overlay, rooms)

## A wall's face built of the wall kit `kit`: the kit's piece for the family's own, where the face is of the kit's base
## family and the kit has the piece (CaveKit.mesh()); as built otherwise. The node keeps its transform: its place, its
## mirroring, its stretch over a drop.
## `bare`: the kit's plain wall whatever the piece's variant would be (an outer face nobody of the kit looks at).
static func dress_in_kit(wall: MeshInstance3D, piece: String, kit: String, bare: bool = false) -> void:
	if kit.is_empty() or (CaveKit.kit_of(wall.mesh) == kit and not bare):
		return
	var family: String = CaveKit.family_of(wall.mesh)
	if family != WallKits.base(kit):
		return
	# One of the kit's several files for the piece where it has them, by the wall's own seed (MapRoomView.vary_wall(),
	# WallKits.variant()): the same from both rooms that build the side.
	var built: Mesh = CaveKit.mesh(WallKits.PLAIN if bare and piece == "wall_detail" else piece, family, kit,
		"" if bare else WallPieceFacts.vary_key_of(wall))
	if built == null or CaveKit.kit_of(built).is_empty():
		return
	wall.mesh = built
	wall.set_meta("wall_kit", kit)
	# A course under a wall's foot takes the kit's plain course, not its whole piece (FIX.104).
	RoomGroundFrame.refit_course(wall)

## One piece of the kit drawn in `materials`: the same piece of its look (WallPieces), or the kit's own in its tint. A
## piece of a room that says nothing is left as built. The material the wall's fading restores is set with it.
static func dress_piece(view: MapRoomView, wall: MeshInstance3D, piece: String, materials: Dictionary) -> void:
	if materials.is_empty():
		return
	var look: String = str(materials.get(LOOK, ""))
	var tint: Color = BakedRooms.tint(view.catalogue_of(), view.id, "culture_tint") if bool(materials.get(BY_CULTURE, true)) \
		else materials[TINT] as Color
	var in_kit: bool = wall.has_meta("wall_kit")
	# One of three shades, by where the piece stands, as MapRoomView.vary_wall() shades worked stone.
	var shade: int = 1 + absi(hash(wall.position.snapped(Vector3.ONE * 0.01))) % 3
	var material: ShaderMaterial
	if not look.is_empty():
		var built: Mesh = WallPieces.mesh(piece, look)
		if built == null:
			return
		wall.mesh = built
		WallPieceFacts.set_kind(wall, piece)
		RoomGroundFrame.refit_course(wall)
		# A model keeps its texture, through the room's palette as a kit's piece (MapRoomView.shaded_material()).
		material = view.shaded_material(built, shade) if WallPieces.is_model(built) \
			else WallPieces.material(look, view.kit_tint * SHADES[shade - 1], view.kit_saturation)
	elif tint != Color.WHITE or in_kit:
		# A wall kit's piece in its own colours (MapRoomView.shaded_material()), its tone still over them.
		material = view.shaded_material(wall.mesh, shade, tint)
	else:
		return
	wall.material_override = material
	wall.set_meta("opaque_material", material)
	WallPieceFacts.set_look(wall, look if not look.is_empty() else "kit" if in_kit and tint == Color.WHITE else "tint")

static func kind_of_floor(floor: String) -> int:
	return TypedRead.int_of(TypedRead.dict(TypedRead.dict_of(JsonFile.cached(FLOOR_KINDS_PATH)), "kinds"), floor)
