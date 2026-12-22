class_name InsideOnly
extends RefCounted

const META: StringName = &"inside_only"
const HIDDEN_FROM: StringName = &"hidden_from"
const LEAVES: StringName = &"inside_only_leaves"

static func shows(node: Node, room: String) -> bool:
	if node.has_meta(HIDDEN_FROM) and room in (node.get_meta(HIDDEN_FROM) as PackedStringArray):
		return false
	return not node.has_meta(META) or room in (node.get_meta(META) as PackedStringArray)

static func tag_leaves(view: MapRoomView, side: int) -> void:
	var walled: PackedStringArray = view.room_build.inside_only(view.id, side) if view.room_build != null else PackedStringArray()
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == Grid.SIDES[side]:
			tag(way, viewers(way.row, way.face, walled, roofed(view.catalogue_of(), view.id)))

static func viewers(row: Dictionary, face: String, walled: PackedStringArray, own_house: PackedStringArray) -> PackedStringArray:
	if WayObject.behind_model(row, face):
		return own_house
	return PackedStringArray() if WayObject.on_model(row, face) else walled

static func tag(node: Node3D, rooms: PackedStringArray) -> void:
	if rooms.is_empty():
		return
	node.set_meta(META, rooms)
	node.add_to_group(LEAVES)

static func hide_from(node: Node3D, rooms: PackedStringArray) -> void:
	node.set_meta(HIDDEN_FROM, rooms)
	node.add_to_group(LEAVES)

static func untag(node: Node3D) -> void:
	node.remove_meta(META)
	node.remove_meta(HIDDEN_FROM)
	if node.is_in_group(LEAVES):
		node.remove_from_group(LEAVES)

static func roofed(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	var own: Array[String] = [room]
	var rooms := PackedStringArray(own)
	rooms.append_array(SidePieces.taken_off_with(catalogue, own))
	return rooms

static func follow(tree: SceneTree, room: String) -> void:
	for leaf: Node in tree.get_nodes_in_group(LEAVES):
		var shown: bool = shows(leaf, room)
		if (leaf as Node3D).visible != shown:
			(leaf as Node3D).visible = shown
