# tier: fast
extends "res://tests/test_support.gd"

const DOORWAYS: Array[Vector2] = [Vector2(2.75, 3.4), Vector2(2.7, 3.4), Vector2(2.95, 3.5), Vector2(2.0, 3.65), Vector2(4.0, 4.15),
	Vector2(1.3, 3.55), Vector2(1.1, 2.6), Vector2(1.7, 3.6)]
const SIDE_MOST: float = 2.0
const TALL_MOST: float = 2.0
const DEPTH_MOST: float = 3.0

var failed: bool = false

func lands() -> Dictionary:
	return {
		"flat": func(_x: float, _z: float) -> float: return 0.0,
		"wall": func(_x: float, z: float) -> float: return 0.0 if z < 0.5 else 60.0,
		"slope": func(_x: float, z: float) -> float: return z,
	}

func run() -> void:
	for doorway: Vector2 in DOORWAYS:
		check_eq(WayInlayLook.opening_of(doorway, 0.5, false), doorway, "a rock door's opening is its own doorway %s" % doorway)
		var size: float = WayInlayLook.scale_of(doorway, 0.5, false)
		for land: String in lands():
			var face: AABB = WayInlayLook.face_of(lands()[land], doorway, size, false).get_aabb()
			var tall: float = face.size.y - WayInlayLook.SLAB_SINK
			check(face.size.x <= doorway.x + SIDE_MOST * doorway.y,
				"a rock door %s on %s land: its face %.2f wide stays within its doorway and %.1f of its height each side" % [doorway, land, face.size.x, SIDE_MOST / 2.0])
			check(tall <= TALL_MOST * doorway.y, "a rock door %s on %s land: its face %.2f tall stays within %.1f of its height" % [doorway, land, tall, TALL_MOST])
			check(face.size.z <= DEPTH_MOST * doorway.y, "a rock door %s on %s land: its face falls back %.2f, within %.1f of its height" % [doorway, land, face.size.z, DEPTH_MOST])
	var gate := Vector2(1.5, 3.05)
	check_eq(WayInlayLook.opening_of(gate, 1.0, true), WayInlayLook.OPENING, "the West-gate's opening is its picture's")
	check_eq(WayInlayLook.scale_of(gate, 1.0, true), 1.0, "the West-gate keeps its door_sizes scale")
	var flat: AABB = WayInlayLook.face_of(lands()["wall"], WayInlayLook.OPENING, 1.0, true).get_aabb()
	check(is_equal_approx(flat.size.x, WayInlayLook.FLAT.x + 2.0 * (WayInlayLook.FEATHER + WayInlayLook.WANDER)),
		"the West-gate's face keeps its width (%.2f)" % flat.size.x)
	var way: Dictionary = {"leaf": {"kind": "kit", "found_leaf": "rock", "hinge": "b", "rock_face": "a"}}
	check(TypedRead.flag(WayObject.seated_leaf(way, "b"), "turned"), "a rock door hung by the cave's room is turned to the land's face")
	check(not TypedRead.flag(WayObject.seated_leaf(way, "a"), "turned"), "a rock door hung by the land's room is not turned")
	check(not TypedRead.flag(WayObject.seated_leaf({"leaf": {"kind": "kit", "hinge": "b"}}, "b"), "turned"), "a way with no rock face is not turned")
	print("Rock door size smoke: %d doorways, %d checks" % [DOORWAYS.size(), checks_run])
	end_test(1 if failed else 0)
