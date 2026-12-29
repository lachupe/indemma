# tier: fast
extends "res://tests/test_support.gd"

# Exercise real pointer capture on independent room/log edges and corners.
var failed: bool = false

func drag(start: Vector2, finish: Vector2) -> void:
	var transform: Transform2D = root.get_final_transform()
	var motion := InputEventMouseMotion.new()
	motion.position = transform * start
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await settle()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.position = transform * start
	press.global_position = press.position
	Input.parse_input_event(press)
	await settle()
	for step: int in range(1, 5):
		motion = InputEventMouseMotion.new()
		motion.position = transform * start.lerp(finish, step / 4.0)
		motion.global_position = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(motion)
		await settle()
	press = press.duplicate()
	press.position = transform * finish
	press.global_position = press.position
	press.pressed = false
	press.button_mask = 0
	Input.parse_input_event(press)
	await settle()

func run() -> void:
	root.size = Vector2i(1280, 800)
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	await settle()
	var saved: Array[int] = [0]
	hud.windows_resized.connect(func() -> void: saved[0] += 1)
	var room_before: Rect2 = hud.info.get_rect()
	var log_before: Rect2 = console.get_rect()
	await drag(Vector2(room_before.end.x, room_before.get_center().y), Vector2(room_before.end.x + 75, room_before.get_center().y))
	check(hud.info.size.x > room_before.size.x + 60 and console.get_rect().is_equal_approx(log_before),
		"room right edge widens only the room")
	check(hud.info.autoresize, "a horizontal drag preserves room autoresize")
	room_before = hud.info.get_rect()
	await drag(Vector2(room_before.get_center().x, room_before.end.y), Vector2(room_before.get_center().x, room_before.end.y + 85))
	check(hud.info.size.y > room_before.size.y + 70 and not hud.info.autoresize,
		"room bottom edge increases its height and selects manual sizing")
	check(console.get_rect().is_equal_approx(log_before), "room height leaves the log unchanged")
	room_before = hud.info.get_rect()
	await drag(Vector2(log_before.end.x, log_before.get_center().y), Vector2(log_before.end.x - 40, log_before.get_center().y))
	check(console.size.x < log_before.size.x - 30 and hud.info.get_rect().is_equal_approx(room_before),
		"log right edge changes only log width")
	log_before = console.get_rect()
	await drag(Vector2(log_before.end.x, log_before.position.y), Vector2(log_before.end.x + 50, log_before.position.y - 60))
	check(console.size.x > log_before.size.x + 40 and console.size.y > log_before.size.y + 50,
		"log top-right corner resizes both axes with pointer capture")
	check(absf(console.get_rect().end.y - 800) < 0.5 and hud.info.get_rect().end.y < console.position.y,
		"log stays bottom anchored and room stays clear")
	room_before = hud.info.get_rect()
	await drag(room_before.end, room_before.end - Vector2(35, 30))
	check(hud.info.size.x < room_before.size.x - 25 and hud.info.size.y < room_before.size.y - 20,
		"room bottom-right corner shrinks both axes")
	check(saved[0] == 5, "each completed edge/corner drag emits one settings update")
	await drag(Vector2(console.size.x * 0.5, console.position.y), Vector2(console.size.x * 0.5, 10))
	check(hud.info.get_rect().end.y <= console.position.y - Hud.EDGE_PAD + 0.5,
		"extreme log height keeps the room's minimum content visible")
	hud.set_panels_shown(false)
	await settle()
	check(not hud.grip.visible and not hud.log_grips[0].visible and hud.room_grips[0].visible,
		"hidden transcript hides its resize handles while room handles remain")
	hud.set_panels_shown(true)
	for viewport: Vector2 in [Vector2(1280, 720), Vector2(1280, 1053), Vector2(1920, 1080), Vector2(2560, 1080)]:
		root.size = Vector2i(viewport)
		await settle()
		hud.resize_log(Vector2(viewport.x, viewport.y * 0.6), Vector2(1, 1))
		hud.resize_room(Vector2(viewport.x, viewport.y), Vector2(1, 1))
		check(console.get_rect().end.x <= hud.bars.position.x and hud.bars.get_rect().end.x <= hud.system.position.x,
			"%s: widest log leaves room for actions and system controls" % viewport)
		check(hud.info.get_rect().end.y <= console.position.y - Hud.EDGE_PAD + 0.5
			and hud.info.position.y >= hud.frame.get_rect().end.y,
			"%s: largest room remains between avatar and log" % viewport)
	hud.resize_log(Vector2(-100, console.position.y), Vector2(1, 0))
	check(absf(console.size.x - Hud.LOG_MIN) < 0.5, "dragging a right edge past the left edge stops at minimum width")
	root.size = Vector2i(1920, 1080)
	await settle()
	hud.reader_height_share = 0.0
	hud.reader_width_share = 0.0
	hud.info.set_autoresize(true)
	hud.info.description.text = "The wide paved road continues both west and north from here. ".repeat(8)
	hud.info.description.visible = true
	hud.info.things_list.visible = true
	hud.info.things_list.custom_minimum_size.y = 260.0
	hud.layout()
	await settle()
	hud.set_view_mode("transcript")
	await settle(5)
	check(console.position.y >= hud.info.position.y + hud.info.wanted_height() and hud.info.size.y >= hud.info.wanted_height() - 0.5,
		"first opened over a long room text and many rows, the transcript covers none of it: %s %s %s" % [hud.info.get_rect(), hud.info.wanted_height(), console.get_rect()])
	hud.set_view_mode("log")
	hud.info.description.visible = false
	hud.info.things_list.visible = false
	hud.info.things_list.custom_minimum_size.y = 0.0
	root.size = Vector2i(1280, 800)
	await settle()
	var log_rect: Rect2 = console.get_rect()
	var log_kept: Array[float] = [hud.dock_share, hud.log_width_share]
	hud.set_view_mode("transcript")
	await settle()
	var full: Rect2 = console.get_rect()
	await drag(Vector2(console.size.x * 0.5, console.position.y), Vector2(console.size.x * 0.5, console.position.y + 150))
	check(hud.view_mode == "transcript" and console.expanded and console.size.y < full.size.y - 120,
		"dragging the transcript's top keeps the transcript and lowers it: %s %s" % [hud.view_mode, console.get_rect()])
	await drag(Vector2(console.get_rect().end.x, console.get_rect().get_center().y), Vector2(console.get_rect().end.x - 60, console.get_rect().get_center().y))
	check(hud.view_mode == "transcript" and console.size.x < full.size.x - 40,
		"dragging the transcript's edge keeps the transcript and narrows it: %s" % console.get_rect())
	var chosen: Rect2 = console.get_rect()
	var kept: Dictionary = hud.settings()
	hud.set_view_mode("log")
	await settle()
	hud.set_view_mode("transcript")
	await settle()
	check(console.get_rect().is_equal_approx(chosen), "the transcript comes back at the size it was dragged to")
	check(hud.dock_share == log_kept[0] and hud.log_width_share == log_kept[1], "and the Log keeps its own size")
	hud.set_view_mode("log")
	await settle()
	check(console.get_rect().is_equal_approx(log_rect), "the Log stands as it was: %s %s" % [console.get_rect(), log_rect])
	hud.set_view_mode("transcript")
	await settle()
	var again := Hud.new()
	root.add_child(again)
	var other := ConsolePanel.new()
	again.attach(other, [] as Array[Control])
	await settle()
	again.restore_settings(kept)
	await settle()
	check(is_equal_approx(again.reader_height_share, hud.reader_height_share)
		and is_equal_approx(again.reader_width_share, hud.reader_width_share) and again.reader_height_share > 0.0,
		"and the size is kept with the settings")
	again.set_view_mode("transcript")
	await settle(5)
	check(other.get_rect().size.is_equal_approx(chosen.size) and again.dock_share == log_kept[0] and again.log_width_share == log_kept[1],
		"after a restart both sizes are still apart: %s %s" % [other.get_rect(), chosen])
	again.queue_free()
	hud.set_view_mode("log")
	await settle()
	hud.set_map_large(true)
	await settle()
	check(not hud.compass.visible, "expanded map hides the separate compass")
	hud.set_map_large(false)
	await settle()
	check(hud.compass.visible, "closing the expanded map restores the compass")
	hud.queue_free()
	await settle()
	end_test(1 if failed else 0)
