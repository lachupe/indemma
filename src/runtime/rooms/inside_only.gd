class_name InsideOnly
extends RefCounted
const LapSpy_inside_only = preload("res://tools/lap_spy.gd")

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
	LapSpy_inside_only.lap("inside_only:18")
	if catalogue == null or catalogue.layout == null:
		LapSpy_inside_only.lap("inside_only:19")
		return null
	LapSpy_inside_only.lap("inside_only:20")
	var far := ""
	LapSpy_inside_only.lap("inside_only:21")
	var exits := false
	LapSpy_inside_only.lap("inside_only:22")
	if way in BakedEdges.VERTICAL:
		LapSpy_inside_only.lap("inside_only:23")
		if not BakedEdges.stands(catalogue):
			LapSpy_inside_only.lap("inside_only:24")
			return null
		LapSpy_inside_only.lap("inside_only:25")
		var edges := BakedEdges.of(catalogue)
		LapSpy_inside_only.lap("inside_only:26")
		var edge := edges.record(room, way) if edges != null else null
		LapSpy_inside_only.lap("inside_only:27")
		if edge == null or edge.door.is_empty() or edge.portal.is_empty():
			LapSpy_inside_only.lap("inside_only:28")
			return null
		LapSpy_inside_only.lap("inside_only:29")
		far = edge.b if room == edge.a else edge.a
		LapSpy_inside_only.lap("inside_only:30")
		exits = edge.exit_a if room == edge.a else edge.exit_b
	else:
		LapSpy_inside_only.lap("inside_only:32")
		var face := HouseDoor.own_face(catalogue, room, way)
		LapSpy_inside_only.lap("inside_only:33")
		exits = TypedRead.flag(face, "exit")
		LapSpy_inside_only.lap("inside_only:34")
		far = TypedRead.text(face, "far")
	LapSpy_inside_only.lap("inside_only:35")
	return between(catalogue.layout, room, way, far, exits)

static func between(map: MapLayout, room: String, way: String, far: String, exits: bool = true) -> InsideOnly:
	LapSpy_inside_only.lap("inside_only:38")
	if far.is_empty() or map.space_of(room) == map.space_of(far):
		LapSpy_inside_only.lap("inside_only:39")
		return null
	LapSpy_inside_only.lap("inside_only:40")
	if not SpaceSchema.door_only(map.space(map.space_of(room))) and not SpaceSchema.door_only(map.space(map.space_of(far))):
		LapSpy_inside_only.lap("inside_only:41")
		return null
	LapSpy_inside_only.lap("inside_only:42")
	var face := InsideOnly.new()
	LapSpy_inside_only.lap("inside_only:43")
	face.layout = map
	LapSpy_inside_only.lap("inside_only:44")
	face.owner = room
	LapSpy_inside_only.lap("inside_only:45")
	face.direction = way
	LapSpy_inside_only.lap("inside_only:46")
	face.has_exit = exits
	LapSpy_inside_only.lap("inside_only:47")
	return face

func behind(room: String) -> bool:
	LapSpy_inside_only.lap("inside_only:50")
	if not has_exit:
		LapSpy_inside_only.lap("inside_only:51")
		return true
	LapSpy_inside_only.lap("inside_only:52")
	if room == owner or room.is_empty():
		LapSpy_inside_only.lap("inside_only:53")
		return false
	LapSpy_inside_only.lap("inside_only:54")
	if layout.frame_of(room) != layout.frame_of(owner):
		LapSpy_inside_only.lap("inside_only:55")
		return true
	LapSpy_inside_only.lap("inside_only:56")
	if direction in BakedEdges.VERTICAL:
		LapSpy_inside_only.lap("inside_only:57")
		var rise := layout.storey_of(room) - layout.storey_of(owner)
		LapSpy_inside_only.lap("inside_only:58")
		return rise > 0 if direction == "up" else rise < 0
	LapSpy_inside_only.lap("inside_only:59")
	var side := Grid.SIDES.find(direction)
	LapSpy_inside_only.lap("inside_only:60")
	if side < 0:
		LapSpy_inside_only.lap("inside_only:61")
		return false
	LapSpy_inside_only.lap("inside_only:62")
	var step := Grid.OFFSETS[side]
	LapSpy_inside_only.lap("inside_only:63")
	var rect := layout.rect_of(owner)
	LapSpy_inside_only.lap("inside_only:64")
	var offset := layout.centre_of(room) - rect.get_center()
	LapSpy_inside_only.lap("inside_only:65")
	return offset.dot(Vector2(step.x, step.y)) >= rect.size[side % 2] * 0.5

static func face_exit(node: Node3D, catalogue: MapCatalogue, room: String, way: String) -> void:
	LapSpy_inside_only.lap("inside_only:68")
	var face := of_exit(catalogue, room, way)
	LapSpy_inside_only.lap("inside_only:69")
	if face != null:
		LapSpy_inside_only.lap("inside_only:70")
		node.set_meta(FACING, face)
		LapSpy_inside_only.lap("inside_only:71")
		join(node)

static func shows(node: Node, room: String, standing: String = "", undrawn: Callable = Callable()) -> bool:
	LapSpy_inside_only.lap("inside_only:74")
	var here := room if standing.is_empty() else standing
	LapSpy_inside_only.lap("inside_only:75")
	var behind_face := node.has_meta(FACING) and (node.get_meta(FACING) as InsideOnly).behind(here)
	LapSpy_inside_only.lap("inside_only:76")
	if node.has_meta(BLIND):
		LapSpy_inside_only.lap("inside_only:77")
		var held: Array = node.get_meta(BLIND)
		LapSpy_inside_only.lap("inside_only:78")
		if (behind_face or here in (held[0] as PackedStringArray)) != bool(held[1]):
			LapSpy_inside_only.lap("inside_only:79")
			return false
	elif behind_face:
		LapSpy_inside_only.lap("inside_only:81")
		return false
	LapSpy_inside_only.lap("inside_only:82")
	if not node.has_meta(META) or room in (node.get_meta(META) as PackedStringArray):
		LapSpy_inside_only.lap("inside_only:83")
		return true
	LapSpy_inside_only.lap("inside_only:84")
	if not node.has_meta(WALL) or not undrawn.is_valid():
		LapSpy_inside_only.lap("inside_only:85")
		return false
	LapSpy_inside_only.lap("inside_only:86")
	var holed: bool = undrawn.call(node.get_meta(WALL))
	LapSpy_inside_only.lap("inside_only:87")
	return holed

static func join(node: Node) -> void:
	LapSpy_inside_only.lap("inside_only:90")
	node.add_to_group(LEAVES)
	LapSpy_inside_only.lap("inside_only:91")
	look_again(node)
	LapSpy_inside_only.lap("inside_only:92")
	var back: Callable = look_again.bind(node)
	LapSpy_inside_only.lap("inside_only:93")
	if not node.tree_entered.is_connected(back):
		LapSpy_inside_only.lap("inside_only:94")
		node.tree_entered.connect(back)

static func look_again(node: Node) -> void:
	LapSpy_inside_only.lap("inside_only:97")
	if node.is_in_group(LEAVES):
		LapSpy_inside_only.lap("inside_only:98")
		node.add_to_group(CHANGED)

static func blind(node: Node3D, rooms: PackedStringArray, inside: bool, facing: InsideOnly = null) -> void:
	LapSpy_inside_only.lap("inside_only:101")
	if facing != null:
		LapSpy_inside_only.lap("inside_only:102")
		node.set_meta(FACING, facing)
	LapSpy_inside_only.lap("inside_only:103")
	if rooms.is_empty() and facing == null:
		LapSpy_inside_only.lap("inside_only:104")
		if node.has_meta(BLIND):
			LapSpy_inside_only.lap("inside_only:105")
			node.remove_meta(BLIND)
			LapSpy_inside_only.lap("inside_only:106")
			if not node.has_meta(FACING):
				LapSpy_inside_only.lap("inside_only:107")
				node.visible = true
			LapSpy_inside_only.lap("inside_only:108")
			if not node.has_meta(META) and not node.has_meta(FACING):
				LapSpy_inside_only.lap("inside_only:109")
				node.remove_from_group(LEAVES)
			LapSpy_inside_only.lap("inside_only:110")
			look_again(node)
		LapSpy_inside_only.lap("inside_only:111")
		return
	LapSpy_inside_only.lap("inside_only:112")
	node.set_meta(BLIND, [rooms, inside])
	LapSpy_inside_only.lap("inside_only:113")
	join(node)

static func tag_leaves(view: MapRoomView, side: int) -> void:
	LapSpy_inside_only.lap("inside_only:116")
	var walled: PackedStringArray = view.room_build.inside_only(view.id, side) if view.room_build != null else PackedStringArray()
	LapSpy_inside_only.lap("inside_only:117")
	var edge_rooms: PackedStringArray = view.room_build.wall_rooms(view.id, side) if not walled.is_empty() else PackedStringArray()
	LapSpy_inside_only.lap("inside_only:118")
	for way: WayObject in WayObject.of_view(view):
		LapSpy_inside_only.lap("inside_only:119")
		if way.direction() == Grid.SIDES[side]:
			LapSpy_inside_only.lap("inside_only:120")
			var seen: PackedStringArray = viewers(way.row, way.face, walled, roofed(view.catalogue_of(), view.id),
					stands_elsewhere(view.catalogue_of(), way.row))
			LapSpy_inside_only.lap("inside_only:122")
			tag(way, seen)
			LapSpy_inside_only.lap("inside_only:123")
			if not WayObject.behind_model(way.row, way.face):
				LapSpy_inside_only.lap("inside_only:124")
				mark_leaf(way, seen, walled, edge_rooms)

static func mark_leaf(leaf: Node, seen: PackedStringArray, walled: PackedStringArray, edge_rooms: PackedStringArray) -> void:
	LapSpy_inside_only.lap("inside_only:127")
	if not walled.is_empty() and seen == walled and not edge_rooms.is_empty():
		LapSpy_inside_only.lap("inside_only:128")
		leaf.set_meta(WALL, edge_rooms)
		LapSpy_inside_only.lap("inside_only:129")
		look_again(leaf)

static func viewers(row: Dictionary, face: String, walled: PackedStringArray, own_house: PackedStringArray,
		elsewhere: bool = false) -> PackedStringArray:
	LapSpy_inside_only.lap("inside_only:133")
	if WayObject.behind_model(row, face):
		LapSpy_inside_only.lap("inside_only:134")
		return own_house
	LapSpy_inside_only.lap("inside_only:135")
	return PackedStringArray() if WayObject.on_model(row, face) and not elsewhere else walled

static func stands_elsewhere(catalogue: MapCatalogue, row: Dictionary) -> bool:
	LapSpy_inside_only.lap("inside_only:138")
	var beside := WayObject.face_rooms(row)
	LapSpy_inside_only.lap("inside_only:139")
	var judged := false
	LapSpy_inside_only.lap("inside_only:140")
	for side: Variant in TypedRead.dict(row, "faces").values():
		LapSpy_inside_only.lap("inside_only:141")
		var wall := TypedRead.text(TypedRead.dict_of(side), "wall")
		LapSpy_inside_only.lap("inside_only:142")
		if not wall.begins_with("model:"):
			LapSpy_inside_only.lap("inside_only:143")
			continue
		LapSpy_inside_only.lap("inside_only:144")
		var members := SpaceRead.members_of(catalogue.layout, StringName(wall.trim_prefix("model:")))
		LapSpy_inside_only.lap("inside_only:145")
		if members.is_empty():
			LapSpy_inside_only.lap("inside_only:146")
			continue
		LapSpy_inside_only.lap("inside_only:147")
		var house := TypedRead.dict(TypedRead.dict(BuildingIndex.cluster_of(catalogue, str(members[0])), "roof"), "house")
		LapSpy_inside_only.lap("inside_only:148")
		if beside.any(func(room: String) -> bool: return MapRoof.stood_on(house, room)):
			LapSpy_inside_only.lap("inside_only:149")
			return false
		LapSpy_inside_only.lap("inside_only:150")
		judged = true
	LapSpy_inside_only.lap("inside_only:151")
	return judged

static func tag(node: Node3D, rooms: PackedStringArray) -> void:
	LapSpy_inside_only.lap("inside_only:154")
	if rooms.is_empty():
		LapSpy_inside_only.lap("inside_only:155")
		return
	LapSpy_inside_only.lap("inside_only:156")
	node.set_meta(META, rooms)
	LapSpy_inside_only.lap("inside_only:157")
	join(node)

static func untag(node: Node3D) -> void:
	LapSpy_inside_only.lap("inside_only:160")
	node.remove_meta(META)
	LapSpy_inside_only.lap("inside_only:161")
	if node.is_in_group(LEAVES) and not node.has_meta(BLIND) and not node.has_meta(FACING):
		LapSpy_inside_only.lap("inside_only:162")
		node.remove_from_group(LEAVES)
	LapSpy_inside_only.lap("inside_only:163")
	look_again(node)

static func roofed(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	LapSpy_inside_only.lap("inside_only:166")
	var own: Array[String] = [room]
	LapSpy_inside_only.lap("inside_only:167")
	var rooms := PackedStringArray(own)
	LapSpy_inside_only.lap("inside_only:168")
	rooms.append_array(SidePieces.taken_off_with(catalogue, own))
	LapSpy_inside_only.lap("inside_only:169")
	return rooms

static func follow(tree: SceneTree, room: String, standing: String = "", undrawn: Callable = Callable(), whole: bool = true) -> void:
	LapSpy_inside_only.lap("inside_only:172")
	var here: String = room if standing.is_empty() else standing
	LapSpy_inside_only.lap("inside_only:173")
	var changed: Array[Node] = tree.get_nodes_in_group(CHANGED)
	LapSpy_inside_only.lap("inside_only:174")
	for leaf: Node in changed:
		LapSpy_inside_only.lap("inside_only:175")
		leaf.remove_from_group(CHANGED)
	LapSpy_inside_only.lap("inside_only:176")
	var judged: Array[Node] = tree.get_nodes_in_group(LEAVES) if whole else changed
	LapSpy_inside_only.lap("inside_only:177")
	for leaf: Node in judged:
		LapSpy_inside_only.lap("inside_only:178")
		if not leaf.is_in_group(LEAVES):
			LapSpy_inside_only.lap("inside_only:179")
			continue
		LapSpy_inside_only.lap("inside_only:180")
		var shown: bool = shows(leaf, here if leaf.has_meta(WayObject.LEAF_KIND) or leaf.has_meta(STANDING) else room, here, undrawn)
		LapSpy_inside_only.lap("inside_only:181")
		if (leaf as Node3D).visible != shown:
			LapSpy_inside_only.lap("inside_only:182")
			(leaf as Node3D).visible = shown
