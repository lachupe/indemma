# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const ROOMS: Array[String] = ["117079", "117080", "117610", "117611", "117612"]
const DOOR_ROOM: String = "117079"
const PONY_DOOR: float = 1.1
const TOWER_ROOM: String = "117641"
const GATE: String = "120219"

var failed: bool = false
var app: MapExplorer
var pony_id: StringName
var tower_id: StringName

func settle_scene() -> void:
	if await await_frames_until(func() -> bool: return app.window.drawn_whole()):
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
	pony_id = space_holding(layout, DOOR_ROOM)
	tower_id = space_holding(layout, TOWER_ROOM)
	var record: Dictionary = layout.space(pony_id)
	check(str(record.get("display", "")) == "miniature" and str(record.get("model", "")).ends_with("Prancing_Pony_Inn.glb"),
		"The Prancing Pony is a miniature with a model: %s %s" % [record.get("display"), record.get("model")])
	app.navigator.request_room("117078", true)
	await settle_scene()
	var pony: LocalSpaceRoot = app.window.local_spaces.space_roots.get(pony_id)
	check(pony != null and pony.shell != null and pony.roofs.is_empty() and pony.icon == null and pony.cap == null,
		"From the street it has its shell and no lid: shell %s, lids %d" % [pony != null and pony.shell != null, pony.roofs.size() if pony != null else -1])
	if pony == null or pony.shell == null:
		end_test(1)
		return
	var camera: Camera3D = root.get_camera_3d()
	var street: Vector3 = app.window.view_of("117078").global_position
	app.window.transparent_walls = true
	pony.update_lids(camera, street, true, "117078")
	for id: String in ROOMS:
		check(app.window.view_of(id) != null and layout.space_of(id) == pony_id and not app.window.view_of(id).visible,
			"%s is built at its place under it, and not drawn while the model stands" % id)
	var parent_frame: StringName = layout.parent_of(pony_id)
	var claims: Dictionary = SpaceRead.footprints(layout, parent_frame)
	for cell: Vector3i in claims:
		if StringName(str(claims[cell])) != pony_id:
			continue
		check(InstanceSurround.claimed_cut(layout, parent_frame, cell, pony_id, &"").is_empty(),
			"While the model stands, the ground round it is not cut at %s: no flat plate of the model's own, nothing left to the backdrop" % [cell])
		check(not InstanceSurround.claimed_cut(layout, parent_frame, cell, pony_id, pony_id).is_empty(),
			"With the body under the model, the ground gives way at %s to the rooms' floors" % [cell])
	check(pony.shell.find_children("ShellGround", "", true, false).is_empty(), "The model lays no ground of its own")
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ZERO)
	var box: AABB = pony.shell.global_transform * pony.shell.extent
	var rooms_box := AABB()
	for id: String in ROOMS:
		var view: MapRoomView = app.window.view_of(id)
		var half: Vector3 = view.global_transform.basis * Vector3(Grid.SIZE * 0.5, 0.0, Grid.SIZE * 0.5)
		var here := AABB(view.global_position - half.abs(), half.abs() * 2.0)
		rooms_box = here if id == ROOMS[0] else rooms_box.merge(here)
	print("The shell: %s over the rooms %s, footprint %s" % [box, rooms_box, size])
	check(box.size.x <= size.x + 0.1 and box.size.x > size.x - 1.0 and box.size.z <= size.y + 0.1 and box.size.y > 10.0 and box.size.y < 16.0
		and absf(box.get_center().x - rooms_box.get_center().x) < 1.0 and absf(box.end.z - rooms_box.end.z) < 0.2,
		"The inn stands on the footprint, as wide as its rooms, its front on the street: %s, rooms %s" % [box, rooms_box])
	var door_room: MapRoomView = app.window.view_of(DOOR_ROOM)
	var porch: float = box.get_center().x + PONY_DOOR
	var door_half: float = absf((door_room.global_transform.basis * Vector3(Grid.SIZE * 0.5, 0.0, 0.0)).x)
	check(absf(door_room.global_position.x - porch) < door_half and absf(door_room.global_position.x - porch) < 1.0,
		"The door room stands under the model's door: its middle %.2f, the door %.2f, half its width %.2f" % [door_room.global_position.x, porch, door_half])
	var doorways: PackedVector3Array = app.walker.doorways("117078", DOOR_ROOM, "north", street, door_room.global_position)
	check(not doorways.is_empty() and absf(doorways[0].x - porch) < 3.0,
		"The way in from the street is at the porch: %s, the door at %.2f" % [doorways, porch])
	pony.update_lids(camera, street, true, "117078")
	check(pony.shell.visible, "From the street the model is drawn")
	check(pony.shell.blocks(box.get_center() + Vector3(0.0, 40.0, 0.0), box.get_center()) and not pony.shell.blocks(street + Vector3(0.0, 30.0, 40.0), street),
		"It is in the look only where the line of sight comes through it")
	for id: String in ROOMS:
		pony.update_lids(camera, app.window.view_of(id).global_position, true, id)
		check(not pony.shell.visible and app.window.view_of(id).visible, "With the body in %s the model is off and the room is drawn" % id)
	pony.update_lids(camera, street, true, "117078")
	check(pony.shell.visible and not app.window.view_of("117079").visible, "and stands again, over rooms not drawn, once the body is back in the street")
	app.navigator.request_room("117079", true)
	await settle_scene()
	await await_frames_until(func() -> bool:
		var now: LocalSpaceRoot = app.window.local_spaces.space_roots.get(pony_id)
		return now != null and now.shell != null and not now.shell.visible)
	pony = app.window.local_spaces.space_roots.get(pony_id)
	check(pony != null and pony.shell != null and not pony.shell.visible and pony.roofs.is_empty() and app.window.view_of("117079") != null
		and app.window.view_of("117079").visible and app.window.view_of("117610").visible, "Walked into, the inn shows its rooms: no model, no lid")
	app.navigator.request_room("117078", true)
	await settle_scene()
	await await_frames_until(func() -> bool:
		var now: LocalSpaceRoot = app.window.local_spaces.space_roots.get(pony_id)
		return now != null and now.shell != null and now.shell.visible and app.window.view_of("117079") != null and not app.window.view_of("117079").visible)
	pony = app.window.local_spaces.space_roots.get(pony_id)
	check(pony != null and pony.shell != null and pony.shell.visible and not app.window.view_of("117079").visible, "Walked out again, the inn stands and its rooms are not drawn")
	var shells: Array[String] = []
	var lids: int = 0
	for key: Variant in app.window.local_spaces.space_roots:
		var other: LocalSpaceRoot = app.window.local_spaces.space_roots[key]
		if other.shell != null:
			shells.append(str(key))
		lids += other.roofs.size()
	check(shells.filter(func(key: String) -> bool: return key != str(tower_id)) == [str(pony_id)] and lids > 0, "Only the Pony (and the gate tower) has a shell, and the other houses of Bree keep their lids: %s, %d lids" % [shells, lids])
	await walls_follow(pony_id, "117078", DOOR_ROOM)
	await tower_checks(layout)
	await walls_follow(tower_id, GATE, TOWER_ROOM)
	await decaying_tower_checks(layout)
	await walls_follow(space_holding(layout, "mume:1064925"), "117943", "117950")
	if not failed:
		print("PASS: a miniature's model stands over its rooms and comes off while the body is inside")
	end_test(1 if failed else 0)

func inner_walls(space: StringName) -> Vector2i:
	var under: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space)
	var found := Vector2i.ZERO
	if under == null:
		return found
	for tile: Vector4i in app.window.sides.built:
		for holder: Node in app.window.sides.built[tile].get_children():
			var rooms: PackedStringArray = holder.get_meta("rooms", PackedStringArray())
			if not Array(rooms).any(func(room: String) -> bool: return room in under.wanted):
				continue
			found.x += 1
			var drawn: bool = (holder as Node3D).is_visible_in_tree() and holder.get_children().any(func(layer: Node) -> bool:
				var multi: MultiMesh = (layer as MultiMeshInstance3D).multimesh if layer is MultiMeshInstance3D else null
				return (layer as Node3D).visible and multi != null and multi.instance_count > 0 and multi.visible_instance_count != 0)
			found.y += 1 if drawn else 0
	return found

func walls_after(room: String, space: StringName) -> Vector2i:
	app.navigator.request_room(room, true)
	await settle_scene()
	await settle(30)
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
	check(street.x > 0 and street.y == 0, "From %s none of %s's own walls is drawn: %d laid, %d drawn" % [outside, space, street.x, street.y])
	var walked: Vector2i = await walls_after(inside, space)
	check(walked.y > 0, "Walked into %s its walls are drawn: %d of %d" % [inside, walked.y, walked.x])
	if not another.is_empty():
		var next: Vector2i = await walls_after(another, space)
		check(next.y > 0, "In %s, another of its rooms, they stay drawn: %d of %d" % [another, next.y, next.x])
	var back: Vector2i = await walls_after(outside, space)
	check(back.x > 0 and back.y == 0, "Back in %s they are hidden again: %d laid, %d drawn" % [outside, back.x, back.y])

func tower_checks(layout: MapLayout) -> void:
	var record: Dictionary = layout.space(tower_id)
	check(str(record.get("model", "")).ends_with("Bree_East_Gate_Tower.glb"), "The gate tower has its model: %s" % record.get("model"))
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
	var gate_box := AABB(gate.global_position - half + Vector3(0.05, 0.0, 0.05), half * 2.0 - Vector3(0.1, -20.0, 0.1))
	print("The gate tower: %s, the gate's cell %s" % [box, gate_box])
	check(tower.shell.visible and box.size.y > 20.0 and box.size.y <= 24.1 and not box.intersects(gate_box),
		"It stands its storeys tall (model_height 24), clear of the gate's own cell: %s, gate %s" % [box, gate_box])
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
