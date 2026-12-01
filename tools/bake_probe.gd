# ticket: P.9
extends SceneTree

# TODO P.9's first question (the user, 2026-10-09: "What do we need to test baking for release?"): is loading a room
# baked to disk much cheaper than building it? Headless, nothing drawn, nothing in src/ changed:
#
#   ./run.sh --headless --script tools/bake_probe.gd -- --map=$(tools/store_paths.py map) [--views=bree,field] \
#       [--rooms=30] [--out=/tmp/bake]
#
# For each view it relocates there (the game's confirm_room), waits until the window is built, then for up to --rooms
# of its rooms: builds the room again whole on the main thread (MapWindow.rebuild_rooms(), the work a room costs with
# no worker's help), packs the built view into a PackedScene (its nodes owned by it for the packing), saves it as a
# binary .scn, loads it and instantiates it. Prints `BAKE` lines: per view the median and mean of each, the file's size,
# and the node count. Headless the renderer is a dummy, so the GPU upload is in neither side; the room's own state
# (fading lists, lids, the game's fields not saved with a node) is not in the file: this measures the ceiling of the
# gain, not a working cache.
#
# --views also takes a reference (local:5170). --clock --build-only (2026-10-09): only the builds, with the sides' laps and
# the data accessors' time (BuildClock). --cache-compare: RoomDataCache off, cold and warm over the same rooms, three
# rounds, with their fingerprints compared (cache_compare()).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const RoomFingerprint = preload("res://tools/room_fingerprint.gd")

const VIEWS: Dictionary = {
	"bree": "local:117089",
	"field": "local:117708",
	"forest": "local:3162",
}

var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func out(text: String) -> void:
	print("BAKE " + text)

func run() -> void:
	create_timer(1800.0).timeout.connect(func() -> void:
		out("OUT OF TIME")
		quit(2))
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	var names: PackedStringArray = HeadlessWorld.argument("views", "bree,field").split(",")
	app.initial_reference = str(VIEWS.get(names[0], names[0]))
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	var dir: String = HeadlessWorld.argument("out", "user://bake_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	for name: String in names:
		await view(name, dir)
	quit(0)

func settle(_window: MapWindow) -> void:
	await HeadlessWorld.settle_quiet(self, app, 3600)

func own(node: Node, owner_node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner_node
		own(child, owner_node)

func count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += count_nodes(child)
	return total

func view(name: String, dir: String) -> void:
	var id: String = app.navigator.resolve_reference(str(VIEWS.get(name, name)))
	if not app.catalogue.rooms.has(id):
		out("%s: no room" % name)
		return
	if str(app.body_view.current) != id:
		app.navigator.confirm_room(id, true)
	var window: MapWindow = app.window
	await settle(window)
	window.set_process(false)
	var ids: Array = window.views.keys()
	ids.sort()
	ids = ids.slice(0, int(HeadlessWorld.argument("rooms", "30")))
	if HeadlessWorld.flag("cache-compare"):
		await cache_compare(name, window, ids)
		window.set_process(true)
		return
	var timer := RoomPhases.new()
	window.room_phases = timer
	var build: Array[float] = []
	var pack: Array[float] = []
	var save: Array[float] = []
	var load_ms: Array[float] = []
	var inst: Array[float] = []
	var sizes: Array[float] = []
	var nodes: Array[float] = []
	# --clock: the sides' laps and the data accessors' time (BuildClock); --build-only: no pack, save or load.
	var clocked: bool = HeadlessWorld.flag("clock")
	var build_only: bool = HeadlessWorld.flag("build-only")
	BuildClock.clear()
	for room: String in ids:
		BuildClock.on = clocked
		var t0: int = Time.get_ticks_usec()
		window.rebuild_rooms([room])
		var t1: int = Time.get_ticks_usec()
		BuildClock.on = false
		build.append((t1 - t0) / 1000.0)
		var built: MapRoomView = window.views.get(room)
		if built == null or build_only:
			await process_frame
			continue
		nodes.append(count_nodes(built))
		own(built, built)
		var scene := PackedScene.new()
		var t2: int = Time.get_ticks_usec()
		var packed: int = scene.pack(built)
		var t3: int = Time.get_ticks_usec()
		own(built, null)
		if packed != OK:
			out("%s: %s did not pack (%d)" % [name, room, packed])
			continue
		var path: String = "%s/%s.scn" % [dir, room.replace(":", "_")]
		ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS)
		var t4: int = Time.get_ticks_usec()
		var loaded: PackedScene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var t5: int = Time.get_ticks_usec()
		var copy: Node = loaded.instantiate()
		var t6: int = Time.get_ticks_usec()
		copy.free()
		pack.append((t3 - t2) / 1000.0)
		save.append((t4 - t3) / 1000.0)
		load_ms.append((t5 - t4) / 1000.0)
		inst.append((t6 - t5) / 1000.0)
		sizes.append(FileAccess.get_file_as_bytes(path).size() / 1024.0)
		await process_frame
	window.room_phases = null
	var phase_line: String = ""
	for k: int in range(RoomPhases.COUNT):
		phase_line += " %s %.1f" % [RoomPhases.NAMES[k], timer.total[k] / 1000.0 / maxi(1, timer.rooms)]
	out("%s  phases, mean ms a room over %d:%s" % [name, timer.rooms, phase_line])
	if clocked:
		var whole: int = 0
		for k: int in range(RoomPhases.COUNT):
			whole += timer.total[k]
		var per: float = 1000.0 * maxi(1, timer.rooms)
		out("%s  clock: build %.2f ms a room, data (outermost accessors) %.2f ms = %.1f%%" % [name, whole / per,
			BuildClock.data_usec / per, 100.0 * BuildClock.data_usec / maxf(1.0, whole)])
		var names: Array = BuildClock.usec.keys()
		names.sort_custom(func(a: StringName, b: StringName) -> bool: return BuildClock.usec[a] > BuildClock.usec[b])
		for key: StringName in names:
			out("%s  clock %-34s %7.2f ms  %7.1f calls a room" % [name, key, BuildClock.usec[key] / per,
				BuildClock.calls[key] / float(maxi(1, timer.rooms))])
	out("%s  build median %.2f mean %.2f ms" % [name, median(build), mean(build)])
	var bake: RoomBake = window.plans.bake
	if bake != null:
		out("%s  room bake: hits %d, misses %d, checked %d, mismatched %d" % [name, bake.hits, bake.misses, bake.checked,
			bake.mismatched])
	window.set_process(true)
	out("%s: %d rooms (of %d built)" % [name, build.size(), window.views.size()])
	for row: Array in [["build (rebuild_rooms, whole, main thread)", build], ["pack", pack], ["save", save],
			["load (.scn)", load_ms], ["instantiate", inst], ["file KB", sizes], ["nodes", nodes]]:
		out("%s  %-42s median %8.2f  mean %8.2f  max %8.2f" % [name, row[0], median(row[1]), mean(row[1]), maxv(row[1])])
	out("%s  load+instantiate vs build: %.1fx cheaper (medians)" % [name,
		median(build) / maxf(0.001, median(load_ms) + median(inst))])

static func median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array = values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2])

static func mean(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var total: float = 0.0
	for value: float in values:
		total += value
	return total / values.size()

static func maxv(values: Array) -> float:
	var best: float = 0.0
	for value: float in values:
		best = maxf(best, value)
	return best

## --cache-compare (TODO P.9/P.16, the user's "test if it provides the said 10% improvement"): the same rooms rebuilt with
## RoomDataCache off, on and empty at the start of the pass (cold), and on after a pass filled it (warm), three rounds,
## the order turned each round; each pass's mean ms a room, the medians, and whether every room's fingerprint
## (tools/room_fingerprint.gd) is the same in all three.
func cache_compare(name: String, window: MapWindow, ids: Array) -> void:
	var modes: Array[String] = ["off", "cold", "warm"]
	var times: Dictionary = {"off": [], "cold": [], "warm": []}
	var prints: Dictionary = {}
	var differ: int = 0
	var fill_line: String = ""
	var layout: MapLayout = app.catalogue.layout
	var memo := RoomDataCache.new()
	for round_index: int in range(3):
		for k: int in range(3):
			var mode: String = modes[(k + round_index) % 3]
			layout.data_cache = memo if mode != "off" else null
			if mode != "off":
				memo.clear()
				memo.misses = 0
				memo.miss_usec = 0
			if mode == "warm":
				var before: int = OS.get_static_memory_usage()
				for room: String in ids:
					window.rebuild_rooms([room])
				fill_line = "fill over %d rooms: %d entries, %.0f KB as bytes, static memory +%.0f KB, misses %d took %.2f ms a room" % [
					ids.size(), memo.entries(), memo.bytes() / 1024.0,
					(OS.get_static_memory_usage() - before) / 1024.0, memo.misses,
					memo.miss_usec / 1000.0 / maxi(1, ids.size())]
				await process_frame
			var total: int = 0
			for room: String in ids:
				var t0: int = Time.get_ticks_usec()
				window.rebuild_rooms([room])
				total += Time.get_ticks_usec() - t0
				if round_index == 0:
					var built: MapRoomView = window.views.get(room)
					var text: String = "\n".join(RoomFingerprint.fingerprint(built)) if built != null else "none"
					if prints.has(room) and prints[room] != text:
						differ += 1
						out("%s  fingerprint differs: %s (%s)" % [name, room, mode])
					prints[room] = text
			(times[mode] as Array).append(total / 1000.0 / maxi(1, ids.size()))
			await process_frame
	layout.data_cache = null
	out("%s  cache %s" % [name, fill_line])
	out("%s  cache fingerprints: %d rooms, %d differ" % [name, prints.size(), differ])
	for mode: String in modes:
		var row: Array = times[mode]
		out("%s  cache %-4s ms a room, rounds %s  median %.2f" % [name, mode,
			", ".join(row.map(func(v: float) -> String: return "%.2f" % v)), median(row)])
	var off: float = median(times["off"])
	out("%s  cache gain: cold %.1f%%, warm %.1f%%" % [name, 100.0 * (off - median(times["cold"])) / maxf(0.001, off),
		100.0 * (off - median(times["warm"])) / maxf(0.001, off)])
