# tier: fast
extends "res://tests/test_support.gd"

# The Settings window (FEAT.59; src/runtime/hud/settings_window.gd), on its own with a registry of its own: seven categories in their
# order; a tab's rows drawn from the registry's "Settings/<tab>" entries -- a check box per check, one drop-down per
# submenu of choices with its other entries as buttons, a button per item, a labelled separator a new group headed by
# its label -- each one settings row (words left, the control in one column, the key at the far right); a row does what
# its entry does and every row then shows its value; a greyed entry's row is off (a drop-down too); a page stands as a
# whole tab in place of rows; toggle() on the open tab closes, on another switches; the window takes the Workspace
# class's width within the region given, from its top, no taller than its tallest page (the UX review's ST1), one size
# whichever category shows; an entry registered after a tab was drawn is there the next time it opens.
#
#   ./run.sh --headless --script tests/settings_window_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var menu := EdgeMenu.new()
	menu.bindings = InputBindings.as_shipped()
	root.add_child(menu)
	var registry: MenuRegistry = menu.registry
	var state: Dictionary = {"walls": false, "hold": "never", "panels": true, "pressed": 0, "ready": false}
	var interface: String = SettingsWindow.PATH + "/" + SettingsWindow.INTERFACE
	registry.add_separator(interface, 0, "HUD")
	registry.add_check(&"view.hud_panels", interface, "HUD panels", func() -> void: state["panels"] = not state["panels"],
		func() -> bool: return state["panels"], 10)
	registry.add_submenu(interface, "Key hints", 20)
	for hold: String in ["1 s", "never"]:
		registry.add_radio(StringName("game.hints." + hold.replace(" ", "")), interface + "/Key hints", hold,
			func() -> void: state["hold"] = hold, func() -> bool: return state["hold"] == hold)
	registry.add(&"game.hints.reset", interface + "/Key hints", "Reset", func() -> void: state["hold"] = "1 s", 50)
	registry.add_submenu(interface, "HUD palette", 32)
	for preset: String in ["Claude", "Classic"]:
		registry.add_radio(StringName("game.palette." + preset.to_lower()), interface + "/HUD palette", preset,
			func() -> void: state["palette"] = preset, func() -> bool: return state.get("palette", "Claude") == preset)
	registry.add(&"game.palette.reset", interface + "/HUD palette", "Reset palette", func() -> void: state["palette"] = "Claude", 50)
	registry.add_submenu(interface, "Look", 35)
	for look: String in ["Plain", "Fine"]:
		registry.add_radio(StringName("game.look." + look.to_lower()), interface + "/Look", look,
			func() -> void: state["look"] = look, func() -> bool: return state.get("look", "Plain") == look) \
			.previewed(func(width: float) -> BaseButton:
				var shown := Button.new()
				shown.toggle_mode = true
				shown.text = look
				shown.custom_minimum_size.x = width
				return shown)
	registry.add(&"game.look.reset", interface + "/Look", "Reset look", func() -> void: state["look"] = "Plain", 50)
	registry.add_separator(interface, 40, "View")
	registry.add_check(&"view.large_map", interface, "Large map", func() -> void: pass, func() -> bool: return false, 50, "#window map")
	registry.add_check(&"view.walls", interface, "See-through walls", func() -> void: state["walls"] = not state["walls"],
		func() -> bool: return state["walls"], 51)
	var data: String = SettingsWindow.PATH + "/" + SettingsWindow.DATA
	registry.add(&"map.load", data, "Load map XML…", func() -> void: state["pressed"] += 1, 10).when(func() -> bool: return state["ready"])
	registry.add_submenu(data, "Shown", 20)
	for shown: String in ["Off", "All"]:
		registry.add_radio(StringName("data.shown." + shown), data + "/Shown", shown, func() -> void: state["shown"] = shown,
			func() -> bool: return state.get("shown", "Off") == shown).when(func() -> bool: return state["ready"])

	var window := SettingsWindow.new()
	window.registry = registry
	window.words_of = menu.text_of
	var area := Rect2(400, 40, 900, 500)
	var region_now: Array[Rect2] = [area]
	window.region = func() -> Rect2: return region_now[0]
	var page := Label.new()
	page.name = "GraphicsPage"
	window.add_page(SettingsWindow.GRAPHICS, page)
	var log_page := VBoxContainer.new()
	log_page.name = "LogPage"
	log_page.add_to_group(SettingsWindow.ROWS_PAGE)
	var log_picker := OptionButton.new()
	log_picker.add_item("Short")
	log_page.add_child(SettingsWindow.row("Log length", log_picker, "A note"))
	window.add_page(SettingsWindow.LOG, log_page)
	root.add_child(window)
	await process_frame

	check(not window.visible, "shut to begin with")
	var names: Array[String] = []
	for index: int in window.tabs.get_tab_count():
		names.append(window.tabs.get_tab_title(index))
	check(names == Array(SettingsWindow.TABS) and names.size() == 7, "seven categories in the rail's order: %s" % [names])
	for tab: String in SettingsWindow.RAIL_GROUPS:
		var heading: Node = window.rail.get_child(window.rail_buttons[tab].get_index() - 1)
		check(heading.name.begins_with("Group"), "the rail group %s is headed right above %s" % [SettingsWindow.RAIL_GROUPS[tab], tab])

	window.open(SettingsWindow.INTERFACE)
	await process_frame
	check(window.visible and window.current() == SettingsWindow.INTERFACE, "opens on the tab asked for")
	check(not window.tabs.tabs_visible and window.rail.visible and not window.selector.visible
		and window.rail_buttons.size() == SettingsWindow.TABS.size()
		and window.rail_buttons.values().all(func(button: Button) -> bool: return button.get_parent() == window.rail),
		"a wide window shows the category rail, not tabs")
	check(window.rail_buttons[SettingsWindow.INTERFACE].button_pressed, "the rail marks the category shown")
	var pressed_now: Array = []
	for key: String in window.rail_buttons:
		if window.rail_buttons[key].button_pressed:
			pressed_now.append(key)
	check(pressed_now == [SettingsWindow.INTERFACE], "exactly one rail category is marked at a time: %s" % [pressed_now])
	await process_frame
	var interface_rect: Rect2 = window.get_rect()
	window.rail_buttons[SettingsWindow.GAMEPLAY].pressed.emit()
	await process_frame
	await process_frame
	check(window.get_rect().is_equal_approx(interface_rect), "the window keeps its size and place across categories: %s, was %s"
		% [window.get_rect(), interface_rect])
	check(window.current() == SettingsWindow.GAMEPLAY and window.selector.selected == SettingsWindow.TABS.find(SettingsWindow.GAMEPLAY),
		"a rail button shows its category, and the selector follows")
	pressed_now.clear()
	for key: String in window.rail_buttons:
		if window.rail_buttons[key].button_pressed:
			pressed_now.append(key)
	check(pressed_now == [SettingsWindow.GAMEPLAY], "switching category clears the previous rail highlight: %s" % [pressed_now])
	window.show_category(SettingsWindow.INTERFACE)
	await process_frame
	var rect: Rect2 = window.get_rect()
	var width: float = minf(float(WindowPlace.CLASSES[&"workspace"]["most"]), area.size.x)
	check(rect.position.is_equal_approx(area.position) and is_equal_approx(rect.size.x, width)
		and rect.size.y <= area.size.y + 0.5,
		"and stands in the region it is given, from its top, at the Workspace width: %s" % rect)
	check(rect.size.y < area.size.y * 0.8, "short pages leave the rest of the region to the game: %s of %s" % [rect.size.y, area.size.y])
	region_now[0] = Rect2(400, 40, 1400, 900)
	window.place()
	check(is_equal_approx(window.size.x, WindowPlace.CLASSES[&"workspace"]["most"]),
		"a wide region does not stretch it past the class's most width: %s" % window.size)
	region_now[0] = Rect2(400, 40, 600, 300)
	window.place()
	await process_frame
	check(window.selector.visible and not window.rail.visible, "a narrow window shows the category selector instead")
	var page_scroll := window.tabs.get_node(NodePath(SettingsWindow.INTERFACE)) as ScrollContainer
	page_scroll.custom_minimum_size = Vector2.ZERO
	await process_frame
	var most: int = int(page_scroll.get_v_scroll_bar().max_value - page_scroll.get_v_scroll_bar().page)
	page_scroll.scroll_vertical = mini(40, most)
	var kept: int = page_scroll.scroll_vertical
	window.selector.select(SettingsWindow.TABS.find(SettingsWindow.DATA))
	window.selector.item_selected.emit(SettingsWindow.TABS.find(SettingsWindow.DATA))
	await process_frame
	check(window.current() == SettingsWindow.DATA, "the selector shows its category")
	window.show_category(SettingsWindow.INTERFACE)
	await process_frame
	check(page_scroll.scroll_vertical == kept, "the page kept its place: %d, was %d" % [page_scroll.scroll_vertical, kept])
	region_now[0] = Rect2(528, 40, 750, 900)
	window.place()
	await process_frame
	check(window.rail.visible and not window.selector.visible, "a 1280-wide screen's region shows the category rail")
	var cell_x: Dictionary[String, float] = {}
	for shown: Array in [[SettingsWindow.INTERFACE, &"view.walls"], [SettingsWindow.DATA, &"data.shown.Off"], [SettingsWindow.LOG, &""]]:
		window.show_category(shown[0])
		await process_frame
		await process_frame
		var control: Control = window.controls.get(shown[1]) if shown[1] != &"" else log_picker
		var at_row: SettingsWindow.Row = SettingsWindow.row_of(control)
		cell_x[shown[0]] = at_row.cell.global_position.x + at_row.cell.size.x if at_row != null else -1.0
	check(cell_x.values().all(func(x: float) -> bool: return x > 0.0 and absf(x - float(cell_x.values()[0])) < 1.0),
		"the control column ends at one x on every page: %s" % cell_x)
	window.show_category(SettingsWindow.INTERFACE)
	await process_frame
	await process_frame
	var palette_reset := window.controls.get(&"game.palette.reset") as Control
	var reset_row: SettingsWindow.Row = SettingsWindow.row_of(palette_reset)
	check(palette_reset != null and reset_row != null and palette_reset.is_visible_in_tree()
		and palette_reset.global_position.x >= reset_row.cell.global_position.x - 1.0,
		"Reset palette stands in the control column: %s, the column starts %s"
		% [palette_reset.global_position.x if palette_reset != null else -1.0, reset_row.cell.global_position.x if reset_row != null else -1.0])
	region_now[0] = area
	window.place()
	await process_frame
	var panels := window.controls.get(&"view.hud_panels") as CheckBox
	var walls := window.controls.get(&"view.walls") as CheckBox
	var large := window.controls.get(&"view.large_map") as CheckBox
	var hints := window.controls.get(&"game.hints.never") as OptionButton
	var reset := window.controls.get(&"game.hints.reset") as Button
	check(panels != null and walls != null and large != null and hints != null and reset != null, "a row for every entry of the tab")
	if panels == null or walls == null or large == null or hints == null or reset == null:
		end_test(1)
		return
	check(panels.button_pressed and not walls.button_pressed, "each check shows its value")
	check(window.controls.get(&"game.hints.1s") == hints and hints.item_count == 2 and hints.get_item_text(hints.selected) == "never",
		"the submenu's choices are one drop-down, showing the one chosen")
	var map_key: String = menu.bindings.hint("#window map")
	var large_row: SettingsWindow.Row = SettingsWindow.row_of(large)
	check(not map_key.is_empty() and large_row != null and large_row.key.text == map_key and large_row.words.text == "Large map",
		"a row shows its words and, at its right, the key bound to its command: %s" % (large_row.key.text if large_row != null else "none"))
	var plain := window.controls.get(&"game.look.plain") as BaseButton
	var fine := window.controls.get(&"game.look.fine") as BaseButton
	var look_reset := window.controls.get(&"game.look.reset") as Button
	check(plain != null and fine != null and not plain is OptionButton and plain.get_parent() == fine.get_parent()
		and SettingsWindow.row_of(plain) == SettingsWindow.row_of(fine) and plain.button_pressed and not fine.button_pressed,
		"choices that carry a preview stand side by side in their row, the one chosen pressed")
	if fine != null and plain != null:
		fine.pressed.emit()
		check(state.get("look") == "Fine" and fine.button_pressed and not plain.button_pressed, "pressing a preview chooses it")
		check(look_reset != null and SettingsWindow.row_of(look_reset) == SettingsWindow.row_of(plain)
			and SettingsWindow.row_of(plain).cell.is_ancestor_of(look_reset), "the row's other entry stands in the control column")
		look_reset.pressed.emit()
		check(plain.button_pressed and not fine.button_pressed, "and the previews follow a change made elsewhere")
	var box: Container = window._boxes[SettingsWindow.INTERFACE]
	var headings: Array[String] = []
	for column: Node in box.get_children():
		var words := column.get_node_or_null(^"GroupHeading/Words") as Label
		headings.append(words.text if words != null else "")
	check(headings == ["HUD", "VIEW"], "a labelled separator starts a group headed by it (HudStyle.group_heading()): %s" % [headings])
	check(SettingsWindow.row_of(panels).get_parent() == box.get_child(0) and SettingsWindow.row_of(walls).get_parent() == box.get_child(1),
		"each row in its group")
	await process_frame
	var ends: Array[float] = []
	for control: Control in [panels, walls, large, hints]:
		ends.append(roundf(SettingsWindow.row_of(control).cell.get_global_rect().end.x))
	check(ends.count(ends[0]) == ends.size(), "the controls stand in one column, right-aligned: %s" % [ends])
	check(box.size.x <= SettingsWindow.ROW_MOST + 0.5, "the rows' column is at most %d wide: %s" % [SettingsWindow.ROW_MOST, box.size.x])

	walls.toggled.emit(true)
	check(state["walls"] and walls.button_pressed, "a check row does what its entry does, and shows it")
	hints.item_selected.emit(0)
	check(state["hold"] == "1 s" and hints.get_item_text(hints.selected) == "1 s", "a choice picked is chosen")
	state["hold"] = "never"
	reset.pressed.emit()
	check(state["hold"] == "1 s" and hints.get_item_text(hints.selected) == "1 s", "a button does its entry, and the drop-down follows")
	state["panels"] = false
	window.refresh()
	check(not panels.button_pressed, "a value changed elsewhere is shown on refresh")

	window.toggle(SettingsWindow.DATA)
	await process_frame
	var load := window.controls.get(&"map.load") as Button
	var shown_picker := window.controls.get(&"data.shown.All") as OptionButton
	check(window.visible and window.current() == SettingsWindow.DATA and load != null and load.disabled, "a greyed entry's row is off")
	check(shown_picker != null and shown_picker.disabled, "a drop-down of greyed choices is off")
	state["ready"] = true
	window.refresh()
	check(not load.disabled and shown_picker != null and not shown_picker.disabled, "and on once it can be chosen")
	load.pressed.emit()
	check(state["pressed"] == 1, "and does its entry")

	window.open(SettingsWindow.GRAPHICS)
	await process_frame
	check(page.is_visible_in_tree() and page.get_parent() == window._boxes[SettingsWindow.GRAPHICS], "a page stands as the whole tab")
	registry.add_check(&"view.exit_lines", interface, "Exit lines", func() -> void: pass, func() -> bool: return true, 52)
	window.open(SettingsWindow.INTERFACE)
	await process_frame
	var lines := window.controls.get(&"view.exit_lines") as CheckBox
	check(lines != null and lines.button_pressed, "an entry registered later has its row")
	window.toggle(SettingsWindow.INTERFACE)
	check(not window.visible, "toggle() on the open tab closes")
	window.toggle(SettingsWindow.GAMEPLAY)
	check(window.visible and window.current() == SettingsWindow.GAMEPLAY, "and on another tab opens it")
	window.close()
	check(not window.visible, "close() closes")

	window.queue_free()
	menu.queue_free()
	await process_frame
	await process_frame
	if not failed:
		print("PASS: seven categories; settings rows drawn from the registry, in headed groups, controls in one column, keys right;"
			+ " a row does its entry and shows its value; greyed rows off; pages; toggle and close; the Workspace size")
	end_test(1 if failed else 0)
