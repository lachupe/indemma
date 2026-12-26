# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func figure() -> EntityView:
	var view := EntityView.new()
	view.animator = AnimationPlayer.new()
	view.add_child(view.animator)
	var clip := Animation.new()
	clip.length = 0.05
	var library := AnimationLibrary.new()
	library.add_animation(&"fall", clip)
	view.animator.add_animation_library(&"", library)
	view.action_clips["die"] = "fall"
	return view

func run() -> void:
	var detached := figure()
	detached.actions.start("die")
	root.add_child(detached)
	detached.set_process(false)
	var retired := figure()
	root.add_child(retired)
	var retained := retired.actions
	retained.start("die")
	retired.retire()
	var cancelled := figure()
	root.add_child(cancelled)
	cancelled.set_process(false)
	cancelled.actions.start("die")
	cancelled.actions.cut()
	await create_timer(0.35).timeout
	await process_frame
	check(detached.dead and detached.shown == "die", "the action started off tree finishes on its live owner")
	check(not is_instance_valid(retired), "the unpooled figure retired before timeout")
	check(retained.acting == "die", "timeout never entered the helper after its owner was freed")
	check(not cancelled.dead and cancelled.actions.acting.is_empty(), "cut still invalidates the timeout")
	detached.free()
	cancelled.free()
	print("body_action_lifetime_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
