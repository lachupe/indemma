# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const DRESSING: Array[String] = ["InlaySlab", "InlayRecess"]
const ROCK_LOOKS: Array[String] = ["inlay", "rockdoor"]

var map: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	var shell: TileStore = TileStore.of(map)
	var held: int = 0
	var doubled: PackedStringArray = []
	var telling: PackedStringArray = []
	var others: int = 0
	var others_telling: PackedStringArray = []
	var behind: PackedStringArray = []
	var rows := WayRecords.sides(map)
	for key: String in rows:
		var row := TypedRead.dict(rows, key)
		var found_rock: bool = TypedRead.text(TypedRead.dict(row, "leaf"), "found_leaf") == "rock"
		var rock_look: bool = TypedRead.text(TypedRead.dict(row, "leaf"), "kind") in ROCK_LOOKS
		if not found_rock and not rock_look:
			continue
		var faces := TypedRead.dict(row, "faces")
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			if not WayObject.hangs_leaf(row, f) or not map.room_table.has(room):
				continue
			var secret: bool = KnownWays.secret_of(map, room, direction)
			if not secret and not rock_look:
				continue
			var shelled: bool = secret and not shell.door_leaf(room, direction).is_empty()
			var named := "%s %s" % [room, direction]
			policy.configure(map, {}, true)
			policy.visit(room)
			var view: MapRoomView = built(room)
			await process_frame
			if policy.way_unknown(map, room, direction) and dressing(view, direction) > 0:
				if shelled:
					telling.append(named)
				elif DiscoveryPolicy.face_conceals(face):
					others_telling.append(named)
					for way: WayObject in WayObject.of_view(view):
						if way.direction() == direction:
							for piece: Node in way.find_children("Inlay*", "MeshInstance3D", true, false):
								print("PROBE %s %s shown=%s kind=%s piece=%s visible=%s face=%s" % [named, way.row.get("key", ""), way.shown, way.leaf_kind(), piece.name, (piece as Node3D).is_visible_in_tree(), JSON.stringify(face).left(500)])
			policy.learn(room, direction)
			await process_frame
			var stands: int = dressing(view, direction)
			if shelled:
				held += 1
				if stands > 0 or leaves(view, direction) != 2:
					doubled.append("%s: %d leaves, %d more pieces" % [named, leaves(view, direction), stands])
			elif leaves(view, direction) > 0:
				others += 1
			if recesses(view, direction) > 0 and not map.layout.beside(room, Grid.SIDES.find(direction)).is_empty():
				behind.append(named)
			view.free()
	policy.configure(map, {}, false)
	print("rock_door_leaves_smoke: %d found rock doors in a doorway the rock holds, with more than their two leaves %d; telling before found %d"
		% [held, doubled.size(), telling.size()])
	print("rock_door_leaves_smoke: %d other rock faces; with a dark box where a room stands behind %d, concealing yet hung before found %d"
		% [others, behind.size(), others_telling.size()])
	check(held > 0, "the map has found rock doors in doorways of the rock")
	check(doubled.is_empty(), "such a door is its two leaves and nothing else: %d are not, e.g. %s" % [doubled.size(), doubled.slice(0, 8)])
	check(telling.is_empty(), "in such a doorway a way not found hangs no rock face and no dark opening: %d do" % telling.size())
	check(behind.is_empty(), "no rock door stands a dark opening before a real room: %d do, e.g. %s" % [behind.size(), behind.slice(0, 8)])
	check(others_telling.is_empty(), "a face that conceals its door hangs nothing before it is found: %d do" % others_telling.size())
	end_test(0)

func built(room: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, room)
	view.transform = RectIndex.room_transform(map.layout, room, map.layout.frame_of(room))
	return view

func leaves(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			count += WayObject.hung_leaves(way).size()
	return count

func recesses(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			count += way.find_children("InlayRecess*", "MeshInstance3D", true, false).size()
	return count

func dressing(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		for named: String in DRESSING:
			count += way.find_children(named + "*", "MeshInstance3D", true, false).size()
	return count
