class_name CharCopyResetDialog
extends PanelContainer

signal chosen(class_id: String, from_character: String)

const NO_CHARACTER: String = "No character is played: the Core rules alone are in effect."

var character: String = ""
var title := HudStyle.label("Copy / Reset Character", HudStyle.WINDOW_SIZE, &"title")
var intro := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var others := OptionButton.new()
var classes := OptionButton.new()
var copy_button := Button.new()
var reset_button := Button.new()
var wipe_button := Button.new()
var close_button := Button.new()
var note := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var _other_ids: PackedStringArray = []
var _class_ids: PackedStringArray = []

func _init() -> void:
	name = "CharCopyResetDialog"
	visible = false
	WindowPlace.fit(self, &"compact")
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	var head_gap := Control.new()
	head_gap.custom_minimum_size.y = 4.0
	column.add_child(head_gap)
	for label: Label in [intro, note]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(intro)
	others.name = "CopyFrom"
	classes.name = "ResetTo"
	copy_button.name = "Copy"
	reset_button.name = "Reset"
	wipe_button.name = "Wipe"
	column.add_child(row("Copy from another character:", others,
		HudStyle.window_button(copy_button, "Copy", &"", func() -> void: pick(others, _other_ids, true))))
	column.add_child(row("Reset to class template:", classes,
		HudStyle.window_button(reset_button, "Reset", &"", func() -> void: pick(classes, _class_ids, false))))
	HudStyle.window_button(wipe_button, "Wipe overrides", &"danger", func() -> void: chosen.emit("", ""))
	column.add_child(note)
	column.add_child(HudStyle.window_foot([] as Array[Button], [wipe_button] as Array[Button]))

func row(words: String, picker: OptionButton, button: Button) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", HudStyle.GAP)
	var label: Label = HudStyle.label(words, HudStyle.SMALL_SIZE, &"text")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	picker.custom_minimum_size.x = 150.0
	line.add_child(picker)
	line.add_child(button)
	return line

func pick(picker: OptionButton, ids: PackedStringArray, copying: bool) -> void:
	if picker.selected < 0 or picker.selected >= ids.size():
		return
	var id: String = ids[picker.selected]
	chosen.emit("" if copying else id, id if copying else "")

func open(played: String, characters: PackedStringArray, class_ids: PackedStringArray,
		display_label: String = "", other_labels: Dictionary = {}) -> void:
	character = played
	var own: String = InputProfile.slug(played)
	_other_ids = []
	others.clear()
	for id: String in characters:
		if id != own:
			_other_ids.append(id)
			var shown_other: String = str(other_labels.get(id, "")).strip_edges()
			others.add_item(shown_other if not shown_other.is_empty() else id.capitalize())
	_class_ids = class_ids.duplicate()
	classes.clear()
	for id: String in _class_ids:
		classes.add_item(id.capitalize() + " starter")
	var label: String = display_label.strip_edges() if not display_label.strip_edges().is_empty() else played.capitalize()
	title.text = "Copy / Reset Character (%s)" % label if not played.is_empty() else "Copy / Reset Character"
	intro.text = ("Replaces %s's own rules; the file before is kept as a .bak backup first." % label) if not played.is_empty() else NO_CHARACTER
	wipe_button.text = "Wipe %s's overrides (keep System + Core)" % label if not played.is_empty() else "Wipe overrides"
	copy_button.disabled = played.is_empty() or _other_ids.is_empty()
	reset_button.disabled = played.is_empty() or _class_ids.is_empty()
	wipe_button.disabled = played.is_empty()
	others.disabled = copy_button.disabled
	classes.disabled = reset_button.disabled
	note.text = ""
	visible = true

func done(words: String) -> void:
	note.text = words

func close() -> void:
	visible = false
