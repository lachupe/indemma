# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const HOUSE := "110385"
const YARD := "110311"
const GATE := "110311:east|110385:west"
const TOLERANCE := 0.01

var failed := false
var map: MapCatalogue
var overlay: MapOverlay
var buildings := BuildingIndex.new()

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var loaded := open_baked_parts(MapSource.require())
	if loaded.has("error"):
		check(false, str(loaded["error"]))
		end_test(1)
		return
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	buildings.configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	DiscoveryPolicy.of(map).configure(map, {}, false)
	var plan := WholeHouse.plan_of(map, HOUSE)
	if plan.is_empty():
		check(false, "the barn has its own wall plan")
		end_test(1)
		return
	var plane := RectIndex.room_transform(map.layout, HOUSE, map.layout.frame_of(HOUSE)).origin.x - BuildingIndex.reach_of(TypedRead.arr(plan, "body"), Vector3.LEFT)
	var seat := plane + HouseKitCrown.PROUD * BuildingIndex.drawn_at(plan)
	for listed: bool in [false, true]:
		for room: String in [YARD, HOUSE]:
			check_gate(room, listed, seat)
			await process_frame
	end_test(1 if failed else 0)

func check_gate(room: String, listed: bool, seat: float) -> void:
	var view := MapRoomView.new()
	view.placed_in = map.layout.frame_of(room)
	root.add_child(view)
	if listed:
		view.build_front(map, overlay, room, buildings, PackedStringArray([GATE + (" a" if room == YARD else " b")]))
	else:
		view.build_map_room(map, overlay, room, buildings)
	view.transform = RectIndex.room_transform(map.layout, room, view.placed_in)
	var count := 0
	var where := "%s, listed %s" % [room, listed]
	for way: WayObject in WayObject.of_view(view):
		if TypedRead.text(way.row, "key") != GATE:
			continue
		way.reseat()
		way.unstretch(RectIndex.shape_back_of(map.layout, room))
		way.draw_state(false, true)
		var leaf := way.get_node_or_null(NodePath(WayObject.LEAF_NODE)) as Node3D
		if leaf == null:
			continue
		count += 1
		check_eq(way.standing_in, room == HOUSE, where + ": only the house needs a stand-in")
		check(absf(leaf.global_position.x - seat) <= TOLERANCE, where + ": the moving gate sits on the house wall plane")
		check(not WayObject.hung_leaves(leaf).is_empty(), where + ": the gate has moving boards")
		for item: Node in leaf.find_children("*", "CollisionShape3D", true, false):
			var shape := item as CollisionShape3D
			var depth := TypedRead.num(TypedRead.dict(way.row, "opening"), "depth")
			check(absf(shape.global_position.x - seat) <= depth * 0.5, where + ": the collider stays in the opening")
		way.draw_state(true, true)
		check(way.stands_open(), where + ": the seated gate still opens")
	check_eq(count, 1, where + ": one shared gate")
	view.free()
