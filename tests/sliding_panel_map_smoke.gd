# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const PAIR: Dictionary[String, String] = {"13386": "down", "13387": "up"}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	for id: String in PAIR:
		if not (WayRecords.of(map).anchor_of(id, PAIR[id])).has(WayShape.PANEL):
			skip("the baked map holds no sliding panel at %s yet (FIX.2572)" % id)
			return
	var heights: Array[float] = []
	for id: String in PAIR:
		policy.configure(map, {}, false)
		var view: MapRoomView = built(map, overlay, id)
		await process_frame
		heights.append(found_from(view, id, PAIR[id]))
		view.free()
	check(absf(heights[0] - heights[1]) < 0.01, "both rooms draw the leaf at one height: %s" % [heights])
	policy.configure(map, {}, true)
	policy.visit("13386")
	var unfound: MapRoomView = built(map, overlay, "13386")
	await process_frame
	check(policy.way_unknown(map, "13386", "down"), "in Discovery mode the panel is not known at first")
	check(WayLid.door_leaves(unfound, "down").is_empty() and mouths(unfound) == 0, "not found, it shows no leaf and no opening in the bed")
	unfound.free()
	policy.configure(map, {}, false)
	end_test(0)

func built(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	view.transform = RectIndex.room_transform(map.layout, id, map.layout.frame_of(id))
	return view

func mouths(view: MapRoomView) -> int:
	return view.find_children("Mouth", "Node3D", true, false).filter(func(node: Node) -> bool: return str(node.get_meta(&"way_direction", "")) == "down").size()

func found_from(view: MapRoomView, id: String, direction: String) -> float:
	var hatch: Node = view.get_node_or_null(RoomExits.HATCH + direction)
	check(hatch != null, "room %s has its hatch %s" % [id, direction])
	if hatch == null:
		return NAN
	var pieces: Array[Node] = hatch.find_children("*", "MeshInstance3D", true, false)
	check(pieces.size() == 1, "room %s draws the one leaf and no rails: %d pieces" % [id, pieces.size()])
	check(mouths(view) == 0, "room %s draws no dark opening with stones over the water" % id)
	var leaves: Array[MeshInstance3D] = WayLid.door_leaves(view, direction)
	if leaves.size() != 1:
		check(false, "room %s has one door leaf %s" % [id, direction])
		return NAN
	var leaf: MeshInstance3D = leaves[0]
	var shut: Vector3 = leaf.global_position
	if direction == "down":
		var surface: float = view.to_global(Vector3.UP * DrawnGround.in_room(view, WayShape.point(view.anchors["exit:down"]))).y
		check(shut.y < surface - 0.5, "the leaf lies on the bed at %.2f, under the surface at %.2f" % [shut.y, surface])
	WayLid.set_door_open(view, direction, true, false)
	var moved: Vector3 = leaf.global_position - shut
	check(moved.x > 2.2 and is_zero_approx(moved.y) and is_zero_approx(moved.z), "room %s: it slides east: %s" % [id, moved])
	WayLid.set_door_open(view, direction, false, false)
	return shut.y
