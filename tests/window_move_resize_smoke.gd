# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func pointer(point: Vector2, held: bool = false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(event)
	await settle(2)

func button(point: Vector2, pressed: bool, twice: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	event.double_click = twice
	Input.parse_input_event(event)
	await settle(2)

func drag(from: Vector2, to: Vector2) -> void:
	await pointer(from)
	await button(from, true)
	await pointer(from.lerp(to, 0.5), true)
	await pointer(to, true)
	await button(to, false)

func window() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "MoveResizeProbe"
	HudStyle.window_ground(panel, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(panel, &"compact")
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_child(HudStyle.label("A window to move", HudStyle.WINDOW_SIZE, &"title"))
	var body := ScrollContainer.new()
	body.add_to_group(HudStyle.SCROLL_BODY_GROUP)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lines := VBoxContainer.new()
	for index: int in range(40):
		lines.add_child(HudStyle.label("Line %d" % index, HudStyle.SMALL_SIZE, &"text"))
	body.add_child(lines)
	column.add_child(body)
	return panel

func run() -> void:
	root.size = Vector2i(1280, 800)
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	var saves: Array[int] = [0]
	hud.windows_resized.connect(func() -> void: saves[0] += 1)
	var panel: PanelContainer = window()
	hud.add_popup(panel)
	await settle()
	var home := Rect2(panel.global_position, panel.size)
	check(not WindowFrame.kept(panel) and WindowFrame.grips_of(panel).size() == 3,
		"a game window opens at its own place with a right, bottom and corner grip")

	var grab: Vector2 = panel.global_position + Vector2(HudStyle.WINDOW_MARGIN + 20.0, HudStyle.WINDOW_MARGIN + 8.0)
	await drag(grab, grab + Vector2(-60.0, 40.0))
	check(WindowFrame.kept(panel) and panel.global_position.is_equal_approx(home.position + Vector2(-60.0, 40.0))
		and panel.size.is_equal_approx(home.size) and saves[0] >= 1,
		"dragging the window by its title moves it, keeps its size and saves: %s -> %s" % [home, panel.get_global_rect()])

	var corner: DockGrip = WindowFrame.grips_of(panel).back()
	var at: Vector2 = corner.get_global_rect().get_center()
	await drag(at, at + Vector2(120.0, -150.0))
	var grown: Rect2 = panel.get_global_rect()
	check(grown.size.x > home.size.x + 100.0 and grown.size.y < home.size.y - 100.0,
		"the corner grip resizes the window wider and shorter: %s -> %s" % [home.size, grown.size])
	check(panel.find_children("*", "ScrollContainer", true, false)[0].get_global_rect().end.y <= grown.end.y + 0.5,
		"the window's scrolling body shrinks to the height it was given")

	at = WindowFrame.grips_of(panel).back().get_global_rect().get_center()
	await drag(at, panel.global_position + Vector2(10.0, 10.0))
	check(panel.size.x >= WindowFrame.LEAST.x and panel.size.y >= WindowFrame.LEAST.y
		and panel.size.x >= panel.get_combined_minimum_size().x - 0.5 and panel.size.y >= panel.get_combined_minimum_size().y - 0.5,
		"a window never shrinks under its least size or its content's: %s" % panel.size)

	var kept: Rect2 = panel.get_global_rect()
	panel.hide()
	await settle()
	panel.show()
	await settle()
	check(panel.get_global_rect().is_equal_approx(kept), "a closed and reopened window comes back where it was left")

	var saved: Dictionary = hud.settings()
	hud.window_rects = {}
	hud.windows.place_all()
	await settle()
	check(panel.get_global_rect().is_equal_approx(home), "without a kept place the window goes back to its own: %s" % panel.get_global_rect())
	hud.restore_settings(JSON.parse_string(JSON.stringify(saved)))
	await settle()
	check(panel.get_global_rect().is_equal_approx(kept),
		"the place and size survive the settings file (the next start): %s vs %s" % [panel.get_global_rect(), kept])

	hud.window_rects[WindowFrame.key_of(panel)] = Rect2(Vector2(5000.0, -300.0), kept.size)
	hud.windows.place_all()
	await settle()
	check(Rect2(Vector2.ZERO, hud.screen).encloses(panel.get_global_rect()),
		"a kept place off the screen (a smaller screen next time) is brought inside it: %s" % panel.get_global_rect())

	grab = panel.global_position + Vector2(HudStyle.WINDOW_MARGIN + 20.0, HudStyle.WINDOW_MARGIN + 8.0)
	await pointer(grab)
	await button(grab, true)
	await button(grab, false)
	await button(grab, true, true)
	await button(grab, false)
	check(not WindowFrame.kept(panel) and panel.get_global_rect().is_equal_approx(home),
		"double-clicking the window puts it back at its own place and size")

	var card: Rect2 = hud.room_panel_rect()
	check(card.has_area(), "Room Info is shown")
	grab = panel.global_position + Vector2(HudStyle.WINDOW_MARGIN + 20.0, HudStyle.WINDOW_MARGIN + 8.0)
	await drag(grab, card.get_center())
	check(WindowFrame.kept(panel) and panel.global_position.x < home.position.x and not panel.get_global_rect().intersects(card),
		"a window dragged at Room Info stops beside it: %s, Room Info %s" % [panel.get_global_rect(), card])
	check(WindowFrame.rect_of(panel).is_equal_approx(panel.get_global_rect()),
		"the place kept is the place shown: %s, shown %s" % [WindowFrame.rect_of(panel), panel.get_global_rect()])
	var stood: Vector2 = panel.global_position
	at = WindowFrame.grips_of(panel)[0].get_global_rect().get_center()
	await drag(at, Vector2(hud.screen.x + 120.0, at.y))
	check(panel.global_position.is_equal_approx(stood) and panel.get_global_rect().end.x <= hud.screen.x + 0.5
		and WindowFrame.rect_of(panel).is_equal_approx(panel.get_global_rect()),
		"a resize past the screen stops at its edge, keeps the corner and is kept as shown: %s, kept %s" % [panel.get_global_rect(), WindowFrame.rect_of(panel)])

	WindowFrame.forget(panel)
	await settle()
	for screen: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3840, 1080)]:
		await beside_the_column(hud, panel, screen)

	hud.queue_free()
	await settle()
	end_test(1 if failed else 0)

func head_of(panel: Control) -> Vector2:
	return panel.global_position + Vector2(HudStyle.WINDOW_MARGIN + 20.0, HudStyle.WINDOW_MARGIN + 8.0)

func beside_the_column(hud: Hud, panel: Control, screen: Vector2i) -> void:
	root.size = screen
	hud.set_toolbox_shown(true)
	await settle()
	var column: Rect2 = hud.toolbox.get_global_rect()
	check(hud.toolbox.is_visible_in_tree() and column.has_area(), "%s: the toolbox column is shown" % screen)
	var corner: StatusCorner = hud.status_corner
	var under: Array[Control] = []
	for row: Control in [corner.system, corner.modes, corner.purse_money, corner.figures, corner.selection, corner.troubles, corner.notices]:
		if row.is_visible_in_tree() and column.intersects(row.get_global_rect()):
			under.append(row)
	check(column.position.y >= hud.under_map() and column.end.y <= hud.screen.y and under.is_empty()
		and not column.intersects(hud.map_corner), "%s: the column stands whole under the minimap and over no part of the status corner: %s, map %s, under it %s"
		% [screen, column, hud.map_corner, under])
	await drag(head_of(panel), Vector2(hud.screen.x - 2.0, head_of(panel).y))
	check(WindowFrame.kept(panel) and clear_of_column(panel, column), "%s: a window dragged at the right edge stops beside the column: %s, column %s" % [screen, panel.get_global_rect(), column])
	var at: Vector2 = WindowFrame.grips_of(panel)[0].get_global_rect().get_center()
	await drag(at, Vector2(hud.screen.x - 2.0, at.y))
	check(clear_of_column(panel, column), "%s: and is not resized over it: %s" % [screen, panel.get_global_rect()])
	check(WindowPlace.window_rect(hud.window_area(), panel.size).end.x <= WindowFrame.bounds_of(panel).end.x,
		"%s: a window's own place is inside the room a moved one has" % screen)
	var cards: GroupFrames = hud.group
	check(cards.inside(hud.screen).x + cards.size.x <= column.position.x, "%s: the group cards' block stops beside it too" % screen)

	hud.set_toolbox_shown(false)
	await settle()
	await drag(head_of(panel), Vector2(hud.screen.x - 2.0, head_of(panel).y))
	check(absf(panel.get_global_rect().end.x - hud.screen.x) < 2.0, "%s: with the column hidden it reaches the edge: %s" % [screen, panel.get_global_rect()])
	var edge: Rect2 = panel.get_global_rect()
	hud.set_toolbox_shown(true)
	await settle()
	check(clear_of_column(panel, column), "%s: the column shown again moves it clear: %s" % [screen, panel.get_global_rect()])
	hud.set_toolbox_shown(false)
	await settle()
	check(panel.get_global_rect().is_equal_approx(edge), "%s: and hidden again gives it its place back: %s" % [screen, panel.get_global_rect()])

	var saved: Dictionary = JSON.parse_string(JSON.stringify(hud.settings()))
	saved["toolbox"] = true
	hud.window_rects = {}
	hud.restore_settings(saved)
	await settle()
	check(WindowFrame.kept(panel) and clear_of_column(panel, column), "%s: a place kept under the column comes back clear of it: %s" % [screen, panel.get_global_rect()])

	var details: RoomDetailsWindow = hud.info.details
	hud.info.open_details()
	await settle()
	check(details.is_visible_in_tree() and clear_of_column(details, column), "%s: Room Details opens clear of the column: %s" % [screen, details.get_global_rect()])
	hud.set_toolbox_shown(false)
	WindowFrame.keep(details, Rect2(Vector2(hud.screen.x - details.size.x, details.global_position.y), details.size))
	hud.set_toolbox_shown(true)
	await settle()
	check(clear_of_column(details, column), "%s: a moved Room Details is moved clear when the column shows: %s" % [screen, details.get_global_rect()])
	details.dismiss()
	WindowFrame.forget(details)
	WindowFrame.forget(panel)
	await settle()
	var program := DataProgramDialog.new()
	hud.add_child(program)
	program.open(DataProgramDialog.all_of(false))
	await dialog_beside_the_column(hud, program, "DataProgramDialog", screen)
	var picture := RequestPictureDialog.new()
	hud.add_child(picture)
	picture.open()
	await dialog_beside_the_column(hud, picture, "RequestPictureDialog", screen)

func framed(dialog: Window) -> Rect2:
	var border := dialog.get_theme_stylebox(&"embedded_border") as StyleBoxFlat
	var title: float = dialog.get_theme_constant(&"title_height")
	return Rect2(dialog.position, dialog.size).grow_individual(border.expand_margin_left,
		maxf(title, border.expand_margin_top), border.expand_margin_right, border.expand_margin_bottom)

func drag_dialog_right(hud: Hud, dialog: Window) -> void:
	var title: float = dialog.get_theme_constant(&"title_height")
	var grab: Vector2 = Vector2(dialog.position) + Vector2(dialog.size.x * 0.25, -title * 0.5)
	await drag(grab, Vector2(hud.screen.x - 2.0, grab.y))
	await settle()

func dialog_beside_the_column(hud: Hud, dialog: Window, tag: String, screen: Vector2i) -> void:
	await settle()
	var column: Rect2 = hud.toolbox.get_global_rect()
	var from: int = dialog.position.x
	await drag_dialog_right(hud, dialog)
	check(dialog.position.x > from and framed(dialog).end.x <= column.position.x,
		"%s: %s dragged by its title stops beside the column: %s, column %s" % [screen, tag, framed(dialog), column])
	hud.set_toolbox_shown(false)
	await settle()
	await drag_dialog_right(hud, dialog)
	check(framed(dialog).end.x > column.position.x,
		"%s: %s reaches under the hidden column: %s" % [screen, tag, framed(dialog)])
	hud.set_toolbox_shown(true)
	await settle()
	check(framed(dialog).end.x <= column.position.x,
		"%s: the column shown again moves %s clear: %s" % [screen, tag, framed(dialog)])
	dialog.queue_free()
	hud.window_rects.erase(tag)
	await settle()

func clear_of_column(panel: Control, column: Rect2) -> bool:
	var taken: Rect2 = panel.get_global_rect()
	for grip: DockGrip in WindowFrame.grips_of(panel):
		taken = taken.merge(grip.get_global_rect())
	return taken.end.x <= column.position.x

func key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)
