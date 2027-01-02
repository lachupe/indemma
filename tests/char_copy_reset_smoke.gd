# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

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

func laid_clean(rules: String, character: String) -> InputProfile:
	var tree := ConfigTree.new(rules)
	var played: InputProfile = tree.read_character(character)
	tree.laid(tree.read_core(), played)
	check(tree.notices.is_empty(), "%s reads back without a notice: %s" % [character, tree.notices])
	return played

func blocked(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.path_join("in the way"))

func backup_fails() -> void:
	var rules: String = test_path("char_copy_reset_blocked")
	var core: String = ConfigTree.core_path(rules)
	var idwar: String = ConfigTree.character_path(rules, "Idwar")
	write(core, "#alias mine=say mine\n")
	write(idwar, "#include core\n#alias his=say his\n")
	write(ConfigTree.character_path(rules, "Woland"), "#include core\n#alias other=say other\n")
	blocked(CharConfigCopy.backup_path(idwar))
	for source: Array in [["warrior", ""], ["", "Woland"], ["", ""]]:
		var refused: CharConfigCopy.Outcome = CharConfigCopy.restart(rules, "Idwar", source[0], source[1])
		check(refused.files.is_empty() and refused.why.contains("idwar.txt.bak"),
			"with no .bak written nothing is replaced, and why is said: %s" % refused.why)
		check(ConfigTree.text_at(idwar).contains("#alias his"), "the player's lines still stand: %s" % ConfigTree.text_at(idwar))
	check(CharConfigCopy.set_up(rules, "Idwar", "", true).files.is_empty() and ConfigTree.text_at(core).contains("mine"),
		"Start empty leaves the core too when the character's file has no backup")
	var older: String = ConfigTree.character_path(rules, "Fresh")
	write(older, "#include core\n#alias now=say now\n")
	write(CharConfigCopy.backup_path(older), "#alias before=say before\n")
	blocked(CharConfigCopy.backup_path(older) + "-1")
	check(CharConfigCopy.restart(rules, "Fresh", "").files.is_empty() and ConfigTree.text_at(CharConfigCopy.backup_path(older)).contains("before")
		and ConfigTree.text_at(older).contains("now"), "a .bak that cannot be moved on is not written over")
	var texts: Dictionary[String, String] = {core: "#alias new=say new\n", rules.path_join("in the way"): "x"}
	blocked(rules.path_join("in the way"))
	check(CharConfigCopy.replace_all(texts).files.is_empty() and ConfigTree.text_at(core) == "#alias mine=say mine\n", "a set of files is replaced whole or not at all")

func put_back_fails() -> void:
	var rules: String = test_path("char_copy_reset_stuck")
	var core: String = ConfigTree.core_path(rules)
	write(core, "#alias mine=say mine\n")
	var too_long: String = AtomicFile.staging_path(core).path_join("x".repeat(300))
	var texts: Dictionary[String, String] = {core: "#alias new=say new\n", too_long: "x"}
	var made: CharConfigCopy.Outcome = CharConfigCopy.replace_all(texts)
	var words: String = made.refused("Nothing was imported")
	check(ConfigTree.text_at(core) == "#alias new=say new\n" and ConfigTree.text_at(CharConfigCopy.backup_path(core)) == "#alias mine=say mine\n",
		"the first file cannot be put back: %s" % ConfigTree.text_at(core))
	check(not words.contains("Nothing was imported") and words.contains("core.txt could not be put back") and words.contains("core.txt.bak"),
		"and that is said with the file and its .bak: %s" % words)
	DirAccess.remove_absolute(AtomicFile.staging_path(core))
	write(rules.path_join("blocked/in the way"), "x")
	texts = {core: "#alias newer=say newer\n", rules.path_join("blocked"): "x"}
	made = CharConfigCopy.replace_all(texts)
	check(made.refused("Nothing was imported").begins_with("Nothing was imported: blocked") and ConfigTree.text_at(core) == "#alias new=say new\n",
		"where it can, nothing was: %s" % made.refused("Nothing was imported"))

func joined_with_outside() -> void:
	var rules: String = test_path("char_copy_reset_outside")
	var core: String = ConfigTree.core_path(rules)
	write(core, "# Mine\n#alias aa=say aa\n#alias bb=say bb\n#alias cc=say cc\n")
	var tree := ConfigTree.new(rules)
	var layer: InputProfile = tree.read_core()
	write(core, "# Mine\n# by hand\n#alias aa=say outside\n#alias cc=say cc\n#alias dd=say dd\n")
	layer.aliases["cc"] = "say client"
	var lost: PackedStringArray = said_by(tree, layer)
	check(lost.size() == 1 and lost[0].contains("core.txt.bak") and layer.seen == ConfigTree.text_at(core),
		"a file changed outside is read before it is saved, and the line it lost is told: %s" % [lost])
	check(ConfigTree.text_at(CharConfigCopy.backup_path(core)).contains("#alias bb=say bb"), "with the file before kept")
	check_eq(ConfigTree.text_at(core), "# Mine\n# by hand\n#alias aa=say outside\n#alias cc=say client\n#alias dd=say dd\n",
		"both the outside changes and the client's stand")
	check(layer.aliases["aa"] == "say outside" and layer.aliases.has("dd") and not layer.aliases.has("bb"), "and the client holds them: %s" % [layer.aliases])
	write(core, "#alias aa=say outside again\n")
	layer.aliases["aa"] = "say client again"
	var said: PackedStringArray = said_by(tree, layer)
	check(said.size() == 2 and said[1].contains("core.txt.bak ("), "the same line changed on both sides is said: %s" % [said])
	check(ConfigTree.text_at(core).contains("#alias aa=say client again")
		and ConfigTree.text_at(CharConfigCopy.backup_path(core)) == "#alias aa=say outside again\n", "and the outside file is kept")
	DirAccess.remove_absolute(CharConfigCopy.backup_path(core))
	blocked(CharConfigCopy.backup_path(core))
	write(core, "#alias aa=say third\n")
	layer.aliases["aa"] = "say fourth"
	check(said_by(tree, layer).size() == 1 and ConfigTree.text_at(core) == "#alias aa=say third\n", "with no backup possible the outside file stays")
	DirAccess.remove_absolute(core)
	tree.save(layer)
	check(ConfigTree.text_at(core).contains("#alias aa=say fourth"), "a file taken away is written again whole")

func run() -> void:
	var rules: String = test_path("char_copy_reset")
	var idwar_path: String = ConfigTree.character_path(rules, "Idwar")
	var before: String = "#include core\n#alias tt=tell $target $0\n#bind F5=kill $target\n"
	write(ConfigTree.core_path(rules), "#alias core=say core\n")
	write(idwar_path, before)
	write(ConfigTree.character_path(rules, "Woland"), "#include core\n#alias prep=cast 'armour'\n#var pack=sack\n")
	check_eq(CharConfigCopy.characters(rules), PackedStringArray(["idwar", "woland"]), "the characters with a config file")

	var written: PackedStringArray = CharConfigCopy.restart(rules, "Idwar", "", "Woland").files
	check_eq(written, PackedStringArray([CharConfigCopy.backup_path(idwar_path), idwar_path]), "the .bak is written before the file")
	check_eq(ConfigTree.text_at(CharConfigCopy.backup_path(idwar_path)), before, "the .bak holds the file as it was")
	var copied: InputProfile = laid_clean(rules, "Idwar")
	check(copied.aliases.has("prep") and not copied.aliases.has("tt") and copied.includes.has(ConfigTree.CORE),
		"copied from Woland without manual settle: his lines, Idwar's own gone, the Core still included: %s" % ConfigTree.text_at(idwar_path))
	check_eq(CharConfigCopy.characters(rules), PackedStringArray(["idwar", "woland"]), "a .bak is never read as a character")

	var copied_text: String = ConfigTree.text_at(idwar_path)
	var class_id: String = ConfigTree.template_classes()[0]
	CharConfigCopy.restart(rules, "Idwar", class_id)
	check_eq(ConfigTree.text_at(CharConfigCopy.backup_path(idwar_path)), copied_text, "each change keeps the file before it")
	check_eq(ConfigTree.text_at(CharConfigCopy.backup_path(idwar_path) + "-1"), before, "and the .bak before that one is kept too")
	var reset_profile: InputProfile = laid_clean(rules, "Idwar")
	check(reset_profile.includes.has(ConfigTree.CORE) and not reset_profile.buttons.is_empty(),
		"resetting to %s immediately reads back its template rules without manual settle" % class_id)
	ConfigTree.start_character(rules, "Fresh", class_id)
	check_eq(ConfigTree.text_at(idwar_path), ConfigTree.text_at(ConfigTree.character_path(rules, "Fresh")),
		"reset to the class starter the new-character wizard writes")
	DirAccess.remove_absolute(ConfigTree.character_path(rules, "Fresh"))
	laid_clean(rules, "Idwar")

	CharConfigCopy.restart(rules, "Idwar", "")
	check_eq(ConfigTree.text_at(idwar_path), "#include core\n", "wiped: System and Core alone")
	var wiped: InputProfile = laid_clean(rules, "Idwar")
	check(wiped.aliases.is_empty() and wiped.bindings.is_empty(), "nothing of the character's own is left")

	check(CharConfigCopy.restart(rules, "Idwar", "", "Nobody").files.is_empty(), "a missing source changes nothing")
	check(CharConfigCopy.restart(rules, "", class_id).files.is_empty(), "no character, nothing written")

	backup_fails()
	put_back_fails()
	joined_with_outside()

	var dialog := CharCopyResetDialog.new()
	root.add_child(dialog)
	var told: Array[String] = []
	dialog.changed.connect(func(character: String, _words: String) -> void: told.append(character))
	dialog.open(rules, "Idwar", "", "warrior", "")
	check(dialog.visible and dialog.rules.choose("", "woland") and not dialog.rules.choose("", "idwar"), "the others to copy from, never the played one")
	dialog.rules.change.pressed.emit()
	check(told == ["Idwar"] and ConfigTree.text_at(idwar_path).contains("#alias prep") and not dialog.rules.asking(),
		"nothing of his own was there, so the copy is made without a question: %s" % [told])
	check(dialog.rules.choose(class_id), "the class starters are offered")
	dialog.rules.change.pressed.emit()
	check(dialog.rules.asking() and told.size() == 1 and ConfigTree.text_at(idwar_path).contains("#alias prep"), "a file of his own is asked about first")
	dialog.open(rules, "offline-1", "Bereg", "", "", {"woland": "Woland"})
	check(dialog.title.text.contains("Bereg") and not dialog.title.text.to_lower().contains("offline-1"),
		"offline profile displays its human name, never offline-1: %s" % dialog.title.text)
	dialog.open(rules, "", "", "", "")
	check(dialog.rules.change.disabled and dialog.rules.pick.disabled, "with no character played nothing can be pressed")

	var resets: Array[bool] = []
	dialog.bindings_reset_asked.connect(func() -> void: resets.append(true))
	dialog.open(rules, "Idwar", "", "", "")
	dialog.reset_keys_button.pressed.emit()
	check(dialog.question.visible and resets.is_empty() and dialog.question_label.text.contains("idwar.txt")
		and dialog.question_label.text.contains("core.txt belong to all your characters"), "Reset bindings asks first, naming the files and whose keys go")
	dialog.keep_button.pressed.emit()
	check(not dialog.question.visible and resets.is_empty(), "Keep them resets nothing")
	dialog.reset_keys_button.pressed.emit()
	dialog.replace_button.pressed.emit()
	check(resets.size() == 1 and not dialog.question.visible, "Reset them does")

	var settings := SettingsWindow.new()
	root.add_child(settings)
	check(settings.find_child("CopyReset", true, false) == null, "Settings global head does not carry CopyReset")
	settings.queue_free()
	var files := RulesFilesPage.new()
	root.add_child(files)
	for gone: String in ["RulesFolder", "RulesImport", "RulesReset"]:
		check(files.find_child(gone, true, false) == null, "no %s button" % gone)
	check(files.find_child("AiSetup", true, false) != null, "Files & Setup surfaces AI Setup & Convert…")
	check(files.find_child("ResetShippedKeys", true, false) != null, "Files & Setup surfaces Reset bindings…")
	check(files.find_child("RulesReload", true, false) != null, "Files & Setup surfaces Reload files from disk")
	files.queue_free()
	dialog.queue_free()
	await settle()
	end_test(1 if failed else 0)
