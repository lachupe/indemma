class_name LogSettingsDialog
extends PanelContainer

# The Log & Transcript settings (FEAT.57; CONTEXT.md "Log & Transcript settings"): every setting of the Log and the
# Transcript. Since FEAT.59 the Settings window's Log and Transcript tab (embed()), which the gear at the far left of
# the prompt line opens (ConsolePanel.settings_requested).
# Three sections: Both (text size, the ground's opacity in the Log and in the reader, the scrollback's length,
# timestamps, the split's share), Log (automatic commands, all and each source's; the player's own commands echoed;
# the Gags, labelled ones each a switch (they are `#gag` actions, FEAT.368: `#gag` lists them all); the Highlight groups
# with their rules and hits; reload the rules, open their folder) and Transcript (room descriptions). Every change
# applies at once; the console keeps its values (ConsolePanel.set_view_setting(), saved by its settings_changed), the
# transcript filter its own (`changed` here, for map-loader.json), the Gags the rules files (actions.txt), the
# Highlight list its own (highlights-state.json). The registry's "Automatic commands in the Log" and "Room descriptions in the
# transcript" (Settings/Log and Transcript) are the same values.
#
# It fills all the free area (`region`: the HUD's full_dialog_region(): right of the room info panel, under the menu, over
# the lower panels, followed on every layout), never covering the room info panel or the lower panels; the sections
# stand side by side as columns, restrained, no tooltips; Escape (Close dialog: DialogStack) or its x closes it.

## A setting the console does not keep changed (the transcript's descriptions): whoever keeps map-loader.json writes it.
signal changed
## A line for the player (Reload's count), as the Log's menu said it.
signal reported(text: String)

const COLUMN_WIDTH: float = 300.0
const ALPHAS: PackedFloat32Array = [0.0, 0.15, 0.30, 0.45, 0.55, 0.60, 0.75, 0.86, 0.95, 1.0]
const SHARES: PackedFloat32Array = [0.5, 2.0 / 3.0, 0.75]
const SHARE_NAMES: PackedStringArray = ["1/2 history", "2/3 history", "3/4 history"]

var console: ConsolePanel
## The transcript's room-description switch (TranscriptFilter); unset, no such row.
var descriptions: TranscriptFilter
## () -> CommandEngine: the rules whose `#gag` actions the Gags are; unset or null, no Gags section.
var engine: Callable
## () -> void: the rules files read again (CommandRunner.reload()).
var reload_rules: Callable
var highlights: HighlightList
## (folder: String) -> void: shows a folder; the system's file manager unless a test sets another.
var show_folder: Callable = func(folder: String) -> void: OS.shell_open(ProjectSettings.globalize_path(folder))
## () -> Rect2: the area the dialog fills on screen (the HUD's free area beside the room info panel); unset, the whole
## viewport.
var region: Callable

var title := HudStyle.label("Log & Transcript", HudStyle.WINDOW_SIZE, HudStyle.TITLE)
var close_button := Button.new()
var scroll := ScrollContainer.new()
## The sections' columns side by side, flowing under one another where the tab is too narrow for them (FEAT.367: the
## Transcript column ran off the tab at 1280 x 800); `column` is the one being filled.
var rows := HFlowContainer.new()
var column: VBoxContainer
## Each row's control by its key, for whoever reads or presses them (a test): "text_size", "log_ground",
## "reader_alpha", "scrollback", "timestamps", "split_share", "auto", "auto:<source>", "echo_in_log", "gag:<label>",
## "highlight:<group>", "reload", "folder", "descriptions".
var controls: Dictionary[String, Control] = {}
## What the last action said (Reload's count).
var said: String = ""
## Set while the rows are filled, so that filling them changes nothing.
var _filling: bool = false
## Set by embed(): the × closes the Settings window it stands in, which also places it.
var on_close: Callable
var _head: HBoxContainer

func _init() -> void:
	name = "LogSettingsDialog"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 8)
	add_child(frame)
	close_button.name = "Close"
	_head = HudStyle.window_head(title, close, [], close_button)
	frame.add_child(_head)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("h_separation", 28)
	rows.add_theme_constant_override("v_separation", 16)
	scroll.add_child(rows)

## Shows the dialog with the values as they stand, where it may stand.
func open() -> void:
	refresh()
	visible = true
	place()

func close() -> void:
	if on_close.is_valid():
		on_close.call()
		return
	visible = false

## Stands as a tab of the Settings window (SettingsWindow.add_page(), FEAT.59): no frame or head of its own; `closing`
## closes the window, which places itself.
func embed(closing: Callable) -> void:
	on_close = closing
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_head.visible = false
	# FIX.678: the tab scrolls, not this page. A scrolling ScrollContainer asks for no height, so inside the tab's own scroll
	# the page got 0 px and the tab looked empty; not scrolling, it asks for its rows' full height.
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

## Exactly `region`; the columns scroll where they do not fit.
func place() -> void:
	if not is_inside_tree() or on_close.is_valid():
		return
	var area: Rect2 = region.call() if region.is_valid() else Rect2()
	if area.size.x < 120.0 or area.size.y < 80.0:
		area = get_viewport_rect()
	position = area.position
	size = area.size

## Every row again from the stores: the groups change with the rules files.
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
	check("timestamps", "Timestamps", console.timestamps, func(on: bool) -> void: console.set_view_setting("timestamps", on))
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
	check("echo_in_log", "Your own commands", console.echo_in_log, func(on: bool) -> void:
		console.set_view_setting("echo_in_log", on))
	var rules: CommandEngine = engine.call() if engine.is_valid() else null
	# Gags and Highlights one subsection, its heading with their counts (FEAT.432, the dialogs review page 6), the
	# rules files' Reload and folder with them.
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
		buttons.add_theme_constant_override("separation", 8)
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

## The Gags (`#gag` actions): how many, and each labelled one a switch (`#action +label` / `-label`).
func fill_gags(rules: CommandEngine) -> void:
	column.add_child(HudStyle.text("Gags (#gag lists them)", HudStyle.TINY_SIZE, &"text_dim"))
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

## A list's groups as checks, each with its rules and hits.
func groups(list: LineRuleList, kind: String, heading: String, none: String) -> void:
	column.add_child(HudStyle.label(heading, HudStyle.TINY_SIZE, HudStyle.DIM))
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
		var empty: Label = HudStyle.label(none, HudStyle.SMALL_SIZE, HudStyle.DIM)
		column.add_child(empty)

## Reload rules: both files read again, the count said (as the Log's menu said it).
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

## Starts the next column, headed `words`.
func section(words: String) -> void:
	column = VBoxContainer.new()
	column.custom_minimum_size.x = COLUMN_WIDTH
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	rows.add_child(column)
	column.add_child(HudStyle.label(words, HudStyle.BODY_SIZE, HudStyle.TITLE))

## A row with a drop-down of `values` named `names`, `current` chosen (the nearest where none is equal).
func choice(key: String, words: String, values: Array, names: Array, current: Variant) -> OptionButton:
	var row := HBoxContainer.new()
	var label: Label = HudStyle.label(words, HudStyle.SMALL_SIZE, HudStyle.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var picker := OptionButton.new()
	picker.name = key.capitalize().replace(" ", "")
	picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	picker.custom_minimum_size.x = 150.0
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
	row.add_child(picker)
	column.add_child(row)
	controls[key] = picker
	return picker

## A check row; `indent` steps in under the row above.
func check(key: String, words: String, on: bool, toggled: Callable, indent: int = 0) -> CheckBox:
	var box := CheckBox.new()
	box.text = words
	box.button_pressed = on
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	box.toggled.connect(func(pressed: bool) -> void:
		if not _filling:
			toggled.call(pressed))
	if indent > 0:
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 16 * indent)
		margin.add_child(box)
		column.add_child(margin)
	else:
		column.add_child(box)
	controls[key] = box
	return box

func button(key: String, words: String, pressed: Callable) -> Button:
	var made := Button.new()
	made.text = words
	made.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(made)
	made.pressed.connect(pressed)
	controls[key] = made
	return made
