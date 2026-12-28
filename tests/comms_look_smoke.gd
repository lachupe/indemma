# tier: fast
extends "res://tests/comms_pin_smoke.gd"

const GREEN: String = "\u001b[32m"
const PLAIN: String = "\u001b[0m"

func hold_ctrl(on: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_CTRL
	event.physical_keycode = KEY_CTRL
	event.pressed = on
	event.ctrl_pressed = on
	Input.parse_input_event(event)
	await settle(4)

func over(drawer: CommsDrawer) -> void:
	await pointer(drawer.log_view.get_global_rect().get_center())
	await settle(4)

func wheel(drawer: CommsDrawer, button: MouseButton, times: int) -> void:
	await over(drawer)
	for turn: int in range(times):
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = true
		event.position = root.get_final_transform() * drawer.log_view.get_global_rect().get_center()
		event.global_position = event.position
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await settle(4)

func place_of(drawer: CommsDrawer, when: String) -> void:
	var bar: VScrollBar = drawer.log_view.get_v_scroll_bar()
	print("PLACE %s: value %s max %s page %s size %s locked %s top %d at %s next %s stamped %s" % [when, bar.value, bar.max_value, bar.page, drawer.log_view.size, drawer.scroll_locked,
		drawer.top_paragraph(), drawer.log_view.get_paragraph_offset(drawer.top_paragraph()), drawer.log_view.get_paragraph_offset(drawer.top_paragraph() + 1), stamped(drawer)])

func stamped(drawer: CommsDrawer) -> bool:
	return "[code]" in drawer.log_view.text

func edge_of(drawer: CommsDrawer) -> int:
	return (drawer.get_theme_stylebox(&"panel") as StyleBoxFlat).border_width_left

func run() -> void:
	root.size = Vector2i(1280, 800)
	var app: MapExplorer = await start_app()
	var drawer: CommsDrawer = await comms_of(app)
	var feed: CommsFeed = app.readers.comms_feed
	feed.on_speech({"tag": "tell", "text": GREEN + "Elrond tells you 'Wait!'" + PLAIN})
	feed.on_speech({"tag": "narrate", "text": "\u001b[33mVarda narrates 'Good evening.'" + PLAIN})
	await settle()
	var coloured: String = drawer.log_view.text
	check(coloured.count("[color=#") >= 4 and stamped(drawer), "as shipped the lines have their time and their colours: %s" % coloured)

	app.commands.run("#comms pin on")
	WindowFrame.keep(drawer, Rect2(Vector2(700.0, 300.0), drawer.size))
	app.hud.windows.place(drawer)
	await leave(app)
	check(drawer.pinned and drawer.log_view.text == coloured, "pinned the lines keep their time and colours")
	var home: Rect2 = drawer.get_global_rect()

	await press(drawer.chip_buttons["narrate"] as Button)
	check(not feed.is_shown("narrate") and not "Varda" in drawer.log_view.text, "a channel button works while pinned")
	await leave(app)
	check((drawer.chip_buttons["narrate"] as Button).is_visible_in_tree(), "and stays in view away from the pointer")
	await press(drawer.chip_buttons["narrate"] as Button)
	check(feed.is_shown("narrate") and drawer.log_view.text == coloured, "pressed again its lines come back")

	await press(drawer.settings_button)
	check(drawer.settings_bar.is_visible_in_tree() and drawer.settings_button.button_pressed, "the gear opens the settings bar")
	check(drawer.server_button.is_visible_in_tree(), "MUME's own channel switches are reached from it")
	for part: StringName in CommsLook.SWITCHES:
		check(app.hud.comms_look.has(part) and drawer.look_buttons[part].button_pressed, "%s is on as shipped" % part)

	await press(drawer.look_buttons[&"transparent"])
	await leave(app)
	check(is_equal_approx(drawer.self_modulate.a, 1.0), "transparent off: solid away from the pointer")
	app.commands.run("#comms transparent on")
	await leave(app)
	check(is_equal_approx(drawer.self_modulate.a, HudFade.PINNED_ALPHA) and drawer.look_buttons[&"transparent"].button_pressed,
		"#comms transparent on: see-through again, and the bar shows it")

	check(edge_of(drawer) == 1, "it has its border")
	await press(drawer.look_buttons[&"border"])
	check(edge_of(drawer) == 0, "border off: none")

	check(HudStyle.ornament_kind(drawer) != UiTheme.ORNAMENT_OFF, "it has its ornaments")
	await press(drawer.look_buttons[&"ornament"])
	check(HudStyle.ornament_kind(drawer) == UiTheme.ORNAMENT_OFF and HudStyle.ornament_kind(drawer.head) == UiTheme.ORNAMENT_OFF
		and HudStyle.ornament_kind(app.hud.info) != UiTheme.ORNAMENT_OFF, "ornaments off: none on this window, the others keep theirs")

	await press(drawer.look_buttons[&"title"])
	await press(drawer.settings_button)
	await leave(app)
	check(not drawer.settings_bar.visible and not drawer.title.is_visible_in_tree() and drawer.get_global_rect().is_equal_approx(home),
		"title off: the head is away and the window keeps its place and size: %s -> %s" % [home, drawer.get_global_rect()])
	var lines: Rect2 = drawer.log_view.get_global_rect()
	var chips: Rect2 = drawer.chips_flow.get_global_rect()
	await over(drawer)
	check(drawer.title.is_visible_in_tree() and drawer.pin_button.is_visible_in_tree() and drawer.settings_button.is_visible_in_tree(),
		"under the pointer the head comes back with the pin and the gear")
	check(drawer.log_view.get_global_rect().is_equal_approx(lines) and drawer.chips_flow.get_global_rect().is_equal_approx(chips),
		"and neither the lines nor the channel buttons move")
	check(not drawer.head_flap.get_global_rect().grow(-1.0).intersects(chips) and not drawer.foot_flap.get_global_rect().grow(-1.0).intersects(lines),
		"nothing covers them")
	await press(drawer.settings_button)
	check(drawer.settings_bar.is_visible_in_tree(), "the gear works there")
	await press(drawer.settings_button)
	await drag(title_of(drawer), title_of(drawer) + Vector2(-60.0, 40.0))
	check(drawer.get_global_rect().position.is_equal_approx(home.position + Vector2(-60.0, 40.0)), "and the window moves by it: %s" % drawer.get_global_rect())

	for at: Vector2 in [Vector2(700.0, 0.0), Vector2(700.0, 800.0)]:
		WindowFrame.keep(drawer, Rect2(at, home.size))
		app.hud.windows.place(drawer)
		await leave(app)
		await over(drawer)
		var screen := Rect2(Vector2.ZERO, app.hud.screen)
		check(screen.encloses(drawer.head_flap.get_global_rect()) and screen.encloses(drawer.foot_flap.get_global_rect())
			and not drawer.head_flap.get_global_rect().grow(-1.0).intersects(drawer.foot_flap.get_global_rect()),
			"at a screen edge both stay on screen and apart: %s %s" % [drawer.head_flap.get_global_rect(), drawer.foot_flap.get_global_rect()])

	app.commands.run("#comms times never")
	await settle(4)
	check(not stamped(drawer) and "[color=#" in drawer.log_view.text, "times never: no time, the colours stay")
	await hold_ctrl(true)
	check(not stamped(drawer), "nor with Ctrl")
	await hold_ctrl(false)
	app.commands.run("#comms times ctrl")
	await settle(4)
	check(not stamped(drawer), "times ctrl: none until Ctrl is held")
	await hold_ctrl(true)
	check(stamped(drawer), "held: they show")
	await hold_ctrl(false)
	check(not stamped(drawer), "let go: they go")
	app.commands.run("#comms title sideways")
	check(not app.hud.comms_look.has(&"title"), "a wrong word changes nothing")

	for number: int in range(40):
		feed.on_speech({"tag": "say", "text": "Beren says 'Line %d of a long talk.'" % number})
	await settle(4)
	await wheel(drawer, MOUSE_BUTTON_WHEEL_UP, 4)
	check(drawer.scroll_locked, "the wheel turned up holds the reader's place")
	var top: int = drawer.top_paragraph()
	place_of(drawer, "wheeled")
	await hold_ctrl(true)
	await settle(4)
	check(stamped(drawer) and absi(drawer.top_paragraph() - top) <= 1, "Ctrl leaves the reader at their line: %d -> %d" % [top, drawer.top_paragraph()])
	place_of(drawer, "ctrl held")
	await hold_ctrl(false)
	top = drawer.top_paragraph()
	for turn: int in range(6):
		place_of(drawer, "let go %d" % turn)
		await settle(1)
	feed.on_speech({"tag": "say", "text": "Beren says 'One more line.'"})
	for turn: int in range(4):
		await settle(1)
		place_of(drawer, "new line %d" % turn)
	check(drawer.top_paragraph() == top and drawer.latest_button.text == "↓ Latest (1)",
		"a new line leaves the reader there and is counted: %d -> %d, %s" % [top, drawer.top_paragraph(), drawer.latest_button.text])
	await wheel(drawer, MOUSE_BUTTON_WHEEL_DOWN, 60)
	check(not drawer.scroll_locked and "One more line" in drawer.log_view.text and drawer.latest_button.text == "↓ Latest",
		"the wheel turned to the end shows it and follows again")

	var saved: Dictionary = JSON.parse_string(JSON.stringify(app.hud.settings()))
	drawer = null
	feed = null
	app.queue_free()
	await settle()
	app = await start_app()
	app.hud.restore_settings(saved)
	drawer = await comms_of(app)
	await leave(app)
	var look: CommsLook = app.hud.comms_look
	check(look.has(&"transparent") and not look.has(&"border") and not look.has(&"title") and not look.has(&"ornament") and look.times == &"ctrl",
		"the next start keeps every switch: %s" % look.to_settings())
	check(edge_of(drawer) == 0 and not drawer.title.is_visible_in_tree() and drawer.pinned, "and the window wears them")

	app.commands.run("#comms pin off")
	await leave(app)
	check(edge_of(drawer) == 1 and drawer.title.is_visible_in_tree() and HudStyle.ornament_kind(drawer) != UiTheme.ORNAMENT_OFF
		and drawer.reply_input.is_visible_in_tree() and drawer.log_view.size.y >= CommsDrawer.LEAST_LINES,
		"unpinned it is the plain window with everything on it")
	check(app.commands.close_dialog() and not drawer.visible, "which Close dialog closes")

	drawer = null
	look = null
	app.queue_free()
	app = null
	await settle()
	end_test(1 if failed else 0)
