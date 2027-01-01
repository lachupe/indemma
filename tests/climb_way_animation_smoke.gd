# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func make_anim(length: float, looping: bool) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	return anim

func make_figure(clip_specs: Dictionary) -> EntityView:
	var figure := EntityView.new()
	var player := AnimationPlayer.new()
	var library := AnimationLibrary.new()
	for name: String in clip_specs:
		var spec: Array = clip_specs[name]
		library.add_animation(name, make_anim(TypedRead.num_of(spec[0]), bool(spec[1])))
	player.add_animation_library("", library)
	figure.add_child(player)
	figure.animator = player
	root.add_child(figure)
	BodyModel.bind_clips(figure)
	return figure

func stair_checks() -> void:
	var size := WayShape.size("stairs")
	var rise := 1.2
	var plan := RoomWayPlan.new()
	plan.kind = "stairs"
	plan.material = "wood"
	plan.direction = "up"
	plan.size = size
	plan.reach = rise
	plan.rail = 1.0 / 6.0
	plan.key = "linked-flight-test"
	var down := {"way": "stairs", "facing_way": "arrow"}
	var lip := -WayShape.hole(down).position.y
	plan.anchor = {"way": "stairs", WayShape.REACH: rise, RoomWaysBuilder.FLIGHT_END: lip}
	for scale: float in [1.0, plan.rail]:
		var room := MapRoomView.new()
		room.wall_scale = scale
		room.transform = Transform3D(Basis.from_scale(Vector3(scale, 1.0, scale)), Vector3(3.0, 5.0, 4.0))
		var stairs := Node3D.new()
		room.add_child(stairs)
		room.stair_frames["up"] = stairs
		var up := {"way": "stairs", WayShape.REACH: rise}
		var route := WayShape.route(up, "up")
		check(not Walker.flight_route(room, up, room.transform, route), "An untrimmed flight stays on its own route")
		RoomWaysBuilder.hang(room, stairs, plan, null)
		check(RoomWaysBuilder.kept_shapes.has(plan.key), "Timber mesh held for reuse by the next frame")
		for turn: int in range(4):
			up["facing"] = turn * 90.0
			down["facing"] = up["facing"]
			route = WayShape.route(up, "up")
			check(Walker.flight_route(room, up, room.transform, route), "A hung flight supplies its lip even on a mesh cache hit")
			var frame := room.transform * WayShape.frame("down", down)
			frame.origin.y += rise
			var head := frame * Vector3(0, 0, -lip)
			check(route[0].is_equal_approx(head) and is_equal_approx(route[0].y - route[1].y, rise),
				"Descent begins at the actual lip and uses the full rise once")
			var mouth := frame * WayShape.mouth(down)
			var points := PackedVector3Array([route[2], route[1], route[0], frame.origin, mouth])
			check(not Walker.join_landing(down, frame, points, false) and points.size() == 5, "A partial route retains the upper centre")
			check(Walker.join_landing(down, frame, points, true) and points.size() == 4 and points[2].is_equal_approx(head)
				and points[3].is_equal_approx(mouth), "Ascent passes from the same head to the mouth without doubling back")
			var goal := frame * Vector3(size.x, 0, 0)
			var corner := Walker.landing_turn(down, frame, goal)
			check(corner.is_equal_approx(frame * Vector3(size.x, 0, WayShape.mouth(down).z)), "The turn clears the cut after rotation")
			check(not Walker.landing_turn(down, frame, head).is_finite(), "A goal over the void cannot be rescued by a bend")
			check(not Walker.landing_turn(down, frame, mouth).is_finite(), "A clear approach needs no bend")
		route = WayShape.route(up, "up")
		up["way_door"] = true
		check(not Walker.flight_route(room, up, room.transform, route), "A covered flight retains its own route")
		up.erase("way_door")
		up[WayShape.REACH] = Grid.LEVEL_HEIGHT
		route = WayShape.route(up, "up")
		check(not Walker.flight_route(room, up, room.transform, route), "A flight taller than the emergence stays partial")
		room.free()
	RoomWaysBuilder.kept_shapes.erase(plan.key)
	var view := MapRoomView.new()
	root.add_child(view)
	RoomArea.keep(view, ActiveArea.inside(Rect2(-6, -6, 12, 12), []))
	var bend := Vector3(2, 0, -3)
	var start := Vector3(0, 0, -3)
	var end := Vector3(2, 0, 0)
	check(Walker.clear_landing(view, start, bend, end), "Clear landing permits the turn")
	var boxes: Array[AABB] = [AABB(Vector3(1.8, 0.0, -2.0), Vector3(0.4, 1.0, 0.4))]
	view.set_meta(StandClear.META, [view.id, boxes])
	check(not Walker.clear_landing(view, start, bend, end), "A prop across the second segment blocks the turn")
	boxes.clear()
	check(not Walker.clear_landing(view, start, Vector3(7, 0, -3), end), "Reject a turn outside the usable room")
	view.wall_scale = plan.rail
	view.scale = Vector3(plan.rail, 1.0, plan.rail)
	boxes.append(AABB(Vector3(1.8, 0.0, -2.0) * plan.rail, Vector3(0.4, 1.0, 0.4) * plan.rail))
	check(not Walker.clear_landing(view, start * plan.rail, bend * plan.rail, end * plan.rail), "Miniature props block at miniature body height")
	view.free()

func run() -> void:
	stair_checks()
	var ground_anchor: Dictionary = {
		"way": "ladder",
		"ground_route": PackedVector3Array(),
		"ground_way": {"lo": "606", "hi": "614", "faces": [[16, 17]], "run": 20.4},
	}
	var down_spans: Array[Vector2i] = Walker.climb_spans(ground_anchor, "606", 42)
	check(down_spans == [Vector2i(24, 25)], "Ground way descending climbs only the reversed face span: %s" % [down_spans])
	var up_spans: Array[Vector2i] = Walker.climb_spans(ground_anchor, "614", 42)
	check(up_spans == [Vector2i(16, 17)], "Ground way ascending climbs only the face span: %s" % [up_spans])

	var multi_anchor: Dictionary = {
		"way": "ladder",
		"ground_route": PackedVector3Array(),
		"ground_way": {"lo": "606", "hi": "614", "faces": [[4, 6], [16, 17]], "run": 20.4},
	}
	check(Walker.climb_spans(multi_anchor, "606", 42) == [Vector2i(24, 25), Vector2i(35, 37)],
		"Multiple faces descending run in downhill order")
	check(Walker.climb_spans(multi_anchor, "614", 42) == [Vector2i(4, 6), Vector2i(16, 17)],
		"Multiple faces ascending run in uphill order")

	var gentle_anchor: Dictionary = {
		"way": "rope_ladder",
		"ground_route": PackedVector3Array(),
		"ground_way": {"lo": "1", "hi": "2", "faces": [], "run": 9.2},
	}
	check(Walker.climb_spans(gentle_anchor, "1", 20).is_empty(), "Ground way with no steep face walks instead of climbing")

	var vertical_anchor: Dictionary = {
		"way": "rope_ladder",
		"ground_route": PackedVector3Array(),
		"ground_way": {"lo": "1", "hi": "2", "faces": [], "run": 0.0},
	}
	check(Walker.climb_spans(vertical_anchor, "1", 2) == [Vector2i(0, 1)], "Pure vertical ground rope climbs its span")

	check(Walker.climb_spans({"way": "ladder"}, "1", 3) == [Vector2i(0, 1)], "Normal vertical way climbs its emerge-to-foot segment")

	var figure: EntityView = make_figure({
		"Climb_Up": [1.267, true],
		"Climb_Down": [1.267, true],
		"ClimbUp_1m": [0.667, false],
		"Walk": [0.8, true],
		"Idle": [1.0, true],
	})
	check(str(figure.clips.get("climb", "")) == "Climb_Up", "Humanoid body binds looping Climb_Up: %s" % figure.clips.get("climb", ""))
	check(str(figure.clips.get("climb_down", "")) == "Climb_Down", "Humanoid body binds looping Climb_Down: %s" % figure.clips.get("climb_down", ""))

	figure.move_path(PackedVector3Array([Vector3(0, 0, 10)]), 1.0)
	RoomWaysBuilder.climb(figure, 0.4, Vector3.FORWARD, 4.0, -2.0)
	check(figure.animator.current_animation == "Climb_Down",
		"Descending climb plays Climb_Down, not ClimbUp_1m: %s" % figure.animator.current_animation)
	check(figure.animator.speed_scale > 0.0,
		"Descending Climb_Down plays forward: %.2f" % figure.animator.speed_scale)

	RoomWaysBuilder.climb(figure, 0.4, Vector3.FORWARD, 4.0, 2.0)
	check(figure.animator.current_animation == "Climb_Up",
		"Ascending climb plays Climb_Up: %s" % figure.animator.current_animation)
	check(figure.animator.speed_scale > 0.0,
		"Ascending Climb_Up plays forward: %.2f" % figure.animator.speed_scale)

	var fallback: EntityView = make_figure({
		"ClimbUp_1m": [0.667, false],
		"Walk": [0.8, true],
		"Idle": [1.0, true],
	})
	fallback.move_path(PackedVector3Array([Vector3(0, 0, 10)]), 1.0)
	RoomWaysBuilder.climb(fallback, 0.4, Vector3.FORWARD, 4.0, -2.0)
	check(fallback.animator.current_animation == "ClimbUp_1m", "Fallback without Climb_Down uses ClimbUp_1m")
	check(fallback.animator.speed_scale < 0.0, "Fallback descending reverses ClimbUp_1m")
	check(fallback.animator.current_animation_position > 0.5,
		"Fallback reversed climb starts from the clip's end: %.3f" % fallback.animator.current_animation_position)

	figure.queue_free()
	fallback.queue_free()
	end_test(1 if failed else 0)
