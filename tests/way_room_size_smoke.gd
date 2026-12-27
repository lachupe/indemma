# tier: fast
extends "res://tests/test_support.gd"

const SIZES: Array[Vector3] = [Vector3(1.0, 1.0, 1.0), Vector3(0.5, 1.0, 1.0), Vector3(9.0, 1.0, 1.0), Vector3(1.0, 2.0, 1.0),
	Vector3(2.0, 3.0, 0.5), Vector3(1.0, 1.0, 0.5)]
const OPENING: Vector2 = Vector2(1.91, 3.4)

var failed: bool = false

func run() -> void:
	for size: Vector3 in SIZES:
		for direction: String in ["north", "east"]:
			check_way(Vector2(size.x, size.y), size.z, direction)
	end_test(1 if failed else 0)

func check_way(stretch: Vector2, scale: float, direction: String) -> void:
	var view := MapRoomView.new()
	view.scale = Vector3(stretch.x, 1.0, stretch.y)
	var holder := Node3D.new()
	holder.name = WayObject.HOLDER
	view.add_child(holder)
	var way := WayObject.new()
	way.transform = WayObject.window_transform({"dir": direction, "window": {"at": [0.0, 8.0]}}, scale)
	holder.add_child(way)
	var spot: Vector3 = way.position
	LocalSpaceRoot.unstretch_by(view, stretch, scale)
	var drawn: Basis = view.basis * way.basis
	var got := Vector2((drawn * Vector3(OPENING.x, 0.0, 0.0)).length(), (drawn * Vector3(0.0, OPENING.y, 0.0)).length())
	check(got.distance_to(OPENING * scale) < 0.001, "a %s way in a room %s at %.1f fills its opening (%s)" % [direction, stretch, scale, got])
	check(way.position.is_equal_approx(spot), "a %s way in a room %s keeps its spot" % [direction, stretch])
	view.free()
