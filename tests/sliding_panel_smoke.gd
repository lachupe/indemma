# tier: fast
extends "res://tests/test_support.gd"

const PANEL: Dictionary = {"side": 2.2, "bevel": 0.033, "thick": 0.12, "top": -1.311, "travel": 2.26}
const TOPS: Dictionary[String, float] = {"down": -1.311, "up": 7.289}
const SPOT: Array[float] = [4.0, 4.0]
const SEAT_HALF: float = 1.11

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for direction: String in TOPS:
		hangs_on_the_bed(direction)
	without_its_record()
	end_test(0)

func view_with(direction: String, anchor: Dictionary) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.anchors["exit:" + direction] = anchor
	var hatch := Node3D.new()
	hatch.name = RoomExits.HATCH + direction
	view.add_child(hatch)
	hatch.transform = Transform3D(Basis(Vector3.UP, PI / 2.0 if direction == "down" else -PI / 2.0), Vector3(3.0, 0.6, -4.0))
	RoomExits.hang_panel(view, hatch, anchor)
	return view

func hangs_on_the_bed(direction: String) -> void:
	var panel: Dictionary = PANEL.merged({"top": TOPS[direction]}, true)
	var view: MapRoomView = view_with(direction, {"at": SPOT, "panel": panel})
	var leaves: Array[MeshInstance3D] = WayLid.door_leaves(view, direction)
	check(leaves.size() == 1 and view.find_children("*", "MeshInstance3D", true, false).size() == 1,
		"the way %s has one leaf and no rail, strap, ring or marker (%d)" % [direction, leaves.size()])
	if leaves.size() == 1:
		shaped(leaves[0])
		moves_east(view, direction, leaves[0])
	view.free()

func shaped(leaf: MeshInstance3D) -> void:
	var box: AABB = leaf.mesh.get_aabb()
	check(box.size.is_equal_approx(Vector3(2.2, 0.12, 2.2)) and is_zero_approx(box.end.y), "the leaf is 2.20 square and 0.12 thick, its face at its top: %s" % box)
	var face: AABB = flat_part(leaf.mesh, 0)
	check(is_equal_approx(face.size.x, 2.2 - 2.0 * 0.033) and is_zero_approx(face.size.y), "its flat face ends 0.033 in from its edge: %s" % face)
	var edge: AABB = flat_part(leaf.mesh, 1)
	check(is_equal_approx(edge.size.y, 0.033), "its bevel is 0.033 high: %s" % edge)
	var colours: Array[String] = ["a4bed6", "b1c2ce", "384752"]
	for surface: int in colours.size():
		var paint := leaf.get_surface_override_material(surface) as StandardMaterial3D
		check(paint != null and paint.albedo_color.to_html(false) == colours[surface] and is_equal_approx(paint.roughness, 0.5) and is_equal_approx(paint.metallic, 0.5),
			"surface %d is the satin metal %s" % [surface, colours[surface]])

func flat_part(mesh: Mesh, surface: int) -> AABB:
	var points: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
	var box := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	return box

func moves_east(view: MapRoomView, direction: String, leaf: MeshInstance3D) -> void:
	var shut: Vector3 = leaf.global_position
	check(shut.is_equal_approx(Vector3(SPOT[0], TOPS[direction], -SPOT[1])), "shut, the leaf lies on the bed over the way %s: %s" % [direction, shut])
	check(leaf.global_transform.basis.is_equal_approx(Basis.IDENTITY), "it lies square to the world whatever way the hatch is turned")
	for away: bool in [false, true]:
		WayLid.set_door_open(view, direction, true, false, away)
		var moved: Vector3 = leaf.global_position - shut
		check(moved.is_equal_approx(Vector3.RIGHT * 2.26), "open, it stands 2.26 east and no higher (away %s): %s" % [away, moved])
		check(leaf.global_position.x - 1.1 > SPOT[0] + SEAT_HALF, "its last edge is behind the rebate's east wall")
		WayLid.set_door_open(view, direction, false, false, away)
		check(leaf.global_position.is_equal_approx(shut), "and it comes back shut")

func without_its_record() -> void:
	var view: MapRoomView = view_with("down", {"at": SPOT})
	check(WayLid.door_leaves(view, "down").is_empty(), "a map baked before the panel's place hangs no leaf anywhere else")
	view.free()
