class_name CharCopyResetDialog
extends PanelContainer

signal chosen(class_id: String, from_character: String)
signal bindings_reset_asked
signal ai_docs_asked

const NO_CHARACTER: String = "No character is played: the Core rules alone are in effect."

var character: String = ""
var title := HudStyle.label("Copy, Reset & Import Rules", HudStyle.WINDOW_SIZE, &"title")
var intro := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var others := OptionButton.new()
var classes := OptionButton.new()
var copy_button := Button.new()
var reset_button := Button.new()
var ai_button := Button.new()
var reset_keys_button := Button.new()
var wipe_button := Button.new()
var close_button := Button.new()
var note := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var _other_ids: PackedStringArray = []
var _class_ids: PackedStringArray = []

func _init() -> void:
	name = "CharCopyResetDialog"
	visible = false
	WindowPlace.fit(self, &"list")
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	for label: Label in [intro, note]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(intro)
	others.name = "CopyFrom"
	classes.name = "ResetTo"
	copy_button.name = "Copy"
	reset_button.name = "Reset"
	ai_button.name = "ImportAi"
	reset_keys_button.name = "ResetShippedKeys"
	wipe_button.name = "Wipe"
	column.add_child(action_card(
		"Copy from another character",
		"Replaces this character's bindings, aliases, actions, gags and variables with another character's file (.bak kept).",
		others, HudStyle.window_button(copy_button, "Copy", &"", func() -> void: pick(others, _other_ids, true))))
	column.add_child(action_card(
		"Reset to class starter template",
		"Starts fresh from a shipped class starter (Mage, Warrior, etc.); Graphics, Sound and HUD settings are untouched.",
		classes, HudStyle.window_button(reset_button, "Reset", &"", func() -> void: pick(classes, _class_ids, false))))
	HudStyle.window_button(ai_button, "AI Setup & Convert…", &"", func() -> void: ai_docs_asked.emit())
	HudStyle.tint(ai_button, &"accent")
	column.add_child(action_card(
		"Import from another MUD client",
		"Copy or save an AI prompt and language guide to convert powwow, TinTin++, Mudlet or JMC scripts.",
		null, ai_button))
	column.add_child(action_card(
		"Reset bindings to shipped defaults",
		"Clears custom key and mouse bindings in Core and this character; keeps aliases, actions, gags and variables.",
		null, HudStyle.window_button(reset_keys_button, "Reset bindings", &"danger", func() -> void: bindings_reset_asked.emit())))
	HudStyle.window_button(wipe_button, "Wipe overrides", &"danger", func() -> void: chosen.emit("", ""))
	column.add_child(note)
	column.add_child(HudStyle.window_foot([] as Array[Button], [wipe_button] as Array[Button]))

func action_card(heading: String, explain: String, picker: OptionButton, button: Button) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", HudStyle.GAP)
	card.add_child(line)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	var title_label: Label = HudStyle.label(heading, HudStyle.SMALL_SIZE, &"text")
	HudStyle.embolden(title_label)
	var desc_label: Label = HudStyle.label(explain, HudStyle.TINY_SIZE, &"text_dim")
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(title_label)
	words.add_child(desc_label)
	line.add_child(words)
	if picker != null:
		picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		picker.custom_minimum_size.x = 160.0
		picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(picker)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(button)
	return card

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
	title.text = "Copy, Reset & Import Rules (%s)" % label if not played.is_empty() else "Copy, Reset & Import Rules"
	intro.text = ("Applies to Client Settings rules only (bindings, aliases, actions, gags, variables); %s's previous file is saved as .bak." % label) if not played.is_empty() else NO_CHARACTER
	wipe_button.text = "Wipe %s's overrides (keep System + Core)" % label if not played.is_empty() else "Wipe overrides"
	copy_button.disabled = played.is_empty() or _other_ids.is_empty()
	reset_button.disabled = played.is_empty() or _class_ids.is_empty()
	wipe_button.disabled = played.is_empty()
	others.disabled = copy_button.disabled
	classes.disabled = reset_button.disabled
	note.text = ""
	DialogStack.present(self)

func done(words: String) -> void:
	note.text = words

func close() -> void:
	visible = false
