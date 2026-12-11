# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false

func run() -> void:
	var radii := PackedFloat32Array()
	for k: int in range(PlateRim.BEARINGS):
		radii.append(5.0 + 1.5 * cos(TAU * k / PlateRim.BEARINGS))      # wider to the east, narrower to the west
	var plate: Dictionary = PlateRim.plate_from({"rim": Array(radii), "c": [0.05, -0.03], "middle": [0.0, 0.0]}, Vector2.ZERO)
	var hole: Dictionary = {"at": [1.5, 0.5], "facing": 180.0, "way": "hole", "size": [2.0, 2.0]}
	var outline: Rect2 = WayRules.opening_outline(hole, Vector2(1.5, 0.5))
	check(is_equal_approx(outline.size.x, 1.4 + 2.0 * WayShape.opening_margin()), "The outline is the hole and the one cut margin: %s" % outline)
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
