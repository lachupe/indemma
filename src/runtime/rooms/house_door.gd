class_name HouseDoor
extends RefCounted

const LEAF: StringName = &"house_leaf"
const AXIS: StringName = &"house_axis"
const OUT: StringName = &"house_out"
const WAY: StringName = &"house_way"
const OPEN_DEGREES: float = 80.0
const BESIDE := "beside"
const SPANS := "spans"

static func group_of(room: String, direction: String) -> StringName:
	return StringName("house_door:%s:%s" % [room, direction])

static func own_face(catalogue: MapCatalogue, room: String, direction: String) -> Dictionary:
	var row := WayRecords.side_row(catalogue, room, direction)
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		if face.get("room") == room and face.get("dir") == direction and face.has("window"):
			return face
	return {}

static func entry_face(catalogue: MapCatalogue, room: String, direction: String) -> Dictionary:
	var face := own_face(catalogue, room, direction)
	return {} if WayRecords.unseen(face) else face

static func known_face(catalogue: MapCatalogue, room: String, direction: String) -> Dictionary:
	var kept := catalogue != null and kept_from(catalogue, WayRecords.side_row(catalogue, room, direction), room)
	return {} if kept else entry_face(catalogue, room, direction)

static func drawn_face(catalogue: MapCatalogue, room: String, direction: String) -> Dictionary:
	return {} if WayRecords.side_concealed(catalogue, room, direction) else entry_face(catalogue, room, direction)

static func kept_from_outside(catalogue: MapCatalogue, room: String, direction: String) -> bool:
	return kept_from_beyond(catalogue, WayRecords.side_row(catalogue, room, direction), room)

static func kept_from(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	return catalogue != null and (catalogue.side_concealed(row) or room in walled_for(catalogue, row))

static func kept_from_beyond(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	return catalogue != null and (catalogue.side_concealed(row) or Array(walled_for(catalogue, row)).any(func(other: String) -> bool: return other != room))

static func house_shut(catalogue: MapCatalogue, rooms: Array) -> bool:
	return catalogue != null and catalogue.house_shut(rooms, func(row: Dictionary, room: String) -> bool: return kept_from_beyond(catalogue, row, room))

static func house_on(layout: MapLayout, id: String) -> bool:
	return layout.ground.building_sockets.has(id) or HouseKitRoofs.roofed(layout, id) or SpaceRead.house_model(layout, layout.space_of(id))

static func in_whole_wall(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	if catalogue == null or catalogue.layout == null:
		return false
	var layout := catalogue.layout
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		var id := TypedRead.text(face, "room")
		var side: int = Grid.SIDES.find(TypedRead.text(face, "dir"))
		var by_kit: bool = own_cover_in_doorway(catalogue, face)
		if layout.frame_of(id) == layout.frame_of(room) and (house_on(layout, id) or rock_wall_on(catalogue, id, side) or by_kit) \
				and wall_laid(catalogue, TypedRead.text(row, "key"), id, side, room):
			return true
	return false

static func own_cover_in_doorway(catalogue: MapCatalogue, face: Dictionary) -> bool:
	if TypedRead.text(TypedRead.dict(face, "cover"), "of") != "kit":
		return false
	var edges := BakedEdges.of(catalogue)
	var pieces := SidePieces.of(edges) if edges != null and (edges.bake_pieces != null or edges.loaded()) else null
	if pieces == null:
		return false
	var key := pieces.key_of(edges, TypedRead.text(face, "room"), Grid.SIDES.find(TypedRead.text(face, "dir")))
	var entrance := TypedRead.arr(pieces.entrances, key)
	return entrance.size() > 4 and TypedRead.text(TypedRead.dict_of(entrance[4]), "frame") == "kit_doorway"

static func rock_wall_on(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var edges := BakedEdges.of(catalogue)
	var pieces := SidePieces.of(edges) if edges != null and (edges.bake_pieces != null or edges.loaded()) else null
	var key := pieces.key_of(edges, id, side) if pieces != null else ""
	return pieces != null and pieces.edge_index.has(key) and pieces.rock_wall(TileStore.of(catalogue), pieces.edge_index[key])

static func wall_laid(catalogue: MapCatalogue, way: String, id: String, side: int, viewer: String = id) -> bool:
	var edges := BakedEdges.of(catalogue)
	var pieces := SidePieces.of(edges) if edges != null and (edges.bake_pieces != null or edges.loaded()) else null
	if pieces == null:
		return false
	var key := way if pieces.edge_index.has(way) else pieces.key_of(edges, id, side)
	if key.is_empty():
		return false
	var indoors := pieces.inside_rooms(catalogue, key, id)
	if not indoors.is_empty() and viewer not in indoors:
		return false
	if not catalogue.layout.ground.building_sockets.has(id) and not pieces.entrances.has(key):
		return false
	return laid_spans(catalogue, pieces, key, id).any(func(span: Dictionary) -> bool: return span["kind"] == "wall")

static func course_of(catalogue: MapCatalogue, edge: String, room: String = "") -> Dictionary:
	var course := TypedRead.dict(BuildingIndex.resolved(catalogue, "courses"), edge)
	var named := TypedRead.dict(course, BESIDE)
	if not named.has(room):
		return course
	var own := TypedRead.dict(named, room)
	return own if own.has(SPANS) else {}

static func laid_spans(catalogue: MapCatalogue, pieces: SidePieces, edge: String, room: String = "") -> Array:
	var course := course_of(catalogue, edge, room)
	return pieces.wall_spans(pieces.wall_layout(edge)) if course.is_empty() else TypedRead.arr(course, "spans")

static func walled_up(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	return catalogue != null and catalogue.side_concealed(row) and in_whole_wall(catalogue, row, room)

static func walled_for(catalogue: MapCatalogue, row: Dictionary) -> PackedStringArray:
	if catalogue == null or not catalogue.discovering() or not DiscoveryPolicy.of(catalogue).row_sighted(row):
		return PackedStringArray()
	return hidden_from(catalogue, row)

static func unseen_from(catalogue: MapCatalogue, row: Dictionary) -> PackedStringArray:
	var rooms := PackedStringArray()
	if catalogue == null or not catalogue.discovering() or DiscoveryPolicy.of(catalogue).row_found(row):
		return rooms
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		var room := TypedRead.text(face, "room")
		if DiscoveryPolicy.face_conceals(face) and in_whole_wall(catalogue, row, room):
			rooms.append(room)
	return rooms

static func hidden_from(catalogue: MapCatalogue, row: Dictionary, open: bool = false) -> PackedStringArray:
	var rooms := unseen_from(catalogue, row)
	if catalogue == null or not catalogue.discovering() or DiscoveryPolicy.of(catalogue).row_found(row):
		return rooms
	var faces := TypedRead.dict(row, "faces")
	for f: String in faces:
		var face := TypedRead.dict(faces, f)
		var room := TypedRead.text(face, "room")
		var bare: bool = open and WayObject.draws_face(row, f) and not WayObject.hangs_leaf(row, f)
		if DiscoveryPolicy.face_conceals(face) and WayObject.covered(row, f) and not bare and not room in rooms:
			rooms.append(room)
	return rooms

static func work_unseen_from(catalogue: MapCatalogue, row: Dictionary, f: String, open: bool = false) -> PackedStringArray:
	var walled := unseen_from(catalogue, row)
	var own := TypedRead.dict(TypedRead.dict(row, "faces"), f)
	if TypedRead.text(own, "room") in walled:
		return walled_for(catalogue, row)
	return walled if DiscoveryPolicy.face_conceals(own) else hidden_from(catalogue, row, open)

static func mark_unseen_from(catalogue: MapCatalogue, room: String, direction: String) -> PackedStringArray:
	var row := WayRecords.side_row(catalogue, room, direction)
	var faces := TypedRead.dict(row, "faces")
	for f: String in faces:
		var face := TypedRead.dict(faces, f)
		if TypedRead.text(face, "room") == room and TypedRead.text(face, "dir") == direction:
			return work_unseen_from(catalogue, row, f)
	return PackedStringArray()

static func on_threshold(outside: Transform3D, face: Dictionary, foot: Vector3, side: String) -> Transform3D:
	var opening := outside * WayObject.window_transform(face)
	var normal := RectIndex.side_normal(Grid.SIDES.find(side))
	var basis := opening.basis.orthonormalized() * Basis(Vector3.UP, normal.signed_angle_to(Vector3.FORWARD, Vector3.UP))
	return Transform3D(basis, opening.origin - basis * foot)

static func shared_leaves(icon: Node3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child: Node in icon.get_children():
		if child is MeshInstance3D and not str(child.get_meta(LEAF, "")).is_empty() and not child.has_meta(OUT):
			found.append(child as MeshInstance3D)
	return found

static func adopt(catalogue: MapCatalogue, icon: Node3D, room: String, direction: String, drop: Callable) -> int:
	if catalogue == null or icon == null or room.is_empty() or direction.is_empty():
		return 0
	return adopt_leaves(catalogue, icon, room, direction, drop, shared_leaves(icon))

static func adopt_leaves(catalogue: MapCatalogue, icon: Node3D, room: String, direction: String, drop: Callable,
		leaves: Array[MeshInstance3D]) -> int:
	var side: int = BakedRooms.SIDES.find(direction)
	if side < 0:
		return 0
	var back: String = BakedRooms.SIDES[(side + 2) % 4]
	var way: Dictionary = WayRecords.side_row(catalogue, room, direction)
	var inside_rooms: Array[String] = catalogue.room_table.leads(room, direction)
	var adopted: Array[MeshInstance3D] = []
	for child: MeshInstance3D in leaves:
		if not way.is_empty() and not WayRecords.shuts(way):
			drop.call(child)
			icon.remove_child(child)
			child.queue_free()
			continue
		hang(child)
		InsideOnly.face_exit(child, catalogue, room, direction)
		child.set_meta(WAY, {"room": room, "direction": direction, "map": weakref(catalogue)})
		child.add_to_group(group_of(room, direction))
		for inside: String in inside_rooms:
			child.add_to_group(group_of(inside, back))
		adopted.append(child)
	if not adopted.is_empty() and icon.is_inside_tree():
		var doors: Node = WayObject.doors_in(icon.get_tree())
		if doors != null and doors.has_method(&"is_open") and doors.has_method(&"key_of") \
				and not DiscoveryPolicy.of(catalogue).way_unknown(catalogue, room, direction):
			var open: bool = bool(doors.call(&"is_open", str(doors.call(&"key_of", catalogue, room)), direction))
			for inside: String in inside_rooms:
				if open:
					break
				open = bool(doors.call(&"is_open", str(doors.call(&"key_of", catalogue, inside)), back))
			if open:
				WayLid.swing_leaves(null, adopted, true, false, false)
	return adopted.size()

static func hang(leaf: MeshInstance3D) -> void:
	var rest: Transform3D = leaf.transform
	var reach: float = (rest.basis * leaf.mesh.get_aabb().get_center()).x
	var axis: Vector3 = leaf.get_meta(AXIS, Vector3.UP if reach >= 0.0 else Vector3.DOWN)
	WayLid.hang_leaf(null, leaf, Transform3D.IDENTITY, axis, rest.origin, Vector3.ONE,
		Transform3D(rest.basis, Vector3.ZERO), deg_to_rad(OPEN_DEGREES))
	Door.of(leaf).fixed = true

static func leaves_of(view: MapRoomView, direction: String) -> Array[Node]:
	var found: Array[Node] = []
	if not view.is_inside_tree():
		return found
	for leaf: Node in view.get_tree().get_nodes_in_group(group_of(view.id, direction)):
		var way: Dictionary = leaf.get_meta(WAY)
		var map := (way["map"] as WeakRef).get_ref() as MapCatalogue
		if map != null and not DiscoveryPolicy.of(map).way_unknown(map, str(way["room"]), str(way["direction"])):
			found.append(leaf)
	return found
