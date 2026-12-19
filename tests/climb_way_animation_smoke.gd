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

func run() -> void:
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
