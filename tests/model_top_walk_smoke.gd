# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const StairWalk = preload("res://tests/stair_walk.gd")
const OFF_MOST: float = 0.5
const STAIR_SECONDS: float = 6.0
const AT_ENDS: int = 2

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var app: Node = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	for key: String in ModelTop.rows():
		var id: String = str(OverlayKeys.room_binding(key, app.catalogue)[0])
		if TypedRead.arr(TypedRead.dict(ModelTop.rows(), key), "heights").is_empty():
			await check_stair(app as MapExplorer, id)
		else:
			await check_climb(app, id)
	end_test()

func climb_to(app: MapExplorer, id: String) -> ModelTop:
	for top: ModelTop in app.walker.climbs_of(id):
		if top.room == id:
			return top
	return null

func check_stair(app: MapExplorer, id: String) -> void:
	var top: ModelTop = climb_to(app, id)
	check(top != null, "the stair up to %s is drawn" % id)
	if top == null:
		return
	check(app.walker.top_of(id) == null, "%s is stood on by its own floor" % id)
	for ends: PackedStringArray in [PackedStringArray([top.foot, id]), PackedStringArray([id, top.foot])]:
		await stand_at(app, ends[0])
		app.navigator.confirm_room(ends[1])
		await await_frames_until(app.actor.moving, 30.0)
		await check_on_stair(app, ends[0], ends[1], app.walker.player_spot(ends[0], ""), 0, 0.0, "from %s to %s" % [ends[0], ends[1]])
		await stand_at(app, ends[0])
		app.walker.walk_into(app.actor, ends[0], ends[1], STAIR_SECONDS)
		var joined: int = await half_way(app, ends[1], ends[0])
		app.walker.walk_into(app.actor, ends[1], ends[0], STAIR_SECONDS)
		await check_on_stair(app, ends[1], ends[0], app.actor.position, joined, 0.5, "back to %s from half way" % ends[0])
	await check_over_landing(app, top.foot, id)
	await stand_at(app, top.foot)
	top = climb_to(app, id)
	for way: PackedStringArray in [PackedStringArray([top.foot, "up"]), PackedStringArray([id, "down"])]:
		var view: MapRoomView = app.window.view_of(way[0])
		check(view != null and view.find_child("WayArrow_" + way[1], true, false) != null, "the way %s is shown at %s" % [way[1], way[0]])
	var seat: MapRoomView = app.window.view_of(top.seat)
	check(seat != null, "the room %s is built, which holds the stair" % top.seat)
	if seat != null:
		check_drawn(seat, top)

func stand_at(app: MapExplorer, id: String) -> void:
	app.actor.stop_moving()
	app.navigator.confirm_room(id, true)
	await await_window(app.window)
	await settle(4)
	app.actor.snap(app.walker.player_spot(id, ""))

func climb_between(app: MapExplorer, from: String, to: String) -> PackedVector3Array:
	return ModelTop.joining(app.walker.climbs_of(to), from, to).route(from, to)

func half_way(app: MapExplorer, from: String, to: String) -> int:
	var back: PackedVector3Array = climb_between(app, from, to)
	while app.actor.moving():
		var joined: int = ModelTop.on_climb(back, app.actor.position)
		if joined >= 0 and joined <= back.size() / 2:
			return joined
		await process_frame
	check(false, "the walk from %s is caught half way" % to)
	return 0

func check_on_stair(app: MapExplorer, from: String, to: String, start: Vector3, joined: int, least: float, label: String) -> void:
	var climb: PackedVector3Array = climb_between(app, from, to)
	var goal: Vector3 = app.walker.player_spot(to, "")
	var way := PackedVector3Array([start])
	if joined == 0:
		way.append_array(app.walker.path_within(from, start, climb[0]))
	var before: int = way.size()
	way.append_array(climb.slice(joined))
	way.append_array(app.walker.path_within(to, climb[-1], goal))
	await check_followed(app, way, StairWalk.legs(before, climb.size() - joined), least, label)
	check(app.actor.position.distance_to(app.walker.player_spot(to, "")) <= 1.0, "%s: it ends where the player stands" % label)

func check_followed(app: MapExplorer, way: PackedVector3Array, stair: Vector2i, least: float, label: String) -> void:
	check(app.actor.moving(), "%s: it walks" % label)
	var seen := StairWalk.new()
	await seen.follow(app.actor, way, stair)
	var round_: float = 0.0
	for k: int in range(stair.x + 1, stair.y):
		round_ += RectIndex.flat(way[k] - way[k - 1]).angle_to(RectIndex.flat(way[k + 1] - way[k]))
	check(seen.off <= OFF_MOST, "%s: it stays on the stair: %.2f off" % [label, seen.off])
	check(seen.looks > 10 and seen.least > least, "%s: it looks the way the stair goes: %.2f, %d looks" % [label, seen.least, seen.looks])
	check(seen.turned >= round_ * 0.75, "%s: it turns with the stair: %.2f of %.2f" % [label, seen.turned, round_])

func check_over_landing(app: MapExplorer, landing: String, id: String) -> void:
	var lower: ModelTop = climb_to(app, landing)
	if lower == null:
		return
	for ends: PackedStringArray in [PackedStringArray([lower.foot, landing, id]), PackedStringArray([id, landing, lower.foot])]:
		await stand_at(app, ends[0])
		app.walker.walk_into(app.actor, ends[0], ends[1], STAIR_SECONDS)
		await half_way(app, ends[1], ends[0])
		var first: PackedVector3Array = climb_between(app, ends[0], ends[1])
		first = first.slice(maxi(ModelTop.on_climb(first, app.actor.position), 0))
		var second: PackedVector3Array = climb_between(app, ends[1], ends[2])
		var way := PackedVector3Array([app.actor.position])
		way.append_array(first)
		way.append_array(app.walker.path_within(ends[1], first[-1], second[0]))
		var before: int = way.size()
		way.append_array(second)
		way.append_array(app.walker.path_within(ends[2], second[-1], app.walker.player_spot(ends[2], "")))
		app.walker.walk_into(app.actor, ends[1], ends[2], STAIR_SECONDS)
		await check_followed(app, way, StairWalk.legs(before, second.size()), 0.5, "on from %s without a stop, past %s" % [ends[0], landing])

func check_climb(app: Node, id: String) -> void:
	var top := ModelTop.atop(app.catalogue, id)
	check(top != null, "the model %s stands on is drawn" % id)
	if top == null:
		return
	var body: Node3D = app.contexts.body.actor
	for turn: Array in [[top.foot, true], [id, false], [top.foot, false], [id, true]]:
		app.navigator.confirm_room(str(turn[0]), turn[1])
		for i: int in range(150):
			await process_frame
		var here: ModelTop = app.walker.top_of(str(turn[0]))
		if str(turn[0]) == id:
			check(here.holds(body.global_position), "the figure is on the top of %s" % id)
			check(absf(body.global_position.y - here.height(body.global_position)) <= 0.1, "its feet are on the model in %s" % id)
			check(is_equal_approx(app.contexts.session.occupants.room_rect.get_area(), here.rect().get_area()), "the crowd has the top of %s for its floor" % id)
		else:
			check(body.global_position.distance_to(app.walker.player_spot(top.foot, "up")) <= 1.0, "it stands where the people of %s make room for it" % top.foot)
			check(here == null and absf(body.global_position.y - app.window.center(top.foot).y) <= 1.5, "back down it is on the ground of %s" % top.foot)
	await check_turned_back(app, id, top.foot, body)
	var view: MapRoomView = app.window.view_of(top.foot)
	if view != null:
		check_drawn(view, app.walker.top_of(id))
	check(view != null and view.find_child("WayArrow_up", true, false) != null, "the way up is shown at %s" % top.foot)

func check_turned_back(app: Node, id: String, foot: String, body: Node3D) -> void:
	app.navigator.confirm_room(foot, true)
	for i: int in range(60):
		await process_frame
	var climb: PackedVector3Array = ModelTop.joining(app.walker.climbs_of(id), foot, id).route(foot, id)
	body.global_position = climb[climb.size() / 2]
	app.walker.walk_into(body, foot, id, 0.8, "up")
	var highest: float = body.global_position.y
	var lowest: float = highest
	for i: int in range(150):
		await process_frame
		lowest = minf(lowest, body.global_position.y)
	check(lowest >= highest - 1.0, "from halfway up it goes on, not back to the foot: %.2f under %.2f" % [lowest, highest])
	app.navigator.confirm_room(foot, true)
	for i: int in range(60):
		await process_frame
	body.global_position = app.walker.player_spot(foot, "")
	var ground: float = body.global_position.y
	app.walker.walk_into(body, foot, id, 0.8, "up")
	await process_frame
	app.walker.walk_into(body, id, foot, 0.8, "down")
	highest = body.global_position.y
	for i: int in range(150):
		await process_frame
		highest = maxf(highest, body.global_position.y)
	check(highest - ground < absf(climb[-1].y - climb[0].y) * 0.5, "turned back at once nobody goes up the model: %.2f over %.2f" % [highest, ground])

func check_drawn(view: MapRoomView, top: ModelTop) -> void:
	var meshes: Array[MeshInstance3D] = []
	for child: Node in view.get_children():
		if str(child.get_meta("gem", "")) == top.gem:
			for part: Node in child.find_children("*", "MeshInstance3D", true, false):
				meshes.append(part as MeshInstance3D)
	var climb_only: bool = top.heights.is_empty()
	if meshes.is_empty():
		if climb_only:
			check(false, "the stair %s is installed" % top.gem)
		else:
			skip("the model %s is not installed" % top.gem)
		return
	var shapes: Array[TriangleMesh] = []
	for part: MeshInstance3D in meshes:
		shapes.append(part.mesh.generate_triangle_mesh())
	var spots := PackedVector3Array()
	if not climb_only:
		for x: int in range(1, 7):
			for z: int in range(1, 7):
				var at := top.corner + top.size() * Vector2(x, z) / 7.0
				spots.append(top.on_top(top.place * Vector3(at.x, 0.0, at.y)))
	for point: Vector3 in top.climb.slice(AT_ENDS, -AT_ENDS) if climb_only else top.climb:
		spots.append(top.place * point)
	var worst: float = 0.0
	for spot: Vector3 in spots:
		var drawn: float = -INF
		for i: int in meshes.size():
			var into: Transform3D = meshes[i].global_transform.affine_inverse()
			var hit: Dictionary = shapes[i].intersect_ray(into * (spot + Vector3.UP * 2.0), (into.basis * Vector3.DOWN).normalized())
			if not hit.is_empty():
				var on: Vector3 = hit["position"]
				drawn = maxf(drawn, (meshes[i].global_transform * on).y)
		worst = maxf(worst, absf(drawn - spot.y))
	print("  %s: the record is at most %.2f off the drawn model" % [top.room, worst])
	check(worst <= OFF_MOST, "the record of %s follows the drawn model (%.2f off)" % [top.room, worst])
