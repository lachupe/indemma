# tier: fast
extends "res://tests/test_support.gd"

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const PROFILE_STORE = preload("res://src/runtime/profile/profile_store.gd")

var test_root: String = "user://hud-track2-%d" % OS.get_process_id()
var app: MapExplorer
var hud: Hud
var link: OfflineLink
var failed: bool = false

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = SIZES[0]
	app = (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = test_root.path_join("config")
	root.add_child(app)
	await settle(4)
	hud = app.hud
	hud.gate.set_in_game(true)
	app.contexts.session.gate.playing_source = func() -> bool: return true
	app.remote_echo = true
	hud.set_panels_shown(true)
	await settle(3)

	await prompt()
	await safe_layout()
	await resize_and_reload()
	app.queue_free()
	await settle(3)
	IoQueue.flush_shared()
	remove_tree(test_root)
	if not failed:
		print("PASS: prompt input, protected dialog area, group placement and profile minimap resize")
	end_test(1 if failed else 0)

func prompt() -> void:
	for symbol: String in ["*", "!", "o", ")"]:
		link.feed([[Protocol.CHAR_VITALS, {"light": symbol, "climb": null, "swim": false}]])
		await settle(1)
		check(app.console.prompt_light.visible and app.console.prompt_light.text == symbol,
			"the prompt updates its light glyph through Char.Vitals: %s" % symbol)
	app.weather.clear()
	check(not app.console.prompt_light.visible, "clearing the session clears the light glyph")
	link.feed([[Protocol.CHAR_VITALS, {"light": "!", "climb": null, "swim": false, "position": "standing"}]])
	await settle(3)
	var input_rect: Rect2 = app.console.input.get_global_rect()
	var light_rect: Rect2 = app.console.prompt_light.get_global_rect()
	var modes_rect: Rect2 = hud.modes.get_global_rect()
	var gear_rect: Rect2 = app.console.gear.get_global_rect()
	check(hud.modes.get_parent() == app.console.flags_slot and hud.modes.is_visible_in_tree()
		and light_rect.end.x <= modes_rect.position.x and modes_rect.end.x <= input_rect.position.x
		and input_rect.end.x <= gear_rect.position.x, "light, modes, command entry and gear share the prompt row in order")
	var sent: int = link.sent.size()
	await click(hud.modes.buttons["C"])
	await click(hud.modes.buttons["W"])
	check(link.sent.slice(sent) == ["climb", "swim"], "clicking the prompt letters sends one command for each")
	await click(app.console.gear)
	var dialog: LogSettingsDialog = app.session_controller.log_settings
	check(dialog.settings_popup.visible and not dialog.visible and (app.main_menu.settings == null or not app.main_menu.settings.visible),
		"clicking the prompt gear opens only quick options")
	var popup_area := Rect2(Vector2(dialog.settings_popup.position), Vector2(dialog.settings_popup.size))
	check(app.console.get_viewport_rect().encloses(popup_area) and not gear_rect.intersects(popup_area),
		"the popover fits beside the gear at the screen edge: %s" % popup_area)
	dialog.more_button.pressed.emit()
	await settle(2)
	check(dialog.is_visible_in_tree() and not dialog.settings_popup.visible, "More settings opens Log & Transcript")
	check(DialogStack.close_top(self) and not dialog.visible,
		"Close dialog dismisses Log & Transcript")
	app.commands.engine.set_var("door", "iron gate north")
	await settle(2)
	check(hud.variables.door_value.text == "door: n · iron gate", "Stats shows the explicit door selected by the player's bindings")
	app.commands.engine.vars.erase("door")

func safe_layout() -> void:
	hud.info.show_room("Bree Gate", "")
	link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you"}, {"id": 2, "name": "Sam", "type": "ally"}]]])
	await settle(3)
	for resolution: Vector2i in SIZES:
		root.size = resolution
		await settle(3)
		var log: LogSettingsDialog = app.session_controller.log_settings
		var settings: SettingsWindow = app.main_menu.ensure_settings()
		log.open()
		settings.open(SettingsWindow.INTERFACE)
		await settle(4)
		var room: Rect2 = hud.info.get_global_rect()
		var roster: Rect2 = hud.group_rect()
		check(roster.has_area() and roster.position.x >= hud.frame.get_global_rect().end.x
			and roster.position.x >= room.end.x, "%s: group frames stand to the right of the Avatar and Room Info" % resolution)
		check(not hud.cell_row.vertical, "%s: the twelve action slots fit on one row" % resolution)
		var protected: Array[Rect2] = [hud.frame.get_global_rect(), room, app.console.get_global_rect()]
		for control: Control in [hud.bars, hud.system, hud.toolbox, hud.stats, hud.variables, hud.strip]:
			if control.is_visible_in_tree():
				protected.append(control.get_global_rect())
		var dialog_area: Rect2 = hud.full_dialog_region()
		var settings_area: Rect2 = hud.settings_region()
		var protected_right: float = maxf(hud.frame.get_global_rect().end.x, app.console.get_global_rect().end.x)
		check(is_equal_approx(dialog_area.position.x, ceilf(protected_right + Hud.MARGIN))
			and is_equal_approx(dialog_area.end.x, hud.toolbox.get_global_rect().position.x - Hud.MARGIN)
			and dialog_area.end.y <= float(resolution.y) - maxf(Hud.MARGIN, WindowPlace.bottom_band()) + 0.5,
			"%s: the dialog gets the width between the protected column and the toolbox down to the loading band: %s" % [resolution, dialog_area])
		check(dialog_area.encloses(log.get_global_rect()) and settings_area.encloses(settings.get_global_rect()),
			"%s: Log %s fits %s and Settings %s fits %s" % [resolution, log.get_global_rect(), dialog_area, settings.get_global_rect(), settings_area])
		for area: Rect2 in [dialog_area, log.get_global_rect()]:
			check(area.has_area() and Rect2(Vector2.ZERO, Vector2(resolution)).encloses(area),
				"%s: the dialog area fits the viewport: %s" % [resolution, area])
			for block: Rect2 in protected:
				check(not area.intersects(block), "%s: dialog %s stays clear of HUD block %s" % [resolution, area, block])
		var settings_protected: Array[Rect2] = [hud.frame.get_global_rect(), room]
		for control: Control in [hud.bars, hud.system, hud.toolbox, hud.strip]:
			if control.is_visible_in_tree():
				settings_protected.append(control.get_global_rect())
		for area: Rect2 in [settings_area, settings.get_global_rect()]:
			check(area.has_area() and Rect2(Vector2.ZERO, Vector2(resolution)).encloses(area),
				"%s: the Settings area fits the viewport: %s" % [resolution, area])
			for block: Rect2 in settings_protected:
				check(not area.intersects(block), "%s: Settings %s stays clear of HUD block %s" % [resolution, area, block])
		for tab: String in [SettingsWindow.BINDINGS, SettingsWindow.FILES]:
			settings.open(tab)
			await settle(4)
			var editor: Control = settings.pages.get(tab) as Control
			var clipped: Control = editor if tab in SettingsWindow.WORKSPACE_TABS else (editor.get_parent().get_parent() as Control)
			check(editor != null and settings_area.encloses(settings.get_global_rect()) and settings.get_global_rect().encloses(clipped.get_global_rect()),
				"%s: %s fits the workspace" % [resolution, tab])
		settings.close()
		log.close()
		hud.room_width_share = 0.45
		hud.layout()
		check(hud.full_dialog_region().position.x >= hud.info.get_global_rect().end.x + Hud.MARGIN,
			"%s: widening Room Info also moves the window boundary" % resolution)
		hud.room_width_share = 0.0
		hud.layout()
	root.size = SIZES[0]
	hud.set_full_transcript(true)
	hud.set_view_mode("transcript")
	await settle(4)
	var log_dialog: LogSettingsDialog = app.session_controller.log_settings
	log_dialog.open()
	await settle(4)
	var transcript_area: Rect2 = hud.full_dialog_region()
	check(transcript_area.size.x >= float(SIZES[0].x) * 0.5 and transcript_area.encloses(log_dialog.get_global_rect()),
		"Transcript mode: the widened transcript does not squeeze the dialog area: %s" % transcript_area)
	log_dialog.close()
	hud.set_view_mode("log")
	hud.set_full_transcript(false)
	await settle(3)

	var before: Rect2 = hud.info.get_global_rect()
	hud.info.show_room("Bree Gate", "The road runs beside a high stone wall and into the town. ".repeat(20))
	hud.info.set_description_shown(true)
	await settle(5)
	var grown: Rect2 = hud.info.get_global_rect()
	check(grown.position == before.position and grown.size.y > before.size.y
		and not grown.intersects(hud.group_rect()), "Room Info grows downward alongside the group")

	var stat: StatPeek = hud.status_corner.stat
	stat.ask = Callable()
	check(hud.variables.is_visible_in_tree(), "the Stats selection is visible before a stat peek")
	stat.open()
	await settle(1)
	check(stat.is_visible_in_tree() and not hud.variables.is_visible_in_tree(), "stat peek replaces the Stats selection")
	stat.close()
	check(hud.variables.is_visible_in_tree(), "the Stats selection returns when stat peek closes")

func resize_and_reload() -> void:
	var profiles: ProfileStore = app.profiles
	profiles.root = test_root.path_join("profiles")
	profiles.persist = true
	profiles.load_index()
	var first: Dictionary = profiles.create({"name": "Tester"})
	var second: Dictionary = profiles.create({"name": "Sam"})
	check(not first.is_empty() and not second.is_empty(), "two test profiles were written")
	app.profile = first
	app.settings.restore(Settings.CHARACTER, first.get("prefs", {}))
	var minimap: Minimap = hud.minimap
	var before: Rect2 = minimap.get_global_rect()
	await drag_resize(Vector2(-120.0, 40.0))
	var larger: Rect2 = minimap.get_global_rect()
	check(larger.size.x > before.size.x and larger.size.y > before.size.y and larger.size.x > larger.size.y
		and larger.end.x == before.end.x and larger.position.y == before.position.y,
		"the grip resizes width and height independently into a non-square while staying top-right anchored")
	check(hud.map_corner.encloses(hud.compass.get_rect()),
		"the Westmarch compass dial stays cleanly inside the resized non-square minimap")
	check_map_bounds()
	IoQueue.flush_shared()
	var reload: ProfileStore = PROFILE_STORE.new()
	reload.root = profiles.root
	reload.load_index()
	var reloaded: Dictionary = reload.load_profile(str(first.get("slug", "")))
	var reloaded_other: Dictionary = reload.load_profile(str(second.get("slug", "")))
	app.profile = reloaded_other
	app.settings.restore(Settings.CHARACTER, reloaded_other.get("prefs", {}))
	check(minimap.get_global_rect() == before, "a different profile uses its own default minimap size")
	app.profile = reloaded
	app.settings.restore(Settings.CHARACTER, reloaded.get("prefs", {}))
	check(minimap.get_global_rect() == larger, "a fresh ProfileStore restores the dragged size from disk")

	root.size = SIZES[0]
	await settle(3)
	await drag_resize(Vector2(-700.0, 600.0))
	check_map_bounds()
	var largest: Rect2 = minimap.get_global_rect()
	var column: Rect2 = hud.effects.get_global_rect()
	check(column.position.y >= largest.end.y + Hud.MARGIN - 0.5 and column.size.y >= StatusCorner.ROW,
		"at maximum minimap size, a full trouble row still fits below the map")
	await drag_resize(Vector2(-500.0, 80.0))
	check(minimap.get_global_rect() == largest, "dragging past the available space stops at its upper bound")
	var stat: StatPeek = hud.status_corner.stat
	stat.open()
	stat.fill({"text": "A line of MUME's stat reply\n".repeat(12)})
	await settle(4)
	check(not minimap.get_global_rect().intersects(stat.get_global_rect()), "the minimap also clears a tall stat peek")
	stat.close()
	await settle(4)
	check(minimap.get_global_rect() == largest, "closing the peek restores the preferred corner size")
	await drag_resize(Vector2(900.0, -600.0))
	check_map_bounds()
	check(is_equal_approx(minimap.size.x, Minimap.CORNER_MIN) and is_equal_approx(minimap.size.y, Minimap.CORNER_MIN)
		and minimap.size.x < largest.size.x and minimap.resize_grip.is_visible_in_tree(),
		"the minimum remains large enough to catch the grip again")
	hud.set_map_large(true)
	check(not minimap.resize_grip.is_visible_in_tree() and not minimap.left_grip.is_visible_in_tree()
		and not minimap.bottom_grip.is_visible_in_tree(), "the expanded map has no corner or edge resize grips")
	hud.set_map_large(false)
	check(minimap.resize_grip.is_visible_in_tree() and minimap.left_grip.is_visible_in_tree()
		and minimap.bottom_grip.is_visible_in_tree(), "the corner and edge resize grips return")

func check_map_bounds() -> void:
	var map: Rect2 = hud.minimap.get_global_rect()
	check(not map.intersects(hud.menu_back.get_global_rect()) and map.position.y >= hud.menu_back.get_global_rect().end.y
		and map.end.y <= hud.status_corner.rest_top(), "the minimap stays between the Menu block and Stats")

func click(button: Button) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	move_pointer(point, false)
	await settle(1)
	mouse_button(point, true)
	await settle(1)
	mouse_button(point, false)
	await settle(2)

func drag_resize(offset: Vector2) -> void:
	var point: Vector2 = hud.minimap.resize_grip.get_global_rect().get_center()
	move_pointer(point, false)
	await settle(1)
	mouse_button(point, true)
	await settle(1)
	var finish: Vector2 = point + offset
	move_pointer(finish, true)
	await settle(1)
	mouse_button(finish, false)
	await settle(2)

func move_pointer(point: Vector2, down: bool) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * point
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(motion)

func mouse_button(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	Input.parse_input_event(event)

static func remove_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.include_hidden = true
	for folder: String in dir.get_directories():
		remove_tree(path.path_join(folder))
	for file: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
