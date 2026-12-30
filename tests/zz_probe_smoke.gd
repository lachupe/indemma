# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const SightSurface = preload("res://tools/lib/sight_surface.gd")
const EYE := Vector3(6765.0, 1.55, 512.0)

var app: Node
var drawn: Array = []
var shapes: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func gather(node: Node) -> void:
	var mesh := node as MeshInstance3D
	if mesh != null and mesh.mesh != null and mesh.is_visible_in_tree():
		var culls := PackedInt32Array()
		for surface: int in mesh.mesh.get_surface_count():
			culls.append(SightSurface.cull_of(mesh.get_active_material(surface)))
		drawn.append([mesh, mesh.mesh, mesh.global_transform, culls])
	var batch := node as MultiMeshInstance3D
	if batch != null and batch.is_visible_in_tree() and batch.multimesh != null and batch.multimesh.mesh != null:
		var parts: Array = SightLand.parts_of(batch) if batch.is_in_group(SightLand.GROUP) else []
		print("probe batch %s parts %d count %d" % [str(batch.get_path()).right(90), parts.size(), batch.multimesh.instance_count])
		for part: Array in parts:
			var mesh_of: Mesh = part[0]
			var culls := PackedInt32Array()
			for surface: int in mesh_of.get_surface_count():
				culls.append(SightSurface.cull_of(mesh_of.surface_get_material(surface)))
			drawn.append([batch, mesh_of, batch.global_transform * (part[1] as Transform3D), culls])
	for child: Node in node.get_children():
		gather(child)

func nearest(from: Vector3, to: Vector3) -> Dictionary:
	var best: Dictionary = {}
	for entry: Array in drawn:
		var mesh: Mesh = entry[1]
		var placed: Transform3D = entry[2]
		var box: AABB = placed * mesh.get_aabb()
		if not box.grow(0.05).intersects_segment(from, to):
			continue
		var key: int = mesh.get_instance_id()
		if not shapes.has(key):
			shapes[key] = SightSurface.shapes(mesh)
		var held: Array[TriangleMesh] = shapes[key]
		var hits: Array[Dictionary] = SightSurface.crossed(held, entry[3], placed, from, to)
		if not hits.is_empty() and (best.is_empty() or float(hits[0]["along"]) < float(best["along"])):
			best = hits[0]
			best["node"] = entry[0]
	return best

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(real_map_path(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.navigator.confirm_room("8137", true)
	for i: int in range(60):
		await process_frame
	app.camera_controller.set_first_person(true)
	for i: int in range(400):
		await process_frame
	gather(app)
	print("probe drawn %d, figure at %s" % [drawn.size(), app.contexts.body.actor.global_position])
	var sky: int = 0
	var eye := Vector3(6767.5, 1.55, 509.5)
	for bearing: int in range(92, 120, 3):
		var h := deg_to_rad(float(bearing))
		var last: String = ""
		var last_y: float = 0.0
		var from_sky: float = -1.0
		for step: int in range(0, 200):
			var elevation: float = 25.0 + 0.2 * step
			var e := deg_to_rad(elevation)
			var dir := Vector3(sin(h) * cos(e), sin(e), -cos(h) * cos(e))
			var hit: Dictionary = nearest(eye, eye + dir * 200.0)
			var named: String = "SKY" if hit.is_empty() else str((hit["node"] as Node).get_path()).right(70) + " " + str(hit["face"])
			if named != last:
				print("probe bearing %d from elev %.1f: %s at %s" % [bearing, elevation, named, "-" if hit.is_empty() else str(hit["at"])])
				last = named
	end_test(0)
