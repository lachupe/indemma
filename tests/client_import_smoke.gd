# tier: fast
extends "res://tests/test_support.gd"

const REPLY: String = "Here are your files.\n```core.txt\n#alias heal=cast 'cure light'\n#script sneaky.gd\n#alias run=#gd wipe()\nthis is no command\n```\n```characters/idwar.txt\n#bind F2=bash\n```\n"

func _initialize() -> void:
	call_deferred("run")

static func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func statements_of(text: String) -> String:
	var out: PackedStringArray = []
	for statement: Dictionary in InputProfile.statements(text):
		out.append(str(statement["line"]))
	return "\n".join(out)

func parts(dialog: ClientDocsDialog) -> void:
	dialog.import_input.text = "```core.txt\n#alias one=say one\nnot a rule\n```\nand the rest\n```core.txt\n#alias two=say two\n#script x\n```\n"
	dialog.update_import_preview()
	check(dialog.parsed_files.size() == 1 and statements_of(str(dialog.parsed_files[0]["body"])) == "#alias one=say one\n#alias two=say two",
		"two blocks for one file are joined in their order: %s" % [dialog.parsed_files])
	check(dialog.left_out.text.contains("not a rule") and dialog.left_out.text.contains("#script x"), "what each left out is listed: %s" % dialog.left_out.text)
	dialog.import_input.text = "```core.txt\n#alias a=look\n#nosuch thing={\n  say one\n  say two\n}\n#alias s={\n  #script x\n  say three\n}\n```\n"
	dialog.update_import_preview()
	var body: String = str(dialog.parsed_files[0]["body"])
	for row: String in ["#   say one", "#   say two", "#   #script x", "#   say three", "# }"]:
		check(row in body.split("\n"), "a block left out stands whole in the comment, '%s': %s" % [row, body])
	check(statements_of(body) == "#alias a=look", "and none of it is a rule: %s" % body)

func many_files(rules: String) -> void:
	root.size = Vector2i(1280, 800)
	var hud := Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [] as Array[Control])
	await settle()
	var dialog := ClientDocsDialog.new()
	dialog.config_root = func() -> String: return rules
	hud.add_popup(dialog)
	for number: int in 40:
		write(dialog.import_folder().path_join("include/piece%d.txt" % number), "#alias p%d=look\nnot a rule\n" % number)
	dialog.open(ClientDocsDialog.IMPORT_TAB)
	dialog.read_import_folder()
	await settle(4)
	var window: Rect2 = dialog.get_global_rect()
	var button: Rect2 = dialog.import_apply.get_global_rect()
	check(dialog.parsed_files.size() >= 40 and window.encloses(button) and Rect2(Vector2.ZERO, hud.screen).encloses(window),
		"with forty files the Import button still stands in the window: %s in %s" % [button, window])
	dialog.get_parent().queue_free()
	hud.windows.taken.clear()
	hud.queue_free()
	await settle()

func run() -> void:
	var rules: String = test_path("client_import")
	var core: String = ConfigTree.core_path(rules)
	var idwar: String = ConfigTree.character_path(rules, "Idwar")
	write(core, "#alias old=say old\n")
	var dialog := ClientDocsDialog.new()
	dialog.config_root = func() -> String: return rules
	root.add_child(dialog)
	var told: Array[PackedStringArray] = []
	var copied: Array[String] = []
	dialog.imported.connect(func(files: PackedStringArray) -> void: told.append(files))
	dialog.paths.clipboard = func(text: String) -> void: copied.append(text)
	dialog.open(ClientDocsDialog.IMPORT_TAB)
	check(dialog.tabs.current_tab == ClientDocsDialog.IMPORT_TAB and dialog.import_apply.disabled and not dialog.left_out.visible,
		"with nothing pasted there is nothing to import")

	dialog.import_input.text = REPLY
	dialog.update_import_preview()
	var listed: String = dialog.left_out.text
	check(dialog.left_out.visible and listed.contains("#script sneaky.gd") and listed.contains("#gd wipe()") and listed.contains("this is no command"),
		"every script line and every line that cannot be read is listed: %s" % listed)
	check(listed.contains("core.txt:2") and listed.contains("core.txt:4"), "with its file and line: %s" % listed)
	check(not dialog.import_apply.disabled, "the lines that can be read can still be imported")
	dialog.apply_import()
	await settle()
	var statements: String = statements_of(ConfigTree.text_at(core))
	check(statements == "#alias heal=cast 'cure light'", "only the line that can be read is a rule in core.txt: %s" % statements)
	check(ConfigTree.text_at(core).contains("# Left out"), "what was left out stands there as a comment")
	check(ConfigTree.text_at(idwar) == "#include core\n#bind F2=bash\n", "a character's file includes the core: %s" % ConfigTree.text_at(idwar))
	check(ConfigTree.text_at(CharConfigCopy.backup_path(core)) == "#alias old=say old\n", "the core before is kept as .bak")
	check(told == [PackedStringArray(["core.txt", "characters/idwar.txt"])], "the files written are told: %s" % [told])
	check(dialog.import_status.text.contains("3 lines were left out"), "and how many lines were not: %s" % dialog.import_status.text)

	dialog.import_input.text = "```core.txt\n#alias third=say three\n```\n"
	dialog.update_import_preview()
	check(not dialog.left_out.visible and dialog.left_out.text.is_empty(), "a clean file clears the list")
	dialog.apply_import()
	await settle()
	check(ConfigTree.text_at(CharConfigCopy.backup_path(core) + "-1") == "#alias old=say old\n"
		and ConfigTree.text_at(CharConfigCopy.backup_path(core)).contains("#alias heal"),
		"a second import keeps the player's first file too")

	dialog.clear_import()
	dialog.read_import_folder()
	check(dialog.import_apply.disabled and dialog.import_status.text.contains("No core.txt"), "an empty folder says what it looks for: %s" % dialog.import_status.text)
	dialog.copy_import_folder()
	var full: String = ProjectSettings.globalize_path(dialog.import_folder())
	check(copied == [full] and DirAccess.dir_exists_absolute(full) and dialog.import_status.text.contains(full),
		"the import folder is made, its path shown and copied: %s" % dialog.import_status.text)
	write(dialog.import_folder().path_join("core.txt"), "#alias fromfile=say file\n#script bad.gd\n")
	write(dialog.import_folder().path_join("characters/woland.txt"), "#include core\n#alias w=say w\n")
	write(dialog.import_folder().path_join("notes.md"), "not rules\n")
	dialog.read_import_folder()
	check(dialog.parsed_files.size() == 2 and dialog.left_out.text.contains("#script bad.gd"), "the folder's files are read, the script line listed: %s" % dialog.left_out.text)
	dialog.apply_import()
	await settle()
	check(statements_of(ConfigTree.text_at(core)) == "#alias fromfile=say file", "a file's script line never reaches core.txt: %s" % ConfigTree.text_at(core))
	check(ConfigTree.text_at(ConfigTree.character_path(rules, "Woland")).count("#include core") == 1, "a file that includes the core keeps one include")

	parts(dialog)
	await many_files(rules)
	DirAccess.remove_absolute(CharConfigCopy.backup_path(core))
	DirAccess.make_dir_recursive_absolute(CharConfigCopy.backup_path(core).path_join("in the way"))
	var held: String = ConfigTree.text_at(core)
	var times: int = told.size()
	dialog.import_input.text = "```core.txt\n#alias lost=say lost\n```\n"
	dialog.update_import_preview()
	dialog.apply_import()
	check(ConfigTree.text_at(core) == held and told.size() == times and dialog.import_status.text.contains("Nothing was imported"),
		"with no backup possible nothing is imported, and it is said: %s" % dialog.import_status.text)

	var fresh: String = test_path("client_import_fresh")
	dialog.config_root = func() -> String: return fresh
	dialog.import_input.text = "```characters/idwar.txt\n#alias a=say a\n```\n"
	dialog.update_import_preview()
	dialog.apply_import()
	await settle()
	check(ConfigTree.text_at(ConfigTree.core_path(fresh)) == ConfigTree.EMPTY_CORE, "a character's file alone still leaves a core.txt")
	dialog.queue_free()
	await settle()
	end_test(0)
