# tier: fast
extends "res://tests/test_support.gd"

# FEAT.57, the Log & Transcript settings, on the world scene with a link that records what would be sent:
# - the gear at the far left of the prompt line (before the mode letters) opens the Settings window on its Log and
#   Transcript tab, which is the dialog (FEAT.59), beside the room info panel and never over it; every setting is a
#   row; changes apply at once and go to the user settings ("log_view"), taken back by its section (Settings, "log"); the
#   registry's "Automatic commands in the Log" and "Room descriptions in the transcript" show and set the same values;
# - always show times (FEAT.485): off as shipped; ticked, the time gutter shows every line's HH:MM:SS at its left, the
#   older ones too, and the lines' text carries none;
# - the player's own commands in the Log: off as shipped; switched on, the earlier ones show too;
# - text size, scrollback length, the split's share apply at once;
# - a Log line's right-click menu has Gag, Highlight, Rank only, and nothing off a line;
# - split scrollback in the Transcript, the Log and the reader: Shift+PgUp (also while typing) opens it, new lines land
#   in the live part while the history stays, Shift+PgDn to the end closes it; Escape closes the newest first across the
#   split and the dialogs (FIX.240): a dialog opened over a split first, a split opened over a dialog first;
# - a click past the end of a line is free space (PassingText).
#
#   ./run.sh --headless --script tests/log_settings_smoke.gd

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
	check(row.get_child(0) == console.gear and row.get_child(1) == console.flags_slot,
		"the gear is the prompt line's first piece, before the mode letters: %s" % [row.get_children()])
	var dialog: LogSettingsDialog = app.session_controller.log_settings
	var window: SettingsWindow = app.main_menu.settings
	check(not window.visible, "the Settings window is shut at the start")
	console.gear.pressed.emit()
	await settle(3)
	check(window.visible and window.current() == SettingsWindow.LOG and dialog.is_visible_in_tree(),
		"the gear opens the Settings window on Log and Transcript, the Log & Transcript settings")
	var hp: Rect2 = app.hud.frame.get_global_rect()
	check(not app.hud.frame.visible or not window.get_global_rect().intersects(hp),
		"it stands clear of the player's frame (ADR 0235): %s vs %s" % [window.get_global_rect(), hp])
	for wanted: String in ["text_size", "log_ground", "reader_alpha", "scrollback", "always_times", "split_share", "auto",
			"auto:" + AutoCommands.SOURCE_COLLECTOR, "echo_in_log", "reload", "folder", "descriptions"]:
		check(dialog.controls.has(wanted), "a row for %s" % wanted)
	# FEAT.432: Gags and Highlights one section, its heading with their counts, the rules files' buttons in it.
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
	var reload: Control = dialog.controls.get("reload")
	var reload_heading := reload.get_parent().get_parent().get_node_or_null(^"GroupHeading/Words") as Label if reload != null else null
	check(reload_heading != null and reload_heading.text == gags_heading, "the rules files' buttons stand in it")
	check(DialogStack.top(app.get_tree()) == window, "it is the top-most dialog Escape closes")

	# Defaults, as shipped.
	var settings: Dictionary = app.settings.saved().get("log_view", {})
	check(settings.get("always_times") == false and settings.get("echo_in_log") == false and int(settings.get("text_size")) == ConsolePanel.TEXT_SIZE
		and int(settings.get("scrollback")) == ConsolePanel.SCROLLBACK_LINES and is_equal_approx(float(settings.get("split_share")), 2.0 / 3.0)
		and is_equal_approx(float(settings.get("log_ground")), HudFade.LOG_ALPHA) and is_equal_approx(float(settings.get("reader_alpha")), HudFade.READER_ALPHA),
		"the user settings' log_view, as shipped: %s" % [settings])

	# Changes apply at once and are kept.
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

	# The registry's entries show and set the same values.
	var registry: MenuRegistry = app.hud.menu.registry
	check(registry.run(&"view.log_auto") and not console.auto_shown(), "Automatic commands in the Log leaves them out")
	dialog.refresh()
	check(not (dialog.controls["auto"] as CheckBox).button_pressed, "and the dialog says the same")
	(dialog.controls["auto"] as CheckBox).button_pressed = true
	check(console.auto_shown(), "the dialog's check shows them again, as the registry's tick will say")
	var filter: TranscriptFilter = app.session_controller.transcript
	var was: bool = filter.shown
	(dialog.controls["descriptions"] as CheckBox).button_pressed = not was
	check(filter.shown == not was and app.settings.saved().get("transcript_descriptions") == (not was),
		"Room descriptions in the dialog sets the transcript's switch, kept in the settings")
	check(registry.run(&"view.transcript_descriptions") and filter.shown == was, "and the registry's entry sets it back")
	console.gear.pressed.emit()
	await settle(1)
	check(not window.visible, "the gear again closes it")

## The window stands in the Settings region (Hud.settings_region(), right of the player's frame, ADR 0235), at two window sizes
## and with the HUD panels off: from the region's top left, the Workspace class's width within it, at most the class's
## share of its height (the UX review of 2026-12-03, ST1: no longer the whole region for a short page).
func full_size() -> void:
	var dialog: SettingsWindow = app.main_menu.settings
	var hud: Hud = app.hud
	console.gear.pressed.emit()
	await settle(2)
	for shown: bool in [true, true, false]:
		hud.set_panels_shown(shown)
		for window: Vector2 in [Vector2(1920, 1080), Vector2(1280, 720)] if shown else [Vector2(1600, 900)]:
			hud.layout(window)
			await settle(1)
			var want: Rect2 = hud.settings_region()
			var got: Rect2 = dialog.get_global_rect()
			var label: String = "%s, panels %s: %s vs %s" % [window, shown, got, want]
			var width: float = minf(WindowPlace.class_width(&"workspace", want.size), want.size.x)
			check(want.has_area() and got.position.is_equal_approx(want.position) and is_equal_approx(got.size.x, width),
				"the dialog stands in the Settings region at the Workspace width, %s" % label)
			check(got.end.x <= window.x - Hud.MARGIN + 0.5 and got.end.y <= want.end.y + 0.5
				and got.size.y <= want.size.y * float(WindowPlace.CLASSES[&"workspace"]["tall"]) + 0.5,
				"inside it, at most its share of the height, %s" % label)
			if hud.frame.visible:
				# ADR 0235: the window area begins right of the player's frame (its HP bars), not of the room panel.
				check(got.position.x >= hud.frame.get_rect().end.x and not got.intersects(hud.frame.get_global_rect()),
					"clear of the player's frame, %s" % label)
	hud.set_panels_shown(true)
	hud.layout()
	await settle(2)
	console.gear.pressed.emit()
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

	# The player's own commands in the Log: off as shipped, the earlier ones shown once on.
	console.use_log(true)
	console.echo("> look at the old oak")
	await settle(2)
	check(not shown_text(console.transcript).contains("look at the old oak") and console.channel == "log", "a command is not echoed in the Log as shipped")
	console.set_view_setting("echo_in_log", true)
	await settle(2)
	check(shown_text(console.transcript).contains("> look at the old oak"), "switched on, the earlier command shows in the Log")
	console.set_view_setting("echo_in_log", false)
	await settle(1)

## The times the gutter draws now.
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
		items.append(menu.get_item_text(index))
	check(items == ["Gag this line…", "Highlight this line…", "Rank this line in MMapper…"], "a Log line's menu: Gag, Highlight, Rank only: %s" % [items])
	menu.fill({})
	check(menu.item_count == 0, "off a line, nothing")
	# Past the text is free space.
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
		# FEAT.437 slice 6: the reading bar says how far behind, and Return to live goes back to the newest line.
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
			# Escape: the newest dialog first, then the split.
			app.get_viewport().gui_release_focus()
			console.gear.pressed.emit()
			await settle(2)
			check(app.main_menu.settings.visible, "the dialog open over a split")
			await key(KEY_ESCAPE)
			check(not app.main_menu.settings.visible and console.split, "Escape closes the dialog first, the split stays")
		if tab == "log":
			# FIX.240: the other order -- a dialog open, then the split opened: the split is the newer, Escape closes it
			# first (back to the newest line), the next Escape the dialog.
			await key(KEY_ESCAPE)
			await settle(1)
			check(not console.split, "(the split closed)")
			app.get_viewport().gui_release_focus()
			console.gear.pressed.emit()
			await settle(2)
			check(app.main_menu.settings.visible, "a dialog open before reading back")
			console.close_split()
			var reading: VScrollBar = console.transcript.get_v_scroll_bar()
			reading.value = maxf(reading.value - 400.0, 0.0)
			console.follow_if_at_end()
			await settle(1)
			check(console.split, "then the split opened after it")
			await key(KEY_ESCAPE)
			await settle(1)
			check(not console.split and console.at_end() and app.main_menu.settings.visible, "Escape closes the newer split first, the dialog stays")
			await key(KEY_ESCAPE)
			await settle(1)
			check(not app.main_menu.settings.visible, "the next Escape closes the dialog")
			await key(KEY_PAGEUP, true)
			check(console.split, "(open again)")
		await key(KEY_ESCAPE)
		await settle(2)
		check(not console.split and console.at_end(), "%s: Escape closes the split and jumps back to the newest line" % tab)
	console.set_expanded(false)
