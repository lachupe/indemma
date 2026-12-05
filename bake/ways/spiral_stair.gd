class_name SpiralStair
extends RefCounted


const APPLIED_NAMES: Array[String] = ["The Endless Stair"]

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
	return SpiralShape.share_at(catalogue.layout.storey_of(id))

static func lay_spots(catalogue: MapCatalogue, id: String, places: Dictionary) -> void:
	SpiralShape.lay_spots(share_of(catalogue, id), places)

static func lay_ways(catalogue: MapCatalogue, id: String, ways: Dictionary) -> void:
	var share: Dictionary = share_of(catalogue, id)
	if share.is_empty():
		return
	var first: float = 0.5 / float(share["steps"])
	for pair: Array in [["down", first], ["up", 1.0 - first]]:
		if not ways.has(pair[0]):
			continue
		var place: Dictionary = (ways[pair[0]] as Dictionary).duplicate(true)
		place["at"] = SpiralShape.on_steps(share, float(pair[1]))
		place["facing"] = SpiralShape.facing_at(share, float(pair[1]))
		place["size"] = [SpiralShape.SPIRAL_SIZE.x, SpiralShape.SPIRAL_SIZE.y]
		place["spiral"] = true
		ways[pair[0]] = place
