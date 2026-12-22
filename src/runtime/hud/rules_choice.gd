class_name RulesChoice
extends VBoxContainer

signal changed(character: String, words: String)

const HEADING: String = "Keys, aliases and actions"
const NOTHING: String = "Nothing of its own: shipped keys and core"
const NO_FILE: String = "No file yet: shipped keys and core"
const NO_CHARACTER: String = "No character is played: the Core rules alone are in effect."
const KEEP: String = "keep"

var root: String = ""
var character: String = ""
var shown_name: String = ""
var can_change: bool = false
var heading := HudStyle.text(HEADING, HudStyle.SMALL_SIZE, &"text_dim")
var pick := OptionButton.new()
var change := Button.new()
var question := VBoxContainer.new()
var question_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var keep_button := Button.new()
var replace_button := Button.new()
var note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var _choices: Array[PackedStringArray] = []
var _current: int = 0
var _suggested: String = ""
var _others: Dictionary = {}

func _init() -> void:
	name = "RulesChoice"
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(row)
	pick.name = "Pick"
	pick.clip_text = true
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(pick)
	pick.item_selected.connect(func(_index: int) -> void: show_choice())
	row.add_child(pick)
	HudStyle.window_button(change, "Use this", &"", ask)
	change.name = "Change"
	row.add_child(change)
	question.name = "Question"
	question.visible = false
	question.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question.add_child(question_label)
	var answers := HBoxContainer.new()
	answers.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(keep_button, "Keep it", &"", keep_it)
	HudStyle.window_button(replace_button, "Replace it", &"danger", replace_it)
	answers.add_child(keep_button)
	answers.add_child(replace_button)
	question.add_child(answers)
	add_child(question)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.visible = false
	add_child(note)

func show_for(user_root: String, of_character: String, name_shown: String, class_id: String, race_id: String,
		others: Dictionary, usable: bool = true) -> void:
	root = user_root
	character = of_character
	shown_name = name_shown if not name_shown.strip_edges().is_empty() else of_character.capitalize()
	can_change = usable and not character.is_empty()
	question.visible = false
	say("" if not character.is_empty() else NO_CHARACTER)
	fill(ConfigTree.template_for(class_id, race_id), others)

func fill(suggested: String, others: Dictionary) -> void:
	_suggested = suggested
	_others = others
	pick.clear()
	_choices.clear()
	_current = 0
	var setup: Dictionary = ConfigTree.setup_of(root, character)
	var state: String = str(setup["state"])
	var rules: int = int(setup["rules"])
	if state == "own":
		add_choice("%s's own file (%d %s)" % [shown_name, rules, "rule" if rules == 1 else "rules"], KEEP, "")
	elif state == "none":
		add_choice(NO_FILE, KEEP, "")
	if can_change:
		var path: String = ConfigTree.character_path(root, character)
		for kept: String in CharConfigCopy.kept_files(path):
			var held: int = ConfigTree.rules_in(ConfigTree.text_at(kept))
			if held > 0 and ConfigTree.text_at(kept) != ConfigTree.text_at(path):
				add_choice("Kept before: %s (%d %s)" % [kept.get_file(), held, "rule" if held == 1 else "rules"], "", "", kept)
	for id: String in ConfigTree.template_classes():
		if state == "template" and str(setup["id"]) == id:
			_current = _choices.size()
		add_choice("%s starter" % id.capitalize(), id, "")
	for id: String in CharConfigCopy.characters(root):
		if id != InputProfile.slug(character):
			var named: String = str(others.get(id, "")).strip_edges()
			add_choice("Copy of %s" % (named if not named.is_empty() else id.capitalize()), "", id)
	if state == "bare":
		_current = _choices.size()
	add_choice(NOTHING, "", "")
	var wanted: int = _current
	if state == "none" and not suggested.is_empty():
		wanted = _choices.find(PackedStringArray([suggested, "", ""]))
	pick.select(maxi(wanted, 0))
	show_choice()

func add_choice(words: String, class_id: String, from_character: String, kept: String = "") -> void:
	pick.add_item(words)
	_choices.append(PackedStringArray([class_id, from_character, kept]))

func choose(class_id: String, from_character: String = "", kept: String = "") -> bool:
	var index: int = _choices.find(PackedStringArray([class_id, from_character, kept]))
	if index < 0:
		return false
	pick.select(index)
	show_choice()
	return true

func show_choice() -> void:
	question.visible = false
	pick.disabled = not can_change
	change.disabled = not can_change or pick.selected == _current or pick.selected < 0

func asking() -> bool:
	return question.visible and is_visible_in_tree()

func ask() -> void:
	if change.disabled:
		return
	var files: PackedStringArray = CharConfigCopy.players_files(root, character)
	var file: String = ConfigTree.character_path(root, character).get_file()
	if file not in files:
		replace_it()
		return
	question_label.text = "%s holds lines of %s's own. Replace them with: %s? The file is kept beside it as %s." % [
		file, shown_name, pick.get_item_text(pick.selected), CharConfigCopy.backup_path(file)]
	question.visible = true
	if is_visible_in_tree():
		keep_button.focus_mode = Control.FOCUS_ALL
		keep_button.grab_focus()

func keep_it() -> void:
	question.visible = false
	pick.select(_current)
	show_choice()

func replace_it() -> void:
	question.visible = false
	if change.disabled:
		return
	var chosen: PackedStringArray = _choices[pick.selected]
	var words: String = pick.get_item_text(pick.selected)
	var written: PackedStringArray = CharConfigCopy.restart(root, character, chosen[0], chosen[1]) if chosen[2].is_empty() \
		else CharConfigCopy.restore(root, character, chosen[2])
	if written.is_empty():
		say("Nothing changed: %s." % (CharConfigCopy.problem if not CharConfigCopy.problem.is_empty() else "%s's file cannot be written here" % shown_name))
		return
	fill(_suggested, _others)
	say("%s now has: %s.%s" % [shown_name, words,
		" The file before is kept as %s." % written[0].get_file() if written[0].ends_with(CharConfigCopy.BACKUP) else ""])
	changed.emit(character, note.text)

func say(words: String) -> void:
	note.text = words
	note.visible = not words.is_empty()
