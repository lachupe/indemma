# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const DRESSING: Array[String] = ["InlaySlab", "InlayRecess"]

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
	var behind: PackedStringArray = []
	var rows := WayRecords.sides(map)
	for key: String in rows:
		var row := TypedRead.dict(rows, key)
		if TypedRead.text(TypedRead.dict(row, "leaf"), "found_leaf") != "rock":
			continue
		var faces := TypedRead.dict(row, "faces")
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			if not WayObject.hangs_leaf(row, f) or not map.room_table.has(room) or not KnownWays.secret_of(map, room, direction):
				continue
			var shelled: bool = not shell.door_leaf(room, direction).is_empty()
			var named := "%s %s" % [room, direction]
			policy.configure(map, {}, true)
			policy.visit(room)
			var view: MapRoomView = built(room)
			await process_frame
			if policy.way_unknown(map, room, direction) and dressing(view, direction) > 0:
				telling.append(named)
				for way: WayObject in WayObject.of_view(view):
					if way.direction() == direction:
						for found: Node in way.find_children("Inlay*", "MeshInstance3D", true, false):
							print("probe: %s %s shown %s shelled %s back %s" % [named, found.name, (found as Node3D).is_visible_in_tree(), shelled,
								map.layout.beside(room, Grid.SIDES.find(direction))])
			policy.learn(room, direction)
			await process_frame
			var stands: int = dressing(view, direction)
			if shelled:
				held += 1
				if stands > 0 or leaves(view, direction) != 2:
					doubled.append("%s: %d leaves, %d more pieces" % [named, leaves(view, direction), stands])
			elif leaves(view, direction) > 0:
				others += 1
				if view.find_child("InlayRecess", true, false) != null \
						and not map.layout.beside(room, Grid.SIDES.find(direction)).is_empty():
					behind.append(named)
			view.free()
	policy.configure(map, {}, false)
	print("rock_door_leaves_smoke: %d found rock doors in a doorway the rock holds, with more than their two leaves %d; telling before found %d"
		% [held, doubled.size(), telling.size()])
	print("rock_door_leaves_smoke: %d others, with a dark box where a room stands behind %d, e.g. %s" % [others, behind.size(), behind.slice(0, 20)])
	check(held > 0, "the map has found rock doors in doorways of the rock")
	check(doubled.is_empty(), "such a door is its two leaves and nothing else: %d are not, e.g. %s" % [doubled.size(), doubled.slice(0, 8)])
	check(telling.is_empty(), "a way not found hangs no rock face and no dark opening: %d do" % telling.size())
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

func dressing(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		for named: String in DRESSING:
			count += way.find_children(named + "*", "MeshInstance3D", true, false).size()
	return count
