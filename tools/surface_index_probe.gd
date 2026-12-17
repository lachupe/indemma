extends SceneTree

# The equality proof and the timing of app.window.shaped.surface_at()'s cell index (SurfaceIndex): the answers of the indexed
# lookup against the old scan of every shaped room (copied below as scan_surface_at()), side by side in one run, at
# the points of a grid over every shaped room round each start room and over its neighbours (and a ring beyond),
# at several heights (the floor, above, below, and the deck's where there is one). Any difference is printed and fails
# the exit code (1). Then the cost of a step's worth of calls (the points a walking step asks: door, mid-way, room
# middle), the scan against the index, over all the rooms built.
#
#   ./run.sh --headless --script tools/surface_index_probe.gd -- --map=$(tools/store_paths.py map) \
#       [--rooms=117094,8312,3902,2434,1917] [--grid=7] [--limit=840]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const OTHERWISE: float = 12345.0

var app: MapExplorer
var compared: int = 0
var differences: int = 0

func _initialize() -> void:
	call_deferred("run")

## The lookup as it was before the index: every shaped room, the last built first.
func scan_surface_at(point: Vector3, otherwise: float) -> float:
	const ON: float = 0.5
	var found: float = otherwise
	var nearest: float = INF
	for i: int in range(app.window.shaped.rooms.size() - 1, -1, -1):
		var room: Node3D = app.window.shaped.rooms[i].get_ref() as Node3D
		if room == null:
			continue
		if not room.is_inside_tree() or not room.is_visible_in_tree():
			continue
		var local: Vector3 = room.global_transform.affine_inverse() * point
		if absf(local.x) > 8.0 or absf(local.z) > 8.0 or absf(local.y) >= Grid.LEVEL_HEIGHT * 0.5 + 0.5:
			continue
		var heights: Array[float] = [room.global_position.y + DrawnGround.in_room(room, local)]
		if room.has_meta("deck"):
			heights.append(room.global_position.y + float(room.get_meta("deck")))
		for height: float in heights:
			if absf(height - point.y) < nearest:
				nearest = absf(height - point.y)
				found = height
		if nearest <= ON:
			break
	return found

func shaped() -> Array[Node3D]:
	var rooms: Array[Node3D] = []
	for entry: WeakRef in app.window.shaped.rooms:
		var room: Node3D = entry.get_ref() as Node3D
		if room != null and room.is_inside_tree():
			rooms.append(room)
	return rooms

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "840"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("surface_index_probe: out of time")
		quit(2))
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "surface_index_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = HeadlessWorld.argument("start", "local:117089")
	app.startup_watch.begin_load(map_path, "")
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("surface_index_probe: the map did not load")
		quit(1)
		return
	var grid: int = int(HeadlessWorld.argument("grid", "7"))
	for id: String in HeadlessWorld.argument("rooms", "117094,8312,3902,2434,1917").split(",", false):
		app.navigator.request_room(id, true)
		await HeadlessWorld.settle_quiet(self, app, 3000)
		var waited: int = Time.get_ticks_msec()
		while not app.window.reach_preload.reach_settled() and Time.get_ticks_msec() - waited < 120000:
			await process_frame
		await HeadlessWorld.settle_quiet(self, app, 3000)
		var view: Node3D = app.window.views.get(id) as Node3D
		if view == null:
			print("ROOM %s: not built" % id)
			continue
		var before_compared: int = compared
		var before_diff: int = differences
		var near: Array[Node3D] = []
		for room: Node3D in shaped():
			if room.global_position.distance_to(view.global_position) < 70.0:
				near.append(room)
		for room: Node3D in near:
			for ix: int in range(grid):
				for iz: int in range(grid):
					# Across the room and a margin beyond it, to its neighbours and the gaps.
					var local := Vector3(lerpf(-10.0, 10.0, ix / float(grid - 1)), 0.0, lerpf(-10.0, 10.0, iz / float(grid - 1)))
					var ground: Vector3 = room.global_transform * local
					var offsets: Array[float] = [0.0, 0.3, -0.45, 1.5, -3.0, 6.0, 0.55]
					if room.has_meta("deck"):
						offsets.append(float(room.get_meta("deck")))
					for dy: float in offsets:
						compare(Vector3(ground.x, room.global_position.y + dy, ground.z), id)
		print("ROOM %s: %d shaped rooms near, %d of %d built, %d points compared, %d differences" % [id, near.size(), shaped().size(), app.window.views.size(), compared - before_compared, differences - before_diff])
	# The cost of a step: the points a walking step asks about (door, mid-way, middle) for 40 rooms near the body.
	var rooms: Array[Node3D] = shaped()
	var points: Array[Vector3] = []
	for k: int in range(0, mini(rooms.size(), 40)):
		var room: Node3D = rooms[k * maxi(1, rooms.size() / 40)]
		for local: Vector3 in [Vector3(0, 0, 8), Vector3(0, 0, 4), Vector3.ZERO]:
			points.append(room.global_transform * local)
	var rounds: int = 20
	app.window.shaped.surface_at(points[0], 0.0)
	var start: int = Time.get_ticks_usec()
	for r: int in range(rounds):
		for point: Vector3 in points:
			scan_surface_at(point, 0.0)
	var scan_us: float = float(Time.get_ticks_usec() - start) / (rounds * points.size())
	start = Time.get_ticks_usec()
	for r: int in range(rounds):
		for point: Vector3 in points:
			app.window.shaped.surface_at(point, 0.0)
	var index_us: float = float(Time.get_ticks_usec() - start) / (rounds * points.size())
	print("TIMING shaped rooms %d, %d points x %d: scan %.1f us a call, index %.1f us a call; index cells %d" % [
		rooms.size(), points.size(), rounds, scan_us, index_us, (app.window.shaped.surface_index()["cells"] as Dictionary).size()])
	# A room re-placed in place: moved 20 units east without a word, the index is stale; told (shaped_changed(), as
	# MapWindow.make_room() does), the lookup equals the scan again over the room's old and new squares.
	var moved: Node3D = rooms[rooms.size() / 2]
	var home: Vector3 = moved.global_position
	var before_moved: int = differences
	for shift: Vector3 in [Vector3(20, 0, 0), Vector3(0, 0, -35)]:
		moved.global_position = home + shift
		app.window.shaped.shaped_changed()
		for base: Vector3 in [home, home + shift]:
			for ix: int in range(9):
				for iz: int in range(9):
					for dy: float in [0.0, 0.4, -2.0]:
						compare(Vector3(base.x - 9.0 + ix * 2.25, home.y + dy, base.z - 9.0 + iz * 2.25), "moved")
	moved.global_position = home
	app.window.shaped.shaped_changed()
	print("MOVED a room in place: %d differences after shaped_changed()" % (differences - before_moved))
	print("TOTAL %d points compared, %d differences" % [compared, differences])
	quit(1 if differences > 0 or compared == 0 else 0)

func compare(point: Vector3, id: String) -> void:
	var want: float = scan_surface_at(point, OTHERWISE)
	var got: float = app.window.shaped.surface_at(point, OTHERWISE)
	compared += 1
	if want != got and not (is_nan(want) and is_nan(got)):
		differences += 1
		if differences <= 20:
			print("DIFF near %s at %s: scan %s, index %s" % [id, str(point), str(want), str(got)])
