# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const HOUSES: Array[String] = ["17823", "93651"]
const AROUND: float = 3.0
const INSIDE: float = 0.02
const TOUCH: float = 0.3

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

func floor_of(hook: Node, id: String) -> Rect2:
	var floor_rect: Rect2 = hook.roofed_floor(app.catalogue, id)
	if not floor_rect.has_area():
		return Rect2()
	var middle: Vector2 = app.catalogue.layout.rect_of(id).get_center()
	return Rect2(Vector2(middle.x, -middle.y) * Grid.SIZE + floor_rect.position, floor_rect.size)

func chunks_round(hook: Node, floor_rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var grown: Rect2 = floor_rect.grow(AROUND)
	for corner: Vector2 in [grown.position, grown.end, Vector2(grown.position.x, grown.end.y), Vector2(grown.end.x, grown.position.y)]:
		var cell: Vector2i = CoverPlan.cell_of(corner)
		var chunk := Vector2i(floori(float(cell.x) / hook.chunk_size()), floori(float(cell.y) / hook.chunk_size()))
		if not out.has(chunk):
			out.append(chunk)
	return out

func stood(hook: Node, floors: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: String in floors:
		out[id] = {"before": 0, "after": 0, "edge": 0, "near": []}
	var chunks: Dictionary = {}
	for id: String in floors:
		for chunk: Vector2i in chunks_round(hook, floors[id]):
			(chunks.get_or_add(chunk, []) as Array).append(id)
	var plan: Callable = CoverPlan.plan_grass_chunk if hook.layer == "grass" else CoverPlan.plan_chunk
	for chunk: Vector2i in chunks:
		var here: Array = chunks[chunk]
		var rows: Array = plan.call(hook._source, chunk, hook.chunk_size(), CoverPlan.DETAIL[hook._tier], hook.dial_of(window),
			hook.clear_of(window, chunk, hook.chunk_size()))
		rows = rows.filter(func(row: Array) -> bool:
			return here.any(func(id: String) -> bool: return (floors[id] as Rect2).grow(AROUND).has_point(row[1])))
		for cured: bool in [false, true]:
			var settle: CoverSettle = hook.settle_of(window, chunk)
			if not cured:
				settle.roofs = []
			var shift := Vector3(settle.base.x + settle.origin.x * Grid.SIZE, 0.0, settle.base.z - settle.origin.y * Grid.SIZE)
			for row: Array in rows:
				var made: Array = settle.settle_row(row)
				if made.is_empty() or not str(made[CoverSettle.KEY]).begins_with("clump|"):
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
		await await_frames_until(func() -> bool: return hooks.all(func(h: Node) -> bool: return h._source != null), 60.0)
		var total: int = 0
		for hook: Node in hooks:
			var floor_rect: Rect2 = floor_of(hook, id)
			check(floor_rect.has_area(), "%s is a roofed room" % id)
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
	if "--count" in OS.get_cmdline_user_args():
		count_all()
	end_test(1 if failed else 0)

func count_all() -> void:
	for hook: Node in hooks:
		var floors: Dictionary = {}
		for id: String in app.catalogue.room_table.ids():
			if app.catalogue.layout.frame_of(id) == MapLayout.WORLD:
				var floor_rect: Rect2 = floor_of(hook, id)
				if floor_rect.has_area():
					floors[id] = floor_rect
		var got: Dictionary = stood(hook, floors)
		var before: Array = floors.keys().filter(func(id: String) -> bool: return got[id]["before"] > 0)
		var after: Array = floors.keys().filter(func(id: String) -> bool: return got[id]["after"] > 0)
		before.sort_custom(func(a: String, b: String) -> bool: return got[a]["before"] > got[b]["before"])
		print("COUNT %s: %d roofed open-world rooms, blades over the floor in %d before, %d after" % [hook.layer, floors.size(), before.size(), after.size()])
		print("COUNT %s most: %s" % [hook.layer, before.slice(0, 12).map(func(id: String) -> String: return "%s=%d" % [id, got[id]["before"]])])
		print("COUNT %s left: %s" % [hook.layer, after.slice(0, 12)])
