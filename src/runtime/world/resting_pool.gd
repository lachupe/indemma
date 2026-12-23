class_name RestingPool
extends RefCounted

var window: MapWindow

var reach_preload: ReachPreload
var wall_fade: WallFade
var local_spaces: LocalSpaces
var roofing: WindowRoofs

func _init(owner_window: MapWindow) -> void:
	window = owner_window

func unlink() -> void:
	reach_preload = null
	wall_fade = null
	local_spaces = null
	roofing = null

var resting: Dictionary[String, MapRoomView] = {}
const RESTING_MOST: int = 64
var _spare: Array[String] = []
var _resting_for: Array = []
var _resting_revision: int = 0

var soil_near: Dictionary = {}
var _soil_for: Array = []
const SOIL_NEAR_MOST: int = 4096

func retire_lingering(for_rest: bool = false) -> bool:
	while not _spare.is_empty():
		if for_rest and reach_preload.reach.depth.has(_spare[-1]):
			return false
		var id: String = _spare.pop_back()
		if may_go(id):
			let_go(id)
			return true
	return false

func full() -> bool:
	return resting.size() >= resting_most()

func may_go(id: String) -> bool:
	return resting.has(id) and not reach_preload.near.has(id) and not reach_preload.wanted.has(id) and not reach_preload.entry_room(id)

func let_go(id: String) -> void:
	window.retire(resting[id])
	resting.erase(id)

func _t_sort_spare() -> void:
	_spare.clear()
	for id: String in reach_preload.reach.rooms:
		if may_go(id):
			_spare.append(id)
	var reached: Dictionary[String, int] = reach_preload.reach.depth
	for id: String in resting:
		if not reached.has(id) and may_go(id):
			_spare.append(id)

func kept_view(id: String) -> MapRoomView:
	if resting.has(id):
		return resting[id]
	return window.cache.view_of(id) as MapRoomView

func put_to_rest(view: MapRoomView) -> void:
	view.visible = false
	RoomExits.set_exit_labels_visible(view, false)
	RoomExits.set_exit_marks_visible(view, false)
	window.unwelcome(view)
	if bool(view.get_meta("deck_faded", false)):
		WallFade.fade_all(view, false)
		view.set_meta("deck_faded", false)
	if bool(view.get_meta("storey_cut", false)):
		WallFade.apply_storey_cut(view, WallFade.STOREY_UNCUT)
		view.set_meta("storey_cut", false)
	wall_fade.release(view)
	view.fade_pass = -1

func rest(view: MapRoomView) -> void:
	put_to_rest(view)
	resting.erase(view.id)
	resting[view.id] = view

func wake(id: String) -> void:
	var view: MapRoomView = resting[id]
	resting.erase(id)
	var old: MapRoomView = window.views.get(id)
	if old != null and old != view:
		window.unwelcome(old)
		window.retire(old)
		window.erase_view(id)
		local_spaces.settle_inside(id)
	window.show_view(id, view)
	view.rest = false
	if view.plan_pending:
		window.plans.finish(view)
	DialFollow.arrive(window, view)
	view.visible = window.details_shown and not local_spaces.under_shell(view.id)
	view.fade_pass = -1
	wall_fade.look_again(id, view)
	if view.ceiling != null:
		view.set_ceiling(roofing.ceilings)
	elif roofing.ceilings and view.ceiled:
		roofing.ceilings_pending.append(id)
	woken_count += 1
	if view.rung == RoomRung.PROPS:
		window.room_dressed.emit(id)

var woken_count: int = 0
var waking: Array[String] = []
const WAKE_AT_ONCE_CELLS: float = 2.5
const PLAN_STALL_MSEC: int = 1500
var late_count: int = 0

func _t_wake_some(until: int, at_once: bool = false) -> Array[String]:
	var woken: Array[String] = []
	var index: int = 0
	var late: bool = false
	while index < waking.size() and (until < 0 or Time.get_ticks_usec() < until):
		var id: String = waking[index]
		if not resting.has(id) or not reach_preload.wanted.has(id) or (window.views.has(id) and not window.stale(id)):
			waking.remove_at(index)
			continue
		if resting[id].plan_pending and not at_once:
			if late or window.plans.stalled_msec() < PLAN_STALL_MSEC:
				index += 1
				continue
			late = true
			late_count += 1
		waking.remove_at(index)
		wake(id)
		woken.append(id)
	return woken

func check_resting() -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var built_for: Array = resting_stamp()
	if built_for != _resting_for or _resting_revision < policy.configured_at:
		flush_resting()
		_resting_for = built_for
	elif _resting_revision != policy.map_revision and not resting.is_empty():
		var found: Array[String] = []
		for change: Array in policy.changes_since(_resting_revision):
			if not str(change[2]) in found:
				found.append(str(change[2]))
		retire_resting(found)
		retire_resting(DiscoveryNeighbours.beside(window.catalogue, found))
		soil_near = {}
		reach_preload.replan_reach()
	_resting_revision = policy.map_revision

func soil_shared() -> Dictionary:
	var layout: MapLayout = window.catalogue.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var built_for: Array = [window.catalogue.get_instance_id(), window.overlay.get_instance_id() if window.overlay != null else 0, layout.get_instance_id(),
		layout.version, layout.elevation_version, layout.surface_version, policy.enabled, policy.map_revision, policy.sight_revision,
		policy.configured_at]
	var held: int = 0
	for frame: Variant in soil_near:
		held += (soil_near[frame] as Dictionary).size()
	if built_for != _soil_for or held > SOIL_NEAR_MOST:
		soil_near = {}
		_soil_for = built_for
	return soil_near

func stamp(revision: int) -> void:
	_resting_for = resting_stamp()
	_resting_revision = revision

func resting_stamp() -> Array:
	return [window.catalogue.get_instance_id(), window.overlay.get_instance_id() if window.overlay != null else 0, window.catalogue.layout.version, window.origin,
		DiscoveryPolicy.of(window.catalogue).enabled, GraphicsSettings.room_build()]

func retire_resting(ids: Array[String]) -> void:
	for id: String in ids:
		if resting.has(id):
			window.retire(resting[id])
			resting.erase(id)
			reach_preload.replan_reach()

func flush_resting() -> void:
	soil_near = {}
	waking.clear()
	if not resting.is_empty():
		reach_preload.replan_reach()
	for view: MapRoomView in resting.values():
		window.retire(view)
	resting.clear()
	local_spaces.flush_resting_spaces()

func resting_most() -> int:
	if not reach_preload.reach_enabled or reach_preload.memory_short():
		return RESTING_MOST
	return maxi(ReachPreload.REACH_FLOOR_ROOMS, reach_preload.reach_allowance())

func _t_trim_resting() -> void:
	var most: int = resting_most()
	if resting.size() <= most or not reach_preload.near_known():
		return
	sort_spare()
	var low: int = int(most * FrameCache.LOW_SHARE)
	var reached: Dictionary[String, int] = reach_preload.reach.depth
	while not _spare.is_empty() and resting.size() > (most if reached.has(_spare[-1]) else low):
		let_go(_spare.pop_back())
	var last: Array[String] = []
	last.assign(reach_preload.near.keys())
	while resting.size() > most and not last.is_empty():
		var id: String = last.pop_back()
		if resting.has(id) and not reach_preload.wanted.has(id):
			let_go(id)

func stash(state: FrameState) -> void:
	state.resting = resting

func restore(state: FrameState) -> void:
	resting = state.resting

func trim_resting() -> void:
	var began: int = Time.get_ticks_usec()
	_t_trim_resting()
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["trim_resting"] = int(spent.get("trim_resting", 0)) + Time.get_ticks_usec() - began
	spent["trim_resting#"] = int(spent.get("trim_resting#", 0)) + 1
	Engine.set_meta("spent", spent)

func sort_spare() -> void:
	var began: int = Time.get_ticks_usec()
	_t_sort_spare()
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["sort_spare"] = int(spent.get("sort_spare", 0)) + Time.get_ticks_usec() - began
	spent["sort_spare#"] = int(spent.get("sort_spare#", 0)) + 1
	Engine.set_meta("spent", spent)

func wake_some(until: int, at_once: bool = false) -> Array[String]:
	var began: int = Time.get_ticks_usec()
	var result: Array[String] = _t_wake_some(until, at_once)
	var spent: Dictionary = Engine.get_meta("spent", {})
	spent["wake_some"] = int(spent.get("wake_some", 0)) + Time.get_ticks_usec() - began
	spent["wake_some#"] = int(spent.get("wake_some#", 0)) + 1
	Engine.set_meta("spent", spent)
	return result
