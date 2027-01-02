class_name CharCopyResetDialog
extends PanelContainer

signal changed(character: String, words: String)
signal slots_copy_requested(from_character: String, to_character: String)
signal bindings_reset_asked
signal ai_docs_asked

const TITLE: String = "Copy, Reset & Import Rules"

var title := HudStyle.label(TITLE, HudStyle.WINDOW_SIZE, &"title")
var intro := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var rules := RulesChoice.new()
var ai_button := Button.new()
var reset_keys_button := Button.new()
var close_button := Button.new()
var question := VBoxContainer.new()
var question_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"warning")
var keep_button := Button.new()
var replace_button := Button.new()
var note := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")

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
	ai_button.name = "ImportAi"
	reset_keys_button.name = "ResetShippedKeys"
	rules.allow_slot_copy = true
	rules.changed.connect(func(character: String, words: String) -> void: changed.emit(character, words))
	rules.slots_copy_requested.connect(func(from_char: String, to_char: String) -> void: slots_copy_requested.emit(from_char, to_char))
	column.add_child(rules)
	HudStyle.window_button(ai_button, "AI Setup & Convert…", &"", func() -> void: ai_docs_asked.emit())
	HudStyle.tint(ai_button, &"accent")
	column.add_child(action_card(
		"Import from another MUD client",
		"Copy or save an AI prompt and language guide to convert powwow, TinTin++, Mudlet or JMC scripts.",
		ai_button))
	column.add_child(action_card(
		"Reset bindings to shipped defaults",
		"Clears custom key and mouse bindings in Core and this character; keeps aliases, actions, gags and variables.",
		HudStyle.window_button(reset_keys_button, "Reset bindings", &"danger", ask_reset)))
	question.name = "Question"
	question.visible = false
	question.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question.add_child(question_label)
	var answers := HBoxContainer.new()
	answers.add_theme_constant_override("separation", HudStyle.GAP)
	answers.add_child(HudStyle.window_button(keep_button, "Keep them", &"", func() -> void: question.visible = false))
	answers.add_child(HudStyle.window_button(replace_button, "Reset them", &"danger", reset))
	question.add_child(answers)
	column.add_child(question)
	column.add_child(note)

func action_card(heading: String, explain: String, button: Button) -> PanelContainer:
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
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(button)
	return card

func open(user_root: String, played: String, display_label: String, class_id: String, race_id: String,
		other_labels: Dictionary = {}) -> void:
	var label: String = display_label.strip_edges() if not display_label.strip_edges().is_empty() else played.capitalize()
	title.text = "%s (%s)" % [TITLE, label] if not played.is_empty() else TITLE
	intro.text = "What a character starts from: a class starter, another character's file or nothing. Graphics, Sound and HUD settings are untouched."
	rules.show_for(user_root, played, label, class_id, race_id, other_labels)
	note.text = ""
	question.visible = false
	DialogStack.present(self)

func ask_reset() -> void:
	var own: String = " and %s" % ConfigTree.character_path(rules.root, rules.character).get_file() if not rules.character.is_empty() else ""
	question_label.text = ("Every key and click of your own goes out of core.txt%s. Those in core.txt belong to all your characters and go "
		+ "for every one of them. Reset them? Each file is kept beside itself as .bak.") % own
	question.visible = true

func reset() -> void:
	question.visible = false
	reset_keys_button.disabled = true
	bindings_reset_asked.emit()

func done(words: String) -> void:
	reset_keys_button.disabled = false
	note.text = words

func close() -> void:
	visible = false
