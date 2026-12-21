extends "res://tools/lib/tool_base.gd"

const GroundSeen = preload("res://tools/lib/ground_seen.gd")

var app: MapExplorer
var partitions: Dictionary[String, bool] = {}
var instances: Dictionary[String, String] = {}

func run() -> void:
	var path := real_map_path()
	if path.is_empty():
		return
	var entries: Array[String] = []
	if _World.flag("streets"):
		var profiles: Dictionary = JsonFile.fixed(HouseKitCrown.STREETS_PATH)
		for id: String in profiles:
			entries.append(id + ":street")
	for value: String in _World.values("instance"):
		var pair := value.split(",", false, 1)
		entries.append(pair[0])
		instances[pair[0]] = pair[1]
	for value: String in _World.values("partition"):
		entries.append(value)
		partitions[value] = true
	for route: String in _World.values("walk"):
		entries.append(route.get_slice(",", 0) + ":walk," + route)
	for value: String in _World.values("entry"):
		entries.append(value)
	if entries.is_empty():
		entries.assign(["102536:north", "117093:north", "117710:east", "120219:east", "15104:south"])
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

func street(room: String) -> void:
	app.navigator.request_room(room, true)
	await settle(4)
	if not await await_until(func() -> bool: return app.window.current == room and app.window.drawn_whole(), 60, room):
		return
	var view := app.window.view_of(room)
	var profile := HouseKitCrown.street_widths(room)
	var across := 2 if profile.w > 0.5 else 0
	var minimum := INF
	for name_part: String in ["Curbs", "Sidewalks"]:
		var mesh := view.get_node_or_null("StreetDressing/" + name_part) as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var points: PackedVector3Array = GpuReadback.arrays(mesh.mesh, 0)[Mesh.ARRAY_VERTEX]
		for point: Vector3 in points:
			minimum = minf(minimum, absf(point[across]))
	var expected := minf(profile.y, minf(profile.x if profile.x > 0 else INF, profile.z if profile.z > 0 else INF))
	print(room, " narrowest paving gap ", minimum * 2.0, " planned ", expected)
	check(absf(minimum * 2.0 - expected) < 0.05, room + " paving misses its narrowest width")
	var fronts := TypedRead.dict(HouseKitCrown.street_profile(room), "fronts")
	var floor_mesh := view.get_node_or_null(RoomMaterials.FLOOR_NODE) as MeshInstance3D
	check(floor_mesh != null and floor_mesh.mesh != null and floor_mesh.is_visible_in_tree() and not GroundSeen.draws_water(floor_mesh),
		room + " pedestrian ground is missing or water")
	for along: float in [-5.0, 0.0, 5.0]:
		var centre := (Vector3.BACK if across == 0 else Vector3.RIGHT) * along
		check(is_finite(DrawnGround.in_room(view, centre)) and is_nan(DrawnGround.swum_level(view, centre)),
			room + " street centre is not dry at " + str(along))
	var measured: Dictionary = {}
	for direction: String in fronts:
		var side := Grid.SIDES.find(direction)
		var normal := RectIndex.side_normal(side)
		var group := view.get_node_or_null("AlleyHouses/" + direction + "/RingHouse/HouseKitCrown")
		if group == null:
			print(room, " unavailable ", direction, " open ", view.open_sides[side], " doors ", view.doors, " segmented ", view.shell_facts.sides[side][ShellFacts.SEGMENTED])
		check(group != null, room + " missing surveyed frontage " + direction)
		if group == null:
			continue
		var opening := RoomAttach.doorway(HouseDoor.entry_face(app.catalogue, room, direction), side, Vector2.ONE)
		var end_side := Grid.SIDES.find(TypedRead.text(HouseKitCrown.street_profile(room), "front_end"))
		var samples: Array[float] = [-3.0, 0.0, 3.0]
		if end_side >= 0:
			var sign_end := -1.0 if end_side < 2 else 1.0
			samples = [0.0, 4.5 * sign_end, 5.5 * sign_end, 6.5 * sign_end]
		for along: float in samples:
			var ground_at := (Vector3.BACK if across == 0 else Vector3.RIGHT) * along
			var ground := DrawnGround.in_room(view, ground_at)
			var start := ground_at
			start.y = ground + 1.4
			var distance := front_distance(group, view, start, normal)
			print(room, " ", direction, " at ", along, " wall from centre ", distance)
			var edge := StreetDressing.lane_edge(profile, along)
			for reach: float in [0.0, edge, edge + StreetDressing.CURB_WIDTH]:
				var at := ground_at + normal * reach
				check(is_finite(DrawnGround.in_room(view, at)) and is_nan(DrawnGround.swum_level(view, at)),
					room + " pedestrian ground is not dry " + direction)
			var clearance := distance
			for height: float in [0.55, 1.15, 1.65]:
				var walk_at := ground_at
				walk_at.y = ground + height
				clearance = minf(clearance, front_distance(group, view, walk_at, normal))
			var in_door := opening.y > 0.0 and absf(along - opening.x) <= opening.y
			if (end_side >= 0 and is_zero_approx(along)) or in_door:
				check(is_inf(clearance), room + " blocked side approach " + direction)
				continue
			var limit := 3.0
			if TypedRead.flag(HouseKitCrown.street_profile(room), "between_faces"):
				var span := TypedRead.num(HouseKitCrown.street_profile(room), "centre")
				limit = span * 0.5 + 0.12
				check(absf(distance - span * 0.5) < 0.12, room + " measured facade " + direction)
			check(distance >= edge and distance < limit, room + " alley wall outside its strip " + direction)
			check(clearance >= edge + StreetDressing.CURB_WIDTH,
				"%s pedestrian clearance %s at %s is %.2f" % [room, direction, str(along), clearance])
			var at_along: Dictionary = measured.get(along, {})
			at_along[direction] = distance
			measured[along] = at_along
	for along: float in measured:
		var sides: Dictionary = measured[along]
		if sides.size() != 2:
			continue
		if not ((sides.has("west") and sides.has("east")) or (sides.has("north") and sides.has("south"))):
			continue
		var total := 0.0
		for distance: float in sides.values():
			total += distance
		print(room, " at ", along, " facade gap ", total)
		if TypedRead.flag(HouseKitCrown.street_profile(room), "between_faces"):
			var target := TypedRead.num(HouseKitCrown.street_profile(room), "centre")
			check(absf(total - target) < 0.12, room + " facade gap at " + str(along) + " misses " + str(target))

func front_distance(group: Node, view: MapRoomView, start: Vector3, normal: Vector3) -> float:
	var distance := INF
	for mesh: MeshInstance3D in group.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		var local := mesh.global_transform.affine_inverse() * view.global_transform
		distance = minf(distance, frontage_distance(mesh.mesh, local, start, normal))
	for panes: MultiMeshInstance3D in group.find_children("*", "MultiMeshInstance3D", true, false):
		if not panes.is_visible_in_tree() or panes.multimesh == null or panes.multimesh.mesh == null:
			continue
		var batch := panes.multimesh
		var transforms: Array = panes.get_meta("pane_transforms", [])
		var into := panes.global_transform.affine_inverse() * view.global_transform
		for index: int in batch.instance_count:
			if batch.visible_instance_count >= 0 and index >= batch.visible_instance_count:
				break
			var frame: Transform3D = batch.get_instance_transform(index) if transforms.is_empty() else transforms[index]
			var local := frame.affine_inverse() * into
			distance = minf(distance, frontage_distance(batch.mesh, local, start, normal))
	return distance

func frontage_distance(mesh: Mesh, local: Transform3D, start: Vector3, normal: Vector3) -> float:
	var hit := GpuReadback.triangles(mesh).intersect_segment(local * start, local * (start + normal * Grid.SIZE * 0.5))
	if hit.is_empty():
		return INF
	return start.distance_to(local.affine_inverse() * (hit["position"] as Vector3))

func visible_wall(key: String) -> bool:
	var holder_name := SideKitDraw.EDGE_PREFIX + key.replace(":", "_").replace("|", "__")
	var holders := app.window.find_children(holder_name, "Node3D", true, false)
	return holders.any(func(holder: Node) -> bool: return (holder as Node3D).is_visible_in_tree() and holder.get_child_count() > 0)

func partition(room: String, direction: String) -> void:
	var edges := BakedEdges.of(app.catalogue)
	var key := SidePieces.of(edges).key_of(edges, room, Grid.SIDES.find(direction))
	var faces := key.split("|", false)
	check(faces.size() == 2, room + ":" + direction + " needs a shared partition, got " + key)
	for face: String in faces:
		var id := face.get_slice(":", 0)
		app.navigator.request_room(id, true)
		await settle(4)
		if not await await_until(func() -> bool: return app.window.current == id and app.window.drawn_whole(), 60, id):
			return
		var shown := visible_wall(key)
		print(key, " from ", id, " visible ", shown)
		check(shown, key + " missing from " + id)

func exercise(room: String, direction: String) -> void:
	if direction.begins_with("walk,"):
		await walk(direction.trim_prefix("walk,").split(","))
		return
	if partitions.has(room + ":" + direction):
		await partition(room, direction)
		return
	if direction == "street":
		await street(room)
		return
	var row := WayRecords.side_row(app.catalogue, room, direction)
	var face := HouseDoor.entry_face(app.catalogue, room, direction)
	var far := TypedRead.text(face, "far")
	var back := BakedRooms.opposite(direction)
	var label := room + ":" + direction
	if far.is_empty() or WayRecords.side_row(app.catalogue, far, back) != row:
		check(false, label + " needs a reciprocal way")
		return
	var space := WayObject.model_space(row)
	var layout := app.catalogue.layout
	print(label, " to ", far, " frame ", layout.frame_of(room), " -> ", layout.frame_of(far), " drawer ", row.get("drawer"), " leaf ", TypedRead.dict(row, "leaf").get("kind"))
	if instances.has(label):
		check(str(layout.frame_of(far)) == instances[label] and layout.frame_of(far) != layout.frame_of(room), label + " missing instance")
		check(WayRecords.shuts(row), label + " lost door commands")
	var plan := HouseKitCrown.portal_plan(space)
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
	if instances.has(label):
		var building: LocalSpaceRoot = app.window.local_spaces.space_roots.get(StringName(instances[label]))
		check(building != null and building.outside_room() == room and building.icon != null and building.icon.is_visible_in_tree(),
			label + " missing visible entrance on the street")
	if not WayRecords.shuts(row):
		check(TypedRead.arr(row, "states") == ["open"], label + " expected an open arch")
		var start := await verify_arch(row, room, direction)
		await command(direction, far)
		var other := await verify_arch(row, far, back)
		if layout.frame_of(room) == layout.frame_of(far):
			check(absf(start - other) < 0.04, label + " arch floors disagree across opening")
		await command(back, room)
		var returned := await verify_arch(row, room, direction)
		check(absf(returned - start) < 0.04, label + " arch moved on return")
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

func walled_outside(sill: Transform3D, width: float) -> bool:
	var left := false
	var right := false
	for mesh: MeshInstance3D in app.window.find_children("*", "MeshInstance3D", true, false):
		if mesh.get_parent().name != &"HouseKitCrown" or not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		var local := mesh.global_transform.affine_inverse() * sill
		var x := width * 0.5 + 1.0
		if not mesh.get_aabb().intersects(local * AABB(Vector3(-x, 1, -2), Vector3(2 * x, 1, 4))):
			continue
		var triangles := GpuReadback.triangles(mesh.mesh)
		left = left or not triangles.intersect_segment(local * Vector3(-x, 1.5, -2), local * Vector3(-x, 1.5, 2)).is_empty()
		right = right or not triangles.intersect_segment(local * Vector3(x, 1.5, -2), local * Vector3(x, 1.5, 2)).is_empty()
		if left and right:
			return true
	return false

func verify_arch(row: Dictionary, room: String, direction: String) -> float:
	if app.window.hooks_building():
		await await_until(func() -> bool: return not app.window.hooks_building(), 60, room + " wall meshes")
	var view := app.window.view_of(room)
	var label := room + ":" + direction
	check(view != null, label + " missing room")
	if view == null:
		return NAN
	check(HouseDoor.leaves_of(view, direction).is_empty(), label + " model door blocks arch")
	var count := 0
	var floor_at_arch := NAN
	for way: WayObject in WayObject.of_view(view):
		if way.row["key"] != row["key"]:
			continue
		count += 1
		check(way.get_node_or_null(WayObject.LEAF_NODE) == null, label + " room door blocks arch")
		var at := view.to_local(way.global_position)
		floor_at_arch = at.y
		check(absf(DrawnGround.in_room(view, at) - at.y) < 0.04, label + " arch misses floor")
	var expected := 0
	var faces := TypedRead.dict(row, "faces")
	for key: String in faces:
		if TypedRead.dict(faces, key).get("room") == room and WayObject.draws_face(row, key):
			expected += 1
	check(count == expected, label + " expected %d way objects, got %d" % [expected, count])
	var side := Grid.SIDES.find(direction)
	var wall := RoomBuild.side(view, side)
	var pieces := SidePieces.of(BakedEdges.of(app.catalogue))
	var wall_key := pieces.key_of(BakedEdges.of(app.catalogue), room, side)
	var face_row := HouseDoor.entry_face(app.catalogue, room, direction)
	var opening := WayObject.window_transform(face_row)
	if not is_finite(floor_at_arch):
		floor_at_arch = DrawnGround.in_room(view, opening.origin)
	var sill := view.global_transform * opening.translated(Vector3.UP * floor_at_arch)
	var far := TypedRead.text(face_row, "far")
	if HouseKitCrown.owns_room(far) and not HouseKitCrown.owns_room(room):
		var width := TypedRead.num(TypedRead.dict(face_row, "window"), "width")
		check(walled_outside(sill, width), label + " missing visible exterior beside the opening")
	elif TypedRead.flag(wall, "walled"):
		check(visible_wall(wall_key), label + " missing visible walls around the opening")
	var normal := RectIndex.side_normal(side)
	var along := opening.origin.dot(Vector3(-normal.z, 0, normal.x))
	check(not RoomBuild.wall_run(wall, along - 0.3, along + 0.3), label + " wall closes arch")
	print(label, " arch floor ", sill.origin, " above room datum ", floor_at_arch)
	var corridor := sill * AABB(Vector3(-0.3, 0.55, -2), Vector3(0.6, 1.1, 4))
	var space := StringName(WayObject.model_space(row))
	var building: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space)
	if building != null and building.covered_by_plan(app.window.active_frame):
		check(building.shell == null and not building.roofs.is_empty(), label + " miniature replaced a playable building")
	var tested := 0
	for piece: MeshInstance3D in app.window.find_children("*", "MeshInstance3D", true, false):
		if piece.mesh == null or not piece.is_visible_in_tree() or not corridor.intersects(piece.global_transform * piece.get_aabb()):
			continue
		if is_zero_approx(piece.global_transform.basis.determinant()):
			continue
		if GpuReadback.is_shown(piece.mesh):
			print(label, " draw-only mesh ", piece.get_path())
			continue
		tested += 1
		var hits := passage_hits(sill, [piece])
		check(hits == 0, label + " obstruction " + str(piece.get_path()) + " hits " + str(hits))
	print(label, " arch objects ", count, " nearby meshes ", tested, " wall spans ", TypedRead.arr(wall, "stretches").size())
	return sill.origin.y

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
	var face_row := HouseDoor.entry_face(app.catalogue, room, direction)
	var opening := WayObject.window_transform(face_row)
	var sill := view.global_transform * opening
	var frame := app.catalogue.layout.frame_of(room)
	check(frame == app.window.active_frame, label + " wrong active frame")
	var side := Grid.SIDES.find(direction)
	var wall := RoomBuild.side(view, side)
	var normal := RectIndex.side_normal(side)
	var along := opening.origin.dot(Vector3(-normal.z, 0, normal.x))
	check(not RoomBuild.wall_run(wall, along - 0.3, along + 0.3), label + " wall closes doorway")
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		var id := TypedRead.text(face, "room")
		var other := app.window.view_of(id)
		if other == null or app.catalogue.layout.frame_of(id) != frame:
			continue
		for way: WayObject in WayObject.of_view(other):
			if way.row["key"] != row["key"]:
				continue
			var offset := way.global_position - sill.origin
			check(Vector2(offset.x, offset.z).length() < 0.03, label + " opposing sill offset on " + id + " " + str(offset))
			var local := other.to_local(way.global_position)
			var ground := DrawnGround.in_room(other, local)
			check(absf(ground - local.y) < 0.04, label + " sill misses floor on " + id)
			var node := way.get_node_or_null(WayObject.LEAF_NODE)
			if node == null:
				continue
			sill = way.global_transform
			owners += 1
			var hung := WayObject.hung_leaves(node)
			if TypedRead.text(TypedRead.dict(row, "leaf"), "kind") == "kit":
				check_gate_fit(way, other, hung, label)
			leaves.append_array(hung)
			for shape: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false):
				check(shape.disabled == opened, label + " collision disagrees")
	var model := WayLid.door_leaves(view, direction).filter(func(node: Node) -> bool:
		return (node as Node3D).is_visible_in_tree())
	if not model.is_empty():
		owners += 1
		for node: Node in model:
			leaves.append(node as MeshInstance3D)
	check(owners == 1 and not leaves.is_empty(), label + " expected one working door, got %d owners, %d leaves" % [owners, leaves.size()])
	check_aperture(sill, leaves, label)
	var shape := TypedRead.dict(row, "leaf")
	if shape.get("kind") == "plank":
		var width := float(TypedRead.arr(shape, "size")[0])
		check(leaves.size() == DoorwayOpenings.leaves("plank", width), label + " plank count differs across the way")
	for leaf: MeshInstance3D in leaves:
		var door := Door.of(leaf)
		var target := door.open_angle if opened else 0.0
		var reached := await await_frames_until(func() -> bool: return door.open == opened and is_equal_approx(door.angle, target), 3.0)
		check(reached, label + " leaf did not reach its target")
		if door.lift_holder != null:
			check(door.lift_holder.visible != opened, label + " raised grille must retract inside the frame")
	if opened:
		check_swing(row, frame, leaves, label)
		for i: int in leaves.size():
			for j: int in range(i + 1, leaves.size()):
				var first := (leaves[i].global_transform * leaves[i].get_aabb()).grow(-0.01)
				check(not first.intersects(leaves[j].global_transform * leaves[j].get_aabb()),
						label + " open leaves overlap")
	var hits := passage_hits(sill, leaves)
	check(hits == 0 if opened else hits > 0, label + " physical passage disagrees, hits %d" % hits)
	print(label, " passage hits ", hits, " owners ", owners, " leaves ", leaves.size())

func check_gate_fit(way: WayObject, view: MapRoomView, hung: Array[MeshInstance3D], label: String) -> void:
	var edges := BakedEdges.of(app.catalogue)
	var pieces := SidePieces.of(edges)
	var key := TypedRead.text(way.row, "key")
	var seat := TypedRead.arr(pieces.entrances, key)
	if seat.size() < 5 or not str(seat[3]).begins_with("kit:"):
		return
	var side := Grid.SIDES.find(way.direction())
	var along := pieces.entrance_of(edges, view.id, side).x
	var axis := Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var local := view.to_local(way.global_position)
	var scale := (view.global_basis * axis).length()
	check(absf(local.dot(axis) * scale - along) < 0.03, label + " window misses the kit frame")
	var opening: Array = TypedRead.arr(seat[4] as Dictionary, "opening")
	if opening.is_empty():
		return
	for leaf: MeshInstance3D in hung:
		var door := Door.of(leaf)
		var parent := leaf.get_parent_node_3d()
		var pin := parent.global_transform * (door.frame * door.hinge)
		var offset := view.to_local(pin).dot(axis) * scale - along
		check(absf(absf(offset) - float(opening[0]) * 0.5) < 0.03,
				label + " hinge misses jamb by %.3f" % (absf(offset) - float(opening[0]) * 0.5))

func check_aperture(sill: Transform3D, leaves: Array[MeshInstance3D], label: String) -> void:
	var corridor := sill * AABB(Vector3(-0.3, 0.45, -0.65), Vector3(0.6, 1.2, 1.3))
	for piece: MeshInstance3D in app.window.find_children("*", "MeshInstance3D", true, false):
		if piece.mesh == null or not piece.is_visible_in_tree() or leaves.has(piece):
			continue
		if not corridor.intersects(piece.global_transform * piece.get_aabb()):
			continue
		if is_zero_approx(piece.global_transform.basis.determinant()) or GpuReadback.is_shown(piece.mesh):
			continue
		if belongs_to(piece, ["HouseFurniture", "Props", "TownProps"]):
			continue
		var hits := passage_hits(sill, [piece], 0.65)
		check(hits == 0, label + " doorway obstruction " + str(piece.get_path()) + " hits " + str(hits))

func belongs_to(node: Node, names: Array[String]) -> bool:
	var current: Node = node
	while current != null:
		if String(current.name) in names or current is WayObject:
			return true
		current = current.get_parent()
	return false

func passage_hits(sill: Transform3D, leaves: Array[MeshInstance3D], depth: float = 2.0) -> int:
	var hits := 0
	for leaf: MeshInstance3D in leaves:
		var local := leaf.global_transform.affine_inverse() * sill
		var triangles := GpuReadback.triangles(leaf.mesh)
		for y: float in [0.55, 1.15, 1.65]:
			for step: int in range(-6, 7):
				var x := 0.05 * step
				if not triangles.intersect_segment(local * Vector3(x, y, -depth), local * Vector3(x, y, depth)).is_empty():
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
		var furniture := room.get_node_or_null("HouseFurniture")
		if furniture != null:
			for mesh: MeshInstance3D in furniture.find_children("*", "MeshInstance3D", true, false):
				count += 1
				for leaf: MeshInstance3D in leaves:
					check(swing_clear(leaf, mesh, mesh.get_aabb()), "%s swept %s in %s" % [label, mesh.get_parent().name, id])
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

func walk(route: PackedStringArray) -> void:
	check(route.size() >= 2, "A walk needs at least two stops")
	app.navigator.request_room(route[0], true)
	await settle(4)
	if not await await_until(func() -> bool: return app.window.current == route[0] and app.window.drawn_whole(), 60, route[0]):
		return
	for i: int in range(1, route.size()):
		var here := route[i - 1]
		var far := route[i]
		var directions: Array[String] = []
		for side: String in Grid.SIDES:
			if far in ExitRule.of_room(app.catalogue.rooms, here, side):
				directions.append(side)
		if directions.size() != 1:
			check(false, here + " needs one unambiguous exit to " + far)
			return
		var direction := directions[0]
		if WayRecords.shuts(WayRecords.side_row(app.catalogue, here, direction)):
			await command("open " + direction, here)
		await command(direction, far)
		if app.body_view.body_room != far:
			return
	print("Walked ", " -> ".join(route))
