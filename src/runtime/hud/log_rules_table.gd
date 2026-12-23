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
var editor := HBoxContainer.new()
var editor_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
var editor_field := LineEdit.new()
var editor_said := HudStyle.label("", HudStyle.SMALL_SIZE, &"warning")
var editing: Dictionary = {}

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
	add_child(make_editor())
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP)
	add_child(grid)
	empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(empty_label)

func make_editor() -> Control:
	var box := VBoxContainer.new()
	editor.name = "ReactionEditor"
	editor.visible = false
	editor.add_theme_constant_override("separation", HudStyle.GAP)
	editor.add_child(editor_label)
	editor_field.name = "Fields"
	editor_field.placeholder_text = "zone=toast sound=off"
	editor_field.tooltip_text = "zone=%s, sound=ID or off, colour=C, off or on" % "|".join(Reactions.ZONES)
	editor_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor_field.text_submitted.connect(func(_text: String) -> void: save_reaction())
	editor.add_child(editor_field)
	var save := Button.new()
	save.name = "Save"
	HudStyle.window_button(save, "Save", &"primary")
	save.pressed.connect(save_reaction)
	editor.add_child(save)
	var cancel := Button.new()
	cancel.name = "Cancel"
	HudStyle.window_button(cancel, "Cancel")
	cancel.pressed.connect(close_editor)
	editor.add_child(cancel)
	box.add_child(editor)
	editor_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	editor_said.visible = false
	box.add_child(editor_said)
	return box

func edit_reaction(action: Dictionary) -> void:
	editing = action
	editor_label.text = str(action["pattern"])
	editor_field.text = InputProfile.reaction_words(action)
	editor_said.visible = false
	editor.visible = true
	if editor_field.is_inside_tree():
		editor_field.grab_focus()

func close_editor() -> void:
	editing = {}
	editor.visible = false
	editor_said.visible = false

func save_reaction() -> void:
	if editing.is_empty():
		return
	var label: String = str(editing.get("label", ""))
	var kind: String = str(editing["pattern"])
	var on: bool = TypedRead.flag(editing, "on", true)
	var head: String = kind if label.is_empty() and on else ">%s%s %s" % ["" if on else "-", label, kind]
	var parsed: Dictionary = InputProfile.parse_reaction("%s %s" % [head, editor_field.text.strip_edges()])
	if parsed.has("error"):
		editor_said.text = str(parsed["error"])
		editor_said.visible = true
		return
	var into: InputProfile = engine.home_of(editing)
	var under: Dictionary = engine.reactions_without(into, InputProfile.action_key(parsed)).given(kind)
	var under_off: bool = TypedRead.flag(under, "off")
	for field: String in Reactions.FIELDS:
		if on and not under_off and parsed.has(field) and under.has(field) and parsed[field] == under[field]:
			parsed.erase(field)
	var layer: String = "-char " if into == engine.character else ""
	if not on or under_off or TypedRead.flag(parsed, "off") or Reactions.names_field(parsed):
		engine.run_client("reaction", layer + InputProfile.action_line(parsed).trim_prefix("#reaction "))
	elif not Reactions.is_system(editing):
		engine.remove_rule_of(editing)
	close_editor()
	refresh()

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
	var shipped: Array[Dictionary] = []
	for action: Dictionary in engine.effective_actions():
		var rule: String = InputProfile.rule_of(action)
		if rule not in SHOWN or (filter != "all" and filter != rule):
			continue
		if rule == "reaction" and Reactions.is_system(action):
			shipped.append(action)
		else:
			out.append(action)
	if filter == "reaction":
		out.append_array(shipped)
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
	for heading: String in ["On", "Pattern or kind", "Level", "Style", "Zone", "Sound", "From", ""]:
		grid.add_child(HudStyle.label(heading, HudStyle.TINY_SIZE, &"text_dim"))
	for action: Dictionary in shown:
		add_row(action)

func add_row(action: Dictionary) -> void:
	var key: String = str(action["key"])
	var on := CheckBox.new()
	on.name = "On_" + key
	on.button_pressed = bool(action["on"]) and not TypedRead.flag(action, "off")
	on.toggled.connect(func(pressed: bool) -> void:
		engine.set_key_on(key, pressed)
		if InputProfile.rule_of(action) == "reaction":
			refresh.call_deferred())
	grid.add_child(on)
	var pattern := HudStyle.label(str(action["pattern"]), HudStyle.SMALL_SIZE, &"text")
	pattern.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pattern.clip_text = true
	pattern.tooltip_text = "%s (%s)" % [InputProfile.action_line(action), action["layer"]]
	grid.add_child(pattern)
	for words: String in [level_words(action), style_words(action), zone_words(action), sound_words(action),
			str(action["layer"])]:
		grid.add_child(HudStyle.label(words, HudStyle.SMALL_SIZE, &"text_dim"))
	var tools := HBoxContainer.new()
	var edit := Button.new()
	edit.name = "Edit_" + key
	HudStyle.window_button(edit, "Edit")
	edit.pressed.connect(func() -> void:
		var now: Dictionary = engine.rule_now(key)
		if now.is_empty():
			refresh()
		elif InputProfile.rule_of(now) == "reaction":
			edit_reaction(now)
		else:
			edit_requested.emit(now))
	tools.add_child(edit)
	var remove := Button.new()
	remove.name = "Remove_" + key
	remove.visible = not Reactions.is_system(action)
	HudStyle.window_button(remove, "Remove")
	remove.pressed.connect(func() -> void:
		engine.remove_rule_of(action)
		refresh())
	tools.add_child(remove)
	grid.add_child(tools)
