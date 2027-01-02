# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const HOUSE := "110385"
const YARD := "110311"
const GATE := "110311:east|110385:west"
const TOLERANCE := 0.01

var reveal: Vector2
var doorway: Vector2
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
	var centre := RectIndex.room_transform(map.layout, HOUSE, map.layout.frame_of(HOUSE)).origin
	var plane := centre.x - BuildingIndex.reach_of(TypedRead.arr(plan, "body"), Vector3.LEFT)
	reveal = Vector2(INF, -INF)
	for piece: Dictionary in TypedRead.arr(plan, "miniature_ground"):
		var key := TypedRead.text(piece, "key")
		if TypedRead.text(piece, "part") != "gate" or not key.begins_with("west/"):
			continue
		var origin := TypedRead.arr(piece, "origin")
		var size := TypedRead.arr(piece, "size")
		var x := centre.x + TypedRead.num_of(origin[0])
		var half := TypedRead.num_of(size[2]) * 0.5
		reveal.x = minf(reveal.x, x - half)
		reveal.y = maxf(reveal.y, x + half)
		if key.ends_with("/lintel"):
			doorway = Vector2(centre.z + TypedRead.num_of(origin[2]), TypedRead.num_of(size[0]))
	check(reveal.y > reveal.x and doorway.y > EntityView.BODY_WIDTH, "the plan supplies the reveal and lintel")
	var seat := plane + HouseKitCrown.PROUD * BuildingIndex.drawn_at(plan)
	for listed: bool in [false, true]:
		for room: String in [YARD, HOUSE]:
			check_gate(room, listed, seat)
			await process_frame
	check_fallback()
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
		check_boards(way, leaf, where, false)
	check_eq(count, 1, where + ": one shared gate")
	view.free()

func check_fallback() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	holder.transform = RectIndex.room_transform(map.layout, YARD, map.layout.frame_of(YARD))
	WayObject.hang_all(holder, YARD, map, overlay)
	var count := 0
	for way: WayObject in WayObject.of_view(holder):
		if TypedRead.text(way.row, "key") != GATE:
			continue
		way.unstretch(RectIndex.shape_back_of(map.layout, YARD))
		way.swing(false, false)
		var leaf := way.get_node_or_null(NodePath(WayObject.LEAF_NODE)) as Node3D
		if leaf != null:
			count += 1
			check_boards(way, leaf, "fallback", true)
	check_eq(count, 1, "the fallback draws one gate")
	holder.free()

func check_boards(way: WayObject, leaf: Node3D, where: String, needs_body: bool) -> void:
	way.swing(false, false)
	var boards := WayObject.hung_leaves(leaf)
	check(not boards.is_empty(), where + ": the gate has moving boards")
	var shut: Array[AABB] = []
	for board: MeshInstance3D in boards:
		var box := WayLid.leaf_bounds(board, board.global_transform)
		check(box.end.x >= reveal.x - TOLERANCE and box.position.x <= reveal.y + TOLERANCE, where + ": the closed board meets the built doorway")
		check(box.position.z <= doorway.x + TOLERANCE and box.end.z >= doorway.x - TOLERANCE, where + ": the closed board reaches the middle")
		shut.append(box)
	var bodies := leaf.find_children("*", "CollisionShape3D", true, false)
	if needs_body:
		check_eq(bodies.size(), 1, where + ": the fallback has one collider")
	for item: Node in bodies:
		var shape := item as CollisionShape3D
		var box := shape.shape as BoxShape3D
		check(box != null and not shape.disabled, where + ": a shut gate blocks the way")
		if box != null:
			var bounds := shape.global_transform * AABB(-box.size * 0.5, box.size)
			check(bounds.position.x >= reveal.x - TOLERANCE and bounds.end.x <= reveal.y + TOLERANCE, where + ": the collider fits inside the reveal")
			check(absf(bounds.get_center().z - doorway.x) <= TOLERANCE and absf(bounds.size.z - doorway.y) <= TOLERANCE, where + ": the collider spans the opening")
	way.swing(true, false)
	check(way.stands_open(), where + ": the gate opens")
	for item: Node in bodies:
		check((item as CollisionShape3D).disabled, where + ": the open gate releases the collider")
	for index: int in boards.size():
		var board := boards[index]
		var opened := WayLid.leaf_bounds(board, board.global_transform)
		var half := EntityView.BODY_WIDTH * 0.5
		check(opened.get_center().distance_to(shut[index].get_center()) > TOLERANCE, where + ": the board actually moved")
		check(opened.end.z <= doorway.x - half or opened.position.z >= doorway.x + half, where + ": the open board clears the walking line")
