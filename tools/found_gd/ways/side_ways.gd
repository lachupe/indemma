class_name SideWays
extends RefCounted


static func mark(way: Dictionary, layout: MapLayout, lo: String, hi: String, hand: String) -> void:
	if hand.is_empty() and not mapped_door(layout, lo, hi) and side_joined(layout, lo, hi):
		way["piece"] = "arrow"
		way["chosen_by"] = "side"

static func side_joined(layout: MapLayout, a: String, b: String) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var side: int = GroundWays.side_toward(layout, str(pair[0]), str(pair[1]))
		if str(pair[1]) in ExitRule.of_room(layout.rooms, str(pair[0]), MapPresentation.SIDES[side]):
			return true
	return false

static func mapped_ways(layout: MapLayout, a: String, b: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for pair: Array in [[a, b], [b, a]]:
		for direction: String in ["up", "down"]:
			var entry: Dictionary = (layout.rooms[str(pair[0])]["exits"] as Dictionary).get(direction, {})
			if str(pair[1]) in (entry.get("outgoing", []) as Array):
				entries.append(entry)
	return entries

static func mapped_door(layout: MapLayout, a: String, b: String) -> bool:
	for entry: Dictionary in mapped_ways(layout, a, b):
		if "DOOR" in (entry.get("flags", []) as Array) or not str(entry.get("door_name", "")).is_empty():
			return true
	return false

static func mapped_climb(layout: MapLayout, a: String, b: String) -> bool:
	for entry: Dictionary in mapped_ways(layout, a, b):
		if "CLIMB" in (entry.get("flags", []) as Array):
			return true
	return false

static func floor_step(layout: MapLayout, way: Dictionary) -> bool:
	var lo: String = str(way["lo"])
	var hi: String = str(way["hi"])
	if not str(way["piece"]) in ["steps", "path"] or way.has("beside") \
			or absf(layout.ground.stand_height(hi) - layout.ground.stand_height(lo)) <= GroundWays.FLAT:
		return false
	return GroundWays.leads(layout, lo, hi) and GroundWays.leads(layout, hi, lo) \
		and not mapped_door(layout, lo, hi) and not mapped_climb(layout, lo, hi)
