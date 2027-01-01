# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const WATCH_FRAMES: int = 40
const FAR_CELLS: float = 100.0
const POSE: float = 0.05
const RUBBLE: PackedStringArray = ["plug", "boulder", "heap"]
const Doors = preload("res://src/runtime/features/door_state.gd")

var app: MapExplorer
var window: MapWindow
var failed: bool = false

func run() -> void:
	var path := real_map_path()
	if path.is_empty():
		return
	InstanceSurround.threaded = false
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "load the map"):
		return
	window = app.window
	await town_gates_seen_from_beyond()
	await inner_doors_seen_from_beyond()
	await house_doors_seen_from_the_street()
	await secret_ways_unfound()
	await doors_between_unlike_rooms()
	if not failed:
		print("PASS: a way hangs one set of leaves, from its hinge where that stands and else from the known face, and an unfound secret hangs none")
	end_test(1 if failed else 0)

func leaf_rows(secret: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row_in: Variant in WayRecords.sides(app.catalogue).values():
		var row := TypedRead.dict_of(row_in)
		var faces := TypedRead.dict(row, "faces")
		var hinge := WayObject.hinge_of(row)
		if TypedRead.text(row, "drawer") == WayObject.DRAWER and WayRecords.shuts(row) and faces.size() == 2 and faces.has(hinge) \
				and TypedRead.text(TypedRead.dict(row, "leaf"), "kind", "none") != "none" and WayObject.frames_of(row).size() == 1 \
				and DiscoveryPolicy.row_conceals(row) == secret:
			out.append(row)
	return out

func other_face(row: Dictionary) -> Dictionary:
	var faces := TypedRead.dict(row, "faces")
	for f: String in faces:
		if f != WayObject.hinge_of(row) and not WayObject.leafless(row, f):
			return TypedRead.dict(faces, f)
	return {}

func hinge_room(row: Dictionary) -> String:
	return TypedRead.text(TypedRead.dict(TypedRead.dict(row, "faces"), WayObject.hinge_of(row)), "room")

func town_gates_seen_from_beyond() -> void:
	var sides := 0
	for gate: Dictionary in leaf_rows(false):
		if TypedRead.dict(TypedRead.dict(gate, "leaf"), "hung").is_empty():
			continue
		var face := other_face(gate)
		if face.is_empty():
			continue
		sides += 1
		await gate_round(gate, face)
		check_eq(centres(TypedRead.text(gate, "key")).size(), 2, "%s is a gate of two leaves" % gate.get("key"))
	check(sides >= 2, "both gates of Bree have a side whose leaves hang in the room beyond: %d" % sides)

func inner_doors_seen_from_beyond() -> void:
	var homes := BuildingIndex.resolved(app.catalogue, "homes")
	var tried := 0
	var seen := 0
	for row: Dictionary in leaf_rows(false):
		var face := other_face(row)
		var house := hinge_room(row)
		var near := TypedRead.text(face, "room")
		if face.is_empty() or not TypedRead.dict(TypedRead.dict(row, "leaf"), "hung").is_empty() \
				or not homes.has(house) or homes.get(near) != homes.get(house):
			continue
		tried += 1
		await stand_knowing(near)
		if app.catalogue.drawn(house) or standing(TypedRead.text(row, "key")).size() != 1:
			continue
		seen += 1
		await gate_round(row, face)
		if seen >= 3:
			break
	check(seen >= 1, "a door inside a house hangs from the known room: %d of %d tried" % [seen, tried])

func gate_round(gate: Dictionary, face: Dictionary) -> void:
	var key := TypedRead.text(gate, "key")
	var room := TypedRead.text(face, "room")
	var beyond := hinge_room(gate)
	var said := "%s from %s" % [key, room]
	await stand_knowing(room)
	check(not app.catalogue.drawn(beyond), "%s: %s is not known" % [said, beyond])
	set_door(face, false)
	await swung()
	one_set(key, 0, said + ", shut, the far room unknown")
	var leaves := centres(key).size()
	var shut_far := centres(key)
	set_door(face, true)
	await swung()
	var open_far := centres(key)
	check(all_open(key) and not same_places(shut_far, open_far), said + " swings open")
	await whole_map_switched(key, said + ", the far room unknown")
	await learn_watching(key, beyond, true, said + ", learnt while open")
	check(all_open(key), said + ": the leaves handed over stand open")
	await whole_map_switched(key, said + ", both rooms known")
	check(same_places(centres(key), open_far), "%s: open, the hinge's leaves stand where the far face's stood: %s / %s" % [said, centres(key), open_far])
	set_door(face, false)
	await swung()
	check(same_places(centres(key), shut_far), "%s: shut, the hinge's leaves stand where the far face's stood: %s / %s" % [said, centres(key), shut_far])
	set_door(face, true)
	await swung()
	await stand_knowing(room)
	one_set(key, leaves, said + ", the far room hidden again")
	check(all_open(key), said + ": hidden again, still open")
	window.set_details_shown(false)
	await stand_knowing(room)
	check(standing(key).is_empty(), said + ": built again in the whole-map view, no leaf shows")
	window.set_details_shown(true)
	await swung()
	one_set(key, leaves, said + ", shown after being built unseen")
	await stand_knowing(far_from(room))
	check(window.view_of(room) == null and standing(key).is_empty(), said + ": unloaded, nothing of it stands")
	await stand_knowing(room)
	one_set(key, leaves, said + ", unloaded and loaded again")
	check_eq(all_open(key), said_open(face), said + ": loaded again, as the door state says")
	set_door(face, true)
	await swung()
	window.reload_visuals(true)
	window.settle_now()
	if not await await_window(window, window.settled):
		return
	await swung()
	one_set(key, leaves, said + ", built again while open")
	check(all_open(key), said + ": built again, still open")
	set_door(face, false)
	await swung()
	check(same_places(centres(key), shut_far), said + ": loaded again and shut, in its old place")

func whole_map_switched(key: String, said: String) -> void:
	var before := builds(key)
	window.set_details_shown(false)
	await swung()
	check_eq(builds(key), before, said + ": the whole-map view builds no leaf that is not shown")
	window.set_details_shown(true)
	await swung()
	check_eq(builds(key), before, said + ": back from it, the leaves stand as built")
	one_set(key, 0, said + ", back from the whole-map view")

func builds(key: String) -> Array[String]:
	var out: Array[String] = []
	for node: Node in get_nodes_in_group(WayObject.GROUP):
		var way := node as WayObject
		if way != null and way.row.get("key") == key and not way.is_queued_for_deletion():
			out.append("%s %d %d %s" % [way.name, way.get_instance_id(), way.made, way.standing_in])
	out.sort()
	return out

func house_doors_seen_from_the_street() -> void:
	var houses := BuildingIndex.resolved(app.catalogue, "houses")
	var homes := BuildingIndex.resolved(app.catalogue, "homes")
	var tried := 0
	var seen := 0
	for row: Dictionary in leaf_rows(false):
		var face := other_face(row)
		var house := hinge_room(row)
		var street := TypedRead.text(face, "room")
		if face.is_empty() or not houses.has(house) or (homes.has(street) and homes.get(street) == homes.get(house)):
			continue
		var key := TypedRead.text(row, "key")
		tried += 1
		await stand_knowing(street)
		if not window.house_fronts.fronts.has(house) or app.catalogue.drawn(house):
			continue
		seen += 1
		var said := "%s from the street %s" % [key, street]
		one_set(key, 0, said + ", the house unknown")
		await learn_watching(key, house, false, said + ", the house learnt")
		await stand_knowing(street)
		one_set(key, 0, said + ", the house hidden again")
		await stand_knowing(street, false)
		one_set(key, 0, said + ", discovery off")
		await stand_knowing(house, false)
		one_set(key, 0, "%s from inside %s, discovery off" % [key, house])
		await stand_knowing(house)
		one_set(key, 0, "%s from inside %s, the house known" % [key, house])
		if seen >= 3:
			break
	check(seen >= 1, "a house front hangs a door beside a known street: %d of %d tried" % [seen, tried])

func secret_ways_unfound() -> void:
	var seen := 0
	for row: Dictionary in leaf_rows(true):
		var face := other_face(row)
		var street := TypedRead.text(face, "room")
		if face.is_empty() or WayObject.placed(app.catalogue, row) != row or not app.catalogue.room_table.has(street):
			continue
		await stand_knowing(street)
		if app.catalogue.drawn(hinge_room(row)) or window.view_of(street) == null:
			continue
		check_eq(standing(TypedRead.text(row, "key")).size(), 0, "%s unfound from %s hangs no leaf" % [row.get("key"), street])
		seen += 1
		if seen >= 3:
			break
	check(seen >= 1, "an unfound secret way was looked at")

func doors_between_unlike_rooms() -> void:
	var layout := app.catalogue.layout
	await unlike_pair("of another size", func(_key: String, house: String, near: String) -> bool:
		return absf(MapLayout.room_scale(layout, house) / MapLayout.room_scale(layout, near) - 1.0) > 0.25)
	await unlike_pair("on another floor", func(_key: String, house: String, near: String) -> bool:
		return not (layout.ground.surfaced(house) and layout.ground.surfaced(near)) \
			and absf(RectIndex.room_transform(layout, house).origin.y - RectIndex.room_transform(layout, near).origin.y) > 1.0)
	await unlike_pair("on another floor of the same space", func(_key: String, house: String, near: String) -> bool:
		var frame := layout.frame_of(house)
		return frame != MapLayout.WORLD and layout.frame_of(near) == frame \
			and absf(layout.ground.room_floor(house) - layout.ground.room_floor(near)) > 0.25)
	await unlike_pair("beyond a gate with leaves of its own", func(key: String, _house: String, _near: String) -> bool:
		return not TypedRead.dict(HouseKitCrown.gate_model(key), "leaves").is_empty())
	await unlike_pair("beyond the gate of a city", func(key: String, _house: String, _near: String) -> bool:
		return not MallornFrames.gate_of(key).is_empty())
	await unlike_pair("behind a cloth on a wall of another depth", func(key: String, house: String, near: String) -> bool:
		return kind_of(key) == "cloth" and wall_depths(key, house).distance_to(wall_depths(key, near)) > POSE * 2.0)
	await unlike_pair("behind a growth on another edge", func(key: String, house: String, near: String) -> bool:
		return kind_of(key) == "thicket" and edge_of(key, house) != edge_of(key, near))
	await unlike_pair("behind rubble over a way hidden from that room only", func(key: String, house: String, near: String) -> bool:
		return RUBBLE.has(kind_of(key)) and hidden_from_the_first_only(key, house, near))

func kind_of(key: String) -> String:
	return TypedRead.text(TypedRead.dict(row_of(key), "leaf"), "kind")

func row_of(key: String) -> Dictionary:
	for row: Dictionary in leaf_rows(false):
		if TypedRead.text(row, "key") == key:
			return row
	return {}

func side_in(key: String, room: String) -> int:
	var faces := TypedRead.dict(row_of(key), "faces")
	for f: String in faces:
		if TypedRead.text(TypedRead.dict(faces, f), "room") == room:
			return Grid.SIDES.find(TypedRead.text(TypedRead.dict(faces, f), "dir"))
	return -1

func hidden_from_the_first_only(key: String, house: String, near: String) -> bool:
	var policy := DiscoveryPolicy.of(app.catalogue)
	policy.configure(app.catalogue, {}, true)
	policy.visit(near)
	var one := side_in(key, house)
	var other := side_in(key, near)
	return one >= 0 and other >= 0 and policy.way_unknown(app.catalogue, house, Grid.SIDES[one]) \
		and not policy.way_unknown(app.catalogue, near, Grid.SIDES[other])

func pieces(key: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for way: WayObject in standing(key):
		for leaf: MeshInstance3D in shown_leaves(way):
			out.append(leaf)
			for node: Node in leaf.find_children("*", "MeshInstance3D", true, false):
				if (node as MeshInstance3D).is_visible_in_tree():
					out.append(node as MeshInstance3D)
	return out

func boxed(meshes: Array[MeshInstance3D]) -> AABB:
	var out := AABB()
	for index: int in meshes.size():
		var box := meshes[index].global_transform * meshes[index].get_aabb()
		out = box if index == 0 else out.merge(box)
	return out

func shown_as(key: String) -> Array:
	var labels := 0
	for way: WayObject in standing(key):
		labels += 1 if way.label != null and way.label.is_visible_in_tree() else 0
	return [standing(key).size(), pieces(key).size(), labels, all_open(key)]

func wall_depths(key: String, room: String) -> Vector2:
	var ways := BakedEdges.of(app.catalogue)
	var side := side_in(key, room)
	return SidePieces.of(ways).wall_face_depths(ways, room, side, RectIndex.side_normal(side)) if side >= 0 else Vector2.ZERO

func edge_of(key: String, room: String) -> String:
	return MapRoomView.cell_edge_key(app.catalogue.layout.cell_of(room), side_in(key, room))

func unlike_pair(how: String, unlike: Callable) -> void:
	var seen := false
	for row: Dictionary in leaf_rows(false):
		var face := other_face(row)
		var house := hinge_room(row)
		var near := TypedRead.text(face, "room")
		if face.is_empty() or not TypedRead.dict(TypedRead.dict(row, "leaf"), "hung").is_empty() or not unlike.call(TypedRead.text(row, "key"), house, near):
			continue
		var key := TypedRead.text(row, "key")
		var said := "%s from %s, the far room %s" % [key, near, how]
		await stand_knowing(near)
		if app.catalogue.drawn(house) or standing(key).size() != 1:
			continue
		seen = true
		var stood := bounds(key)
		var heaped := boxed(pieces(key))
		var shown := shown_as(key)
		await learn_watching(key, house, false, said)
		await stand_knowing(house)
		var ways := standing(key)
		check(ways.size() == 1 and ways[0].face == WayObject.hinge_of(row), said + ": the hinge face hangs it from its own room")
		var hung := bounds(key)
		check(stood.size.distance_to(hung.size) < POSE, "%s: the leaf has the hinge's size: %s / %s" % [said, stood.size, hung.size])
		check(absf(stood.position.y - hung.position.y) < POSE, "%s: the leaf has the hinge's foot: %.2f / %.2f" % [said, stood.position.y, hung.position.y])
		check(stood.get_center().distance_to(hung.get_center()) < POSE, "%s: the leaf has the hinge's place: %s / %s" % [said, stood.get_center(), hung.get_center()])
		if RUBBLE.has(kind_of(key)):
			var whole := boxed(pieces(key))
			check_eq(shown, shown_as(key), said + ": as many ways, pieces and labels as from the hinge, and as shut")
			check(heaped.position.distance_to(whole.position) < POSE and heaped.end.distance_to(whole.end) < POSE,
				"%s: the heap covers and faces as from the hinge: %s / %s" % [said, heaped, whole])
		break
	check(seen, "a door to a room %s is seen from the known side" % how)

func bounds(key: String) -> AABB:
	var out := AABB()
	var begun := false
	for way: WayObject in standing(key):
		for leaf: MeshInstance3D in shown_leaves(way):
			var box := leaf.global_transform * leaf.get_aabb()
			out = out.merge(box) if begun else box
			begun = true
	return out

func stand_knowing(room: String, hiding: bool = true) -> void:
	var policy := DiscoveryPolicy.of(app.catalogue)
	policy.configure(app.catalogue, {}, hiding)
	policy.visit(room)
	app.navigator.request_room(room, true)
	window.reload_visuals(true)
	window.settle_now()
	if not await await_window(window, window.settled):
		return
	await swung()

func learn_watching(key: String, beyond: String, open: bool, said: String) -> void:
	DiscoveryPolicy.of(app.catalogue).visit(beyond)
	var learnt: Array[String] = [beyond]
	app.discovery.refresh_discovery(false, learnt)
	var counts: Dictionary[int, bool] = {}
	var snapped := false
	for frame: int in WATCH_FRAMES:
		await process_frame
		counts[standing(key).size()] = true
		snapped = snapped or (open and not all_open(key))
	window.settle_now()
	if not await await_window(window, window.settled):
		return
	await swung()
	check(counts.size() == 1 and counts.has(1), "%s: every frame shows one set of leaves: %s" % [said, counts.keys()])
	check(not snapped, said + ": no leaf is seen part way")
	one_set(key, 0, said)

func standing(key: String) -> Array[WayObject]:
	var out: Array[WayObject] = []
	for node: Node in get_nodes_in_group(WayObject.GROUP):
		var way := node as WayObject
		if way != null and way.row.get("key") == key and not way.is_queued_for_deletion() and not shown_leaves(way).is_empty():
			out.append(way)
	return out

func shown_leaves(way: WayObject) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for leaf: MeshInstance3D in WayObject.hung_leaves(way):
		if leaf.is_visible_in_tree():
			out.append(leaf)
	return out

func one_set(key: String, leaves: int, said: String) -> void:
	var ways := standing(key)
	check_eq(ways.size(), 1, "%s: one way hangs the leaves" % said)
	if ways.size() == 1 and leaves > 0:
		check_eq(shown_leaves(ways[0]).size(), leaves, "%s: its leaves" % said)

func centres(key: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for way: WayObject in standing(key):
		for leaf: MeshInstance3D in shown_leaves(way):
			out.append(leaf.global_transform * leaf.get_aabb().get_center())
	return out

func same_places(one: Array[Vector3], other: Array[Vector3]) -> bool:
	return one.size() == other.size() and one.all(func(at: Vector3) -> bool:
		return other.any(func(by: Vector3) -> bool: return at.distance_to(by) < POSE))

func all_open(key: String) -> bool:
	var ways := standing(key)
	return not ways.is_empty() and ways.all(func(way: WayObject) -> bool:
		return shown_leaves(way).all(func(leaf: MeshInstance3D) -> bool:
			return Door.of(leaf).open and is_equal_approx(Door.of(leaf).angle, Door.of(leaf).open_angle)))

func set_door(face: Dictionary, open: bool) -> void:
	var doors := WayObject.doors_in(self) as Doors
	var key := Doors.key_of(app.catalogue, TypedRead.text(face, "room"))
	doors.room = key
	doors.open[WayRecords.exit_of(face)] = open
	doors.refresh_ways(key)

func said_open(face: Dictionary) -> bool:
	var doors := WayObject.doors_in(self) as Doors
	return doors.is_open(Doors.key_of(app.catalogue, TypedRead.text(face, "room")), WayRecords.exit_of(face))

func swung() -> void:
	await process_frame
	await create_timer(Door.SWING_SECONDS * 2.0).timeout

func far_from(room: String) -> String:
	var layout := app.catalogue.layout
	var from := layout.centre_of(room)
	for row: Dictionary in leaf_rows(false):
		var id := hinge_room(row)
		if layout.centre_of(id).distance_to(from) > FAR_CELLS:
			return id
	check(false, "a room far from %s" % room)
	return room
