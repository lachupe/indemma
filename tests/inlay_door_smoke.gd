# tier: fast
extends "res://tests/test_support.gd"

# The inlaid face (InlayDoor, MAPEDIT.77 c): a hand's `door_looks` "inlay" is a valid look, the picture's strokes make a
# mesh, its lines start faint (glow 0) and set_glow() lights them. No map (the door on the map: the off-screen look at
# 14967, MAPEDIT.77).

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(InlayDoor.LOOK in OverlaySchema.DOOR_LOOKS, "the schema takes the inlay look")
	check(MapPresentation.inlaid_door({"door_looks": {"east": "inlay"}}, MapPresentation.SIDES.find("east")), "an inlay side reads as inlaid")
	check(not MapPresentation.inlaid_door({"door_looks": {"east": "rock"}}, MapPresentation.SIDES.find("east")), "a rock door is not inlaid")
	check(OverlaySchema.DOOR_LOOK_ROCKDOOR in OverlaySchema.DOOR_LOOKS and OverlaySchema.valid_value("door_looks", {"east": "rockdoor"}), "the schema takes the pictureless rockdoor look")
	check(MapPresentation.inlaid_door({"door_looks": {"east": "rockdoor"}}, MapPresentation.SIDES.find("east")), "a rockdoor side reads as inlaid")
	var strokes: Array[PackedVector2Array] = InlayDoor.strokes()
	check(strokes.size() > 10, "the picture has its strokes")
	var mesh: ArrayMesh = InlayDoor.stroke_mesh(strokes, 1.0)
	check(mesh.get_surface_count() == 1 and mesh.get_aabb().size.y > 4.0, "the strokes make one mesh, a man's height and more tall")
	# The Doors in their opening (MAPEDIT.90 round 3): the picture split at the seam between the two leaves, every piece on
	# its own side, nothing lost along x.
	var halves: Array = InlayDoor.split_strokes(strokes)
	var sides_hold: bool = true
	var span_left: float = 0.0
	var span_right: float = 0.0
	for index: int in range(2):
		for line: PackedVector2Array in halves[index]:
			for point: Vector2 in line:
				sides_hold = sides_hold and (point.x <= 0.0001 if index == 0 else point.x >= -0.0001)
				span_left = minf(span_left, point.x)
				span_right = maxf(span_right, point.x)
	check(sides_hold and not (halves[0] as Array).is_empty() and not (halves[1] as Array).is_empty(),
		"the picture splits at the seam, each leaf's lines on its own side")
	check(is_equal_approx(span_left, -1.85) and is_equal_approx(span_right, 1.85) and InlayDoor.OPENING.x / 2.0 > 1.85,
		"the arch's whole width is kept, inside the opening: %.2f..%.2f" % [span_left, span_right])
	# The wall behind an inset way in (ModelFooting.wall_foot()): a face rising past the hold within its steep reach is found at its
	# foot; a gentle slope, or a low bank, is no wall.
	var cliff := func(z: float) -> float: return clampf((z - 3.0) * 4.0, 0.0, 12.0)
	var slope := func(z: float) -> float: return z * 0.3
	var bank := func(z: float) -> float: return clampf((z - 2.0) * 4.0, 0.0, 2.0)
	check(absf(ModelFooting.wall_foot(cliff) - 3.25) < 0.01, "a cliff behind is found at its foot: %.2f" % ModelFooting.wall_foot(cliff))
	check(is_nan(ModelFooting.wall_foot(slope)) and is_nan(ModelFooting.wall_foot(bank)), "a gentle slope or a low bank is no wall")
	# The mountain's wall round the Doors (MAPEDIT.148): up to the land's top and back into it; flat over the picture,
	# falling back into the rock toward its sides and top.
	var behind_cliff := func(_x: float, z: float) -> float: return clampf((z - 1.0) * 4.0, 0.0, 14.0)
	var reach: Vector2 = InlayDoor.face_reach(behind_cliff)
	check(is_equal_approx(reach.y, 13.7) and is_equal_approx(reach.x, 5.5),
		"the face reaches up to the land's top and back into it: %s" % reach)
	var low: Vector2 = InlayDoor.face_reach(func(_x: float, _z: float) -> float: return 0.0)
	check(low.y > InlayDoor.FLAT.y and is_equal_approx(low.x, InlayDoor.DEPTH_LEAST), "no land behind: the face keeps its flat, short: %s" % low)
	var face: ArrayMesh = InlayDoor.face_mesh(InlayDoor.FLAT.y + InlayDoor.TOP_FALL, 8.0, 6.3)
	var points: PackedVector3Array = face.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = face.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	var flat_holds: bool = true
	var facing: bool = true
	var deepest: float = 0.0
	var in_opening: bool = false
	for point: Vector3 in points:
		if absf(point.x) <= InlayDoor.FLAT.x / 2.0 and point.y <= InlayDoor.FLAT.y and absf(point.x) != InlayDoor.OPENING.x / 2.0 \
				and not is_equal_approx(point.y, 6.3):
			flat_holds = flat_holds and is_zero_approx(point.z)
			# Its shading bends only along the flat's rim, where it meets the fall back.
			if absf(point.x) <= InlayDoor.FLAT.x / 2.0 - 1.0 and point.y <= InlayDoor.FLAT.y - 1.0:
				facing = facing and normals[points.find(point)].z > 0.99
		deepest = minf(deepest, point.z)
		in_opening = in_opening or (absf(point.x) < InlayDoor.OPENING.x / 2.0 - 0.01 and point.y < 6.29)
	check(flat_holds, "the face is flat over the picture's whole size")
	check(facing, "its flat faces the room (+z), lit as the land is")
	check(is_equal_approx(deepest, -8.0) and not in_opening, "its edge falls back to the cliff, the opening left out: %.2f" % deepest)
	check(face.get_aabb().size.x >= InlayDoor.FLAT.x + 2.0 * InlayDoor.FEATHER, "the face runs on past the flat: %.2f" % face.get_aabb().size.x)
	# A hand's `door_sizes` (review round 2 of the 2026-10-31 batch): the schema takes a scale in its range only, and the face,
	# its picture and the land it asks for scale with it.
	check(OverlaySchema.valid_value("door_sizes", {"west": 0.5}) and not OverlaySchema.valid_value("door_sizes", {"west": 0.0})
		and not OverlaySchema.valid_value("door_sizes", {"up": 0.5}), "the schema takes a door's size per compass side, in its range")
	var half: ArrayMesh = InlayDoor.face_mesh((InlayDoor.FLAT.y + InlayDoor.TOP_FALL) * 0.5, 8.0, 3.15, 0.5)
	check(absf(half.get_aabb().size.x - face.get_aabb().size.x * 0.5) < 0.01, "a face of size 0.5 is half as wide: %.2f" % half.get_aabb().size.x)
	check(absf(InlayDoor.stroke_mesh(strokes, 1.0, 0.5).get_aabb().size.y - mesh.get_aabb().size.y * 0.5) < 0.1, "its picture is half as tall")
	var small_low: Vector2 = InlayDoor.face_reach(func(_x: float, _z: float) -> float: return 0.0, 0.5)
	check(is_equal_approx(small_low.y, (InlayDoor.FLAT.y + InlayDoor.TOP_FALL) * 0.5), "a small face asks half the land's height: %s" % small_low)
	var root := Node3D.new()
	var lines := MeshInstance3D.new()
	lines.name = InlayDoor.LINES_NODE
	lines.material_override = MaterialLibrary.shaded(InlayDoor.LINE_SHADER)
	root.add_child(lines)
	var start: Variant = lines.get_instance_shader_parameter("glow")
	check(start == null or is_zero_approx(float(start)), "the lines start faint")
	InlayDoor.set_glow(root, 1.0)
	check(is_equal_approx(float(lines.get_instance_shader_parameter("glow")), 1.0), "set_glow lights them")
	root.free()
	print("inlay_door_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
