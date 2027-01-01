# tier: fast
extends "res://tests/far_ring_smoke.gd"

const STAIRS: Array[Vector2i] = [Vector2i(-9, 9), Vector2i(-8, 9)]
const UPPER_FIRST: int = 950
const STREET: Vector2i = Vector2i(9, -10)
const HOUSE_SIDE: String = "south"

class SlowFrame extends Node:
	func _process(_delta: float) -> void:
		OS.delay_msec(45)

class SwitchedPacing extends "res://src/runtime/core/play_pacing.gd":
	var gives_turns: bool = false

	func least_turn() -> int:
		return super.least_turn() if gives_turns else 0

func run() -> void:
	var laptop: String = GraphicsSettings.PRESETS["laptop"]["props"]
	set_word(laptop)
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	for cell: Vector2i in STAIRS:
		overlay.data["rooms"][at(cell)] = {"way_models": {"up": "built"}}
	bake_made_up(map, overlay)
	var streets: Dictionary = JsonFile.fixed(HouseKitCrown.STREETS_PATH)
	streets[at(STREET)] = {"axis": "ew", "west": 2.5, "centre": 2.5, "east": 2.5, "fronts": {HOUSE_SIDE: "alley_house"}}
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, at(Vector2i.ZERO))
	check(overlay.has_meta(&"ceiling_halls"), "the ceiling halls of the map are gathered before the first room stands")
	window.settle_now()
	check_replacements(window)
	await check_order(window)
	await check_cancel(window)
	check_ways_out(window)
	await check_houses_out(window)
	check_rungs(window)
	check_side_rebuild(window)
	check_build_now(window)
	check_ahead_apart(window)
	check_lay_order(window, Vector2i(6, -6), false)
	check_lay_order(window, Vector2i(0, 6), true)
	await check_slow_frames(window)
	await check_renewal(window)
	check_houses_end_with_window(window)
	set_word("")
	await process_frame
	print("Room ladder smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_build_now(window: MapWindow) -> void:
	window.settle_now()
	check_eq(window.ladder.props_waiting(), 0, "nothing waits for props in a settled window")
	var view: MapRoomView = window.ladder.build_now(window.current, window.active_frame)
	check_eq(view.rung, RoomRung.PROPS, "a room built at once is finished at once")
	check_eq(window.ladder.props_waiting(), 0, "and leaves nothing waiting behind for its props")
	check(window.ladder.idle(), "so the ladder is idle without a sweep")
	window.plans.forget(view)
	view.free()

func check_ahead_apart(window: MapWindow) -> void:
	window.settle_now()
	check(window.filled() and not window.scene_waiting(), "a settled window is filled and misses nothing")
	window.ladder.build_ahead(at(Vector2i(6, 6)), window.active_frame, func(_view: MapRoomView) -> void: pass)
	check(window.ladder.background_waiting(), "a room built ahead waits for the background's turn")
	check(window.filled(), "and does not hold back that the place is built")
	check(not window.ladder_waiting() and not window.scene_waiting(), "nor does it take the window's turn or slow the frames")
	window.ladder.drop_all()

func check_lay_order(window: MapWindow, spot: Vector2i, behind: bool) -> void:
	window.settle_now()
	window.resting_pool.flush_resting()
	var body: String = at(spot)
	var before: Dictionary[String, bool] = {}
	for id: String in window.views:
		before[id] = true
	var said: String = "in the background's turn" if behind else "in the step"
	window.refresh(body)
	var limit: int = Time.get_ticks_msec() + 30000
	while (window.ladder.rooms_building() > 0 or not window.pending.is_empty()) and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 100000)
	for id: String in window.desired:
		if id != body and laid_rung(window, id) >= RoomRung.SHELL:
			before[id] = true
	while window.plans.ready.size() < window.plans.waiting.size() and Time.get_ticks_msec() < limit:
		OS.delay_msec(1)
		window.plans.poll()
	check(window.plans.ready.size() > 1 and laid_rung(window, body) < RoomRung.SHELL,
		"every queued room's plan has come in and none is laid yet (%s): %d" % [said, window.plans.ready.size()])
	var early: Array[String] = []
	for turn: int in range(4000):
		if laid_rung(window, body) == RoomRung.PROPS:
			break
		if behind:
			window.ladder.step_background(Time.get_ticks_usec() + 1000)
		else:
			window.ladder.step(Time.get_ticks_usec() + 1000)
		if laid_rung(window, body) < RoomRung.PROPS:
			for id: String in window.desired:
				if id != body and not before.has(id) and laid_rung(window, id) >= RoomRung.SHELL and not id in early:
					early.append(id)
	check_eq(laid_rung(window, body), RoomRung.PROPS, "the body's room is built through its rungs (%s)" % said)
	check(early.is_empty(), "nearest first (ADR 0476): no farther room's plan is laid while the body's room has its props to go (%s): %s" % [said, early.slice(0, 6)])
	window.ladder.settle()

func laid_rung(window: MapWindow, id: String) -> int:
	var view: MapRoomView = window.views.get(id)
	if view == null:
		view = window.resting_pool.resting.get(id)
	return view.rung if view != null else RoomRung.NONE

func room_to_build_ahead(window: MapWindow) -> String:
	for id: String in cells.values():
		if window.reach_preload.wants_ahead(id):
			return id
	return ""

func check_slow_frames(window: MapWindow) -> void:
	window.settle_now()
	var ahead: String = room_to_build_ahead(window)
	check(not ahead.is_empty(), "the made-up map has a room to build ahead")
	var slow := SlowFrame.new()
	slow.process_priority = 1
	root.add_child(slow)
	var pacing := SwitchedPacing.new()
	window.budget.pacing = pacing
	window.budget.play_turn = func(budget: FrameBudget) -> void:
		budget.pacing.update(Time.get_ticks_usec(), true, false, false, true, budget.delays)
	check(await await_frames_until(pacing.quiet, 10.0), "the window counts as quiet online play")
	var built: Array[String] = []
	window.ladder.build_ahead(ahead, window.active_frame, func(view: MapRoomView) -> void:
		built.append(view.id)
		view.queue_free())
	for frame: int in range(30):
		await process_frame
	check(built.is_empty() and window.ladder.background_waiting(), "without a turn of its own the room waits as long as the frames are slow")
	pacing.gives_turns = true
	var frames: int = 0
	while built.is_empty() and frames < 200:
		await process_frame
		frames += 1
	check(built == [ahead], "online, in frames of 45 ms, a room built ahead is still finished (%d frames)" % frames)
	slow.queue_free()

func check_renewal(window: MapWindow) -> void:
	window.settle_now()
	var id: String = window.current
	var old: MapRoomView = window.view_of(id)
	var ladder: RoomLadder = window.ladder
	window.renew_rooms([id])
	for round: int in range(50):
		if ladder.building(id):
			break
		ladder.step(Time.get_ticks_usec() + 1)
	var stopped: int = ladder.cancelled
	check(ladder.building(id) and window.view_of(id) == old, "a room to be renewed is built in pieces beside the one that stands")
	window.renew_rooms([id])
	check(not ladder.building(id) and ladder.cancelled == stopped + 1 and window.pending.has(id), "and begun again when more is found meanwhile")
	var shown: Array[int] = []
	var note: Callable = func(view: MapRoomView) -> void:
		if view.id == id:
			shown.append(view.rung)
	window.view_shown.connect(note)
	var limit: int = Time.get_ticks_msec() + 60000
	while window.view_of(id) == old and Time.get_ticks_msec() < limit:
		await process_frame
	window.view_shown.disconnect(note)
	check(shown == [RoomRung.PROPS], "the old room stands until the new one has its furniture: %s" % [shown])
	window.settle_now()
	var beyond: String = room_to_build_ahead(window)
	check(not beyond.is_empty(), "the made-up map still has a room to build ahead")
	var made: Array[MapRoomView] = []
	ladder.build_ahead(beyond, window.active_frame, func(view: MapRoomView) -> void: made.append(view))
	var room_pieces: int = ladder.pieces_run - ladder.spaces_built
	for round: int in range(10000):
		if ladder.pieces_run - ladder.spaces_built > room_pieces:
			break
		ladder.step_background(Time.get_ticks_usec() + 20)
	stopped = ladder.cancelled
	var begun: bool = made.is_empty() and ladder.pieces_run - ladder.spaces_built > room_pieces
	window.renew_rooms([beyond])
	check(begun and ladder.cancelled == stopped + 1, "a room being built ahead is begun again too")
	for round: int in range(10000):
		if not made.is_empty():
			break
		ladder.step_background(-1)
	check(made.size() == 1, "and is made all the same")
	for view: MapRoomView in made:
		window.plans.forget(view)
		view.free()
	ladder.drop_all()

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

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var at_stairs: int = STAIRS.find(Vector2i(cell.x, cell.y)) if cell.z == 0 else -1
	if at_stairs >= 0:
		var upper: String = str(UPPER_FIRST + at_stairs)
		exits["up"] = upper
		super.add_room(map, upper, Vector3i(cell.x, cell.y, 1), "FIELD", {"down": id})
	super.add_room(map, id, cell, "CITY" if Vector2i(cell.x, cell.y) == STREET else terrain, exits)

func check_ways_out(window: MapWindow) -> void:
	var threaded: bool = window.ladder.ways_threaded
	check_way_hung(window)
	check_way_lost(window)
	for settled: bool in [true, false]:
		check_way_at_once(window, settled)
	check_way_dropped(window)
	window.ladder.ways_threaded = threaded
	window.settle_now()

func room_with_way_out(window: MapWindow) -> MapRoomView:
	window.refresh(at(Vector2i.ZERO))
	window.settle_now()
	window.resting_pool.flush_resting()
	RoomWaysBuilder.kept_shapes.clear()
	window.ladder.ways_threaded = true
	window.refresh(at(STAIRS[0]))
	var limit: int = Time.get_ticks_msec() + 30000
	while not window.pending.is_empty() and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 200)
		for id: String in window.pending:
			var view: MapRoomView = window.ladder.part_built(id)
			if view != null and view.ways_wait():
				return view
	check(false, "the ladder sends a room's way to a worker")
	return null

func ways_owner(view: MapRoomView) -> StringName:
	return StringName("ways:%d" % view.get_instance_id())

func made_whole(window: MapWindow, view: MapRoomView) -> bool:
	var kept: MapRoomView = window.views.get(view.id)
	return kept == view or window.resting_pool.resting.get(view.id) == view

func drawn_meshes(view: MapRoomView) -> Array:
	return view.find_children("*", "MeshInstance3D", true, false).map(func(node: Node) -> Mesh: return (node as MeshInstance3D).mesh)

func end_way_job(window: MapWindow, held: MapRoomView) -> void:
	window.ladder.ways_threaded = false
	window.ladder.jobs.cancel(ways_owner(held))
	window.ladder.jobs.drain()

func stand_in(window: MapWindow, held: MapRoomView, gate: Semaphore) -> int:
	end_way_job(window, held)
	var wait_for_gate: Callable = func() -> Variant:
		var limit: int = Time.get_ticks_msec() + 30000
		while not gate.try_wait() and Time.get_ticks_msec() < limit:
			OS.delay_msec(1)
		return null
	var sent: int = 0
	for draft: WayDraft in held.way_drafts():
		if draft.waits():
			window.ladder.jobs.run(ways_owner(held), 0, wait_for_gate, func(made: Variant) -> void: draft.take(made))
			sent += 1
	return sent

func check_way_hung(window: MapWindow) -> void:
	var held: MapRoomView = room_with_way_out(window)
	if held == null:
		return
	var draft: WayDraft = held.way_drafts()[0]
	check(window.ladder.jobs.busy(ways_owner(held)), "a way being shaped is the room's own job")
	var limit: int = Time.get_ticks_msec() + 30000
	while draft.waits() and Time.get_ticks_msec() < limit:
		OS.delay_msec(1)
		window.ladder.jobs.poll()
	window.ladder.ways_threaded = false
	window.ladder.jobs.drain()
	check(not draft.waits() and window.ladder.building(held.id), "the worker's shapes are taken by the draft before the room is done")
	if draft.waits():
		return
	var made: Array = draft.parts().filter(func(part: Variant) -> bool: return part is Mesh)
	while window.ladder.building(held.id) and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 1000)
	var drawn: Array = drawn_meshes(held)
	check(not made.is_empty() and made.all(func(mesh: Mesh) -> bool: return drawn.has(mesh)), "and the room hangs the very shapes the worker made: %d" % made.size())
	check(made_whole(window, held), "and is placed with them")

func check_way_lost(window: MapWindow) -> void:
	var held: MapRoomView = room_with_way_out(window)
	if held == null:
		return
	end_way_job(window, held)
	var draft: WayDraft = held.way_drafts()[0]
	var others: int = 0
	while draft.out_msec() < RestingPool.PLAN_STALL_MSEC / 2:
		window.ladder.step(Time.get_ticks_usec() + 1000)
		others = maxi(others, window.ladder.rooms_building() - 1)
	check(window.ladder.building(held.id) and not made_whole(window, held), "a room stands nowhere before its way is there")
	check(others > 0, "it is passed over, and the next room is built")
	var limit: int = Time.get_ticks_msec() + RestingPool.PLAN_STALL_MSEC + 30000
	while window.ladder.building(held.id) and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 1000)
	check(made_whole(window, held), "a way that never comes back is shaped in place, and the room is placed")

func check_way_at_once(window: MapWindow, settled: bool) -> void:
	var said: String = "settled" if settled else "stepped without a limit"
	var held: MapRoomView = room_with_way_out(window)
	if held == null:
		return
	var gate := Semaphore.new()
	var sent: int = stand_in(window, held, gate)
	check(sent > 0 and held.ways_wait() and window.ladder.jobs.busy(ways_owner(held)), "a way is still out when the room is asked for (%s)" % said)
	if settled:
		gate.post(sent)
	var taken: Array[int] = []
	window.ladder.jobs.run(&"another", 0, func() -> int: return 7, func(made: int) -> void: taken.append(made))
	if settled:
		window.ladder.settle()
	else:
		window.ladder.step(-1)
	check(made_whole(window, held) and not window.ladder.jobs.busy(ways_owner(held)), "a room whose way is out is built at once and leaves no job behind (%s)" % said)
	if not settled:
		gate.post(sent)
	window.ladder.settle()
	check_eq(window.ladder.jobs.pending(), 0, "no job is left (%s)" % said)
	check_eq(taken, [7], "and a job sent beside the way is taken (%s)" % said)

func check_way_dropped(window: MapWindow) -> void:
	var held: MapRoomView = room_with_way_out(window)
	if held == null:
		return
	var owner: StringName = ways_owner(held)
	end_way_job(window, held)
	var gate := Semaphore.new()
	var late: Array[bool] = []
	var wait_for_gate: Callable = func() -> bool:
		gate.wait()
		return true
	window.ladder.jobs.run(owner, 0, wait_for_gate, func(made: bool) -> void: late.append(made))
	var id: String = held.id
	window.plans.forget(held)
	held.free()
	var limit: int = Time.get_ticks_msec() + 30000
	while window.ladder.building(id) and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 1000)
	check(not window.ladder.building(id) and not window.ladder.jobs.busy(owner), "a room freed from outside takes its jobs with it")
	gate.post()
	window.ladder.settle()
	check(late.is_empty(), "and nothing takes what they bring later")

func street_job(window: MapWindow) -> RoomLadder.Piecework:
	window.refresh(at(Vector2i.ZERO))
	window.settle_now()
	window.resting_pool.flush_resting()
	window.ladder.ways_threaded = true
	window.refresh(at(STREET))
	var id: String = at(STREET)
	var limit: int = Time.get_ticks_msec() + 30000
	while window.pending.has(id) and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 200)
		var job: RoomLadder.Piecework = window.ladder.job_of(id)
		if job != null and job.houses != null:
			window.ladder.ways_threaded = false
			return job
	check(false, "the ladder has a street's house laid ahead")
	return null

func town_house(view: MapRoomView) -> MapRoof:
	var house := view.get_node_or_null("AlleyHouses/%s/RingHouse" % HOUSE_SIDE) as MapRoof
	check(house != null, "the street's house stands")
	return house

func hung_of(house: MapRoof, draft: HouseDraft) -> int:
	if house == null or draft.pour == null:
		return 0
	var laid: Array = draft.pour.meshes.values()
	return house.pieces.filter(func(piece: MeshInstance3D) -> bool: return laid.has(piece.mesh)).size()

func check_houses_out(window: MapWindow) -> void:
	var threaded: bool = window.ladder.ways_threaded
	check_house_hung(window)
	await check_house_lost(window)
	check_house_at_once(window)
	check_house_dropped(window)
	window.ladder.ways_threaded = threaded
	window.settle_now()
	Workers.end_all()

func laid_on_worker(draft: HouseDraft) -> bool:
	var limit: int = Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limit:
		if draft.task < 0 or Workers.is_done(draft.task):
			if draft.task >= 0 and draft.stock.complete():
				return true
			KitLoad.poll()
			draft.step(0)
		OS.delay_msec(1)
	return false

func check_house_hung(window: MapWindow) -> void:
	var job: RoomLadder.Piecework = street_job(window)
	if job == null:
		return
	var draft: HouseDraft = job.houses.drafts[job.id + HOUSE_SIDE]
	check(laid_on_worker(draft) and not draft.ready(), "a worker lays the house, and its meshes are left to the ladder")
	window.budget.ran.erase(&"room.houses")
	var limit: int = Time.get_ticks_msec() + 30000
	while window.ladder.building(job.id) and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 1000)
	check(draft.ready() and made_whole(window, job.view), "and is placed once the house is laid")
	check(window.budget.ran.has(&"room.houses"), "the frame log names what the ladder spends on the house")
	check(hung_of(town_house(job.view), draft) > 0, "the house that stands is the one laid ahead")
	check(job.houses == null and job.view.houses_laid.is_empty(), "and nothing keeps its draft")

func stuck_draft(gate: Semaphore) -> HouseDraft:
	var draft := HouseDraft.new("stuck", [], false, true)
	draft.task = Workers.start(func() -> void:
		var limit: int = Time.get_ticks_msec() + 30000
		while not gate.try_wait() and Time.get_ticks_msec() < limit:
			OS.delay_msec(1))
	return draft

func stuck(window: MapWindow, job: RoomLadder.Piecework, gate: Semaphore) -> HouseDraft:
	var draft: HouseDraft = stuck_draft(gate)
	job.houses.let_go()
	job.houses.drafts[job.id + HOUSE_SIDE] = draft
	while window.ladder.building(job.id) and not job.view.tail_next():
		window.ladder.step(Time.get_ticks_usec() + 200)
	check(window.ladder.houses_hold(job), "a room whose house is not laid waits before the piece that stands it")
	return draft

func check_house_lost(window: MapWindow) -> void:
	var job: RoomLadder.Piecework = street_job(window)
	if job == null:
		return
	var gate := Semaphore.new()
	var draft: HouseDraft = stuck(window, job, gate)
	var others: int = 0
	var limit: int = Time.get_ticks_msec() + RestingPool.PLAN_STALL_MSEC + 30000
	while window.ladder.building(job.id) and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 1000)
		others = maxi(others, window.ladder.rooms_building() - 1)
	check(others > 0, "the next room is built meanwhile")
	check(made_whole(window, job.view) and town_house(job.view) != null, "a house that never comes is laid in place, and the room is placed")
	check(draft.task < 0 and not gate.try_wait(), "and its draft is let go, not waited for")
	gate.post()
	await process_frame

func check_house_at_once(window: MapWindow) -> void:
	var job: RoomLadder.Piecework = street_job(window)
	if job == null:
		return
	var gate := Semaphore.new()
	stuck(window, job, gate)
	window.ladder.settle()
	check(made_whole(window, job.view) and town_house(job.view) != null, "a room whose house is out is built at once")
	gate.post()

func check_house_dropped(window: MapWindow) -> void:
	var job: RoomLadder.Piecework = street_job(window)
	if job == null:
		return
	var gate := Semaphore.new()
	var draft: HouseDraft = stuck(window, job, gate)
	window.refresh(at(Vector2i(-6, 6)))
	check(not window.ladder.building(job.id) and job.houses == null and draft.task < 0, "a room given up lets its house go")
	gate.post()
	window.ladder.settle()

func check_houses_end_with_window(window: MapWindow) -> void:
	var job: RoomLadder.Piecework = street_job(window)
	if job == null:
		window.free()
		return
	var gate := Semaphore.new()
	var drafts: Array[HouseDraft] = [stuck(window, job, gate), stuck_draft(gate)]
	var ahead: RoomLadder.Piecework = window.ladder.build_ahead(at(Vector2i(6, 6)), window.active_frame, func(_view: MapRoomView) -> void: pass)
	ahead.houses = HousesAhead.new({})
	ahead.houses.drafts["stuck"] = drafts[1]
	drafts.append(stuck_draft(gate))
	window.warmer.shell_drafts[&"stuck"] = drafts[2]
	Workers.end_all()
	root.remove_child(window)
	check(drafts.all(func(draft: HouseDraft) -> bool: return draft.task < 0),
		"a window that leaves the tree lets its houses go, those built ahead and the warmer's too")
	check_eq(Workers.let_go_out(), drafts.size(), "without waiting for them")
	gate.post(drafts.size())
	Workers.end_all()
	window.free()
	check_eq(Workers.let_go_out(), 0, "and the workers that end after it leave none behind")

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

func check_side_rebuild(window: MapWindow) -> void:
	var id: String = window.current
	window.settle_now()
	var old: MapRoomView = window.views[id]
	var context: EdgeContext = window.edge_context()
	var freed: Array = range(4).filter(func(side: int) -> bool:
		return EdgeLayer.owns_side(context, old, side) and RoomSides.free_side(old, side))
	check(not freed.is_empty(), "the body's room freed a side it shows")
	window.update_owners(id)
	var before: int = window.rebuilt_for_sides_rooms.get(id, 0)
	check(window.stale(id) and window.wants_build(id), "a room that shows a side it freed is to be built again")
	check_eq(window.rebuilt_for_sides_rooms.get(id, 0), before, "beginning to build it counts no rebuild: the old view still stands")
	var sides: Dictionary[int, Dictionary] = old.freed_sides.duplicate()
	old.freed_sides.clear()
	check(not window.wants_build(id) and not window.stale(id), "a build begun and dropped is not begun again once the side is not wanted")
	old.freed_sides = sides
	window.update_owners(id)
	window.ladder.settle()
	check(window.views[id] != old and not window.stale(id), "the room built again takes the old view's place")
	check_eq(window.rebuilt_for_sides_rooms.get(id, 0), before + 1, "and is counted once, as it takes it")
	for side_first: bool in [true, false]:
		check_two_reasons(window, id, sides, side_first)

func check_two_reasons(window: MapWindow, id: String, sides: Dictionary[int, Dictionary], side_first: bool) -> void:
	var said: String = "the side first" if side_first else "the side last"
	var view: MapRoomView = window.views[id]
	var before: int = window.rebuilt_for_sides_rooms.get(id, 0)
	view.freed_sides = sides.duplicate()
	if not side_first:
		window.mark_stale(id)
	window.update_owners(id)
	if side_first:
		window.mark_stale(id)
	view.freed_sides.clear()
	check(window.wants_build(id) and window.stale(id), "a room stale for another reason too is built though the side is not wanted (%s)" % said)
	view.freed_sides = sides.duplicate()
	window.update_owners(id)
	window.ladder.settle()
	check(window.views[id] != view and not window.stale(id), "and takes the old view's place (%s)" % said)
	check_eq(window.rebuilt_for_sides_rooms.get(id, 0), before + 1, "counted for the side it shows again (%s)" % said)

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
