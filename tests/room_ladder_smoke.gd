# tier: map
extends "res://tests/far_ring_smoke.gd"

func run() -> void:
	var laptop: String = GraphicsSettings.PRESETS["laptop"]["props"]
	set_word(laptop)
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, at(Vector2i.ZERO))
	window.settle_now()
	await check_order(window)
	await check_cancel(window)
	check_rungs(window)
	set_word("")
	window.queue_free()
	await process_frame
	print("Room ladder smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_order(window: MapWindow) -> void:
	var body: String = at(Vector2i(-6, -6))
	var before: Dictionary[String, bool] = {}
	for id: String in window.views:
		before[id] = true
	window.refresh(body)
	check(window.pending.size() > 1 and window.pending[0] == body, "the body's room leads the ladder's queue: %s" % [window.pending.slice(0, 3)])
	check(not window.views.has(body) or window.ladder.rung_of(body) >= MapRoomView.RUNG_SHELL,
		"the step frame builds no room whole: the body's room is drawn only once its shell is laid")
	var first_shell: String = ""
	var props_early: Array[String] = []
	var at_props: Dictionary[String, bool] = {}
	var frames: int = 0
	var limit: int = Time.get_ticks_msec() + 60000
	while not window.settled() and Time.get_ticks_msec() < limit:
		await process_frame
		frames += 1
		for id: String in window.views:
			if before.has(id):
				continue
			var rung: int = window.ladder.rung_of(id)
			if first_shell.is_empty() and rung >= MapRoomView.RUNG_SHELL:
				first_shell = id
			if rung >= MapRoomView.RUNG_PROPS and not at_props.has(id):
				at_props[id] = true
				if not window.pending.is_empty():
					props_early.append(id)
		for id: String in either_or_none(window):
			check(false, "frame %d: room %s is drawn by both or by neither" % [frames, id])
	check(window.settled(), "the walk's window settles in frames (%d frames)" % frames)
	check(first_shell == body, "the body's room reaches its shell first: %s" % first_shell)
	check(props_early.is_empty(), "rung first: no room's props are laid while a room of the window waits for its shell: %s" % [props_early])
	check(frames > 1, "the rooms are built over several frames, not in one: %d" % frames)
	check(window.ladder.pieces_run > window.desired.size(), "rooms are built in pieces: %d pieces for %d rooms" % [window.ladder.pieces_run, window.desired.size()])

func check_cancel(window: MapWindow) -> void:
	var before: int = window.ladder.cancelled
	window.resting_pool.flush_resting()
	window.refresh(at(Vector2i(6, 6)))
	for piece: int in range(3):
		window.ladder.step(Time.get_ticks_usec() + 500)
	var building: Array[String] = []
	for id: String in window.pending:
		if window.ladder.building(id):
			building.append(id)
	check(not building.is_empty(), "a room is part-built after a frame of a relocation: %s" % [building])
	window.refresh(at(Vector2i(-6, 6)))
	var left: Array[String] = building.filter(func(id: String) -> bool: return window.ladder.building(id))
	check(left.is_empty() and window.ladder.cancelled > before,
		"a room that left the window is cancelled before it is finished: %s (cancelled %d)" % [left, window.ladder.cancelled - before])
	var calm: bool = await await_frames_until(window.settled, 60.0)
	check(calm, "the window settles after the cancelled build")

func check_rungs(window: MapWindow) -> void:
	var wrong: Array[String] = []
	for id: String in window.views:
		if window.ladder.rung_of(id) != MapRoomView.RUNG_PROPS:
			wrong.append(id)
	check(wrong.is_empty(), "a settled window holds every room at its props rung: %s" % [wrong])
	var far: Array[String] = []
	for id: String in window.horizon.indices:
		if not window.views.has(id) and window.horizon.draws(id) and window.ladder.rung_of(id) != MapRoomView.RUNG_FAR:
			far.append(id)
	check(far.is_empty(), "a room the distant map draws is at the far rung: %s" % [far])
