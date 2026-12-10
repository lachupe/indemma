# tier: fast
extends "res://tests/test_support.gd"

# A way down's opening stands where the BAKE decided (FIX.518, FIX.606, FIX.795): the rules stand a way down of a room of the land where its
# plate holds its opening outline (WayRules.fit_on_plate(): the record's `opening`, RoomSpots.hole_rect() grown by WayShape.OPENING_MARGIN,
# PlateRim.HOLE_MARGIN inside the rim, PlateRim.opening_on() the one check), and the game reads the record. A made-up plate: a spot the
# plate holds is kept, one it does not is moved to the nearest that does (in its half of the room first); a plate too small holds it nowhere.

var failed: bool = false

func run() -> void:
	var radii := PackedFloat32Array()
	for k: int in range(PlateRim.BEARINGS):
		radii.append(5.0 + 1.5 * cos(TAU * k / PlateRim.BEARINGS))      # wider to the east, narrower to the west
	var plate: Dictionary = PlateRim.plate_from({"rim": Array(radii), "c": [0.05, -0.03], "middle": [0.0, 0.0]}, Vector2.ZERO)
	var hole: Dictionary = {"at": [1.5, 0.5], "facing": 180.0, "way": "hole", "size": [2.0, 2.0]}
	var outline: Rect2 = WayRules.opening_outline(hole, Vector2(1.5, 0.5))
	check(is_equal_approx(outline.size.x, 1.4 + 2.0 * WayShape.OPENING_MARGIN), "The outline is the hole and the one cut margin: %s" % outline)
	check(PlateRim.opening_on(plate, outline), "A spot the plate holds is held")
	var west: Rect2 = WayRules.opening_outline(hole, Vector2(-4.0, 0.5))
	check(not PlateRim.opening_on(plate, west), "A spot by the narrow west rim is not")
	var found: Variant = WayRules.nearest_opening(plate, west, Vector2(-4.0, 0.5), 6.5, 1.0, hole)
	check(found is Vector2 and (found as Vector2).y >= 0.0 and PlateRim.opening_on(plate, WayRules.opening_outline(hole, found as Vector2)),
		"The nearest spot that holds it, in the spot's own half: %s" % [found])
	check(found is Vector2 and WayRules.clear_at(hole, found as Vector2), "and its stairwell keeps clear of where people stand: %s" % [found])
	var crowded: Rect2 = WayRules.opening_outline(hole, Vector2(0.0, 0.0))
	var away: Variant = WayRules.nearest_opening(plate, crowded, Vector2(0.0, 0.0), 6.5, 0.0, hole)
	check(away is Vector2 and WayRules.clear_at(hole, away as Vector2), "A spot on the people moves off them: %s" % [away])
	var tiny: Array = []
	tiny.resize(PlateRim.BEARINGS)
	tiny.fill(1.0)
	var small: Dictionary = PlateRim.plate_from({"rim": tiny, "c": [0.0, 0.0]}, Vector2.ZERO)
	check(not PlateRim.opening_on(small, outline), "A tiny plate holds no opening")
	end_test(1 if failed else 0)
