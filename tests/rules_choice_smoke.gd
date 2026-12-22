# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")
const Screen = preload("res://src/runtime/hud/profile_screen.gd")
const OWN: String = "#include core\n# My keys\n#alias tt=tell $target $0\n"

func _initialize() -> void:
	call_deferred("run")

static func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func click(screen: ProfileScreen, slug: String) -> void:
	var index: int = screen._slugs.find(slug)
	screen.list.select(index)
	screen.list.item_selected.emit(index)

func run() -> void:
	var rules: String = test_path("rules_choice")
	var idwar: String = ConfigTree.character_path(rules, "Idwar")
	write(ConfigTree.core_path(rules), "#alias core=say core\n")
	write(idwar, OWN)
	write(ConfigTree.character_path(rules, "Woland"), "#include core\n" + ConfigTree.text_at(ConfigTree.template_path("mage")))
	var store := Store.new(test_path("rules_choice_profiles"), true)
	for made: Array in [["Idwar", "warrior"], ["Woland", "mage"], ["Fresh", "scout"]]:
		store.create({"name": made[0], "side": "free", "race": "man", "class": made[1]})
	var screen := Screen.new()
	root.add_child(screen)
	screen.bind(store, Races.new())
	screen.rules_root = rules
	screen.visible = true
	screen.show_picker()
	var told: Array[String] = []
	screen.rules_changed.connect(func(character: String, _words: String) -> void: told.append(character))
	var choice: RulesChoice = screen.picker_rules

	click(screen, "idwar")
	check(choice.is_visible_in_tree() and choice.pick.get_item_text(choice.pick.selected).contains("Idwar's own file (1 rule)") and choice.change.disabled,
		"a clicked profile shows what it has: %s" % choice.pick.get_item_text(choice.pick.selected))
	check(choice.choose("warrior") and not choice.change.disabled, "a starter can be picked")
	choice.change.pressed.emit()
	check(choice.asking() and told.is_empty() and ConfigTree.text_at(idwar) == OWN and choice.question_label.text.contains("idwar.txt.bak"),
		"a file of its own is asked about first, naming where it is kept: %s" % choice.question_label.text)
	screen.escape()
	check(not choice.asking() and screen.visible and ConfigTree.text_at(idwar) == OWN, "Escape answers Keep it and leaves the window open")
	choice.choose("", "woland")
	choice.change.pressed.emit()
	choice.replace_button.pressed.emit()
	await settle()
	check(told == ["Idwar"] and ConfigTree.text_at(idwar) == ConfigTree.text_at(ConfigTree.character_path(rules, "Woland")), "Replace it copies Woland's file")
	check(ConfigTree.text_at(CharConfigCopy.backup_path(idwar)) == OWN and choice.note.text.contains("idwar.txt.bak"),
		"and Idwar's lines are kept in the .bak, comments too: %s" % choice.note.text)

	check(choice.choose("", "", CharConfigCopy.backup_path(idwar)) and choice.pick.get_item_text(choice.pick.selected).contains("idwar.txt.bak (1 rule)"),
		"the file kept is offered under its name: %s" % choice.pick.get_item_text(choice.pick.selected))
	choice.replace_it()
	await settle()
	check(ConfigTree.text_at(idwar) == OWN, "and gives the player's lines back: %s" % ConfigTree.text_at(idwar))
	check(choice.pick.get_item_text(choice.pick.selected).contains("own file (1 rule)") and choice.change.disabled, "what is said to be there is there")
	choice.choose("", "woland")
	choice.replace_it()
	await settle()

	click(screen, "woland")
	check(choice.pick.get_item_text(choice.pick.selected) == "Mage starter", "an untouched starter is named: %s" % choice.pick.get_item_text(choice.pick.selected))
	choice.choose("", "")
	choice.change.pressed.emit()
	await settle()
	check(not choice.asking() and ConfigTree.text_at(ConfigTree.character_path(rules, "Woland")) == "#include core\n", "and changed without a question")
	check(ConfigTree.text_at(CharConfigCopy.backup_path(idwar)) == OWN, "another character's .bak is not touched")

	click(screen, "fresh")
	check(choice.pick.get_item_text(choice.pick.selected) == "Scout starter" and not choice.change.disabled, "with no file yet its class's starter is proposed")
	choice.change.pressed.emit()
	await settle()
	check(ConfigTree.text_at(ConfigTree.character_path(rules, "Fresh")).contains(ConfigTree.text_at(ConfigTree.template_path("scout")).strip_edges()), "and written at a press")
	check(not choice.note.text.contains("kept as"), "no file before, so none is said to be kept: %s" % choice.note.text)

	click(screen, "idwar")
	screen.edit_selected()
	check(screen.form_rules.is_visible_in_tree() and screen.form_rules.character == "Idwar", "Edit has the same choice")
	screen.show_creation()
	check(not screen.form_rules.visible, "a new profile's form has its own")
	screen.queue_free()

	var off := RulesChoice.new()
	root.add_child(off)
	off.show_for(rules, "", "", "", "", {})
	check(off.change.disabled and off.note.text == RulesChoice.NO_CHARACTER, "no character, nothing to change")
	off.show_for(rules, "Idwar", "Idwar", "", "", {}, false)
	check(off.pick.disabled and off.change.disabled, "profiles that are not kept cannot be changed")
	off.queue_free()
	await settle()
	end_test(0)
