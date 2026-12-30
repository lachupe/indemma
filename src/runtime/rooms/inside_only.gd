class_name InsideOnly
extends RefCounted

const META: StringName = &"inside_only"
const LEAVES: StringName = &"inside_only_leaves"
const CHANGED: StringName = &"inside_only_changed"
const STANDING: StringName = &"inside_only_standing"
const BLIND: StringName = &"inside_only_blind"
const FACING: StringName = &"inside_only_facing"
const WALL: StringName = &"inside_only_wall"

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
		var face := HouseDoor.entry_face(catalogue, room, way)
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
		node.set_meta(FACING, face)
		join(node)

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

static func join(node: Node) -> void:
	node.add_to_group(LEAVES)
	look_again(node)
	var back: Callable = look_again.bind(node)
	if not node.tree_entered.is_connected(back):
		node.tree_entered.connect(back)

static func look_again(node: Node) -> void:
	if node.is_in_group(LEAVES):
		node.add_to_group(CHANGED)

static func blind(node: Node3D, rooms: PackedStringArray, inside: bool, facing: InsideOnly = null) -> void:
	if facing != null:
		node.set_meta(FACING, facing)
	if rooms.is_empty() and facing == null:
		if node.has_meta(BLIND):
			node.remove_meta(BLIND)
			if not node.has_meta(FACING):
				node.visible = true
			if not node.has_meta(META) and not node.has_meta(FACING):
				node.remove_from_group(LEAVES)
			look_again(node)
		return
	node.set_meta(BLIND, [rooms, inside])
	join(node)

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
		leaf.set_meta(WALL, edge_rooms)
		look_again(leaf)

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
	node.set_meta(META, rooms)
	join(node)

static func untag(node: Node3D) -> void:
	node.remove_meta(META)
	if node.is_in_group(LEAVES) and not node.has_meta(BLIND) and not node.has_meta(FACING):
		node.remove_from_group(LEAVES)
	look_again(node)

static func roofed(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	var own: Array[String] = [room]
	var rooms := PackedStringArray(own)
	rooms.append_array(SidePieces.taken_off_with(catalogue, own))
	return rooms

static func follow(tree: SceneTree, room: String, standing: String = "", undrawn: Callable = Callable(), whole: bool = true) -> void:
	var here: String = room if standing.is_empty() else standing
	var changed: Array[Node] = tree.get_nodes_in_group(CHANGED)
	for leaf: Node in changed:
		leaf.remove_from_group(CHANGED)
	var judged: Array[Node] = tree.get_nodes_in_group(LEAVES) if whole else changed
	for leaf: Node in judged:
		if not leaf.is_in_group(LEAVES):
			continue
		var shown: bool = shows(leaf, here if leaf.has_meta(WayObject.LEAF_KIND) or leaf.has_meta(STANDING) else room, here, undrawn)
		if (leaf as Node3D).visible != shown:
			(leaf as Node3D).visible = shown
	compare(tree, room, here, undrawn, judged.size())

static var frames: int = 0
static var asked: int = 0
static var full: int = 0
static var wrong: int = 0

static func compare(tree: SceneTree, room: String, here: String, undrawn: Callable, count: int) -> void:
	frames += 1
	asked += count
	for leaf: Node in tree.get_nodes_in_group(LEAVES):
		full += 1
		var shown: bool = shows(leaf, here if leaf.has_meta(WayObject.LEAF_KIND) or leaf.has_meta(STANDING) else room, here, undrawn)
		if (leaf as Node3D).visible != shown:
			wrong += 1
			if wrong <= 60:
				print("LEAFDIFF room=%s here=%s should=%s wall=%s blind=%s facing=%s meta=%s kind=%s path=%s" % [room, here, shown, leaf.has_meta(WALL),
					leaf.has_meta(BLIND), leaf.has_meta(FACING), leaf.has_meta(META), leaf.has_meta(WayObject.LEAF_KIND), leaf.get_path()])
			(leaf as Node3D).visible = shown
	if frames % 500 == 0:
		print("LEAVES frames=%d judged=%d full=%d wrong=%d" % [frames, asked, full, wrong])
