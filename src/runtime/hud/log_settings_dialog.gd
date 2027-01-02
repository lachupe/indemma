class_name LogSettingsDialog
extends PanelContainer


signal changed
signal reported(text: String)
signal line_rules_requested

const ALPHAS: PackedFloat32Array = [0.0, 0.15, 0.30, 0.45, 0.55, 0.60, 0.75, 0.86, 0.95, 1.0]
const TITLE: String = "Log & Transcript"
const SHARES: PackedFloat32Array = [0.5, 2.0 / 3.0, 0.75]
const SHARE_NAMES: PackedStringArray = ["1/2 history", "2/3 history", "3/4 history"]

var console: ConsolePanel
var descriptions: TranscriptFilter
var engine: Callable
var reload_rules: Callable
var edit_rule: Callable
var new_rule: Callable
var region: Callable
var full_screen: Callable
var set_full_screen: Callable
var auto_sized: Callable
var set_auto_sized: Callable

var title := HudStyle.label(TITLE, HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var settings_popup := PopupPanel.new()
var quick_rows := VBoxContainer.new()
var quick_controls: Dictionary[String, CheckBox] = {}
var more_button := Button.new()
var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var column: VBoxContainer
var controls: Dictionary[String, Control] = {}
var said: String = ""
var _filling: bool = false
var _embedded: bool = false
var _embedded_close: Callable

func _init() -> void:
	name = "LogSettingsDialog"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(frame)
	close_button.name = "Close"
	frame.add_child(HudStyle.window_head(title, close, [], close_button))
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	scroll.add_child(rows)

func bind_gear() -> void:
	settings_popup.name = "LogSettingsPopover"
	settings_popup.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var panel := PanelContainer.new()
	HudStyle.window_ground(panel, 10.0)
	settings_popup.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	panel.add_child(stack)
	stack.add_child(HudStyle.text(TITLE.to_upper(), HudStyle.TINY_SIZE, &"title"))
	stack.add_child(HudStyle.rule())
	stack.add_child(quick_rows)
	stack.add_child(HudStyle.window_button(more_button, "More settings…", &"", open))
	console.add_child(settings_popup)
	console.settings_requested.connect(open_quick)

func open_quick() -> void:
	if visible:
		close()
	if settings_popup.visible:
		settings_popup.hide()
		return
	quick_controls.clear()
	for old: Node in quick_rows.get_children():
		quick_rows.remove_child(old)
		old.queue_free()
	fill_switches(true)
	settings_popup.reset_size()
	var wanted := Vector2(settings_popup.get_contents_minimum_size())
	var gear: Rect2 = console.gear.get_global_rect()
	var point := Vector2(gear.end.x, gear.position.y - 4.0)
	var area: Rect2 = console.get_viewport_rect()
	var at: Vector2 = WindowPlace.flipped(point, wanted, area)
	if at.y == point.y:
		at.y = minf(gear.end.y + 4.0, area.end.y - wanted.y)
	if not settings_popup.is_embedded():
		at = console.get_viewport().get_screen_transform() * at
	settings_popup.popup(Rect2i(Vector2i(at), Vector2i(wanted)))

func open() -> void:
	settings_popup.hide()
	refresh()
	scroll.scroll_vertical = 0
	DialogStack.present(self)
	place()

func close() -> void:
	if _embedded:
		if _embedded_close.is_valid():
			_embedded_close.call()
		return
	visible = false

func place() -> void:
	if not is_inside_tree():
		return
	var area: Rect2 = region.call() if region.is_valid() else get_viewport_rect()
	position = area.position
	size = area.size
	WindowFrame.settle(self, place)

func refresh() -> void:
	_filling = true
	controls.clear()
	column = null
	for old: Node in rows.get_children():
		rows.remove_child(old)
		old.queue_free()
	fill_switches(false)
	if console != null:
		fill_both()
		fill_log()
		fill_line_rules()
	HudStyle.window_type(self)
	_filling = false

func fill_switches(quick: bool) -> void:
	if not quick:
		section("Quick options")
	if descriptions != null:
		if full_screen.is_valid():
			check(quick, "transcript_full", "Full screen transcript", full_screen.call(), set_full_screen)
		if auto_sized.is_valid():
			check(quick, "log_autosize", "Auto-resize Log", auto_sized.call(false), func(on: bool) -> void: set_auto_sized.call(false, on))
			check(quick, "transcript_autosize", "Auto-resize Transcript", auto_sized.call(true), func(on: bool) -> void: set_auto_sized.call(true, on))
		check(quick, "descriptions", "Room descriptions", descriptions.shown, func(on: bool) -> void:
			descriptions.set_descriptions_shown(on)
			changed.emit())
		check(quick, "show_boards", "Show boards & viewed texts", descriptions.show_boards, func(on: bool) -> void:
			descriptions.set_boards_shown(on)
			changed.emit())
	if console == null:
		return
	check(quick, "always_times", "Always show times", console.always_times, func(on: bool) -> void: console.set_view_setting("always_times", on))
	check(quick, "echo_in_log", "Your own commands in Log", console.echo_in_log, func(on: bool) -> void:
		console.set_view_setting("echo_in_log", on))
	check(quick, "transcript_auto", "Automatic commands in Transcript", console.auto_filter.transcript_shown(), func(on: bool) -> void:
		console.auto_filter.set_transcript_shown(on))
	check(quick, "auto", "Automatic commands in Log", console.auto_filter.shown(), func(on: bool) -> void:
		console.auto_filter.set_shown("", on)
		if not quick:
			refresh())

func fill_both() -> void:
	section("Both")
	var sizes: Array = Array(ConsolePanel.TEXT_SIZES)
	choice("text_size", "Text size", sizes, sizes.map(func(size: int) -> String: return "%d" % size), console.text_size)
	var alphas: Array = Array(ALPHAS)
	var percents: Array = alphas.map(func(alpha: float) -> String: return "%d%%" % roundi(alpha * 100.0))
	choice("log_ground", "Background, Log", alphas, percents, console.log_alpha)
	choice("reader_alpha", "Background, transcript", alphas, percents, console.reader_alpha)
	var lengths: Array = Array(ConsolePanel.SCROLLBACKS)
	choice("scrollback", "Scrollback", lengths, lengths.map(func(lines: int) -> String: return "%d lines" % lines),
		console.scrollback_lines)
	choice("split_share", "Split scrollback", Array(SHARES), Array(SHARE_NAMES), console.split_share)

func fill_log() -> void:
	section("Automatic commands by source")
	var all_shown: bool = console.auto_filter.shown()
	for source: String in AutoCommands.SOURCES:
		var box: CheckBox = check(false, "auto:" + source, source.left(1).to_upper() + source.substr(1), console.auto_filter.shown(source),
			func(on: bool) -> void: console.auto_filter.set_shown(source, on), 1)
		box.disabled = not all_shown
		SettingsWindow.row_of(box).set_enabled(all_shown)

func fill_line_rules() -> void:
	var rules: CommandEngine = engine.call() if engine.is_valid() else null
	if rules != null:
		var counts: PackedStringArray = []
		for rule: String in ["gag", "level", "mark"]:
			counts.append("%d %ss" % [rules.rules_of(rule).size(), CommandEngine.RULE_NAMES[rule]])
		section("Gags, levels and marks · %s" % ", ".join(counts))
		fill_rules(rules)
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", HudStyle.GAP)
		buttons.add_child(button("reload", "Reload rules", reload))
		if line_rules_requested.get_connections().size() > 0:
			var manage: Button = button("manage_line_rules", "Manage all line rules…", func() -> void:
				if not _embedded:
					close()
				line_rules_requested.emit())
			manage.name = "ManageLineRules"
			buttons.add_child(manage)
		column.add_child(buttons)

func fill_rules(rules: CommandEngine) -> void:
	var table := LogRulesTable.new()
	table.engine = rules
	table.edit_requested.connect(func(action: Dictionary) -> void:
		if edit_rule.is_valid():
			edit_rule.call(action))
	table.new_requested.connect(func() -> void:
		if new_rule.is_valid():
			new_rule.call())
	column.add_child(table)
	table.refresh()
	controls["rules_table"] = table

func refresh_rules() -> void:
	if controls.has("rules_table"):
		(controls["rules_table"] as LogRulesTable).refresh()

func reload() -> void:
	if reload_rules.is_valid():
		reload_rules.call()
	var rules: CommandEngine = engine.call() if engine.is_valid() else null
	said = "Rules read again: %d Gags, %d Levels, %d Marks" % [rules.rules_of("gag").size(), rules.rules_of("level").size(), rules.rules_of("mark").size()] if rules != null else "Rules read again"
	reported.emit(said)
	refresh()

func section(words: String) -> void:
	column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	rows.add_child(column)
	HudStyle.group_heading(column, words)

func choice(key: String, words: String, values: Array, names: Array, current: Variant) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = key.capitalize().replace(" ", "")
	picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	picker.clip_text = true
	HudStyle.keep_keys_away(picker)
	var nearest: int = 0
	for index: int in values.size():
		picker.add_item(str(names[index]), index)
		if absf(float(values[index]) - float(current)) < absf(float(values[nearest]) - float(current)):
			nearest = index
	picker.select(nearest)
	picker.item_selected.connect(func(index: int) -> void:
		if not _filling:
			console.set_view_setting(key, values[index]))
	column.add_child(SettingsWindow.row(words, picker))
	controls[key] = picker
	return picker

func check(quick: bool, key: String, words: String, on: bool, toggled: Callable, indent: int = 0) -> CheckBox:
	var box := CheckBox.new()
	box.button_pressed = on
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	box.toggled.connect(func(pressed: bool) -> void:
		if not _filling:
			toggled.call(pressed))
	if quick:
		box.text = words
		quick_rows.add_child(box)
		quick_controls[key] = box
		return box
	var made: SettingsWindow.Row = SettingsWindow.row(words, box)
	if indent > 0:
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", HudStyle.GAP_COLUMN * indent)
		margin.add_child(made)
		column.add_child(margin)
	else:
		column.add_child(made)
	controls[key] = box
	return box

func embed(closing: Callable) -> void:
	_embedded = true
	_embedded_close = closing
	visible = true
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_to_group(SettingsWindow.ROWS_PAGE)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var frame := get_child(0) as VBoxContainer
	if frame != null and frame.get_child_count() > 0 and frame.get_child(0) is Control:
		(frame.get_child(0) as Control).visible = false

func button(key: String, words: String, pressed: Callable) -> Button:
	var made: Button = HudStyle.window_button(null, words, &"", pressed)
	controls[key] = made
	return made
