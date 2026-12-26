# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const TOWER_ROOM: String = "117641"
const GATE: String = "120219"
const EAVES: float = 1.3
const MODEL_REACH: float = 2.5
const OPEN_MOST: float = 0.9
const OPEN_SLACK: float = 0.5

enum Stand {INSIDE, OUTSIDE, EITHER}

var failed: bool = false
var app: MapExplorer
var tower_id: StringName
var hidden_walls_drawn: PackedStringArray = []
var outer_walls_missing: PackedStringArray = []

func settle_scene() -> void:
	if await settle_window(app.window):
		return
	check(false, "The window settled")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	check(OverlaySchema.space_error({"model": "res://assets/nature/fantasytown/watermill.glb"}).is_empty()
		and not OverlaySchema.space_error({"model": "res://assets/no/such.glb"}).is_empty(), "A space's `model` is the res:// path of a .glb the project has")
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var layout: MapLayout = app.catalogue.layout
	tower_id = space_holding(layout, TOWER_ROOM)
	await tower_checks(layout)
	await walls_follow(tower_id, GATE, TOWER_ROOM)
	await decaying_tower_checks(layout)
	await walls_follow(space_holding(layout, "mume:1064925"), "117943", "117950")
	await trunk_checks(layout)
	if not failed:
		print("PASS: a space's model stands over its rooms and comes off while the body is inside")
	end_test(1 if failed else 0)

func inner_walls(space: StringName) -> Vector2i:
	var under: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space)
	var found := Vector2i.ZERO
	hidden_walls_drawn.clear()
	outer_walls_missing.clear()
	if under == null:
		return found
	var walls: Dictionary[StringName, Array] = {}
	for tile: Vector4i in app.window.sides.built:
		for holder: Node in app.window.sides.built[tile].get_children():
			var rooms: PackedStringArray = holder.get_meta("rooms", PackedStringArray())
			if Array(rooms).any(func(room: String) -> bool: return room in under.wanted):
				walls.get_or_add(holder.name, []).append(holder)
				found += Vector2i(1, 1 if is_wall_drawn(holder as Node3D) else 0)
	for wall: StringName in walls:
		var stands: Stand = stand_of(under, walls[wall])
		if stands == Stand.INSIDE and walls[wall].any(is_wall_drawn):
			hidden_walls_drawn.append(wall)
		elif stands == Stand.OUTSIDE and not walls[wall].all(is_wall_drawn):
			outer_walls_missing.append(wall)
	return found

func is_wall_drawn(holder: Node3D) -> bool:
	return holder.is_visible_in_tree() and holder.get_children().any(func(layer: Node) -> bool:
		var multi: MultiMesh = (layer as MultiMeshInstance3D).multimesh if layer is MultiMeshInstance3D else null
		return (layer as Node3D).visible and multi != null and multi.instance_count > 0 and multi.visible_instance_count != 0)

func stand_of(under: LocalSpaceRoot, holders: Array) -> Stand:
	var rooms: PackedStringArray = (holders[0] as Node3D).get_meta("rooms")
	var own: Array = Array(rooms).filter(func(room: String) -> bool: return room in under.wanted)
	var upstairs: bool = own.any(func(room: String) -> bool: return RectIndex.authored_cell(app.catalogue.layout, room).z != 0)
	var way_in: bool = app.catalogue.layout.portals_of(under.space).any(func(portal: Dictionary) -> bool:
		return "_%s_%s" % [portal["room"], portal["dir"]] in str((holders[0] as Node3D).name))
	if under.shell == null or upstairs or way_in or (rooms.size() > 1 and own.size() == rooms.size()):
		return Stand.INSIDE
	var ends: PackedVector3Array = []
	for holder: Node3D in holders:
		for end: Vector3 in holder.get_meta("plane_span", []):
			ends.append(holder.global_transform * end)
	if ends.is_empty():
		return Stand.EITHER
	var open: float = open_stretch(under.shell.global_transform * under.shell.extent, ends)
	if absf(open - OPEN_MOST) < OPEN_SLACK:
		return Stand.EITHER
	return Stand.INSIDE if open < OPEN_MOST else Stand.OUTSIDE

func open_stretch(model: AABB, ends: PackedVector3Array) -> float:
	var along: int = Vector3.AXIS_X if absf(ends[1].x - ends[0].x) > absf(ends[1].z - ends[0].z) else Vector3.AXIS_Z
	var across: int = Vector3.AXIS_Z if along == Vector3.AXIS_X else Vector3.AXIS_X
	var first: float = ends[0][along]
	var last: float = first
	for end: Vector3 in ends:
		first = minf(first, end[along])
		last = maxf(last, end[along])
	var off: float = maxf(model.position[across] - ends[0][across], ends[0][across] - model.end[across])
	if off > MODEL_REACH or model.end[along] <= first or model.position[along] >= last:
		return last - first
	return maxf(model.position[along] - first, last - model.end[along])

func walls_after(room: String, space: StringName) -> Vector2i:
	app.navigator.request_room(room, true)
	await settle_scene()
	await process_frame
	if not await await_window(app.window, func() -> bool: return app.window.drawn_whole() and not app.window.sides.building()):
		check(false, "The walls settled")
	return inner_walls(space)

func walls_follow(space: StringName, outside: String, inside: String) -> void:
	var street: Vector2i = await walls_after(outside, space)
	var under: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space)
	check(under != null and under.shell != null and inside in under.wanted, "%s is a miniature under its model, %s one of its rooms" % [space, inside])
	if under == null or under.shell == null:
		return
	var another: String = ""
	for room: String in under.wanted:
		if room != inside and app.catalogue.layout.storey_of(room) == app.catalogue.layout.storey_of(inside):
			another = room
	check_from_outside(outside, space, street)
	var walked: Vector2i = await walls_after(inside, space)
	check(walked.y > 0, "Walked into %s its walls are drawn: %d of %d" % [inside, walked.y, walked.x])
	if not another.is_empty():
		var next: Vector2i = await walls_after(another, space)
		check(next.y > 0, "In %s, another of its rooms, they stay drawn: %d of %d" % [another, next.y, next.x])
	var back: Vector2i = await walls_after(outside, space)
	check_from_outside(outside, space, back)

func check_from_outside(outside: String, space: StringName, walls: Vector2i) -> void:
	check(walls.x > 0 and hidden_walls_drawn.is_empty(), "From %s no wall inside %s or under its model is drawn: %d laid, %d drawn: %s" % [outside, space, walls.x, walls.y, hidden_walls_drawn])
	check(outer_walls_missing.is_empty(), "From %s the outer walls of %s its model leaves uncovered are drawn, missing: %s" % [outside, space, outer_walls_missing])

func tower_checks(layout: MapLayout) -> void:
	var record: Dictionary = layout.space(tower_id)
	check(str(record.get("model", "")).ends_with("shells/bree-east-gate-tower.json"), "The gate tower has its plan: %s" % record.get("model"))
	app.navigator.request_room(GATE, true)
	await settle_scene()
	var tower: LocalSpaceRoot = app.window.local_spaces.space_roots.get(tower_id)
	check(tower != null and tower.shell != null, "From the East Gate the tower has its shell")
	if tower == null or tower.shell == null:
		return
	var camera: Camera3D = root.get_camera_3d()
	var gate: MapRoomView = app.window.view_of(GATE)
	tower.update_lids(camera, gate.global_position, true, GATE)
	var box: AABB = tower.shell.global_transform * tower.shell.extent
	var half: Vector3 = (gate.global_transform.basis * Vector3(Grid.SIZE * 0.5, 0.0, Grid.SIZE * 0.5)).abs()
	var gate_box := AABB(gate.global_position - half + Vector3(EAVES, 0.0, EAVES), half * 2.0 - Vector3(EAVES * 2.0, -20.0, EAVES * 2.0))
	print("The gate tower: %s, the gate's cell %s" % [box, gate_box])
	check(tower.shell.visible and box.end.y > gate.global_position.y + 13.8 and box.end.y < gate.global_position.y + 16.0 and not box.intersects(gate_box),
		"It stands its three storeys and its railing tall, its eaves at most over the edge of the gate's own cell: %s, gate %s" % [box, gate_box])
	check(tower.shell.find_children("ShellGround", "", true, false).is_empty(), "The model lays no ground of its own")
	var parent_frame: StringName = layout.parent_of(tower_id)
	var claims: Dictionary = SpaceRead.footprints(layout, parent_frame)
	var left: Dictionary[String, bool] = InstanceSurround.left_to_land(app.window, parent_frame)
	for cell: Vector3i in claims:
		if StringName(str(claims[cell])) != tower_id:
			continue
		check(InstanceSurround.claimed_cut(layout, parent_frame, cell, tower_id, &"", left).is_empty(),
			"While the model stands, the ground round it is not cut at %s: no flat plate of the model's own, nothing left to the backdrop" % [cell])
		check(not InstanceSurround.claimed_cut(layout, parent_frame, cell, tower_id, tower_id, left).is_empty(),
			"With the body under the model, the ground gives way at %s to the rooms' floors" % [cell])
	var guard: String = "117641"
	check(app.window.view_of(guard) != null and layout.space_of(guard) == tower_id, "The Watering Hole is a room of the tower")
	if app.window.view_of(guard) != null:
		tower.update_lids(camera, app.window.view_of(guard).global_position, true, guard)
		check(not tower.shell.visible, "With the body in the tower (%s) the model is off" % guard)

func decaying_tower_checks(layout: MapLayout) -> void:
	var space: StringName = space_holding(layout, "mume:1064925")
	var record: Dictionary = layout.space(space)
	check(str(record.get("model", "")).ends_with("Overgrown_Watchtower.glb"), "The Decaying Tower has the ruined tower's model: %s" % record.get("model"))
	app.navigator.request_room("117943", true)
	await settle_scene()
	var tower: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space)
	check(tower != null and tower.shell != null, "From North of a Decaying Tower (117943) the tower has its shell")
	if tower == null or tower.shell == null:
		return
	var camera: Camera3D = root.get_camera_3d()
	var north: MapRoomView = app.window.view_of("117943")
	tower.update_lids(camera, north.global_position, true, "117943")
	var box: AABB = tower.shell.global_transform * tower.shell.extent
	print("The Decaying Tower: %s" % box)
	check(tower.shell.visible and box.size.y > box.size.x and box.size.y > 3.5, "It stands, tall and larger than its footprint: %s" % box)
	app.navigator.request_room("117950", true)
	await settle_scene()
	if app.window.view_of("117950") != null:
		tower.update_lids(camera, app.window.view_of("117950").global_position, true, "117950")
		check(not tower.shell.visible, "With the body in the tower (117950) the model is off")
	app.navigator.request_room("117816", true)
	await settle_scene()
	var creek: MapRoomView = app.window.view_of("117816")
	var spires: Array[String] = []
	if creek != null:
		var flat := Rect2(box.position.x - 1.0, box.position.z - 1.0, box.size.x + 2.0, box.size.z + 2.0)
		for node: Node in creek.find_children("*", "VisualInstance3D", true, false):
			var piece: AABB = (node as Node3D).global_transform * (node as VisualInstance3D).get_aabb()
			if str(creek.get_path_to(node)).begins_with("Ground"):
				continue
			if (node as Node3D).is_visible_in_tree() and piece.size.y > 1.0 and flat.intersects(Rect2(piece.position.x, piece.position.z, piece.size.x, piece.size.z)):
				spires.append(str(creek.get_path_to(node)))
	check(creek != null and spires.is_empty(), "No rock of Brushy Creekbed (117816) stands against the tower: %s" % [spires.slice(0, 4)])

const TRUNK_BY: String = "tree trunk"

func trunk_spaces(layout: MapLayout) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in layout.frames.spaces:
		var record: Dictionary = layout.frames.spaces[id]
		if str(record.get("model_by", "")) == TRUNK_BY and str(record.get("display", "")) == "miniature":
			out.append(id)
	out.sort()
	return out

func trunk_checks(layout: MapLayout) -> void:
	var trunks: Array[StringName] = trunk_spaces(layout)
	if trunks.is_empty():
		print("No miniature of this bake stands in a tree trunk: nothing to look at")
		return
	var space: StringName = trunks[0]
	var record: Dictionary = layout.space(space)
	var way: Dictionary = layout.front_way(space)
	var outside: String = str(way.get("room", ""))
	check(str(record.get("model", "")).begins_with("res://") and ResourceLoader.exists(str(record["model"])), "%s's trunk is a model the project has: %s" % [space, record.get("model")])
	app.navigator.request_room(outside, true)
	await settle_scene()
	var tree: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space)
	check(tree != null and tree.shell != null, "From %s the tree %s stands as its trunk" % [outside, space])
	if tree == null or tree.shell == null:
		return
	var camera: Camera3D = root.get_camera_3d()
	var front: MapRoomView = app.window.view_of(outside)
	tree.update_lids(camera, front.global_position, true, outside)
	var box: AABB = tree.shell.global_transform * tree.shell.extent
	var toward: Vector3 = tree.shell.global_transform.affine_inverse() * front.global_position
	print("The trunk of %s: %s, %s seen from its own frame at %s" % [space, box, outside, toward])
	check(tree.shell.visible and box.size.y > 1.0, "The trunk stands from the street: %s" % box)
	check(toward.z < 0.0, "Its door faces the way from %s: the room is on the trunk's front, %s" % [outside, toward])
	var inside: String = str(way.get("to", ""))
	if inside.is_empty() or not inside in tree.wanted:
		inside = tree.wanted[0] if not tree.wanted.is_empty() else ""
	app.navigator.request_room(inside, true)
	await settle_scene()
	if app.window.view_of(inside) != null:
		tree.update_lids(camera, app.window.view_of(inside).global_position, true, inside)
		check(not tree.shell.visible, "With the body in the tree (%s) the trunk is off and its rooms show" % inside)
