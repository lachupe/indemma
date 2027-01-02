# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const MOUTHS_WANTED: int = 3
const ROOMS_TRIED: int = 60

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var uppers: Array[String] = panels_of(map)
	if uppers.is_empty():
		skip("no door down of the baked map has a sliding panel for its leaf yet (FIX.2572)")
		return
	print("sliding_panel_map_smoke: panels down from %s" % [uppers])
	for upper: String in uppers:
		await panel_drawn(map, overlay, policy, upper)
	policy.configure(map, {}, false)
	await other_deep_ways_keep_their_mouth(map, overlay, policy)
	end_test(0)

func panels_of(map: MapCatalogue) -> Array[String]:
	var found: Array[String] = []
	for id: String in map.room_table.ids():
		if SlidingPanel.draws(BakedEdges.lid_on(map, id, "down")):
			found.append(id)
	return found

func panel_drawn(map: MapCatalogue, overlay: MapOverlay, policy: DiscoveryPolicy, upper: String) -> void:
	var lower: String = BakedRooms.exit_word(map, upper, "down", "far_end")
	var pair: Dictionary[String, String] = {upper: "down", lower: "up"}
	var heights: Array[float] = []
	for id: String in pair:
		check(SlidingPanel.draws(BakedEdges.lid_on(map, id, pair[id])), "the door %s of %s has the panel for its leaf" % [pair[id], id])
		var held: bool = WayRecords.of(map).anchor_of(id, pair[id]).has(WayShape.PANEL)
		check(held, "the way %s of %s, whose door is a sliding panel, has the panel's place in its record" % [pair[id], id])
		if not held:
			return
	for id: String in pair:
		policy.configure(map, {}, false)
		var view: MapRoomView = built(map, overlay, id)
		await process_frame
		heights.append(found_from(view, id, pair[id]))
		view.free()
	check(absf(heights[0] - heights[1]) < 0.01, "both rooms draw the leaf at one height: %s" % [heights])
	policy.configure(map, {}, true)
	policy.visit(upper)
	var unfound: MapRoomView = built(map, overlay, upper)
	await process_frame
	check(policy.way_unknown(map, upper, "down"), "in Discovery mode the panel is not known at first")
	check(WayLid.door_leaves(unfound, "down").is_empty() and mouths(unfound) == 0, "not found, it shows no leaf and no opening in the bed")
	unfound.free()

func other_deep_ways_keep_their_mouth(map: MapCatalogue, overlay: MapOverlay, policy: DiscoveryPolicy) -> void:
	var ringed: Array[String] = []
	var tried: int = 0
	for id: String in map.room_table.ids():
		if ringed.size() >= MOUTHS_WANTED or tried >= ROOMS_TRIED:
			break
		var anchor: Dictionary = WayRecords.of(map).anchor_of(id, "down")
		var far: String = KnownWays.far_end(map, id, "down", policy)
		if anchor.is_empty() or anchor.has(WayShape.PANEL) or not map.layout.room_table.has(far) \
				or map.layout.ground.stand_height(id) - map.layout.ground.stand_height(far) <= WayShape.stair_most():
			continue
		tried += 1
		var view: MapRoomView = built(map, overlay, id)
		await process_frame
		if mouths(view) > 0:
			ringed.append(id)
		view.free()
	print("sliding_panel_map_smoke: deep ways down without a panel that keep their dark ring: %s, of %d built" % [ringed, tried])
	check(not ringed.is_empty(), "a deep way down that is no panel keeps the dark ring on the ground over it")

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
