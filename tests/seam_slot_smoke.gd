# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const HALF: float = Grid.SIZE * 0.5
const FROM: Array[float] = [3.0, 5.0, 7.5, 8.5, 10.0, 13.0, 16.0, 20.0, 24.0]
const PAST: float = 0.2
const ALONG: Array[float] = [-6.0, -4.0, -2.0, -0.5, 0.5, 2.0, 4.0, 6.0]
const ABOVE: Array[float] = [0.03, 0.08, 0.14]
const EYE: float = 1.6
const SKY: float = 40.0

var app: MapExplorer
var window: MapWindow
var seen: Dictionary[String, int] = {}
var roofed: int = 0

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
	var shells: TileStore = TileStore.of(app.catalogue)
	var rooms: Array[String] = []
	rooms.assign(shells.seams.keys())
	rooms.sort()
	var total: int = 0
	for id: String in rooms:
		total += (shells.seams[id] as Dictionary).size()
	for id: String in ["38159"]:
		var waiting: bool = (shells.seams[id] as Dictionary).keys().any(func(side: String) -> bool: return not seen.has(id + ":" + side))
		if not waiting or not app.catalogue.room_table.has(id) or app.layout.undrawn(id):
			continue
		if not app.navigator.request_room(id, true):
			continue
		window.settle_now()
		if not await await_window(window, window.settled):
			return
		for i: int in 30:
			await process_frame
		if not await await_until(shells_in, 120.0, "the shells beside " + id):
			return
		measure(shells, id)
		for other: String in rooms:
			if other != id and window.view_of(other) != null and window.view_of(other).global_position.distance_to(window.view_of(id).global_position) <= Grid.SIZE * 2.0:
				measure(shells, other)
	var open: Array = seen.keys().filter(func(key: String) -> bool: return seen[key] > 0)
	open.sort()
	print("seam_slot seams %d, with a rock face over a cave %d, open %d: %s" % [total, roofed, open.size(), open.slice(0, 40).map(func(key: String) -> String: return "%s (%d)" % [key, seen[key]])])
	check(roofed > 0, "seams with a rock face were measured")
	check(open.is_empty(), "no slot between a built room's rock face and the cave shell over it")
	end_test(0 if open.is_empty() and roofed > 0 else 1)

func shells_in() -> bool:
	var draw := app.find_child("CaveShellDraw", true, false) as CaveShellDraw
	return draw != null and draw._asked.is_empty()

func measure(shells: TileStore, id: String) -> void:
	var view := window.view_of(id)
	if view != null and view.ceiling == null:
		view.overhead = false
		view.set_ceiling(true)
	if view == null or view.ceiling == null or view.ceiling.get_node_or_null(RoomCeiling.SEAM_FACE) == null:
		return
	var draw := app.find_child("CaveShellDraw", true, false) as CaveShellDraw
	var plan: Dictionary = RoomCeiling.plan_for(view, app.catalogue, window.overlay)
	var placed: Basis = (view.ceiling.get_node(RoomCeiling.SEAM_FACE) as MeshInstance3D).global_basis
	for side: String in shells.seams[id]:
		var key: String = id + ":" + side
		if seen.has(key):
			continue
		var index: int = side.to_int()
		var seam: Vector2 = shells.seam_of(id, index)
		var built: float = float((plan["seam_skirts"] as Array)[index])
		if seam.y <= seam.x or built < 0.0 or float((plan["seam_roofs"] as Array)[index]) <= built:
			continue
		var out: Vector3 = RoomCeiling.NORMALS[index]
		var along := out.cross(Vector3.UP)
		var deep: float = HALF * (placed * out).length()
		var wide: float = (placed * along).length()
		var mid: Vector3 = view.global_position + out * deep
		var floor_y: float = view.global_position.y
		var box := AABB(mid + Vector3.UP * 0.5, Vector3.ZERO)
		for reach: float in [-1.0, FROM[-1] + 0.5]:
			for aside: float in [-HALF - 0.5, HALF + 0.5]:
				for height: float in [0.5, seam.y + 1.0]:
					box = box.expand(mid + out * reach + along * aside * wide + Vector3.UP * height)
		var shell := PackedVector3Array()
		gather(draw, box, shell)
		if shell.is_empty():
			continue
		var faces := PackedVector3Array()
		gather(app, box.grow(SKY), faces)
		var solid := TriangleMesh.new()
		if not solid.create_from_faces(faces):
			continue
		roofed += 1
		var open: int = 0
		for at: float in ALONG:
			for over: float in ABOVE:
				var target: Vector3 = mid - out * PAST + along * at * wide + Vector3.UP * (seam.y + over)
				for reach: float in FROM:
					var eye: Vector3 = mid + out * reach + along * at * wide
					eye.y = floor_y + EYE
					var under_rock: bool = not solid.intersect_segment(eye, eye + Vector3.UP * SKY).is_empty()
					var beyond: Vector3 = eye + (target - eye).normalized() * SKY
					if under_rock and solid.intersect_segment(eye, beyond).is_empty():
						open += 1
						var way: Vector3 = (target - eye).normalized()
						var cross: Vector3 = eye + way * ((deep - (eye - view.global_position).dot(out)) / way.dot(out))
						print("dbg %s at %.1f over %.2f reach %.1f seam %s cross_y %.2f deep %.2f wide %.2f scale %s turn %s floor %.2f vy %.2f room_sides %s roofs %s skirts %s across %s kind %s hit %s" % [key, at, over, reach, seam, cross.y - floor_y, deep, wide, plan["scale"], plan["turn"], floor_y, view.global_position.y, plan["room_sides"], plan["seam_roofs"], plan["seam_skirts"], plan["seam_across"], plan["kind"], solid.intersect_segment(eye, target).get("position", "none")])
						var f: MeshInstance3D = view.ceiling.get_node(RoomCeiling.SEAM_FACE) as MeshInstance3D
						for s: int in f.mesh.get_surface_count():
							var vs: PackedVector3Array = f.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
							var box2 := AABB(f.global_transform * vs[0] - view.global_position, Vector3.ZERO)
							for v: Vector3 in vs:
								box2 = box2.expand(f.global_transform * v - view.global_position)
							print("dbg surface %d n %d %s out %s" % [s, vs.size(), box2, out])
		seen[key] = open

func gather(node: Node, box: AABB, faces: PackedVector3Array) -> void:
	var mesh := node as MeshInstance3D
	if mesh != null and mesh.mesh != null and mesh.is_visible_in_tree():
		var placed: Transform3D = mesh.global_transform
		if (placed * mesh.mesh.get_aabb()).intersects(box):
			var held: PackedVector3Array = mesh.mesh.get_faces()
			for i: int in range(0, held.size(), 3):
				var a: Vector3 = placed * held[i]
				var b: Vector3 = placed * held[i + 1]
				var c: Vector3 = placed * held[i + 2]
				if AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.01).intersects(box):
					faces.append_array(PackedVector3Array([a, b, c]))
	for child: Node in node.get_children():
		gather(child, box, faces)
