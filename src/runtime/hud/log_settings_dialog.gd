class_name LogSettingsDialog
extends PanelContainer


signal changed
signal reported(text: String)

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

var title := HudStyle.label(TITLE, HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var column: VBoxContainer
var controls: Dictionary[String, Control] = {}
var said: String = ""
var _filling: bool = false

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

func open() -> void:
	refresh()
	DialogStack.present(self)
	place()

func close() -> void:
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
	if console != null:
		fill_both()
		fill_log()
	fill_transcript()
	HudStyle.window_type(self)
	_filling = false

func fill_both() -> void:
	section("Both")
	var sizes: Array = Array(ConsolePanel.TEXT_SIZES)
	choice("text_size", "Text size", sizes, sizes.map(func(size: int) -> String: return "%d" % size), console.text_size)
	var alphas: Array = Array(ALPHAS)
	var percents: Array = alphas.map(func(alpha: float) -> String: return "%d%%" % roundi(alpha * 100.0))
	choice("log_ground", "Background, Log", alphas, percents, console.log_alpha)
	choice("reader_alpha", "Background, large transcript", alphas, percents, console.reader_alpha)
	var lengths: Array = Array(ConsolePanel.SCROLLBACKS)
	choice("scrollback", "Scrollback", lengths, lengths.map(func(lines: int) -> String: return "%d lines" % lines),
		console.scrollback_lines)
	check("always_times", "Always show times", console.always_times, func(on: bool) -> void: console.set_view_setting("always_times", on))
	choice("split_share", "Split scrollback", Array(SHARES), Array(SHARE_NAMES), console.split_share)

func fill_log() -> void:
	section("Log")
	var all_shown: bool = console.auto_shown()
	check("auto", "Automatic commands", all_shown, func(on: bool) -> void:
		console.set_auto_shown("", on)
		refresh())
	for source: String in AutoCommands.SOURCES:
		var box: CheckBox = check("auto:" + source, source.left(1).to_upper() + source.substr(1), console.auto_shown(source),
			func(on: bool) -> void: console.set_auto_shown(source, on), 1)
		box.disabled = not all_shown
		SettingsWindow.row_of(box).set_enabled(all_shown)
	check("echo_in_log", "Your own commands", console.echo_in_log, func(on: bool) -> void:
		console.set_view_setting("echo_in_log", on))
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
		column.add_child(buttons)

func fill_transcript() -> void:
	if descriptions == null:
		return
	section("Transcript")
	if full_screen.is_valid():
		check("transcript_full", "Full screen transcript", full_screen.call(), set_full_screen)
	check("descriptions", "Room descriptions", descriptions.shown, func(on: bool) -> void:
		descriptions.set_descriptions_shown(on)
		changed.emit())
	check("show_boards", "Show boards & viewed texts", descriptions.show_boards, func(on: bool) -> void:
		descriptions.set_boards_shown(on)
		changed.emit())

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

func check(key: String, words: String, on: bool, toggled: Callable, indent: int = 0) -> CheckBox:
	var box := CheckBox.new()
	box.button_pressed = on
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	box.toggled.connect(func(pressed: bool) -> void:
		if not _filling:
			toggled.call(pressed))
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

func button(key: String, words: String, pressed: Callable) -> Button:
	var made: Button = HudStyle.window_button(null, words, &"", pressed)
	controls[key] = made
	return made
