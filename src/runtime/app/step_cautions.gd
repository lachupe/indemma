class_name StepCautions
extends RefCounted

# The step warning of the command line (G.6, G.9, G.10), moved out of SessionController as it was: the steps typed
# ahead walked on the map, and what a step asks for in words. The vitals and the clock come with each call; it
# sends nothing.

var ports: Contexts

## The steps typed and sent that MUME has not yet answered (a position, or a refused move), oldest first, and when the
## last went: walked ahead on the map to warn of a step that leads nowhere (G.6).
var _ahead: PackedStringArray = []
var _ahead_at: float = -1.0
## How long the typed-ahead steps are trusted without an answer, in seconds.
const AHEAD_SECONDS: float = 4.0
## The exit flags a step ahead warns of (G.10, from the logs: a climb that tires, a fall, a way that hurts or that a
## guard holds), as said.
const STEP_FLAGS: Dictionary = {"CLIMB": "a climb", "FALL": "a fall", "DAMAGE": "a way that hurts", "GUARDED": "guarded"}
## The terrains that need swimming or worse (G.10: deep water retried six times in a row in some.fights.mov).
const STEP_WATER: Dictionary = {"WATER": "deep water (swim)", "RAPIDS": "rapids (swim)", "UNDERWATER": "under water"}
## Below this share of their most, moves and hit points are said with a step that asks for them.
const LOW_SHARE: float = 0.25

func _init(step_ports: Contexts) -> void:
	ports = step_ports

## G.6: walks the steps typed ahead from where the body stands, on the map as the character knows it, and says so when
## `direction` leads nowhere from where they end: "Step 3, west: no way from Short Street on the map." The step goes
## all the same. Nothing is said beyond a room not yet entered (Discovery mode shows nothing of it), or where the map
## cannot tell (a room with several targets one way).
func warn(direction: String, vitals: CharVitals, world_clock: WorldClock) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if _ahead_at < 0.0 or now - _ahead_at > AHEAD_SECONDS:
		_ahead.clear()
	_ahead_at = now
	var at: String = ports.body_view.body_room if ports.body_view.body_confirmed else ""
	var map: MapCatalogue = ports.map.catalogue()
	for step: String in _ahead:
		if map == null or at.is_empty():
			break
		var onward: Array[String] = map.known_targets(at, step)
		at = onward[0] if onward.size() == 1 else ""
	_ahead.append(direction)
	if map == null or at.is_empty() or not map.rooms.has(at) or not map.mapped(at):
		return
	if not map.exits_of(at).has(direction):
		ports.ui.flash("Step %d, %s: no way from %s on the map." % [_ahead.size(), direction, str(map.rooms[at].get("name", "here"))])
		return
	var said: PackedStringArray = cautions_of(at, direction, vitals, world_clock)
	if not said.is_empty():
		ports.ui.flash("Step %d, %s: %s." % [_ahead.size(), direction, "; ".join(said)])

## What a step from `at` towards `direction` asks, in words, for the warning (G.9, G.10): a climb, a fall, a way that
## hurts or is guarded (the exit's flags), deep water (the room's terrain), the sun for an orc or a troll by day, and
## then the moves or hit points where they run low for it. Empty for an ordinary step, and past a room not entered.
func cautions_of(at: String, direction: String, vitals: CharVitals, world_clock: WorldClock) -> PackedStringArray:
	var map: MapCatalogue = ports.map.catalogue()
	var said: PackedStringArray = []
	var flags: Array = TypedRead.arr(TypedRead.dict(map.exits_of(at), direction), "flags")
	for flag: String in STEP_FLAGS:
		if flag in flags:
			said.append(TypedRead.text(STEP_FLAGS, flag))
	var into: Array[String] = map.known_targets(at, direction)
	if into.size() != 1 or not map.mapped(into[0]):
		return said
	var room_name: String = str(map.rooms[into[0]].get("name", "the room"))
	var terrain: String = map.field(into[0], "terrain", "")
	if STEP_WATER.has(terrain):
		said.append("%s is %s" % [room_name, STEP_WATER[terrain]])
	# G.12: riding into a room no mount enters ("Oops! You cannot go there riding!", 237 lines in the logs).
	if vitals != null and vitals.riding() == 1 and map.field(into[0], "ridable", "") == "NOT_RIDABLE":
		said.append("%s cannot be ridden into" % room_name)
	# G.9: an orc or a troll stepping into a room the sun reaches (MMapper's SUNDEATH), by day.
	var ticks: int = world_clock.ticks_to_night() if world_clock != null else -1
	if ticks >= 0 and sun_hurts(vitals) and map.field(into[0], "sundeath", "") == "SUNDEATH":
		said.append("%s lies in the sun; night in %d tick%s" % [room_name, ticks, "" if ticks == 1 else "s"])
	# G.10: what such a step costs, said where it runs low: the moves for water and climbs, the hit points for a fall
	# or a way that hurts.
	if not said.is_empty() and vitals != null:
		var pools: Dictionary = vitals.vitals
		var moves: float = CharVitals.number(pools.get("mp"), -1.0)
		var most_moves: float = CharVitals.number(pools.get("maxmp"), -1.0)
		var hp: float = CharVitals.number(pools.get("hp"), -1.0)
		var most_hp: float = CharVitals.number(pools.get("maxhp"), -1.0)
		if moves >= 0.0 and most_moves > 0.0 and moves < most_moves * LOW_SHARE:
			said.append("only %d moves left" % int(moves))
		if hp >= 0.0 and most_hp > 0.0 and hp < most_hp * LOW_SHARE and ("FALL" in flags or "DAMAGE" in flags):
			said.append("only %d hit points" % int(hp))
	return said

## Whether the sun hurts the character (G.9): an orc or a troll, by the race MUME stated, else the profile's.
func sun_hurts(vitals: CharVitals) -> bool:
	var race: String = str(vitals.status.get("race", "")) if vitals != null else ""
	if race.is_empty():
		race = str(ports.session.profile().get("race", ""))
	race = race.to_lower()
	return race.contains("orc") or race.contains("troll") or race.contains("uruk") or race.contains("olog")

## MUME answered the oldest step typed ahead: a position, or a refused move.
func answered() -> void:
	if not _ahead.is_empty():
		_ahead.remove_at(0)
