# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func rig(library: AnimationLibrary, key: StringName) -> RetargetedBody:
	var body := RetargetedBody.new()
	body.player = AnimationPlayer.new()
	body.add_child(body.player)
	body.player.add_animation_library(key, library)
	root.add_child(body)
	return body

func run() -> void:
	for key: StringName in [&"", &"pack"]:
		var library := AnimationLibrary.new()
		var shared := Animation.new()
		var other := Animation.new()
		library.add_animation(&"step", shared)
		library.add_animation(&"rest", other)
		var clip: String = "step" if key == &"" else "pack/step"
		var one := rig(library, key)
		var two := rig(library, key)
		var original := RigPool.snapshot(one, "test")
		two.play(clip, false)
		one.play(clip, true)
		check_eq(one.player.get_animation(clip).loop_mode, Animation.LOOP_LINEAR, "the first player loops")
		check_eq(two.player.get_animation(clip).loop_mode, Animation.LOOP_NONE, "the second still plays once")
		check(two.player.get_animation_library(key) == library, "matching modes keep the shared library")
		check(one.player.get_animation_library(key).get_animation(&"rest") == other, "unrelated clips stay shared")
		RigPool.reset(one, original)
		check(one.player.get_animation_library(key) == library, "pool return restores the original library")
		one.free()
		two.free()
	print("animation_loop_ownership_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
