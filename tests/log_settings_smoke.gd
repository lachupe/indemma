# tier: fast
extends "res://tests/test_support.gd"


const STAMP: String = "[0-9][0-9]:[0-9][0-9]:[0-9][0-9] "

var ROOT: String = "user://log_settings_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink
var console: ConsolePanel
var stamp := RegEx.create_from_string(STAMP)

func _initialize() -> void:
	call_deferred("run")

func key(code: Key, shift: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.shift_pressed = shift
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func shown_text(label: RichTextLabel) -> String:
	return label.get_parsed_text()

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.remote_echo = true
	console = app.console
	app.hud.set_panels_shown(true)
	await settle(2)

	await gear_and_dialog()
	await full_size()
	await timestamps_and_echo()
	await line_menu()
	await split_scrollback()

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: the gear, the dialog's settings round trip, timestamps, echo, the line menu, the split and its keys")
	end_test(1 if failed else 0)

func gear_and_dialog() -> void:
	var row: HBoxContainer = console.input_row
	check(row.get_child(0) == console.prompt_light and row.get_child(1) == console.flags_slot
		and row.get_child(-1) == console.gear and console.input.get_index() < console.gear.get_index(),
		"room light and mode letters precede command entry, and the gear ends the row")
	var dialog: LogSettingsDialog = app.session_controller.log_settings
	check(app.main_menu.settings == null or not app.main_menu.settings.visible, "the Settings window is shut at the start")
	console.gear.pressed.emit()
	await settle(3)
	check(dialog.settings_popup.visible and not dialog.visible and (app.main_menu.settings == null or not app.main_menu.settings.visible),
		"the gear opens only the quick options")
	for wanted: String in ["transcript_full", "log_autosize", "transcript_autosize", "descriptions", "show_boards", "always_times", "echo_in_log", "transcript_auto", "auto"]:
		check(dialog.quick_controls.has(wanted), "quick access to %s" % wanted)
	check(not dialog.controls.has("rules_table"), "the gear leaves the line rules unbuilt")
	dialog.quick_controls["always_times"].button_pressed = true
	check(console.always_times and app.settings.saved()["log_view"]["always_times"], "quick timestamps apply and persist")
	check(not dialog.quick_controls["log_autosize"].button_pressed and dialog.quick_controls["transcript_autosize"].button_pressed,
		"as shipped the Transcript resizes itself and the Log does not")
	dialog.quick_controls["log_autosize"].button_pressed = true
	check(app.hud.log_auto and app.hud.reader_auto and app.hud.settings()["log_autosize"] == true, "Auto-resize Log applies at once, to the Log alone")
	dialog.quick_controls["transcript_autosize"].button_pressed = false
	check(app.hud.log_auto and not app.hud.reader_auto, "Auto-resize Transcript applies to the Transcript alone")
	dialog.quick_controls["log_autosize"].button_pressed = false
	dialog.quick_controls["transcript_autosize"].button_pressed = true
	dialog.more_button.pressed.emit()
	await settle(3)
	check(dialog.controls.has("log_autosize") and dialog.controls.has("transcript_autosize"), "the full dialog has both boxes too")
	check(dialog.is_visible_in_tree() and not dialog.settings_popup.visible, "More settings opens the full dialog and dismisses quick options")
	var times := dialog.controls["always_times"] as CheckBox
	check(times.button_pressed, "the full dialog reads the quick change")
	times.button_pressed = false
	var hp: Rect2 = app.hud.frame.get_global_rect()
	check(not app.hud.frame.visible or not dialog.get_global_rect().intersects(hp),
		"it stands clear of the player's frame (ADR 0344): %s vs %s" % [dialog.get_global_rect(), hp])
	for wanted: String in ["text_size", "log_ground", "reader_alpha", "scrollback", "always_times", "split_share", "auto",
			"auto:" + AutoCommands.SOURCE_COLLECTOR, "echo_in_log", "reload", "descriptions", "transcript_full", "transcript_auto"]:
		check(dialog.controls.has(wanted), "a row for %s" % wanted)
	var headings: PackedStringArray = []
	for column: Node in dialog.rows.get_children():
		var words := column.get_node_or_null(^"GroupHeading/Words") as Label
		if words != null:
			headings.append(words.text)
	var gags_heading: String = ""
	for heading: String in headings:
		if heading.begins_with("GAGS, LEVELS AND MARKS · "):
			gags_heading = heading
	check(not gags_heading.is_empty() and gags_heading.contains("GAGS") and gags_heading.contains("MARKS"),
		"Gags, levels and marks stand in one section, its heading with their counts: %s" % [headings])
	check(not headings.is_empty() and headings[0] == "QUICK OPTIONS" and headings[-1] == gags_heading,
		"quick options first and line rules last: %s" % [headings])
	var reload: Control = dialog.controls.get("reload")
	var reload_heading := reload.get_parent().get_parent().get_node_or_null(^"GroupHeading/Words") as Label if reload != null else null
	check(reload_heading != null and reload_heading.text == gags_heading, "the rules files' buttons stand in it")
	check(DialogStack.top(app.get_tree()) == dialog, "Log & Transcript is the top-most dialog Escape closes")

	var settings: Dictionary = app.settings.saved().get("log_view", {})
	check(settings.get("always_times") == false and settings.get("echo_in_log") == false and int(settings.get("text_size")) == ConsolePanel.TEXT_SIZE
		and int(settings.get("scrollback")) == ConsolePanel.SCROLLBACK_LINES and is_equal_approx(float(settings.get("split_share")), 2.0 / 3.0)
		and is_equal_approx(float(settings.get("log_ground")), HudFade.LOG_ALPHA) and is_equal_approx(float(settings.get("reader_alpha")), HudFade.READER_ALPHA),
		"the user settings' log_view, as shipped: %s" % [settings])

	var size_picker := dialog.controls["text_size"] as OptionButton
	var at: int = Array(ConsolePanel.TEXT_SIZES).find(13)
	size_picker.select(at)
	size_picker.item_selected.emit(at)
	check(console.text_size == 13 and console.transcript.get_theme_font_size("normal_font_size") == 13 and console.live.get_theme_font_size("normal_font_size") == 13,
		"the text size applies to the lines at once")
	var length := dialog.controls["scrollback"] as OptionButton
	length.select(0)
	length.item_selected.emit(0)
	check(console.scrollback_lines == ConsolePanel.SCROLLBACKS[0], "the scrollback's length too: %d" % console.scrollback_lines)
	var log_ground := dialog.controls["log_ground"] as OptionButton
	log_ground.select(1)
	log_ground.item_selected.emit(1)
	check(is_equal_approx(console.log_alpha, LogSettingsDialog.ALPHAS[1]), "the Log's ground too: %s" % console.log_alpha)
	var share := dialog.controls["split_share"] as OptionButton
	share.select(2)
	share.item_selected.emit(2)
	check(is_equal_approx(console.split_share, 0.75), "the split's share too")
	var kept: Dictionary = app.settings.saved()["log_view"]
	check(int(kept["text_size"]) == 13 and int(kept["scrollback"]) == ConsolePanel.SCROLLBACKS[0] and is_equal_approx(float(kept["split_share"]), 0.75),
		"kept in the user settings: %s" % [kept])
	app.settings.restore_one(&"log", {})
	check(console.text_size == ConsolePanel.TEXT_SIZE and console.scrollback_lines == ConsolePanel.SCROLLBACK_LINES, "no setting is the shipped values")
	app.settings.restore_one(&"log", JSON.parse_string(JSON.stringify({"log_view": kept})))
	check(console.view_settings() == kept or JSON.stringify(console.view_settings()) == JSON.stringify(kept),
		"taken back from the file: %s" % [console.view_settings()])
	app.settings.restore_one(&"log", {})

	var registry: MenuRegistry = app.hud.menu.registry
	check(not console.auto_filter.shown(), "the automatic commands are left out of the Log by default")
	check(registry.run(&"view.log_auto") and console.auto_filter.shown(), "Automatic commands in the Log shows them")
	dialog.refresh()
	check((dialog.controls["auto"] as CheckBox).button_pressed, "and the dialog says the same")
	(dialog.controls["auto"] as CheckBox).button_pressed = false
	check(not console.auto_filter.shown(), "the dialog's check leaves them out again, as the registry's tick will say")
	var filter: TranscriptFilter = app.session_controller.transcript
	var was: bool = filter.shown
	(dialog.controls["descriptions"] as CheckBox).button_pressed = not was
	check(filter.shown == (not was) and app.settings.saved(Settings.CHARACTER).get("transcript_descriptions") == (not was),
		"Room descriptions in the dialog sets the transcript's switch, kept in the settings")
	check(registry.run(&"view.transcript_descriptions") and filter.shown == was, "and the registry's entry sets it back")
	var full := dialog.controls["transcript_full"] as CheckBox
	check(SettingsWindow.row_of(full).words.text == "Full screen transcript" and not full.button_pressed and not app.hud.full_transcript, "Full screen transcript is a check, off as shipped")
	app.hud.set_view_mode("transcript", false)
	full.button_pressed = true
	check(app.hud.full_transcript and app.hud.transcript_covers_screen() and registry.find(&"view.transcript_full").is_ticked(),
		"the dialog's check covers the screen at once, and the registry's entry is ticked")
	check(registry.run(&"view.transcript_full") and not app.hud.full_transcript and not app.hud.transcript_covers_screen(),
		"and the registry's entry puts it back")
	dialog.close()
	console.gear.pressed.emit()
	await settle(2)
	check(dialog.settings_popup.visible and not dialog.visible and not dialog.quick_controls["always_times"].button_pressed
		and not dialog.quick_controls["transcript_full"].button_pressed, "the transcript gear reflects changes in the dialog and menu")
	dialog.quick_controls["transcript_full"].button_pressed = true
	check(app.hud.transcript_covers_screen(), "the transcript gear applies full screen immediately")
	dialog.quick_controls["transcript_full"].button_pressed = false
	dialog.settings_popup.hide()
	app.hud.set_view_mode("log", false)

func full_size() -> void:
	var dialog: SettingsWindow = app.main_menu.ensure_settings()
	var hud: Hud = app.hud
	dialog.open()
	await settle(2)
	for shown: bool in [true, true, false]:
		hud.set_panels_shown(shown)
		for window: Vector2 in [Vector2(1920, 1080), Vector2(1280, 720)] if shown else [Vector2(1600, 900)]:
			hud.layout(window)
			await settle(1)
			var want: Rect2 = hud.settings_region()
			var got: Rect2 = dialog.get_global_rect()
			var label: String = "%s, panels %s: %s vs %s" % [window, shown, got, want]
			var width: float = minf(float(WindowPlace.CLASSES[&"workspace"]["most"]), want.size.x)
			check(want.has_area() and got.position.is_equal_approx(want.position) and is_equal_approx(got.size.x, width),
				"the dialog stands in the Settings region at the Workspace width, %s" % label)
			check(got.end.x <= window.x - Hud.MARGIN + 0.5 and got.end.y <= want.end.y + 0.5
				and got.size.y <= want.size.y + 0.5,
				"inside it, up to the Settings region height, %s" % label)
			if hud.frame.visible:
				check(got.position.x >= hud.frame.get_rect().end.x and not got.intersects(hud.frame.get_global_rect()),
					"clear of the player's frame, %s" % label)
	hud.set_panels_shown(true)
	hud.layout()
	await settle(2)
	dialog.close()
	await settle(1)

func timestamps_and_echo() -> void:
	console.use_log(false)
	console.clock = func() -> float: return 1760000000.0
	console.write("An old line of MUME's.\n")
	await settle(2)
	check(stamp.search(shown_text(console.transcript)) == null and not console.gutter.visible, "no times as shipped")
	console.set_view_setting("always_times", true)
	await settle(2)
	check(console.gutter.visible and drawn_times().has(1760000000.0), "ticked, an older line shows its time: %s" % [drawn_times()])
	console.clock = func() -> float: return 1760000005.0
	console.write("A new line.\n")
	await settle(2)
	check(drawn_times().has(1760000005.0), "and a new line its own")
	check(stamp.search(shown_text(console.transcript)) == null, "the lines' text carries no time")
	console.set_view_setting("always_times", false)
	await create_timer(TimeGutter.BLEND + 0.1).timeout
	check(not console.gutter.visible, "switched off, none")
	console.clock = func() -> float: return Time.get_unix_time_from_system()

	console.use_log(true)
	console.echo("> look at the old oak")
	await settle(2)
	check(not shown_text(console.transcript).contains("look at the old oak") and console.channel == "log", "a command is not echoed in the Log as shipped")
	console.set_view_setting("echo_in_log", true)
	await settle(2)
	check(shown_text(console.transcript).contains("> look at the old oak"), "switched on, the earlier command shows in the Log")
	console.set_view_setting("echo_in_log", false)
	await settle(1)

func drawn_times() -> Array[float]:
	var out: Array[float] = []
	for row: Dictionary in console.gutter.rows():
		out.append(float(row["time"]))
	return out

func line_menu() -> void:
	var menu: LogMenu = app.session_controller.log_menu
	menu.fill({"seq": 3, "plain": "Kili tells the group 'heal'", "text": "Kili tells the group 'heal'"})
	var items: Array[String] = []
	for index: int in menu.item_count:
		if not menu.is_item_separator(index):
			items.append(menu.get_item_text(index))
	check(items == ["Copy line", "Tell Kili…", "Edit Line Fate…", "Set level", "Quick Gag line", "Quick Highlight line"],
		"a Log line's menu offers Copy, contextual action, Fate, Set level, Quick Gag and Quick Highlight: %s" % [items])
	menu.fill({})
	check(menu.item_count == 0, "off a line, nothing")
	var label := console.transcript as PassingText
	console.write_log_note("short")
	await settle(3)
	var y: float = minf(label.lines_bottom(), label.size.y) - 4.0
	var row: int = label.line_at_y(y)
	check(row >= 0 and label._has_point(Vector2(4.0, y)), "a point on a line's text is the label's")
	check(not label._has_point(Vector2(float(label.get_line_width(row)) + 40.0, y)), "past its end it is free space")

func split_scrollback() -> void:
	for tab: String in ["main", "log", "reader"]:
		if tab == "reader":
			console.set_expanded(true)
		else:
			console.set_expanded(false)
			console.use_log(tab == "log")
		await settle(2)
		for index: int in 120:
			if tab == "log":
				console.write_log_note("Old line %d of the %s." % [index, tab])
			else:
				console.write("Old line %d of the %s.\n" % [index, tab])
		await settle(3)
		check(not console.split, "%s: no split at the newest line" % tab)
		console.focus_input()
		await settle(1)
		await key(KEY_PAGEUP, true)
		await settle(2)
		check(console.split and console.live.visible and console.divider.visible, "%s: Shift+PgUp, also while typing, opens the split" % tab)
		var bar: VScrollBar = console.transcript.get_v_scroll_bar()
		var held: float = bar.value
		if tab == "log":
			console.write_log_note("The newest line of the %s." % tab)
		else:
			console.write("The newest line of the %s.\n" % tab)
		await settle(3)
		check(shown_text(console.live).contains("The newest line of the %s." % tab), "%s: a new line lands in the live part" % tab)
		check(is_equal_approx(bar.value, held), "%s: the history stays where it was read: %s, %s" % [tab, bar.value, held])
		check(console.transcript.size.y > console.live.size.y, "%s: the history has the larger share: %s over %s" % [tab, console.transcript.size.y, console.live.size.y])
		console.update_reading_bar()
		check(console.reading_bar.visible and console.reading_state.text.ends_with("behind") and console.return_live.visible,
			"%s: reading back shows the reading bar, how far behind and Return to live: %s" % [tab, console.reading_state.text])
		check(console.lines_behind() > 0, "%s: the reading stands lines behind: %d" % [tab, console.lines_behind()])
		console.return_live.pressed.emit()
		await settle(2)
		check(not console.split and console.at_end(), "%s: Return to live closes the split at the newest line" % tab)
		console.update_reading_bar()
		check(console.reading_bar.visible == console.expanded, "%s: the bar stays only while opened up" % tab)
		if console.expanded:
			check(console.reading_state.text == "Live" and not console.return_live.visible, "%s: opened up at the end says Live: %s" % [tab, console.reading_state.text])
		await key(KEY_PAGEUP, true)
		await settle(2)
		for step: int in 12:
			if not console.split:
				break
			await key(KEY_PAGEDOWN, true)
		check(not console.split and not console.live.visible, "%s: Shift+PgDn to the end closes the split" % tab)
		await key(KEY_PAGEUP, true)
		check(console.split, "%s: open again" % tab)
		if tab == "main":
			app.get_viewport().gui_release_focus()
			app.session_controller.log_settings.open()
			await settle(2)
			check(app.session_controller.log_settings.visible, "the dialog open over a split")
			await key(KEY_ESCAPE)
			check(not app.session_controller.log_settings.visible and console.split, "Escape closes the dialog first, the split stays")
		if tab == "log":
			await key(KEY_ESCAPE)
			await settle(1)
			check(not console.split, "(the split closed)")
			app.get_viewport().gui_release_focus()
			app.session_controller.log_settings.open()
			await settle(2)
			check(app.session_controller.log_settings.visible, "a dialog open before reading back")
			console.close_split()
			var reading: VScrollBar = console.transcript.get_v_scroll_bar()
			reading.value = maxf(reading.value - 400.0, 0.0)
			console.follow_if_at_end()
			await settle(1)
			check(console.split, "then the split opened after it")
			await key(KEY_ESCAPE)
			await settle(1)
			check(not console.split and console.at_end() and app.session_controller.log_settings.visible, "Escape closes the newer split first, the dialog stays")
			await key(KEY_ESCAPE)
			await settle(1)
			check(not app.session_controller.log_settings.visible, "the next Escape closes the dialog")
			await key(KEY_PAGEUP, true)
			check(console.split, "(open again)")
		await key(KEY_ESCAPE)
		await settle(2)
		check(not console.split and console.at_end(), "%s: Escape closes the split and jumps back to the newest line" % tab)
	console.set_expanded(false)
