# tier: fast
extends "res://tests/test_support.gd"

# The pointer held for looking (FEAT.307, MouseLook), with no map: one state for first and third person.
# - It holds only where the view allows (`allowed`): never without, never where the view says no.
# - It says when it changes, once a change, and not when nothing changes.
# - OrbitRig turns with a mouse move and no button only while it looks; free, the same move turns nothing.
# The routing with the game's views and windows (Escape, the large map, V): tests/input_routing_smoke.gd.
#
#   ./run.sh --headless --script tests/mouse_look_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var look := MouseLook.new()
	var changes: Array[bool] = []
	look.looking_changed.connect(func(on: bool) -> void: changes.append(on))
	look.set_looking(true)
	check(not look.looking and changes.is_empty(), "with no view to ask, nothing holds the pointer")
	var allow: Array[bool] = [false]
	look.allowed = func() -> bool: return allow[0]
	look.set_looking(true)
	check(not look.looking and changes.is_empty(), "a view that does not look with the mouse never holds it")
	allow[0] = true
	look.set_looking(true)
	look.set_looking(true)
	check(look.looking and changes == [true], "a view that does holds it, said once: %s" % [changes])
	look.set_looking(false)
	check(not look.looking and changes == [true, false], "and lets it go: %s" % [changes])

	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.look = look
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(30.0, 10.0)
	var yaw: float = rig.yaw
	root.push_input(motion)
	await process_frame
	check(is_equal_approx(rig.yaw, yaw), "free, a mouse move with no button turns nothing")
	look.set_looking(true)
	root.push_input(motion)
	await process_frame
	check(not is_equal_approx(rig.yaw, yaw) and rig.pitch >= rig.least_pitch and rig.pitch <= OrbitRig.PITCH_MOST,
		"looking, it turns the camera, the tilt inside its limits: yaw %f -> %f, pitch %f" % [yaw, rig.yaw, rig.pitch])
	rig.queue_free()
	print("Mouse look smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
