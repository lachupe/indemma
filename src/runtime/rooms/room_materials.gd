class_name RoomMaterials
extends RefCounted
const LapSpy_room_materials = preload("res://tools/lap_spy.gd")
## A room's walls and floor drawn in what the readings say they are made of (TODO Y.21, step 2; the layer
## OverlaySchema.READINGS_MATERIALS_LAYER, its rules MaterialRule), once the room is built (MapWindow.make_room()):
##
##   - each face of the kit's wall pieces round the room (MapRoomView.build_cave_boundary()) is drawn as the room it
##     looks into is made: the face towards this room in this room's walls, the face towards the room across in that
##     room's. Both rooms sharing a side build the same back-to-back pair and the window shows one copy
##     (MapWindow.update_owners()), so both copies must agree, and a wooden hut beside a stone street shows boards inside
##     and stone outside, whichever copy is shown. Timber, rough stone and earth swap the kit's piece for the same piece
##     of their own (WallPieces), every other kind keeps the kit's piece in its tint (MaterialRule.wall_tint());
##   - a room whose words state a floor takes it on any terrain (RoomFloors: the bake's record, bake/rooms/room_floors.py; the floor shader's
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

## The kit's pieces a wall is built of that a look swaps (WallPieces.PIECES); a cave's mouth and the rock spurs stay.
const SWAPPED: Array[String] = ["wall", "wall_half", "wall_detail", "gate"]
## The three middle shades of MapRoomView.SHADES, the worked stone's: a piece of a look a shade lighter or darker than the
## next, from a few shared materials.
const SHADES: Array[Color] = [Color(0.955, 0.95, 0.93), Color.WHITE, Color(1.04, 1.035, 1.01)]

static func dress(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_room_materials.lap("room_materials:32")
	var look: Dictionary = view.shell_facts.floor if view.shell_facts != null else floor_look(catalogue, overlay, view.id)
	LapSpy_room_materials.lap("room_materials:33")
	if not dress_floor(view, str(look[FLOOR])):
		LapSpy_room_materials.lap("room_materials:34")
		dress_street(view, str(look[STREET]))
	elif look[FLOOR] == "rock" and TypedRead.flag(look, FloorLook.SMOOTH_ROCK):
		LapSpy_room_materials.lap("room_materials:36")
		RoomAttach.set_floor_fact(view, FloorLook.SMOOTH_ROCK, true)
	LapSpy_room_materials.lap("room_materials:37")
	dress_culture_floor(view, str(look[CULTURE]), str(look[VARIANT]), look[CLOSED] as Vector4)
	LapSpy_room_materials.lap("room_materials:38")
	dress_floor_walls(view, look[CLOSED] as Vector4)

static func own_wear(catalogue: MapCatalogue, overlay: MapOverlay, id: String, wall_kit: String, roofed: bool) -> Dictionary:
	LapSpy_room_materials.lap("room_materials:41")
	var own: Dictionary = with_look(catalogue, id, {}) if overlay.resolve(catalogue, id).get("materials") is Dictionary else {}
	LapSpy_room_materials.lap("room_materials:42")
	if not wall_kit.is_empty() or roofed:
		LapSpy_room_materials.lap("room_materials:43")
		own[WEARS] = wall_kit
		LapSpy_room_materials.lap("room_materials:44")
		own[ROOFED] = roofed
	LapSpy_room_materials.lap("room_materials:45")
	return own

const FLOOR: String = "floor"
const STREET: String = "street"
const CULTURE: String = "culture"
const VARIANT: String = "variant"
const CLOSED: String = "closed"

static func floor_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	LapSpy_room_materials.lap("room_materials:54")
	var patch: Dictionary = overlay.resolve(catalogue, id)
	LapSpy_room_materials.lap("room_materials:55")
	var said: Variant = patch.get("materials")
	LapSpy_room_materials.lap("room_materials:56")
	return {FLOOR: RoomFloors.on_ground(catalogue, id, RoomFloors.of(catalogue, id)), STREET: str(patch.get("street_floor", "")),
		FloorLook.SMOOTH_ROCK: FloorLook.smooth_rock(patch),
		CULTURE: RoomFloors.on_ground(catalogue, id, BakedRooms.word(catalogue, id, "culture")),
		VARIANT: str((said as Dictionary).get("floor_look", "")) if said is Dictionary else "", CLOSED: closed_sides(catalogue, id)}

static func materials_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	LapSpy_room_materials.lap("room_materials:62")
	if id.is_empty() or not catalogue.room_table.has(id):
		LapSpy_room_materials.lap("room_materials:63")
		return {}
	LapSpy_room_materials.lap("room_materials:64")
	var found: Variant = overlay.resolve(catalogue, id).get("materials")
	LapSpy_room_materials.lap("room_materials:65")
	return with_look(catalogue, id, (found as Dictionary).duplicate()) if found is Dictionary else {}

static func with_look(catalogue: MapCatalogue, id: String, materials: Dictionary) -> Dictionary:
	LapSpy_room_materials.lap("room_materials:68")
	materials[LOOK] = BakedRooms.word(catalogue, id, "wall_look")
	LapSpy_room_materials.lap("room_materials:69")
	materials[TINT] = BakedRooms.tint(catalogue, id, "wall_tint")
	LapSpy_room_materials.lap("room_materials:70")
	materials[BY_CULTURE] = BakedRooms.flag(catalogue, id, "tint_by_culture")
	LapSpy_room_materials.lap("room_materials:71")
	return materials

## The keys a room's wall kit and its being roofed are carried under beside its `materials` while its walls are
## dressed (dress(), across_materials()).
const WEARS: String = "_wall_kit"
const ROOFED: String = "_roofed"
const LOOK: String = "_look"
const TINT: String = "_tint"
const BY_CULTURE: String = "_by_culture"

static func wearing_of(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> Dictionary:
	LapSpy_room_materials.lap("room_materials:82")
	var found: Dictionary = {}
	LapSpy_room_materials.lap("room_materials:83")
	var kit: String = ""
	LapSpy_room_materials.lap("room_materials:84")
	var roofed: bool = false
	LapSpy_room_materials.lap("room_materials:85")
	for room: Variant in rooms:
		LapSpy_room_materials.lap("room_materials:86")
		var id: String = str(room)
		LapSpy_room_materials.lap("room_materials:87")
		if id.is_empty() or not catalogue.room_table.has(id):
			LapSpy_room_materials.lap("room_materials:88")
			continue
		LapSpy_room_materials.lap("room_materials:89")
		var patch: Dictionary = overlay.resolve(catalogue, id)
		LapSpy_room_materials.lap("room_materials:90")
		if found.is_empty() and patch.get("materials") is Dictionary:
			LapSpy_room_materials.lap("room_materials:91")
			found = with_look(catalogue, id, {})
		LapSpy_room_materials.lap("room_materials:92")
		var wears: Dictionary = BakedRooms.kit(catalogue, id)
		LapSpy_room_materials.lap("room_materials:93")
		var covered: bool = bool(wears["roofed"])
		LapSpy_room_materials.lap("room_materials:94")
		if kit.is_empty():
			LapSpy_room_materials.lap("room_materials:95")
			kit = str(wears["kit"])
		LapSpy_room_materials.lap("room_materials:96")
		roofed = roofed or covered
	LapSpy_room_materials.lap("room_materials:97")
	if not kit.is_empty() or roofed:
		LapSpy_room_materials.lap("room_materials:98")
		found[WEARS] = kit
		LapSpy_room_materials.lap("room_materials:99")
		found[ROOFED] = roofed
	LapSpy_room_materials.lap("room_materials:100")
	return found


static func dress_floor(view: MapRoomView, floor: String) -> bool:
	LapSpy_room_materials.lap("room_materials:104")
	if floor.is_empty() or not view.floor_laid:
		LapSpy_room_materials.lap("room_materials:105")
		return false
	LapSpy_room_materials.lap("room_materials:106")
	var kind: int = FloorLook.kind_of_floor(floor)
	LapSpy_room_materials.lap("room_materials:107")
	var held: int = int(view.floor_inputs.get("terrain_type", 0))
	LapSpy_room_materials.lap("room_materials:108")
	var drawn: int = RoomFloors.drawn_kind(held, floor)
	LapSpy_room_materials.lap("room_materials:109")
	if drawn != held:
		LapSpy_room_materials.lap("room_materials:110")
		RoomAttach.set_floor_fact(view, "terrain_type", drawn)
	LapSpy_room_materials.lap("room_materials:111")
	RoomAttach.set_floor_fact(view, "floor_kind", kind)
	LapSpy_room_materials.lap("room_materials:112")
	view.set_meta("floor_kind", kind)
	LapSpy_room_materials.lap("room_materials:113")
	return true

static func dress_culture_floor(view: MapRoomView, culture: String, variant: String, closed: Vector4) -> bool:
	LapSpy_room_materials.lap("room_materials:116")
	var look: int = CultureFloors.look_of(culture, variant)
	LapSpy_room_materials.lap("room_materials:117")
	if look == 0 or not GraphicsSettings.culture_floors() or not view.floor_laid:
		LapSpy_room_materials.lap("room_materials:118")
		return false
	LapSpy_room_materials.lap("room_materials:119")
	if int(view.floor_inputs.get("terrain_type", 0)) != GroundKinds.TYPES["CITY"]:
		LapSpy_room_materials.lap("room_materials:120")
		return false
	LapSpy_room_materials.lap("room_materials:121")
	var kind: Variant = view.floor_inputs.get("floor_kind")
	LapSpy_room_materials.lap("room_materials:122")
	if kind != null and int(kind) != 0:
		LapSpy_room_materials.lap("room_materials:123")
		return false
	LapSpy_room_materials.lap("room_materials:124")
	var picture: Texture2D = CultureFloors.picture_of(culture, variant)
	LapSpy_room_materials.lap("room_materials:125")
	if picture != null:
		LapSpy_room_materials.lap("room_materials:126")
		RoomAttach.set_floor_fact(view, "culture_floor_picture", picture)
		LapSpy_room_materials.lap("room_materials:127")
		var scale: Vector2 = CultureFloors.picture_scale(culture, variant)
		LapSpy_room_materials.lap("room_materials:128")
		RoomAttach.set_floor_fact(view, "culture_floor_tile", scale.x)
		LapSpy_room_materials.lap("room_materials:129")
		RoomAttach.set_floor_fact(view, "culture_floor_level", scale.y)
	LapSpy_room_materials.lap("room_materials:130")
	RoomAttach.set_floor_fact(view, "culture_floor", look)
	LapSpy_room_materials.lap("room_materials:131")
	RoomAttach.set_floor_fact(view, "floor_walls", closed)
	LapSpy_room_materials.lap("room_materials:132")
	view.set_meta("culture_floor", look)
	LapSpy_room_materials.lap("room_materials:133")
	return true

static func dress_floor_walls(view: MapRoomView, closed: Vector4) -> void:
	LapSpy_room_materials.lap("room_materials:136")
	if not view.floor_laid or int(view.floor_inputs.get("terrain_type", 0)) != GroundKinds.TYPES["CITY"]:
		LapSpy_room_materials.lap("room_materials:137")
		return
	LapSpy_room_materials.lap("room_materials:138")
	RoomAttach.set_floor_fact(view, "wall_grime_sides", closed)
	LapSpy_room_materials.lap("room_materials:139")
	RoomAttach.set_floor_fact(view, "wall_grime", closed != Vector4.ZERO and not bool(view.floor_inputs.get("weathered", false)))

static func closed_sides(catalogue: MapCatalogue, id: String) -> Vector4:
	LapSpy_room_materials.lap("room_materials:142")
	var exits: Dictionary = catalogue.exits_of(id)
	LapSpy_room_materials.lap("room_materials:143")
	var sides: Array[float] = [0.0, 0.0, 0.0, 0.0]
	LapSpy_room_materials.lap("room_materials:144")
	for side: int in range(4):
		LapSpy_room_materials.lap("room_materials:145")
		sides[side] = 0.0 if exits.has(Grid.SIDES[side]) else 1.0
	LapSpy_room_materials.lap("room_materials:146")
	return Vector4(sides[0], sides[1], sides[2], sides[3])

static func dress_street(view: MapRoomView, floor: String) -> int:
	LapSpy_room_materials.lap("room_materials:149")
	var kind: int = FloorLook.kind_of_floor(floor)
	LapSpy_room_materials.lap("room_materials:150")
	if kind == 0 or view.sky != BakedRooms.OPEN or view.terrain != "CITY":
		LapSpy_room_materials.lap("room_materials:151")
		return 0
	LapSpy_room_materials.lap("room_materials:152")
	if not view.floor_laid or int(view.floor_inputs.get("terrain_type", 0)) != GroundKinds.TYPES["CITY"]:
		LapSpy_room_materials.lap("room_materials:153")
		return 0
	LapSpy_room_materials.lap("room_materials:154")
	RoomAttach.set_floor_fact(view, "floor_kind", kind)
	LapSpy_room_materials.lap("room_materials:155")
	view.set_meta("floor_kind", kind)
	LapSpy_room_materials.lap("room_materials:156")
	return kind

static func dress_made(view: MapRoomView, side: int, made: Node, across: Dictionary, nobody: bool) -> void:
	LapSpy_room_materials.lap("room_materials:159")
	if made == null or view.shell_facts == null:
		LapSpy_room_materials.lap("room_materials:160")
		return
	LapSpy_room_materials.lap("room_materials:161")
	var own: Dictionary = view.shell_facts.own
	LapSpy_room_materials.lap("room_materials:162")
	if own.is_empty() and across.is_empty():
		LapSpy_room_materials.lap("room_materials:163")
		return
	LapSpy_room_materials.lap("room_materials:164")
	var walls: Array[Node] = made.find_children("*", "MeshInstance3D", true, false)
	LapSpy_room_materials.lap("room_materials:165")
	if made is MeshInstance3D:
		LapSpy_room_materials.lap("room_materials:166")
		walls.push_front(made)
	LapSpy_room_materials.lap("room_materials:167")
	for node: Node in walls:
		LapSpy_room_materials.lap("room_materials:168")
		var wall := node as MeshInstance3D
		LapSpy_room_materials.lap("room_materials:169")
		var piece: String = CaveKit.piece_of(wall.mesh)
		LapSpy_room_materials.lap("room_materials:170")
		if not piece in SWAPPED or wall.name == "Mouth":
			LapSpy_room_materials.lap("room_materials:171")
			continue
		LapSpy_room_materials.lap("room_materials:172")
		var materials: Dictionary
		LapSpy_room_materials.lap("room_materials:173")
		if piece == "gate":
			LapSpy_room_materials.lap("room_materials:174")
			if not CaveKit.kit_of(wall.mesh).is_empty():
				LapSpy_room_materials.lap("room_materials:175")
				continue
			LapSpy_room_materials.lap("room_materials:176")
			materials = own if not str(own.get(LOOK, "")).is_empty() or str(across.get(LOOK, "")).is_empty() else across
		else:
			LapSpy_room_materials.lap("room_materials:178")
			var inward: bool = wall.transform.basis.z.dot(view.normals[side]) > 0.0
			LapSpy_room_materials.lap("room_materials:179")
			materials = own if inward else across
			LapSpy_room_materials.lap("room_materials:180")
			var behind: Dictionary = across if inward else own
			LapSpy_room_materials.lap("room_materials:181")
			var bare: bool = false
			LapSpy_room_materials.lap("room_materials:182")
			if not inward and nobody and own.has(WEARS):
				LapSpy_room_materials.lap("room_materials:183")
				materials = {WEARS: WallKits.outside_kit(str(own[WEARS])), ROOFED: own.get(ROOFED, false)}
				LapSpy_room_materials.lap("room_materials:184")
				bare = WallKits.bare_outside(str(own[WEARS]))
			LapSpy_room_materials.lap("room_materials:185")
			dress_in_kit(wall, piece, WallKits.face_kit(str(materials.get(WEARS, "")), bool(behind.get(ROOFED, false))), bare)
		LapSpy_room_materials.lap("room_materials:186")
		dress_piece(view, wall, piece, materials)

## The rooms of the frame in the cell across a long side's piece, among those beside the side (MapLayout.beside()).
static func across_cell_rooms(layout: MapLayout, id: String, cell: Vector3i, beside: Array) -> Array:
	LapSpy_room_materials.lap("room_materials:190")
	var found: Array = []
	LapSpy_room_materials.lap("room_materials:191")
	for room: Variant in layout.index_of(layout.frame_of(id)).get(cell, []):
		LapSpy_room_materials.lap("room_materials:192")
		if room in beside:
			LapSpy_room_materials.lap("room_materials:193")
			found.append(room)
	LapSpy_room_materials.lap("room_materials:194")
	return found

## The `materials` of the first of `rooms` that has any, with what it wears (wearing_of()), or {}.
static func across_materials(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> Dictionary:
	LapSpy_room_materials.lap("room_materials:198")
	return wearing_of(catalogue, overlay, rooms)

## A wall's face built of the wall kit `kit`: the kit's piece for the family's own, where the face is of the kit's base
## family and the kit has the piece (CaveKit.mesh()); as built otherwise. The node keeps its transform: its place, its
## mirroring, its stretch over a drop.
## `bare`: the kit's plain wall whatever the piece's variant would be (an outer face nobody of the kit looks at).
static func dress_in_kit(wall: MeshInstance3D, piece: String, kit: String, bare: bool = false) -> void:
	LapSpy_room_materials.lap("room_materials:205")
	if kit.is_empty() or (CaveKit.kit_of(wall.mesh) == kit and not bare):
		LapSpy_room_materials.lap("room_materials:206")
		return
	LapSpy_room_materials.lap("room_materials:207")
	var family: String = CaveKit.family_of(wall.mesh)
	LapSpy_room_materials.lap("room_materials:208")
	if family != WallKits.base(kit):
		LapSpy_room_materials.lap("room_materials:209")
		return
	# One of the kit's several files for the piece where it has them, by the wall's own seed (MapRoomView.vary_wall(),
	# WallKits.variant()): the same from both rooms that build the side.
	LapSpy_room_materials.lap("room_materials:212")
	var built: Mesh = CaveKit.mesh(WallKits.PLAIN if bare and piece == "wall_detail" else piece, family, kit,
		"" if bare else WallPieceFacts.vary_key_of(wall))
	LapSpy_room_materials.lap("room_materials:214")
	if built == null or CaveKit.kit_of(built).is_empty():
		LapSpy_room_materials.lap("room_materials:215")
		return
	LapSpy_room_materials.lap("room_materials:216")
	wall.mesh = built
	LapSpy_room_materials.lap("room_materials:217")
	wall.set_meta("wall_kit", kit)
	# A course under a wall's foot takes the kit's plain course, not its whole piece (FIX.104).
	LapSpy_room_materials.lap("room_materials:219")
	RoomGroundFrame.refit_course(wall)

## One piece of the kit drawn in `materials`: the same piece of its look (WallPieces), or the kit's own in its tint. A
## piece of a room that says nothing is left as built. The material the wall's fading restores is set with it.
static func dress_piece(view: MapRoomView, wall: MeshInstance3D, piece: String, materials: Dictionary) -> void:
	LapSpy_room_materials.lap("room_materials:224")
	if materials.is_empty():
		LapSpy_room_materials.lap("room_materials:225")
		return
	LapSpy_room_materials.lap("room_materials:226")
	var look: String = str(materials.get(LOOK, ""))
	LapSpy_room_materials.lap("room_materials:227")
	var tint: Color = BakedRooms.tint(view.catalogue_of(), view.id, "culture_tint") if bool(materials.get(BY_CULTURE, true)) \
		else materials[TINT] as Color
	LapSpy_room_materials.lap("room_materials:229")
	var in_kit: bool = wall.has_meta("wall_kit")
	# One of three shades, by where the piece stands, as MapRoomView.vary_wall() shades worked stone.
	LapSpy_room_materials.lap("room_materials:231")
	var shade: int = 1 + absi(hash(wall.position.snapped(Vector3.ONE * 0.01))) % 3
	LapSpy_room_materials.lap("room_materials:232")
	var material: ShaderMaterial
	LapSpy_room_materials.lap("room_materials:233")
	if not look.is_empty():
		LapSpy_room_materials.lap("room_materials:234")
		var built: Mesh = WallPieces.mesh(piece, look)
		LapSpy_room_materials.lap("room_materials:235")
		if built == null:
			LapSpy_room_materials.lap("room_materials:236")
			return
		LapSpy_room_materials.lap("room_materials:237")
		wall.mesh = built
		LapSpy_room_materials.lap("room_materials:238")
		WallPieceFacts.set_kind(wall, piece)
		LapSpy_room_materials.lap("room_materials:239")
		RoomGroundFrame.refit_course(wall)
		# A model keeps its texture, through the room's palette as a kit's piece (MapRoomView.shaded_material()).
		LapSpy_room_materials.lap("room_materials:241")
		material = view.shaded_material(built, shade) if WallPieces.is_model(built) \
			else WallPieces.material(look, view.kit_tint * SHADES[shade - 1], view.kit_saturation)
	elif tint != Color.WHITE or in_kit:
		# A wall kit's piece in its own colours (MapRoomView.shaded_material()), its tone still over them.
		LapSpy_room_materials.lap("room_materials:245")
		material = view.shaded_material(wall.mesh, shade, tint)
	else:
		LapSpy_room_materials.lap("room_materials:247")
		return
	LapSpy_room_materials.lap("room_materials:248")
	wall.material_override = material
	LapSpy_room_materials.lap("room_materials:249")
	wall.set_meta("opaque_material", material)
	LapSpy_room_materials.lap("room_materials:250")
	WallPieceFacts.set_look(wall, look if not look.is_empty() else "kit" if in_kit and tint == Color.WHITE else "tint")
