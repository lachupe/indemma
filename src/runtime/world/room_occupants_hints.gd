class_name RoomOccupantsHints
extends RefCounted

# Which way people come and go: MMapper's move_in and move_out elements (plain lines too), matched by name to the figures walking in or out,
# and the flee lines that make a departure a run. Moved out of room_occupants.gd as a group; the state stays on the
# RoomOccupants it is handed.

## MUME's move_in and move_out markup: someone came into the room, or left it. MMapper reads the
## direction out of the line and sends it with the element; MUME's own `dir` is taken instead
## wherever MUME states one. The line arrives separately from the Room.Chars change it
## describes, in either order, so it is matched to the figure by name, and a figure that has
## already started walking is turned round to use the right side.
static func movement_seen(occ: RoomOccupants, element: Dictionary) -> void:
	var tag: String = XmlStream.tag(element)
	if tag != "move_in" and tag != Protocol.XML_TAG_MOVE_OUT:
		return
	var direction: String = RoomOccupants.movement_direction(element)
	if direction.is_empty():
		return
	var way: String = "in" if tag == "move_in" else "out"
	var named: String = ""
	for participant: Dictionary in XmlStream.participants(element):
		if XmlStream.tag(participant) in ["character", "player", "enemy"]:
			named = RoomOccupants.match_name(AnsiText.plain(XmlStream.text(participant)))
			break
	if named.is_empty():
		# A line naming nobody -- MMapper found no name in it -- is only anyone's when exactly one
		# figure could be meant: for a departure, the one figure in the room or the one already on
		# its way out; for an arrival, the one that came in without a word. With two or more, or
		# none, it is nobody's, and dropped: taken by whichever change came next, as it once was,
		# it sent a mob out by another's door.
		named = sole_candidate(occ, way)
		if named.is_empty():
			return
	hint_seen(occ, way, named, direction)

## Someone called `named` (match_name()) came in from `direction` (`way` "in") or went out by it ("out"), however
## that was learnt (movement_seen()).
static func hint_seen(occ: RoomOccupants, way: String, named: String, direction: String) -> void:
	if way == "out":
		occ.departed.emit(named, direction, fleeing(occ, named))
	if reroute(occ, way, named, direction):
		return
	prune(occ)
	occ._hints.append({"way": way, "who": named, "direction": direction, "at": Time.get_ticks_msec()})

## The name of the one figure a nameless line about someone coming (`way` "in") or going ("out")
## can mean, or "" when it could be more than one, or nobody. An arrival's line comes after its
## Add, so the one meant is one that walked in unrouted; a departure's usually comes before its
## Remove, so it is one still in the room, or one already walking out unrouted. A rider and its
## mount are two, and a line naming neither is not guessed at.
static func sole_candidate(occ: RoomOccupants, way: String) -> String:
	occ.bring_up_to_date()
	prune(occ)
	var found: Array[String] = []
	var seen: Array[Object] = []
	for walker: Dictionary in occ._unrouted:
		if walker["way"] != way or bool(walker.get("routed", false)):
			continue
		var figure: Object = occ.views.get(int(walker["id"])) if way == "in" else walker["view"]
		if not is_instance_valid(figure) or figure in seen:
			continue
		seen.append(figure)
		found.append(str((walker["names"] as Array)[0]))
	if way == "out":
		for id: int in occ.views:
			if occ._dead.has(id) or occ.views[id] == occ.own_mount_view() or occ.views[id] in seen:
				continue
			seen.append(occ.views[id])
			found.append(RoomOccupants.who(occ.mob_of(id)))
	return found[0] if found.size() == 1 else ""

## The direction a waiting word gives for this arrival or departure, used up, or "". Only a word
## naming this figure (match_name()) is taken; a nameless one never waits here (movement_seen()).
static func take_hint(occ: RoomOccupants, way: String, mob: Dictionary) -> String:
	prune(occ)
	var named: String = RoomOccupants.who(mob)
	if named.is_empty():
		return ""
	for index: int in range(occ._hints.size() - 1, -1, -1):
		var hint: Dictionary = occ._hints[index]
		if hint["way"] == way and hint["who"] == named:
			occ._hints.remove_at(index)
			return str(hint["direction"])
	return ""

## Sends a figure that is already walking in or out, or waiting to go out (go_out()), the right way
## when the word about it came second. Returns whether one was found. A figure that has walked out
## of sight by now is passed over, and the word kept for anyone else it may mean.
static func reroute(occ: RoomOccupants, way: String, named: String, direction: String) -> bool:
	if not occ.doors.has(direction) or named.is_empty():
		return false
	prune(occ)
	for index: int in range(occ._unrouted.size() - 1, -1, -1):
		var walker: Dictionary = occ._unrouted[index]
		if walker["way"] != way or bool(walker.get("routed", false)) or not named in (walker["names"] as Array):
			continue
		if way == "in":
			var id: int = int(walker["id"])
			if not occ.views.has(id):
				occ._unrouted.remove_at(index)
				continue
			occ._unrouted.remove_at(index)
			var figure: EntityView = occ.views[id]
			if figure.fade < 0.5 and not figure.moving() and figure.has_body() and not occ._entering.has(id):
				# Already in sight where it stands (it came in with no word, RoomOccupants.arrive()): a word this late
				# does not take it back to the door to walk in again.
				return true
			occ.arrive(id, direction)
			return true
		var view: Variant = walker["view"]
		if not is_instance_valid(view):
			occ._unrouted.remove_at(index)
			continue
		occ._unrouted.remove_at(index)
		walker["routed"] = true
		var rider: Variant = walker.get("rider")
		RoomOccupantsDeparture.walk_off(occ, view as EntityView, occ.way_point(direction), rider if is_instance_valid(rider) and rider is EntityView else null)
		return true
	return false

static func prune(occ: RoomOccupants) -> void:
	var now: int = Time.get_ticks_msec()
	occ._hints = occ._hints.filter(func(hint: Dictionary) -> bool:
		return now - int(hint["at"]) <= int(RoomOccupants.HINT_SECONDS * 1000.0))
	occ._unrouted = occ._unrouted.filter(func(walker: Dictionary) -> bool:
		return now - int(walker["at"]) <= int(RoomOccupants.REROUTE_SECONDS * 1000.0))
	for named: String in occ._fleeing.keys():
		if now - occ._fleeing[named] > int(RoomOccupants.FLEE_SECONDS * 1000.0):
			occ._fleeing.erase(named)

## A flee the combat feed read (CombatFeed.flee): someone else's "X panics, and attempts to flee."
## marks X as fleeing for FLEE_SECONDS, so that X's departure is run (go_out()); a failed flee
## takes it back. The player's own is the combat director's.
static func flee_seen(occ: RoomOccupants, event: Dictionary) -> void:
	var actor: String = str(event.get("actor", ""))
	if actor.is_empty() or CombatFeed.is_you(actor):
		return
	var named: String = RoomOccupants.match_name(actor)
	if named.is_empty():
		return
	prune(occ)
	match str(event.get("phase", "")):
		"attempt", "escaped":
			occ._fleeing[named] = Time.get_ticks_msec()
		"failed":
			occ._fleeing.erase(named)

## Whether the one called `named` (match_name()) has just tried to flee.
static func fleeing(occ: RoomOccupants, named: String) -> bool:
	return occ._fleeing.has(named) and Time.get_ticks_msec() - occ._fleeing[named] <= int(RoomOccupants.FLEE_SECONDS * 1000.0)
