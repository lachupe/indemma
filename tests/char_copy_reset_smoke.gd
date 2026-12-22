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

func laid_clean(rules: String, character: String) -> InputProfile:
	var tree := ConfigTree.new(rules)
	var played: InputProfile = tree.read_character(character)
	tree.laid(tree.read_core(), played)
	check(tree.notices.is_empty(), "%s reads back without a notice: %s" % [character, tree.notices])
	return played

func run() -> void:
	var rules: String = test_path("char_copy_reset")
	var idwar_path: String = ConfigTree.character_path(rules, "Idwar")
	var before: String = "#include core\n#alias tt=tell $target $0\n#bind F5=kill $target\n"
	write(ConfigTree.core_path(rules), "#alias core=say core\n")
	write(idwar_path, before)
	write(ConfigTree.character_path(rules, "Woland"), "#include core\n#alias prep=cast 'armour'\n#var pack=sack\n")
	check_eq(CharConfigCopy.characters(rules), PackedStringArray(["idwar", "woland"]), "the characters with a config file")

	var written: PackedStringArray = CharConfigCopy.restart(rules, "Idwar", "", "Woland")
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

	check(CharConfigCopy.restart(rules, "Idwar", "", "Nobody").is_empty(), "a missing source changes nothing")
	check(CharConfigCopy.restart(rules, "", class_id).is_empty(), "no character, nothing written")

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

	var settings := SettingsWindow.new()
	root.add_child(settings)
	check(settings.find_child("CopyReset", true, false) == null, "Settings global head does not carry CopyReset")
	settings.queue_free()
	var keys := KeysDialog.new()
	root.add_child(keys)
	for gone: String in ["RulesFolder", "RulesImport", "RulesExport", "RulesReset"]:
		check(keys.find_child(gone, true, false) == null, "no %s button" % gone)
	check(keys.find_child("AiSetup", true, false) != null, "Client Settings surfaces AI Setup & Convert…")
	check(keys.find_child("CopyReset", true, false) != null, "Client Settings opens unified Copy / Reset rules…")
	check(not keys.foot.open and not keys.foot.well.visible, "fixed inputs footer starts collapsed")
	keys.queue_free()
	dialog.queue_free()
	await settle()
	end_test(1 if failed else 0)
