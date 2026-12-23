extends "res://tests/reach_near_smoke.gd"

const ATTEMPTS: int = 3

func start_room() -> String:
	return ""

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(real_map_path(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, SETTLE_SECONDS, "the map load"):
		return
	window = app.window
	window.follow_memory = false
	window.reach_preload.reach_enabled = true
	Engine.max_fps = FRAMES_A_SECOND
	var start: String = start_room()
	if not await arrive(start, true):
		return
	var route: Array[String] = route_from(start)
	for attempt: int in range(ATTEMPTS):
		await typed_run(start, route, attempt)
	check(true, "typed runs counted")
	end_test(1 if failed else 0)

func typed_run(start: String, route: Array[String], attempt: int) -> void:
	if not await arrive(start, false):
		return
	window.hint_line(route)
	var total: int = 0
	var stood: int = 0
	var nearest: float = INF
	var before: float = machine_load()
	for id: String in route:
		stood += int(ready(id))
		total += not_ready_at(id)
		nearest = minf(nearest, nearest_missing())
		for frame: int in range(RUN_FRAMES):
			await process_frame
	window.hint_line([])
	print("ROW %s %d | late %d | nearest %.1f | stood %d/%d | load %.1f %.1f" % [start, attempt, total, nearest, stood, route.size(), before, machine_load()])
