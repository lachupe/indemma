class_name SideWays
extends RefCounted

# A way up or down between two rooms beside each other that are also joined by a compass exit across the side they share
# is that side (MAPEDIT.924: 4732 An Old Stone Wall on a Hillside's way down is 17756 Pass through the Weather Hills beside it to
# the south, whose way back is its north exit; a ramp cut into the ground ran from 4732 into 17756 with a block on it, beside
# the open side that is the real way). The land between them is the way, as for a level exit, and no piece stands on it
# (GroundWays.plan()'s piece "arrow", chosen_by "side"); a hand's kind for the way still chooses its piece.

## Marks a planned way (GroundWays.plan()) between `lo` and `hi` as its side where side_joined() holds, no hand chose a kind
## and the way is no mapped door (mapped_door()).
static func mark(way: Dictionary, layout: MapLayout, lo: String, hi: String, hand: String) -> void:
	if hand.is_empty() and not mapped_door(layout, lo, hi) and side_joined(layout, lo, hi):
		way["piece"] = "arrow"
		way["chosen_by"] = "side"

## Whether two rooms beside each other are also joined by a compass exit across the side they share: either room's exit on its
## side facing the other (GroundWays.side_toward()) leads to it.
static func side_joined(layout: MapLayout, a: String, b: String) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var side: int = GroundWays.side_toward(layout, str(pair[0]), str(pair[1]))
		if str(pair[1]) in ExitRule.of_room(layout.rooms, str(pair[0]), MapPresentation.SIDES[side]):
			return true
	return false

## Whether the way up or down between `a` and `b` is a mapped door: its exit either way carries the DOOR flag or a door's name.
## The door is part of what the map and the hand choose for the way (a hatch, a trapdoor), so the side rule never takes its piece
## away (the coordinator, 2026-11-25: presentation_smoke's stonehatch from 10 down to 8, which is also 10's west side).
static func mapped_door(layout: MapLayout, a: String, b: String) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		for direction: String in ["up", "down"]:
			var entry: Dictionary = (layout.rooms[str(pair[0])]["exits"] as Dictionary).get(direction, {})
			if str(pair[1]) in (entry.get("outgoing", []) as Array) \
					and ("DOOR" in (entry.get("flags", []) as Array) or not str(entry.get("door_name", "")).is_empty()):
				return true
	return false
