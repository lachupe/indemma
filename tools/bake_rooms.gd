extends SceneTree

# Bakes the room plans of the whole map (RoomBake, a proof of concept; TODO P.9): every room drawn is built once off
# the window's streaming (MapWindow.make_room() in steps, its plan made at once by RoomPlans.finish()), and the plan
# RoomPlans lays is written to `<out>/<id>.bin`. Headless, nothing drawn:
#
#   ./run.sh --headless --script tools/bake_rooms.gd -- --map=$(tools/store_paths.py map) --out=$(tools/store_paths.py scratch)/bake \
#       [--limit=N] [--from=K]
#
# A game started with `-- --bake=<SCRATCH>/bake` (tools/machine.sh --show) takes those plans instead of making them; with `--bake-check` too it
# makes them as ever and counts those that differ from the bake (RoomBake.checking). Prints `BAKE` lines: progress, the
# count written, the plans that could not be baked, the time and the size.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func out(text: String) -> void:
	print("BAKE " + text)

func run() -> void:
	var dir: String = HeadlessWorld.argument("out")
	if dir.is_empty():
		push_error("bake_rooms: --out=DIR is needed")
		quit(1)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	var window: MapWindow = app.window
	for i: int in range(30):
		await process_frame
	window.set_process(false)
	var bake := RoomBake.new(dir)
	bake.recording = true
	window.plans.bake = bake
	var layout: MapLayout = app.catalogue.layout
	var ids: Array = []
	for id: String in app.catalogue.rooms:
		if app.catalogue.drawn(id):
			ids.append(id)
	ids.sort()
	var start: int = int(HeadlessWorld.argument("from", "0"))
	var limit: int = int(HeadlessWorld.argument("limit", str(ids.size())))
	ids = ids.slice(start, start + limit)
	out("%d rooms to bake into %s" % [ids.size(), dir])
	var began: int = Time.get_ticks_msec()
	var ways_cache: Dictionary = {}
	var failed: int = 0
	for index: int in range(ids.size()):
		var id: String = ids[index]
		var view: MapRoomView = window.make_room(id, ways_cache, layout.frame_of(id), false, false, true)
		if view == null:
			failed += 1
			continue
		window.plans.finish(view, true)
		window.remove_child(view)
		view.free()
		if index % 200 == 199:
			ways_cache.clear()
			await process_frame
			var elapsed: float = (Time.get_ticks_msec() - began) / 1000.0
			out("%d of %d, %.0f s, %.0f s left; written %d, band pieces %d, unbakeable %d" % [index + 1,
				ids.size(), elapsed, elapsed / (index + 1) * (ids.size() - index - 1), bake.written, bake.pieces, bake.unbakeable])
	var total_kb: float = 0.0
	for name: String in DirAccess.get_files_at(dir):
		var file := FileAccess.open("%s/%s" % [dir, name], FileAccess.READ)
		if file != null:
			total_kb += file.get_length() / 1024.0
	out("done: %d rooms, written %d, band pieces %d, unbakeable %d, not built %d, %.0f s, %.1f MB on disk" % [ids.size(), bake.written,
		bake.pieces, bake.unbakeable, failed, (Time.get_ticks_msec() - began) / 1000.0, total_kb / 1024.0])
	quit(0)
