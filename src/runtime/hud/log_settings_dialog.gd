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
var highlights: HighlightList
var show_folder: Callable = func(folder: String) -> void: OS.shell_open(ProjectSettings.globalize_path(folder))
var region: Callable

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
	if visible:
		DialogStack.raise(self)
	else:
		show()
	place()

func close() -> void:
	visible = false

func toggle() -> void:
	if visible:
		close()
	else:
		open()

func place() -> void:
	if not is_inside_tree():
		return
	var area: Rect2 = region.call() if region.is_valid() else get_viewport_rect()
	position = area.position
	size = area.size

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
	if rules != null or highlights != null:
		var counts: PackedStringArray = []
		if rules != null:
			counts.append("%d Gags" % rules.gags().size())
		if highlights != null:
			counts.append("%d Highlights" % highlights.rules().size())
		section("Gags and highlights · %s" % ", ".join(counts))
	if rules != null:
		fill_gags(rules)
	if highlights != null:
		groups(highlights, "highlight", "Highlight groups", "No Highlights yet")
	if rules != null or highlights != null:
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", HudStyle.GAP)
		buttons.add_child(button("reload", "Reload rules", reload))
		buttons.add_child(button("folder", "Open rules folder", func() -> void:
			show_folder.call(highlights.folder if highlights != null else InputProfile.ROOT)))
		column.add_child(buttons)

func fill_transcript() -> void:
	if descriptions == null:
		return
	section("Transcript")
	check("descriptions", "Room descriptions", descriptions.shown, func(on: bool) -> void:
		descriptions.set_descriptions_shown(on)
		changed.emit())

func fill_gags(rules: CommandEngine) -> void:
	column.add_child(HudStyle.text("Gags · #gag lists them", HudStyle.TINY_SIZE, &"text_dim"))
	var all: Array[Dictionary] = rules.gags()
	var hits: int = 0
	for gag: Dictionary in all:
		hits += int(rules.gag_hits.get(str(gag["key"]), 0))
		var label: String = str(gag["label"])
		if label.is_empty():
			continue
		check("gag:" + label, "%s: %s" % [label, gag["pattern"]], bool(gag["on"]), func(on: bool) -> void: rules.set_action_on(label, on), 1)
	column.add_child(HudStyle.text("No Gags yet" if all.is_empty() else "%d Gags, %d hits this session" % [all.size(), hits],
		HudStyle.SMALL_SIZE, &"text_dim"))

func groups(list: LineRuleList, kind: String, heading: String, none: String) -> void:
	column.add_child(HudStyle.label(heading, HudStyle.TINY_SIZE, &"text_dim"))
	var names: PackedStringArray = list.groups()
	for group: String in names:
		var count: int = 0
		var hit: int = 0
		for rule: Dictionary in list.rules_of(group):
			count += 1
			hit += list.hits(rule)
		check("%s:%s" % [kind, group], "%s (%d, %d hits)" % [group if not group.is_empty() else "no group", count, hit],
			list.group_on(group), func(on: bool) -> void: list.set_group_on(group, on), 1)
	if names.is_empty():
		var empty: Label = HudStyle.label(none, HudStyle.SMALL_SIZE, &"text_dim")
		column.add_child(empty)

func reload() -> void:
	if reload_rules.is_valid():
		reload_rules.call()
	var rules: CommandEngine = engine.call() if engine.is_valid() else null
	said = "Rules read again: %d Gags" % (rules.gags().size() if rules != null else 0)
	if highlights != null:
		highlights.reload()
		said += "; Highlights: %d rules" % highlights.rules().size()
		if not highlights.problems.is_empty():
			said += " (%s)" % "; ".join(highlights.problems)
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
