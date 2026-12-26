# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	var rider := EntityView.new()
	var rig := RetargetedBody.new()
	rig.source_skeleton = Skeleton3D.new()
	rig.source_skeleton.add_bone("Hips")
	rig.add_child(rig.source_skeleton)
	rider.model = rig
	rider.add_child(rig)
	rider.animator = AnimationPlayer.new()
	rig.add_child(rider.animator)
	var library := AnimationLibrary.new()
	library.add_animation(&"ride", Animation.new())
	rider.animator.add_animation_library(&"", library)
	rider.clips["ride"] = "ride"
	root.add_child(rider)
	rider.set_process(false)
	rider.saddle.hold_saddle(true)
	check(is_instance_valid(rider.saddle.lock), "the first ride takes a hold")
	for cycle: int in 3:
		rider.saddle.hold_saddle(false)
		check(rider.saddle.lock == null, "dismount clears the active hold")
		rider.saddle.hold_saddle(true)
		await process_frame
		check(is_instance_valid(rider.saddle.lock), "riding again has an active hold")
		check_eq(rig.source_skeleton.get_child_count(), 1, "only one modifier after remount %d" % cycle)
	rider.saddle.hold_saddle(false)
	await create_timer(EntityView.SADDLE_RELEASE_SECONDS + 0.1).timeout
	await process_frame
	check_eq(rig.source_skeleton.get_child_count(), 0, "a completed dismount releases the last modifier")
	rider.free()
	print("saddle_release_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
