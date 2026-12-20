extends "res://tools/lib/tool_base.gd"

var app: MapExplorer

func run() -> void:
	var path := real_map_path()
	if path.is_empty():
		return
	var entries: Array[String] = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--entry="):
			entries.append(arg.trim_prefix("--entry="))
	if entries.is_empty():
		entries.assign(["117093:north", "117710:east", "120219:east", "15104:south"])
	var offline := OfflineLink.new()
	offline.attached = false
	offline.driving = false
	offline.open_state = ""
	app = _World.open_world(self, "house_entry_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = offline
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + entries[0].get_slice(":", 0)
	app.startup_watch.begin_load(path, _World.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 240.0, "map"):
		return
	app.navigator.doors_block = true
	if app.navigator.free_travel():
		for entry: String in entries:
			await exercise(entry.get_slice(":", 0), entry.get_slice(":", 1))
	else:
		check(false, "Need offline free travel")
	check(offline.sent.is_empty(), "Commands must stay offline")
	print("House entries ", entries.size(), ", checks ", checks_run, ", failures ", _failures.size())
	app.queue_free()
	await settle()
	end_test()

func exercise(room: String, direction: String) -> void:
	var row := WayRecords.side_row(app.catalogue, room, direction)
	var face := HouseDoor.entry_face(app.catalogue, room, direction)
	var far := TypedRead.text(face, "far")
	var back := BakedRooms.opposite(direction)
	var label := room + ":" + direction
	if far.is_empty() or not WayRecords.shuts(row) or WayRecords.side_row(app.catalogue, far, back) != row:
		check(false, label + " needs a reciprocal door")
		return
	var space := WayObject.model_space(row)
	var plan := TypedRead.dict(HouseKitCrown._outer_spaces(), space)
	if plan.has("way"):
		check(HouseKitCrown.portal_fits(plan, row, space, app.catalogue), label + " model cannot adopt the live way")
		var changed := row.duplicate(true)
		changed["states"] = ["open"]
		check(not HouseKitCrown.portal_fits(plan, changed, space, app.catalogue), label + " open arch kept a door")
		changed = row.duplicate(true)
		changed["leaf"]["size"][0] = 0.9
		check(not HouseKitCrown.portal_fits(plan, changed, space, app.catalogue), label + " moved jambs kept a stale door")
	app.navigator.request_room(room, true)
	await settle(4)
	if not await await_until(func() -> bool: return app.window.current == room and app.window.drawn_whole(), 60, label):
		return
	if app.session_controller.offline_doors.door_at(room, direction).get("locked", false):
		check(false, label + " is locked")
		return
	for leg: Array in [[room, direction, far], [far, back, room]]:
		var here: String = leg[0]
		var out: String = leg[1]
		var to: String = leg[2]
		await command("close " + out, here)
		await verify_door(row, here, out, false)
		await command(out, here)
		await command("open " + out, here)
		await verify_door(row, here, out, true)
		await command(out, to)
		if app.body_view.body_room != to:
			return
		await verify_door(row, to, BakedRooms.opposite(out), true)
	await command("close " + direction, room)
	await verify_door(row, room, direction, false)

func command(text: String, expected: String) -> void:
	app.session_controller.run_line(text)
	await settle(3)
	check(app.body_view.body_room == expected, "%s expected %s got %s" % [text, expected, app.body_view.body_room])
	if app.body_view.body_room == expected:
		await await_until(func() -> bool: return app.window.current == expected and app.window.drawn_whole(), 60, text)

func verify_door(row: Dictionary, room: String, direction: String, opened: bool) -> void:
	var view := app.window.view_of(room)
	var label := "%s:%s open=%s" % [room, direction, opened]
	var doors := app.session_controller.door_state()
	check(doors.is_open(doors.room, direction) == opened, label + " incorrect door state")
	var leaves: Array[MeshInstance3D] = []
	var owners := 0
	var sill := view.global_transform * WayObject.window_transform(HouseDoor.entry_face(app.catalogue, room, direction))
	var frame := app.catalogue.layout.frame_of(room)
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		var id := TypedRead.text(face, "room")
		var other := app.window.view_of(id)
		if other == null or app.catalogue.layout.frame_of(id) != frame:
			continue
		for way: WayObject in WayObject.of_view(other):
			if way.row["key"] != row["key"]:
				continue
			var local := other.to_local(way.global_position)
			var ground := DrawnGround.in_room(other, local)
			check(absf(ground - local.y) < 0.04, label + " sill misses floor on " + id)
			var node := way.get_node_or_null(WayObject.LEAF_NODE)
			if node == null:
				continue
			sill = way.global_transform
			owners += 1
			leaves.append_array(WayObject.hung_leaves(node))
			for shape: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false):
				check(shape.disabled == opened, label + " collision disagrees")
	var model := HouseDoor.leaves_of(view, direction).filter(func(node: Node) -> bool:
		return (node as Node3D).is_visible_in_tree())
	if not model.is_empty():
		owners += 1
		for node: Node in model:
			leaves.append(node as MeshInstance3D)
	check(owners == 1 and not leaves.is_empty(), label + " expected one working door, got %d owners, %d leaves" % [owners, leaves.size()])
	var shape := TypedRead.dict(row, "leaf")
	if shape.get("kind") == "plank":
		var width := float(TypedRead.arr(shape, "size")[0])
		check(leaves.size() == DoorwayOpenings.leaves("plank", width), label + " plank count differs across the way")
	for leaf: MeshInstance3D in leaves:
		var door := Door.of(leaf)
		var target := door.open_angle if opened else 0.0
		var reached := await await_frames_until(func() -> bool: return door.open == opened and absf(door.angle - target) < 0.001, 3.0)
		check(reached, label + " leaf did not reach its target")
	if opened:
		check_swing(row, frame, leaves, label)
	var hits := passage_hits(sill, leaves)
	check(hits == 0 if opened else hits > 0, label + " physical passage disagrees, hits %d" % hits)
	print(label, " passage hits ", hits, " owners ", owners, " leaves ", leaves.size())

func passage_hits(sill: Transform3D, leaves: Array[MeshInstance3D]) -> int:
	var hits := 0
	for leaf: MeshInstance3D in leaves:
		var local := leaf.global_transform.affine_inverse() * sill
		var triangles := GpuReadback.triangles(leaf.mesh)
		for y: float in [0.55, 1.15, 1.65]:
			for step: int in range(-6, 7):
				var x := 0.05 * step
				if not triangles.intersect_segment(local * Vector3(x, y, -2.0), local * Vector3(x, y, 2.0)).is_empty():
					hits += 1
	return hits

func check_swing(row: Dictionary, frame: StringName, leaves: Array[MeshInstance3D], label: String) -> void:
	var count := 0
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		var id := TypedRead.text(face, "room")
		var room := app.window.view_of(id)
		if room == null or app.catalogue.layout.frame_of(id) != frame:
			continue
		var area := RoomArea.dressing_of(room)
		if area.indoor and TypedRead.text(TypedRead.dict(row, "leaf"), "kind") == "plank":
			var centre := WayObject.window_transform(face).origin
			check(not area.clears_swing(centre, 0.1), label + " indoor furniture ignores the working door in " + id)
		var props := room.get_node_or_null("Props")
		if props == null:
			continue
		for node: Node in props.get_children():
			var prop := node as Node3D
			if prop == null or not prop.has_meta("extent"):
				continue
			var box: AABB = prop.get_meta("extent")
			if not box.has_volume():
				continue
			count += 1
			for leaf: MeshInstance3D in leaves:
				check(swing_clear(leaf, prop, box), "%s swept %s in %s" % [label, prop.name, id])
	print(label, " checked swing against ", count, " prop bounds")

func swing_clear(leaf: MeshInstance3D, prop: Node3D, box: AABB) -> bool:
	var door := Door.of(leaf)
	var relative := prop.global_transform.affine_inverse() * leaf.get_parent_node_3d().global_transform
	var panel := leaf.get_aabb()
	for step: int in 33:
		var pose := relative * door.transform_at(door.open_angle * step / 32.0)
		if box.intersects(pose * panel) and panel.intersects(pose.affine_inverse() * box):
			return false
	return true
