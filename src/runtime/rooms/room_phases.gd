class_name RoomPhases
extends RefCounted
const LapSpy_room_phases = preload("res://tools/lap_spy.gd")
## What a room's build costs the main thread, by phase (TODO P.13 stage 2, docs/current/world-streaming.md, "The reach preload"): the time
## between the marks MapWindow.make_room() and MapRoomView.build_map_room() leave as they go (lap()), summed over the
## rooms built and kept for the last one. Nothing is timed unless somebody hands the window one of these
## (MapWindow.room_phases: tools/reach_probe.gd --phases, tests/reach_preload_smoke.gd); a room built without one
## pays a null check a mark.
##
## Main thread only. The phases follow the order of the build, so each is what ran since the mark before it:
##   node      the view made, put in the tree and placed (make_room())
##   plan      the room's facts read from its plan, or worked out where it has none (RoomPlan)
##   facts     what build_map_room() still reads itself before the ground: the palette, the roads, the layout
##   ground    MapTerrain.build(): the floor's facts, its mesh and material, and what grows or lies on it
##   steps     the floors across the sides (steps_of()), a tree's deck and trunk
##   side_facts  per side: its pieces, what bounds it, its door
##   sides     per side: the wall, hedge, rock or band, its face, its doorway (RoomSides)
##   markers   per side: the exit's marker and the grid's guide
##   tail      the plinth, the town's fronts and props, the lamp, a cave mouth's daylight
##   ways      the ways up and down, their doors and markers
##   props     MapProps.build()
##   finish    the bridge's abutments, the unstretch, a miniature's labels, the rock's layer, the ceiling
##   keep      MaterialLibrary.keep_under()

enum { NODE, PLAN, FACTS, GROUND, STEPS, SIDE_FACTS, SIDES, MARKERS, TAIL, WAYS, PROPS, FINISH, KEEP, COUNT }
const NAMES: PackedStringArray = ["node", "plan", "facts", "ground", "steps", "side_facts", "sides", "markers", "tail", "ways",
	"props", "finish", "keep"]

## Each phase's time over every room timed, in microseconds, and how many rooms that was.
var total: PackedInt64Array = []
var rooms: int = 0
## The last room's phases, and the whole of it.
var last: PackedInt64Array = []
var last_usec: int = 0
var _at: int = 0
## Each room's phases by id, where asked for (keep_rooms; note()).
var keep_rooms: bool = false
var by_room: Dictionary[String, PackedInt64Array] = {}

func _init() -> void:
	LapSpy_room_phases.lap("room_phases:40")
	total.resize(COUNT)
	LapSpy_room_phases.lap("room_phases:41")
	last.resize(COUNT)

## A room's build begins.
func begin() -> void:
	LapSpy_room_phases.lap("room_phases:45")
	rooms += 1
	LapSpy_room_phases.lap("room_phases:46")
	last.fill(0)
	LapSpy_room_phases.lap("room_phases:47")
	last_usec = 0
	LapSpy_room_phases.lap("room_phases:48")
	_at = Time.get_ticks_usec()

## What ran since the last mark was `phase`.
func lap(phase: int) -> void:
	LapSpy_room_phases.lap("room_phases:52")
	var now: int = Time.get_ticks_usec()
	LapSpy_room_phases.lap("room_phases:53")
	var took: int = now - _at
	LapSpy_room_phases.lap("room_phases:54")
	total[phase] += took
	LapSpy_room_phases.lap("room_phases:55")
	last[phase] += took
	LapSpy_room_phases.lap("room_phases:56")
	last_usec += took
	LapSpy_room_phases.lap("room_phases:57")
	_at = now

## The room just built was `id` (kept by room where keep_rooms is set).
func note(id: String) -> void:
	LapSpy_room_phases.lap("room_phases:61")
	if keep_rooms:
		LapSpy_room_phases.lap("room_phases:62")
		by_room[id] = last.duplicate()

## The time since the last mark is nobody's (a pause between two steps of a room built over several frames).
func skip() -> void:
	LapSpy_room_phases.lap("room_phases:66")
	_at = Time.get_ticks_usec()

func clear() -> void:
	LapSpy_room_phases.lap("room_phases:69")
	total.fill(0)
	LapSpy_room_phases.lap("room_phases:70")
	last.fill(0)
	LapSpy_room_phases.lap("room_phases:71")
	rooms = 0
	LapSpy_room_phases.lap("room_phases:72")
	last_usec = 0
	LapSpy_room_phases.lap("room_phases:73")
	by_room.clear()

## Every room's phases, each its mean in milliseconds.
func mean_words() -> String:
	LapSpy_room_phases.lap("room_phases:77")
	return RoomPhases.words(total, maxi(rooms, 1))

static func words(usec: PackedInt64Array, over: int) -> String:
	LapSpy_room_phases.lap("room_phases:80")
	var parts: PackedStringArray = []
	LapSpy_room_phases.lap("room_phases:81")
	for phase: int in range(COUNT):
		LapSpy_room_phases.lap("room_phases:82")
		var ms: float = float(usec[phase]) * 0.001 / float(over)
		LapSpy_room_phases.lap("room_phases:83")
		if ms >= 0.05:
			LapSpy_room_phases.lap("room_phases:84")
			parts.append("%s:%.2f" % [NAMES[phase], ms])
	LapSpy_room_phases.lap("room_phases:85")
	return " ".join(parts)
