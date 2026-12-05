class_name SpiralStair
extends RefCounted

# A room that is a stretch of a spiral stair in a shaft (MAPEDIT.17; the user, 2026-10-25, at 38933 The Endless Stair:
# "I though the whole room will be like a fragment of the winding stair like a sector of it"). Such a room is no box
# with a floor and a stair standing in it: its floor IS its share of the stair's turn. Round 3 (the user, 2026-10-25,
# with a sketch: "we shouldn't fully replicate every degree of the stairs circle. Also, it shouldn't be that round ...
# There are some stairs, but the height change is little. And we have like 4 rooms total like that. Possibly just rotated
# design. There should be no dead space btw."): a room is a QUARTER turn round a small newel in one corner of its cell,
# a few wide wedge steps fanning from one wall round to the other and filling the square, the corner beyond their arc
# rock, a small rise. Four designs by rotation: each storey turns the design a quarter on, counterclockwise going up
# (MUME's 38235: "Slightly bending counterclockwise"), so that the newel's corner walks round the cell.
#
# The rule, from the room's words and exits (matches()): its name calls it a stair, its words say the stair spirals or
# winds, it has a way up and a way down, and at most one way along the ground (a door off the stair). In this first round
# the rule is applied to the Endless Stair's rooms alone (APPLIED_NAMES); widen APPLIED_NAMES, or clear it to apply it to
# every room matches() takes, once those rooms have been looked at.
#
# Data and questions only: the room's view builds the steps, the core and the shaft's wall (SpiralStairSteps), leaves out
# its floor, its walls and the pieces of its ways up and down, and the way bake puts its ways on the steps (lay_ways()) and RoomLayout its spots (lay_spots()).

## The rooms the rule is applied to by name in this round; empty: every room matches() takes.
const APPLIED_NAMES: Array[String] = ["The Endless Stair"]
# The words of a spiral or winding stair: "unbroken spiral of steps", "winding stair", "staircase spirals", "bending
# counterclockwise".
# (the list: data/vocab/room_words.json, "spiral_stair.WORDS")
## The turn a room (a quarter, the user's sketch), where storey 0's turn begins (radians from east, counterclockwise seen
## from above), and which way it turns going up (1 counterclockwise).
const SWEEP: float = PI * 0.5
const START: float = 0.0
const TURN: float = 1.0
## The shape, easy to adjust (units): how many steps a room has, its rise over them (the sketch: "1 m?"), the newel's
## radius, how far from the newel the steps' arc reaches (the cell's side: the arc runs corner to corner), the half side
## of the cell, and how far from the newel the people's line up the steps runs.
const STEPS: int = 5
const RISE: float = 1.2
const NEWEL: float = 0.7
const REACH: float = 16.0
const HALF: float = 8.0
const WALK: float = 8.0
## The floor a way up or down takes on its step (WayShape.size_of()): a little, so that what reads its mouth stays on the step.
const SPIRAL_SIZE := Vector2(1.0, 1.0)

## Whether the room's words and exits make it a stretch of a spiral stair (the rule, whatever APPLIED_NAMES says).
static func matches(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue == null or not catalogue.rooms.has(id):
		return false
	var name: String = str(catalogue.rooms[id].get("name", ""))
	if name.to_lower().find("stair") < 0:
		return false
	var named := WordLists.rx("spiral_stair.NAME_WORDS")
	if named.search(name) == null:
		return false
	var exits: Dictionary = catalogue.exits_of(id)
	var along: int = 0
	for direction: String in exits:
		if not MapPresentation.visible_exit(exits[direction]):
			continue
		if direction in ["north", "east", "south", "west"]:
			along += 1
	if along > 1 or not MapPresentation.visible_exit(exits.get("up", {})) or not MapPresentation.visible_exit(exits.get("down", {})):
		return false
	return WordLists.rx("spiral_stair.WORDS").search(RoomWords.joined(catalogue, id)) != null

## Whether the room is drawn as its share of a spiral stair in this round: matches() and its name is applied.
static func applies(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue == null or not catalogue.rooms.has(id):
		return false
	if not APPLIED_NAMES.is_empty() and not str(catalogue.rooms[id].get("name", "")) in APPLIED_NAMES:
		return false
	return catalogue.layout != null and matches(catalogue, id)

## The room's quarter, in its own frame (east, north from its middle): {} for a room the rule does not apply to, else
## {"pivot" (the newel's corner), "begin", "end" (radians round the newel at its foot and its head), "low", "high" (the
## treads' heights over the room's floor at its foot and its head: the floor, where its people stand, is half way),
## "steps", "newel", "reach", "half", "walk", "quarter" (which of the four rotations, 0-3)}.
static func share_of(catalogue: MapCatalogue, id: String) -> Dictionary:
	if not applies(catalogue, id):
		return {}
	var quarter: int = posmod(catalogue.layout.storey_of(id), 4)
	var begin: float = START + TURN * SWEEP * float(quarter)
	# The newel's corner: the one the quarter fans out from, its two walls at `begin` and `begin` + a quarter.
	var into: float = begin + TURN * SWEEP * 0.5
	var pivot := Vector2(-signf(snappedf(cos(into), 0.001)), -signf(snappedf(sin(into), 0.001))) * HALF
	return {"pivot": pivot, "begin": begin, "end": begin + TURN * SWEEP, "low": -RISE * 0.5, "high": RISE * 0.5,
		"steps": STEPS, "newel": NEWEL, "reach": REACH, "half": HALF, "walk": WALK, "quarter": quarter}

## A point of the share at `turn` (0 its foot, 1 its head) on the steps' middle line: [east, north, height] in the room's
## frame, as a place's "at" is written (RoomLayout.point()).
static func on_steps(share: Dictionary, turn: float) -> Array:
	var angle: float = lerpf(float(share["begin"]), float(share["end"]), turn)
	var radius: float = float(share["walk"])
	# On the tread of the step there (the n-th tread stands n+1 risers over the foot).
	var count: int = int(share["steps"])
	var step: int = clampi(floori(turn * count), 0, count - 1)
	var height: float = lerpf(float(share["low"]), float(share["high"]), float(step + 1) / count)
	var pivot: Vector2 = share["pivot"]
	return [pivot.x + cos(angle) * radius, pivot.y + sin(angle) * radius, height]

## The spots of a room of the stair, on its steps (RoomLayout.resolve()): every spot people stand on half way, on the floor's height.
static func lay_spots(catalogue: MapCatalogue, id: String, places: Dictionary) -> void:
	var share: Dictionary = share_of(catalogue, id)
	if share.is_empty():
		return
	for key: String in places.keys():
		if str(key).begins_with("spot:"):
			places[key] = {"at": on_steps(share, 0.5), "facing": facing_at(share, 0.5)}

## The ways of a room of the stair on its steps (WayRules.placed_ways(), in the bake: the way records carry them): its way down at its foot,
## its way up at its head, each facing along the steps. No way of a kind: the steps are the way, and nothing is built for it. `ways`
## "up" / "down" -> place, changed in place.
static func lay_ways(catalogue: MapCatalogue, id: String, ways: Dictionary) -> void:
	var share: Dictionary = share_of(catalogue, id)
	if share.is_empty():
		return
	# The ways on the middle of the first and the last step (their arrows over them), not at the cell's edge in the wall.
	var first: float = 0.5 / float(share["steps"])
	# Each keeps what the rules gave it (its kind of way, how it was placed: the places' contract, stairs_smoke and
	# way_placement_smoke) and is moved onto its step, its floor a step's (SPIRAL_SIZE): nothing is built for it.
	for pair: Array in [["down", first], ["up", 1.0 - first]]:
		if not ways.has(pair[0]):
			continue
		var place: Dictionary = (ways[pair[0]] as Dictionary).duplicate(true)
		place["at"] = on_steps(share, float(pair[1]))
		place["facing"] = facing_at(share, float(pair[1]))
		place["size"] = [SPIRAL_SIZE.x, SPIRAL_SIZE.y]
		place["spiral"] = true
		ways[pair[0]] = place

## The compass bearing (degrees clockwise from north) of going up the steps at `turn`.
static func facing_at(share: Dictionary, turn: float) -> float:
	var angle: float = lerpf(float(share["begin"]), float(share["end"]), turn)
	# Counterclockwise going up: the way on is a quarter turn on from the radius.
	var ahead := Vector2(-sin(angle), cos(angle)) * TURN
	return fposmod(rad_to_deg(atan2(ahead.x, ahead.y)), 360.0)
