class_name RulesChoice
extends VBoxContainer

signal changed(character: String, words: String)
signal slots_copy_requested(from_character: String, to_character: String)

const HEADING: String = "Keys, aliases and actions"
const NOTHING: String = "Nothing of its own: shipped keys and core"
const NO_FILE: String = "No file yet: shipped keys and core"
const NO_CHARACTER: String = "No character is played: the Core rules alone are in effect."
const KEEP: String = "keep"

var root: String = ""
var character: String = ""
var shown_name: String = ""
var can_change: bool = false
var allow_slot_copy: bool = false
var heading := HudStyle.text(HEADING, HudStyle.SMALL_SIZE, &"text_dim")
var pick := OptionButton.new()
var change := Button.new()
var copy_slots_box := CheckBox.new()
var question := VBoxContainer.new()
var question_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var keep_button := Button.new()
var replace_button := Button.new()
var note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var _choices: Array[PackedStringArray] = []
var _current: int = 0
var _suggested: String = ""
var _others: Dictionary = {}
var _busy: bool = false
var _reading: int = 0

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
	copy_slots_box.name = "CopyActionSlots"
	copy_slots_box.text = "Also copy action bar slots"
	copy_slots_box.button_pressed = true
	copy_slots_box.visible = false
	copy_slots_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(copy_slots_box)
	add_child(copy_slots_box)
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
	_suggested = ConfigTree.template_for(class_id, race_id)
	_others = others
	read_standing()

func read_standing() -> void:
	_reading += 1
	pick.clear()
	_choices.clear()
	wait(true)
	IoQueue.ask(CharConfigCopy.standing.bind(root, character, can_change), ConfigTree.folder(root), take_standing.bind(_reading))

func take_standing(standing: Dictionary, reading: int) -> void:
	if reading == _reading:
		_busy = false
		fill(standing)

func wait(busy: bool) -> void:
	_busy = busy
	show_choice()

func fill(standing: Dictionary) -> void:
	_current = 0
	var setup: Dictionary = standing["setup"]
	var state: String = str(setup["state"])
	var rules: int = int(setup["rules"])
	if state == "own":
		add_choice("%s's own file (%d %s)" % [shown_name, rules, "rule" if rules == 1 else "rules"], KEEP, "")
	elif state == "none":
		add_choice(NO_FILE, KEEP, "")
	var before: Dictionary = standing["kept"]
	for kept: String in before:
		var held: int = int(before[kept])
		add_choice("Kept before: %s (%d %s)" % [kept.get_file(), held, "rule" if held == 1 else "rules"], "", "", kept)
	for id: String in ConfigTree.template_classes():
		if state == "template" and str(setup["id"]) == id:
			_current = _choices.size()
		add_choice("%s starter" % id.capitalize(), id, "")
	for id: String in standing["characters"]:
		if id != InputProfile.slug(character):
			var named: String = str(_others.get(id, "")).strip_edges()
			add_choice("Copy of %s" % (named if not named.is_empty() else id.capitalize()), "", id)
	if state == "bare":
		_current = _choices.size()
	add_choice(NOTHING, "", "")
	var wanted: int = _current
	if state == "none" and not _suggested.is_empty():
		wanted = _choices.find(PackedStringArray([_suggested, "", ""]))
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
	pick.disabled = not can_change or _busy
	change.disabled = pick.disabled or pick.selected == _current or pick.selected < 0
	var from_other: bool = pick.selected >= 0 and pick.selected < _choices.size() and not _choices[pick.selected][1].is_empty()
	copy_slots_box.visible = allow_slot_copy and can_change and from_other
	copy_slots_box.disabled = pick.disabled

func asking() -> bool:
	return question.visible and is_visible_in_tree()

func ask() -> void:
	if change.disabled:
		return
	wait(true)
	IoQueue.ask(CharConfigCopy.players_files.bind(root, character), ConfigTree.folder(root), take_files.bind(_reading))

func take_files(files: PackedStringArray, reading: int) -> void:
	if reading != _reading:
		return
	wait(false)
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
	var want_slots: bool = copy_slots_box.visible and copy_slots_box.button_pressed and not chosen[1].is_empty()
	wait(true)
	IoQueue.ask(CharConfigCopy.restart.bind(root, character, chosen[0], chosen[1]) if chosen[2].is_empty()
		else CharConfigCopy.restore.bind(root, character, chosen[2]), ConfigTree.folder(root),
		replaced.bind(character, shown_name, pick.get_item_text(pick.selected), _reading, chosen[1] if want_slots else ""))

func replaced(made: CharConfigCopy.Outcome, of_character: String, named: String, words: String, reading: int, copy_slots_from: String = "") -> void:
	var here: bool = reading == _reading
	if here:
		wait(false)
	if not made.why.is_empty():
		if here:
			say(made.refused("Nothing changed"))
		return
	var told: String = "%s now has: %s.%s" % [named, words,
		" The file before is kept as %s." % made.files[0].get_file() if made.files[0].ends_with(CharConfigCopy.BACKUP) else ""]
	if not copy_slots_from.is_empty():
		slots_copy_requested.emit(copy_slots_from, of_character)
	if here:
		read_standing()
		say(told)
	changed.emit(of_character, told)

func say(words: String) -> void:
	note.text = words
	note.visible = not words.is_empty()
