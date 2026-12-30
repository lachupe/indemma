# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const PLANE: float = 0.003
const OVERLAP: float = 0.01
const UPRIGHT: float = 0.05

var app: MapExplorer
var window: MapWindow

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
	var ids: Array[String] = []
	ids.assign(app.catalogue.room_table.keys())
	ids.sort()
	var framed: Array[String] = []
	for id: String in ids:
		if not app.catalogue.drawn(id) or app.layout.undrawn(id):
			continue
		if not WayShape.has_down_opening(WayRecords.of(app.catalogue).anchor_of(id, "down")):
			continue
		if RoomPlinths.terrace_gap(app.catalogue, id) > -RoomPlinths.TERRACE_TOP:
			framed.append(id)
	var seen: Dictionary[String, int] = {}
	var measured: Dictionary[String, bool] = {}
	for id: String in framed:
		if seen.has(id) or not app.navigator.request_room(id, true):
			continue
		window.settle_now()
		if not await await_window(window, window.settled):
			return
		for i: int in 4:
			await process_frame
		for other: String in framed:
			var view := window.view_of(other)
			if seen.has(other) or view == null:
				continue
			var slab := view.find_child("Terrace", true, false) as MeshInstance3D
			var well := view.find_child("Well", true, false) as MeshInstance3D
			if slab == null or well == null:
				continue
			measured[other] = true
			seen[other] = pairs(slab, well)
	var flat: Array = seen.keys().filter(func(key: String) -> bool: return seen[key] > 0)
	flat.sort()
	print("coplanar_ways rooms raised over a way down %d, with a slab and a well %d, with faces in one plane %d: %s" % [framed.size(), measured.size(), flat.size(), flat.slice(0, 40).map(func(key: String) -> String: return "%s (%d)" % [key, seen[key]])])
	check(not measured.is_empty(), "slabs beside wells were measured")
	check(flat.is_empty(), "no face of a slab under a way down lies in the plane of a face of its well")
	end_test(0 if flat.is_empty() and not measured.is_empty() else 1)

func upright(mesh: MeshInstance3D) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var placed: Transform3D = mesh.global_transform
	var held: PackedVector3Array = mesh.mesh.get_faces()
	for i: int in range(0, held.size(), 3):
		var face := PackedVector3Array([placed * held[i], placed * held[i + 1], placed * held[i + 2]])
		var normal: Vector3 = (face[1] - face[0]).cross(face[2] - face[0]).normalized()
		if normal.length_squared() > 0.5 and absf(normal.y) < UPRIGHT:
			out.append(face)
	return out

func pairs(slab: MeshInstance3D, well: MeshInstance3D) -> int:
	var count: int = 0
	var walls := upright(well)
	for a: PackedVector3Array in upright(slab):
		var normal: Vector3 = (a[1] - a[0]).cross(a[2] - a[0]).normalized()
		var along := normal.cross(Vector3.UP).normalized()
		var flat := func(face: PackedVector3Array) -> PackedVector2Array:
			var points := PackedVector2Array()
			for point: Vector3 in face:
				points.append(Vector2(along.dot(point - a[0]), point.y - a[0].y))
			if Geometry2D.is_polygon_clockwise(points):
				points.reverse()
			return points
		var mine: PackedVector2Array = flat.call(a)
		for b: PackedVector3Array in walls:
			var other: Vector3 = (b[1] - b[0]).cross(b[2] - b[0]).normalized()
			if absf(normal.dot(other)) < 0.999 or absf(normal.dot(b[0] - a[0])) > PLANE:
				continue
			var theirs: PackedVector2Array = flat.call(b)
			for shared: PackedVector2Array in Geometry2D.intersect_polygons(mine, theirs):
				if area(shared) > OVERLAP:
					count += 1
	return count

func area(shape: PackedVector2Array) -> float:
	var twice: float = 0.0
	for i: int in shape.size():
		twice += shape[i].cross(shape[(i + 1) % shape.size()])
	return absf(twice) * 0.5
