class_name InsideOnly
extends RefCounted

const META: StringName = &"inside_only"
const LEAVES: StringName = &"inside_only_leaves"
const STANDING: StringName = &"inside_only_standing"
const BLIND: StringName = &"inside_only_blind"
const FACING: StringName = &"inside_only_facing"
const WALL: StringName = &"inside_only_wall"
const ANSWER: StringName = &"inside_only_answer"

class Place:
	extends RefCounted

	var room: String
	var standing: String
	var layout: MapLayout
	var revision: int

	func _init(seen_from: String, stood_in: String, map: MapLayout, table_revision: int) -> void:
		room = seen_from
		standing = stood_in
		layout = map
		revision = table_revision

	func same(seen_from: String, stood_in: String, map: MapLayout, table_revision: int) -> bool:
		return room == seen_from and standing == stood_in and is_same(layout, map) and revision == table_revision

class Answer:
	extends RefCounted

	var place: Place
	var shown: bool

var layout: MapLayout
var owner: String
var direction: String
var has_exit: bool

static func of_exit(catalogue: MapCatalogue, room: String, way: String) -> InsideOnly:
	if catalogue == null or catalogue.layout == null:
		return null
	var far := ""
	var exits := false
	if way in BakedEdges.VERTICAL:
		if not BakedEdges.stands(catalogue):
			return null
		var edges := BakedEdges.of(catalogue)
		var edge := edges.record(room, way) if edges != null else null
		if edge == null or edge.door.is_empty() or edge.portal.is_empty():
			return null
		far = edge.b if room == edge.a else edge.a
		exits = edge.exit_a if room == edge.a else edge.exit_b
	else:
		var face := HouseDoor.own_face(catalogue, room, way)
		exits = TypedRead.flag(face, "exit")
		far = TypedRead.text(face, "far")
	return between(catalogue.layout, room, way, far, exits)

static func between(map: MapLayout, room: String, way: String, far: String, exits: bool = true) -> InsideOnly:
	if far.is_empty() or map.space_of(room) == map.space_of(far):
		return null
	if not SpaceSchema.door_only(map.space(map.space_of(room))) and not SpaceSchema.door_only(map.space(map.space_of(far))):
		return null
	var face := InsideOnly.new()
	face.layout = map
	face.owner = room
	face.direction = way
	face.has_exit = exits
	return face

func behind(room: String) -> bool:
	if not has_exit:
		return true
	if room == owner or room.is_empty():
		return false
	if layout.frame_of(room) != layout.frame_of(owner):
		return true
	if direction in BakedEdges.VERTICAL:
		var rise := layout.storey_of(room) - layout.storey_of(owner)
		return rise > 0 if direction == "up" else rise < 0
	var side := Grid.SIDES.find(direction)
	if side < 0:
		return false
	var step := Grid.OFFSETS[side]
	var rect := layout.rect_of(owner)
	var offset := layout.centre_of(room) - rect.get_center()
	return offset.dot(Vector2(step.x, step.y)) >= rect.size[side % 2] * 0.5

static func face_exit(node: Node3D, catalogue: MapCatalogue, room: String, way: String) -> void:
	var face := of_exit(catalogue, room, way)
	if face != null:
		note(node, FACING, face)
		node.add_to_group(LEAVES)

static func shows(node: Node, room: String, standing: String = "", undrawn: Callable = Callable()) -> bool:
	var here := room if standing.is_empty() else standing
	var behind_face := node.has_meta(FACING) and (node.get_meta(FACING) as InsideOnly).behind(here)
	if node.has_meta(BLIND):
		var held: Array = node.get_meta(BLIND)
		if (behind_face or here in (held[0] as PackedStringArray)) != bool(held[1]):
			return false
	elif behind_face:
		return false
	if not node.has_meta(META) or room in (node.get_meta(META) as PackedStringArray):
		return true
	if not node.has_meta(WALL) or not undrawn.is_valid():
		return false
	var holed: bool = undrawn.call(node.get_meta(WALL))
	return holed

static func blind(node: Node3D, rooms: PackedStringArray, inside: bool, facing: InsideOnly = null) -> void:
	if facing != null:
		note(node, FACING, facing)
	if rooms.is_empty() and facing == null:
		if node.has_meta(BLIND):
			node.remove_meta(BLIND)
			forget(node)
			if not node.has_meta(FACING):
				node.visible = true
			if not node.has_meta(META) and not node.has_meta(FACING):
				node.remove_from_group(LEAVES)
		return
	note(node, BLIND, [rooms, inside])
	node.add_to_group(LEAVES)

static func tag_leaves(view: MapRoomView, side: int) -> void:
	var walled: PackedStringArray = view.room_build.inside_only(view.id, side) if view.room_build != null else PackedStringArray()
	var edge_rooms: PackedStringArray = view.room_build.wall_rooms(view.id, side) if not walled.is_empty() else PackedStringArray()
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == Grid.SIDES[side]:
			var seen: PackedStringArray = viewers(way.row, way.face, walled, roofed(view.catalogue_of(), view.id),
					stands_elsewhere(view.catalogue_of(), way.row))
			tag(way, seen)
			if not WayObject.behind_model(way.row, way.face):
				mark_leaf(way, seen, walled, edge_rooms)

static func mark_leaf(leaf: Node, seen: PackedStringArray, walled: PackedStringArray, edge_rooms: PackedStringArray) -> void:
	if not walled.is_empty() and seen == walled and not edge_rooms.is_empty():
		note(leaf, WALL, edge_rooms)

static func viewers(row: Dictionary, face: String, walled: PackedStringArray, own_house: PackedStringArray,
		elsewhere: bool = false) -> PackedStringArray:
	if WayObject.behind_model(row, face):
		return own_house
	return PackedStringArray() if WayObject.on_model(row, face) and not elsewhere else walled

static func stands_elsewhere(catalogue: MapCatalogue, row: Dictionary) -> bool:
	var beside := WayObject.face_rooms(row)
	var judged := false
	for side: Variant in TypedRead.dict(row, "faces").values():
		var wall := TypedRead.text(TypedRead.dict_of(side), "wall")
		if not wall.begins_with("model:"):
			continue
		var members := SpaceRead.members_of(catalogue.layout, StringName(wall.trim_prefix("model:")))
		if members.is_empty():
			continue
		var house := TypedRead.dict(TypedRead.dict(BuildingIndex.cluster_of(catalogue, str(members[0])), "roof"), "house")
		if beside.any(func(room: String) -> bool: return MapRoof.stood_on(house, room)):
			return false
		judged = true
	return judged

static func tag(node: Node3D, rooms: PackedStringArray) -> void:
	if rooms.is_empty():
		return
	note(node, META, rooms)
	node.add_to_group(LEAVES)

static func note(node: Node, key: StringName, value: Variant) -> void:
	node.set_meta(key, value)
	forget(node)

static func forget(node: Node) -> void:
	if node.has_meta(ANSWER):
		node.remove_meta(ANSWER)

static func untag(node: Node3D) -> void:
	node.remove_meta(META)
	forget(node)
	if node.is_in_group(LEAVES) and not node.has_meta(BLIND) and not node.has_meta(FACING):
		node.remove_from_group(LEAVES)

static func roofed(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	var own: Array[String] = [room]
	var rooms := PackedStringArray(own)
	rooms.append_array(SidePieces.taken_off_with(catalogue, own))
	return rooms

static func follow(tree: SceneTree, room: String, standing: String = "", undrawn: Callable = Callable(), place: Place = null) -> void:
	var here: String = room if standing.is_empty() else standing
	for node: Node in tree.get_nodes_in_group(LEAVES):
		var leaf := node as Node3D
		var answer: Answer = leaf.get_meta(ANSWER) if leaf.has_meta(ANSWER) else null
		var shown: bool = false
		if answer != null and place != null and answer.place == place:
			shown = answer.shown
		else:
			shown = shows(leaf, here if leaf.has_meta(WayObject.LEAF_KIND) or leaf.has_meta(STANDING) else room, here, undrawn)
			if place != null and not leaf.has_meta(WALL):
				keep(leaf, answer, place, shown)
		if leaf.visible != shown:
			leaf.visible = shown

static func keep(leaf: Node3D, answer: Answer, place: Place, shown: bool) -> void:
	var kept: Answer = answer
	if kept == null:
		kept = Answer.new()
		leaf.set_meta(ANSWER, kept)
	kept.place = place
	kept.shown = shown
