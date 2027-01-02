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

func row_named(dialog: KeysDialog, named: String) -> int:
	return dialog.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == named)

func file_words(dialog: KeysDialog, id: String) -> String:
	var at: int = dialog.file_ids.find(id)
	return dialog.file_picker.get_item_text(at) if at >= 0 else ""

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
	var dialog: KeysDialog = app.commands.dialog
	check(settings.visible and settings.current() == SettingsWindow.CLIENT and settings.pages.get(SettingsWindow.CLIENT) == dialog,
		"the keys editor is the Client Settings category")
	check(dialog.tabs.tab_count == 6 and KeysDialog.TABS.size() == 6, "six sub-tabs")
	for index: int in KeysDialog.TABS.size():
		dialog.tabs.current_tab = index
		await settle()
		var slots: bool = KeysDialog.TABS[index] == "slots"
		check(dialog.tab == KeysDialog.TABS[index] and dialog.slots_page.is_visible_in_tree() == slots and dialog.body.is_visible_in_tree() != slots,
			"%s shows its own pane" % KeysDialog.TAB_WORDS[index])
		if not slots:
			check(dialog.detail.is_visible_in_tree() and dialog.list.is_visible_in_tree() and dialog.count_label.text.begins_with("Showing"),
				"%s: the list and the editor side by side or stacked, with its count" % KeysDialog.TAB_WORDS[index])
			check(dialog.tabs.get_tab_title(index).begins_with(KeysDialog.TAB_WORDS[index]), "the sub-tab keeps its words: %s" % dialog.tabs.get_tab_title(index))

	dialog.show_tab("aliases")
	await settle()
	dialog.set_layer_filter("core")
	check(dialog.shown.all(func(row: Array) -> bool: return str(row[3]) == "core") and row_named(dialog, "cr") >= 0,
		"the Core filter shows the Core's own rows only")
	dialog.set_layer_filter("char")
	check(row_named(dialog, "cr") < 0 and dialog.shown.all(func(row: Array) -> bool: return str(row[3]).begins_with("character")),
		"the character's filter shows its rows only")
	dialog.set_layer_filter("all")
	check(file_words(dialog, "char").to_lower() == "tester", "the character's file is named after it: %s" % file_words(dialog, "char"))

	dialog.new_entry()
	dialog.input_field.text = "prep"
	dialog.command_field.text = "cast 'armour'\n#nosuchcommand x\n"
	dialog.check_syntax()
	check(not dialog.problems.is_empty() and dialog.save_button.disabled and dialog.syntax_label.text.contains("nosuchcommand"),
		"the syntax check names an unknown client command and holds Save: %s" % dialog.syntax_label.text)
	dialog.command_field.text = "cast 'armour'\n#if {1} {\nsay one\n"
	dialog.check_syntax()
	check(not dialog.problems.is_empty() and dialog.syntax_label.text.contains("not closed"), "an open brace is named: %s" % dialog.syntax_label.text)
	dialog.command_field.text = "cast 'armour'\ncast 'bless'\ncast 'shield'"
	dialog.check_syntax()
	check(dialog.problems.is_empty() and not dialog.save_button.disabled and dialog.syntax_label.text.begins_with("Syntax OK"),
		"three steps check clean: %s" % dialog.syntax_label.text)
	dialog.save_entry()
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
	var at: int = row_named(dialog, "prep")
	check(at >= 0 and str(dialog.list.get_selected().get_text(1)).begins_with("3 lines"), "its row sums it up as three lines")
	dialog.pick(at)
	check(dialog.command_field.get_line_count() == 3 and dialog.command_field.get_line(1) == "cast 'bless'",
		"picked again, one step a line: %s" % dialog.command_field.text)
	check(dialog.detail_title.text == "Edit alias · prep", "the editor is titled for it: %s" % dialog.detail_title.text)
	dialog.filter.text = "cast shield"
	dialog.refresh()
	var found: int = row_named(dialog, "prep")
	check(found >= 0 and KeysDialog.summary(str(dialog.shown[found][2]), "cast shield") == "3 lines · cast 'shield'",
		"the filter finds words of the alias's own lines, and shows the line it found")
	dialog.filter.text = ""
	dialog.refresh()
	typed("#bind -core F5=score")
	dialog.show_tab("bindings")
	await settle()
	check(dialog.layers_note.text.begins_with("1 of your keys replaces a built-in one") and not dialog.layers_note.text.contains("score")
		and dialog.layers_note.tooltip_text.contains("F5: score"), "keys over built-in ones are one line, the list on pointing at it: %s" % dialog.layers_note.text)
	typed("#unbind -core F5")

	dialog.show_tab("actions")
	await settle()
	var hello: int = row_named(dialog, ">hello ^You smile")
	check(hello >= 0, "the labelled action is listed: %s" % [dialog.shown.map(func(row: Array) -> String: return str(row[0]))])
	var item: TreeItem = dialog.list.get_root()
	while item != null and (item.get_metadata(0) == null or int(item.get_metadata(0)) != hello):
		item = item.get_next_in_tree()
	check(item != null and item.get_cell_mode(KeysDialog.ON_COLUMN) == TreeItem.CELL_MODE_CHECK and item.is_checked(KeysDialog.ON_COLUMN),
		"a labelled action has its ON/OFF tick in its row, on")
	dialog.switch_row(hello, false)
	await settle()
	var action: Array = app.commands.engine.effective_actions().filter(func(found: Dictionary) -> bool: return str(found.get("label", "")) == "hello")
	check(not action.is_empty() and not bool(action[0]["on"]), "unticked, the action is off where it stands")

	dialog.show_tab("gags")
	await settle()
	check(row_named(dialog, ">noise ^Rain falls") >= 0 and not dialog.command_field.visible, "Log, Gags & Marks lists the gag, with no commands field")

	var skills: ActionButtons = app.hud.skill_buttons
	skills.put(2, "")
	await settle()
	skills.open_slot(2)
	await settle()
	check(app.commands.slot_popover != null and app.commands.slot_popover.visible and app.commands.slot_popover.slot == skills.first_slot + 2,
		"a click on an empty cell opens SlotPopover on its slot")
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	var page: SlotsPage = dialog.slots_page
	check(dialog.tab == "slots" and page.is_visible_in_tree() and page.slot == skills.first_slot + 2,
		"Manage all opens Slots & Quick on its slot: %d" % page.slot)
	check(page.cell_buttons.size() == page.slots().size() and page.cell_buttons.has(1) and page.cell_buttons.has(13),
		"every cell of the bar stands there, the commands row too: %d" % page.cell_buttons.size())
	page.holds.select(page.hold_names.find(SlotsPage.ALIAS_PREFIX + "prep"))
	page.show_fields()
	page.set_slot()
	await settle()
	check(str(skills.entry_at(2).get("command", "")) == "prep", "an alias put in the slot: %s" % [skills.entry_at(2)])
	page.holds.select(page.hold_names.find("kick"))
	page.show_fields()
	page.set_slot()
	await settle()
	check(str(skills.entry_at(2).get("name", "")) == "kick", "a skill put in the slot: %s" % [skills.entry_at(2)])
	page.clear_slot()
	await settle()
	check(skills.entry_at(2).is_empty(), "Clear slot empties it")
	await check_slot_editing(dialog, page, skills)
	check(page.quick_list.get_child_count() > 0, "the quick actions are listed as text, or what makes them")
	var ai_button: Button = dialog.find_child("AiSetup", true, false) as Button
	check(ai_button != null and not dialog.foot.open, "AI Setup button is present and fixed-input help starts collapsed")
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
	dialog.open()
	await settle()
	check(file_words(dialog, "char") == "Bereg" and dialog.layer_picker.get_item_text(1) == "Bereg"
		and not dialog.syntax_label.text.contains("offline-1"),
		"offline character shows display name Bereg instead of offline-1: %s / %s" % [file_words(dialog, "char"), dialog.syntax_label.text])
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
		print("PASS: Client Settings: six sub-tabs, layer filter, multi-line editor with its syntax check, inline ON/OFF, Slots & Quick in place of the SkillPicker")
	end_test(1 if failed else 0)

func check_slot_editing(dialog: KeysDialog, page: SlotsPage, skills: ActionButtons) -> void:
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
	check(dialog.capturing, "Set key waits for the key")
	press_in(dialog, KEY_F11)
	await settle()
	check(app.commands.engine.binding("play", "F11") == "score" and page.note.text.contains("score"),
		"a key that runs a line of yours is named, not taken: %s" % page.note.text)
	page.key_button.pressed.emit()
	press_in(dialog, KEY_F11)
	await settle()
	check(app.commands.engine.binding("play", "F11") == "#slot %d" % number and page.key_of_slot(number) == "F11" and not dialog.capturing,
		"pressed again it moves to the slot: %s '%s'" % [app.commands.engine.binding("play", "F11"), page.detail_title.text])
	for line: String in ["#bind -core global:F10=#slot %d", "#bind -core F10=#slot %d"]:
		typed(line % number)
	typed("#bind -core F9=bash dis $target")
	await settle()
	page.key_button.pressed.emit()
	press_in(dialog, KEY_F8)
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

func press_in(dialog: KeysDialog, code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	dialog.get_viewport().push_input(key)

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
