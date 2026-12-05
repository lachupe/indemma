class_name ReachPreload
extends RefCounted
## The reach preload of a MapWindow (TODO P.13, docs/current/world-streaming.md, "The reach preload"), moved out of
## MapWindow (R3 of docs/tasks/optimize/PLAN.md): the search for the rooms the body can reach (Reach), the plan of the
## rooms to build out of sight (`ahead`), the line of moves typed ahead, and building them -- into the rooms at rest
## (RestingPool) or into the cache's entry for another frame or storey. It owns the reach's state: the search, the
## plan and its pointer, the step and camera clocks the pace of building ahead reads, and whether memory is short.
## The window owns what it draws and the frame's budget; its stream() and refresh() call in here.

## The window this belongs to: what it draws (`views`, `desired`, `pending`, `current`, the frame and storey), the
## cache, the budget, the plans and the other subsystems are the window's, reached through it.
var window: MapWindow

## The window's other subsystems this one works with, set once by MapWindow._init() (link_subsystems()) and let go of when
## the window is freed; the window is no longer the way to them (ARCH.14).
var resting_pool: RestingPool
var local_spaces: LocalSpaces

func _init(owner_window: MapWindow) -> void:
	window = owner_window

## Lets go of the links so the subsystems do not hold each other alive.
func unlink() -> void:
	resting_pool = null
	local_spaces = null

# --- The reach preload (TODO P.13, docs/current/world-streaming.md, "The reach preload") ------------------------------------------------------
# The user: "I would try to preload and stream as much as possible in advance. Imagine spamming on the road like 20e s
# 20e s 20e"; "You have to preload a radius of rooms where you can land within the next X seconds." The window keeps
# built every room the body can reach by exits within X seconds of spammed moves (Reach), beside the rooms it draws:
#   - a room of the frame and storey drawn is built hidden, at rest (`resting`), and woken as the window comes to it;
#   - a room of another frame or storey (behind a town's gate, up a stair), within CROSS_STEPS, is built hidden into
#     the cache's entry for that frame and storey, made for it where none is kept (FrameCache.add_room(), speculative);
#   - a step builds nothing: what it comes to stands already, and what does not is left to the frames after;
#   - X follows the memory (reach_allowance(): half of what the cache's low mark leaves beside the rooms drawn and
#     the frames pinned), between reach_seconds_least and reach_seconds_most; under MemoryBudget's low-water mark
#     nothing is built ahead;
#   - what is drawn comes before what is only within reach, and the moves typed ahead (hint_moves()) raise the rooms
#     along their line.
## The switch: off with INDEMMA_REACH=off in the environment (run.sh sets it for a test script, so that a test builds
## only what it asks for: a full reach is a thousand rooms and more), or by a test for its window.
const REACH_ENV: String = "INDEMMA_REACH"
var reach_enabled: bool = OS.get_environment(REACH_ENV) != "off"
## The reach waits: nothing is built ahead while the start's first view is held for the shader warm-up
## (StartupWatch.watch_startup()). The rooms' plans run on the worker threads, and the warm-up shows the view only
## once their compiles are through (WorkerClock.compiled()): with the reach filling meanwhile the view was held
## for as long as the whole reach took, 25 s and more.
var reach_waits: bool = false
var reach := Reach.new()
## The reach in seconds of spammed moves: never under the least while memory is not short, never over the most.
var reach_seconds_least: float = 3.0
var reach_seconds_most: float = 10.0
## The share of the memory left beside the rooms drawn and the frames pinned that rooms built ahead may take; the
## rest is the frames the body has been in (FrameCache).
const REACH_SHARE: float = 0.5
## The rooms the body can be in within a second: built whatever the frame's budget says, ahead of the rooms drawn.
const CRITICAL_STEPS: int = 4
## How far a room of another frame or storey than the one drawn is built ahead: the first seconds past a gate or a
## stair. The rest of the place is built by the window once the body is in it.
const CROSS_STEPS: int = 12
## For how many of the frames and storeys near by the rooms drawn on arriving there are built ahead too.
const ENTRY_VIEWS: int = 3
## How many steps beside the line of moves typed ahead are raised with it.
const LINE_WIDTH: int = 1
## What the search for the rooms within reach may take of a frame (Reach.advance()).
const REACH_SLICE_USEC: int = 700
## The body is walking while a step is this recent; the camera is still when it has not moved for this long.
const WALK_MSEC: int = 600
const CAMERA_STILL_MSEC: int = 300
## A room that does not fit the frame's budget and is not urgent is built at most this often.
const FORCED_GAP_MSEC: int = 100
## A room built ahead is urgent while it is fewer steps from the body than this (every frame), and waits for a frame
## it fits while it is further than SLACK_STEPS; between the two it is built every FORCED_GAP_MSEC.
const URGENT_STEPS: int = 6
const SLACK_STEPS: int = 12
## How many frames never drawn the reach may keep entries for, and how many entries it leaves free.
const AHEAD_ENTRIES_MOST: int = 8
const AHEAD_ENTRIES_SPARE: int = 2
## The rooms at rest the least reach may hold whatever the budget says: what twelve steps of road hold beside the
## rooms drawn (185 rooms within twelve steps of the East Road, 165 in Bree, most of them drawn).
const REACH_FLOOR_ROOMS: int = 200
const REACH: StringName = &"reach"
## The rooms to build out of sight, in the order they are built (plan_ahead()), from `_ahead_at` on; the first
## `_ahead_critical` of them are built whatever the budget says.
var ahead: Array[String] = []
var _ahead_at: int = 0
var _ahead_critical: int = 0
## How many rooms were built out of sight (build_ahead()); created_count counts those built to be drawn.
var ahead_count: int = 0
## The frames and storeys (FrameCache.key()) with a room within CROSS_STEPS of the body, by the last search: an
## entry made for rooms built ahead that is not among them may give way to one that is (build_ahead()).
var _reach_keys: Dictionary[String, bool] = {}
## The rooms the window would draw arriving in a frame or storey near by (plan_ahead()), by id, each with the room
## arrived in: built ahead though they are further than CROSS_STEPS.
var _entry_rooms: Dictionary[String, String] = {}
var _entry_views: Dictionary[String, Array] = {}
## The rooms of the moves typed ahead, the next first (hint_moves()).
var _line: Array[String] = []
## The instances' storeys near the body whose surround is to be gathered ahead (InstanceSurround.prepare()), each
## [frame, storey], nearest first (plan_ahead()): the first step into one then takes its surround up as it takes one
## it has stood in, where it gathered every room of the storey in the step's frame (19-31 ms, 37 for Moria's biggest).
var _surround_ahead: Array[Array] = []
const SURROUND_AHEAD_MOST: int = 3
## What a frame gives the gather: it is a loop over the storey's rooms, cut where the slice ends.
const SURROUND_SLICE_USEC: int = 1500
const SURROUND_AHEAD: StringName = &"surround.ahead"
## Whether the plan is to be made again (the line changed, the budget), and the search run again.
var _plan_stale: bool = false
var _reach_stale: bool = false
## The rooms the window draws or will, by id (refresh()): not the reach's to build.
var wanted: Dictionary[String, bool] = {}
## When the body last stepped, how many steps it has taken since the search under the plan began, and the way of
## the last step in cells.
var _stepped_msec: int = -100000
var _steps_since_search: int = 0
var _last_way := Vector2.ZERO
## When a room was last built past the frame's budget without being urgent, and when the camera last moved.
var _forced_msec: int = 0
var _camera_moved_msec: int = 0
## Memory is short (MemoryBudget's low-water mark, follow_budget_now()): nothing is built ahead until it has been
## well clear of the mark for two readings.
var _reach_low: bool = false
var _reach_clear_reads: int = 0
## A room of the plan was passed over for want of room (build_ahead()): the plan is made again once the rooms waiting
## to be freed are (stream()), since they hold what it wanted.
var _ahead_passed: bool = false
## Whether the frame last shown from the cache had never been drawn (built ahead only): its lids are left to the
## frames (refresh()).
var shown_ahead: bool = false
# --- End of the reach preload's members -------------------------------------------------------------------------------

## How pressing the next room built ahead is. Walking: at once while it is within URGENT_STEPS of the body (the walk
## has all but outrun what stands), paced within SLACK_STEPS, and beyond that only in a frame it fits, so that a walk
## inside what is built is not a long frame after every frame. Standing: at once while the camera is still, paced
## while it moves. Nothing past the budget while the world's ground floor is made ahead.
func ahead_grade(walking: bool, now_msec: int) -> int:
	if window.horizon.making_any():
		return MapWindow.GRADE_FITS
	if not walking:
		return MapWindow.GRADE_NOW if now_msec - _camera_moved_msec >= CAMERA_STILL_MSEC else MapWindow.GRADE_PACED
	var id: String = ahead[_ahead_at]
	# A room the reach did not come to, of what the window would draw past a gate or a stair: paced while that gate is
	# near, and at once only where the moves typed ahead go through it -- a walk goes past more gates than it enters.
	if not reach.depth.has(id) and _entry_rooms.has(id):
		var gate: String = _entry_rooms[id]
		if gate in _line:
			return MapWindow.GRADE_NOW
		return MapWindow.GRADE_PACED if int(reach.depth.get(gate, SLACK_STEPS)) - _steps_since_search < SLACK_STEPS else MapWindow.GRADE_FITS
	var slack: int = int(reach.depth.get(id, SLACK_STEPS)) - _steps_since_search
	if slack < URGENT_STEPS:
		return MapWindow.GRADE_NOW
	return MapWindow.GRADE_PACED if slack < SLACK_STEPS else MapWindow.GRADE_FITS

## Whether rooms are built ahead of the body now: switched on, not waiting for the start's first view, a map at hand,
## memory not short, and the eyes with the body (a ghost looks at rooms the body is not about to walk).
func reach_on() -> bool:
	return reach_enabled and not reach_waits and window.catalogue != null and not _reach_low and window.catalogue.rooms.has(window.current) \
		and (window.body_pin.is_empty() or window.body_pin == window.current)

## The reach's frame: the search for the rooms within reach run a slice (Reach.advance()), begun again where the
## body has left the room the last one began at -- not at every step: one under way is let finish, since a search
## started over at each step of a run would never end -- and the plan made from it once it ends (plan_ahead()).
func follow_reach() -> void:
	if not reach_enabled or _reach_low or window.catalogue == null:
		if not ahead.is_empty() or not reach.rooms.is_empty():
			ahead.clear()
			_ahead_at = 0
			_ahead_critical = 0
			reach.clear()
			resting_pool.trim_resting()
			window.reserve_rooms()
		return
	# The eyes away from the body: what stands is kept, and nothing more is built until they are back.
	if not reach_on():
		return
	if not reach.searching and (reach.from != window.current or _reach_stale):
		_reach_stale = false
		_steps_since_search = 0
		var steps_most: int = int(reach_seconds_most * Reach.STEPS_PER_SECOND)
		reach.begin(window.catalogue, window.current, steps_most, int(reach_seconds_least * Reach.STEPS_PER_SECOND), reach_allowance(), wanted)
	if reach.searching:
		if reach.advance(Time.get_ticks_usec() + REACH_SLICE_USEC):
			plan_ahead()
	elif _plan_stale:
		plan_ahead()

## How many rooms may be kept built beyond those drawn for the body's reach: REACH_SHARE of what the cache's low mark
## leaves beside the rooms the window draws and the frames never evicted (the way out, the frame last left, the town
## at the gate). Kept within the low mark, not the budget, so that what is built ahead never sets off an eviction of
## the frames the body has been in.
func reach_allowance() -> int:
	if not reach_enabled or _reach_low:
		return 0
	var fixed: int = maxi(window.views.size(), window.desired.size())
	for entry: FrameCache.Entry in window.cache.entries.values():
		if window.cache.is_pinned(entry) and not entry.speculative:
			fixed += entry.rooms
	return maxi(0, int((window.cache.low_rooms() - fixed) * REACH_SHARE))

func on_cache_released(_frame: StringName, _storey: int) -> void:
	_plan_stale = true

## The plan is made again on the next frame (a room at rest it counted on was built anew).
func replan_ahead() -> void:
	_plan_stale = true

## Forgets the search, the plan and the line: the window starts on another map or origin.
func restart() -> void:
	reach.clear()
	ahead.clear()
	_ahead_at = 0
	_line.clear()

## Whether the body is walking: its last step is under WALK_MSEC old.
func walking(now_msec: int) -> bool:
	return now_msec - _stepped_msec < WALK_MSEC

## Whether the body stands and the camera is still: the frame may fill (MapWindow.frame_mode()).
func standing_still(now_msec: int) -> bool:
	return now_msec - _stepped_msec >= WALK_MSEC and now_msec - _camera_moved_msec >= CAMERA_STILL_MSEC

## The camera moved this frame (WallFade.update_walls()).
func camera_moved() -> void:
	_camera_moved_msec = Time.get_ticks_msec()

## A step from `from` into `to` at `now_msec` (MapWindow.refresh()): the step clock and the way of the step, and the
## line of moves typed ahead loses the room arrived in and those before it; a room it does not lead on from ends it
## (whoever keeps the moves says so itself too: the navigator, hint_moves()).
func note_step(from: String, to: String, now_msec: int) -> void:
	var catalogue: MapCatalogue = window.catalogue
	var layout: MapLayout = catalogue.layout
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

## Whether a room of the plan built whatever the budget says (`_ahead_critical`) waits.
func critical_waiting() -> bool:
	return _ahead_at < mini(_ahead_critical, ahead.size())

## Whether a room of the plan waits to be built.
func ahead_waiting() -> bool:
	return _ahead_at < ahead.size()

## The next `count` rooms of the plan still to build.
func upcoming(count: int) -> Array[String]:
	return ahead.slice(_ahead_at, _ahead_at + count)

## The rooms waiting to be freed are (MapWindow.stream()): a plan that passed a room over for want of room is made again.
func after_retiring() -> void:
	_plan_stale = _plan_stale or _ahead_passed
	_ahead_passed = false

## Whether an instance's storey near by waits for its surround to be gathered ahead.
func surround_waiting() -> bool:
	return not _surround_ahead.is_empty()

## The next [frame, storey] whose surround is to be gathered ahead, taken off the list.
func next_surround() -> Array:
	return _surround_ahead.pop_front()

## Whether a room built past the frame's budget without being urgent may be built now, at most every FORCED_GAP_MSEC;
## if so, the clock starts again.
func forced_due(now_msec: int) -> bool:
	if now_msec - _forced_msec < FORCED_GAP_MSEC:
		return false
	_forced_msec = now_msec
	return true

## A reading of the memory (MapWindow.follow_budget_now()): `facts` read, `done` what MemoryBudget.apply() did. Nothing
## is built ahead while memory is short, and not again until it has been well clear of the low-water mark for two
## readings: the mark has no hysteresis of its own, and building ahead what the next reading drops would go on for as
## long as the machine stays short. What the reach may hold follows the budget: the next search is cut by it.
func note_memory(facts: Dictionary, done: Dictionary) -> void:
	if bool(done["low"]):
		_reach_low = true
		_reach_clear_reads = 0
	elif _reach_low:
		var clear: bool = int(facts.get("available", -1)) > MemoryBudget.low_water(int(facts.get("physical", -1))) * 3 / 2
		_reach_clear_reads = _reach_clear_reads + 1 if clear else 0
		_reach_low = _reach_clear_reads < 2
	_reach_stale = _reach_stale or int(facts["rooms"]) != int(done["rooms"])

## Whether memory is short: nothing is built ahead (note_memory()).
func memory_short() -> bool:
	return _reach_low

## Whether the window would draw `id` arriving in a frame or storey near by (plan_ahead()).
func entry_room(id: String) -> bool:
	return _entry_rooms.has(id)

## The moves typed ahead and not yet walked (MoveQueue, through the navigator): the rooms they lead through, the next
## first. They and the rooms beside them are built before the rest of the reach; the reach itself stays every way.
func hint_moves(line: Array[String]) -> void:
	if line == _line:
		return
	_line = line.duplicate()
	_plan_stale = true

## Puts the rooms to build out of sight in order (`ahead`), from the search last finished and the line of moves typed
## ahead: the line's rooms and the rooms within CRITICAL_STEPS first (built whatever the budget says), then the rooms
## beside the line, the reach within SLACK_STEPS, what the window would draw past the gates near by, and the rest of
## the reach, nearest first. Only rooms that stand nowhere yet and are not the window's own to draw (wants_ahead()).
## And the pool is trimmed to what the memory gives now (trim_resting()).
func plan_ahead() -> void:
	_plan_stale = false
	ahead.clear()
	_ahead_at = 0
	var layout: MapLayout = window.catalogue.layout
	_reach_keys.clear()
	_surround_ahead.clear()
	var surrounds_seen: Dictionary[String, bool] = {}
	for id: String in reach.rooms:
		if int(reach.depth[id]) > CROSS_STEPS:
			break
		var near_frame: StringName = layout.frame_of(id)
		var near_key: String = FrameCache.key(near_frame, window.key_storey(id))
		# An instance's storey seen for the first time in this search, not the one drawn: its surround ahead (the
		# surround of the storey the window would draw lowest there, floor_storey()).
		var near_floor: int = window.surround_storey(id)
		var floor_key: String = "%s@%d" % [near_frame, near_floor]
		if not surrounds_seen.has(floor_key) and near_frame != MapLayout.WORLD and _surround_ahead.size() < SURROUND_AHEAD_MOST \
				and not (near_frame == window.active_frame and near_floor == window.surround_level):
			_surround_ahead.append([near_frame, near_floor])
		surrounds_seen[floor_key] = true
		_reach_keys[near_key] = true
	# What the window will draw on the other side of a gate or a stair near by: the rooms round the first room of
	# each other frame or storey within CROSS_STEPS, the nearest ENTRY_VIEWS of them, as the window would hold them
	# arriving there (window_rooms()) -- more than the steps reach of a town seen from its gate. They are built in
	# the reach's order where the reach comes to them, and after it where it does not: the reach's rooms are where
	# the body can be, these only what it would see.
	_entry_rooms.clear()
	var entries: int = 0
	var entered: Dictionary[String, bool] = {FrameCache.key(window.active_frame, window.drawn_storey): true}
	# The frames and storeys the moves typed ahead go into first, then the nearest by the reach.
	var gates: Array[String] = _line.duplicate()
	for id: String in reach.rooms:
		if int(reach.depth[id]) > CROSS_STEPS:
			break
		gates.append(id)
	for id: String in gates:
		if entries >= ENTRY_VIEWS + (1 if not _line.is_empty() else 0):
			break
		var key: String = FrameCache.key(layout.frame_of(id), window.key_storey(id))
		if entered.has(key):
			continue
		entered[key] = true
		entries += 1
		# Kept by the room entered: the same few gates are looked at again at every step past them.
		var cells: int = window.reach_for(id)
		var view_key: String = "%s|%d|%d" % [id, cells, layout.version]
		if not _entry_views.has(view_key):
			if _entry_views.size() >= 24:
				_entry_views.clear()
			_entry_views[view_key] = window.window_rooms(id, cells * Grid.SIZE)
		for room: String in _entry_views[view_key]:
			if window.catalogue.drawn(room) and StoreyRead.drawn_with(layout, room, id):
				_entry_rooms[room] = id
	var seen: Dictionary[String, bool] = {}
	for id: String in _line:
		if not seen.has(id):
			seen[id] = true
			if wants_ahead(id):
				ahead.append(id)
	for id: String in reach.rooms:
		if int(reach.depth[id]) > CRITICAL_STEPS:
			break
		if not seen.has(id):
			seen[id] = true
			if wants_ahead(id):
				ahead.append(id)
	_ahead_critical = ahead.size()
	if not _line.is_empty():
		for id: String in reach.beside(window.catalogue, _line, LINE_WIDTH):
			if not seen.has(id):
				seen[id] = true
				if wants_ahead(id):
					ahead.append(id)
	# What the window would draw past a gate the moves typed ahead go through; the reach as far as a walk may build it
	# past the budget (SLACK_STEPS); what it would draw past the other gates near by; and the rest of the reach. In
	# the order of their grades (ahead_grade()): the list is built from its head, and a room that waits for a frame
	# it fits must not stand before one that does not wait.
	for room: String in _entry_rooms:
		if not seen.has(room) and _entry_rooms[room] in _line:
			seen[room] = true
			if wants_ahead(room):
				ahead.append(room)
	for id: String in reach.rooms:
		if int(reach.depth[id]) >= SLACK_STEPS:
			break
		if not seen.has(id):
			seen[id] = true
			if wants_ahead(id):
				ahead.append(id)
	for room: String in _entry_rooms:
		if not seen.has(room):
			seen[room] = true
			if wants_ahead(room):
				ahead.append(room)
	for id: String in reach.rooms:
		if not seen.has(id):
			seen[id] = true
			if wants_ahead(id):
				ahead.append(id)
	resting_pool.trim_resting()
	window.reserve_rooms()

## Whether a room is to be built out of sight: drawn on the map, standing nowhere (not drawn, not at rest, not in a
## frame kept), not one the window draws itself (those are `pending`'s), and, of another frame or storey than the one
## drawn, within CROSS_STEPS of the body, among the rooms drawn on arriving there (plan_ahead()'s entry views), or on
## the line of moves typed ahead.
func wants_ahead(id: String) -> bool:
	if not window.catalogue.drawn(id) or window.views.has(id) or resting_pool.resting.has(id) or wanted.has(id) or window.cache.entry_of(id) != null:
		return false
	var layout: MapLayout = window.catalogue.layout
	if layout.frame_of(id) == window.active_frame and window.key_storey(id) == window.drawn_storey:
		return true
	return int(reach.depth.get(id, CROSS_STEPS + 1)) <= CROSS_STEPS or _entry_rooms.has(id) or id in _line

## Builds the next room of `ahead` that still wants building. Whether one was built.
func build_next_ahead(ways_cache: Dictionary) -> bool:
	while _ahead_at < ahead.size():
		var id: String = ahead[_ahead_at]
		# Its kits' files not read yet (KitWarmer.ready_for()): it waits, and what is built ahead with it, this frame.
		if wants_ahead(id) and not window.warmer.ready_for(id):
			window.hold_for_kits()
			return false
		_ahead_at += 1
		if build_ahead(id, ways_cache):
			return true
	return false

## Builds a room out of sight: of the frame and storey drawn, into the rooms at rest; of another, into the cache's
## entry for its frame and storey, which is made for it where none is kept and there is room for one. Whether it was
## built.
func build_ahead(id: String, ways_cache: Dictionary = {}) -> bool:
	if not wants_ahead(id):
		return false
	var layout: MapLayout = window.catalogue.layout
	var frame: StringName = layout.frame_of(id)
	# Kept under its storey's key: a wall walk's with the town under it (key_storey()).
	var storey: int = window.key_storey(id)
	if frame == window.active_frame and storey == window.drawn_storey:
		# The pool full: a room the body can no longer reach gives its place, the oldest first; where every room at
		# rest is within reach, this one waits.
		if resting_pool.resting.size() >= resting_pool.resting_most() and not resting_pool.retire_lingering():
			_ahead_passed = true
			return false
		resting_pool.resting[id] = window.make_room(id, ways_cache, frame, false, false, window.plans_enabled)
		ahead_count += 1
		window.cache.reserved_rooms += 1
		local_spaces.note_spaces_ahead(id, frame, storey)
		return true
	# Never over the low mark: what is built ahead into a frame not drawn must not set off an eviction.
	if window.cache.rooms_held + window.rooms_held_here() >= window.cache.low_rooms():
		_ahead_passed = true
		return false
	var entry: FrameCache.Entry = window.cache.peek(frame, storey)
	if entry == null:
		# No more than AHEAD_ENTRIES_MOST frames never drawn, and room left for the frames the body leaves: past
		# either, the one made longest ago that the body can no longer reach gives way; where all are within reach,
		# this room waits.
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
	var view: MapRoomView = window.make_room(id, ways_cache, frame, false, false, window.plans_enabled)
	if not window.cache.add_room(entry, id, view):
		window.retire(view)
		return false
	ahead_count += 1
	local_spaces.note_spaces_ahead(id, frame, storey)
	return true

## The reach is searched and planned again: the budget was set by hand (a test's; follow_budget_now() says so itself).
func replan_reach() -> void:
	_reach_stale = true

## Whether nothing of the reach waits: the search has ended for the room the body is in, and every room of its plan
## stands or was passed over. Beside settled(), which is the rooms drawn alone.
func reach_settled() -> bool:
	if not reach_on():
		return true
	return not reach.searching and reach.from == window.current and not _reach_stale and not _plan_stale and _ahead_at >= ahead.size() \
		and window.plans.pending() == 0 and local_spaces.spaces_ahead.is_empty() and _surround_ahead.is_empty() and not window.surround.preparing()

## For the tests only: the reach's work done at once -- the search run through, the plan made, and every room of it
## built whatever the budget says -- after the window's own (settle_now()).
func settle_reach_now() -> void:
	window.settle_now()
	if not reach_on():
		return
	_reach_stale = true
	follow_reach()
	reach.advance()
	plan_ahead()
	var ways_cache: Dictionary = {}
	while build_next_ahead(ways_cache):
		pass
	window.plans.finish_all()
	while local_spaces.build_space_ahead():
		pass
	while window.surround.preparing() or not _surround_ahead.is_empty():
		if not window.surround.preparing():
			var next: Array = _surround_ahead.pop_front()
			window.surround.prepare(window.catalogue, window.overlay, window, next[0], int(next[1]))
		window.surround.prepare_some(-1)
	window.reserve_rooms()

## The reach as it stands, for the probe and the tests: {"seconds", "steps" (how far the last search went), "rooms"
## (those within it), "built" (those of them that stand: drawn, at rest or in a frame kept), "waiting" (rooms of the
## plan not yet looked at), "allowance" (rooms the memory gives it), "resting", "low" (memory is short)}.
func reach_facts() -> Dictionary:
	var built: int = 0
	for id: String in reach.rooms:
		built += int(window.views.has(id) or resting_pool.resting.has(id) or window.cache.entry_of(id) != null)
	return {"seconds": reach.seconds(), "steps": reach.steps, "rooms": reach.rooms.size(), "built": built,
		"waiting": ahead.size() - _ahead_at, "allowance": reach_allowance(), "resting": resting_pool.resting.size(), "low": _reach_low}

## Puts the rooms waiting to be drawn in the order a walk wants them: those along the way the body goes -- the line of
## moves typed ahead where there is one, else straight on the way of the last step -- nearest first, and those behind
## the body last. The window's own order is by rings round the body, which builds as many rooms behind a walk as
## ahead of it.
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

## The frame is shown again (MapWindow.show_frame()): whether it was made for rooms built ahead of the body. Nothing
## of the reach goes into a frame put away (hide_frame()): only build_ahead() marks one, a frame never drawn.
func restore(state: FrameState) -> void:
	shown_ahead = state.ahead
