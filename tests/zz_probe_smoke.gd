# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var app: MapExplorer
var window: MapWindow
var tris: Array = []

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
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	window = app.window
	for job: Array in [["8050", AABB(Vector3(-9, -0.6, -9), Vector3(18, 1.4, 18))], ["103154", AABB(Vector3(4, -0.6, -9), Vector3(6.5, 4.5, 18))]]:
		var id: String = job[0]
		app.navigator.request_room(id, true)
		window.settle_now()
		if not await await_window(window, window.settled):
			return
		for i: int in 120:
			await process_frame
		var view := window.view_of(id)
		var box: AABB = job[1]
		box.position += view.global_position
		print("probe room %s at %s ways %s" % [id, view.global_position, app.layout.anchors_of(id) if app.layout.has_method("anchors_of") else ""])
		tris = []
		gather(app, box)
		report(id, view.global_position)
	end_test(0)

func gather(node: Node, box: AABB) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	var mesh := node as MeshInstance3D
	if mesh != null and mesh.mesh != null:
		add(mesh.mesh, mesh.global_transform, box, name_of(mesh), mesh)
	var many := node as MultiMeshInstance3D
	if many != null and many.multimesh != null and many.multimesh.mesh != null:
		var shown: int = many.multimesh.visible_instance_count
		for i: int in (many.multimesh.instance_count if shown < 0 else shown):
			add(many.multimesh.mesh, many.global_transform * many.multimesh.get_instance_transform(i), box, name_of(many) + "#%d" % i, many)
	for child: Node in node.get_children():
		gather(child, box)

func name_of(node: Node) -> String:
	var parts: Array[String] = []
	var at: Node = node
	for i: int in 4:
		if at == null:
			break
		parts.push_front(str(at.name))
		at = at.get_parent()
	return "/".join(parts)

func add(mesh: Mesh, placed: Transform3D, box: AABB, label: String, node: GeometryInstance3D) -> void:
	if not (placed * mesh.get_aabb()).intersects(box):
		return
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count: int = index.size() if not index.is_empty() else points.size()
		var material: Material = node.material_override if node.material_override != null else mesh.surface_get_material(surface)
		for i: int in range(0, count - 2, 3):
			var a: Vector3 = placed * points[index[i] if not index.is_empty() else i]
			var b: Vector3 = placed * points[index[i + 1] if not index.is_empty() else i + 1]
			var c: Vector3 = placed * points[index[i + 2] if not index.is_empty() else i + 2]
			var cross := (c - a).cross(b - a)
			if cross.length() < 0.0004:
				continue
			if not AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.005).intersects(box):
				continue
			tris.append([cross.normalized(), cross.normalized().dot(a), a, b, c, "%s s%d" % [label, surface], material])

func report(id: String, origin: Vector3) -> void:
	var bins: Dictionary = {}
	for t: Array in tris:
		var n: Vector3 = t[0]
		var key := Vector3i(roundi(n.x * 20.0), roundi(n.y * 20.0), roundi(n.z * 20.0))
		var d: int = floori(float(t[1]) * 100.0)
		var full := "%s:%d" % [key, d]
		if not bins.has(full):
			bins[full] = []
		(bins[full] as Array).append(t)
	var found: Dictionary = {}
	for key: String in bins:
		var list: Array = bins[key]
		for i: int in list.size():
			var p: Array = list[i]
			var n: Vector3 = p[0]
			var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var v := n.cross(u)
			var pa := flat(p, u, v)
			for j: int in range(i + 1, list.size()):
				var q: Array = list[j]
				if (q[0] as Vector3).dot(n) < 0.9995 or absf(float(q[1]) - float(p[1])) > 0.0015:
					continue
				var area: float = 0.0
				for poly: PackedVector2Array in Geometry2D.intersect_polygons(pa, flat(q, u, v)):
					area += absf(shoelace(poly))
				if area < 0.002:
					continue
				var pair := "%s | %s" % [p[5], q[5]]
				if not found.has(pair):
					found[pair] = [0.0, n, (p[2] as Vector3) - origin, p[6] == q[6]]
				found[pair][0] += area
	var keys: Array = found.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return found[a][0] > found[b][0])
	print("probe %s tris %d coplanar pairs %d" % [id, tris.size(), keys.size()])
	for k: String in keys.slice(0, 40):
		print("probe pair %s area %.3f n %s at %s samemat %s :: %s" % [id, found[k][0], found[k][1], found[k][2], found[k][3], k])

func flat(t: Array, u: Vector3, v: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(u.dot(t[2]), v.dot(t[2])), Vector2(u.dot(t[3]), v.dot(t[3])), Vector2(u.dot(t[4]), v.dot(t[4]))])
	if Geometry2D.is_polygon_clockwise(out):
		out.reverse()
	return out

func shoelace(poly: PackedVector2Array) -> float:
	var sum: float = 0.0
	for i: int in poly.size():
		sum += poly[i].cross(poly[(i + 1) % poly.size()])
	return sum * 0.5
