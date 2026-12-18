extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var minimap: Minimap
var tile_draws: int = 0
var mark_draws: int = 0
var pointer := Vector2.ZERO

func _initialize() -> void:
	call_deferred("run")

func out(key: String, value: Variant) -> void:
	print("MINIMAP %s=%s" % [key, ("%.3f" % value) if value is float else str(value)])

func spread(key: String, values: Array[float]) -> void:
	if values.is_empty():
		return
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	var total: float = 0.0
	for value: float in sorted:
		total += value
	out(key + "_mean_ms", total / sorted.size())
	out(key + "_median_ms", sorted[sorted.size() / 2])
	out(key + "_p90_ms", sorted[mini(sorted.size() - 1, int(sorted.size() * 0.9))])
	out(key + "_max_ms", sorted[-1])

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "600"))).timeout.connect(func() -> void:
		push_error("minimap_probe: out of time")
		quit(2))
	OS.low_processor_usage_mode = false
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = 0
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	var room: String = HeadlessWorld.argument("room", "mume:5825144")
	if HeadlessWorld.flag("app"):
		await boot_app(map_path, room)
	else:
		await alone(map_path, room)
	if minimap == null:
		quit(1)
		return
	if HeadlessWorld.flag("large"):
		minimap.set_large(true, 15.0)
		await frames(5)
	await idle("idle_before", 60)
	await costs()
	await drag("drag", Vector2(4.0, 3.0), int(HeadlessWorld.argument("steps", "120")))
	await drag("drag_back", Vector2(-4.0, -3.0), int(HeadlessWorld.argument("steps", "120")))
	await wheel("zoom_in", MOUSE_BUTTON_WHEEL_UP, 12)
	await settle("zoom_in_settle")
	await wheel("zoom_out", MOUSE_BUTTON_WHEEL_DOWN, 24)
	await settle("zoom_out_settle")
	await idle("idle", 60)
	print("MINIMAP done")
	quit(0)

class DrawTimer extends Control:
	var work: Callable
	var spent: Array[float] = []

	func _draw() -> void:
		var at: int = Time.get_ticks_usec()
		work.call(self)
		spent.append((Time.get_ticks_usec() - at) / 1000.0)

func drawn_cost(key: String, work: Callable, times: int = 20) -> void:
	var timer := DrawTimer.new()
	timer.work = work
	timer.size = minimap.size
	timer.visible = true
	minimap.add_child(timer)
	for _time: int in times:
		timer.queue_redraw()
		await process_frame
	spread("draw_" + key, timer.spent)
	timer.queue_free()

func timed(key: String, work: Callable, times: int = 20) -> void:
	var spent: Array[float] = []
	for _time: int in times:
		var at: int = Time.get_ticks_usec()
		work.call()
		spent.append((Time.get_ticks_usec() - at) / 1000.0)
	spread("cost_" + key, spent)

func costs() -> void:
	var middle: Vector2 = minimap.size * 0.5
	out("places", minimap.places().size())
	out("entrances", minimap.source.entrances().size())
	out("marks_level", minimap.source.marks(minimap.source.cell(minimap.centre).z).size())
	timed("names_in_sight", func() -> void:
		minimap.get("_written_for").clear()
		minimap.names_in_sight())
	timed("marks_in_sight", func() -> void:
		minimap.get("_marked_for").clear()
		minimap.marks_in_sight())
	timed("entrances_in_sight", func() -> void: minimap.entrances_in_sight())
	timed("group_marks", func() -> void: minimap.group_marks())
	timed("tooltip", func() -> void: minimap.get_tooltip(middle))
	timed("room_at", func() -> void: minimap.room_at(middle))
	timed("place_tiles", func() -> void: minimap.place_tiles())
	timed("update_frame", func() -> void: minimap.update_frame())
	await drawn_cost("marks", func(canvas: CanvasItem) -> void: minimap.draw_marks(canvas))
	await drawn_cost("tiles", func(canvas: CanvasItem) -> void:
		for place: Vector3i in minimap.tiles():
			var parts: Array = minimap.tiles()[place]
			if (parts[0] as Node2D).visible:
				minimap.draw_tile(canvas, place, false, minimap.cell_size())
				minimap.draw_tile(canvas, place, true, minimap.cell_size()))

func boot_app(map_path: String, room: String) -> void:
	HeadlessWorld.guard_errors(self)
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1600, 900)
	var app: MapExplorer = (ResourceLoader.load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	var link := OfflineLink.new()
	app.link = link
	root.add_child(app)
	current_scene = app
	app.readers.use_clock(link.clock)
	app.initial_reference = room
	await process_frame
	var started: int = Time.get_ticks_usec()
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	await HeadlessWorld.settled(self, app, 0)
	if not HeadlessWorld.require_land(app, "minimap_probe"):
		quit(1)
		return
	var waiting: String = await HeadlessWorld.await_drawn_view(self, app, 600.0)
	if not waiting.is_empty():
		out("view", waiting)
	await HeadlessWorld.settle_quiet(self, app, 3000)
	out("app_ms", (Time.get_ticks_usec() - started) / 1000.0)
	minimap = app.hud.minimap
	watch(minimap)
	while minimap.get("_filling"):
		await process_frame
	await frames(30)
	out("minimap_rect", minimap.get_global_rect())
	out("centre", minimap.centre)
	var probe := InputEventMouseMotion.new()
	probe.position = minimap.size * 0.5
	send(probe)
	await frames(2)
	out("hovered", root.gui_get_hovered_control().get_path() if root.gui_get_hovered_control() != null else "none")
	out("final_transform", root.get_final_transform())
	out("window_size", DisplayServer.window_get_size())

func alone(map_path: String, room: String) -> void:
	var started: int = Time.get_ticks_usec()
	var options := BakedMapLoad.Options.new()
	options.seeding = RoomSeeding.seeded_items
	var laid: BakedMapLoad.Loaded = BakedMapLoad.open_map(map_path, options)
	if not laid.error.is_empty():
		push_error("minimap_probe: " + laid.error)
		return
	BakedMapLoad.commit(laid.overlay)
	out("rooms", laid.catalogue.rooms.size())
	out("load_ms", (Time.get_ticks_usec() - started) / 1000.0)
	var sizes: PackedStringArray = HeadlessWorld.argument("size", "300x300").split("x")
	minimap = Minimap.new()
	minimap.size = Vector2(float(sizes[0]), float(sizes[1]))
	minimap.show_all = HeadlessWorld.flag("all")
	root.add_child(minimap)
	var candidates: Array[Dictionary] = StartupWatch.place_candidates(laid.catalogue, LandmarkRegistry.new())
	watch(minimap)
	started = Time.get_ticks_usec()
	minimap.show_map(laid.catalogue, laid.overlay, candidates)
	var id: String = laid.catalogue.room_of_key(room)
	minimap.centre_on(id, id)
	var fill_frames: int = 0
	while minimap.get("_filling") and fill_frames < 5000:
		await process_frame
		fill_frames += 1
	await frames(5)
	out("fill_ms", (Time.get_ticks_usec() - started) / 1000.0)
	out("fill_frames", fill_frames)

func watch(node: Node) -> void:
	node.child_entered_tree.connect(func(child: Node) -> void: watch(child))
	for child: Node in node.get_children():
		watch(child)
	if node is CanvasItem and node.get_class() == "Node2D" and node.get_script() != null:
		(node as CanvasItem).draw.connect(func() -> void: tile_draws += 1)
	elif node is CanvasItem and node.name == "Marks":
		(node as CanvasItem).draw.connect(func() -> void: mark_draws += 1)

func send(event: InputEventMouse) -> void:
	event.global_position = minimap.get_global_transform_with_canvas() * event.position
	event.position = event.global_position
	root.push_input(event, true)

func frames(count: int) -> void:
	for _frame: int in count:
		await process_frame

var owners: Dictionary = {}
var render: Dictionary = {}

func note_render() -> void:
	for pair: Array in [["process", Performance.TIME_PROCESS], ["physics", Performance.TIME_PHYSICS_PROCESS], ["navigation", Performance.TIME_NAVIGATION_PROCESS]]:
		var key: String = "time_" + str(pair[0])
		if not render.has(key):
			render[key] = [] as Array[float]
		(render[key] as Array[float]).append(Performance.get_monitor(pair[1]) * 1000.0)
	for pair: Array in [["root", root.get_viewport_rid()], ["cache", (minimap.get("_cache") as SubViewport).get_viewport_rid()]]:
		var rid: RID = pair[1]
		RenderingServer.viewport_set_measure_render_time(rid, true)
		for side: String in ["cpu", "gpu"]:
			var value: float = RenderingServer.viewport_get_measured_render_time_cpu(rid) if side == "cpu" else RenderingServer.viewport_get_measured_render_time_gpu(rid)
			var key: String = "%s_%s" % [pair[0], side]
			if not render.has(key):
				render[key] = [] as Array[float]
			(render[key] as Array[float]).append(value)

func note_owners() -> void:
	note_render()
	var budget: FrameBudget = FrameBudget.shared()
	if budget == null:
		return
	var spent: Dictionary = budget.last_frame.get("owners", {})
	for owner: Variant in spent:
		owners[owner] = int(owners.get(owner, 0)) + int(spent[owner])

func counts_reset() -> void:
	render.clear()
	owners.clear()
	tile_draws = 0
	mark_draws = 0

func counts(key: String, events: int) -> void:
	out(key + "_tile_draws", tile_draws)
	out(key + "_mark_draws", mark_draws)
	out(key + "_events", events)
	var ranked: Array = owners.keys()
	ranked.sort_custom(func(a: Variant, b: Variant) -> bool: return int(owners[a]) > int(owners[b]))
	var top: PackedStringArray = []
	for owner: Variant in ranked.slice(0, 6):
		top.append("%s:%.1f" % [owner, int(owners[owner]) / 1000.0])
	out(key + "_owners_ms", ",".join(top))
	for part: String in render:
		spread(key + "_render_" + part, render[part] as Array[float])
	out(key + "_fps", Engine.get_frames_per_second())
	out(key + "_pan", minimap.pan)
	out(key + "_zoom", minimap.zoom())

func drag(key: String, by: Vector2, steps: int) -> void:
	pointer = minimap.size * 0.5
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pointer
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	send(press)
	await process_frame
	counts_reset()
	var input: Array[float] = []
	var frame: Array[float] = []
	var burst: int = int(HeadlessWorld.argument("burst", "1"))
	for _step: int in steps:
		var at: int = Time.get_ticks_usec()
		for _event: int in burst:
			var motion := InputEventMouseMotion.new()
			pointer += by
			motion.position = pointer
			motion.relative = by
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			send(motion)
		var handled: int = Time.get_ticks_usec()
		await process_frame
		note_owners()
		input.append((handled - at) / 1000.0)
		frame.append((Time.get_ticks_usec() - at) / 1000.0)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = pointer
	send(release)
	await process_frame
	spread(key + "_input", input)
	spread(key + "_frame", frame)
	counts(key, steps)

func wheel(key: String, index: MouseButton, notches: int) -> void:
	counts_reset()
	var input: Array[float] = []
	var frame: Array[float] = []
	var burst: int = int(HeadlessWorld.argument("burst", "1"))
	for _notch: int in notches:
		var at: int = Time.get_ticks_usec()
		for _event: int in burst:
			for pressed: bool in [true, false]:
				var event := InputEventMouseButton.new()
				event.button_index = index
				event.pressed = pressed
				event.position = minimap.size * 0.5
				send(event)
		var handled: int = Time.get_ticks_usec()
		await process_frame
		note_owners()
		input.append((handled - at) / 1000.0)
		frame.append((Time.get_ticks_usec() - at) / 1000.0)
	spread(key + "_input", input)
	spread(key + "_frame", frame)
	counts(key, notches)

func settle(key: String) -> void:
	counts_reset()
	var frame: Array[float] = []
	var started: int = Time.get_ticks_usec()
	var at: int = started
	while Time.get_ticks_usec() - started < 2000000:
		await process_frame
		note_owners()
		var now: int = Time.get_ticks_usec()
		frame.append((now - at) / 1000.0)
		at = now
		if not minimap.is_processing() and Time.get_ticks_usec() - started > int(Minimap.ZOOM_SETTLE * 2e6):
			break
	spread(key + "_frame", frame)
	counts(key, frame.size())

func idle(key: String, count: int) -> void:
	counts_reset()
	var frame: Array[float] = []
	var at: int = Time.get_ticks_usec()
	for _frame: int in count:
		await process_frame
		note_owners()
		var now: int = Time.get_ticks_usec()
		frame.append((now - at) / 1000.0)
		at = now
	spread(key + "_frame", frame)
	counts(key, count)
