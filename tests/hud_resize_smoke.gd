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

func double_click(at: Vector2) -> void:
	for twice: bool in [false, true]:
		for pressed: bool in [true, false]:
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
			press.pressed = pressed
			press.double_click = twice and pressed
			press.position = root.get_final_transform() * at
			press.global_position = press.position
			Input.parse_input_event(press)
			await settle()

func room_text(hud: Hud, sentences: int) -> void:
	hud.info.show_room("A Road", "The wide paved road continues both west and north from here. ".repeat(sentences), "1")
	await settle(3)
	await create_timer(Hud.ROOM_SHRINK_WAIT + 0.3).timeout
	await settle(3)

func fits(hud: Hud, said: String) -> void:
	var gap: float = hud.console.position.y - hud.info.get_rect().end.y
	check(absf(gap - Hud.EDGE_PAD) < 1.0, "%s: the view begins right under the room info (gap %.1f): %s %s" % [said, gap, hud.info.get_rect(), hud.console.get_rect()])

func auto_sizes(size: Vector2i) -> void:
	root.size = size
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	await settle(3)
	check(hud.reader_auto and not hud.log_auto, "%s: as shipped the Transcript resizes itself, the Log does not" % size)
	hud.info.set_description_shown(true)
	await room_text(hud, 1)
	var log_rest: Vector2 = console.size
	hud.set_view_mode("transcript")
	await room_text(hud, 1)
	fits(hud, "%s short text" % size)
	var tall: float = console.size.y
	check(tall > hud.screen.y * 0.5 and not hud.info.description.scroll_active, "%s: a short text stands whole and leaves the Transcript more than half: %.0f" % [size, tall])
	await room_text(hud, 60)
	fits(hud, "%s long text" % size)
	check(console.size.y >= hud.screen.y * 0.5 - 1.0 and console.size.y < tall, "%s: a very long text leaves the Transcript half the height: %.0f" % [size, console.size.y])
	check(hud.info.description.scroll_active and hud.info.description.get_content_height() > hud.info.description.size.y
		and hud.info.size.y >= hud.info.get_combined_minimum_size().y - 0.5, "%s: and the text scrolls inside the room info" % size)
	await room_text(hud, 1)
	fits(hud, "%s short again" % size)
	check(absf(console.size.y - tall) < 1.0 and not hud.info.description.scroll_active, "%s: the Transcript takes the room back: %.0f, was %.0f" % [size, console.size.y, tall])
	var steady: Rect2 = console.get_rect()
	hud.target.visible = true
	hud.target.custom_minimum_size.x = 900.0
	hud.layout()
	await settle(2)
	check(console.get_rect().is_equal_approx(steady), "%s: the fight line does not move the Transcript: %s, was %s" % [size, console.get_rect(), steady])
	hud.target.custom_minimum_size.x = 0.0
	hud.target.visible = false
	hud.layout()
	await settle(2)
	check(console.get_rect().is_equal_approx(steady), "%s: nor does its going" % size)
	await drag(Vector2(console.size.x * 0.5, console.position.y), Vector2(console.size.x * 0.5, console.position.y + 120))
	check(not hud.reader_auto and not hud.log_auto and absf(console.size.y - steady.size.y + 120.0) < 6.0 and absf(console.size.x - steady.size.x) < 1.0,
		"%s: dragging the top edge sizes the Transcript by hand from where it stood: %s, was %s" % [size, console.get_rect(), steady])
	var by_hand: Rect2 = console.get_rect()
	await double_click(Vector2(console.size.x * 0.5, console.position.y))
	await settle(2)
	check(hud.reader_auto and not hud.log_auto and console.get_rect().is_equal_approx(steady), "%s: a double click on the edge lets it resize itself again: %s" % [size, console.get_rect()])
	hud.set_auto_sized(true, false)
	await settle(2)
	check(console.get_rect().is_equal_approx(by_hand), "%s: unticked it returns to the size chosen by hand: %s, was %s" % [size, console.get_rect(), by_hand])
	hud.set_auto_sized(true, true)
	hud.set_view_mode("log")
	await room_text(hud, 1)
	check(console.size.is_equal_approx(log_rest), "%s: the Log kept its own size: %s, was %s" % [size, console.size, log_rest])
	hud.set_auto_sized(false, true)
	await room_text(hud, 1)
	fits(hud, "%s Log on auto" % size)
	check(console.size.y > log_rest.y + 40.0, "%s: ticked, the Log takes what the room info leaves: %s" % [size, console.size])
	var log_tall: Rect2 = console.get_rect()
	await drag(Vector2(log_tall.end.x, log_tall.get_center().y), Vector2(log_tall.end.x - 30, log_tall.get_center().y))
	check(not hud.log_auto and hud.reader_auto and console.size.x < log_tall.size.x - 20.0 and absf(console.size.y - log_tall.size.y) < 1.0,
		"%s: dragging the Log's side sizes the Log by hand and keeps its height: %s" % [size, console.get_rect()])
	await double_click(Vector2(console.get_rect().end.x, console.get_rect().get_center().y))
	check(hud.log_auto and hud.reader_auto, "%s: a double click on its side lets the Log resize itself" % size)
	await drag(Vector2(hud.info.size.x * 0.5, hud.info.get_rect().end.y), Vector2(hud.info.size.x * 0.5, hud.info.get_rect().end.y + 40))
	check(not hud.info.autoresize and hud.log_auto, "%s: dragging the room's edge leaves the Log on auto" % size)
	fits(hud, "%s room by hand" % size)
	await double_click(Vector2(hud.info.size.x * 0.5, hud.info.get_rect().end.y))
	check(hud.info.autoresize, "%s: and a double click there lets the room info resize itself" % size)
	var kept: Dictionary = hud.settings()
	hud.restore_settings({"reader_width": 0.4})
	check(not hud.reader_auto and not hud.log_auto, "%s: a Transcript sized by hand before stays by hand" % size)
	hud.restore_settings(kept)
	check(hud.reader_auto and hud.log_auto, "%s: after a restart both boxes stand as they were" % size)
	hud.queue_free()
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
	check(console.position.y >= hud.info.get_rect().end.y and hud.info.size.y >= hud.info.get_combined_minimum_size().y - 0.5
		and (console.size.y >= 539.0 or hud.info.size.y <= hud.info.get_combined_minimum_size().y + 0.5),
		"first opened over a long room text and many rows, the transcript covers no room info and has half the height: %s %s %s" % [hud.info.get_rect(), hud.info.wanted_height(), console.get_rect()])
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
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(1920, 1163)]:
		await auto_sizes(size)
	end_test(1 if failed else 0)
