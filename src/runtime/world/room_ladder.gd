class_name RoomLadder
extends RefCounted


const PROP_STAGES: Array[StringName] = [
	&"room.props", &"room.gems", &"room.zone", &"room.occupants", &"room.surfaces", &"room.materials",
]
const AHEAD_ORDER: float = 1.0e9
const PIECE_WARN_USEC: int = 4000
const LAYING_USEC: int = 2000

class Piecework:
	extends RefCounted
	var id: String
	var frame: StringName
	var view: MapRoomView
	var place: Callable
	var first: bool = false
	var ahead: bool = false
	var made: bool = false
	var ways: StringName = &""
	var houses: HousesAhead

class Tail:
	extends Node
	var ladder: RoomLadder

	func _init() -> void:
		name = "LadderTail"
		FrameMarks.place(self, FrameMarks.STREAMS_LAST)

	func _process(_delta: float) -> void:
		var window: MapWindow = ladder.window
		if window.layout_pending or window.catalogue == null or window.stepped_now():
			return
		var started: int = Time.get_ticks_usec()
		var left: int = window.budget.take(&"fill.ahead", MapWindow.PRIORITY_PREFETCH if window.budget.pacing.quiet() and ladder.background_waiting() else -1)
		if left <= 0:
			return
		window.budget.open(&"fill.ahead")
		ladder.step_background(started + left)
		window.budget.close_spent()

var window: MapWindow
var resting_pool: RestingPool
var reach_preload: ReachPreload
var local_spaces: LocalSpaces
var wall_fade: WallFade
var _building: Dictionary[String, Piecework] = {}
var _ahead: Array[Piecework] = []
var _props: Array[int] = []
var _ready_props: Dictionary[int, Array] = {}
var props_replaced: int = 0
var _props_step: Dictionary[int, int] = {}
var jobs := JobQueue.new()
var ways_threaded: bool = DisplayServer.get_name() != "headless"
var _waiting: Dictionary[int, bool] = {}
var pieces_run: int = 0
var pieces_over: int = 0
var cancelled: int = 0
var spaces_built: int = 0

func _init(owner_window: MapWindow) -> void:
	window = owner_window

func let_houses_go() -> void:
	for job: Piecework in _building.values() + _ahead:
		_drop_houses(job)

func unlink() -> void:
	let_houses_go()
	resting_pool = null
	reach_preload = null
	local_spaces = null
	wall_fade = null

func rung_of(id: String) -> int:
	var view: MapRoomView = window.views.get(id)
	if view != null and is_instance_valid(view):
		return view.rung
	return RoomRung.FAR if window.horizon.draws(id) else RoomRung.NONE

func building(id: String) -> bool:
	return _building.has(id)

func job_of(id: String) -> Piecework:
	return _building.get(id)

func part_built(id: String) -> MapRoomView:
	return _building[id].view if _building.has(id) else null

func idle() -> bool:
	return _building.is_empty() and _ahead.is_empty() and _props.is_empty() and _ready_props.is_empty() and jobs.pending() == 0

func window_whole() -> bool:
	if not _building.is_empty():
		return false
	for key: int in _props + _ready_props.keys():
		var view: MapRoomView = instance_from_id(key) as MapRoomView
		if view != null and window.views.get(view.id) == view:
			return false
	return true

func rooms_building() -> int:
	return _building.size()

func background_waiting() -> bool:
	return not _ahead.is_empty() or props_waiting() > 0

func shells_waiting() -> int:
	return _building.size() + _ahead.size()

func props_waiting() -> int:
	return _props.size() + _ready_props.size()

func visible_replacements() -> Dictionary:
	var count: int = 0
	var oldest: int = 0
	var now: int = Time.get_ticks_msec()
	for key: int in _ready_props:
		var view := instance_from_id(key) as MapRoomView
		if view != null and window.views.get(view.id) == view:
			count += _ready_props[key].size()
			var since: int = _ready_props[key][0][1]
			oldest = maxi(oldest, now - since)
	return {"visible_swaps": count, "visible_swap_wait_ms": oldest}

func queue_prop(draw: Callable, key: int) -> void:
	if not is_instance_id_valid(key) or not is_instance_valid(window):
		return
	if not _ready_props.has(key):
		_ready_props[key] = []
	_ready_props[key].append([draw, Time.get_ticks_msec()])

func _next_replacement(visible_only: bool) -> MapRoomView:
	var nearest: MapRoomView = null
	var distance: float = INF
	for key: int in _ready_props.keys():
		var view := instance_from_id(key) as MapRoomView
		if view == null or not view.is_inside_tree() or view.is_queued_for_deletion() or view.rung == RoomRung.NONE:
			_ready_props.erase(key)
			continue
		if visible_only and window.views.get(view.id) != view:
			continue
		if view.id == window.current and window.views.get(view.id) == view:
			return view
		var ring: float = _ring(view)
		if ring < distance:
			distance = ring
			nearest = view
	return nearest

func _replace_prop(nearest: MapRoomView) -> bool:
	if nearest == null:
		return false
	var key: int = nearest.get_instance_id()
	var entry: Array = _ready_props[key].pop_front()
	var draw: Callable = entry[0]
	if _ready_props[key].is_empty():
		_ready_props.erase(key)
	var started: int = Time.get_ticks_usec()
	FrameBudget.begin(&"room.replace", nearest.id)
	if draw.call(nearest):
		props_replaced += 1
		wall_fade.props_replaced(nearest)
	FrameBudget.end(&"room.replace")
	_note_piece(nearest.id, RoomRung.PROPS, started)
	return true

func step(until: int) -> Array[String]:
	var woken: Array[String] = []
	_poll_jobs()
	_step_houses(until)
	while until < 0 or Time.get_ticks_usec() < until:
		if not _ready_props.is_empty():
			var body: MapRoomView = window.views.get(window.current)
			if body != null and _ready_props.has(body.get_instance_id()):
				_replace_prop(body)
				continue
		var wake_now: Array[String] = resting_pool.wake_some(until)
		woken.append_array(wake_now)
		if not wake_now.is_empty():
			continue
		if (not resting_pool.waking.is_empty() or not _building.is_empty()) and _lay(until):
			continue
		if not next_piece(false, true, until < 0):
			break
	return woken

func step_background(until: int) -> void:
	_poll_jobs()
	_step_houses(until)
	while until < 0 or Time.get_ticks_usec() < until:
		if not _lay(until) and not next_piece(true, false, until < 0):
			return

func _lay(until: int) -> bool:
	if _next_plan() < 0 and not window.plans.late_ready():
		return false
	FrameBudget.begin(&"fill.plans")
	window.plans.finish_ready(until, _next_plan)
	FrameBudget.end(&"fill.plans")
	return true

func _next_plan() -> int:
	if window.plans.ready.is_empty():
		return -1
	var held: MapRoomView = _props_view(false)
	var most: float = INF if held == null else _ring(held)
	var best: int = -1
	var best_ring: float = INF
	for index: int in range(window.plans.ready.size()):
		var view: MapRoomView = window.plans.ready_view(index)
		if view == null:
			return index
		var ring: float = _ring(view)
		if ring <= most and (best < 0 or ring < best_ring):
			best = index
			best_ring = ring
	return best

func settle() -> Array[String]:
	var woken: Array[String] = []
	for round: int in range(MapWindow.SETTLE_ROUNDS * 4):
		_finish_jobs()
		while _build_piece():
			pass
		window.plans.finish_all()
		CaveWebSeats.finish_all(window.catalogue)
		woken.append_array(resting_pool.wake_some(-1, true))
		_finish_jobs()
		while _replace_prop(_next_replacement(false)) or props_step(false):
			pass
		if window.pending.is_empty() and _building.is_empty() and _ahead.is_empty() and window.plans.pending() == 0:
			break
	return woken

func build_now(id: String, frame: StringName) -> MapRoomView:
	var job := Piecework.new()
	job.id = id
	job.frame = frame
	_make(job, false)
	while job.view.build_next_piece():
		pass
	job.view.soil_near = null
	window.finish_shell(job.view)
	if window.plans.waits_for_deck(job.view) or props_await_faces(job.view) or not CaveWebSeats.ready(job.view):
		return job.view
	for stage: StringName in PROP_STAGES:
		window.props_piece(job.view, stage)
	window.set_rung(job.view, RoomRung.PROPS)
	var key: int = job.view.get_instance_id()
	_props.erase(key)
	_props_step.erase(key)
	return job.view

func build_planned(id: String, frame: StringName) -> MapRoomView:
	var job := Piecework.new()
	job.id = id
	job.frame = frame
	_make(job, true)
	var more: bool = true
	while more:
		window.plans.enter(job.view)
		more = job.view.build_next_piece()
	job.view.soil_near = null
	if not window.plans.end(job.view, window.finish_shell.bind(job.view, false)):
		window.finish_shell(job.view, false)
	return job.view

func build_ahead(id: String, frame: StringName, place: Callable) -> Piecework:
	var job := Piecework.new()
	job.id = id
	job.frame = frame
	job.place = place
	job.ahead = true
	_ahead.append(job)
	return job

func add_props(view: MapRoomView) -> void:
	_props.append(view.get_instance_id())
	_props_step[view.get_instance_id()] = 0
	_await_faces(view)
	_await_skins(view)

func props_await_faces(view: MapRoomView) -> bool:
	return _waiting.has(view.get_instance_id())

func rooms_awaiting_faces() -> int:
	return _waiting.size()

func drain_faces() -> void:
	jobs.drain(false)

func _await_faces(view: MapRoomView) -> void:
	var key: int = view.get_instance_id()
	if _waiting.has(key):
		return
	var make: Callable = CaveDrawnRock.wanted(view, window.catalogue, window.overlay)
	if make.is_valid():
		_waiting[key] = true
		jobs.run(_faces_owner(key), 0, make, _take_faces.bind(key))

func _faces_owner(key: int) -> StringName:
	return StringName("faces:%d" % key)

func _take_faces(made: Array, key: int) -> void:
	_waiting.erase(key)
	var view := instance_from_id(key) as MapRoomView
	if view != null:
		(view.get_meta(CaveDrawnRock.HELD) as Array).append_array(made)

func _poll_jobs() -> void:
	if jobs.pending() > 0:
		jobs.poll()

func _step_houses(until: int) -> void:
	var most: int = mini(until, Time.get_ticks_usec() + HousesAhead.STEP_USEC)
	for job: Piecework in _building.values() + _ahead:
		if job.houses != null and Time.get_ticks_usec() < most:
			FrameBudget.begin(&"room.houses", job.id)
			job.houses.step(most)
			FrameBudget.end(&"room.houses")

func _send_houses(job: Piecework) -> void:
	var designs: Dictionary[String, String] = RoomTown.houses_ahead(job.view)
	if not designs.is_empty():
		job.houses = HousesAhead.new(designs)

func _drop_houses(job: Piecework) -> void:
	if job.houses != null:
		job.houses.let_go()
		job.houses = null

func _finish_jobs() -> void:
	jobs.drain()
	while jobs.pending() > 0:
		jobs.poll()

func _await_skins(view: MapRoomView) -> void:
	var make: Callable = ShellSkin.wanted(view, window.catalogue)
	if make.is_valid():
		var key: int = view.get_instance_id()
		jobs.run(StringName("skins:%d" % key), 0, make, _take_skins.bind(key))

func _take_skins(made: Dictionary[String, Dictionary], key: int) -> void:
	var view := instance_from_id(key) as MapRoomView
	if view != null:
		ShellSkin.take(view, window.catalogue, made)


func follow_wanted(wanted: Dictionary[String, bool]) -> void:
	for id: String in _building.keys():
		if not wanted.has(id):
			_stop(id)

func restart(id: String) -> void:
	if _building.has(id):
		_stop(id)
	for job: Piecework in _ahead:
		if job.id == id and job.view != null:
			cancel(job)
			job.view = null

func _stop(id: String) -> void:
	cancel(_building[id])
	_building.erase(id)

func cancel(job: Piecework) -> void:
	jobs.cancel(job.ways)
	_drop_houses(job)
	if job.view != null and is_instance_valid(job.view):
		window.plans.cancel(job.view)
		window.retire(job.view)
	cancelled += 1

func drop_all() -> void:
	for job: Piecework in _building.values():
		cancel(job)
	for job: Piecework in _ahead:
		cancel(job)
	_building.clear()
	_ahead.clear()

func _next_job(ahead: bool, at_once: bool) -> Piecework:
	var at: int = 0
	while at < window.pending.size():
		var id: String = window.pending[at]
		if _building.has(id):
			if at_once or not _held(_building[id]):
				return _building[id]
			at += 1
			continue
		if not window.wants_build(id):
			window.pending.remove_at(at)
			continue
		var job := Piecework.new()
		job.id = id
		job.frame = window.active_frame
		job.first = id == window.current
		job.place = window.rest_made
		_building[id] = job
		return job
	at = 0
	while ahead and at < _ahead.size():
		var job: Piecework = _ahead[at]
		if job.made or reach_preload.wants_ahead(job.id) or job.view != null:
			if at_once or not _held(job):
				return job
			at += 1
			continue
		_ahead.remove_at(at)
		cancelled += 1
	return null

func _held(job: Piecework) -> bool:
	return ways_hold(job) or houses_hold(job)

func houses_hold(job: Piecework) -> bool:
	return job.houses != null and is_instance_valid(job.view) and job.view.tail_next() and job.houses.waits() \
		and job.houses.out_msec() < RestingPool.PLAN_STALL_MSEC

func ways_wait(job: Piecework) -> bool:
	return job.view != null and is_instance_valid(job.view) and job.view.ways_wait()

func ways_hold(job: Piecework) -> bool:
	return ways_wait(job) and job.view.ways_out_msec() < RestingPool.PLAN_STALL_MSEC

func _send_ways(job: Piecework) -> void:
	if not ways_threaded:
		return
	for draft: WayDraft in job.view.way_drafts():
		if draft.unsent():
			jobs.run(job.ways, 0, draft.send(), func(made: Variant) -> void: draft.take(made))

func next_piece(ahead: bool, window_only: bool, at_once: bool) -> bool:
	if not window.stepped_now() and body_whole():
		var space: StringName = local_spaces.next_space()
		if not space.is_empty():
			var started: int = Time.get_ticks_usec()
			local_spaces.build_next(space)
			spaces_built += 1
			_note_piece(str(space), RoomRung.SHELL, started)
			return true
	var job: Piecework = _next_job(ahead, at_once)
	var props: MapRoomView = _props_view(window_only)
	if not _ready_props.is_empty():
		var ready: MapRoomView = _next_replacement(window_only)
		if ready != null and (job == null or _ring(ready) <= _job_ring(job)) and (props == null or _ring(ready) <= _ring(props)):
			return _replace_prop(ready)
	if job != null and (props == null or _job_ring(job) <= _ring(props)):
		return _build_job(job, at_once)
	if props == null:
		return false
	_props_of(props)
	return true

func body_whole() -> bool:
	if _building.has(window.current) or window.pending.has(window.current):
		return false
	var body: MapRoomView = window.views.get(window.current)
	return body == null or body.rung >= RoomRung.PROPS

func _job_ring(job: Piecework) -> float:
	var layout: MapLayout = window.catalogue.layout
	var apart: Vector2 = (layout.centre_of(job.id) - layout.centre_of(window.current)).abs()
	var ring: float = 0.0 if job.id == window.current else maxf(apart.x, apart.y)
	return ring + (AHEAD_ORDER if job.ahead else 0.0)

func _ring(view: MapRoomView) -> float:
	var layout: MapLayout = window.catalogue.layout
	var apart: Vector2 = (layout.centre_of(view.id) - layout.centre_of(window.current)).abs()
	var ring: float = 0.0 if view.id == window.current else maxf(apart.x, apart.y)
	var windowed: bool = window.views.get(view.id) == view or (resting_pool.resting.get(view.id) == view and view.id in resting_pool.waking)
	return ring + (0.0 if windowed else AHEAD_ORDER)

func _build_piece() -> bool:
	var job: Piecework = _next_job(true, true)
	if job == null:
		return false
	return _build_job(job, true)

func _build_job(job: Piecework, at_once: bool) -> bool:
	var started: int = Time.get_ticks_usec()
	var plans: RoomPlans = window.plans
	if job.view != null and not is_instance_valid(job.view):
		_drop(job)
		return true
	if job.view == null:
		_make(job, true)
		if ways_threaded and not at_once:
			_send_houses(job)
	else:
		if ways_wait(job):
			jobs.cancel(job.ways)
		if job.houses != null and job.view.tail_next():
			job.view.houses_laid = job.houses.take()
			job.houses = null
		plans.enter(job.view)
		var more: bool = job.view.build_next_piece()
		if not more:
			job.view.houses_laid.clear()
			job.view.soil_near = null
			_made(job)
		else:
			plans.leave()
			if not at_once:
				_send_ways(job)
	_note_piece(job.id, RoomRung.SHELL, started)
	return true

func _make(job: Piecework, collect: bool) -> void:
	var view: MapRoomView = window.make_view(job.id, job.frame)
	job.view = view
	jobs.cancel(job.ways)
	job.ways = StringName("ways:%d" % view.get_instance_id())
	if collect:
		view.soil_near = resting_pool.soil_shared()
		window.plans.begin(view, not job.ahead, job.first)
		window.plans.enter(view)
	view.begin_build(window.catalogue, window.overlay, job.id, window.buildings)
	if collect:
		window.plans.leave()

func _made(job: Piecework) -> void:
	job.made = true
	var view: MapRoomView = job.view
	if not window.plans.end(view, window.finish_shell.bind(view)):
		window.finish_shell(view)
	if job.ahead:
		_ahead.erase(job)
	else:
		_building.erase(job.id)
		window.pending.erase(job.id)
	job.place.call(view)

func _drop(job: Piecework) -> void:
	_drop_houses(job)
	cancelled += 1
	if job.ahead:
		_ahead.erase(job)
	else:
		_building.erase(job.id)
		window.pending.erase(job.id)

func props_step(window_only: bool) -> bool:
	var view: MapRoomView = _props_view(window_only)
	if view == null:
		return false
	_props_of(view)
	return true

func _props_view(window_only: bool) -> MapRoomView:
	var best: MapRoomView = null
	var best_ring: float = INF
	for key: int in _props.duplicate():
		var view: MapRoomView = instance_from_id(key) as MapRoomView
		if view == null or view.rung != RoomRung.SHELL or not view.is_inside_tree():
			_props.erase(key)
			_props_step.erase(key)
			if _waiting.erase(key):
				jobs.cancel(_faces_owner(key))
			continue
		if _waiting.has(key) or window.plans.waits_for_deck(view) or not CaveWebSeats.ready(view):
			continue
		var ring: float = _ring(view)
		if ring < best_ring:
			best_ring = ring
			best = view
	if best != null and window_only and window.views.get(best.id) != best and not resting_pool.replaces(best):
		return null
	return best

func _props_of(view: MapRoomView) -> void:
	var key: int = view.get_instance_id()
	var started: int = Time.get_ticks_usec()
	var piece: int = _props_step[key]
	if PROP_STAGES[piece] == &"room.gems" and not _gems_ready(view):
		_note_piece(view.id, RoomRung.PROPS, started)
		return
	var more: bool = window.props_piece(view, PROP_STAGES[piece], started + LAYING_USEC)
	_note_piece(view.id, RoomRung.PROPS, started)
	if more:
		return
	if piece + 1 >= PROP_STAGES.size():
		window.set_rung(view, RoomRung.PROPS)
		_props.erase(key)
		_props_step.erase(key)
	else:
		_props_step[key] = piece + 1

func _gems_ready(view: MapRoomView) -> bool:
	FrameBudget.begin(&"room.gems", view.id)
	var ready: bool = GemReady.step(view, window.catalogue)
	FrameBudget.end(&"room.gems")
	return ready

func _note_piece(id: String, rung: int, started: int) -> void:
	pieces_run += 1
	var spent: int = Time.get_ticks_usec() - started
	if spent > PIECE_WARN_USEC:
		pieces_over += 1
		FrameBudget.warn_piece(id, rung, spent)
