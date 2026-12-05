class_name SpiralStair
extends RefCounted


const APPLIED_NAMES: Array[String] = ["The Endless Stair"]
const SWEEP: float = PI * 0.5
const START: float = 0.0
const TURN: float = 1.0
const STEPS: int = 5
const RISE: float = 1.2
const NEWEL: float = 0.7
const REACH: float = 16.0
const HALF: float = 8.0
const WALK: float = 8.0
const SPIRAL_SIZE := Vector2(1.0, 1.0)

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

static func applies(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue == null or not catalogue.rooms.has(id):
		return false
	if not APPLIED_NAMES.is_empty() and not str(catalogue.rooms[id].get("name", "")) in APPLIED_NAMES:
		return false
	return catalogue.layout != null and matches(catalogue, id)

static func share_of(catalogue: MapCatalogue, id: String) -> Dictionary:
	if not applies(catalogue, id):
		return {}
	var quarter: int = posmod(catalogue.layout.storey_of(id), 4)
	var begin: float = START + TURN * SWEEP * float(quarter)
	var into: float = begin + TURN * SWEEP * 0.5
	var pivot := Vector2(-signf(snappedf(cos(into), 0.001)), -signf(snappedf(sin(into), 0.001))) * HALF
	return {"pivot": pivot, "begin": begin, "end": begin + TURN * SWEEP, "low": -RISE * 0.5, "high": RISE * 0.5,
		"steps": STEPS, "newel": NEWEL, "reach": REACH, "half": HALF, "walk": WALK, "quarter": quarter}

static func on_steps(share: Dictionary, turn: float) -> Array:
	var angle: float = lerpf(float(share["begin"]), float(share["end"]), turn)
	var radius: float = float(share["walk"])
	var count: int = int(share["steps"])
	var step: int = clampi(floori(turn * count), 0, count - 1)
	var height: float = lerpf(float(share["low"]), float(share["high"]), float(step + 1) / count)
	var pivot: Vector2 = share["pivot"]
	return [pivot.x + cos(angle) * radius, pivot.y + sin(angle) * radius, height]

static func lay_spots(catalogue: MapCatalogue, id: String, places: Dictionary) -> void:
	var share: Dictionary = share_of(catalogue, id)
	if share.is_empty():
		return
	for key: String in places.keys():
		if str(key).begins_with("spot:"):
			places[key] = {"at": on_steps(share, 0.5), "facing": facing_at(share, 0.5)}

static func lay_ways(catalogue: MapCatalogue, id: String, ways: Dictionary) -> void:
	var share: Dictionary = share_of(catalogue, id)
	if share.is_empty():
		return
	var first: float = 0.5 / float(share["steps"])
	for pair: Array in [["down", first], ["up", 1.0 - first]]:
		if not ways.has(pair[0]):
			continue
		var place: Dictionary = (ways[pair[0]] as Dictionary).duplicate(true)
		place["at"] = on_steps(share, float(pair[1]))
		place["facing"] = facing_at(share, float(pair[1]))
		place["size"] = [SPIRAL_SIZE.x, SPIRAL_SIZE.y]
		place["spiral"] = true
		ways[pair[0]] = place

static func facing_at(share: Dictionary, turn: float) -> float:
	var angle: float = lerpf(float(share["begin"]), float(share["end"]), turn)
	var ahead := Vector2(-sin(angle), cos(angle)) * TURN
	return fposmod(rad_to_deg(atan2(ahead.x, ahead.y)), 360.0)
