# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await create_timer(1.5).timeout
	for i: int in range(6):
		await process_frame

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()

func gather(node: Node, skip: Array[String], found: Array[PackedVector3Array]) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	if str(node.name) in skip:
		return
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var instance := node as MeshInstance3D
		var faces: PackedVector3Array = instance.mesh.get_faces()
		if not faces.is_empty():
			var moved := PackedVector3Array()
			moved.resize(faces.size())
			for i: int in range(faces.size()):
				moved[i] = instance.global_transform * faces[i]
			found.append(moved)
	for child: Node in node.get_children():
		gather(child, skip, found)

func opening_shown(view: MapRoomView) -> void:
	var descent: Node3D = view.find_child("Descent", true, false)
	if descent == null or WayModel.is_way(view, "down"):
		return
	var box := AABB()
	var any: bool = false
	for piece: Node in descent.find_children("*", "MeshInstance3D", true, false):
		if (piece as MeshInstance3D).mesh != null:
			var one: AABB = MapRoomView.CeilingScript.box_in(piece as MeshInstance3D, view)
			box = one if not any else box.merge(one)
			any = true
	if not any or box.position.y > DrawnGround.in_room(view, box.get_center()) - 1.0:
		return
	var painted: bool = false
	for node: Node in view.find_children("Mouth", "", true, false):
		if str(node.get_meta(&"way_direction", "")) == "down" and node.has_node("Way"):
			painted = true
	var kind: String = str(view.anchors.get("exit:down", {}).get("way", ""))
	check(not view.surfaced or LandHoles.opening_of(view).has_area(),
		"%s's way down (%s), under the land, is marked for the land's hole" % [view.id, kind])
	check(not painted, "%s's way down (%s) is not painted on the land" % [view.id, kind])

func shown_meshes(node: Node) -> int:
	if node == null:
		return 0
	var count: int = 0
	for piece: Node in node.find_children("*", "MeshInstance3D", true, false):
		count += int((piece as MeshInstance3D).mesh != null and (piece as MeshInstance3D).is_visible_in_tree())
	return count

func lid_node(view: MapRoomView, named: String) -> MeshInstance3D:
	var hatch: Node = view.get_node_or_null("Hatch_down")
	return null if hatch == null else hatch.find_child(named, false, false) as MeshInstance3D

func floor_drawn_at(view: MapRoomView, at: Vector2) -> bool:
	var node := view.get_node_or_null("Ground/" + RoomAttach.GROUND_NODE) as MeshInstance3D
	if node == null or node.mesh == null:
		return false
	var faces: PackedVector3Array = node.mesh.get_faces()
	for i: int in range(faces.size()):
		faces[i] = node.global_transform * faces[i]
	var point: Vector3 = view.to_global(Vector3(at.x, 0.0, at.y))
	var meshes: Array[PackedVector3Array] = [faces]
	return blocked(meshes, point + Vector3.UP * 20.0, point + Vector3.DOWN * 20.0)

func player_spot(view: MapRoomView) -> Vector2:
	var at: Array = view.anchors["spot:player"]["at"]
	return Vector2(float(at[0]), float(at[1]))

func floor_is_whole(catalogue: MapCatalogue, id: String, middle: Vector2, when: String) -> void:
	var view: MapRoomView = app.window.views[id]
	var point := Vector3(middle.x, 0.0, middle.y)
	check(floor_drawn_at(view, middle), "%s, %s: the floor is drawn whole where the hidden way lies" % [id, when])
	check(not RoomExits.stair_hole(view).has_area() and not RoomExits.in_stairwell(view, point, 0.1),
		"%s, %s: figures and props have floor there" % [id, when])
	check(player_spot(view) == Vector2.ZERO and RoomArea.walked_in(catalogue.layout, app.window.places(id), id, point).is_equal_approx(point),
		"%s, %s: the marker keeps off nothing (%s)" % [id, when, player_spot(view)])
	check(not view.stair_frames.has("down") and not view.anchors.has("exit:down")
		and view.get_node_or_null("Hatch_down") == null, "%s, %s: no stair and no lid" % [id, when])

func hidden_floor_stays_whole(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var fog: bool = policy.enabled
	policy.enabled = true
	var described: BakedEdges = BakedEdges.of(catalogue)
	var hidden: int = 0
	var cut: PackedStringArray = []
	for id: String in catalogue.room_table.ids():
		if not "DOOR" in catalogue.room_table.exit_of(id, "down").get("flags", []) or not policy.way_unknown(catalogue, id, "down") \
				or (described != null and described.described(id, "down")):
			continue
		hidden += 1
		if RoomFloor.of(catalogue, overlay, id, policy).down_hole.has_area():
			cut.append(id)
	check(hidden > 0 and cut.is_empty(), "No floor of %d rooms with a hidden way down not found is cut: %d are, %s" % [hidden, cut.size(), cut.slice(0, 10)])

	const ROOM: String = "774"
	check(policy.way_unknown(catalogue, ROOM, "down"), "%s's way down is hidden and not found" % ROOM)
	policy.visit(ROOM)
	await go(ROOM)
	var view: MapRoomView = app.window.views[ROOM]
	var downs: Array[String] = ["down"]
	var middle: Vector2 = RoomSpots.hole_rect(RoomAnchors.resolve(catalogue, overlay, ROOM, downs)["exit:down"]).get_center()
	floor_is_whole(catalogue, ROOM, middle, "not found")

	app.discovery.learn_discovery_secret(ROOM, "down", "searched")
	await settle_scene()
	view = app.window.views[ROOM]
	check(not floor_drawn_at(view, middle), "%s: found while the character stands there, the floor opens" % ROOM)
	check(RoomExits.stair_hole(view).has_area() and RoomExits.in_stairwell(view, Vector3(middle.x, 0.0, middle.y), 0.1),
		"%s, found: figures and props keep off the opening" % ROOM)
	var spot := Vector3(player_spot(view).x, 0.0, player_spot(view).y)
	check(not RoomExits.in_stairwell(view, spot, 0.0)
		and not RoomArea.walked_in(catalogue.layout, app.window.places(ROOM), ROOM, Vector3(middle.x, 0.0, middle.y)).is_equal_approx(Vector3(middle.x, 0.0, middle.y)),
		"%s, found: the marker and the walk keep off the opening" % ROOM)
	check(view.stair_frames.has("down") and view.stair_frames["down"].is_visible_in_tree(), "%s, found: the way shows" % ROOM)
	policy.enabled = fog

func covers_opening(view: MapRoomView, named: String) -> void:
	var piece: MeshInstance3D = lid_node(view, named)
	if piece == null:
		check(false, "%s's way down has its %s" % [view.id, named])
		return
	var covered: Dictionary = WayMouth.cover(WayMouth.stamped(view, "down", view.anchors.get("exit:down", {})), "down")
	var middle: Vector3 = covered["center"]
	var hole := Rect2(Vector2(middle.x, middle.z) - (covered["size"] as Vector2) / 2.0, covered["size"])
	var box: AABB = piece.transform * piece.mesh.get_aabb()
	var flat := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
	var plank: bool = not piece.has_meta("made")
	check(flat.grow(0.02).encloses(hole) and (not plank or hole.grow(WayMouth.CLEAR + WayMouth.BAND - WayShape.opening_margin() + 0.02).encloses(flat)),
		"%s's way down: its %s (%s) covers its whole opening %s" % [view.id, named, flat, hole])

func blocked(meshes: Array[PackedVector3Array], from: Vector3, to: Vector3) -> bool:
	var low: Vector3 = from.min(to) - Vector3.ONE * 0.01
	var high: Vector3 = from.max(to) + Vector3.ONE * 0.01
	for mesh: PackedVector3Array in meshes:
		for i: int in range(0, mesh.size() - 2, 3):
			var a: Vector3 = mesh[i]
			var b: Vector3 = mesh[i + 1]
			var c: Vector3 = mesh[i + 2]
			if maxf(a.x, maxf(b.x, c.x)) < low.x or minf(a.x, minf(b.x, c.x)) > high.x \
					or maxf(a.y, maxf(b.y, c.y)) < low.y or minf(a.y, minf(b.y, c.y)) > high.y \
					or maxf(a.z, maxf(b.z, c.z)) < low.z or minf(a.z, minf(b.z, c.z)) > high.z:
				continue
			if Geometry3D.segment_intersects_triangle(from, to, a, b, c) != null:
				return true
	return false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay

	var down: Dictionary = RoomLayout.placed_ways(catalogue, overlay, "60221").get("down", {})
	var up: Dictionary = RoomLayout.placed_ways(catalogue, overlay, "60222").get("up", {})
	check(str(down.get("way", "")) == "trapdoor" and bool(down.get("way_door", false)) and not WayShape.arrow_only(down),
		"The Ice Mound's way down is a trapdoor with its door, built: %s" % [down])
	check(str(down.get("placed_by", "")) == "hand" and str(up.get("placed_by", "")) == "hand",
		"Both ends of the Ice Mound's shaft are placed by hand: %s, %s" % [down.get("placed_by"), up.get("placed_by")])
	var at_down: Vector3 = WayShape.point(down)
	var at_up: Vector3 = WayShape.point(up)
	check(Vector2(at_down.x - at_up.x, at_down.z - at_up.z).length() < 0.01,
		"and stand over each other: %s and %s" % [at_down, at_up])

	await go("60221")
	var view: MapRoomView = app.window.views["60221"]
	var descent: Node3D = view.find_child("Descent", true, false)
	check(descent != null and descent.is_visible_in_tree(), "The Ice Mound's way down is drawn")
	if descent != null:
		var pieces: int = 0
		for node: Node in descent.find_children("*", "MeshInstance3D", true, false):
			pieces += int((node as MeshInstance3D).is_visible_in_tree())
		check(pieces >= 2, "with its pieces: %d meshes" % pieces)
		var arrow: Node = descent.find_child(RoomExits.WAY_ARROW + "down", true, false)
		check(arrow != null and (arrow as Node3D).is_visible_in_tree(), "and its arrow")
		check(view.get_node_or_null("Hatch_down/DoorLeaf") != null, "and its hatch's leaf")
		var target: Vector3 = descent.global_position + Vector3.UP * 0.3
		var meshes: Array[PackedVector3Array] = []
		gather(app.window, ["Descent", "Hatch_down"], meshes)
		var eyes: Dictionary = {
			"the body's eyes at the room's middle": view.global_position + Vector3.UP * 1.7,
			"the body's eyes coming in from the west": view.global_position + Vector3(-6.5, 1.7, 0.0),
			"the map camera, north at the steepest": target + Vector3(0.0, sin(1.35), cos(1.35)) * 40.0,
		}
		for eye: String in eyes:
			check(not blocked(meshes, eyes[eye], target), "The hatch is in sight of %s" % eye)
		var play := Vector3(0.0, sin(0.8), cos(0.8)) * 40.0
		var middle: Vector3 = view.global_position + Vector3.UP * 0.3
		var middle_seen: bool = not blocked(meshes, middle + play, middle)
		check(not middle_seen or not blocked(meshes, target + play, target),
			"At the play angle the hatch is seen wherever the floor's middle is (middle seen: %s)" % middle_seen)
	check(app.walker.step_way("60221", "60222") == "down" and app.walker.step_way("60222", "60221") == "up",
		"The way down from the Ice Mound and back up is climbed: %s, %s" % [app.walker.step_way("60221", "60222"),
			app.walker.step_way("60222", "60221")])

	var fog: bool = DiscoveryPolicy.of(catalogue).enabled
	DiscoveryPolicy.of(catalogue).enabled = true
	DiscoveryPolicy.of(catalogue).visit("12926")
	await go("12926")
	var field: MapRoomView = app.window.views["12926"]
	var darkness: Dictionary = catalogue.room_table.exit_of("12926", "down")
	var described: BakedEdges = BakedEdges.of(catalogue)
	check_eq(DiscoveryPolicy.of(catalogue).way_unknown(catalogue, "12926", "down"), MapPresentation.secret_door(darkness),
		"with discovery on, a secret way not found yet is unknown to the game")
	if DiscoveryPolicy.of(catalogue).way_unknown(catalogue, "12926", "down") and (described == null or not described.described("12926", "down")):
		check(shown_meshes(field.get_node_or_null("Hatch_down")) == 0,
			"12926's hidden way down shows nothing at its spot until found (ADR 0327: no cover, patch or slab)")
		check(not field.stair_frames.has("down") and not field.anchors.has("exit:down"),
			"and no piece, throat, ring or arrow")
		app.discovery.learn_discovery_secret("12926", "down", "searched")
		await settle_scene()
		field = app.window.views["12926"]
		check(lid_node(field, "DoorLeaf") != null, "found, its lid lies there at once")
		check(field.stair_frames.has("down") and field.stair_frames["down"].is_visible_in_tree() and field.stair_frames["down"].get_child_count() > 0,
			"found, the way shows whole: its piece and its arrow")
	DiscoveryPolicy.of(catalogue).enabled = fog
	covers_opening(field, "DoorLeaf")
	check(WayLid.set_door_open(field, "down", true, false) or WayLid.door_open(field, "down"), "12926's trapdoor opens")
	check(str(field.anchors.get("exit:down", {}).get("way", "")) == "stairs", "12926's way down is the edge's stairs")
	opening_shown(field)
	if field.surfaced and LandHoles.opening_of(field).has_area():
		app.world_terrain.follow_way_holes()
		var mine: Array[Rect2] = LandHoles.of_views({field.id: field})
		var cut: bool = false
		for rect: Rect2 in app.world_terrain.cuts_of(&"ways"):
			cut = cut or (not mine.is_empty() and rect.has_point(app.world_terrain.plan_of(mine[0]).get_center()))
		var well_node: Node = field.find_child("Descent", true, false)
		check(well_node != null and well_node.find_child("Well", true, false) != null and well_node.find_children("*", "MeshInstance3D", true, false).size() > 2,
			"12926's real well and its way are built under the land's hole")
		check(cut and app.world_terrain.cuts_drawn() > 0, "the land cuts 12926's way down's opening (%d cuts drawn)" % app.world_terrain.cuts_drawn())
	for other: String in app.window.views:
		var built: MapRoomView = app.window.views[other]
		if is_instance_valid(built) and built.surfaced:
			opening_shown(built)

	await hidden_floor_stays_whole(catalogue, overlay)

	await go("110683")
	var gulf: MapRoomView = app.window.views.get("110683")
	var gulf_arrow: Node = gulf.find_child(RoomExits.WAY_ARROW + "down", true, false) if gulf != null else null
	check(gulf != null and gulf.miniature, "The Shallow Gulf is a room of a miniature")
	check(gulf_arrow != null and (gulf_arrow as Node3D).is_visible_in_tree(), "and shows the arrow over its way down")

	var exits: int = 0
	var doors: int = 0
	var missing: PackedStringArray = []
	var bare_doors: PackedStringArray = []
	var deep: PackedStringArray = []
	var quiet: int = 0
	var layout: MapLayout = catalogue.layout
	var cache: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		var room_exits: Dictionary = catalogue.exits_of(id)
		for direction: String in ["up", "down"]:
			var entry: Dictionary = room_exits.get(direction, {})
			if not MapPresentation.visible_exit(entry):
				continue
			var far: String = RoomWays.far_end(catalogue, id, direction)
			if far.is_empty() or not catalogue.room_table.has(far):
				continue
			exits += 1
			var door: bool = "DOOR" in entry.get("flags", [])
			doors += int(door)
			var way: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache).get(direction, {})
			if way.is_empty():
				missing.append("%s %s" % [id, direction])
				continue
			if door and WayShape.arrow_only(way):
				var back: Dictionary = RoomLayout.placed_ways(catalogue, overlay, far, [], cache).get("down" if direction == "up" else "up", {})
				if back.is_empty() or WayShape.arrow_only(back):
					bare_doors.append("%s %s -> %s" % [id, direction, far])
			var offset: Vector3i = layout.cell_of(far) - layout.cell_of(id)
			if door and layout.frame_of(far) == layout.frame_of(id) and offset.x == 0 and offset.y == 0 and absi(offset.z) > 1 \
					and str(way.get("placed_by", "")) in ["default", "toward"]:
				deep.append("%s %s -> %s (%d storeys, %s)" % [id, direction, far, absi(offset.z), way.get("placed_by")])
			if layout.realised(id) and (WayShape.arrow_only(way) or str(way.get("way", "")) == "water"):
				quiet += 1
	print("Map-wide: %d up or down exits to a room of the map, %d of them doors" % [exits, doors])
	check(missing.is_empty(), "Every one has a way placed: missing %s" % [missing])
	check(bare_doors.is_empty(), "No door up or down is its arrow alone at both ends: %s" % [bare_doors])
	print("  doors straight over each other more than a storey apart, placed by the default rules: %d %s" % [deep.size(), deep])
	print("  ways of miniatures' rooms shown by their arrow alone (kept since FIX.217): %d" % quiet)
	print("Door ways smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
