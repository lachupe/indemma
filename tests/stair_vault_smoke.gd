# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const MeshRays = preload("res://tests/mesh_rays.gd")

var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await create_timer(1.5).timeout
	for i: int in range(30):
		await process_frame

func dump(id: String, when: String) -> void:
	var view: MapRoomView = app.window.views.get(id)
	if view == null:
		print("PROBE %s %s: no view" % [when, id])
		return
	var plan: Dictionary = Ceiling.plan_for(view, app.catalogue, app.overlay)
	print("PROBE %s %s: ceiled %s open_over %s overhead %s walled %s kind %s painted %s unseen %s hole %s room_hole %s edge %.2f rise %.2f anchors_up %s" % [when, id,
		view.ceiled, view.open_over, view.overhead, app.window.turf_walled(id), plan["kind"], plan.get("painted"), plan.get("unseen"), plan["hole"], plan["room_hole"],
		float(plan["edge"]), float(plan["rise"]), view.anchors.get("exit:up", {})])
	print("PROBE %s %s plan: %s" % [when, id, plan])
	var node: MeshInstance3D = view.ceiling
	if node != null and node.mesh != null:
		var faces: PackedVector3Array = node.mesh.get_faces()
		for z: float in [-7.5, -5.0, -2.5, 0.0, 2.5, 5.0, 7.5]:
			var row: PackedStringArray = []
			for x: float in [-7.5, -5.0, -2.5, 0.0, 2.5, 5.0, 7.5]:
				row.append("%.2f" % MeshRays.over(faces, Vector3(x, 1.0, z)))
			print("PROBE   over z %.1f: %s" % [z, " ".join(row)])
	if node == null:
		print("PROBE %s %s: no ceiling node" % [when, id])
		return
	var parts: Array[Node] = [node]
	parts.append_array(node.find_children("*", "GeometryInstance3D", true, false))
	for part: Node in parts:
		var drawn := part as MeshInstance3D
		if drawn == null or drawn.mesh == null:
			print("PROBE   part %s %s" % [part.name, part.get_class()])
			continue
		print("PROBE   part %s visible %s layers %d surfaces %d override %s aabb %s" % [drawn.name, drawn.is_visible_in_tree(), drawn.layers,
			drawn.mesh.get_surface_count(), drawn.material_override, drawn.get_aabb()])
		for surface: int in range(drawn.mesh.get_surface_count()):
			var points: PackedVector3Array = drawn.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			var box := AABB(points[0], Vector3.ZERO)
			for point: Vector3 in points:
				box = box.expand(point)
			print("PROBE     surface %d vertices %d box %s override %s own %s" % [surface, points.size(), box,
				drawn.get_surface_override_material(surface), drawn.mesh.surface_get_material(surface)])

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
	for id: String in ["51"]:
		app.navigator.confirm_room(id, true)
		await settle_scene()
		app.camera_controller.set_first_person(true)
		await settle_scene()
		for shown: String in ["51", "52"]:
			dump(shown, "from " + id)
	check(false, "probe only")
	end_test(1)
