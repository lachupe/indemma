class_name RouteWalk
extends RefCounted

const AWAY: String = "went another way"
const GOING: String = "going"
const ARRIVED: String = "arrived"

var steps: PackedStringArray = []
var rooms: PackedStringArray = []
var goal: String = ""
var stopped: String = ""
var stepping: bool = false

func plan(map: MapCatalogue, from: String, to: String) -> bool:
	var found: Array[PackedStringArray] = KnownRoute.walk(map, from, to)
	steps = found[0]
	rooms = found[1]
	goal = to if not steps.is_empty() else ""
	stopped = ""
	return not steps.is_empty()

func active() -> bool:
	return not steps.is_empty()

func next() -> String:
	return steps[0] if active() else ""

func arrived(to: String) -> String:
	if not active():
		return ""
	if to != rooms[0]:
		stop(AWAY)
		return AWAY
	steps.remove_at(0)
	rooms.remove_at(0)
	if active():
		return GOING
	goal = ""
	return ARRIVED

func stop(why: String) -> bool:
	if not active():
		return false
	steps.clear()
	rooms.clear()
	goal = ""
	stopped = why
	return true
