class_name ReachPreload
extends RefCounted

var window: MapWindow

var resting_pool: RestingPool
var local_spaces: LocalSpaces

func _init(owner_window: MapWindow) -> void:
	window = owner_window

func unlink() -> void:
	resting_pool = null
	local_spaces = null

const REACH_ENV: String = "INDEMMA_REACH"
var reach_enabled: bool = OS.get_environment(REACH_ENV) != "off"
var reach_waits: bool = false
var reach := Reach.new()
var reach_seconds_least: float = 3.0
var reach_seconds_most: float = 10.0
const REACH_SHARE: float = 0.5
const CRITICAL_STEPS: int = 4
const CROSS_STEPS: int = 12
const LEAD_SECONDS: float = CRITICAL_STEPS / Reach.STEPS_PER_SECOND
const ENTRY_VIEWS: int = 3
const LINE_WIDTH: int = 1
const WALK_MSEC: int = 600
const CAMERA_STILL_MSEC: int = 300
const AHEAD_ENTRIES_MOST: int = 8
const AHEAD_ENTRIES_SPARE: int = 2
const REACH_FLOOR_ROOMS: int = 200
const REACH: StringName = &"reach"
var ahead: Array[String] = []
var _ahead_at: int = 0
var ahead_count: int = 0
var rest: Array[String] = []
var _rest_at: int = 0
var _rest_keys: Dictionary[String, bool] = {}
var _reach_keys: Dictionary[String, bool] = {}
var _entry_rooms: Dictionary[String, String] = {}
var near: Dictionary[String, bool] = {}
var _reads: Array[String] = []
var _shown_from: Dictionary[String, Array] = {}
var _shown_for: Array = []
var _to_look: Array[String] = []
var _gates: Array[String] = []
var _planned_from: String = ""
var _planned_lead: int = 0
var _into: Array[String] = []
var _pace: float = 0.0
var _line: Array[String] = []
var _surround_ahead: Array[Array] = []
const SURROUND_AHEAD_MOST: int = 3
const SURROUND_AHEAD: StringName = &"surround.ahead"
var _plan_stale: bool = false
var _reach_stale: bool = false
var wanted: Dictionary[String, bool] = {}
var _stepped_msec: int = -100000
var _steps_since_search: int = 0
var _last_way := Vector2.ZERO
var _camera_moved_msec: int = 0
var _reach_low: bool = false
var _reach_clear_reads: int = 0
var _ahead_passed: bool = false
var shown_ahead: bool = false

func reach_on() -> bool:
	return reach_enabled and not reach_waits and window.catalogue != null and not _reach_low and window.catalogue.rooms.has(window.current) \
		and (window.body_pin.is_empty() or window.body_pin == window.current)

func _t_follow_reach(until: int) -> void:
	if not reach_enabled or _reach_low or window.catalogue == null:
		if not ahead.is_empty() or not reach.rooms.is_empty():
			drop_plan()
			reach.clear()
			resting_pool.trim_resting()
			window.reserve_rooms()
		return
	if not reach_on():
		return
	if not reach.searching and (reach.from != window.current or _reach_stale):
		_reach_stale = false
		_steps_since_search = 0
		var steps_most: int = int(reach_seconds_most * Reach.STEPS_PER_SECOND)
		var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
		var shown: int = policy.map_revision if policy.enabled else -1
		reach.begin(window.catalogue, window.current, steps_most, int(reach_seconds_least * Reach.STEPS_PER_SECOND), reach_allowance(), wanted, shown)
	if reach.searching and reach.advance(until):
		_plan_stale = true
	if _plan_stale or _planned_from != window.current or _planned_lead != lead_steps() or _shown_for != shown_stamp():
		plan_ahead()
	look_ahead(until)

func reach_allowance() -> int:
	if not reach_enabled or _reach_low:
		return 0
	var fixed: int = maxi(window.views.size(), window.desired.size())
	for entry: FrameCache.Entry in window.cache.entries.values():
		if window.cache.is_pinned(entry) and not entry.speculative:
			fixed += entry.rooms
	return maxi(0, int((window.cache.low_rooms() - fixed) * REACH_SHARE))

func on_cache_released(frame: StringName, storey: int) -> void:
	if _plan_stale:
		return
	_plan_stale = _ahead_passed or window.catalogue == null or _shown_for != shown_stamp() or near_in(frame, storey)
	_ahead_passed = false

func near_in(frame: StringName, storey: int) -> bool:
	var layout: MapLayout = window.catalogue.layout
	for id: String in near.keys() + rest:
		if layout.frame_of(id) == frame and window.key_storey(id) == storey:
			return true
	return false

func replan_ahead() -> void:
	_plan_stale = true

func restart() -> void:
	reach.clear()
	drop_plan()
	_shown_for = []
	_line.clear()

func drop_plan() -> void:
	ahead.clear()
	near.clear()
	_to_look.clear()
	_into.clear()
	_reads.clear()
	_ahead_at = 0
	rest.clear()
	_rest_keys.clear()
	_rest_at = 0

func walking(now_msec: int) -> bool:
	return now_msec - _stepped_msec < WALK_MSEC

func standing_still(now_msec: int) -> bool:
	return now_msec - _stepped_msec >= WALK_MSEC and now_msec - _camera_moved_msec >= CAMERA_STILL_MSEC

func camera_moved() -> void:
	_camera_moved_msec = Time.get_ticks_msec()

func note_step(from: String, to: String, now_msec: int) -> void:
	var catalogue: MapCatalogue = window.catalogue
	var layout: MapLayout = catalogue.layout
	_pace = 1000.0 / maxi(now_msec - _stepped_msec, 1) if walking(now_msec) else 0.0
	_stepped_msec = now_msec
	_steps_since_search += 1
	_last_way = Vector2.ZERO
	if catalogue.rooms.has(from) and layout.frame_of(from) == layout.frame_of(to):
		_last_way = layout.centre_of(to) - layout.centre_of(from)
	if not _line.is_empty():
		var at: int = _line.find(to)
		if at >= 0:
			_line = _line.slice(at + 1)
		else:
			var leads: bool = false
			for direction: String in Reach.DIRECTIONS:
				leads = leads or _line[0] in ExitRule.of_room(catalogue.rooms, to, direction)
			if not leads:
				_line = _line.slice(0, 0)
				_plan_stale = true

func ahead_waiting() -> bool:
	return _ahead_at < ahead.size() or not _to_look.is_empty()

func rest_paced() -> bool:
	return _line.is_empty() and not walking(Time.get_ticks_msec())

func rest_waiting() -> bool:
	return _rest_at < rest.size() or window.ladder.rest_waiting()

func model_route(count: int) -> Array[String]:
	var result: Array[String] = []
	if not reach_on() or count <= 0:
		return result
	for id: String in _line:
		if window.catalogue.rooms.has(id) and window.catalogue.drawn(id) and not id in result:
			result.append(id)
			if result.size() >= count:
				return result
	if reach.from != window.current or reach.searching or _reach_stale or _plan_stale:
		return result
	if result.is_empty() and _last_way.length_squared() > 0.0:
		var layout: MapLayout = window.catalogue.layout
		var centre: Vector2 = layout.centre_of(window.current)
		var best: float = 0.0
		var next: String = ""
		for id: String in reach.next_of(window.current):
			if layout.frame_of(id) != window.active_frame:
				continue
			var alignment: float = _last_way.dot((layout.centre_of(id) - centre).normalized())
			if alignment > best:
				best = alignment
				next = id
		if not next.is_empty():
			result.append(next)
	for id: String in upcoming(count) + _reads:
		if result.size() >= count:
			break
		if not id in result:
			result.append(id)
	return result

func upcoming(count: int) -> Array[String]:
	return ahead.slice(_ahead_at, _ahead_at + count)

func after_retiring() -> void:
	_plan_stale = _plan_stale or _ahead_passed
	_ahead_passed = false

func surround_waiting() -> bool:
	return not _surround_ahead.is_empty()

func next_surround() -> Array:
	return _surround_ahead.pop_front()

func note_memory(facts: Dictionary, done: Dictionary) -> void:
	if bool(done["low"]):
		_reach_low = true
		_reach_clear_reads = 0
	elif _reach_low:
		var clear: bool = int(facts.get("available", -1)) > MemoryBudget.low_water(int(facts.get("physical", -1))) * 3 / 2
		_reach_clear_reads = _reach_clear_reads + 1 if clear else 0
		_reach_low = _reach_clear_reads < 2
	_reach_stale = _reach_stale or int(facts["rooms"]) != int(done["rooms"])

func memory_short() -> bool:
	return _reach_low

func entry_room(id: String) -> bool:
	return _entry_rooms.has(id)

func hint_moves(line: Array[String]) -> void:
	if line == _line:
		return
	_line = line.duplicate()
	_plan_stale = true

func shown_stamp() -> Array:
	return [window.catalogue.get_instance_id(), window.catalogue.layout.version, window.radius, window.limit, window.regime, DrawReach.whole_storey()]

func near_steps() -> Array[String]:
	return reach.beside(window.catalogue, [window.current], CRITICAL_STEPS)

func lead_steps() -> int:
	if not walking(Time.get_ticks_msec()):
		return CRITICAL_STEPS
	return clampi(ceili(_pace * LEAD_SECONDS), CRITICAL_STEPS, CROSS_STEPS)

func steps_into() -> Array[String]:
	if not _line.is_empty():
		return _line.slice(0, lead_steps())
	var found: Array[String] = []
	if reach_on():
		found = reach.beside(window.catalogue, [window.current], 1)
		found.erase(window.current)
	return found

func into_first() -> void:
	var first: Array[String] = []
	for id: String in steps_into():
		if id in window.pending and not id in first:
			first.append(id)
	for id: String in first:
		window.pending.erase(id)
	first.append_array(window.pending)
	window.pending = first

func next_into() -> String:
	if resting_pool.full() and not near_known():
		return ""
	while not _into.is_empty():
		if _into[0] in window.pending and not window.views.has(_into[0]):
			window.ladder.lead(_into[0])
			return ""
		var id: String = _into.pop_front()
		if wants_ahead(id):
			return id
	return ""

func along_way(id: String) -> bool:
	var layout: MapLayout = window.catalogue.layout
	if _last_way.length_squared() <= 0.0 or layout.frame_of(id) != window.active_frame:
		return false
	var way: Vector2 = _last_way.normalized()
	var apart: Vector2 = layout.centre_of(id) - layout.centre_of(window.current)
	var along: float = apart.dot(way)
	return along > 0.0 and absf(apart.cross(way)) <= along

func viewpoints() -> Array[String]:
	var found: Array[String] = _line.filter(func(id: String) -> bool: return window.catalogue.drawn(id))
	var aside: Array[String] = []
	var near_by: Array[String] = near_steps()
	for id: String in reach.beside(window.catalogue, [window.current], _planned_lead):
		if along_way(id):
			found.append(id)
		elif id in near_by:
			aside.append(id)
	found.append_array(aside)
	return found

func entry_gates() -> Array[String]:
	var layout: MapLayout = window.catalogue.layout
	var gates: Array[String] = []
	var most: int = ENTRY_VIEWS + (1 if not _line.is_empty() else 0)
	var entered: Dictionary[String, bool] = {FrameCache.key(window.active_frame, window.drawn_storey): true}
	var steps: Array[String] = _line.duplicate()
	for id: String in reach.rooms:
		if reach.depth[id] > CROSS_STEPS:
			break
		steps.append(id)
	for id: String in steps:
		if gates.size() >= most:
			break
		var key: String = FrameCache.key(layout.frame_of(id), window.key_storey(id))
		if not entered.has(key):
			entered[key] = true
			gates.append(id)
	return gates

func plan_surrounds() -> void:
	var layout: MapLayout = window.catalogue.layout
	_reach_keys.clear()
	_surround_ahead.clear()
	var seen: Dictionary[String, bool] = {}
	for id: String in reach.rooms:
		if reach.depth[id] > CROSS_STEPS:
			break
		var frame: StringName = layout.frame_of(id)
		var storey: int = window.surround_storey(id)
		var key: String = "%s@%d" % [frame, storey]
		if not seen.has(key) and frame != MapLayout.WORLD and _surround_ahead.size() < SURROUND_AHEAD_MOST \
				and not (frame == window.active_frame and storey == window.surround_level):
			_surround_ahead.append([frame, storey])
		seen[key] = true
		_reach_keys[FrameCache.key(frame, window.key_storey(id))] = true

func _t_plan_ahead() -> void:
	_plan_stale = false
	_planned_from = window.current
	_planned_lead = lead_steps()
	drop_plan()
	var stamp: Array = shown_stamp()
	if _shown_for != stamp:
		_shown_from.clear()
		_shown_for = stamp
	_gates.clear()
	if reach.from == window.current:
		plan_surrounds()
		_gates = entry_gates()
		_entry_rooms.clear()
	want_near(_line)
	want_near(near_steps())
	_into = steps_into()
	window.ladder.forget_into()
	if not _line.is_empty():
		want_near(reach.beside(window.catalogue, _line, LINE_WIDTH))
	_to_look.append_array(_gates.filter(func(id: String) -> bool: return id in _line))
	_to_look.append_array(viewpoints())
	_to_look.append_array(_gates)

func _t_look_ahead(until: int) -> void:
	if _to_look.is_empty():
		return
	var looked: int = 0
	for id: String in _to_look:
		var known: bool = _shown_from.has(id)
		if not known:
			_shown_from[id] = window.shown_from(id)
		want_near(_shown_from[id])
		if id in _gates:
			for room: String in _shown_from[id]:
				_entry_rooms[room] = id
		looked += 1
		if not known and until >= 0 and Time.get_ticks_usec() >= until:
			break
	_to_look = _to_look.slice(looked)
	if _to_look.is_empty():
		plan_reads()

func _t_plan_reads() -> void:
	var used: Array[String] = viewpoints() + _gates
	for id: String in _shown_from.keys():
		if not id in used:
			_shown_from.erase(id)
	for id: String in reach.rooms:
		if _reads.size() >= KitWarmer.LOOK_AHEAD:
			break
		if not near.has(id) and not stands(id):
			_reads.append(id)
	plan_rest()
	resting_pool.trim_resting()
	resting_pool.sort_spare()
	window.reserve_rooms()

func _t_plan_rest() -> void:
	var layout: MapLayout = window.catalogue.layout
	rest.clear()
	_rest_keys.clear()
	_rest_at = 0
	for id: String in reach.rooms:
		if near.has(id) or wanted.has(id) or not window.catalogue.drawn(id):
			continue
		var here: bool = layout.frame_of(id) == window.active_frame and window.key_storey(id) == window.drawn_storey
		if here or reach.depth[id] <= CROSS_STEPS or _entry_rooms.has(id):
			rest.append(id)
			_rest_keys[id] = true

func near_known() -> bool:
	return _to_look.is_empty()

func want_near(rooms: Array) -> void:
	for id: String in rooms:
		if near.has(id):
			continue
		near[id] = true
		window.ladder.nearer(id)
		if wants_ahead(id):
			ahead.append(id)

func stands(id: String) -> bool:
	return window.views.has(id) or resting_pool.resting.has(id) or window.cache.entry_of(id) != null

func wants_ahead(id: String) -> bool:
	return (near.has(id) or _rest_keys.has(id)) and window.catalogue.drawn(id) and not wanted.has(id) and not stands(id)

func _t_build_next_ahead() -> bool:
	if resting_pool.full() and not near_known():
		return false
	while _ahead_at < ahead.size():
		var id: String = ahead[_ahead_at]
		_ahead_at += 1
		if build_ahead(id):
			return true
	return false

func _t_build_next_rest() -> bool:
	if not near_known() or _ahead_at < ahead.size():
		return false
	while _rest_at < rest.size():
		var id: String = rest[_rest_at]
		_rest_at += 1
		if build_ahead(id):
			return true
	return false

func _t_build_ahead(id: String) -> bool:
	if not wants_ahead(id) or window.ladder.queued(id):
		return false
	var layout: MapLayout = window.catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var storey: int = window.key_storey(id)
	var resting: bool = not near.has(id)
	if frame == window.active_frame and storey == window.drawn_storey:
		if resting_pool.full() and not resting_pool.retire_lingering(resting):
			_ahead_passed = true
			return false
		window.ladder.build_ahead(id, frame, rest_ahead, resting)
		ahead_count += 1
		window.cache.reserved_rooms += 1
		local_spaces.note_spaces_ahead(id, frame, storey, resting)
		return true
	if window.cache.rooms_held + window.rooms_held_here() >= window.cache.low_rooms():
		_ahead_passed = true
		return false
	var entry: FrameCache.Entry = window.cache.peek(frame, storey)
	if entry == null:
		var made: int = 0
		var oldest: FrameCache.Entry = null
		for other: FrameCache.Entry in window.cache.entries.values():
			if not other.speculative:
				continue
			made += 1
			if not _reach_keys.has(FrameCache.key(other.frame, other.storey)) and not window.cache.is_pinned(other) \
					and (oldest == null or other.used < oldest.used):
				oldest = other
		if made >= AHEAD_ENTRIES_MOST or window.cache.entries.size() + AHEAD_ENTRIES_SPARE >= window.cache.entries_most:
			if oldest == null:
				return false
			window.cache.evict(oldest)
		var made_for := FrameState.new(frame)
		made_for.ahead = true
		entry = window.cache.put(frame, storey, made_for, window.stamp())
		entry.speculative = true
		if window.cache.peek(frame, storey) != entry:
			return false
	window.ladder.build_ahead(id, frame, cache_ahead.bind(entry), resting)
	ahead_count += 1
	local_spaces.note_spaces_ahead(id, frame, storey, resting)
	return true

func rest_ahead(view: MapRoomView) -> void:
	if resting_pool.resting.has(view.id) or window.views.has(view.id) \
			or window.catalogue.layout.frame_of(view.id) != window.active_frame or window.key_storey(view.id) != window.drawn_storey:
		window.retire(view)
		return
	resting_pool.resting[view.id] = view

func cache_ahead(view: MapRoomView, entry: FrameCache.Entry) -> void:
	if window.cache.peek(entry.frame, entry.storey) != entry or not window.cache.add_room(entry, view.id, view):
		window.retire(view)

func replan_reach() -> void:
	_reach_stale = true

func reach_settled() -> bool:
	if not reach_on():
		return true
	return not reach.searching and reach.from == window.current and not _reach_stale and not _plan_stale and not ahead_waiting() \
		and not rest_waiting() and window.plans.pending() == 0 and not local_spaces.ahead_waiting() and not local_spaces.ahead_waiting(true) \
		and _surround_ahead.is_empty() and not window.surround.preparing()

func settle_reach_now() -> void:
	window.settle_now()
	if not reach_on():
		return
	_reach_stale = true
	follow_reach(-1)
	while build_next_ahead():
		pass
	while build_next_rest():
		pass
	window.plans.finish_all()
	while local_spaces.build_space_ahead(true) or local_spaces.build_space_ahead(true, true):
		pass
	while window.surround.preparing() or not _surround_ahead.is_empty():
		if not window.surround.preparing():
			var next: Array = _surround_ahead.pop_front()
			window.surround.prepare(window.catalogue, window.overlay, window, next[0], int(next[1]))
		window.surround.prepare_some(-1)
	window.reserve_rooms()

func reach_facts() -> Dictionary:
	var built: int = 0
	for id: String in reach.rooms:
		built += int(stands(id))
	return {"seconds": reach.seconds(), "steps": reach.steps, "rooms": reach.rooms.size(), "built": built,
		"waiting": ahead.size() - _ahead_at + rest.size() - _rest_at, "allowance": reach_allowance(), "resting": resting_pool.resting.size(), "low": _reach_low}

func order_along() -> void:
	var layout: MapLayout = window.catalogue.layout
	var body: Vector2 = layout.centre_of(window.current)
	var points: PackedVector2Array = [body]
	if not _line.is_empty():
		for index: int in range(0, mini(_line.size(), window.radius), 2):
			if layout.frame_of(_line[index]) == window.active_frame:
				points.append(layout.centre_of(_line[index]))
	elif _last_way.length_squared() > 0.0:
		var way: Vector2 = _last_way.normalized()
		for ahead_cells: int in range(2, window.radius + 1, 2):
			points.append(body + way * ahead_cells)
	if points.size() < 2:
		return
	var keys: Dictionary[String, float] = {}
	for id: String in window.pending:
		var at: Vector2 = layout.centre_of(id)
		var best: float = INF
		for index: int in range(points.size()):
			best = minf(best, at.distance_squared_to(points[index]) + index * index)
		keys[id] = best
	window.pending.sort_custom(func(a: String, b: String) -> bool: return keys[a] < keys[b])

func restore(state: FrameState) -> void:
	shown_ahead = state.ahead

func follow_reach(until: int) -> void:
	var began: int = Time.get_ticks_usec()
	_t_follow_reach(until)
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["follow_reach"] = int(spent.get("follow_reach", 0)) + Time.get_ticks_usec() - began
	spent["follow_reach#"] = int(spent.get("follow_reach#", 0)) + 1
	Engine.set_meta("spent", spent)

func plan_ahead() -> void:
	var began: int = Time.get_ticks_usec()
	_t_plan_ahead()
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["plan_ahead"] = int(spent.get("plan_ahead", 0)) + Time.get_ticks_usec() - began
	spent["plan_ahead#"] = int(spent.get("plan_ahead#", 0)) + 1
	Engine.set_meta("spent", spent)

func look_ahead(until: int) -> void:
	var began: int = Time.get_ticks_usec()
	_t_look_ahead(until)
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["look_ahead"] = int(spent.get("look_ahead", 0)) + Time.get_ticks_usec() - began
	spent["look_ahead#"] = int(spent.get("look_ahead#", 0)) + 1
	Engine.set_meta("spent", spent)

func plan_reads() -> void:
	var began: int = Time.get_ticks_usec()
	_t_plan_reads()
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["plan_reads"] = int(spent.get("plan_reads", 0)) + Time.get_ticks_usec() - began
	spent["plan_reads#"] = int(spent.get("plan_reads#", 0)) + 1
	Engine.set_meta("spent", spent)

func plan_rest() -> void:
	var began: int = Time.get_ticks_usec()
	_t_plan_rest()
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["plan_rest"] = int(spent.get("plan_rest", 0)) + Time.get_ticks_usec() - began
	spent["plan_rest#"] = int(spent.get("plan_rest#", 0)) + 1
	Engine.set_meta("spent", spent)

func build_next_ahead() -> bool:
	var began: int = Time.get_ticks_usec()
	var result: bool = _t_build_next_ahead()
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["build_next_ahead"] = int(spent.get("build_next_ahead", 0)) + Time.get_ticks_usec() - began
	spent["build_next_ahead#"] = int(spent.get("build_next_ahead#", 0)) + 1
	Engine.set_meta("spent", spent)
	return result

func build_next_rest() -> bool:
	var began: int = Time.get_ticks_usec()
	var result: bool = _t_build_next_rest()
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["build_next_rest"] = int(spent.get("build_next_rest", 0)) + Time.get_ticks_usec() - began
	spent["build_next_rest#"] = int(spent.get("build_next_rest#", 0)) + 1
	Engine.set_meta("spent", spent)
	return result

func build_ahead(id: String) -> bool:
	var result: bool = _t_build_ahead(id)
	if result:
		var made: Dictionary = Engine.get_meta("made", {})
		made[id] = true
		Engine.set_meta("made", made)
	return result
