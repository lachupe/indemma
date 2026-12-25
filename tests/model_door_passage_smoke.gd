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
	_entering_a_miniature_starts_in_front_of_its_doorway()
	_entering_miniature_matches_child_miniature_only()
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

func _entering_a_miniature_starts_in_front_of_its_doorway() -> void:
	var scale: float = 0.44
	var far_at := Transform3D(Basis(Vector3(-scale, 0.0, 0.0), Vector3(0.0, scale, 0.0), Vector3(0.0, 0.0, -scale)), Vector3(0.0, 0.0, 1.0))
	var into: Transform3D = Check.flipped_window(far_at)
	check(into.origin.is_equal_approx(far_at.origin), "the flipped window keeps the miniature doorway's origin")
	check(into.basis.z.normalized().is_equal_approx(Vector3.BACK), "the flipped window points into the miniature")
	check(is_equal_approx(into.basis.x.length(), scale) and is_equal_approx(into.basis.z.length(), scale),
		"the flipped window keeps the miniature's drawn scale")
	var house_back := AABB(Vector3(-3.0, 0.0, 1.96), Vector3(6.0, 3.65, 5.08))
	var none := AABB()
	var from_front: Array[Dictionary] = Check.passage_rays(into, 2.95, 0.6, scale, true)
	check((from_front[0]["from"] as Vector3).z < far_at.origin.z, "the sight ray starts in front of the miniature")
	check(_clear(from_front, house_back, none), "starting in front of the miniature does not hit the house's back")
	var cell_edge := frame(1.0, Vector3(0.0, 0.0, 8.0))
	check(not _clear(Check.passage_rays(cell_edge, 2.95, 0.6, 1.0, true), house_back, none),
		"measuring at the outer cell edge behind the miniature hits its back wall")
	var blocked_front := AABB(Vector3(-3.0, 0.0, 1.1), Vector3(6.0, 3.0, 0.1))
	check(not _clear(from_front, blocked_front, none), "a wall across the miniature's front doorway still blocks the passage")

func _entering_miniature_matches_child_miniature_only() -> void:
	var map := MapCatalogue.new()
	for id: String in ["outer", "mini_a", "mini_b", "nested", "portal_room"]:
		map.index_room({"room_id": id, "server_id": "", "name": id, "map_position_enu": [0, 0, 0], "fields": {}, "exits": {}})
	var layout := MapLayout.new(map)
	layout.frames.spaces[&"space:mini"] = {"id": "space:mini", "display": "miniature", "parent": MapLayout.WORLD}
	layout.doors.front_ways[&"space:mini"] = {"room": "outer", "dir": "south"}
	layout.frames.spaces[&"space:nested"] = {"id": "space:nested", "display": "miniature", "parent": &"space:mini"}
	layout.doors.front_ways[&"space:nested"] = {"room": "mini_a", "dir": "east"}
	layout.frames.spaces[&"space:portal"] = {"id": "space:portal", "display": "portal", "parent": MapLayout.WORLD}
	layout.doors.front_ways[&"space:portal"] = {"room": "outer", "dir": "north"}
	layout.frames.frame_of["mini_a"] = &"space:mini"
	layout.frames.frame_of["mini_b"] = &"space:mini"
	layout.frames.frame_of["nested"] = &"space:nested"
	layout.frames.frame_of["portal_room"] = &"space:portal"
	check(Check.entering_miniature(layout, "outer", "mini_a"), "stepping from world into a child miniature enters a miniature")
	check(not Check.entering_miniature(layout, "mini_a", "outer"), "leaving a miniature into its parent does not enter a miniature")
	check(not Check.entering_miniature(layout, "mini_a", "mini_b"), "moving within one miniature does not enter a miniature")
	check(not Check.entering_miniature(layout, "outer", "portal_room"), "stepping into a non-miniature portal does not enter a miniature")
	check(Check.entering_miniature(layout, "mini_a", "nested"), "stepping from a miniature into a nested child miniature enters a miniature")
	check(not Check.entering_miniature(layout, "nested", "mini_a"), "leaving a nested miniature into its parent miniature does not enter a miniature")
	check(not Check.entering_miniature(layout, "outer", ""), "an empty far room does not enter a miniature")
	var row: Dictionary = {"faces": {"a": {"room": "outer"}, "b": {"room": "mini_a"}}}
	check_eq(str(Check.other_face("outer", row).get("room", "")), "mini_a", "other_face picks the opposite face of a way")

func _clear(rays: Array[Dictionary], wall: AABB, opening: AABB) -> bool:
	for ray: Dictionary in rays:
		var from: Vector3 = ray["from"]
		var to: Vector3 = ray["to"]
		var through: Variant = wall.intersects_segment(from, to)
		if through != null and not opening.has_point(through as Vector3):
			return false
	return true
