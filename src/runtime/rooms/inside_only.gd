class_name InsideOnly
extends RefCounted

const META: StringName = &"inside_only"
const LEAVES: StringName = &"inside_only_leaves"
const STANDING: StringName = &"inside_only_standing"
const BLIND: StringName = &"inside_only_blind"

static func shows(node: Node, room: String, standing: String = "") -> bool:
	if node.has_meta(BLIND):
		var held: Array = node.get_meta(BLIND)
		if ((room if standing.is_empty() else standing) in (held[0] as PackedStringArray)) != bool(held[1]):
			return false
	return not node.has_meta(META) or room in (node.get_meta(META) as PackedStringArray)

static func blind(node: Node3D, rooms: PackedStringArray, inside: bool) -> void:
	"""`node` is one of two readings of a way that a figure in `rooms` has no sight of:
	the one for that figure when `inside`, else the one for everyone else."""
	if rooms.is_empty():
		if node.has_meta(BLIND):
			node.remove_meta(BLIND)
			node.visible = true
			if not node.has_meta(META):
				node.remove_from_group(LEAVES)
		return
	node.set_meta(BLIND, [rooms, inside])
	node.add_to_group(LEAVES)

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

static func untag(node: Node3D) -> void:
	node.remove_meta(META)
	if node.is_in_group(LEAVES) and not node.has_meta(BLIND):
		node.remove_from_group(LEAVES)

static func roofed(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	var own: Array[String] = [room]
	var rooms := PackedStringArray(own)
	rooms.append_array(SidePieces.taken_off_with(catalogue, own))
	return rooms

static func follow(tree: SceneTree, room: String, standing: String = "") -> void:
	var here: String = room if standing.is_empty() else standing
	for leaf: Node in tree.get_nodes_in_group(LEAVES):
		var shown: bool = shows(leaf, here if leaf.has_meta(WayObject.LEAF_KIND) or leaf.has_meta(STANDING) else room, here)
		if (leaf as Node3D).visible != shown:
			(leaf as Node3D).visible = shown
