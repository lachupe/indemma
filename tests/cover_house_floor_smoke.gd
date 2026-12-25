# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const RUIN: String = "113746"
const HOUSES: Array[String] = ["17823", "93651", RUIN]
const MODEL_HOUSES: Array[String] = ["7574", "17700"]
const AROUND: float = 8.0
const INSIDE: float = 0.02
const TOUCH: float = 0.3
const RAYS: int = 21
const RAY_INSET: float = 0.15
const RAY_FROM: float = 20.0
const COVERED: float = 0.98
const PLATE_OFF: float = 0.05

var failed: bool = false
var app: MapExplorer
var window: MapWindow
var hooks: Array[Node] = []
var shapes: Dictionary = {}

func _initialize() -> void:
	run.call_deferred()

func vertices(made_of: Array) -> PackedVector3Array:
	var key: String = "%s|%d" % [made_of[0], made_of[2]]
	if not shapes.has(key):
		shapes[key] = CoverSettle.clump_arrays(CoverPlan.CLUMPS[str(made_of[0])], Color.WHITE, int(made_of[2]))[Mesh.ARRAY_VERTEX]
	return shapes[key]

func model_vertices(key: String) -> PackedVector3Array:
	if not shapes.has(key):
		var piece: String = key.trim_prefix("model|")
		var mesh: Mesh = NatureMeshes.mesh(piece.trim_suffix(CoverSettle.REDUCED), piece.ends_with(CoverSettle.REDUCED))
		var all := PackedVector3Array()
		for surface: int in (mesh.get_surface_count() if mesh != null else 0):
			all.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
		check(not all.is_empty(), "the mesh of %s can be read" % piece)
		shapes[key] = all
	return shapes[key]

func model_over(settle: CoverSettle, made: Array, shift: Vector3, rect: Rect2, wall: float) -> Array:
	var pose: Transform3D = made[CoverSettle.POSE]
	var facts: Dictionary = settle.looks[made[6]]
	var foot: float = float(facts["sink"][(facts["models"] as Array).find(made[CoverSettle.MADE_OF])]) * pose.basis.get_scale().y
	var inner: Rect2 = rect.grow(-INSIDE)
	var depth: float = 0.0
	var low: float = INF
	for v: Vector3 in model_vertices(made[CoverSettle.KEY]):
		var at: Vector3 = pose * v + shift
		var high: float = (pose.basis * v).y - foot
		if high >= wall or not inner.has_point(Vector2(at.x, at.z)):
			continue
		depth = maxf(depth, minf(minf(at.x - rect.position.x, rect.end.x - at.x), minf(at.z - rect.position.y, rect.end.y - at.z)))
		low = minf(low, high)
	return [depth, low] if depth > 0.0 else []

func floor_of(hook: Node, id: String) -> Rect2:
	var floor_rect: Rect2 = hook.floor_under(app.catalogue, id)
	if not floor_rect.has_area():
		return Rect2()
	var middle: Vector2 = app.catalogue.layout.rect_of(id).get_center()
	return Rect2(Vector2(middle.x, -middle.y) * Grid.SIZE + floor_rect.position, floor_rect.size)

func chunks_round(hook: Node, floor_rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var grown: Rect2 = floor_rect.grow(AROUND)
	var one: Vector2i = CoverPlan.cell_of(grown.position)
	var other: Vector2i = CoverPlan.cell_of(grown.end)
	var size: float = float(hook.chunk_size())
	for x: int in range(floori(mini(one.x, other.x) / size), floori(maxi(one.x, other.x) / size) + 1):
		for y: int in range(floori(mini(one.y, other.y) / size), floori(maxi(one.y, other.y) / size) + 1):
			out.append(Vector2i(x, y))
	return out

func stood(hook: Node, floors: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: String in floors:
		out[id] = {"before": 0, "after": 0, "edge": 0, "near": [], "models": [], "models_before": []}
	var chunks: Dictionary = {}
	for id: String in floors:
		for chunk: Vector2i in chunks_round(hook, floors[id]):
			(chunks.get_or_add(chunk, []) as Array).append(id)
	for chunk: Vector2i in chunks:
		var here: Array = chunks[chunk]
		var rows: Array = hook.plan_of(window, chunk).call()
		rows = rows.filter(func(row: Array) -> bool:
			return here.any(func(id: String) -> bool: return (floors[id] as Rect2).grow(AROUND).has_point(row[1])))
		for cured: bool in [false, true]:
			var settle: CoverSettle = hook.settle_of(window, chunk)
			if not cured:
				settle.roofs = []
			var shift := Vector3(settle.base.x + settle.origin.x * Grid.SIZE, 0.0, settle.base.z - settle.origin.y * Grid.SIZE)
			for row: Array in rows:
				var made: Array = settle.settle_row(row)
				if made.is_empty():
					continue
				if str(made[CoverSettle.KEY]).begins_with("model|"):
					for id: String in here:
						var found: Array = model_over(settle, made, shift, floors[id], MapRoof.wall_height() * app.catalogue.layout.scale_of(id))
						if not found.is_empty():
							(out[id]["models" if cured else "models_before"] as Array).append([made[6], made[CoverSettle.MADE_OF], found[0], found[1], row[1]])
					continue
				var pose: Transform3D = made[CoverSettle.POSE]
				var root_at := Vector2(pose.origin.x + shift.x, pose.origin.z + shift.z)
				var far: float = 0.0
				var reached: Dictionary = {}
				for v: Vector3 in vertices(made[CoverSettle.MADE_OF]):
					var at: Vector3 = pose * v + shift
					var flat := Vector2(at.x, at.z)
					far = maxf(far, flat.distance_to(root_at))
					for id: String in here:
						if (floors[id] as Rect2).grow(-INSIDE).has_point(flat):
							reached[id] = true
				for id: String in here:
					var rect: Rect2 = floors[id]
					var gap: float = root_at.distance_to(root_at.clamp(rect.position, rect.end))
					if reached.has(id):
						out[id]["after" if cured else "before"] += 1
					if cured and gap < far + TOUCH:
						out[id]["edge"] += 1
					if not cured:
						(out[id]["near"] as Array).append([gap, str(made[CoverSettle.MADE_OF][0]), root_at, far])
	return out

func drawn_box(id: String) -> AABB:
	var out := AABB()
	var view: Node = window.views.get(id) as Node
	if view == null:
		return out
	for found: Node in view.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		out = box if out.size == Vector3.ZERO else out.merge(box)
	return out

func drawn_model(shift: Vector3, floor_rect: Rect2) -> Dictionary:
	var named: String = MapRoof.named_model_of(BuildingIndex.cluster_of(app.catalogue, RUIN))
	var parts: Array[Array] = MapRoof.file_parts(named)
	var plate: Rect2 = SmialModel.FLOOR_PLATES[named]
	var faces := PackedVector3Array()
	var drawn := Rect2()
	var proven := Rect2()
	for found: Node in window.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if not mesh.has_meta(MapRoof.MODEL_FOOT) or mesh.is_queued_for_deletion():
			continue
		var placed: Transform3D = window.global_transform.affine_inverse() * mesh.global_transform
		placed.origin += shift
		var box: AABB = placed * mesh.get_aabb()
		var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		if not flat.intersects(floor_rect):
			continue
		drawn = flat if drawn.size == Vector2.ZERO else drawn.merge(flat)
		faces.append_array(placed * mesh.mesh.get_faces())
		if mesh.mesh.get_aabb().is_equal_approx((parts[0][0] as Mesh).get_aabb()):
			var whole: Transform3D = placed * (parts[0][1] as Transform3D).affine_inverse()
			var on: AABB = whole * AABB(Vector3(plate.position.x, 0.0, plate.position.y), Vector3(plate.size.x, 0.0, plate.size.y))
			proven = Rect2(on.position.x, on.position.z, on.size.x, on.size.z)
	return {"faces": faces, "drawn": drawn, "plate": proven}

func covered(faces: PackedVector3Array, rect: Rect2) -> float:
	var hits: Dictionary[int, bool] = {}
	var from: Vector2 = rect.position + Vector2.ONE * RAY_INSET
	var step: Vector2 = (rect.size - Vector2.ONE * RAY_INSET * 2.0) / float(RAYS - 1)
	for first: int in range(0, faces.size(), 3):
		var a: Vector3 = faces[first]
		var b: Vector3 = faces[first + 1]
		var c: Vector3 = faces[first + 2]
		var low := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
		var high := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
		var first_at := Vector2i(((low - from) / step).ceil()).maxi(0)
		var last_at := Vector2i(((high - from) / step).floor()).mini(RAYS - 1)
		for x: int in range(first_at.x, last_at.x + 1):
			for z: int in range(first_at.y, last_at.y + 1):
				var above := Vector3(from.x + x * step.x, a.y + RAY_FROM, from.y + z * step.y)
				if Geometry3D.ray_intersects_triangle(above, Vector3.DOWN, a, b, c) != null:
					hits[x * RAYS + z] = true
	return float(hits.size()) / float(RAYS * RAYS)

func check_ruin_floor(hook: Node, floor_rect: Rect2, turn: String) -> void:
	var room: Vector2 = app.catalogue.layout.dims_of(RUIN) * Grid.SIZE
	check(floor_rect.size.x * floor_rect.size.y < room.x * room.y * 0.75, "the ruin's floor is its model's, not the whole room (%s)" % turn)
	var origin: Vector3i = window.origin
	var got: Dictionary = drawn_model(Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE), floor_rect)
	var drawn: Rect2 = got["drawn"]
	var plate: Rect2 = got["plate"]
	var share: float = covered(got["faces"], floor_rect)
	print("ruin %s %s: floor %s, plate on the drawn model %s, model drawn %s, share of the floor under the model %.3f" % [turn, hook.layer, floor_rect, plate, drawn, share])
	check(plate.position.distance_to(floor_rect.position) < PLATE_OFF and plate.end.distance_to(floor_rect.end) < PLATE_OFF,
		"the floor %s is the plate of the model as drawn %s, in its place and turn (%s)" % [floor_rect, plate, turn])
	check(drawn.grow(0.1).encloses(floor_rect), "the floor %s lies under the model as drawn %s (%s)" % [floor_rect, drawn, turn])
	check(floor_rect.size.x * floor_rect.size.y > drawn.size.x * drawn.size.y * 0.45, "the floor fills the model's middle (%s)" % turn)
	check(share >= COVERED, "the model covers the whole floor (%s: %.3f)" % [turn, share])

func check_ruin_turned() -> void:
	var front: Array = BuildingIndex.cluster_of(app.catalogue, RUIN)["roof"]["house"]["front"]
	var baked: int = int(front[1])
	var key: String = window.buildings.key_held(RUIN)
	for side: int in [(baked + 1) % 4, (baked + 2) % 4, (baked + 3) % 4, baked]:
		front[1] = side
		window.roofing.stale_roofs[key] = true
		window.roofing.sync_roofs_near({key: true})
		await process_frame
		for hook: Node in hooks:
			check_ruin_floor(hook, floor_of(hook, RUIN), "front %d" % side)

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	InstanceSurround.threaded = false
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	window = app.window
	for hook: Node in window.get_children():
		if hook.get_script() != null and str(hook.get_script().resource_path).ends_with("cover_clutter.gd"):
			hooks.append(hook)
	check(hooks.size() == 2, "the window holds its two cover layers (%d)" % hooks.size())
	for id: String in HOUSES:
		app.navigator.request_room(id, true)
		await await_frames_until(func() -> bool: return window.settled(), 120.0)
		window.settle_now()
		await await_frames_until(func() -> bool: return hooks.all(func(h: Node) -> bool: return h.source_read()), 60.0)
		var total: int = 0
		print("wall top %.2f" % MapRoof.wall_height())
		for hook: Node in hooks:
			var floor_rect: Rect2 = floor_of(hook, id)
			check(floor_rect.has_area(), "%s has a floor" % id)
			if id == RUIN:
				check_ruin_floor(hook, floor_rect, "as baked")
			var got: Dictionary = stood(hook, {id: floor_rect})[id]
			var near: Array = got["near"]
			near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			print("%s %s: floor %s to %s, drawn %s, clumps over it %d before, %d after, %d standing by the wall" % [
				id, hook.layer, floor_rect.position, floor_rect.end, drawn_box(id), got["before"], got["after"], got["edge"]])
			for row: Array in near.slice(0, 6):
				print("  %s root %s gap %.2f reach %.2f" % [row[1], row[2], row[0], row[3]])
			total += int(got["before"])
			check_eq(got["after"], 0, "FIX.1699: no %s blade stands over the floor of %s" % [hook.layer, id])
			if hook.layer == "grass":
				check(int(got["edge"]) > 0, "grass still stands against the walls of %s" % id)
		check(total > 0, "%s: blades planted by their roots alone did stand over the floor (%d)" % [id, total])
		if id == RUIN:
			await check_ruin_turned()
	for id: String in MODEL_HOUSES:
		app.navigator.request_room(id, true)
		await await_frames_until(func() -> bool: return window.settled(), 120.0)
		window.settle_now()
		await await_frames_until(func() -> bool: return hooks.all(func(h: Node) -> bool: return h.source_read()), 60.0)
		var before: int = 0
		for hook: Node in hooks:
			var got: Dictionary = stood(hook, {id: floor_of(hook, id)})[id]
			before += (got["models_before"] as Array).size()
			check_eq((got["models"] as Array).size(), 0, "FIX.1737: no %s model stands over the floor of %s" % [hook.layer, id])
		check(before > 0, "%s: models cleared by their roots alone did stand over the floor (%d)" % [id, before])
	if "--count" in OS.get_cmdline_user_args():
		count_all()
	end_test(1 if failed else 0)

func count_all() -> void:
	for hook: Node in hooks:
		var floors: Dictionary = {}
		for id: String in app.catalogue.room_table.ids():
			if app.catalogue.layout.frame_of(id) == MapLayout.WORLD and app.catalogue.layout.cell_of(id).z == 0:
				var floor_rect: Rect2 = floor_of(hook, id)
				if floor_rect.has_area():
					floors[id] = floor_rect
		var got: Dictionary = stood(hook, floors)
		var before: Array = floors.keys().filter(func(id: String) -> bool: return got[id]["before"] > 0)
		var after: Array = floors.keys().filter(func(id: String) -> bool: return got[id]["after"] > 0)
		before.sort_custom(func(a: String, b: String) -> bool: return got[a]["before"] > got[b]["before"])
		print("COUNT %s: %d open-world rooms with a floor, blades over the floor in %d before, %d after" % [hook.layer, floors.size(), before.size(), after.size()])
		print("COUNT %s most: %s" % [hook.layer, before.slice(0, 12).map(func(id: String) -> String: return "%s=%d" % [id, got[id]["before"]])])
		print("COUNT %s left: %s" % [hook.layer, after.slice(0, 12)])
		for side: String in ["models_before", "models"]:
			var rooms: Array = floors.keys().filter(func(id: String) -> bool: return not (got[id][side] as Array).is_empty())
			var pieces: int = 0
			for id: String in rooms:
				pieces += (got[id][side] as Array).size()
				for hit: Array in got[id][side]:
					print("COUNT %s %s: room %s %s %s deep %.2f from %.2f above its foot, root %s" % [hook.layer, side, id, hit[0], hit[1], hit[2], hit[3], hit[4]])
			print("COUNT %s %s: %d pieces over the floor of %d rooms" % [hook.layer, side, pieces, rooms.size()])
