# tier: fast
extends "res://tests/test_support.gd"

const Check = preload("res://tools/model_door_check.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_full_size_stands_at_the_body()
	_miniature_measures_at_its_figure()
	_miniature_door_is_clear_at_its_figure()
	_house_put_away_walls_only_up_to_its_window()
	_a_house_is_put_away_from_outside_only()
	_house_before_the_window_is_met_at_its_front()
	_a_body_stands_in_no_way()
	_a_far_leaf_proves_no_door_at_a_house_front()
	end_test(0)

func frame(scale: float, origin: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), origin)

func tops(rays: Array[Dictionary]) -> float:
	var top: float = -INF
	for ray: Dictionary in rays:
		top = maxf(top, (ray["from"] as Vector3).y)
	return top

func widest(rays: Array[Dictionary], at: Vector3) -> float:
	var most: float = 0.0
	for ray: Dictionary in rays:
		most = maxf(most, absf((ray["from"] as Vector3).x - at.x))
	return most

func _full_size_stands_at_the_body() -> void:
	var at := frame(1.0, Vector3(3, 2, 5))
	var rays: Array[Dictionary] = Check.passage_rays(at, 1.2, 0.6, 1.0, false)
	check_eq(rays.size(), Check.FIGURE_HEIGHTS.size() * Check.ACROSS.size(), "one ray per height and share")
	check(is_equal_approx(tops(rays), 2.0 + Check.FIGURE_HEIGHTS.max()), "a full-size figure's passage reaches its head")
	check(is_equal_approx(widest(rays, at.origin), 0.3), "the side rays stand a quarter of the window's width either side")
	var walking: int = rays.filter(func(r: Dictionary) -> bool: return bool(r["walk"])).size()
	check_eq(walking, Check.FIGURE_WALK_HEIGHTS.size(), "the middle column's walk heights decide walking")

func _miniature_measures_at_its_figure() -> void:
	var scale: float = 0.25
	var at := frame(scale, Vector3(3, 2, 5))
	var rays: Array[Dictionary] = Check.passage_rays(at, 1.2, 0.6, scale, false)
	check(is_equal_approx(tops(rays), 2.0 + Check.FIGURE_HEIGHTS.max() * scale), "a miniature's passage stands at its figure's height")
	check(is_equal_approx(widest(rays, at.origin), 0.3 * scale), "a miniature window's width is drawn at its scale")
	for ray: Dictionary in rays:
		var span: float = ((ray["to"] as Vector3) - (ray["from"] as Vector3)).length()
		check(is_equal_approx(span, (0.6 + 2.0 * Check.FIGURE_REACH) * scale), "the reach and depth are drawn at the miniature's scale")

func _miniature_door_is_clear_at_its_figure() -> void:
	var scale: float = 0.25
	var at := frame(scale, Vector3.ZERO)
	var door_high: float = 2.2 * scale
	var door_half: float = 0.6 * scale
	var wall := AABB(Vector3(-2.0, 0.0, -0.05), Vector3(4.0, 10.0 * scale, 0.1))
	var opening := AABB(Vector3(-door_half, 0.0, -0.1), Vector3(2.0 * door_half, door_high, 0.2))
	var small: Array[Dictionary] = Check.passage_rays(at, 1.2, 0.6, scale, false)
	check(_clear(small, wall, opening), "a miniature house's own door lets its figure through")
	var full: Array[Dictionary] = Check.passage_rays(at, 1.2, 0.6, 1.0, false)
	check(not _clear(full, wall, opening), "the same door walls a full-size body: the passage must be measured at the room's figure")

func _house_put_away_walls_only_up_to_its_window() -> void:
	var at := frame(1.0, Vector3.ZERO)
	var none := AABB()
	var past := AABB(Vector3(-2.0, 0.0, 0.8), Vector3(4.0, 3.0, 0.1))
	check(_clear(Check.passage_rays(at, 1.2, 0.6, 1.0, true), past, none),
		"what stands past the window of a house the game puts away on entering does not wall the way from outside")
	check(not _clear(Check.passage_rays(at, 1.2, 0.6, 1.0, false), past, none),
		"what stands past the window walls a way into a house the game keeps drawn")
	var within := AABB(Vector3(-2.0, 0.0, 0.4), Vector3(4.0, 3.0, 0.1))
	check(not _clear(Check.passage_rays(at, 1.2, 0.6, 1.0, true), within, none),
		"what stands inside the window walls the way even into a house the game puts away")

func _a_house_is_put_away_from_outside_only() -> void:
	var roof := MapRoof.new()
	roof.rooms = ["inside"]
	check(not Check.puts_away(roof, "outside", "inside"), "a roof with no house model is not put away")
	roof.set_meta("turf_model", "House")
	check(Check.puts_away(roof, "outside", "inside"), "a house model the game hides on entering is put away past the way from outside")
	check(not Check.puts_away(roof, "inside", "outside"), "from inside the house nothing past the way is put away")
	roof.drawn_with = PackedStringArray(["outside"])
	check(not Check.puts_away(roof, "outside", "inside"), "a way between two rooms of one house runs through no put-away model")
	roof.drawn_with = PackedStringArray()
	roof.keeps_inside = true
	check(not Check.puts_away(roof, "outside", "inside"), "a house model the game keeps drawn inside is not put away")
	roof.free()

func _house_before_the_window_is_met_at_its_front() -> void:
	var window := Transform3D(Basis.IDENTITY, Vector3(3.0, 2.0, 8.0))
	var at: Transform3D = Check.at_front(window, Vector3(0.0, 0.0, 1.0))
	check(at.origin.is_equal_approx(Vector3(3.0, 2.0, 1.0)), "the window is met at the house's front, along the way only: %s" % at.origin)
	var none := AABB()
	var house := AABB(Vector3(0.0, 2.0, 1.1), Vector3(6.0, 3.0, 6.0))
	check(_clear(Check.passage_rays(at, 1.2, 0.0, 1.0, true), house, none), "the house itself does not wall the way up to its front")
	var before := AABB(Vector3(0.0, 2.0, 0.4), Vector3(6.0, 3.0, 0.1))
	check(not _clear(Check.passage_rays(at, 1.2, 0.0, 1.0, true), before, none), "what stands before the house's front walls the way")

func _a_body_stands_in_no_way() -> void:
	var body := EntityView.new()
	var rig := Node3D.new()
	var skin := MeshInstance3D.new()
	body.add_child(rig)
	rig.add_child(skin)
	var wall := MeshInstance3D.new()
	check(Check.of_a_body(skin), "a character's mesh is no wall across the way")
	check(not Check.of_a_body(wall), "any other mesh is measured")
	body.free()
	wall.free()

func _face(room: String, leaves: int, fronted: bool) -> Dictionary:
	var seen: Dictionary = {"room": room, "drawn": true, "walk": true, "stoppers": [], "leaves": leaves, "moved": leaves}
	if fronted:
		seen["measured"] = "measured to the house front"
	return seen

func _a_far_leaf_proves_no_door_at_a_house_front() -> void:
	var far_only: Dictionary = Check.verdict({"a": _face("2224", 0, true), "b": _face("2227", 1, false)})
	check(not bool(far_only["pass"]), "a leaf on the far face alone proves no door at a house's front")
	check(bool(far_only.get("unproven", false)), "such a way is counted apart from the failed ones")
	check(str(far_only["why"]).contains("a 2224 measured to the house front, door not proven"), "the way says why: %s" % far_only["why"])
	var own: Dictionary = Check.verdict({"a": _face("2224", 1, true), "b": _face("2227", 0, false)})
	check(bool(own["pass"]), "a leaf of its own proves the door of a face measured to the house front")
	check(str(own["why"]).contains("a 2224 measured to the house front"), "a face measured to the house front says so: %s" % own["why"])
	var no_house: Dictionary = Check.verdict({"a": _face("2224", 0, false), "b": _face("2227", 1, false)})
	check(bool(no_house["pass"]), "with no house before it, the far face's leaf is the way's door")

func _clear(rays: Array[Dictionary], wall: AABB, opening: AABB) -> bool:
	for ray: Dictionary in rays:
		var from: Vector3 = ray["from"]
		var to: Vector3 = ray["to"]
		var through: Variant = wall.intersects_segment(from, to)
		if through != null and not opening.has_point(through as Vector3):
			return false
	return true
