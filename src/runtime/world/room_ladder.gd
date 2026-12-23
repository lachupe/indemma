class_name RoomLadder
extends RefCounted


const PROP_STAGES: Array[StringName] = [
	&"room.props", &"room.gems", &"room.zone", &"room.occupants", &"room.surfaces", &"room.materials",
]
const AHEAD_ORDER: float = 1.0e9
const PIECE_WARN_USEC: int = 4000

class Piecework:
	extends RefCounted
	var id: String
	var frame: StringName
	var view: MapRoomView
	var place: Callable
	var first: bool = false
	var ahead: bool = false
	var into: bool = false
	var rest: bool = false
	var made: bool = false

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
		var left: int = window.budget.take(&"fill.ahead")
		if left <= 0:
			return
		window.budget.open(&"fill.ahead")
		ladder.step_background(started + left)
		window.budget.close_spent()

var window: MapWindow
var resting_pool: RestingPool
var reach_preload: ReachPreload
var local_spaces: LocalSpaces
var _building: Dictionary[String, Piecework] = {}
var _ahead: Array[Piecework] = []
var _rest: Array[Piecework] = []
var _props: Array[int] = []
var _ready_props: Dictionary[int, Array] = {}
var props_replaced: int = 0
var _props_step: Dictionary[int, int] = {}
var pieces_run: int = 0
var pieces_over: int = 0
var cancelled: int = 0
var spaces_built: int = 0

func _init(owner_window: MapWindow) -> void:
	window = owner_window

func unlink() -> void:
	resting_pool = null
	reach_preload = null
	local_spaces = null

func rung_of(id: String) -> int:
	var view: MapRoomView = window.views.get(id)
	if view != null and is_instance_valid(view):
		return view.rung
	return RoomRung.FAR if window.horizon.draws(id) else RoomRung.NONE

func building(id: String) -> bool:
	return _building.has(id)

func idle() -> bool:
	return _building.is_empty() and _ahead.is_empty() and _rest.is_empty() and _props.is_empty() and _ready_props.is_empty()

func window_whole() -> bool:
	if not _building.is_empty():
		return false
	for key: int in _props + _ready_props.keys():
		var view: MapRoomView = instance_from_id(key) as MapRoomView
		if view != null and window.views.get(view.id) == view:
			return false
	return true

func ahead_ids() -> Array[String]:
	var ids: Array[String] = []
	for job: Piecework in _ahead + _rest:
		ids.append(job.id)
	return ids

func queued(id: String) -> bool:
	if _building.has(id):
		return true
	for job: Piecework in _ahead + _rest:
		if job.id == id:
			return true
	return false

func rest_waiting() -> bool:
	return not _rest.is_empty()

func nearer(id: String) -> void:
	for job: Piecework in _rest:
		if job.id != id:
			continue
		_rest.erase(job)
		job.rest = false
		_ahead.append(job)
		if job.view != null:
			job.view.rest = false
			window.plans.promote(job.view)
			local_spaces.note_spaces_ahead(id, job.frame, window.key_storey(id))
		return
	var view: MapRoomView = window.views.get(id)
	if view == null:
		view = resting_pool.kept_view(id)
	if view != null and view.rest:
		view.rest = false
		window.plans.promote(view)
		local_spaces.note_spaces_ahead(id, window.catalogue.layout.frame_of(id), window.key_storey(id))

func passing() -> int:
	return _ahead.filter(func(job: Piecework) -> bool: return job.into).size()

func props_begun(view: MapRoomView) -> bool:
	return _props_step.get(view.get_instance_id(), 0) > 0

func shells_waiting() -> int:
	return _building.size() + _ahead.size() + _rest.size()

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

func _next_replacement(visible_only: bool, rest: bool = false) -> MapRoomView:
	var nearest: MapRoomView = null
	var distance: float = INF
	for key: int in _ready_props.keys():
		var view := instance_from_id(key) as MapRoomView
		if view == null or not view.is_inside_tree() or view.is_queued_for_deletion() or view.rung == RoomRung.NONE:
			_ready_props.erase(key)
			continue
		if view.rest != rest or visible_only and window.views.get(view.id) != view:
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
	FrameBudget.end(&"room.replace")
	_note_piece(nearest.id, RoomRung.PROPS, started)
	return true

func _t_step(until: int) -> Array[String]:
	var woken: Array[String] = []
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
		if not one_piece(false, true):
			break
	return woken

func _t_step_background(until: int) -> void:
	var rest_until: int = until
	if reach_preload.rest_paced():
		var cap: int = Time.get_ticks_usec() + FrameBudget.STANDING_REST_USEC
		rest_until = cap if until < 0 else mini(until, cap)
	while until < 0 or Time.get_ticks_usec() < until:
		if not _lay(until) and not one_piece(true, false) and not window.queue_ahead() and not rest_piece(rest_until):
			return

func _t_rest_piece(until: int) -> bool:
	if until >= 0 and Time.get_ticks_usec() >= until or not window.pending.is_empty() or window.horizon.building:
		return false
	if window.plans.rest_ready():
		FrameBudget.begin(&"fill.plans")
		window.plans.finish_rest(until)
		FrameBudget.end(&"fill.plans")
		return true
	if _build_rest(false):
		return true
	if local_spaces.spaces_waiting.is_empty() and local_spaces.build_space_ahead(false, true):
		return true
	return window.queue_rest()

func _next_rest() -> Piecework:
	while not _rest.is_empty():
		var job: Piecework = _rest[0]
		if job.made or job.view != null or reach_preload.wants_ahead(job.id):
			return job
		_rest.pop_front()
		cancelled += 1
	return null

func _build_rest(at_once: bool) -> bool:
	var job: Piecework = _next_rest()
	var props: MapRoomView = _props_view(false, true)
	var ready: MapRoomView = _next_replacement(false, true)
	if ready != null and (at_once or (job == null or _ring(ready) <= _job_ring(job)) and (props == null or _ring(ready) <= _ring(props))):
		return _replace_prop(ready)
	if job != null and (props == null or _job_ring(job) <= _ring(props)):
		return _build_job(job)
	if props == null:
		return false
	_props_of(props)
	return true

func _lay(until: int) -> bool:
	if window.plans.ready.is_empty():
		return false
	FrameBudget.begin(&"fill.plans")
	window.plans.finish_ready(until)
	FrameBudget.end(&"fill.plans")
	return true

func settle() -> Array[String]:
	var woken: Array[String] = []
	for round: int in range(MapWindow.SETTLE_ROUNDS * 4):
		while _build_piece(true):
			pass
		window.plans.finish_all()
		woken.append_array(resting_pool.wake_some(-1, true))
		while _replace_prop(_next_replacement(false)) or _props_piece(false):
			pass
		while _build_rest(true):
			pass
		if window.pending.is_empty() and _building.is_empty() and _ahead.is_empty() and _rest.is_empty() and window.plans.pending() == 0:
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
	for stage: StringName in PROP_STAGES:
		window.props_piece(job.view, stage)
	job.view.rung = RoomRung.PROPS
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

func build_ahead(id: String, frame: StringName, place: Callable, rest: bool = false) -> void:
	var job := Piecework.new()
	job.id = id
	job.frame = frame
	job.place = place
	job.ahead = true
	job.rest = rest
	if rest:
		_rest.append(job)
	else:
		_ahead.append(job)

func add_props(view: MapRoomView) -> void:
	_props.append(view.get_instance_id())
	_props_step[view.get_instance_id()] = 0

func _t_follow_wanted(wanted: Dictionary[String, bool]) -> void:
	for id: String in _building.keys():
		if not wanted.has(id):
			cancel(_building[id])
			_building.erase(id)
	for id: String in wanted:
		nearer(id)
	for job: Piecework in _ahead.duplicate():
		if wanted.has(job.id) and job.frame == window.active_frame:
			_ahead.erase(job)
			if job.view == null or _building.has(job.id):
				cancel(job)
				continue
			job.ahead = false
			job.into = false
			job.place = window.rest_made
			window.plans.raise(job.view, false)
			reach_preload.ahead_count -= 1
			_building[job.id] = job
	_body_first()

func _body_first() -> void:
	var view: MapRoomView = resting_pool.resting.get(window.current)
	var job: Piecework = _building.get(window.current)
	if job != null:
		job.first = true
		view = job.view
	if view != null:
		window.plans.raise(view, true)

func forget_into() -> void:
	for job: Piecework in _ahead:
		job.into = false

func lead(id: String) -> void:
	if window.pending.has(id) and window.pending[0] != id:
		window.pending.erase(id)
		window.pending.push_front(id)

func cancel(job: Piecework) -> void:
	if job.view != null and is_instance_valid(job.view):
		window.plans.cancel(job.view)
		window.retire(job.view)
	cancelled += 1

func drop_all() -> void:
	for job: Piecework in _building.values():
		cancel(job)
	for job: Piecework in _ahead + _rest:
		cancel(job)
	_building.clear()
	_ahead.clear()
	_rest.clear()

func _into_job() -> Piecework:
	if window.stepped_now():
		return null
	for job: Piecework in _ahead.duplicate():
		if not job.into:
			continue
		if job.view != null or reach_preload.wants_ahead(job.id):
			return job
		_ahead.erase(job)
		cancelled += 1
	var id: String = reach_preload.next_into()
	while not id.is_empty():
		nearer(id)
		for job: Piecework in _ahead:
			if job.id == id:
				job.into = true
				if job.view != null:
					window.plans.raise(job.view, false)
				return job
		if reach_preload.build_ahead(id):
			_ahead[-1].into = true
			return _ahead[-1]
		id = reach_preload.next_into()
	return null

func _next_job(ahead: bool) -> Piecework:
	lead(window.current)
	if body_whole():
		var into: Piecework = _into_job()
		if into != null:
			return into
	while not window.pending.is_empty():
		var id: String = window.pending[0]
		if _building.has(id):
			return _building[id]
		if not window.wants_build(id):
			window.pending.pop_front()
			continue
		var job := Piecework.new()
		job.id = id
		job.frame = window.active_frame
		job.first = id == window.current
		job.place = window.rest_made
		_building[id] = job
		return job
	while ahead and not _ahead.is_empty():
		var job: Piecework = _ahead[0]
		if job.made or reach_preload.wants_ahead(job.id) or job.view != null:
			return job
		_ahead.pop_front()
		cancelled += 1
	return null

func one_piece(ahead: bool, window_only: bool) -> bool:
	if not window.stepped_now() and body_whole():
		var space: StringName = local_spaces.next_space()
		if not space.is_empty():
			var started: int = Time.get_ticks_usec()
			local_spaces.build_next(space)
			spaces_built += 1
			_note_piece(str(space), RoomRung.SHELL, started)
			return true
	var job: Piecework = _next_job(ahead)
	var props: MapRoomView = _props_view(window_only)
	if not _ready_props.is_empty():
		var ready: MapRoomView = _next_replacement(window_only)
		if ready != null and (job == null or _ring(ready) <= _job_ring(job)) and (props == null or _ring(ready) <= _ring(props)):
			return _replace_prop(ready)
	if job != null and (props == null or _job_ring(job) <= _ring(props)):
		return _build_job(job)
	if props == null:
		return false
	_props_of(props)
	return true

func body_whole() -> bool:
	if _building.has(window.current) or window.pending.has(window.current) or resting_pool.waking.has(window.current):
		return false
	var body: MapRoomView = window.views.get(window.current)
	return body == null or body.rung >= RoomRung.PROPS

func _job_ring(job: Piecework) -> float:
	var layout: MapLayout = window.catalogue.layout
	var apart: Vector2 = (layout.centre_of(job.id) - layout.centre_of(window.current)).abs()
	var ring: float = 0.0 if job.id == window.current else maxf(apart.x, apart.y)
	return 1.0 if job.into else ring + (AHEAD_ORDER if job.ahead else 0.0)

func _ring(view: MapRoomView) -> float:
	var layout: MapLayout = window.catalogue.layout
	var apart: Vector2 = (layout.centre_of(view.id) - layout.centre_of(window.current)).abs()
	var ring: float = 0.0 if view.id == window.current else maxf(apart.x, apart.y)
	return ring + (0.0 if view.id == window.current or window.views.get(view.id) == view else AHEAD_ORDER)

func _build_piece(ahead: bool) -> bool:
	var job: Piecework = _next_job(ahead)
	if job == null:
		return false
	return _build_job(job)

func _build_job(job: Piecework) -> bool:
	var started: int = Time.get_ticks_usec()
	var plans: RoomPlans = window.plans
	if job.view != null and not is_instance_valid(job.view):
		_drop(job)
		return true
	if job.view == null:
		_make(job, true)
	else:
		plans.enter(job.view)
		var more: bool = job.view.build_next_piece()
		if not more:
			job.view.soil_near = null
			_made(job)
		else:
			plans.leave()
	_note_piece(job.id, RoomRung.SHELL, started)
	return true

func _make(job: Piecework, collect: bool) -> void:
	var view: MapRoomView = window.make_view(job.id, job.frame)
	job.view = view
	view.rest = job.rest
	if collect:
		view.soil_near = resting_pool.soil_shared()
		window.plans.begin(view, not job.ahead or job.into, job.first, job.rest)
		window.plans.enter(view)
	view.begin_build(window.catalogue, window.overlay, job.id, window.buildings)
	if collect:
		window.plans.leave()

func _t__made(job: Piecework) -> void:
	job.made = true
	var view: MapRoomView = job.view
	if not window.plans.end(view, window.finish_shell.bind(view)):
		window.finish_shell(view)
	if job.ahead:
		_ahead.erase(job)
		_rest.erase(job)
	else:
		_building.erase(job.id)
		window.pending.erase(job.id)
	job.place.call(view)

func _drop(job: Piecework) -> void:
	cancelled += 1
	if job.ahead:
		_ahead.erase(job)
		_rest.erase(job)
	else:
		_building.erase(job.id)
		window.pending.erase(job.id)

func _props_piece(window_only: bool) -> bool:
	var view: MapRoomView = _props_view(window_only)
	if view == null:
		return false
	_props_of(view)
	return true

func _props_view(window_only: bool, rest: bool = false) -> MapRoomView:
	var best: MapRoomView = null
	var best_ring: float = INF
	for key: int in _props.duplicate():
		var view: MapRoomView = instance_from_id(key) as MapRoomView
		if view == null or view.rung != RoomRung.SHELL or not view.is_inside_tree():
			_props.erase(key)
			_props_step.erase(key)
			continue
		if view.rest != rest:
			continue
		var ring: float = _ring(view)
		if ring < best_ring:
			best_ring = ring
			best = view
	if best != null and window_only and window.views.get(best.id) != best:
		return null
	return best

func _props_of(view: MapRoomView) -> void:
	var key: int = view.get_instance_id()
	var started: int = Time.get_ticks_usec()
	var piece: int = _props_step[key]
	window.props_piece(view, PROP_STAGES[piece])
	_note_piece(view.id, RoomRung.PROPS, started)
	if piece + 1 >= PROP_STAGES.size():
		view.rung = RoomRung.PROPS
		_props.erase(key)
		_props_step.erase(key)
	else:
		_props_step[key] = piece + 1

func _note_piece(id: String, rung: int, started: int) -> void:
	pieces_run += 1
	var spent: int = Time.get_ticks_usec() - started
	if spent > PIECE_WARN_USEC:
		pieces_over += 1
		FrameBudget.warn_piece(id, rung, spent)

func step(until: int) -> Array[String]:
	var began: int = Time.get_ticks_usec()
	var result: Array[String] = _t_step(until)
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["step"] = int(spent.get("step", 0)) + Time.get_ticks_usec() - began
	spent["step#"] = int(spent.get("step#", 0)) + 1
	Engine.set_meta("spent", spent)
	return result

func step_background(until: int) -> void:
	var began: int = Time.get_ticks_usec()
	_t_step_background(until)
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["step_background"] = int(spent.get("step_background", 0)) + Time.get_ticks_usec() - began
	spent["step_background#"] = int(spent.get("step_background#", 0)) + 1
	Engine.set_meta("spent", spent)

func rest_piece(until: int) -> bool:
	var began: int = Time.get_ticks_usec()
	var result: bool = _t_rest_piece(until)
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["rest_piece"] = int(spent.get("rest_piece", 0)) + Time.get_ticks_usec() - began
	spent["rest_piece#"] = int(spent.get("rest_piece#", 0)) + 1
	Engine.set_meta("spent", spent)
	return result

func follow_wanted(wanted: Dictionary[String, bool]) -> void:
	var began: int = Time.get_ticks_usec()
	_t_follow_wanted(wanted)
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["follow_wanted"] = int(spent.get("follow_wanted", 0)) + Time.get_ticks_usec() - began
	spent["follow_wanted#"] = int(spent.get("follow_wanted#", 0)) + 1
	Engine.set_meta("spent", spent)

func _made(job: Piecework) -> void:
	_t__made(job)
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["_made"] = int(spent.get("_made", 0))
	spent["_made#"] = int(spent.get("_made#", 0)) + 1
	Engine.set_meta("spent", spent)
