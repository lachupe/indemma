class_name ZonePreload
extends RefCounted

# The models of the zones the body is in or near, made ready before their figures come (TODO P.5;
# archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21), "The zone's models ahead"). The user, 2026-10-02: "We actually know all of the
# mobs that ever show up in different zones. They are zone-specific. This may also be recorded; models may be
# preloaded."
#
# One per RoomOccupants, which owns it, calls step() each frame before the pool's own step and tells it of every
# figure it draws (saw()). It does nothing until open() or bind() gave it a store (ZoneModels) and a way to ask
# where the body is: a bare RoomOccupants, as the tests make it, records and preloads nothing.
#
#   - Recording: a figure drawn for a mob (not a player) adds its model to the zone of the room the body is in,
#     with a count and today's date (ZoneModels.saw()). Walking a zone fills its set.
#   - The zones: the one the body's room is in (the map's `area` of the room), and those of the rooms within the
#     window's reach (Reach.rooms, the rooms the body can be in within the next seconds, nearest first), read a
#     slice a frame once a search of the reach has ended.
#   - The list: the body's zone's ZONE_MODELS best models (ZoneModels.ranked(): most seen and most lately seen
#     first, the rare ones left out), then NEAR_EACH of each zone near by, nearest first, NEAR_MODELS in all. It is
#     handed to the pool (RigPool.warm()), which makes each ready in quiet frames with nothing waiting and keeps its
#     body warm: 12 bodies at the most (RigPool.WARM), 3 to 5 MB of the pool's 10. A model that leaves the list
#     (the body left its zone's reach) has its warm body freed unless a figure took it meanwhile; its scene stays
#     pinned and its skin's reading kept, as for every model met, so coming back builds nothing.
#   - Never in a step: a frame is quiet (quiet()) when the body's room did not change in it or the HOLD_FRAMES
#     before, and the window's frame budget says rest (no step, the window not filling). The list itself is made
#     only in a quiet frame too.
#
# Main thread only. No static state.

## How many of the body's zone's models are made ready, and of the zones within reach: of each, and in all.
const ZONE_MODELS: int = 8
const NEAR_EACH: int = 2
const NEAR_MODELS: int = 4
## The frames after the body's room changed in which nothing is made ready.
const HOLD_FRAMES: int = 2
## How many of the reach's rooms are asked for their zone in a frame.
const ROOMS_PER_FRAME: int = 256

var store: ZoneModels
var rigs: RigPool
## The zone the body is in, and those within reach, nearest first.
var zone: String = ""
var near: Array[String] = []
## The list as last handed to the pool, and how many times one was: for the tests and the probe.
var listed: Array[String] = []
var lists: int = 0
## Whether the frames are quiet, for a test or a probe to say so: empty asks the frame budget (quiet()).
var quiet_override: Callable = Callable()

## func() -> String: the room the body is in; func(room: String) -> String: its zone; func() -> Reach or null.
var _room: Callable = Callable()
var _zone_of: Callable = Callable()
var _reach: Callable = Callable()
var _here: String = ""
var _moved_frame: int = -1000
var _stale: bool = false
## The reach's rooms being read for their zones: the search they are of, the rooms, how far it got and what was found.
var _searches: int = -1
var _reading: Array[String] = []
var _read: int = 0
var _found: Array[String] = []

## Joins the game: the play file and the seed read (the play file written only where `persist`), the store put
## under `host` so that it saves and closes with it. `room` is func() -> String, the room the body is in;
## `map` func() -> MapCatalogue and `window` func() -> MapWindow, the map and the window of the moment (both are
## replaced on a load), read for a room's area and for the reach.
func open(host: Node, persist: bool, room: Callable, map: Callable, window: Callable) -> void:
	var models := ZoneModels.new()
	models.persist = persist
	models.load_file()
	models.load_seed()
	host.add_child(models)
	var zone_of: Callable = func(id: String) -> String:
		var catalogue: MapCatalogue = map.call() as MapCatalogue
		return catalogue.field(id, "area").strip_edges() if catalogue != null and catalogue.room_table.has(id) else ""
	var reach: Callable = func() -> Reach:
		var held: Variant = window.call()
		return (held as MapWindow).reach_search() if is_instance_valid(held) and held is MapWindow else null
	bind(models, room, zone_of, reach)

## The store and what to ask: see the members. `reach` may be left out (no zones near by).
func bind(models: ZoneModels, room: Callable, zone_of: Callable, reach: Callable = Callable()) -> void:
	store = models
	_room = room
	_zone_of = zone_of
	_reach = reach
	_here = ""
	_stale = true

func active() -> bool:
	return store != null and is_instance_valid(store) and _room.is_valid() and _zone_of.is_valid()

## A figure was drawn for `mob` with the model at `model`: its zone's set takes it. Players are not kinds of a
## zone, and are left out.
func saw(mob: Dictionary, model: String) -> void:
	if not active() or model.is_empty() or RoomChars.is_player(mob):
		return
	var room: String = str(_room.call())
	if room.is_empty():
		return
	store.saw(str(_zone_of.call(room)), model)

## Whether this frame has time to give: see the header.
func quiet() -> bool:
	if Engine.get_process_frames() - _moved_frame <= HOLD_FRAMES:
		return false
	if quiet_override.is_valid():
		return bool(quiet_override.call())
	var budget: FrameBudget = FrameBudget.shared()
	return budget == null or budget.mode == FrameBudget.Mode.REST

## A frame's work: where the body is, the zones near it a slice at a time, and the list for the pool when either
## changed. Returns quiet(), which the pool's step is given.
func step() -> bool:
	if not active() or rigs == null:
		return true
	var here: String = str(_room.call())
	if here != _here:
		_here = here
		_moved_frame = Engine.get_process_frames()
		var now: String = str(_zone_of.call(here)) if not here.is_empty() else ""
		if now != zone:
			zone = now
			_stale = true
			# The zones near by are those other than the body's: read again.
			_searches = -1
	var still: bool = quiet()
	if not still:
		return false
	read_reach()
	if _stale:
		_stale = false
		relist()
	return true

## The zones of the rooms within reach, read a slice a frame from the last search finished.
func read_reach() -> void:
	var reach: Reach = _reach.call() as Reach if _reach.is_valid() else null
	if reach == null:
		if not near.is_empty():
			near = []
			_stale = true
		return
	if reach.searches != _searches and not reach.searching:
		_searches = reach.searches
		_reading = reach.rooms
		_read = 0
		_found = []
	if _read >= _reading.size():
		return
	var until: int = mini(_read + ROOMS_PER_FRAME, _reading.size())
	while _read < until:
		var found: String = str(_zone_of.call(_reading[_read]))
		_read += 1
		if not found.is_empty() and found != zone and not found in _found:
			_found.append(found)
	if _read >= _reading.size():
		_reading = []
		_read = 0
		if _found != near:
			near = _found
			_stale = true

## The models to have ready, most worth having first, handed to the pool: see the header.
func relist() -> void:
	var wanted: Array[String] = []
	if not zone.is_empty():
		for model: String in store.ranked(zone):
			if wanted.size() >= ZONE_MODELS:
				break
			wanted.append(model)
	var from_near: int = 0
	for other: String in near:
		if other == zone:
			continue
		var taken: int = 0
		for model: String in store.ranked(other):
			if from_near >= NEAR_MODELS or taken >= NEAR_EACH:
				break
			if model in wanted:
				continue
			wanted.append(model)
			taken += 1
			from_near += 1
	if wanted == listed:
		return
	listed = wanted
	lists += 1
	rigs.warm(wanted)
