# tier: fast
extends "res://tests/test_support.gd"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var pieces: Array[Dictionary] = [{"rect": Rect2(-8, -8, 16, 16), "sides": ["bank", "bank", "bank", "front"]}]
	var required := ["Door", "Stonework", "Turf", "Front"]
	for part: Array in Smial.build(pieces, Vector3.BACK * (8.0 + Smial.FACE_OUT), Vector3.BACK, {}, "porch"):
		if part[2] in required:
			var mat := part[1] as ShaderMaterial
			check(mat != null and mat.get_shader_parameter("normal_rough") != null and mat.get_shader_parameter("albedo_height") != null,
					"full material maps on " + str(part[2]))
			required.erase(part[2])
	check(required.is_empty(), "complete entrance")
	for kind: String in ["air", "east", "high", "saddle", "slope", "planks", "tower"]:
		var view := MapRoomView.new()
		view.roof_walk = kind
		view.id = kind
		root.add_child(view)
		RoofWalk.build(view)
		var field := GroundField.new(null, null, {kind: view})
		if kind == "air":
			check(view.get_child_count() == 0, "fall has no platform")
			check(field.level_room(Vector3.ZERO) == null, "fall has no footing")
		else:
			check(view.has_node("RoofWalk"), "visible walk " + kind)
			for n: int in range(-15, 16):
				var point := Vector3(0, 0, n * 0.5)
				var y := RoofWalk.height(kind, point)
				var sample := field.surface(0, point.z, y, false)
				check(is_equal_approx(TypedRead.num(sample, "ground_y"), y), "footing " + kind)
				check(TypedRead.text(sample, "room") == kind, "owner " + kind)
			if kind == "saddle":
				check(field.level_room(Vector3.RIGHT * Grid.SIZE) == view, "crossing supports a walk")
				check(field.level_room(Vector3(Grid.SIZE, 0, 1)) == null, "street is open beside the beams")
			if kind == "tower":
				check(field.level_room(Vector3(7, 0, 7)) == null, "no square tower corners")
		view.free()
	for pair: Array in [["slope", "planks", Vector3.RIGHT], ["slope", "high", Vector3.FORWARD],
			["high", "saddle", Vector3.RIGHT], ["planks", "saddle", Vector3.FORWARD],
			["saddle", "east", Vector3.RIGHT * 2], ["east", "tower", Vector3.FORWARD]]:
		var target: Vector3 = (pair[2] as Vector3) * Grid.SIZE
		if pair[1] == "tower":
			target.y += Grid.LEVEL_HEIGHT
		var forward := RoofWalk.route(str(pair[0]), str(pair[1]), Vector3.ZERO, target)
		var back := RoofWalk.route(str(pair[1]), str(pair[0]), target, Vector3.ZERO)
		check(forward.size() == 33 and back.size() == 33, "route both ways")
		for i: int in range(32):
			check(forward[i].is_equal_approx(back[31 - i]), "same support on return")
		check(is_equal_approx(forward[-1].y, target.y + RoofWalk.height(str(pair[1]), Vector3.ZERO)), "land on roof")
	check(RoofWalk.route("tower", "air", Vector3.ZERO, Vector3.RIGHT * Grid.SIZE).is_empty(), "never walk on air")
	end_test()
