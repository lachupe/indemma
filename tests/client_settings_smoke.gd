# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")

var ROOT: String = "user://client_settings_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func typed(line: String) -> void:
	app.console.submit(line)

func row_named(rows: Array[Array], named: String) -> int:
	return rows.find_custom(func(row: Array) -> bool: return str(row[0]) == named)

func scope_words(shell: RuleEditorShell, id: String) -> String:
	var at: int = shell.scope_ids.find(id)
	return shell.scope_picker.get_item_text(at) if at >= 0 else ""

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	var tester: Dictionary = app.profiles.create({"name": "Tester", "side": "free", "race": "man", "class": "warrior"})
	app.profiles_controller.apply_profile(tester)
	await settle()
	check(not ResourceLoader.exists("res://src/runtime/hud/skill_picker.gd") and not ClassDB.class_exists(&"SkillPicker"),
		"the standalone SkillPicker is retired")
	typed("#alias -core cr=say core one")
	typed("#action -char >hello ^You smile=say hi")
	typed("#gag -core >noise ^Rain falls")
	await settle()

	app.commands.open_dialog()
	await settle(2)
	var settings: SettingsWindow = app.main_menu.settings
	var bindings_page: BindingsPage = app.commands.bindings_page
	var aliases_page: AliasesPage = app.commands.aliases_page
	var actions_page: ActionsPage = app.commands.actions_page
	var line_rules_page: LineRulesPage = app.commands.line_rules_page
	var variables_page: VariablesPage = app.commands.variables_page
	var slots_page: SlotsPage = app.commands.slots_page
	var files_page: RulesFilesPage = app.commands.files_page
	check(settings.visible and settings.current() == SettingsWindow.BINDINGS and settings.pages.get(SettingsWindow.BINDINGS) == bindings_page,
		"the bindings editor is the Keymap & Bindings category")
	for tab: String in SettingsWindow.CLIENT_TABS:
		settings.open(tab)
		await settle()
		var page_ctrl: Control = settings.pages.get(tab) as Control
		check(page_ctrl != null and page_ctrl.is_visible_in_tree(), "%s shows its promoted Settings page" % tab)

	settings.open(SettingsWindow.ALIASES)
	await settle()
	aliases_page.shell.set_scope("core")
	check(aliases_page.shown.all(func(row: Array) -> bool: return str(row[3]) == "core") and row_named(aliases_page.shown, "cr") >= 0,
		"the Core filter shows the Core's own rows only")
	aliases_page.shell.set_scope("char")
	check(row_named(aliases_page.shown, "cr") < 0 and aliases_page.shown.all(func(row: Array) -> bool: return str(row[3]).begins_with("character")),
		"the character's filter shows its rows only")
	aliases_page.shell.set_scope("all")
	check(scope_words(aliases_page.shell, "char").to_lower() == "tester",
		"the character's file is named after it: %s" % scope_words(aliases_page.shell, "char"))

	aliases_page.new_entry()
	aliases_page.name_field.text = "prep"
	aliases_page.name_field.text_changed.emit("prep")
	aliases_page.code_box.edit.text = "cast 'armour'\n#nosuchcommand x\n"
	aliases_page.code_box.edit.text_changed.emit()
	check(aliases_page.shell.save_button.disabled and aliases_page.shell.status_label.text.contains("nosuchcommand"),
		"the syntax check names an unknown client command and holds Save: %s" % aliases_page.shell.status_label.text)
	aliases_page.code_box.edit.text = "cast 'armour'\n#if {1} {\nsay one\n"
	aliases_page.code_box.edit.text_changed.emit()
	check(aliases_page.shell.save_button.disabled and aliases_page.shell.status_label.text.contains("not closed"),
		"an open brace is named: %s" % aliases_page.shell.status_label.text)
	aliases_page.code_box.edit.text = "cast 'armour'\ncast 'bless'\ncast 'shield'"
	aliases_page.code_box.edit.text_changed.emit()
	check(not aliases_page.shell.save_button.disabled and aliases_page.shell.status_label.text.begins_with("Ready"),
		"three steps check clean: %s" % aliases_page.shell.status_label.text)
	aliases_page.save_entry()
	await settle()
	check(app.commands.engine.alias_of("prep") == "\n  cast 'armour'\n  cast 'bless'\n  cast 'shield'\n",
		"the lines are saved as a multi-line brace block: %s" % app.commands.engine.alias_of("prep"))
	var char_disk: String = IoQueue.read_text(app.commands.engine.character.path)
	check(char_disk.contains("#alias prep={\n  cast 'armour'\n  cast 'bless'\n  cast 'shield'\n}")
		or char_disk.contains("#alias prep {\n  cast 'armour'\n  cast 'bless'\n  cast 'shield'\n}"),
		"character file keeps multi-line brace formatting on disk: %s" % char_disk)
	var semi := InputProfile.new()
	var semi_errs: PackedStringArray = semi.read_text("#alias quick_semi={cast 'armour'; cast 'bless'}\n", "semi.txt")
	check(semi_errs.is_empty() and semi.aliases.get("quick_semi", "") == "cast 'armour'; cast 'bless'",
		"single-line semicolon syntax still parses cleanly")
	var at: int = row_named(aliases_page.shown, "prep")
	check(at >= 0 and str(aliases_page.shell.list.get_selected().get_text(1)).begins_with("3 lines"), "its row sums it up as three lines")
	aliases_page.pick(at)
	check(aliases_page.code_box.edit.get_line_count() == 3 and aliases_page.code_box.edit.get_line(1) == "cast 'bless'",
		"picked again, one step a line: %s" % aliases_page.code_box.edit.text)
	check(aliases_page.shell.detail_title.text == "prep", "the editor is titled for it: %s" % aliases_page.shell.detail_title.text)
	aliases_page.shell.filter.text = "cast shield"
	aliases_page.refresh()
	var found: int = row_named(aliases_page.shown, "prep")
	check(found >= 0 and KeysDialog.summary(str(aliases_page.shown[found][2]), "cast shield") == "3 lines · cast 'shield'",
		"the filter finds words of the alias's own lines, and shows the line it found")
	aliases_page.shell.filter.text = ""
	aliases_page.refresh()

	settings.open(SettingsWindow.ACTIONS)
	await settle()
	var hello: int = row_named(actions_page.shown, ">hello ^You smile")
	check(hello >= 0, "the labelled action is listed: %s" % [actions_page.shown.map(func(row: Array) -> String: return str(row[0]))])
	var item: TreeItem = actions_page.shell.list.get_root()
	while item != null and (item.get_metadata(0) == null or int(item.get_metadata(0)) != hello):
		item = item.get_next_in_tree()
	check(item != null and item.get_cell_mode(ActionsPage.ON_COL) == TreeItem.CELL_MODE_CHECK and item.is_checked(ActionsPage.ON_COL),
		"a labelled action has its ON/OFF tick in its row, on")
	actions_page.switch_row(hello, false)
	await settle()
	var action: Array = app.commands.engine.effective_actions().filter(func(a: Dictionary) -> bool: return str(a.get("label", "")) == "hello")
	check(not action.is_empty() and not bool(action[0]["on"]), "unticked, the action is off where it stands")

	settings.open(SettingsWindow.LINE_RULES)
	await settle()
	check(row_named(line_rules_page.shown, ">noise ^Rain falls") >= 0, "Gags, Marks & Reactions lists the gag")
	check(variables_page != null, "Variables page exists")

	var skills: ActionButtons = app.hud.skill_buttons
	skills.put(2, "")
	await settle()
	skills.open_slot(2)
	await settle()
	check(app.commands.slot_popover != null and app.commands.slot_popover.visible and app.commands.slot_popover.slot == skills.first_slot + 2,
		"a click on an empty cell opens SlotPopover on its slot")
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	check(settings.current() == SettingsWindow.SLOTS and slots_page.is_visible_in_tree() and slots_page.slot == skills.first_slot + 2,
		"Manage all opens Slots & Quick on its slot: %d" % slots_page.slot)
	check(slots_page.cell_buttons.size() == slots_page.slots().size() and slots_page.cell_buttons.has(1) and slots_page.cell_buttons.has(13),
		"every cell of the bar stands there, the commands row too: %d" % slots_page.cell_buttons.size())
	slots_page.holds.select(slots_page.hold_names.find(SlotsPage.ALIAS_PREFIX + "prep"))
	slots_page.show_fields()
	slots_page.set_slot()
	await settle()
	check(str(skills.entry_at(2).get("command", "")) == "prep", "an alias put in the slot: %s" % [skills.entry_at(2)])
	slots_page.holds.select(slots_page.hold_names.find("kick"))
	slots_page.show_fields()
	slots_page.set_slot()
	await settle()
	check(str(skills.entry_at(2).get("name", "")) == "kick", "a skill put in the slot: %s" % [skills.entry_at(2)])
	slots_page.clear_slot()
	await settle()
	check(skills.entry_at(2).is_empty(), "Clear slot empties it")
	await check_slot_editing(slots_page, skills)
	check(slots_page.quick_list.get_child_count() > 0, "the quick actions are listed as text, or what makes them")

	settings.open(SettingsWindow.FILES)
	await settle()
	var ai_button: Button = files_page.find_child("AiSetup", true, false) as Button
	check(ai_button != null and ai_button.is_visible_in_tree(), "AI Setup button is present on Files & Setup")
	ai_button.pressed.emit()
	await settle()
	check(app.commands.docs_dialog != null and app.commands.docs_dialog.visible
		and app.commands.docs_dialog.preview.text.length() > 100, "AI Setup & Convert modal opens with conversion prompt")
	var sample_ai: String = "### `core.txt`\n```core.txt\n#alias aiheal=cast 'cure light'\n```\n### `characters/tester.txt`\n```characters/tester.txt\n#include core\n#bind f2=cast 'heal'\n```\n"
	var extracted: Array[Dictionary] = ClientDocs.extract_import_files(sample_ai)
	check(extracted.size() == 2 and extracted[0]["path"] == "core.txt" and extracted[1]["path"] == "characters/tester.txt",
		"ClientDocs extracts multi-file AI reply blocks: %s" % [extracted])
	app.commands.docs_dialog.import_input.text = sample_ai
	app.commands.docs_dialog.update_import_preview()
	check(not app.commands.docs_dialog.import_apply.disabled and app.commands.docs_dialog.import_summary.text.contains("Syntax OK"),
		"Import AI Reply preview validates clean blocks: %s" % app.commands.docs_dialog.import_summary.text)
	app.commands.docs_dialog.apply_import()
	await settle()
	check(app.commands.engine.alias_of("aiheal") == "cast 'cure light'" and IoQueue.has_file(app.commands.engine.core.path + ".bak"),
		"Import writes .bak backup, writes core.txt, and reloads rules")
	app.commands.docs_dialog.import_input.text = "```core.txt\n#if {1} {\nsay bad\n```\n"
	app.commands.docs_dialog.update_import_preview()
	check(app.commands.docs_dialog.import_apply.disabled and app.commands.docs_dialog.import_summary.text.contains("2 left out")
		and app.commands.docs_dialog.left_out.text.contains("never closed"),
		"a file with no line that can be read is not imported, and its line is listed: %s" % app.commands.docs_dialog.left_out.text)
	app.commands.docs_dialog.close()

	app.commands.load_rules("offline-1", "Bereg")
	settings.open(SettingsWindow.ALIASES)
	await settle()
	check(scope_words(aliases_page.shell, "char") == "Bereg" and aliases_page.shell.layer_picker.get_item_text(1) == "Bereg"
		and not aliases_page.shell.status_label.text.contains("offline-1"),
		"offline character shows display name Bereg instead of offline-1: %s / %s" % [scope_words(aliases_page.shell, "char"), aliases_page.shell.status_label.text])
	var core_path: String = ConfigTree.core_path(ROOT)
	typed("#bind -core F9=look")
	await settle()
	var bound: String = ConfigTree.text_at(core_path)
	app.commands.reset_bindings()
	check(app.commands.engine.core.bindings.is_empty() and not ConfigTree.text_at(core_path).contains("#bind ")
		and ConfigTree.text_at(CharConfigCopy.backup_path(core_path)) == bound, "Reset bindings keeps the file before as .bak")
	typed("#bind -core F9=look")
	await settle()
	DirAccess.remove_absolute(CharConfigCopy.backup_path(core_path))
	DirAccess.make_dir_recursive_absolute(CharConfigCopy.backup_path(core_path).path_join("in the way"))
	var told: Array[String] = []
	app.commands.reset_bindings(func(words: String) -> void: told.append(words))
	check(told.size() == 1 and told[0].contains("Nothing was reset") and app.commands.engine.core.bindings.has("play|F9")
		and ConfigTree.text_at(core_path).contains("#bind F9=look"), "and resets nothing where it cannot")
	var queue: IoQueue = IoQueue.install(root)
	var read_again: Array[String] = []
	app.commands.engine.said.connect(func(words: String, _bad: bool) -> void:
		if words.begins_with("Rules read again"):
			read_again.append(words))
	app.commands.run_typed("#alias -core waits=look")
	app.commands.reload()
	app.commands.reload(true)
	check(app.commands.engine.tree.saving() and read_again.is_empty(), "a reload waits for the save before it")
	queue.flush_and_wait()
	await settle()
	check(read_again.size() == 1 and app.commands.engine.core.aliases.has("waits"), "and still says so when a silent one waited first: %s" % [read_again])
	DirAccess.remove_absolute(CharConfigCopy.backup_path(core_path).path_join("in the way"))
	DirAccess.remove_absolute(CharConfigCopy.backup_path(core_path))
	told.clear()
	app.commands.reset_bindings(func(words: String) -> void: told.append(words))
	app.commands.run_typed("#bind -core F10=score")
	for _step: int in range(2):
		queue.flush_and_wait()
		await settle()
	var left: Dictionary = app.commands.engine.core.bindings
	check(told.size() == 1 and told[0].contains("core.txt.bak") and not left.has("play|F9"), "a reset names the files it kept: %s" % [told])
	check(left.get("play|F10", "") == "score" and ConfigTree.text_at(core_path).contains("#bind F10=score")
		and not ConfigTree.text_at(CharConfigCopy.backup_path(core_path)).contains("F10"),
		"a key bound while the files are kept is not in them, so it stays: %s" % [left])
	queue.close()
	for path: String in [core_path, ConfigTree.character_path(ROOT, app.commands.engine.character.character)]:
		DirAccess.remove_absolute(path)
	told.clear()
	app.commands.reset_bindings(func(words: String) -> void: told.append(words))
	check(told.size() == 1 and told[0].contains("there was no file to keep") and not told[0].contains(".bak"), "with no file there, none is said to be kept: %s" % [told])
	typed("#window setup on")
	var setup: SetupDialog = app.commands.setup_dialog
	check(setup != null and setup.visible, "#window setup opens the setup page")
	setup.page.starter.select(ConfigTree.template_classes().find("warrior") + 1)
	setup.page.use_button.pressed.emit()
	if setup.question.visible:
		setup.replace_button.pressed.emit()
	await settle()
	check_eq(app.commands.engine.binding("play", "F2"), "#slot 2", "F2 presses slot 2: %s" % setup.page.status.text)
	check(app.commands.engine.character.buttons.get("Bash") == "bash"
		and app.commands.engine.character.button_slots.get("Bash") == 2,
		"the warrior starter places Bash in slot 2: %s" % [app.commands.engine.character.buttons])
	setup.close()
	settings.close()
	await check_release(core_path)
	if not failed:
		print("PASS: Client Settings: seven promoted pages, layer filter, multi-line editor with syntax check, inline ON/OFF, Slots & Quick")
	end_test(1 if failed else 0)

func check_slot_editing(page: SlotsPage, skills: ActionButtons) -> void:
	page.holds.select(page.hold_names.find("bash"))
	page.holds.item_selected.emit(page.holds.selected)
	check(not page.command_field.editable and page.command_field.text == "bash" and page.icon_picker.disabled
		and page.type_picker.selected == SlotsPage.TYPE_SKILL and page.customize_button.visible,
		"a skill shows the line it runs read-only without silent degradation: '%s'" % page.command_field.text)
	page.customize_button.pressed.emit()
	check(page.holds.selected == SlotsPage.HOLD_COMMAND and page.type_picker.selected == SlotsPage.TYPE_COMMAND
		and page.command_field.editable and not page.icon_picker.disabled and page.command_field.text == "bash",
		"Customize as command explicitly switches the cell to a command: %d '%s'" % [page.holds.selected, page.command_field.text])
	page.command_field.text = "bash $target"
	page.icon_picker.select(page.icon_names.find("rescue"))
	page.set_slot()
	await settle()
	check(str(skills.entry_at(2).get("icon", "")) == "rescue" and skills.buttons[2].icon == AliasButtons.icon_texture("rescue"),
		"the chosen icon stands on the cell: %s" % [skills.entry_at(2)])
	skills.put_command(2, "Bash", "bash")
	await settle()
	check(skills.buttons[2].icon != null and skills.buttons[2].icon == skills.picture_of("art:bash"),
		"a command that is a skill's own line wears the skill's picture")
	skills.put_command(2, "Bash dis", "bash dis $target")
	await settle()
	check(skills.buttons[2].icon == null, "a command that says more keeps its word")
	var number: int = skills.first_slot + 2
	page.pick(number)
	typed("#bind -core F11=score")
	await settle()
	page.key_button.pressed.emit()
	check(page.is_capturing(), "Set key waits for the key")
	press_in(page, KEY_F11)
	await settle()
	check(app.commands.engine.binding("play", "F11") == "score" and page.note.text.contains("score"),
		"a key that runs a line of yours is named, not taken: %s" % page.note.text)
	page.key_button.pressed.emit()
	press_in(page, KEY_F11)
	await settle()
	check(app.commands.engine.binding("play", "F11") == "#slot %d" % number and page.key_of_slot(number) == "F11" and not page.is_capturing(),
		"pressed again it moves to the slot: %s '%s'" % [app.commands.engine.binding("play", "F11"), page.detail_title.text])
	for line: String in ["#bind -core global:F10=#slot %d", "#bind -core F10=#slot %d"]:
		typed(line % number)
	typed("#bind -core F9=bash dis $target")
	await settle()
	page.key_button.pressed.emit()
	press_in(page, KEY_F8)
	await settle()
	var engine: CommandEngine = app.commands.engine
	var slot_line: String = "#slot %d" % number
	check(engine.binding("play", "F8") == slot_line and engine.binding("play", "F11") != slot_line,
		"Set key replaces the key the slot showed: F8 '%s', F11 '%s'" % [engine.binding("play", "F8"), engine.binding("play", "F11")])
	check(engine.binding("play", "F10") == slot_line and engine.binding("global", "F10") == slot_line and page.note.text.contains("F10"),
		"and keeps the slot's other keys, named: %s" % page.note.text)
	check(page.key_of_slot(number) != "F9", "the slot's key shows before a key of the cell's command: %s" % page.key_of_slot(number))
	for key: String in ["play|F8", "play|F9", "play|F10", "play|F11", "global|F10"]:
		engine.reset_binding(key)
	skills.put(2, "")
	await settle()

func press_in(target: Control, code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	target.get_viewport().push_input(key)

func check_release(path: String) -> void:
	var commands: CommandRunner = app.commands
	var active: IoQueue = IoQueue.install(root)
	await settle()
	commands.engine.tree.finish()
	var old: String = ConfigTree.text_at(path)
	AtomicFile.write_text(path, old + "\n#alias outside=say edited elsewhere\n")
	var observed: IoJob = IoQueue.run(func() -> bool:
		var deadline: int = Time.get_ticks_msec() + 2000
		while not active.pending_for(path) and Time.get_ticks_msec() < deadline:
			OS.delay_msec(1)
		return active.pending_for(path))
	check(commands.poll_rules() and observed.wait_to_finish() == true,
		"polling tracks the backup read on the changed layer until the file can be read again")
	check(commands.engine.core.aliases.get("outside", "") == "say edited elsewhere", "polling reads the edit")
	await settle()
	var replies: Array[String] = []
	commands.paths.clipboard = func(text: String) -> void: replies.append(text)
	commands.run_typed("#bind -core F9=look")
	commands.reload(true)
	commands.open_rules_file(path)
	commands.reset_bindings(func(words: String) -> void: replies.append(words))
	check(commands.engine.tree.settled.is_connected(commands.reload_settled), "a save holds the requested reload")
	active.flush_and_wait()
	app.free()
	await settle(3)
	check(replies.is_empty() and not commands.engine.tree.settled.is_connected(commands.reload_settled),
		"release cancels the reload and ignores queued clipboard and reset callbacks")
	check(commands.engine.core.bindings.get("play|F9", "") == "look" and ConfigTree.text_at(path).contains("#bind F9=look"),
		"the queued reset cannot remove bindings after release")
	active.close()
	active.queue_free()
