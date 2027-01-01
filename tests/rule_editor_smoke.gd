# tier: fast
extends "res://tests/test_support.gd"

const CORE: String = "# Mine\n#alias zz=say zz\n\n# --- Travel\n# Ways to go.\n#alias aa=say aa\n#alias gg=say core\n\n# --- Fight\n#alias kk=kill $target\n#level tells=7\n#action >hail ^You hail=say hail\n"
const OWN: String = "#include core\n#alias gg=say mine\n#gag >rain ^Rain falls\n"

var engine: CommandEngine
var dialog: KeysDialog
var rules: String

func _initialize() -> void:
	call_deferred("run")

static func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func said_by(tree: ConfigTree, layer: InputProfile) -> PackedStringArray:
	var said: Array[String] = []
	var hear: Callable = func(answer: RuleSave.Answer) -> void:
		for line: String in answer.said:
			said.append(line)
	tree.saved.connect(hear)
	tree.save(layer)
	tree.saved.disconnect(hear)
	return PackedStringArray(said)

func core_text() -> String:
	return ConfigTree.text_at(ConfigTree.core_path(rules))

func own_text() -> String:
	return ConfigTree.text_at(ConfigTree.character_path(rules, "idwar"))

func row_of(named: String, origin: String = "") -> int:
	return dialog.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == named and (origin.is_empty() or str(row[3]) == origin))

func names() -> Array[String]:
	var out: Array[String] = []
	for row: Array in dialog.shown:
		out.append(str(row[0]))
	return out

func item_at(index: int) -> TreeItem:
	var item: TreeItem = dialog.list.get_root()
	while item != null and (item.get_metadata(0) == null or int(item.get_metadata(0)) != index):
		item = item.get_next_in_tree()
	return item

func heads() -> Array[String]:
	var out: Array[String] = []
	var item: TreeItem = dialog.list.get_root().get_first_child()
	while item != null:
		out.append(item.get_text(0))
		item = item.get_next()
	return out

func run() -> void:
	rules = test_path("rule_editor")
	write(ConfigTree.core_path(rules), CORE)
	write(ConfigTree.character_path(rules, "idwar"), OWN)
	engine = CommandEngine.new()
	engine.tree.root = rules
	engine.core = engine.tree.read_core()
	engine.character = engine.tree.read_character("idwar")
	engine.shipped = engine.tree.system()
	engine.restack()
	engine.changed.connect(func(_kind: String, layer: InputProfile) -> void: engine.tree.save(layer))
	dialog = KeysDialog.new()
	root.add_child(dialog)
	dialog.engine = engine
	dialog.open()
	await settle()
	listed()
	edited()
	neighbours()
	names_taken()
	outside()
	raw_lines()
	system_lines()
	opened()
	dialog.queue_free()
	await settle()
	end_test(0)

func listed() -> void:
	dialog.show_tab("aliases")
	dialog.set_layer_filter("core")
	check(names() == ["zz", "aa", "gg", "kk"], "one file is shown in its own order: %s" % [names()])
	check(heads().size() == 3 and heads()[1].contains("Travel") and heads()[2].contains("Fight"), "under its section headings: %s" % [heads()])
	dialog.set_layer_filter("all")
	check(row_of("gg", "core") < 0 and row_of("gg", "character:idwar") >= 0, "of two lines for one alias the one that counts is listed")
	dialog.overridden_box.button_pressed = true
	var over: int = row_of("gg", "core")
	check(over >= 0, "Show overridden lists the other one too")
	if over >= 0:
		var item: TreeItem = item_at(over)
		check(item.get_text(0) == "gg" and not item.get_text(1).is_empty(), "with its name and what it does: %s, %s" % [item.get_text(0), item.get_text(1)])
		check(item.get_cell_mode(0) == TreeItem.CELL_MODE_CUSTOM and item.get_tooltip_text(2).contains("wins"), "struck through, and what wins is said: %s" % item.get_tooltip_text(2))
		var standing: int = dialog.shown.filter(func(row: Array) -> bool: return str(row[RuleRows.INFO]["over"]).is_empty()).size()
		check(dialog.count_label.text.contains("Showing %d effective" % standing) and dialog.count_label.text.contains("%d overridden" % (dialog.shown.size() - standing)),
			"the count tells the two apart: %s" % dialog.count_label.text)
	var by_name: Array[String] = names()
	var sorted: Array[String] = by_name.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	check(by_name == sorted, "by name at first: %s" % [by_name])
	dialog.set_sort(RuleRows.BY_FILE)
	var ranks: Array[int] = []
	for row: Array in dialog.shown:
		ranks.append(int(row[RuleRows.INFO]["rank"]))
	var in_rank: Array[int] = ranks.duplicate()
	in_rank.sort()
	check(ranks == in_rank and heads().has("core"), "by file each file stands together: %s" % [heads()])
	check(dialog.shown.all(func(row: Array) -> bool: return not str(row[3]).is_empty()), "every row says where it is from")
	dialog.set_sort(RuleRows.BY_NAME)
	dialog.overridden_box.button_pressed = false

func edited() -> void:
	dialog.set_layer_filter("core")
	dialog.pick(row_of("aa"))
	dialog.input_field.text = "bb"
	dialog.save_entry()
	check(core_text() == CORE.replace("#alias aa=say aa", "#alias bb=say aa"), "renamed where it stands, every other line as it was: %s" % core_text())
	check(not engine.core.aliases.has("aa") and engine.core.aliases.has("bb"), "and the old name is gone")
	dialog.new_entry()
	dialog.layer_picker.select(0)
	dialog.fill_sections()
	var travel: int = -1
	for at: int in dialog.section_picker.item_count:
		if dialog.section_picker.get_item_text(at) == "Travel":
			travel = at
	check(travel > 0, "a new line can be put in a section of the file")
	dialog.section_picker.select(maxi(travel, 0))
	dialog.input_field.text = "nn"
	dialog.command_field.text = "north"
	dialog.save_entry()
	check(core_text().contains("#alias gg=say core\n#alias nn=north\n"), "it stands at that section's end: %s" % core_text())
	dialog.new_entry()
	dialog.layer_picker.select(0)
	dialog.input_field.text = "bad name"
	dialog.command_field.text = "north"
	var before: String = core_text()
	dialog.save_entry()
	check(core_text() == before and dialog.note.text.begins_with("Not saved"), "a name that is none is refused: %s" % dialog.note.text)
	dialog.set_layer_filter("all")

func neighbours() -> void:
	var held: String = "# --- Kinds\n#alias first=say first\n#event >enter room=#status $event.name\n#quick -room 12 Rest=rest\n#bind F9=#slot 2 Idle=#action !hail\n#alias last=say last\n"
	write(ConfigTree.core_path(rules), core_text() + held)
	engine.core = engine.tree.read_core()
	engine.restack()
	dialog.show_tab("aliases")
	dialog.set_layer_filter("core")
	for edit: Array in [["first", "say 1st"], ["last", "say 3rd"], ["zz", "say far"]]:
		dialog.pick(row_of(edit[0]))
		dialog.command_field.text = edit[1]
		dialog.save_entry()
	check(core_text().ends_with(held.replace("say first", "say 1st").replace("say last", "say 3rd")),
		"an event, a place's button and a slot's switch keep place and text when their neighbours change: %s" % core_text())
	check(core_text().contains("#alias zz=say far"), "and when a line far off does")
	dialog.pick(row_of("first"))
	dialog.input_field.text = "renamed"
	dialog.save_entry()
	check(core_text().contains("#alias renamed=say 1st\n#event >enter room=#status $event.name\n#quick -room 12 Rest=rest\n"),
		"and through a rename beside them: %s" % core_text())
	dialog.set_layer_filter("all")

func names_taken() -> void:
	dialog.show_tab("aliases")
	dialog.set_layer_filter("core")
	var before: String = core_text()
	dialog.pick(row_of("kk"))
	dialog.input_field.text = "zz"
	dialog.save_entry()
	check(core_text() == before and dialog.note.text.contains("Not saved") and dialog.note.text.contains("zz"),
		"a rename onto a name that stands there is refused: %s" % dialog.note.text)
	dialog.new_entry()
	dialog.layer_picker.select(0)
	dialog.input_field.text = "zz"
	dialog.command_field.text = "say new"
	dialog.save_entry()
	check(core_text() == before, "and so is a new line of that name")
	dialog.set_layer_filter("all")
	dialog.show_tab("bindings")
	dialog.new_entry()
	dialog.layer_picker.select(0)
	dialog.input_field.text = "F9"
	dialog.command_field.text = "say nine"
	dialog.save_entry()
	check(core_text() == before and dialog.save_button.text == KeysDialog.MOVE_WORDS, "a key of the player's own is asked about first: %s" % dialog.note.text)
	dialog.save_entry()
	check(core_text().contains("#bind F9=say nine") and not core_text().contains("#slot 2 Idle"), "and replaced at the second press")

func outside() -> void:
	dialog.show_tab("aliases")
	dialog.set_layer_filter("core")
	write(ConfigTree.core_path(rules), core_text() + "#alias byhand=say by hand\n")
	dialog.pick(row_of("kk"))
	dialog.input_field.text = "kill"
	dialog.save_entry()
	check(core_text().contains("#alias byhand=say by hand\n") and core_text().contains("#alias kill=kill $target"),
		"a line added in another editor stays through a rename here: %s" % core_text())
	check(row_of("byhand") >= 0, "and is listed")
	dialog.pick(row_of("kill"))
	dialog.input_field.text = "kk"
	dialog.save_entry()
	dialog.set_layer_filter("all")

func raw_lines() -> void:
	dialog.show_tab("gags")
	var level: int = dialog.shown.find_custom(func(row: Array) -> bool: return str(row[1]) == "level" and str(row[3]) == "core")
	check(level >= 0, "level line rule is listed in Line Rules: %s" % [names()])
	if level >= 0:
		dialog.pick(level)
		check(not dialog.raw_line and dialog.line_rule_form.visible and dialog.line_rule_form.current_kind() == "level"
			and dialog.line_rule_form.level_picker.get_selected_id() == 7,
			"a #level line opens in the structured LineRuleForm")
		dialog.line_rule_form.level_picker.select(dialog.line_rule_form.level_picker.get_item_index(4))
		dialog.save_entry()
		check(core_text().contains("#level tells=4") and not core_text().contains("#level tells=7"),
			"level edit saves cleanly in place: %s" % core_text())
	var gag: int = row_of(">rain ^Rain falls")
	check(gag >= 0, "the character's gag is listed")
	if gag >= 0:
		dialog.switch_row(gag, false)
		check(own_text().contains("#gag >-rain ^Rain falls"), "its tick switches the gag, which stays a gag: %s" % own_text())
	dialog.show_tab("actions")
	var raw_evt: int = dialog.shown.find_custom(func(row: Array) -> bool: return bool(row[RuleRows.INFO]["raw"]) and str(row[2]).begins_with("#event"))
	check(raw_evt >= 0, "an unsupported #event line still falls back to raw_line cleanly")
	if raw_evt >= 0:
		dialog.pick(raw_evt)
		check(dialog.raw_line and dialog.command_field.visible and not dialog.input_field.visible, "as the whole line")
		var evt_line: String = dialog.command_field.text
		dialog.command_field.text = "#alias other=x"
		dialog.check_syntax()
		check(dialog.save_button.disabled, "it cannot turn into another kind")
		dialog.command_field.text = evt_line
		dialog.check_syntax()

func system_lines() -> void:
	dialog.show_tab("bindings")
	var shipped: int = dialog.shown.find_custom(func(row: Array) -> bool: return str(row[3]) == "system" and str(row[1]) == InputBindings.PLAY and not ":" in str(row[0]))
	check(shipped >= 0, "the shipped bindings are listed")
	if shipped < 0:
		return
	var input: String = str(dialog.shown[shipped][0])
	dialog.pick(shipped)
	check(dialog.layer_picker.selected == 1, "a shipped line is saved to the character by default")
	dialog.command_field.text = "say my own"
	var core_before: String = core_text()
	dialog.save_entry()
	check(engine.character.bindings.get("play|" + input, "") == "say my own" and own_text().contains("say my own") and core_text() == core_before,
		"Save writes the player's own line over it: %s" % own_text())
	check(said_by(engine.tree, engine.shipped[0]).size() == 1, "a shipped file is never written")

func opened() -> void:
	var asked: Array[String] = []
	dialog.file_asked.connect(func(path: String) -> void: asked.append(path))
	dialog.show_tab("aliases")
	dialog.pick(row_of("kk"))
	dialog.file_button.pressed.emit()
	dialog.pick(row_of("gg", "character:idwar"))
	dialog.file_button.pressed.emit()
	check(asked == [ConfigTree.core_path(rules), ConfigTree.character_path(rules, "idwar")], "Copy file path asks for the picked line's file: %s" % [asked])
