# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const WAYS: Array[String] = ["up", "down"]

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	var cache: Dictionary = {}
	var cut: int = 0
	var hidden: int = 0
	var lidless: int = 0
	var lidded_none: PackedStringArray = []
	var open_holes: PackedStringArray = []
	var told: PackedStringArray = []
	for id: String in map.room_table.ids():
		for direction: String in WAYS:
			if not "DOOR" in map.room_table.exit_of(id, direction).get("flags", []):
				continue
			var way: Dictionary = RoomLayout.placed_ways(map, overlay, id, [], cache).get(direction, {})
			if not WayShape.shell_cut(way) or WayShape.arrow_only(way):
				continue
			cut += 1
			var view: MapRoomView = built(map, overlay, id, false)
			await process_frame
			if str(WayLid.lid_of(view, direction).get("leaf", "")) == "none":
				lidless += 1
				if leaves(view, direction) > 0:
					lidded_none.append("%s %s" % [id, direction])
			elif view.anchors.has("exit:" + direction) and leaves(view, direction) == 0 and not bridged(map, id, direction):
				open_holes.append("%s %s" % [id, direction])
			view.free()
			if not KnownWays.secret_of(map, id, direction):
				continue
			view = built(map, overlay, id, true)
			await process_frame
			if policy.way_unknown(map, id, direction):
				hidden += 1
				if leaves(view, direction) > 0:
					told.append("%s %s" % [id, direction])
			view.free()
	policy.configure(map, {}, false)
	print("shell_lid_smoke: %d doors up or down through cut rock, %d hidden, %d with no lid by their record; without a door %d, telling %d"
		% [cut, hidden, lidless, open_holes.size(), told.size()])
	check(lidded_none.is_empty(), "a way whose record says it has no lid hangs none: %d do" % lidded_none.size())
	check(cut > 0, "the map has doors up and down through cut rock")
	check(open_holes.is_empty(), "every one is drawn with its door: %d are not, e.g. %s" % [open_holes.size(), open_holes.slice(0, 8)])
	check(told.is_empty(), "a way not found hangs no leaf: %d do" % told.size())
	end_test(0)

func built(map: MapCatalogue, overlay: MapOverlay, id: String, discovery: bool) -> MapRoomView:
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, discovery)
	if discovery:
		policy.visit(id)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	view.transform = RectIndex.room_transform(map.layout, id, map.layout.frame_of(id))
	return view

func bridged(map: MapCatalogue, id: String, direction: String) -> bool:
	return direction == "up" and map.layout.is_bridge(KnownWays.far_end(map, id, "up", DiscoveryPolicy.of(map)))

func leaves(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	var hatch: Node = view.get_node_or_null(RoomExits.HATCH + direction)
	if hatch != null:
		for piece: Node in hatch.find_children("*", "MeshInstance3D", true, false):
			count += int(Door.of(piece as MeshInstance3D) != null)
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			count += WayObject.hung_leaves(way).size()
	return count
