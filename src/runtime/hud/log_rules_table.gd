class_name LogRulesTable
extends VBoxContainer

signal edit_requested(action: Dictionary)
signal new_requested

const FILTERS: Array[String] = ["all", "gag", "mark", "level", "reaction"]
const FILTER_NAMES: Dictionary[String, String] = {"all": "All", "gag": "Gags (0)", "mark": "Marks", "level": "Levels 1-10", "reaction": "Reactions"}
const SHOWN: Array[String] = ["gag", "level", "mark", "reaction"]

var engine: CommandEngine
var filter: String = "all"
var filter_buttons: Dictionary[String, Button] = {}
var grid := GridContainer.new()
var empty_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var new_button := Button.new()

func _init() -> void:
	name = "LogRulesTable"
	add_theme_constant_override("separation", HudStyle.GAP)
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", HudStyle.GAP)
	for which: String in FILTERS:
		var button := Button.new()
		button.name = "Filter_" + which
		button.toggle_mode = true
		HudStyle.window_button(button, FILTER_NAMES[which])
		button.pressed.connect(func() -> void: show_filter(which))
		filter_buttons[which] = button
		bar.add_child(button)
	new_button.name = "New"
	HudStyle.window_button(new_button, "+ New", &"primary")
	new_button.pressed.connect(func() -> void: new_requested.emit())
	bar.add_child(new_button)
	add_child(bar)
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP)
	add_child(grid)
	empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(empty_label)

func show_filter(which: String) -> void:
	filter = which
	refresh()

static func level_words(action: Dictionary) -> String:
	match InputProfile.rule_of(action):
		"gag":
			return "0 · Gagged"
		"level":
			return str(int(action["level"]))
		"reaction":
			return str(int(action["level"])) if action.has("level") else ""
	return ""

static func style_words(action: Dictionary) -> String:
	if InputProfile.rule_of(action) not in ["mark", "reaction"] or bool(action.get("off", false)):
		return "off" if bool(action.get("off", false)) else ""
	var words: String = InputProfile.mark_words(action)
	return words

static func zone_words(action: Dictionary) -> String:
	if InputProfile.rule_of(action) == "reaction":
		return str(action.get("zone", ""))
	if InputProfile.rule_of(action) == "mark" and int(action.get("attention", 1)) >= 3:
		return "notice"
	return ""

static func sound_words(action: Dictionary) -> String:
	if InputProfile.rule_of(action) != "reaction" or not action.has("sound"):
		return ""
	return "off" if str(action["sound"]).is_empty() else str(action["sound"])

func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if engine == null:
		return out
	for action: Dictionary in engine.effective_actions():
		var rule: String = InputProfile.rule_of(action)
		if rule in SHOWN and (filter == "all" or filter == rule):
			out.append(action)
	return out

func refresh() -> void:
	for which: String in FILTERS:
		filter_buttons[which].set_pressed_no_signal(which == filter)
	for old: Node in grid.get_children():
		grid.remove_child(old)
		old.queue_free()
	var shown: Array[Dictionary] = rows()
	empty_label.visible = shown.is_empty()
	empty_label.text = "No rules here yet. + New, or the Log menu's Edit Line Fate… on a line, makes one."
	if shown.is_empty():
		return
	for heading: String in ["On", "Pattern or kind", "Level", "Style", "Zone", "Sound", ""]:
		grid.add_child(HudStyle.label(heading, HudStyle.TINY_SIZE, &"text_dim"))
	for action: Dictionary in shown:
		add_row(action)

func add_row(action: Dictionary) -> void:
	var key: String = str(action["key"])
	var on := CheckBox.new()
	on.name = "On_" + key
	on.button_pressed = bool(action["on"])
	on.toggled.connect(func(pressed: bool) -> void:
		engine.set_key_on(key, pressed))
	grid.add_child(on)
	var pattern := HudStyle.label(str(action["pattern"]), HudStyle.SMALL_SIZE, &"text")
	pattern.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pattern.clip_text = true
	pattern.tooltip_text = "%s (%s)" % [InputProfile.action_line(action), action["layer"]]
	grid.add_child(pattern)
	for words: String in [level_words(action), style_words(action), zone_words(action), sound_words(action)]:
		grid.add_child(HudStyle.label(words, HudStyle.SMALL_SIZE, &"text_dim"))
	var tools := HBoxContainer.new()
	var edit := Button.new()
	edit.name = "Edit_" + key
	HudStyle.window_button(edit, "Edit")
	edit.disabled = InputProfile.rule_of(action) == "reaction"
	edit.pressed.connect(func() -> void: edit_requested.emit(action))
	tools.add_child(edit)
	var remove := Button.new()
	remove.name = "Remove_" + key
	HudStyle.window_button(remove, "Remove")
	remove.pressed.connect(func() -> void:
		engine.remove_rule_of(action)
		refresh())
	tools.add_child(remove)
	grid.add_child(tools)
