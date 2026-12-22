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
	check_replacements(window)
	await check_order(window)
	await check_cancel(window)
	check_rungs(window)
	check_steps_into(window)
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
	var finished: Array[String] = []
	var record: Callable = func(id: String) -> void: finished.append(id)
	window.room_dressed.connect(record)
	window.refresh(body)
	check(window.pending.size() > 1 and window.pending[0] == body, "the body's room leads the ladder's queue: %s" % [window.pending.slice(0, 3)])
	check(not window.views.has(body) or window.ladder.rung_of(body) >= RoomRung.SHELL,
		"the step frame builds no room whole: the body's room is drawn only once its shell is laid")
	var first_shell: String = ""
	var out_of_order: Array[String] = []
	var reached: Dictionary[String, int] = {}
	var frames: int = 0
	var limit: int = Time.get_ticks_msec() + 60000
	while not window.settled() and Time.get_ticks_msec() < limit:
		await process_frame
		frames += 1
		for id: String in window.views:
			if before.has(id):
				continue
			var rung: int = window.ladder.rung_of(id)
			if first_shell.is_empty() and rung >= RoomRung.SHELL:
				first_shell = id
			if rung >= RoomRung.SHELL and rung > reached.get(id, RoomRung.NONE):
				reached[id] = rung
				out_of_order.append_array(nearer_unfinished(window, before, id))
		for id: String in either_or_none(window):
			check(false, "frame %d: room %s is drawn by both or by neither" % [frames, id])
	window.room_dressed.disconnect(record)
	check(finished.count(body) == 1 and window.ladder.rung_of(body) == RoomRung.PROPS,
		"the body room finishes its ordered stages and announces completion once")
	check(window.settled(), "the walk's window settles in frames (%d frames)" % frames)
	check(first_shell == body, "the body's room reaches its shell first: %s" % first_shell)
	check(out_of_order.is_empty(), "nearest first (ADR 0317): no room moves up a rung while a nearer room of the window is unfinished: %s" % [out_of_order.slice(0, 6)])
	check(frames > 1, "the rooms are built over several frames, not in one: %d" % frames)
	check(window.ladder.pieces_run > window.desired.size(), "rooms are built in pieces: %d pieces for %d rooms" % [window.ladder.pieces_run, window.desired.size()])

func nearer_unfinished(window: MapWindow, before: Dictionary[String, bool], id: String) -> Array[String]:
	var ids: Array[String] = []
	for other: String in window.views:
		if not before.has(other) and other != id:
			ids.append(other)
	ids.append(id)
	var rings: Dictionary[String, float] = window.rings_of(ids)
	var found: Array[String] = []
	for other: String in ids:
		if other != id and rings[other] < rings[id] and window.ladder.rung_of(other) < RoomRung.PROPS:
			found.append("%s before %s" % [id, other])
	return found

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

func begun(window: MapWindow) -> Array[String]:
	var found: Array[String] = []
	for id: String in window.pending:
		if window.ladder.building(id):
			found.append(id)
	for id: String in window.resting_pool.resting:
		found.append(id)
	for job: RoomLadder.Piecework in window.ladder._ahead:
		found.append(job.id)
	for id: String in window.views:
		if not window.stale(id):
			found.append(id)
	return found

func newly_begun(window: MapWindow, known: Dictionary[String, bool]) -> Array[String]:
	var found: Array[String] = begun(window).filter(func(id: String) -> bool: return not known.has(id))
	for id: String in found:
		known[id] = true
	return found

func one_piece(window: MapWindow) -> bool:
	window.plans.finish_all()
	window.resting_pool.wake_some(-1)
	return window.ladder._piece(true, false) or window.queue_ahead()

func check_steps_into(window: MapWindow) -> void:
	var body: String = at(Vector2i(6, -6))
	var outside: String = at(Vector2i(-1, -6))
	window.refresh(body)
	window.ladder.drop_all()
	window.resting_pool.flush_resting()
	window.refresh(body)
	window._refreshed_frame = -1
	var inside: String = window.pending.back()
	check(window.pending.size() > 8 and window.pending[0] == body and inside != body and not window.desired.has(outside),
		"a relocation waits for %d rooms, the body's first, the first step's last, the second step's outside the window" % window.pending.size())
	window.hint_line([inside, outside])
	window.reach_preload.plan_ahead()
	window.reach_preload.look_ahead(-1)
	var known: Dictionary[String, bool] = {}
	var order: Array[String] = newly_begun(window, known)
	window.plans.hold(true)
	for piece: int in range(400):
		window.ladder._piece(true, false)
		order.append_array(newly_begun(window, known))
		if order.size() > 3:
			break
	check(order.size() > 3 and order[0] == body and not outside in order,
		"while the body's room waits for its plan no room of the next steps passes the window's queue: %s" % [order])
	window.plans.finish_all()
	window.plans.hold(false)
	while window.ladder.rung_of(body) < RoomRung.PROPS and one_piece(window):
		var early: Array[String] = newly_begun(window, known)
		check(early.is_empty(), "the body's room keeps every rung first: no room is begun before it is whole: %s" % [early])
	check(window.ladder.rung_of(body) == RoomRung.PROPS and window.ladder.body_whole(), "the body's room is whole")
	var next: Array[String] = []
	while next.size() < 2 and one_piece(window):
		next.append_array(newly_begun(window, known))
	check(next == ([inside, outside] as Array[String]),
		"then the rooms the next steps go into pass the window's queue, in the order of the walk: %s, not %s" % [[inside, outside], next])
	while not window.resting_pool.resting.has(outside) and one_piece(window):
		pass
	window.renew_stand_ins(window.views[body])
	check(window.pending.size() > 2 and window.pending.back() == body, "the body's room is to be made again and stands last in the queue")
	newly_begun(window, known)
	while not window.ladder.building(body) and one_piece(window):
		var passed: Array[String] = newly_begun(window, known)
		passed.erase(body)
		check(passed.is_empty(), "the body's room made again goes before every other room: %s" % [passed])
	var propped: bool = false
	var ahead_early: Array[String] = []
	while not (window.pending.is_empty() and window.ladder.window_whole() and window.resting_pool.waking.is_empty()) and one_piece(window):
		var view: MapRoomView = window.resting_pool.resting.get(outside)
		propped = propped or view == null or view.rung >= RoomRung.PROPS or window.ladder._props_step.get(view.get_instance_id(), 0) > 0
		if not window.pending.is_empty():
			for id: String in newly_begun(window, known):
				if not window.desired.has(id):
					ahead_early.append(id)
	check(not propped, "the room stepped into outside the window passes it up to its shell: its props wait for the whole window")
	check(ahead_early.is_empty(), "no other room outside the window passes the window's queue: %s" % [ahead_early])
	window.hint_line([at(Vector2i(-2, -6))])
	window.reach_preload.plan_ahead()
	window.reach_preload.look_ahead(-1)
	while passing(window) == 0 and one_piece(window):
		pass
	var passed_before: int = passing(window)
	window.hint_line([])
	window.reach_preload.plan_ahead()
	check(passed_before == 1 and passing(window) == 0, "a room the line no longer goes into gives its place up (%d passing before)" % passed_before)
	window.settle_now()

func passing(window: MapWindow) -> int:
	return window.ladder._ahead.filter(func(job: RoomLadder.Piecework) -> bool: return job.into).size()

func check_rungs(window: MapWindow) -> void:
	var wrong: Array[String] = []
	for id: String in window.views:
		if window.ladder.rung_of(id) != RoomRung.PROPS:
			wrong.append(id)
	check(wrong.is_empty(), "a settled window holds every room at its props rung: %s" % [wrong])
	var far: Array[String] = []
	for id: String in window.horizon.indices:
		if not window.views.has(id) and window.horizon.draws(id) and window.ladder.rung_of(id) != RoomRung.FAR:
			far.append(id)
	check(far.is_empty(), "a room the distant map draws is at the far rung: %s" % [far])

func check_replacements(window: MapWindow) -> void:
	var order: Array[String] = []
	var draw: Callable = func(view: MapRoomView) -> bool:
		order.append(view.id)
		return true
	var ids: Array[String] = [window.current, at(Vector2i(1, 0)), at(Vector2i(2, 0))]
	for i: int in range(ids.size() - 1, -1, -1):
		var view: MapRoomView = window.views[ids[i]]
		window.ladder.queue_prop(draw, view.get_instance_id())
	var retired := MapRoomView.new()
	window.ladder.queue_prop(draw, retired.get_instance_id())
	retired.free()
	check_eq(window.ladder.visible_replacements()["visible_swaps"], ids.size(), "only visible replacements enter the trace")
	check(not window.ladder.window_whole(), "ready visible props keep the window busy")
	window.ladder.step(-1)
	check(order == ids, "replacements run from the body out and skip retired rooms (%s)" % [order])
	check(window.ladder.window_whole() and window.ladder.props_waiting() == 0, "the replacement queue drains")
