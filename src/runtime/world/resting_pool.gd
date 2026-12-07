class_name RestingPool
extends RefCounted
## The rooms at rest of a MapWindow, moved out of MapWindow (R3 of docs/tasks/optimize/PLAN.md): the rooms of the
## frame and storey drawn that are built and hidden -- those that left the window and those built ahead of the body
## (ReachPreload) -- taken back as they are when the window wants them (wake(), wake_some()), checked against what
## they were built from (check_resting()), trimmed to what the memory gives them (trim_resting()), and the floors
## of the rooms round them the rooms built out of sight share (soil_near). It owns the pool (`resting`, which goes
## into the cache with its frame and comes back with it: MapWindow.hide_frame(), show_frame()), the rooms waiting to
## be woken (`waking`) and its counters.

## The window this belongs to: what it draws (`views`, `desired`, `pending`, `current`, the frame and storey), the
## cache, the budget, the plans and the other subsystems are the window's, reached through it.
var window: MapWindow

## The window's other subsystems this one works with, set once by MapWindow._init() (link_subsystems()) and let go of when
## the window is freed; the window is no longer the way to them (ARCH.14).
var reach_preload: ReachPreload
var wall_fade: WallFade
var local_spaces: LocalSpaces
var roofing: WindowRoofs

func _init(owner_window: MapWindow) -> void:
	window = owner_window

## Lets go of the links so the subsystems do not hold each other alive.
func unlink() -> void:
	reach_preload = null
	wall_fade = null
	local_spaces = null
	roofing = null

## The rooms of the frame and storey drawn that are built and not drawn, at rest and hidden (put_to_rest()), by id,
## oldest first: those that left the window while its frame stayed drawn, and those built ahead of the body (the
## reach preload, build_ahead()). Taken back as they are when the window wants them (refresh(), wake()), instead of
## built. A miniature walked in place slid the window a cell and built 7 rooms going in and 5 coming out, every time.
## They hold while what they were built from holds (_resting_for, check_resting()), go with the frame when it is put
## away (hide_frame()) and come back with it; past what the memory gives them (resting_most()) those the body can no
## longer reach go, oldest first (trim_resting()).
var resting: Dictionary[String, MapRoomView] = {}
## The least the pool may hold whatever the memory says: what it held before the reach preload.
const RESTING_MOST: int = 64
var _resting_for: Array = []
## Discovery's revision the rooms at rest stand for: the rooms beside a room found since are retired (check_resting()).
var _resting_revision: int = 0

## What the rooms built out of sight have read of the rooms round them for their soil skirts and their pieces' feet
## (SoilSkirt.room_ground(): by frame, then by room, where a room stands and what its floor is), kept from one such
## room to the next. Every room is the room across for up to eight others, and each of them worked its floor out
## again -- its relief, its eased edge, the land's stretches along its sides: 0.65 ms a time, seven times a room,
## 4.5 ms of the main thread for each room of the reach since R.3 P3 (2026-10-05), which took the rooms built ahead of
## a spammed walk from keeping up with it (tests/reach_preload_smoke.gd, "what the window wants ... stands").
## It lives as the rooms at rest live, built from the same things: let go with them (flush_resting()), when a room is
## found or built again by name (check_resting(), rebuild_rooms()), and when what it was filled under changes
## (soil_shared()). Only the rooms built out of sight take it: a room the window draws at once reads the map itself, as
## a window made afresh does. Main thread only.
var soil_near: Dictionary = {}
var _soil_for: Array = []
## The most rooms it holds before it is let go of whole.
const SOIL_NEAR_MOST: int = 4096

## Retires the oldest room at rest that the last search did not reach and the window does not want, to make room for
## one it did. Whether there was one.
func retire_lingering() -> bool:
	var reached: Dictionary[String, int] = reach_preload.reach.depth
	for id: String in resting:
		if not reached.has(id) and not reach_preload.wanted.has(id) and not reach_preload.entry_room(id):
			window.retire(resting[id])
			resting.erase(id)
			return true
	return false

## The view of a room the window keeps built and does not draw: in a frame put away, or at rest beside the frame
## drawn; null where there is none. For whoever acts on a room whether or not it is drawn (DoorState.built()).
func kept_view(id: String) -> MapRoomView:
	if resting.has(id):
		return resting[id]
	return window.cache.view_of(id) as MapRoomView

## Puts a view not drawn at rest: hidden, and nothing left on it of the body's stay or of the camera -- its exit
## labels off, the lamp and the daylight a miniature's room was lit by while the body stood in it put out
## (LocalSpaceRoot.leave()), the bridge over the swimmer and the covered bridge's roof solid again, and its walls to
## be looked at afresh when it is drawn again. A frame hidden kept all of that before: the pass over every room on
## each switch hid most of it. Its doors stay as they stand: they are DoorState's, which shuts them as the body
## leaves the room, through kept_view(), and knows them open while the body stays and only the eyes go.
func put_to_rest(view: MapRoomView) -> void:
	view.visible = false
	RoomExits.set_exit_labels_visible(view, false)
	RoomExits.set_exit_marks_visible(view, false)
	window.unwelcome(view)
	if bool(view.get_meta("deck_faded", false)):
		WallFade.fade_all(view, false)
		view.set_meta("deck_faded", false)
	wall_fade.release(view)
	view.fade_pass = -1

## A room that left the window, at rest and hidden for the window to take back (wake()).
func rest(view: MapRoomView) -> void:
	put_to_rest(view)
	resting.erase(view.id)
	resting[view.id] = view

## Takes a room at rest back into the window, as it was built.
func wake(id: String) -> void:
	var view: MapRoomView = resting[id]
	resting.erase(id)
	window.views[id] = view
	# A room built in steps whose plan has not come yet is finished here: it is drawn whole or not at all.
	if view.plan_pending:
		window.plans.finish(view)
	view.visible = window.details_shown and not local_spaces.under_shell(view.id)
	# Its walls are looked at afresh, and one left faded is put right whether or not it could fade now.
	view.fade_pass = -1
	wall_fade.look_again(id, view)
	if view.ceiling != null:
		view.set_ceiling(roofing.ceilings)
	elif roofing.ceilings and view.sky != BakedRooms.OPEN:
		roofing.ceilings_pending.append(id)
	woken_count += 1

## How many rooms were taken back from rest instead of built (wake()): for the tests and the probes.
var woken_count: int = 0
## The rooms at rest the window wants and has not taken back yet (refresh()), nearest first: woken WAKE_PER_FRAME a
## frame (wake_some()), those within WAKE_AT_ONCE_CELLS cells of the body in the step itself.
var waking: Array[String] = []
const WAKE_PER_FRAME: int = 4
const WAKE_AT_ONCE_CELLS: float = 2.5
## How long the plans' batch may be out with the worker (RoomPlans.stalled_msec()) before the rooms the window draws
## that wait for a plan are finished on the main thread, and how many such rooms a frame (wake_some()). FIX.62: in
## Dense Grove of Trees (110643) only the body's own cell was drawn, every room round it bare land, for 9 s and more.
## The plans are made on WorkerThreadPool's low-priority threads (JobQueue), 30 % of the pool, which the engine's
## pipeline compiles share: a new place's materials can hold them for seconds, and the rooms waited, at rest and unseen,
## for plans that did not come (headless, the pool's low-priority threads held busy: 109 rooms still waiting after
## 12 s). A batch is a tenth of a second of a worker's (six rooms of the dearest, 50-130 ms each, under one), so one
## out for a second and a half is the pool's starvation, not the plans' pace (a relocation's window of a hundred rooms
## takes a couple of seconds of batches, one at a time): the room is then made here as a room woken beside the body is
## (wake()), one a frame, nearest first.
const PLAN_STALL_MSEC: int = 1500
const LATE_PER_FRAME: int = 1
## How many rooms were finished on the main thread because the plans' worker was stalled: for the tests and the probes.
var late_count: int = 0

## Takes back up to `count` of the rooms waiting to be (`waking`), those still at rest and still wanted. The rooms
## woken, for the walls and lids beside them (update_boundaries_near()).
## A room built in steps whose plan is not laid yet stays waiting, unless `at_once` (the tests' settling), which
## finishes it here, or the plans' worker is stalled (PLAN_STALL_MSEC): then it is finished here too, LATE_PER_FRAME a
## frame.
func wake_some(count: int, at_once: bool = false) -> Array[String]:
	var woken: Array[String] = []
	var index: int = 0
	var late: int = 0
	while index < waking.size() and woken.size() < count:
		var id: String = waking[index]
		if not resting.has(id) or not reach_preload.wanted.has(id) or window.views.has(id):
			waking.remove_at(index)
			continue
		if resting[id].plan_pending and not at_once:
			if late >= LATE_PER_FRAME or window.plans.stalled_msec() < PLAN_STALL_MSEC:
				index += 1
				continue
			late += 1
			late_count += 1
		waking.remove_at(index)
		wake(id)
		woken.append(id)
	return woken

## The rooms at rest hold only while what they were built from does: the map, the overlay, the layout, the origin
## and Discovery mode. Anything else and they go (flush_resting()). A room found in Discovery mode takes only the
## rooms that speak of it -- itself and the rooms beside it or that it leads to (discovery_beside()), as a frame shown
## again from the cache builds those again: every room at rest went for each room found before the pool held the
## body's reach, which with the mode on was the whole pool at every step into a room not yet found.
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

## soil_near as it holds for a room built now: empty again where the map, the overlay, the layout (its rooms, its
## heights, its surfaces) or what Discovery mode draws (the rooms found, the rooms seen, the mode) is not what it was
## filled under, or where it has grown past SOIL_NEAR_MOST rooms.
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

## The pool came back with its frame (MapWindow.show_frame()): it holds for what stands now and `revision`.
func stamp(revision: int) -> void:
	_resting_for = resting_stamp()
	_resting_revision = revision

func resting_stamp() -> Array:
	return [window.catalogue.get_instance_id(), window.overlay.get_instance_id() if window.overlay != null else 0, window.catalogue.layout.version, window.origin,
		DiscoveryPolicy.of(window.catalogue).enabled]

## Retires those of `ids` that are at rest.
func retire_resting(ids: Array[String]) -> void:
	for id: String in ids:
		if resting.has(id):
			window.retire(resting[id])
			resting.erase(id)
			reach_preload.replan_reach()

## Retires every room at rest.
func flush_resting() -> void:
	soil_near = {}
	waking.clear()
	if not resting.is_empty():
		reach_preload.replan_reach()
	for view: MapRoomView in resting.values():
		window.retire(view)
	resting.clear()
	local_spaces.flush_resting_spaces()

## How many rooms may be at rest: what the memory gives the body's reach (reach_allowance()); REACH_FLOOR_ROOMS at
## least while rooms are built ahead, for the least reach, which no budget takes away; RESTING_MOST at the very least.
func resting_most() -> int:
	if not reach_preload.reach_enabled or reach_preload.memory_short():
		return RESTING_MOST
	return maxi(ReachPreload.REACH_FLOOR_ROOMS, reach_preload.reach_allowance())

## Retires rooms at rest once they are more than the memory gives them (resting_most()), down to a low mark under it
## (FrameCache.LOW_SHARE, so that a pool at its limit does not lose a room at every step): those the last search no
## longer reached, oldest first; and only if that is not enough -- the budget fell under what the reach holds --
## those furthest from the body.
func trim_resting() -> void:
	var most: int = resting_most()
	if resting.size() <= most:
		return
	var low: int = int(most * FrameCache.LOW_SHARE)
	var reached: Dictionary[String, int] = reach_preload.reach.depth
	for id: String in resting.keys():
		if resting.size() <= low:
			return
		if not reached.has(id) and not reach_preload.wanted.has(id):
			window.retire(resting[id])
			resting.erase(id)
	for index: int in range(reach_preload.reach.rooms.size() - 1, -1, -1):
		if resting.size() <= most:
			return
		var id: String = reach_preload.reach.rooms[index]
		if resting.has(id) and not reach_preload.wanted.has(id):
			window.retire(resting[id])
			resting.erase(id)

## The frame is being put away (MapWindow.hide_frame()): its rooms at rest go into `state`.
func stash(state: FrameState) -> void:
	state.resting = resting

## The frame is shown again (MapWindow.show_frame()): its rooms at rest are the pool's. A frame put away has them
## still at rest; refresh() wakes those the window wants. (The pool's stamp is the window's to set: stamp().)
func restore(state: FrameState) -> void:
	resting = state.resting
