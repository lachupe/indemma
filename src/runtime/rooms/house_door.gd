class_name HouseDoor
extends RefCounted
const LapSpy_house_door = preload("res://tools/lap_spy.gd")

const LEAF: StringName = &"house_leaf"
const AXIS: StringName = &"house_axis"
const OUT: StringName = &"house_out"
const WAY: StringName = &"house_way"
const OPEN_DEGREES: float = 80.0

static func group_of(room: String, direction: String) -> StringName:
	LapSpy_house_door.lap("house_door:11")
	return StringName("house_door:%s:%s" % [room, direction])

static func own_face(catalogue: MapCatalogue, room: String, direction: String) -> Dictionary:
	LapSpy_house_door.lap("house_door:14")
	var row := WayRecords.side_row(catalogue, room, direction)
	LapSpy_house_door.lap("house_door:15")
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		LapSpy_house_door.lap("house_door:16")
		if face.get("room") == room and face.get("dir") == direction and face.has("window"):
			LapSpy_house_door.lap("house_door:17")
			return face
	LapSpy_house_door.lap("house_door:18")
	return {}

static func entry_face(catalogue: MapCatalogue, room: String, direction: String) -> Dictionary:
	LapSpy_house_door.lap("house_door:21")
	var face := own_face(catalogue, room, direction)
	LapSpy_house_door.lap("house_door:22")
	return {} if WayRecords.unseen(face) else face

static func known_face(catalogue: MapCatalogue, room: String, direction: String) -> Dictionary:
	LapSpy_house_door.lap("house_door:25")
	var kept := catalogue != null and kept_from(catalogue, WayRecords.side_row(catalogue, room, direction), room)
	LapSpy_house_door.lap("house_door:26")
	return {} if kept else entry_face(catalogue, room, direction)

static func drawn_face(catalogue: MapCatalogue, room: String, direction: String) -> Dictionary:
	LapSpy_house_door.lap("house_door:29")
	return {} if WayRecords.side_concealed(catalogue, room, direction) else entry_face(catalogue, room, direction)

static func kept_from_outside(catalogue: MapCatalogue, room: String, direction: String) -> bool:
	LapSpy_house_door.lap("house_door:32")
	return kept_from_beyond(catalogue, WayRecords.side_row(catalogue, room, direction), room)

static func kept_from(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	LapSpy_house_door.lap("house_door:35")
	return catalogue != null and (catalogue.side_concealed(row) or room in walled_for(catalogue, row))

static func kept_from_beyond(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	LapSpy_house_door.lap("house_door:38")
	return catalogue != null and (catalogue.side_concealed(row) or Array(walled_for(catalogue, row)).any(func(other: String) -> bool: return other != room))

static func house_shut(catalogue: MapCatalogue, rooms: Array) -> bool:
	LapSpy_house_door.lap("house_door:41")
	return catalogue != null and catalogue.house_shut(rooms, func(row: Dictionary, room: String) -> bool: return kept_from_beyond(catalogue, row, room))

static func house_on(layout: MapLayout, id: String) -> bool:
	LapSpy_house_door.lap("house_door:44")
	return layout.ground.building_sockets.has(id) or HouseKitRoofs.roofed(layout, id) or SpaceRead.house_model(layout, layout.space_of(id))

static func in_whole_wall(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	LapSpy_house_door.lap("house_door:47")
	if catalogue == null or catalogue.layout == null:
		LapSpy_house_door.lap("house_door:48")
		return false
	LapSpy_house_door.lap("house_door:49")
	var layout := catalogue.layout
	LapSpy_house_door.lap("house_door:50")
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		LapSpy_house_door.lap("house_door:51")
		var id := TypedRead.text(face, "room")
		LapSpy_house_door.lap("house_door:52")
		var side: int = Grid.SIDES.find(TypedRead.text(face, "dir"))
		LapSpy_house_door.lap("house_door:53")
		var by_kit: bool = own_cover_in_doorway(catalogue, face)
		LapSpy_house_door.lap("house_door:54")
		if layout.frame_of(id) == layout.frame_of(room) and (house_on(layout, id) or rock_wall_on(catalogue, id, side) or by_kit) \
				and wall_laid(catalogue, TypedRead.text(row, "key"), id, side, room):
			LapSpy_house_door.lap("house_door:56")
			return true
	LapSpy_house_door.lap("house_door:57")
	return false

static func own_cover_in_doorway(catalogue: MapCatalogue, face: Dictionary) -> bool:
	LapSpy_house_door.lap("house_door:60")
	if TypedRead.text(TypedRead.dict(face, "cover"), "of") != "kit":
		LapSpy_house_door.lap("house_door:61")
		return false
	LapSpy_house_door.lap("house_door:62")
	var edges := BakedEdges.of(catalogue)
	LapSpy_house_door.lap("house_door:63")
	var pieces := SidePieces.of(edges) if edges != null and (edges.bake_pieces != null or edges.loaded()) else null
	LapSpy_house_door.lap("house_door:64")
	if pieces == null:
		LapSpy_house_door.lap("house_door:65")
		return false
	LapSpy_house_door.lap("house_door:66")
	var key := pieces.key_of(edges, TypedRead.text(face, "room"), Grid.SIDES.find(TypedRead.text(face, "dir")))
	LapSpy_house_door.lap("house_door:67")
	var entrance := TypedRead.arr(pieces.entrances, key)
	LapSpy_house_door.lap("house_door:68")
	return entrance.size() > 4 and TypedRead.text(TypedRead.dict_of(entrance[4]), "frame") == "kit_doorway"

static func rock_wall_on(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy_house_door.lap("house_door:71")
	var edges := BakedEdges.of(catalogue)
	LapSpy_house_door.lap("house_door:72")
	var pieces := SidePieces.of(edges) if edges != null and (edges.bake_pieces != null or edges.loaded()) else null
	LapSpy_house_door.lap("house_door:73")
	var key := pieces.key_of(edges, id, side) if pieces != null else ""
	LapSpy_house_door.lap("house_door:74")
	return pieces != null and pieces.edge_index.has(key) and pieces.rock_wall(TileStore.of(catalogue), pieces.edge_index[key])

static func wall_laid(catalogue: MapCatalogue, way: String, id: String, side: int, viewer: String = id) -> bool:
	LapSpy_house_door.lap("house_door:77")
	var edges := BakedEdges.of(catalogue)
	LapSpy_house_door.lap("house_door:78")
	var pieces := SidePieces.of(edges) if edges != null and (edges.bake_pieces != null or edges.loaded()) else null
	LapSpy_house_door.lap("house_door:79")
	if pieces == null:
		LapSpy_house_door.lap("house_door:80")
		return false
	LapSpy_house_door.lap("house_door:81")
	var key := way if pieces.edge_index.has(way) else pieces.key_of(edges, id, side)
	LapSpy_house_door.lap("house_door:82")
	if key.is_empty():
		LapSpy_house_door.lap("house_door:83")
		return false
	LapSpy_house_door.lap("house_door:84")
	var indoors := pieces.inside_rooms(catalogue, key)
	LapSpy_house_door.lap("house_door:85")
	if not indoors.is_empty() and viewer not in indoors:
		LapSpy_house_door.lap("house_door:86")
		return false
	LapSpy_house_door.lap("house_door:87")
	if not catalogue.layout.ground.building_sockets.has(id) and not pieces.entrances.has(key):
		LapSpy_house_door.lap("house_door:88")
		return false
	LapSpy_house_door.lap("house_door:89")
	return laid_spans(catalogue, pieces, key).any(func(span: Dictionary) -> bool: return span["kind"] == "wall")

static func laid_spans(catalogue: MapCatalogue, pieces: SidePieces, edge: String) -> Array:
	LapSpy_house_door.lap("house_door:92")
	var course := TypedRead.dict(BuildingIndex.resolved(catalogue, "courses"), edge)
	LapSpy_house_door.lap("house_door:93")
	return pieces.wall_spans(pieces.wall_layout(edge)) if course.is_empty() else TypedRead.arr(course, "spans")

static func walled_up(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	LapSpy_house_door.lap("house_door:96")
	return catalogue != null and catalogue.side_concealed(row) and in_whole_wall(catalogue, row, room)

static func walled_for(catalogue: MapCatalogue, row: Dictionary) -> PackedStringArray:
	LapSpy_house_door.lap("house_door:99")
	if catalogue == null or not catalogue.discovering() or not DiscoveryPolicy.of(catalogue).row_sighted(row):
		LapSpy_house_door.lap("house_door:100")
		return PackedStringArray()
	LapSpy_house_door.lap("house_door:101")
	return hidden_from(catalogue, row)

static func unseen_from(catalogue: MapCatalogue, row: Dictionary) -> PackedStringArray:
	LapSpy_house_door.lap("house_door:104")
	var rooms := PackedStringArray()
	LapSpy_house_door.lap("house_door:105")
	if catalogue == null or not catalogue.discovering() or DiscoveryPolicy.of(catalogue).row_found(row):
		LapSpy_house_door.lap("house_door:106")
		return rooms
	LapSpy_house_door.lap("house_door:107")
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		LapSpy_house_door.lap("house_door:108")
		var room := TypedRead.text(face, "room")
		LapSpy_house_door.lap("house_door:109")
		if DiscoveryPolicy.face_conceals(face) and in_whole_wall(catalogue, row, room):
			LapSpy_house_door.lap("house_door:110")
			rooms.append(room)
	LapSpy_house_door.lap("house_door:111")
	return rooms

static func hidden_from(catalogue: MapCatalogue, row: Dictionary, open: bool = false) -> PackedStringArray:
	LapSpy_house_door.lap("house_door:114")
	var rooms := unseen_from(catalogue, row)
	LapSpy_house_door.lap("house_door:115")
	if catalogue == null or not catalogue.discovering() or DiscoveryPolicy.of(catalogue).row_found(row):
		LapSpy_house_door.lap("house_door:116")
		return rooms
	LapSpy_house_door.lap("house_door:117")
	var faces := TypedRead.dict(row, "faces")
	LapSpy_house_door.lap("house_door:118")
	for f: String in faces:
		LapSpy_house_door.lap("house_door:119")
		var face := TypedRead.dict(faces, f)
		LapSpy_house_door.lap("house_door:120")
		var room := TypedRead.text(face, "room")
		LapSpy_house_door.lap("house_door:121")
		var bare: bool = open and WayObject.draws_face(row, f) and not WayObject.hangs_leaf(row, f)
		LapSpy_house_door.lap("house_door:122")
		if DiscoveryPolicy.face_conceals(face) and WayObject.covered(row, f) and not bare and not room in rooms:
			LapSpy_house_door.lap("house_door:123")
			rooms.append(room)
	LapSpy_house_door.lap("house_door:124")
	return rooms

static func work_unseen_from(catalogue: MapCatalogue, row: Dictionary, f: String, open: bool = false) -> PackedStringArray:
	LapSpy_house_door.lap("house_door:127")
	var walled := unseen_from(catalogue, row)
	LapSpy_house_door.lap("house_door:128")
	var own := TypedRead.dict(TypedRead.dict(row, "faces"), f)
	LapSpy_house_door.lap("house_door:129")
	if TypedRead.text(own, "room") in walled:
		LapSpy_house_door.lap("house_door:130")
		return walled_for(catalogue, row)
	LapSpy_house_door.lap("house_door:131")
	return walled if DiscoveryPolicy.face_conceals(own) else hidden_from(catalogue, row, open)

static func mark_unseen_from(catalogue: MapCatalogue, room: String, direction: String) -> PackedStringArray:
	LapSpy_house_door.lap("house_door:134")
	var row := WayRecords.side_row(catalogue, room, direction)
	LapSpy_house_door.lap("house_door:135")
	var faces := TypedRead.dict(row, "faces")
	LapSpy_house_door.lap("house_door:136")
	for f: String in faces:
		LapSpy_house_door.lap("house_door:137")
		var face := TypedRead.dict(faces, f)
		LapSpy_house_door.lap("house_door:138")
		if TypedRead.text(face, "room") == room and TypedRead.text(face, "dir") == direction:
			LapSpy_house_door.lap("house_door:139")
			return work_unseen_from(catalogue, row, f)
	LapSpy_house_door.lap("house_door:140")
	return PackedStringArray()

static func on_threshold(outside: Transform3D, face: Dictionary, foot: Vector3, side: String) -> Transform3D:
	LapSpy_house_door.lap("house_door:143")
	var opening := outside * WayObject.window_transform(face)
	LapSpy_house_door.lap("house_door:144")
	var normal := RectIndex.side_normal(Grid.SIDES.find(side))
	LapSpy_house_door.lap("house_door:145")
	var basis := opening.basis.orthonormalized() * Basis(Vector3.UP, normal.signed_angle_to(Vector3.FORWARD, Vector3.UP))
	LapSpy_house_door.lap("house_door:146")
	return Transform3D(basis, opening.origin - basis * foot)

static func shared_leaves(icon: Node3D) -> Array[MeshInstance3D]:
	LapSpy_house_door.lap("house_door:149")
	var found: Array[MeshInstance3D] = []
	LapSpy_house_door.lap("house_door:150")
	for child: Node in icon.get_children():
		LapSpy_house_door.lap("house_door:151")
		if child is MeshInstance3D and not str(child.get_meta(LEAF, "")).is_empty() and not child.has_meta(OUT):
			LapSpy_house_door.lap("house_door:152")
			found.append(child as MeshInstance3D)
	LapSpy_house_door.lap("house_door:153")
	return found

static func adopt(catalogue: MapCatalogue, icon: Node3D, room: String, direction: String, drop: Callable) -> int:
	LapSpy_house_door.lap("house_door:156")
	if catalogue == null or icon == null or room.is_empty() or direction.is_empty():
		LapSpy_house_door.lap("house_door:157")
		return 0
	LapSpy_house_door.lap("house_door:158")
	return adopt_leaves(catalogue, icon, room, direction, drop, shared_leaves(icon))

static func adopt_leaves(catalogue: MapCatalogue, icon: Node3D, room: String, direction: String, drop: Callable,
		leaves: Array[MeshInstance3D]) -> int:
	LapSpy_house_door.lap("house_door:162")
	var side: int = BakedRooms.SIDES.find(direction)
	LapSpy_house_door.lap("house_door:163")
	if side < 0:
		LapSpy_house_door.lap("house_door:164")
		return 0
	LapSpy_house_door.lap("house_door:165")
	var back: String = BakedRooms.SIDES[(side + 2) % 4]
	LapSpy_house_door.lap("house_door:166")
	var way: Dictionary = WayRecords.side_row(catalogue, room, direction)
	LapSpy_house_door.lap("house_door:167")
	var inside_rooms: Array[String] = catalogue.room_table.leads(room, direction)
	LapSpy_house_door.lap("house_door:168")
	var adopted: Array[MeshInstance3D] = []
	LapSpy_house_door.lap("house_door:169")
	for child: MeshInstance3D in leaves:
		LapSpy_house_door.lap("house_door:170")
		if not way.is_empty() and not WayRecords.shuts(way):
			LapSpy_house_door.lap("house_door:171")
			drop.call(child)
			LapSpy_house_door.lap("house_door:172")
			icon.remove_child(child)
			LapSpy_house_door.lap("house_door:173")
			child.queue_free()
			LapSpy_house_door.lap("house_door:174")
			continue
		LapSpy_house_door.lap("house_door:175")
		hang(child)
		LapSpy_house_door.lap("house_door:176")
		InsideOnly.face_exit(child, catalogue, room, direction)
		LapSpy_house_door.lap("house_door:177")
		child.set_meta(WAY, {"room": room, "direction": direction, "map": weakref(catalogue)})
		LapSpy_house_door.lap("house_door:178")
		child.add_to_group(group_of(room, direction))
		LapSpy_house_door.lap("house_door:179")
		for inside: String in inside_rooms:
			LapSpy_house_door.lap("house_door:180")
			child.add_to_group(group_of(inside, back))
		LapSpy_house_door.lap("house_door:181")
		adopted.append(child)
	LapSpy_house_door.lap("house_door:182")
	if not adopted.is_empty() and icon.is_inside_tree():
		LapSpy_house_door.lap("house_door:183")
		var doors: Node = WayObject.doors_in(icon.get_tree())
		LapSpy_house_door.lap("house_door:184")
		if doors != null and doors.has_method(&"is_open") and doors.has_method(&"key_of") \
				and not DiscoveryPolicy.of(catalogue).way_unknown(catalogue, room, direction):
			LapSpy_house_door.lap("house_door:186")
			var open: bool = bool(doors.call(&"is_open", str(doors.call(&"key_of", catalogue, room)), direction))
			LapSpy_house_door.lap("house_door:187")
			for inside: String in inside_rooms:
				LapSpy_house_door.lap("house_door:188")
				if open:
					LapSpy_house_door.lap("house_door:189")
					break
				LapSpy_house_door.lap("house_door:190")
				open = bool(doors.call(&"is_open", str(doors.call(&"key_of", catalogue, inside)), back))
			LapSpy_house_door.lap("house_door:191")
			if open:
				LapSpy_house_door.lap("house_door:192")
				WayLid.swing_leaves(null, adopted, true, false, false)
	LapSpy_house_door.lap("house_door:193")
	return adopted.size()

static func hang(leaf: MeshInstance3D) -> void:
	LapSpy_house_door.lap("house_door:196")
	var rest: Transform3D = leaf.transform
	LapSpy_house_door.lap("house_door:197")
	var reach: float = (rest.basis * leaf.mesh.get_aabb().get_center()).x
	LapSpy_house_door.lap("house_door:198")
	var axis: Vector3 = leaf.get_meta(AXIS, Vector3.UP if reach >= 0.0 else Vector3.DOWN)
	LapSpy_house_door.lap("house_door:199")
	WayLid.hang_leaf(null, leaf, Transform3D.IDENTITY, axis, rest.origin, Vector3.ONE,
		Transform3D(rest.basis, Vector3.ZERO), deg_to_rad(OPEN_DEGREES))
	LapSpy_house_door.lap("house_door:201")
	Door.of(leaf).fixed = true

static func leaves_of(view: MapRoomView, direction: String) -> Array[Node]:
	LapSpy_house_door.lap("house_door:204")
	var found: Array[Node] = []
	LapSpy_house_door.lap("house_door:205")
	if not view.is_inside_tree():
		LapSpy_house_door.lap("house_door:206")
		return found
	LapSpy_house_door.lap("house_door:207")
	for leaf: Node in view.get_tree().get_nodes_in_group(group_of(view.id, direction)):
		LapSpy_house_door.lap("house_door:208")
		var way: Dictionary = leaf.get_meta(WAY)
		LapSpy_house_door.lap("house_door:209")
		var map := (way["map"] as WeakRef).get_ref() as MapCatalogue
		LapSpy_house_door.lap("house_door:210")
		if map != null and not DiscoveryPolicy.of(map).way_unknown(map, str(way["room"]), str(way["direction"])):
			LapSpy_house_door.lap("house_door:211")
			found.append(leaf)
	LapSpy_house_door.lap("house_door:212")
	return found
