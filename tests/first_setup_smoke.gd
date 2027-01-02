# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")
const Screen = preload("res://src/runtime/hud/profile_screen.gd")

func _initialize() -> void:
	call_deferred("run")

func screen_on(rules: String, profiles: String) -> ProfileScreen:
	var screen := Screen.new()
	root.add_child(screen)
	screen.bind(Store.new(profiles, true), Races.new())
	screen.rules_root = rules
	screen.visible = true
	return screen

func ask_for(screen: ProfileScreen, named: String, class_id: String) -> void:
	screen.visible = true
	screen.show_creation()
	screen.pick("class", class_id)
	screen.name_field.text = named
	screen.validate()
	screen.create_profile()

func words_in(page: SetupPage) -> String:
	var out: PackedStringArray = []
	for child: Node in page.well.get_children():
		if child is Label:
			out.append((child as Label).text)
	return "\n".join(out)

func run() -> void:
	var rules: String = test_path("first_setup_use")
	var screen: ProfileScreen = screen_on(rules, test_path("first_setup_use_profiles"))
	var made: Array[Dictionary] = []
	screen.chosen.connect(func(profile: Dictionary) -> void: made.append(profile))
	ask_for(screen, "Idwar", "warrior")
	var page: SetupPage = screen.setup_page
	check(page.visible and not screen.creation.visible and made.is_empty() and not ConfigTree.has(ConfigTree.core_path(rules)),
		"the first character's Create explains the setup, and writes nothing yet")
	check(page.class_chosen() == "warrior", "its class's starter is preselected: '%s'" % page.class_chosen())
	var words: String = words_in(page)
	for text: String in [ConfigTree.text_at(ConfigTree.TEMPLATES.path_join("core.txt")), ConfigTree.text_at(ConfigTree.template_path("warrior"))]:
		for heading: String in ConfigText.headings(text):
			check(words.contains(heading), "the page has the template's own heading '%s'" % heading)
	check(words.contains("gt ready to go") and not words.contains("`") and words.contains("\n#bind L=look"),
		"what to type reads plainly, and each example stands on its own line: %s" % words)
	screen.escape()
	check(screen.creation.visible and not page.visible and screen.name_field.text == "Idwar", "Escape goes back to the form as it was")
	screen.create_profile()
	page.use_button.pressed.emit()
	await settle()
	check(made.size() == 1 and ConfigTree.text_at(ConfigTree.core_path(rules)) == ConfigTree.text_at(ConfigTree.TEMPLATES.path_join("core.txt")),
		"Use starter setup writes the core")
	check(ConfigTree.text_at(ConfigTree.character_path(rules, "Idwar")) == "#include core\n" + ConfigTree.text_at(ConfigTree.template_path("warrior")),
		"and the character's starter")
	ask_for(screen, "Woland", "mage")
	await settle()
	check(made.size() == 2 and not page.visible, "a later character is not asked again")
	check(ConfigTree.text_at(ConfigTree.character_path(rules, "Woland")).ends_with(ConfigTree.text_at(ConfigTree.template_path("mage"))),
		"its template follows its class")
	screen.queue_free()

	var empty: String = test_path("first_setup_empty")
	screen = screen_on(empty, test_path("first_setup_empty_profiles"))
	ask_for(screen, "Idwar", "warrior")
	screen.setup_page.empty_button.pressed.emit()
	await settle()
	check(ConfigTree.text_at(ConfigTree.core_path(empty)) == ConfigTree.EMPTY_CORE
		and ConfigTree.text_at(ConfigTree.character_path(empty, "Idwar")) == "#include core\n", "Start empty writes files with no rule in them")
	screen.queue_free()

	var own: String = test_path("first_setup_own")
	screen = screen_on(own, test_path("first_setup_own_profiles"))
	var asked: Array[bool] = []
	screen.own_config_asked.connect(func() -> void: asked.append(true))
	ask_for(screen, "Idwar", "warrior")
	screen.setup_page.own_button.pressed.emit()
	check(asked.size() == 1 and screen.setup_page.visible, "Bring my own opens the import and the page waits")
	var dialog := ClientDocsDialog.new()
	dialog.config_root = func() -> String: return own
	root.add_child(dialog)
	dialog.imported.connect(screen.own_config_imported)
	dialog.import_input.text = "```core.txt\n#alias mine=say mine\n```\n```characters/idwar.txt\n#alias his=say his\n```\n"
	dialog.update_import_preview()
	dialog.apply_import()
	check(screen.setup_page.use_button.text == SetupPage.GO_ON, "with the files in, the page goes on with them")
	screen.setup_page.use_button.pressed.emit()
	await settle()
	check(ConfigTree.text_at(ConfigTree.core_path(own)) == "#alias mine=say mine\n"
		and ConfigTree.text_at(ConfigTree.character_path(own, "Idwar")) == "#include core\n#alias his=say his\n",
		"the player's own files stay as imported: %s" % ConfigTree.text_at(ConfigTree.character_path(own, "Idwar")))
	screen.queue_free()
	dialog.queue_free()

	var again := SetupDialog.new()
	root.add_child(again)
	var done: Array[String] = []
	again.done.connect(func(said: String) -> void: done.append(said))
	again.open(own, "Idwar", "warrior", "")
	check(again.visible and again.page.class_chosen() == "warrior", "the Keys window opens the same page")
	again.page.wait(true)
	check(again.page.starter.disabled, "no other starter can be chosen while the files are read")
	again.page.wait(false)
	again.page.use_button.pressed.emit()
	check(again.question.visible and done.is_empty() and ConfigTree.text_at(ConfigTree.core_path(own)).contains("mine"), "lines of the player's own are asked about first")
	again.keep_button.pressed.emit()
	check(not again.question.visible and ConfigTree.text_at(ConfigTree.core_path(own)).contains("mine"), "Keep them changes nothing")
	again.page.use_button.pressed.emit()
	var mage: int = ConfigTree.template_classes().find("mage") + 1
	again.page.starter.select(mage)
	again.page.starter.item_selected.emit(mage)
	check(not again.question.visible and done.is_empty(), "another starter chosen takes the question about the first away")
	again.page.use_button.pressed.emit()
	again.replace_button.pressed.emit()
	await settle()
	check(ConfigTree.text_at(ConfigTree.character_path(own, "Idwar")).ends_with(ConfigTree.text_at(ConfigTree.template_path("mage"))), "the starter written is the one shown")
	check(done.size() == 1 and ConfigTree.text_at(CharConfigCopy.backup_path(ConfigTree.core_path(own))) == "#alias mine=say mine\n"
		and ConfigTree.text_at(CharConfigCopy.backup_path(ConfigTree.character_path(own, "Idwar"))).contains("#alias his"),
		"Replace them keeps both files as .bak")
	check(CharConfigCopy.players_files(own, "Idwar").is_empty(), "and the files are the proposed ones now")
	again.page.empty_button.pressed.emit()
	await settle()
	check(done.size() == 2 and ConfigTree.text_at(ConfigTree.core_path(own)) == ConfigTree.EMPTY_CORE, "files with nothing of the player's are replaced without a question")
	again.open(own, "", "", "")
	check(not again.page.starter_row.visible and again.page.class_chosen().is_empty(), "with no character played only the core is offered")
	check(ConfigTree.template_for("warrior", "ranger") == "ranger" and ConfigTree.template_for("warrior", "elf") == "warrior"
		and ConfigTree.template_for("", "") == "" and ConfigTree.template_for("nosuch", "elf") == "", "the starter comes from race, then class, or none")
	again.queue_free()
	await settle()
	end_test(0)
