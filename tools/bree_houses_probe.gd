extends "res://tools/lib/tool_base.gd"

const START := "14062611"
const VISITS := [
	["117093", "117690", "north"], ["117690", "117690", "south"], ["117093", "117690", "north"],
	["117078", "117079", "north"], ["117079", "117079", "south"], ["117078", "117079", "north"],
	["117081", "117613", "north"], ["117613", "117613", "north"], ["117614", "117613", "south"],
	["117081", "117613", "north"],
	["117672", "117696", "north"], ["117696", "117696", "south"], ["117672", "117696", "north"],
	["117673", "117697", "north"], ["117697", "117697", "south"], ["117673", "117697", "north"],
	["117087", "117659", "north"], ["117659", "117659", "south"], ["117087", "117659", "north"],
	["117710", "119462", "east"], ["119462", "119462", "west"], ["117710", "119462", "east"],
	["117661"], ["117660"], ["117661"], ["120219"], ["117068"],
]

var app: MapExplorer
var previous: Dictionary[String, Array] = {}

func run() -> void:
	var path := real_map_path()
	if path.is_empty():
		return
	app = _World.open_world(self, "bree_houses_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = START
	app.startup_watch.begin_load(path, _World.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 240.0, "map"):
		return
	check_plans()
	check_hill_route()
	var stops := VISITS.duplicate()
	if "--all-plans" in OS.get_cmdline_user_args():
		for member: String in BuildingIndex.resolved(app.catalogue, "sockets"):
			stops.append([member, member, ""])
	for stop: Array in stops:
		var room: String = stop[0]
		app.navigator.request_room(room, true)
		for frame: int in 4:
			await process_frame
		if not await await_until(func() -> bool: return app.window.current == room and app.window.drawn_whole() and not app.window.sides.building(), 60.0, room):
			return
		if stop.size() == 3 and stop[2] == "":
			var view := app.window.view_of(room)
			var socket: Vector2 = BuildingIndex.resolved(app.catalogue, "sockets")[room]
			check(view != null, room + " missing planned room")
			if view != null:
				check(view.ground_facts.relief.is_empty(), room + " raised room surface")
				var floor_mesh := TypedRead.meta(view, &"floor_mesh") as Mesh
				if floor_mesh != null:
					var floor_box := floor_mesh.get_aabb()
					check(absf(floor_box.end.y) < 0.02, room + " floor height " + str(floor_box))
				for way: WayObject in WayObject.of_view(view):
					var face: Dictionary = way.row["faces"][way.face]
					var far := app.window.view_of(str(face["far"]))
					if far == null or app.catalogue.layout.frame_of(far.id) != app.catalogue.layout.frame_of(room):
						continue
					for peer: WayObject in WayObject.of_view(far):
						if peer.row["key"] == way.row["key"]:
							var delta := peer.global_position - way.global_position
							check(delta.length() < 0.03, str(way.row["key"]) + " threshold offset " + str(delta))
				for side: int in Grid.SIDES.size():
					check_panels(view, side, socket.y)
			continue
		match room:
			"117661", "117660":
				check_bed(room)
			"120219":
				check_gate()
			"117068":
				check_bridge()
			_:
				visit(room, stop[1], stop[2])
	print("Bree visits ", stops.size(), ", checks ", checks_run, ", failures ", _failures.size())
	app.queue_free()
	await process_frame
	end_test()

func check_hill_route() -> void:
	var layout := app.catalogue.layout
	var route := ["117090", "117663", "117664", "117665", "117672", "117673"]
	var floor_y := -INF
	for room: String in route:
		var next_y := SpaceRead.floor_in_frame(layout, room, layout.frame_of(room))
		check(is_finite(next_y) and next_y > floor_y, room + " must continue the climb toward the playground")
		floor_y = next_y
	for pair: Array in [["117672", "117696"], ["117673", "117697"], ["117087", "117659"]]:
		var frame := layout.frame_of(pair[0])
		var step := SpaceRead.floor_in_frame(layout, pair[1], frame) - SpaceRead.floor_in_frame(layout, pair[0], frame)
		check(step > 0.0 and step < 0.4, str(pair[1]) + " has an uphill doorstep within one step")

func check_plans() -> void:
	var index := app.window.buildings
	var layout := index.catalogue.layout
	var plans := HouseKitCrown.wall_plans(index.catalogue)
	var finishes := BuildingIndex.resolved(index.catalogue, "finishes")
	var accepted := BuildingIndex.resolved(index.catalogue, "crowns")
	check(accepted.size() == plans.size(), "All plans must fit the loaded layout")
	var owners: Dictionary[String, String] = {}
	for anchor: String in plans:
		var plan: Dictionary = plans[anchor]
		check(accepted.has(anchor), anchor + " rejected by building index")
		var members: Array = plan["rooms"]
		var beds := BuildingIndex.resolved(index.catalogue, "beds")
		for room: String in members:
			var key := index.key_of(room)
			var floor_y := SpaceRead.floor_in_frame(layout, room, layout.frame_of(room))
			check(beds.has(room) and is_finite(float(beds[room])) and float(beds[room]) < floor_y, room + " missing foundation bed")
			var level := RectIndex.authored_cell(layout, room).z
			var cluster := index.building(key)
			var part := BuildingIndex.on_level(cluster, level, level, layout) if not cluster.is_empty() else {}
			var rooms := TypedRead.arr(part, "rooms")
			check(not owners.has(room) and finishes.has(room), "%s duplicate or unfinished room %s" % [anchor, room])
			owners[room] = anchor
			check(TypedRead.text(part, "anchor") == anchor and rooms.size() == members.size() and rooms.has(room),
				"%s room %s on level %d has roof %s over %s" % [anchor, room, level, key, rooms])
	check(owners.size() == finishes.size() and not owners.is_empty(), "Each finish needs an occupied plot")
	for room: String in ["117614", "117627", "117717"]:
		check(index.key_of(room).is_empty(), room + " outdoor plot covered by a roof")
	var faulty := plans.duplicate()
	var shifted := TypedRead.dict(plans, "117079").duplicate()
	var offsets := TypedRead.arr(shifted, "offsets").duplicate()
	offsets[1] = [8, 8]
	shifted["offsets"] = offsets
	faulty["117079"] = shifted
	var rejected := index.resolve(index.compatible_plans(faulty))
	check(not TypedRead.dict(rejected, "crowns").has("117079"), "Displaced plot kept its roof")
	for id: String in TypedRead.arr(shifted, "rooms"):
		check(not TypedRead.dict(rejected, "finishes").has(id), "Displaced plot kept finish on " + id)
	check(TypedRead.dict(rejected, "crowns").size() == plans.size() - 1, "Displaced plot changed another plan")
	faulty["other"] = plans["117079"]
	var unique := index.compatible_plans(faulty)
	check(not unique.has("other") and not unique.has("117079"), "Two plans claimed one room")
	print("Bree plans ", plans.size(), ", rooms ", owners.size())

func visit(room: String, house: String, direction: String) -> void:
	var view := app.window.view_of(room)
	var home := app.window.view_of(house)
	var key := app.window.buildings.key_of(house)
	var roof: MapRoof = app.window.roofing.roofs.get(key)
	var label := "%s %s:%s" % [house, room, direction]
	check(view != null and home != null and roof != null, label + " expected both rooms and roof")
	if view == null or home == null or roof == null:
		return
	var camera := root.get_camera_3d()
	camera.global_position = view.global_position + Vector3(0, 20, 30)
	camera.look_at(view.global_position)
	app.window.roofing.update_roofs(camera, view.global_position)
	check(roof.visible == (room != house), label + " incorrect cutaway")
	if roof.fits_wall_top:
		check(roof.measured.is_empty(), label + " roof fitted from streamed views")
		var high := 0.0
		for member: String in roof.rooms:
			check(roof.bearings.has(member), label + " missing planned support " + member)
			var member_view := app.window.view_of(member)
			if member_view == null:
				continue
			var shared := RoomBuild.new(app.window.catalogue, app.window.overlay).bake_sides(member)
			check(is_same(shared, member_view.bake_sides) and shared.is_read_only(), label + " separate wall measurements for " + member)
			for side: int in Grid.SIDES.size():
				var shown := roof.wall_top(member_view, side)
				if house == room:
					check_panels(member_view, side, roof.base)
				high = maxf(high, shown)
				if RoomFaces.full_wall(RoomBuild.side(member_view, side), true):
					var supports: PackedFloat32Array = roof.bearings[member]
					check(absf(shown - supports[side]) < 0.005, label + " support mismatch on " + member + ":" + Grid.SIDES[side])
		check(absf(roof.base - high) < 0.005, label + " roof seat differs from loaded wall tops")
	var state := [roof.visible, roof.faded, roof.base]
	var count := 0
	for way: WayObject in WayObject.of_view(view):
		if not str(way.name).ends_with("_" + direction):
			continue
		count += 1
		state.append(way.shown)
		var face: Dictionary = way.row["faces"][way.face]
		var far := app.window.view_of(str(face["far"]))
		var mates := 0
		if far != null:
			for peer: WayObject in WayObject.of_view(far):
				if peer.row["key"] != way.row["key"]:
					continue
				mates += 1
				var delta := peer.global_position - way.global_position
				check(delta.length() < 0.03, label + " opposite threshold offset " + str(delta))
				var leaves := int(way.shown == WayObject.LEAF) + int(peer.shown == WayObject.LEAF)
				check(leaves <= 1 and (WayRecords.shuts(way.row) or leaves == 0), label + " unexpected leaves " + str(leaves))
				if BakedRooms.flag(app.catalogue, house, "home"):
					check(leaves == 1, label + " missing hillside door")
		check(mates == 1, label + " expected one opposite face, found " + str(mates))
	check(count == 1, label + " expected one way, found " + str(count))
	if BakedRooms.flag(app.catalogue, house, "home"):
		check(roof.has_node("Turf") and roof.has_node("SmialChimney"), label + " missing hillside roof or chimney")
		if house in ["117696", "117697"]:
			var other := "117697" if house == "117696" else "117696"
			check(TypedRead.dict(roof.roof_facts, "hillside_joins").values().has(other), label + " detached from neighbouring hillside")
		for mesh: Node in roof.find_children("*", "MeshInstance3D", true, false):
			check(not mesh.has_meta(HouseDoor.LEAF), label + " duplicate model door")
	elif house in ["117079", "117613"]:
		check_header(roof, home, label)
	if previous.has(room):
		check(previous[room] == state, label + " changed on return from " + str(previous[room]) + " to " + str(state))
	previous[room] = state
	print(label, " ", state)

func check_panels(view: MapRoomView, side: int, height: float) -> void:
	var edges := BakedEdges.of(app.catalogue)
	var key := SidePieces.of(edges).key_of(edges, view.id, side)
	var label := SideKitDraw.EDGE_PREFIX + key.replace(":", "_").replace("|", "__")
	var count := 0
	var frames := 0
	var foot := SideKitDraw.foundation_top(0.0)
	var normal := view.normals[side]
	for holder: Node in app.window.find_children(label, "Node3D", true, false):
		for child: Node in holder.get_children():
			if child.name == &"HouseFrame":
				frames += 1
			var layer := child as MultiMeshInstance3D
			if layer == null or not layer.has_meta("house_panels"):
				continue
			var transform := view.global_transform.affine_inverse() * layer.global_transform
			for pose: Transform3D in BatchPoses.of(layer):
				var box := transform * pose * layer.multimesh.mesh.get_aabb()
				var reach := normal.dot(box.get_center()) - Grid.SIZE * 0.5
				if int(layer.get_meta("house_panels")) == 2 and reach > 0.0:
					continue
				check(absf(reach + (0.25 if int(layer.get_meta("house_panels")) == 2 else 0.0)) < 0.01, key + " panel off plot " + str(box))
				count += 1
				check(absf(box.position.y - foot) < 0.01 and absf(box.end.y - height) < 0.01, key + " panel misses storey " + str(box))
	var facts := RoomBuild.side(view, side)
	if RoomFaces.full_wall(facts, true) and not RoomFaces.full_wall(facts, false):
		check(frames == 1, key + " planned gate frames " + str(frames))
	if RoomFaces.full_wall(facts, false):
		check(count == 4, key + " planned wall expects four bays, found " + str(count))
	if count > 0:
		print(view.id, " ", Grid.SIDES[side], " panels ", count, " wall height ", height)

func check_header(roof: MapRoof, home: MapRoomView, label: String) -> void:
	var foot := roof.wall_top(home, Grid.SIDES.find("south"))
	if is_equal_approx(foot, roof.base):
		return
	var contact := false
	if roof.bearing != null:
		var points: PackedVector3Array = roof.bearing.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var head := false
		for point: Vector3 in points:
			if point.z <= Grid.SIZE * 0.5 - 0.5 or absf(point.x) > Grid.SIZE * 0.5:
				continue
			contact = contact or is_equal_approx(point.y, foot)
			head = head or is_equal_approx(point.y, roof.base)
		contact = contact and head
	check(contact, label + " south header missing between %.3f and %.3f" % [foot, roof.base])

func check_bed(room: String) -> void:
	var home := app.window.view_of("117660")
	var bed := home.get_node_or_null("Props/bed") if home != null else null
	check(bed != null, "117660 missing bed from " + room)
	if bed == null:
		return
	var edge := INF
	for piece: MeshInstance3D in bed.find_children("*", "MeshInstance3D", true, false):
		var bounds := (home.global_transform.affine_inverse() * piece.global_transform) * piece.get_aabb()
		edge = minf(edge, bounds.position.x)
	var spans: Array = RoomBuild.side(home, Grid.SIDES.find("west"))["stretches"]
	var face := float(spans[0]["face"])
	check(is_finite(edge) and edge > -face, "117660 west bed edge %.3f meets wall at %.3f" % [edge, -face])
	print("117660 bed to west lining from ", room, " ", edge + face)

func check_gate() -> void:
	var outside := app.window.view_of("120214")
	var count := 0
	if outside != null:
		for way: WayObject in WayObject.of_view(outside):
			if way.direction() != "west":
				continue
			var node := way.get_node_or_null(WayObject.LEAF_NODE)
			if not node:
				continue
			var leaves := WayObject.hung_leaves(node)
			count += leaves.size()
			for opened: bool in [false, true, false]:
				way.swing(opened, false)
				var gap := INF
				for leaf: MeshInstance3D in leaves:
					var box := (way.global_transform.affine_inverse() * leaf.global_transform) * leaf.get_aabb()
					gap = minf(gap, absf(box.get_center().x) - box.size.x * 0.5)
				print("120219 east gate open ", opened, " centre clearance ", gap)
				check(gap > 0.75 if opened else absf(gap) < 0.01, "120219 east gate clearance %.3f open %s" % [gap, opened])
				for collider: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false):
					check(collider.disabled == opened, "120219 east gate collider follows its leaves")
	check(count == 2, "120219 east gate expected one pair, found %d leaves" % count)

func check_bridge() -> void:
	var active := app.window.surround.current_land()
	var bridge := app.window.view_of("117068")
	check(bridge != null and not active.is_empty(), "117068 missing crossing from current terrain")
	if bridge == null or active.is_empty():
		return
	var surface := app.window.surround.get_node("Body/FrameLand/Land") as MeshInstance3D
	var material := surface.material_override as ShaderMaterial
	if RenderPath.method() != "gl_compatibility":
		check(material.shader == InstanceSurround.FRAME_SOIL and material.get_shader_parameter("gs_albedo_map") != null, "Active land has no ground texture")
	var land: FrameLandFile = active["file"]
	var frame := StringName(str(active["frame"]))
	var origin: Vector3i = active["origin"]
	var rect := SurroundMesh.window_rect(app.window.catalogue.layout.rect_of(bridge.id), origin)
	var heights := FrameLand.drawn_heights(land, frame, origin, int(active["storey"]), active["floors"], PackedByteArray(), PackedByteArray(), active["open_sky"], active["ways_up"])
	var e := land.entry(frame)
	var per := int(land.header["per"])
	var step := Grid.SIZE / per
	var x := floori((rect.get_center().x - FrameLand.window_x(e, per, origin, 0)) / step)
	var z := floori((rect.get_center().y - FrameLand.window_z(e, per, origin, 0)) / step)
	var wide := int(e["wide"]) * per
	var deck := bridge.position.y
	var bed := heights[z * wide + x]
	check(FrameLandFile.land_under_deck(app.window.catalogue.layout, bridge.id), "117068 stands over no dike of its town")
	check(deck - bed > Grid.LEVEL_HEIGHT * 0.5, "117068 frame covers the dry bed at %.2f" % bed)
	for end: float in [-1.0, 1.0]:
		var iz := floori((rect.get_center().y + (rect.size.y - step) * 0.5 * end - FrameLand.window_z(e, per, origin, 0)) / step)
		var bank := heights[iz * wide + x]
		check(absf(deck - bank) < 0.05, "117068 landing %.2f misses deck %.2f" % [bank, deck])
	print("117068 deck ", deck, " bed ", bed)
