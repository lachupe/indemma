# tier: fast
extends "res://tests/test_support.gd"

const Check = preload("res://tools/model_door_check.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_full_size_stands_at_the_body()
	_miniature_measures_at_its_figure()
	_miniature_door_is_clear_at_its_figure()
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
	var rays: Array[Dictionary] = Check.passage_rays(at, 1.2, 0.6, 1.0)
	check_eq(rays.size(), Check.FIGURE_HEIGHTS.size() * Check.ACROSS.size(), "one ray per height and share")
	check(is_equal_approx(tops(rays), 2.0 + Check.FIGURE_HEIGHTS.max()), "a full-size figure's passage reaches its head")
	check(is_equal_approx(widest(rays, at.origin), 0.3), "the side rays stand a quarter of the window's width either side")
	var walking: int = rays.filter(func(r: Dictionary) -> bool: return bool(r["walk"])).size()
	check_eq(walking, Check.FIGURE_WALK_HEIGHTS.size(), "the middle column's walk heights decide walking")

func _miniature_measures_at_its_figure() -> void:
	var scale: float = 0.25
	var at := frame(scale, Vector3(3, 2, 5))
	var rays: Array[Dictionary] = Check.passage_rays(at, 1.2, 0.6, scale)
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
	var small: Array[Dictionary] = Check.passage_rays(at, 1.2, 0.6, scale)
	check(_clear(small, wall, opening), "a miniature house's own door lets its figure through")
	var full: Array[Dictionary] = Check.passage_rays(at, 1.2, 0.6, 1.0)
	check(not _clear(full, wall, opening), "the same door walls a full-size body: the passage must be measured at the room's figure")

func _clear(rays: Array[Dictionary], wall: AABB, opening: AABB) -> bool:
	for ray: Dictionary in rays:
		var from: Vector3 = ray["from"]
		var to: Vector3 = ray["to"]
		var through: Variant = wall.intersects_segment(from, to)
		if through != null and not opening.has_point(through as Vector3):
			return false
	return true
