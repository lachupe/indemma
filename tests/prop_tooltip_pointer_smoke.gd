# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func point_at(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	Input.flush_buffered_events()

func rest(tooltip: PropTooltip, camera: Camera3D, catalogue: MapCatalogue, extras: Array[Node3D]) -> bool:
	for i: int in range(3):
		await process_frame
		tooltip.update(camera, {}, catalogue, null, extras)
	return tooltip.panel.visible

func run() -> void:
	root.size = Vector2i(800, 600)
	var world := Node3D.new()
	root.add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	var mural := Node3D.new()
	mural.position = Vector3(0.0, 0.0, -5.0)
	mural.set_meta("extent", AABB(Vector3(-20.0, -20.0, -0.5), Vector3(40.0, 40.0, 1.0)))
	mural.set_meta("tooltip", "Mural")
	world.add_child(mural)
	var extras: Array[Node3D] = [mural]
	var catalogue := MapCatalogue.new()
	var tooltip := PropTooltip.new()
	tooltip.wait_seconds = 0.0
	root.add_child(tooltip)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var cover := ColorRect.new()
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	await process_frame
	var centre: Vector2 = Vector2(root.size) * 0.5
	check(not PropTooltip.pick(camera, {}, centre, extras).is_empty(), "the mural stands under the centre of the view")
	check(not PropTooltip.pick(camera, {}, Vector2.ZERO, extras).is_empty(), "and under the pointer's place at start")
	cover.visible = false
	check(not await rest(tooltip, camera, catalogue, extras), "a pointer never moved names nothing")
	cover.visible = true
	root.update_mouse_cursor_state()
	check(not await rest(tooltip, camera, catalogue, extras), "a cover shown is no move of the pointer, and hides the scene behind it")
	point_at(centre)
	check(not await rest(tooltip, camera, catalogue, extras), "a pointer moved over the cover names nothing behind it")
	cover.visible = false
	root.update_mouse_cursor_state()
	check(await rest(tooltip, camera, catalogue, extras), "the cover taken away from under the moved pointer: the world it rests on is named")
	cover.visible = true
	root.update_mouse_cursor_state()
	check(not await rest(tooltip, camera, catalogue, extras), "a cover shown under the resting pointer puts the label away")
	world.queue_free()
	tooltip.queue_free()
	layer.queue_free()
	end_test(1 if failed else 0)
