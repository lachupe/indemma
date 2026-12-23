extends "res://tests/reach_near_smoke.gd"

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
	if not await arrive("8778", true):
		return
	var route: Array[String] = route_from("8778")
	for attempt: int in range(4):
		if not await arrive("8778", false):
			return
		window.hint_line(route)
		Engine.set_meta("spent", {})
		Engine.set_meta("made", {})
		var shown: Dictionary[String, bool] = {}
		var kinds: Dictionary[String, int] = {"planwait": 0, "partbuilt": 0, "unbuilt": 0}
		for room: String in window.desired:
			shown[room] = true
		var pieces: int = window.ladder.pieces_run
		var built: int = window.reach_preload.ahead_count
		var total: int = 0
		var began: int = Time.get_ticks_usec()
		var frames: int = Engine.get_process_frames()
		for id: String in route:
			total += not_ready_at(id)
			var begun: Dictionary[String, bool] = {}
			for job: Variant in window.ladder.get("_ahead"):
				if job.view != null:
					begun[job.id] = true
			if window.ladder.get("_rest") != null:
				for job: Variant in window.ladder.get("_rest"):
					if job.view != null:
						begun[job.id] = true
			for room: String in window.desired:
				shown[room] = true
				if not ready(room):
					var kind: String = "planwait" if window.resting_pool.kept_view(room) != null else ("partbuilt" if begun.has(room) or window.ladder.building(room) else "unbuilt")
					kinds[kind] += 1
			for frame: int in range(RUN_FRAMES):
				await process_frame
		window.hint_line([])
		var spent: Dictionary = Engine.get_meta("spent", {})
		print("ROW %d late %d load %.1f wall %d ms frames %d pieces %d queued ahead %d resting %d" % [attempt, total, machine_load(),
			(Time.get_ticks_usec() - began) / 1000, Engine.get_process_frames() - frames, window.ladder.pieces_run - pieces,
			window.reach_preload.ahead_count - built, window.resting_pool.resting.size()])
		var made: Dictionary = Engine.get_meta("made", {})
		var unseen: int = made.keys().filter(func(id: String) -> bool: return not shown.has(id)).size()
		print("ROW   late by kind %s; queued ahead in the run %d, never shown %d" % [kinds, made.size(), unseen])
		var names: Array = spent.keys().filter(func(key: String) -> bool: return not key.ends_with("#"))
		names.sort_custom(func(a: String, b: String) -> bool: return spent[a] > spent[b])
		for key: String in names:
			print("ROW   %s %d ms in %d calls" % [key, spent[key] / 1000, spent[key + "#"]])
	end_test(0)
