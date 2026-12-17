# ticket: FIX.190
extends SceneTree

# How long leaving the game takes, step by step (FIX.190): the world loaded with the map, the body set down in each of
# --rooms in turn so that the window puts frames away (FrameCache) as in play, then the close request the window
# manager would send. The playground's handler and each step of the teardown print their QuitClock marks
# ("quit: +N ms ..."); this probe adds the node count before, and "QP finalize" when the main loop ends.
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/quit_probe.gd -- --map=$(tools/store_paths.py map) \
#       [--rooms=4951,119546,15158,117986,2434,2463,929,982] [--limit=600] [--anatomy=1] [--split=1] [--fast-exit=1] \
#       [--pipeline-cache-long=BYTES] [--until-warmed=1]
#
# --pipeline-cache-long=BYTES (tests/pipeline_cache_smoke.gd): before the close request, BYTES more at the end of every
# whole pipeline cache file (user://vulkan), the shape of the engine's save that names less than it holds (QuitExit's
# header), so that the quit meets one whatever the saves of this run came out as. --until-warmed=1: after the rooms,
# waits for the shader warm-up's line (its set and the twins' tail done), at most 300 s.
# --anatomy=1: the window's nodes by class and script before the close. --split=1 (no close request): the playground
# taken apart by hand, each part's free timed, down to its own variables and the walker's and overlay's (2026-10-16:
# the map's data ~0.5 s and the overlay's ~0.4 s of the free after three rooms, the window's nodes 0.3 s).
#
# Headless: nothing is drawn, but the nodes and the jobs are the game's. The game's writer (IoQueue) is not: it is installed
# only for the main scene, so the writes go at once here and its close is not timed.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node3D
var _probe_started_usec: int = 0

func _initialize() -> void: call_deferred("run")

func wait(seconds: float) -> void:
	var until: int = Time.get_ticks_usec() + int(seconds * 1e6)
	while Time.get_ticks_usec() < until:
		await process_frame

func settled(room: String) -> void:
	await HeadlessWorld.view_drawn(self, app, room)

func count(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children(true):
		total += count(child)
	return total

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("quit_probe: out of time after %.0f s" % limit)
		quit(2))
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "quit_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	app.startup_watch.begin_load(map_path, "")
	while app.loading:
		await process_frame
	var rooms: PackedStringArray = HeadlessWorld.argument("rooms", "4951,119546,15158,117986,2434,2463,929,982").split(",", false)
	for room: String in rooms:
		var began: int = Time.get_ticks_msec()
		app.navigator.confirm_room(room, true)
		await settled(room)
		print("QP room %s settled in %d ms; the window has %d rooms built" % [room, Time.get_ticks_msec() - began, app.window.views.size()])
	if HeadlessWorld.argument("until-warmed", "") == "1":
		# Until the shader warm-up has said its line (the set and the twins' tail done), at most 300 s.
		var warmup: ShaderWarmup = app.startup_watch.warmup
		var waited: float = 0.0
		while waited < 300.0 and not (warmup.stage == ShaderWarmup.Stage.OFF and warmup.total > 0):
			await wait(0.5)
			waited += 0.5
		print("QP the warm-up is done after %.0f s more" % waited)
	await wait(2.0)
	print("QP before the close request: %d nodes in the tree, %d under the window" % [count(root), count(app.window)])
	if HeadlessWorld.argument("anatomy", "") == "1":
		anatomy()
	if HeadlessWorld.argument("split", "") == "1":
		split_playground()
		return
	var long_bytes: int = int(HeadlessWorld.argument("pipeline-cache-long", "0"))
	if long_bytes > 0:
		for path: String in QuitExit.cache_files(QuitExit.PIPELINE_CACHE_DIR):
			# A save still writing it is let finish first (a file that has stopped short is left as it is).
			for i: int in 50:
				if QuitExit.cache_state(path) != QuitExit.CacheState.SHORT:
					break
				OS.delay_msec(100)
			var was: QuitExit.CacheState = QuitExit.cache_state(path)
			if was in [QuitExit.CacheState.WHOLE, QuitExit.CacheState.LONG]:
				var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE)
				file.seek_end()
				var tail := PackedByteArray()
				tail.resize(long_bytes)
				file.store_buffer(tail)
				file.close()
				print("QP pipeline cache made long: %s (+%d bytes; it was %s)" % [path.get_file(), long_bytes,
					"whole" if was == QuitExit.CacheState.WHOLE else "long already: the save that named less than it held"])
	if HeadlessWorld.argument("fast-exit", "") == "1":
		# The game's quit without the free (QuitExit), which headless runs keep off: the probe then ends by the kill.
		OS.set_environment("INDEMMA_FAST_EXIT", "1")
	_probe_started_usec = Time.get_ticks_usec()
	# As the window manager's close button: the root's notification reaches every node, the playground's handler asks
	# the tree to quit.
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

## What the window's nodes are: by class and script, its direct children, and the time to free a plain tree as big.
func anatomy() -> void:
	var kinds: Dictionary = {}
	var stack: Array[Node] = [app.window]
	var connections: int = 0
	var grouped: int = 0
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var script: Script = node.get_script()
		var kind: String = node.get_class() + (":" + script.resource_path.get_file() if script != null else "")
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		for item: Dictionary in node.get_incoming_connections():
			connections += 1
		if not node.get_groups().is_empty():
			grouped += 1
		for child: Node in node.get_children(true):
			stack.append(child)
	var keys: Array = kinds.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(kinds[a]) > int(kinds[b]))
	for key: Variant in keys.slice(0, 25):
		print("QP kind %6d %s" % [kinds[key], key])
	print("QP window: %d direct children, %d incoming connections, %d nodes in groups" % [app.window.get_child_count(true), connections, grouped])
	var plain := Node3D.new()
	for i: int in 2000:
		var room := Node3D.new()
		plain.add_child(room)
		for j: int in 25:
			room.add_child(MeshInstance3D.new())
	var began: int = Time.get_ticks_usec()
	plain.free()
	print("QP a plain tree of 52 000 nodes (2000 x 25 MeshInstance3D) freed in %d ms" % ((Time.get_ticks_usec() - began) / 1000))

## The playground taken apart by hand, each part timed: out of the tree, each child freed (by kind), then the
## playground itself (what its own variables hold: the catalogue, the caches). Not the game's quit path (no close
## request, no saves): where the free's time goes.
func split_playground() -> void:
	var t0: int = Time.get_ticks_usec()
	root.remove_child(app)
	print("QP split: out of the tree in %d ms" % ((Time.get_ticks_usec() - t0) / 1000))
	var by_kind: Dictionary = {}
	var total: int = 0
	for child: Node in app.get_children(true):
		var nodes: int = count(child)
		var script: Script = child.get_script()
		var kind: String = child.get_class() + (":" + script.resource_path.get_file() if script != null else "") + " " + child.name
		var t1: int = Time.get_ticks_usec()
		app.remove_child(child)
		child.free()
		var spent: int = Time.get_ticks_usec() - t1
		total += spent
		by_kind[kind] = [nodes, spent]
	var keys: Array = by_kind.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(by_kind[a][1]) > int(by_kind[b][1]))
	for key: Variant in keys.slice(0, 15):
		print("QP split child %-60s %6d nodes, %6d ms" % [key, by_kind[key][0], int(by_kind[key][1]) / 1000])
	print("QP split: %d children freed in %d ms" % [keys.size(), total / 1000])
	var holders: Dictionary = {"walker": app.walker, "overlay": app.overlay}
	for holder: String in holders:
		var held: Object = holders[holder]
		var inner: Dictionary = let_go(held)
		var inner_names: Array = inner.keys()
		inner_names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(inner[a]) > int(inner[b]))
		for name: Variant in inner_names.slice(0, 6):
			print("QP split var %s.%-30s let go of in %6d ms" % [holder, name, int(inner[name]) / 1000])
	var vars: Dictionary = let_go(app)
	var names: Array = vars.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(vars[a]) > int(vars[b]))
	for name: Variant in names.slice(0, 12):
		print("QP split var %-40s let go of in %6d ms" % [name, int(vars[name]) / 1000])
	var t2: int = Time.get_ticks_usec()
	app.free()
	print("QP split: the playground itself (its variables) freed in %d ms" % ((Time.get_ticks_usec() - t2) / 1000))
	quit(0)

## Lets go of each of `owner`'s script variables that holds data (a dictionary, an array, an object not a node),
## timed: {name: usec}.
func let_go(owner: Object) -> Dictionary:
	var vars: Dictionary = {}
	for property: Dictionary in owner.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var name: String = property["name"]
		var value: Variant = owner.get(name)
		var emptied: Variant = null
		match typeof(value):
			TYPE_DICTIONARY: emptied = {}
			TYPE_ARRAY: emptied = []
			TYPE_OBJECT: emptied = null
			TYPE_PACKED_STRING_ARRAY: emptied = PackedStringArray()
			_: continue
		if typeof(value) == TYPE_OBJECT and (value == null or not is_instance_valid(value) or value is Node):
			continue
		value = null
		var t3: int = Time.get_ticks_usec()
		if typeof(emptied) == TYPE_DICTIONARY:
			(owner.get(name) as Dictionary).clear()
		elif typeof(emptied) == TYPE_ARRAY:
			(owner.get(name) as Array).clear()
		else:
			owner.set(name, emptied)
		vars[name] = Time.get_ticks_usec() - t3
	return vars

func _finalize() -> void:
	if _probe_started_usec > 0:
		print("QP finalize: %d ms from the close request to the main loop's finalize (the tree is torn down after it)" % ((Time.get_ticks_usec() - _probe_started_usec) / 1000))
