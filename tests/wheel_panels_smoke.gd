# tier: fast
extends "res://tests/test_support.gd"

# The wheel over a panel or a window stays there (FIX.23, the user's live test of 2026-10-03): a list scrolled to its
# end, or one too short to scroll, handed the notch on to the camera behind it, which zoomed. Godot passes the wheel
# through a control that stops the mouse unless the control takes it (mouse_force_pass_scroll_events), so the map's
# camera asks whether the pointer stands over such a control (OrbitRig.pointer_over_panel()) before it zooms.
#
# Checked here with the engine's own input path (Input.parse_input_event): over a window holding a list at its end, over a
# list too short to scroll, over the rows of the room card's drawn list (RoomList) with no scroll, the camera keeps its
# size; over the open world, under that list's last row (FEAT.48) and over a gap of a container that passes the mouse
# on, it still zooms. No map.
#
#   ./run.sh --headless --script tests/wheel_panels_smoke.gd

var failed: bool = false
var rig: OrbitRig

func point(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await settle(2)

func wheel(at: Vector2, down: bool = true) -> void:
	for pressed: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
		press.pressed = pressed
		press.position = root.get_final_transform() * at
		press.global_position = press.position
		Input.parse_input_event(press)
		Input.flush_buffered_events()
	await settle(2)

## Whether a notch at `at` zoomed the camera; its size is put back after.
func zooms_at(at: Vector2) -> bool:
	await point(at)
	var before: float = rig.camera.size
	await wheel(at)
	var zoomed: bool = not is_equal_approx(rig.camera.size, before)
	rig.camera.size = before
	return zoomed

func run() -> void:
	rig = OrbitRig.new()
	root.add_child(rig)
	var layer := CanvasLayer.new()
	root.add_child(layer)

	# A window holding a long list, scrolled to its end.
	var window := PanelContainer.new()
	window.position = Vector2(20, 20)
	window.size = Vector2(200, 120)
	layer.add_child(window)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(200, 120)
	window.add_child(scroll)
	var rows := VBoxContainer.new()
	scroll.add_child(rows)
	for i: int in range(40):
		var row := Button.new()
		row.text = "row %d" % i
		rows.add_child(row)
	# A list too short to scroll, straight on the layer: the scroll passes the mouse on, its rows stop it.
	var short_scroll := ScrollContainer.new()
	short_scroll.position = Vector2(260, 20)
	short_scroll.size = Vector2(160, 120)
	layer.add_child(short_scroll)
	var text := RichTextLabel.new()
	text.custom_minimum_size = Vector2(160, 120)
	text.text = "two lines\nof the transcript"
	short_scroll.add_child(text)
	# The room card's drawn list with fewer rows than its height.
	var list := RoomList.new()
	list.position = Vector2(460, 20)
	list.size = Vector2(160, 120)
	layer.add_child(list)
	list.set_rows([{"kind": &"mob", "key": 1, "name": "an orc"}])
	# A row of buttons in a container that passes the mouse on: its gaps are the world.
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_theme_constant_override("separation", 80)
	bar.position = Vector2(20, 300)
	layer.add_child(bar)
	for i: int in range(2):
		var button := Button.new()
		button.custom_minimum_size = Vector2(40, 24)
		bar.add_child(button)
	await settle(3)

	check(await zooms_at(Vector2(700, 500)), "the wheel over the open world zooms the camera")
	scroll.scroll_vertical = 100000
	await settle(2)
	var end: int = scroll.scroll_vertical
	check(end > 0, "the long list scrolled to its end (%d)" % end)
	check(not await zooms_at(Vector2(100, 80)), "the wheel over a window's list at its end does not zoom the camera")
	check(scroll.scroll_vertical == end, "the list stays at its end")
	check(not await zooms_at(Vector2(300, 60)), "the wheel over a list too short to scroll does not zoom the camera")
	check(not await zooms_at(Vector2(500, 26)), "the wheel over a row of the room card's drawn list does not zoom the camera")
	check(await zooms_at(Vector2(500, 130)), "under the last row of a room list that fits it zooms: free space is the world's (FEAT.48)")
	check(not await zooms_at(Vector2(30, 310)), "the wheel over a button of a bar does not zoom the camera")
	check(await zooms_at(Vector2(100, 310)), "the wheel over a gap of a bar that passes the mouse on zooms the camera")
	print("wheel_panels_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
