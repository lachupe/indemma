class_name LineFateDialog
extends PanelContainer

signal closed
signal saved(lines: PackedStringArray)
signal failed(text: String)

const LEVEL_KEEP: int = -1

var fates_source: Callable
var rule_source: Callable
var save_rules: Callable
var sample: String = ""
var ansi: String = ""
var given: Dictionary = {}
var tags: PackedStringArray = []
var about: String = ""
var editing: Dictionary = {}
var saving: bool = false
var _attempt: int = 0

var title := HudStyle.label("Edit Line Fate", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var line_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
var winner_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var pattern_field := LineEdit.new()
var match_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var level_button := OptionButton.new()
var colour_button := OptionButton.new()
var bold_box := CheckBox.new()
var attention_button := OptionButton.new()
var error_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"warning")
var cancel_button := Button.new()
var save_button := Button.new()

func _init() -> void:
	name = "LineFateDialog"
	visible = false
	custom_minimum_size.x = WindowPlace.class_width(&"compact", Vector2.ZERO)
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "Close"
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	HudStyle.group_heading(column, "Line")
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(line_label)
	winner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(winner_label)
	HudStyle.group_heading(column, "Pattern")
	pattern_field.name = "Pattern"
	pattern_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	pattern_field.text_changed.connect(func(_text: String) -> void: refresh())
	column.add_child(pattern_field)
	column.add_child(match_label)
	HudStyle.group_heading(column, "Log level")
	level_button.name = "Level"
	level_button.add_item("Leave as it is", 0)
	level_button.set_item_metadata(0, LEVEL_KEEP)
	level_button.add_item("0 · Gagged (out of the Log)", 1)
	level_button.set_item_metadata(1, 0)
	for level: int in range(1, 11):
		level_button.add_item(str(level), level + 1)
		level_button.set_item_metadata(level + 1, level)
	level_button.item_selected.connect(func(_index: int) -> void: refresh())
	column.add_child(level_button)
	HudStyle.group_heading(column, "Mark")
	var mark_row := HFlowContainer.new()
	mark_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	colour_button.name = "Colour"
	colour_button.add_item("No colour")
	for colour: String in LineFates.PALETTE:
		colour_button.add_item(colour)
	colour_button.item_selected.connect(func(_index: int) -> void: refresh())
	mark_row.add_child(colour_button)
	bold_box.name = "Bold"
	bold_box.text = "Bold"
	bold_box.toggled.connect(func(_on: bool) -> void: refresh())
	mark_row.add_child(bold_box)
	attention_button.name = "Attention"
	for words: String in ["Colour only", "Pulse", "Notice"]:
		attention_button.add_item(words)
	mark_row.add_child(attention_button)
	column.add_child(mark_row)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.visible = false
	column.add_child(error_label)
	HudStyle.window_button(cancel_button, "Cancel")
	HudStyle.window_button(save_button, "Save", &"primary")
	column.add_child(HudStyle.window_foot([cancel_button, save_button] as Array[Button]))
	cancel_button.pressed.connect(close)
	save_button.pressed.connect(save)
	pattern_field.text_submitted.connect(func(_text: String) -> void:
		if not save_button.disabled:
			save())

func open_for(entry_or_text: Variant, gag: bool = false) -> void:
	editing = {}
	_attempt += 1
	var entry: Dictionary = entry_or_text if entry_or_text is Dictionary else {}
	var plain: String = str(entry.get("plain", AnsiText.strip(str(entry.get("text", ""))))) if entry_or_text is Dictionary else str(entry_or_text)
	var fates: LineFates = fates_source.call() if fates_source.is_valid() else null
	sample = fates.clean(plain) if fates != null else plain.strip_edges()
	ansi = str(entry.get("text", ""))
	given = {}
	tags = PackedStringArray(TypedRead.arr_of(entry.get("tags", [])))
	about = TypedRead.text(entry, "about")
	if entry.has("priority"):
		given = {"level": int(entry.get("ranked", entry["priority"])), "route": str(entry.get("route", "log")), "rule": str(entry.get("rule", "")), "kind": str(entry.get("kind", ""))}
	line_label.text = sample
	pattern_field.text = "^" + LineFates.literal_text(sample) if not sample.is_empty() else ""
	level_button.select(1 if gag else 0)
	while colour_button.item_count > LineFates.PALETTE.size() + 1:
		colour_button.remove_item(colour_button.item_count - 1)
	colour_button.select(0)
	bold_box.set_pressed_no_signal(false)
	attention_button.select(0)
	var shown: Dictionary = fates.explain_line(sample, ansi, false, given, tags, about) if fates != null else {}
	winner_label.text = winner_words(shown)
	show_error("")
	if saving:
		show_saving()
	refresh()
	visible = true

func open_rule(action: Dictionary) -> void:
	open_for("")
	editing = action.duplicate()
	sample = ""
	line_label.text = "Editing: %s" % InputProfile.action_line(action)
	winner_label.text = ""
	pattern_field.text = str(action["pattern"])
	match InputProfile.rule_of(action):
		"gag":
			level_button.select(1)
		"level":
			level_button.select(int(action["level"]) + 1)
		"mark":
			level_button.select(0)
			var named: String = str(action.get("colour", ""))
			var colour: int = LineFates.PALETTE.keys().find(named)
			if colour < 0 and not named.is_empty():
				colour_button.add_item(named)
				colour = colour_button.item_count - 2
			colour_button.select(colour + 1 if colour >= 0 else 0)
			bold_box.set_pressed_no_signal(bool(action.get("bold", false)))
			attention_button.select(clampi(int(action.get("attention", 1)) - 1, 0, 2))
	refresh()

static func winner_words(shown: Dictionary) -> String:
	if shown.is_empty():
		return ""
	var level: Dictionary = {}
	for decision: Dictionary in shown.get("decisions", []):
		if str(decision["field"]) == "level":
			level = decision
	var by: String = "the shipped ranking" if bool(level.get("shipped", true)) else str(level.get("source", ""))
	return "Now: level %d by %s" % [int(shown.get("level", 2)), by]

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func level_choice() -> int:
	return int(level_button.get_item_metadata(level_button.selected))

func colour_choice() -> String:
	return "" if colour_button.selected == 0 else colour_button.get_item_text(colour_button.selected)

func marks() -> bool:
	return not colour_choice().is_empty() or bold_box.button_pressed

func rule_lines() -> Array[Array]:
	var pattern: String = pattern_field.text.strip_edges()
	var lines: Array[Array] = []
	var level: int = level_choice()
	if level == 0:
		lines.append(["gag", pattern])
	elif level > 0:
		lines.append(["level", "%s=%d" % [pattern.replace("=", "\\="), level]])
	if marks():
		var rule: Dictionary = {"rule": "mark", "colour": colour_choice(), "bold": bold_box.button_pressed,
			"attention": attention_button.selected + 1}
		var slot: int = TypedRead.int_of(editing, "part_slot")
		rule["part_slot"] = slot if slot in LineFates.slots_of(pattern) else 0
		rule["part_text"] = TypedRead.text(editing, "part_text")
		lines.append(["mark", "%s=%s" % [pattern.replace("=", "\\="), InputProfile.mark_words(rule)]])
	return lines if editing.is_empty() else headed(lines)

func headed(lines: Array[Array]) -> Array[Array]:
	var label: String = TypedRead.text(editing, "label")
	var off: String = "" if TypedRead.flag(editing, "on", true) else "-"
	var labelled: int = maxi(0, lines.find_custom(func(line: Array) -> bool: return str(line[0]) == InputProfile.rule_of(editing)))
	for at: int in range(lines.size()):
		var head: String = off + (label if at == labelled else "")
		if not head.is_empty():
			lines[at][1] = ">%s %s" % [head, lines[at][1]]
	return lines

func refresh() -> void:
	var fates: LineFates = fates_source.call() if fates_source.is_valid() else null
	var pattern: String = pattern_field.text.strip_edges()
	var why: String = "an empty pattern"
	if not pattern.is_empty():
		why = fates.error_of(pattern) if fates != null else ""
	if not why.is_empty():
		match_label.text = "Not a pattern: %s" % why
	elif sample.is_empty():
		match_label.text = "Pattern valid"
	else:
		match_label.text = "Matches this line" if fates != null and fates.matches_in(pattern, sample) else "Does not match this line"
	save_button.disabled = saving or not why.is_empty() or rule_lines().is_empty()

func show_error(text: String) -> void:
	HudStyle.tint(error_label, &"warning")
	error_label.text = text
	error_label.visible = not text.is_empty()

func show_saving() -> void:
	show_error("Saving…")
	HudStyle.tint(error_label, &"text_dim")

func save() -> void:
	if saving:
		return
	if not save_rules.is_valid():
		show_error("No rules to save to.")
		return
	if not editing.is_empty() and rule_source.is_valid():
		var now: Dictionary = rule_source.call(InputProfile.action_key(editing))
		editing["on"] = TypedRead.flag(now, "on", TypedRead.flag(editing, "on", true))
	var lines: Array[Array] = rule_lines()
	saving = true
	save_button.disabled = true
	show_saving()
	save_rules.call(lines, editing, answered.bind(lines, _attempt, not editing.is_empty()))

func answered(error: String, lines: Array[Array], attempt: int, edited: bool) -> void:
	saving = false
	show_error("")
	refresh()
	var here: bool = visible and attempt == _attempt
	if not error.is_empty():
		var why: String = "Not saved: %s.%s" % [error, " The old rule stands." if edited else ""]
		if here:
			show_error(why)
		else:
			failed.emit(why)
		return
	var written: PackedStringArray = []
	for line: Array in lines:
		written.append("#%s %s" % [line[0], line[1]])
	saved.emit(written)
	if here:
		close()
