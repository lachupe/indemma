class_name SideWays
extends RefCounted


static func mark(way: Dictionary, layout: MapLayout, lo: String, hi: String, hand: String) -> void:
	if hand.is_empty() and not mapped_door(layout, lo, hi) and side_joined(layout, lo, hi):
		way["piece"] = "arrow"
		way["chosen_by"] = "side"

static func side_joined(layout: MapLayout, a: String, b: String) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var side: int = GroundWays.side_toward(layout, str(pair[0]), str(pair[1]))
		if str(pair[1]) in layout.room_table.leads(str(pair[0]), MapPresentation.SIDES[side]):
			return true
	return false

static func mapped_door(layout: MapLayout, a: String, b: String) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		for direction: String in ["up", "down"]:
			var entry: Dictionary = layout.room_table.exit_of(str(pair[0]), direction)
			if str(pair[1]) in layout.room_table.outgoing(str(pair[0]), direction) \
					and ("DOOR" in (entry.get("flags", []) as Array) or not str(entry.get("door_name", "")).is_empty()):
				return true
	return false
