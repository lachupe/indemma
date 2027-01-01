# tier: fast
extends "res://tests/test_support.gd"

const CORE: String = "# Mine\n#alias zz=say zz\n\n# --- Travel\n# Ways to go.\n#alias aa=say aa\n#alias gg=say core\n\n# --- Fight\n#alias kk=kill $target\n#level tells=7\n#action >hail ^You hail=say hail\n"
const OWN: String = "#include core\n#alias gg=say mine\n#gag >rain ^Rain falls\n"

var engine: CommandEngine
var aliases_page: AliasesPage
var bindings_page: BindingsPage
var line_rules_page: LineRulesPage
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

func row_of(rows: Array[Array], named: String, origin: String = "") -> int:
	return rows.find_custom(func(row: Array) -> bool: return str(row[0]) == named and (origin.is_empty() or str(row[3]) == origin))

func names_of(rows: Array[Array]) -> Array[String]:
	var out: Array[String] = []
	for row: Array in rows:
		out.append(str(row[0]))
	return out

func item_at(list: Tree, index: int) -> TreeItem:
	var item: TreeItem = list.get_root()
	while item != null and (item.get_metadata(0) == null or int(item.get_metadata(0)) != index):
		item = item.get_next_in_tree()
	return item

func heads_of(list: Tree) -> Array[String]:
	var out: Array[String] = []
	var item: TreeItem = list.get_root().get_first_child()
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
	var bindings := InputBindings.new()
	bindings.lay([engine.core, engine.character])
	engine.changed.connect(func(_kind: String, layer: InputProfile) -> void:
		engine.tree.save(layer)
		bindings.lay([engine.core, engine.character]))
	aliases_page = AliasesPage.new()
	bindings_page = BindingsPage.new()
	line_rules_page = LineRulesPage.new()
	root.add_child(aliases_page)
	root.add_child(bindings_page)
	root.add_child(line_rules_page)
	aliases_page.bind(engine, "")
	bindings_page.bind(engine, bindings, "")
	line_rules_page.bind(engine, "")
	aliases_page.open()
	bindings_page.open()
	line_rules_page.open()
	await settle()
	listed()
	edited()
	neighbours()
	names_taken()
	outside()
	structured_line_rules()
	system_lines()
	opened()
	aliases_page.queue_free()
	bindings_page.queue_free()
	line_rules_page.queue_free()
	await settle()
	end_test(0)

func listed() -> void:
	aliases_page.shell.set_scope("core")
	check(names_of(aliases_page.shown) == ["zz", "aa", "gg", "kk"], "one file is shown in its own order: %s" % [names_of(aliases_page.shown)])
	check(heads_of(aliases_page.shell.list).size() == 3 and heads_of(aliases_page.shell.list)[1].contains("Travel")
		and heads_of(aliases_page.shell.list)[2].contains("Fight"), "under its section headings: %s" % [heads_of(aliases_page.shell.list)])
	aliases_page.shell.set_scope("all")
	check(row_of(aliases_page.shown, "gg", "core") < 0 and row_of(aliases_page.shown, "gg", "character:idwar") >= 0,
		"of two lines for one alias the one that counts is listed")
	aliases_page.shell.show_overridden = true
	aliases_page.refresh()
	var over: int = row_of(aliases_page.shown, "gg", "core")
	check(over >= 0, "Show overridden lists the other one too")
	if over >= 0:
		var item: TreeItem = item_at(aliases_page.shell.list, over)
		check(item.get_text(0) == "gg" and not item.get_text(1).is_empty(), "with its name and what it does: %s, %s" % [item.get_text(0), item.get_text(1)])
		check(item.get_cell_mode(0) == TreeItem.CELL_MODE_CUSTOM and item.get_tooltip_text(2).contains("wins"),
			"struck through, and what wins is said: %s" % item.get_tooltip_text(2))
		check(aliases_page.shell.count_label.text.contains("overridden"),
			"the count notes overridden rows: %s" % aliases_page.shell.count_label.text)
	var by_name: Array[String] = names_of(aliases_page.shown)
	var sorted: Array[String] = by_name.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	check(by_name == sorted, "by name at first: %s" % [by_name])
	aliases_page.shell.current_sort = RuleRows.BY_FILE
	aliases_page.refresh()
	var ranks: Array[int] = []
	for row: Array in aliases_page.shown:
		ranks.append(int(row[RuleRows.INFO]["rank"]))
	var in_rank: Array[int] = ranks.duplicate()
	in_rank.sort()
	check(ranks == in_rank and heads_of(aliases_page.shell.list).has("core"),
		"by file each file stands together: %s" % [heads_of(aliases_page.shell.list)])
	check(aliases_page.shown.all(func(row: Array) -> bool: return not str(row[3]).is_empty()), "every row says where it is from")
	aliases_page.shell.current_sort = RuleRows.BY_NAME
	aliases_page.shell.show_overridden = false
	aliases_page.refresh()

func edited() -> void:
	aliases_page.shell.set_scope("core")
	aliases_page.pick(row_of(aliases_page.shown, "aa"))
	aliases_page.name_field.text = "bb"
	aliases_page.name_field.text_changed.emit("bb")
	aliases_page.save_entry()
	check(core_text() == CORE.replace("#alias aa=say aa", "#alias bb=say aa"), "renamed where it stands, every other line as it was: %s" % core_text())
	check(not engine.core.aliases.has("aa") and engine.core.aliases.has("bb"), "and the old name is gone")
	aliases_page.new_entry()
	aliases_page.shell.layer_picker.select(0)
	aliases_page.shell.layer_picker.item_selected.emit(0)
	var travel: int = -1
	for at: int in aliases_page.shell.section_picker.item_count:
		if aliases_page.shell.section_picker.get_item_text(at) == "Travel":
			travel = at
	check(travel > 0, "a new line can be put in a section of the file")
	aliases_page.shell.section_picker.select(maxi(travel, 0))
	aliases_page.name_field.text = "nn"
	aliases_page.name_field.text_changed.emit("nn")
	aliases_page.code_box.edit.text = "north"
	aliases_page.code_box.edit.text_changed.emit()
	aliases_page.save_entry()
	check(core_text().contains("#alias gg=say core\n#alias nn=north\n"), "it stands at that section's end: %s" % core_text())
	aliases_page.new_entry()
	aliases_page.shell.layer_picker.select(0)
	aliases_page.name_field.text = "bad name"
	aliases_page.name_field.text_changed.emit("bad name")
	aliases_page.code_box.edit.text = "north"
	aliases_page.code_box.edit.text_changed.emit()
	var before: String = core_text()
	aliases_page.save_entry()
	check(core_text() == before and aliases_page.shell.save_button.disabled and aliases_page.shell.status_label.text.contains("no name"),
		"a name that is none is refused: %s" % aliases_page.shell.status_label.text)
	aliases_page.shell.set_scope("all")

func neighbours() -> void:
	var held: String = "# --- Kinds\n#alias first=say first\n#event >enter room=#status $event.name\n#quick -room 12 Rest=rest\n#bind F9=#slot 2 Idle=#action !hail\n#alias last=say last\n"
	write(ConfigTree.core_path(rules), core_text() + held)
	engine.core = engine.tree.read_core()
	engine.restack()
	aliases_page.shell.set_scope("core")
	aliases_page.refresh()
	for edit: Array in [["first", "say 1st"], ["last", "say 3rd"], ["zz", "say far"]]:
		aliases_page.pick(row_of(aliases_page.shown, edit[0]))
		aliases_page.code_box.edit.text = edit[1]
		aliases_page.code_box.edit.text_changed.emit()
		aliases_page.save_entry()
	check(core_text().ends_with(held.replace("say first", "say 1st").replace("say last", "say 3rd")),
		"an event, a place's button and a slot's switch keep place and text when their neighbours change: %s" % core_text())
	check(core_text().contains("#alias zz=say far"), "and when a line far off does")
	aliases_page.pick(row_of(aliases_page.shown, "first"))
	aliases_page.name_field.text = "renamed"
	aliases_page.name_field.text_changed.emit("renamed")
	aliases_page.save_entry()
	check(core_text().contains("#alias renamed=say 1st\n#event >enter room=#status $event.name\n#quick -room 12 Rest=rest\n"),
		"and through a rename beside them: %s" % core_text())
	aliases_page.shell.set_scope("all")

func names_taken() -> void:
	aliases_page.shell.set_scope("core")
	aliases_page.refresh()
	var before: String = core_text()
	aliases_page.pick(row_of(aliases_page.shown, "kk"))
	aliases_page.name_field.text = "zz"
	aliases_page.name_field.text_changed.emit("zz")
	aliases_page.save_entry()
	check(core_text() == before and aliases_page.shell.status_label.text.contains("Not saved") and aliases_page.shell.status_label.text.contains("zz"),
		"a rename onto a name that stands there is refused: %s" % aliases_page.shell.status_label.text)
	aliases_page.new_entry()
	aliases_page.shell.layer_picker.select(0)
	aliases_page.name_field.text = "zz"
	aliases_page.name_field.text_changed.emit("zz")
	aliases_page.code_box.edit.text = "say new"
	aliases_page.code_box.edit.text_changed.emit()
	aliases_page.save_entry()
	check(core_text() == before, "and so is a new line of that name")
	aliases_page.shell.set_scope("all")
	bindings_page.refresh()
	bindings_page.new_entry()
	bindings_page.shell.layer_picker.select(0)
	bindings_page.capture.input_field.text = "F9"
	bindings_page.capture.input_field.text_changed.emit("F9")
	bindings_page.code_box.edit.text = "say nine"
	bindings_page.code_box.edit.text_changed.emit()
	bindings_page.save_entry()
	check(core_text() == before and bindings_page.shell.save_button.text == BindingsPage.REPLACE_WORDS,
		"a key of the player's own is asked about first: %s" % bindings_page.shell.status_label.text)
	bindings_page.save_entry()
	check(core_text().contains("#bind F9=say nine") and not core_text().contains("#slot 2 Idle"), "and replaced at the second press")

func outside() -> void:
	aliases_page.shell.set_scope("core")
	aliases_page.refresh()
	write(ConfigTree.core_path(rules), core_text() + "#alias byhand=say by hand\n")
	aliases_page.pick(row_of(aliases_page.shown, "kk"))
	aliases_page.name_field.text = "kill"
	aliases_page.name_field.text_changed.emit("kill")
	aliases_page.save_entry()
	check(core_text().contains("#alias byhand=say by hand\n") and core_text().contains("#alias kill=kill $target"),
		"a line added in another editor stays through a rename here: %s" % core_text())
	check(row_of(aliases_page.shown, "byhand") >= 0, "and is listed")
	aliases_page.pick(row_of(aliases_page.shown, "kill"))
	aliases_page.name_field.text = "kk"
	aliases_page.name_field.text_changed.emit("kk")
	aliases_page.save_entry()
	aliases_page.shell.set_scope("all")

func structured_line_rules() -> void:
	line_rules_page.refresh()
	var level: int = line_rules_page.shown.find_custom(func(row: Array) -> bool: return str(row[RuleRows.INFO]["verb"]) == "level" and str(row[3]) == "core")
	check(level >= 0, "a #level rule is shown in structured My rules: %s" % [names_of(line_rules_page.shown)])
	if level >= 0:
		line_rules_page.pick(level)
		check(line_rules_page.type_picker.selected == LineRulesPage.TYPE_LEVEL and line_rules_page.level_picker.selected == 7,
			"picked as structured Log Level 7")
		line_rules_page.level_picker.select(4)
		line_rules_page.level_picker.item_selected.emit(4)
		line_rules_page.save_entry()
		check(core_text().contains("#level tells=4") and not core_text().contains("#level tells=7"), "and saved in place: %s" % core_text())
	var gag: int = row_of(line_rules_page.shown, ">rain ^Rain falls")
	check(gag >= 0, "the character's gag is listed")
	if gag >= 0:
		line_rules_page.switch_row(gag, false)
		check(own_text().contains("#gag >-rain ^Rain falls"), "its tick switches the gag, which stays a gag: %s" % own_text())

func system_lines() -> void:
	bindings_page.refresh()
	var shipped: int = bindings_page.shown.find_custom(func(row: Array) -> bool: return str(row[3]) == "system" and str(row[1]) == InputBindings.PLAY and not ":" in str(row[0]))
	check(shipped >= 0, "the shipped bindings are listed")
	if shipped < 0:
		return
	var input: String = str(bindings_page.shown[shipped][0])
	bindings_page.pick(shipped)
	check(bindings_page.shell.layer_picker.selected == 1, "a shipped line is saved to the character by default")
	bindings_page.code_box.edit.text = "say my own"
	bindings_page.code_box.edit.text_changed.emit()
	var core_before: String = core_text()
	bindings_page.save_entry()
	check(engine.character.bindings.get("play|" + input, "") == "say my own" and own_text().contains("say my own") and core_text() == core_before,
		"Save writes the player's own line over it: %s" % own_text())
	check(said_by(engine.tree, engine.shipped[0]).size() == 1, "a shipped file is never written")

func opened() -> void:
	var asked: Array[String] = []
	aliases_page.file_asked.connect(func(path: String) -> void: asked.append(path))
	aliases_page.refresh()
	aliases_page.pick(row_of(aliases_page.shown, "kk"))
	aliases_page.open_file()
	aliases_page.pick(row_of(aliases_page.shown, "gg", "character:idwar"))
	aliases_page.open_file()
	check(asked == [ConfigTree.core_path(rules), ConfigTree.character_path(rules, "idwar")], "Copy file path asks for the picked line's file: %s" % [asked])
