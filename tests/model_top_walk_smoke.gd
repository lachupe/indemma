# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const OFF_MOST: float = 0.5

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
		await check_climb(app, str(OverlayKeys.room_binding(key, app.catalogue)[0]))
	end_test()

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
	var climb: PackedVector3Array = app.walker.climb_of(id).route(foot, id)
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
	if meshes.is_empty():
		skip("the model %s is not installed" % top.gem)
		return
	var shapes: Array[TriangleMesh] = []
	for part: MeshInstance3D in meshes:
		shapes.append(part.mesh.generate_triangle_mesh())
	var spots := PackedVector3Array()
	for x: int in range(1, 7):
		for z: int in range(1, 7):
			var at := top.corner + top.size() * Vector2(x, z) / 7.0
			spots.append(top.on_top(top.place * Vector3(at.x, 0.0, at.y)))
	for point: Vector3 in top.climb:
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
