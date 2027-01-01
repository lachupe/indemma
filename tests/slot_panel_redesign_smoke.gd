# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")
const SlotMenuScript = preload("res://src/runtime/hud/slot_menu.gd")

var ROOT: String = "user://slot_panel_redesign_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	run.call_deferred()

func typed(line: String) -> void:
	app.console.submit(line)

func press_key(target_node: Node, code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	target_node.get_viewport().push_input(key)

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
	var tester: Dictionary = app.profiles.create({"name": "Aran", "side": "free", "race": "man", "class": "mage"})
	app.profiles_controller.apply_profile(tester)
	await settle()

	var hud: Hud = app.hud
	var skills: ActionButtons = hud.skill_buttons
	var spells: ActionButtons = hud.spell_buttons
	var extras: ActionButtons = hud.extra_buttons
	var bar: ActionBar = hud.action_bar
	bar.set_process(false)

	skills.put(0, "bash")
	skills.put(1, "kick")
	spells.put(0, "fireball")
	extras.put_command(0, "Wave", "wave")
	await settle()

	check(bar.swap_slots(1, 7), "cross-row swap between slot 1 and slot 7 succeeds")
	await settle()
	check(str(skills.entry_at(0).get("name", "")) == "fireball" and str(spells.entry_at(0).get("name", "")) == "bash",
		"slot 1 and slot 7 exchanged contents across rows")
	check(bar.swap_slots(1, 13), "cross-row swap into extra row slot 13 succeeds")
	await settle()
	check(str(skills.entry_at(0).get("name", "")) == "Wave" and str(extras.entry_at(0).get("name", "")) == "fireball",
		"custom command and skill swapped across main and extra rows")

	var drag_btn: Button = skills.buttons[0]
	var drop_btn: Button = spells.buttons[0]
	check(not bar.is_locked() and bar.can_drag(), "action bar allows drag while unlocked and out of combat")
	var payload: Variant = drag_btn._get_drag_data(Vector2.ZERO)
	check(payload is Dictionary and int((payload as Dictionary).get("slot", 0)) == 1, "cell drag returns slot payload")
	check(drop_btn._can_drop_data(Vector2.ZERO, payload), "target cell accepts slot drag payload")
	drop_btn._drop_data(Vector2.ZERO, payload)
	await settle()
	check(str(spells.entry_at(0).get("name", "")) == "Wave" and str(skills.entry_at(0).get("name", "")) == "bash",
		"HUD cell drop swapped slot 1 and slot 7")
	bar.set_locked(true)
	check(bar.is_locked() and not bar.can_drag() and skills.buttons[0]._get_drag_data(Vector2.ZERO) == null,
		"locking bar blocks dragging cells")
	bar.set_locked(false)

	link.feed([["Char.Vitals", {"opponent": "an orc"}]])
	await settle()
	check(not bar.can_drag() and skills.buttons[0]._get_drag_data(Vector2.ZERO) == null,
		"active combat blocks dragging HUD cells")
	link.feed([["Char.Vitals", {"opponent": ""}]])
	await settle()
	check(bar.can_drag(), "leaving combat re-enables dragging HUD cells")

	typed("#action >swaptest ^You test swap.=#slot 1 TempCmd=say temp")
	app.commands.engine.hear("You test swap.")
	await settle()
	check(skills.is_exchanged(0) and str(skills.entry_at(0).get("name", "")) == "TempCmd",
		"action temporarily exchanged slot 1")
	check(bar.swap_slots(1, 2), "swapping a temporarily exchanged slot succeeds")
	await settle()
	check(str(skills.entry_at(1).get("name", "")) == "TempCmd" and str(skills.entry_at(0).get("name", "")) == "kick",
		"swap_slots moves visible exchanged entry rather than discarding it")
	typed("#unaction swaptest")
	await settle()

	check(bar.duplicate_slot(7, 14), "duplicate_slot copies slot 7 to slot 14")
	await settle()
	check(str(extras.entry_at(1).get("command", "")) == "wave", "slot 14 received duplicated command")

	check(bar.put_skill_unique(2, "bash"), "put_skill_unique moves skill uniquely")
	await settle()
	check(str(skills.entry_at(1).get("name", "")) == "bash" and str(skills.entry_at(0).get("name", "")) != "bash",
		"skill is not duplicated across slots")

	typed("#alias myheal=cast 'cure light'")
	typed("#action >nap ^You yawn.=sleep")
	typed("#quick -mob orc Taunt=say orc")
	await settle()

	skills.open_slot(2)
	await settle()
	var pop: SlotPopover = app.commands.slot_popover
	check(pop != null and pop.visible and pop.slot == 3, "open_slot opens anchored SlotPopover on slot 3")
	check(app.main_menu.settings == null or not app.main_menu.settings.visible, "opening a slot does not open SettingsWindow")

	pop.search_field.text = "slashing"
	pop._rebuild_list()
	check(pop._first_skill.is_empty(), "passive skills are excluded from SlotPopover search")
	pop.search_field.text = "rescue"
	pop._rebuild_list()
	check(pop._first_skill == "rescue", "usable skill matches search in SlotPopover")
	pop._submit_search("rescue")
	await settle()
	check(not pop.visible and str(skills.entry_at(2).get("name", "")) == "rescue",
		"Enter in SlotPopover search assigns skill and closes popover")

	skills.open_slot(2)
	await settle()
	pop.tabs.current_tab = SlotPopover.TAB_ALIASES
	pop.search_field.text = "myheal"
	pop._rebuild_list()
	check(pop._first_alias == "myheal", "alias tab finds alias")
	var first_alias_btn: Button = pop.list_box.get_child(0) as Button if pop.list_box.get_child_count() > 0 else null
	check(first_alias_btn != null and first_alias_btn.text.contains("cast 'cure light'") and not first_alias_btn.text.contains("[\"") and not first_alias_btn.text.contains("core"),
		"alias row renders clean command body without layer array: '%s'" % (first_alias_btn.text if first_alias_btn != null else ""))
	pop._submit_search("myheal")
	await settle()
	check(str(skills.entry_at(2).get("command", "")) == "myheal", "alias assigned via SlotPopover")

	skills.open_slot(2)
	await settle()
	pop.tabs.current_tab = SlotPopover.TAB_SWITCHES
	pop.search_field.text = "nap"
	pop._rebuild_list()
	check(pop._first_switch == "#action !nap", "switches tab finds labelled action")
	pop._submit_search("nap")
	await settle()
	check(str(skills.entry_at(2).get("command", "")) == "#action !nap", "switch assigned via SlotPopover")

	skills.open_slot(2)
	await settle()
	pop.start_capture()
	check(pop.capturing, "SlotPopover enters key capture")
	press_key(pop, KEY_ESCAPE)
	await settle()
	check(not pop.capturing and pop.visible and app.commands.engine.binding("play", "F3") == "#slot 3",
		"Escape cancels key capture without unbinding key or closing popover")
	press_key(pop, KEY_ESCAPE)
	await settle()
	check(not pop.visible, "Escape closes SlotPopover when not capturing")
	skills.open_slot(2)
	await settle()
	pop.unbind_key()
	await settle()
	check(SlotsPage.slot_keys(hud.bindings, 3).is_empty(), "Unbind removes slot 3 key cleanly")
	pop.take_key("F3")
	await settle()
	check(SlotsPage.slot_keys(hud.bindings, 3).has("F3"), "take_key binds F3 back to slot 3")

	pop.tabs.current_tab = SlotPopover.TAB_COMMAND
	pop.command_field.text = "say ready $0"
	pop.label_field.text = "Ready"
	pop.ask_toggle.button_pressed = true
	pop.ask_field.text = "who:"
	pop.icon_picker.open_at(pop.icon_button, skills, "")
	pop.icon_picker.search.text = "flee"
	pop.icon_picker._rebuild()
	var flee_tile: Button = pop.icon_picker.grid.get_node_or_null("Icon_flee") as Button
	check(flee_tile != null, "SlotIconPicker filters and renders matching icon tile")
	if flee_tile != null:
		flee_tile.pressed.emit()
	else:
		pop._on_icon_picked("flee")
	pop.save_command()
	await settle()
	check(not pop.visible and str(skills.entry_at(2).get("command", "")) == "say ready $0"
		and str(skills.entry_at(2).get("icon", "")) == "flee"
		and str(skills.entry_at(2).get("ask", "")) == "who:",
		"Command tab in SlotPopover saves command, icon from SlotIconPicker, and ask prompt")

	skills.open_slot(2)
	await settle()
	pop.manage_button.pressed.emit()
	await settle()
	var dialog: KeysDialog = app.commands.dialog
	var page: SlotsPage = dialog.slots_page
	check(not pop.visible and app.main_menu.settings.visible and dialog.tab == "slots" and page.slot == 3,
		"Manage all jumps from SlotPopover to SlotsPage on slot 3")
	check(not page.hold_names.has("slashing weapons"), "SlotsPage excludes passive skills")

	page.pick_filter.text = "kick"
	page._refilter_holds()
	check(page.holds.selected == SlotsPage.HOLD_COMMAND and page.command_field.text == "say ready $0",
		"filtering holds in SlotsPage preserves command draft without mutating selection")
	page.pick_filter.text = ""
	page._refilter_holds()

	page.holds.select(page.hold_names.find("rescue"))
	page.holds.item_selected.emit(page.holds.selected)
	check(page.type_picker.selected == SlotsPage.TYPE_SKILL and not page.command_field.editable and page.ask_field.text.is_empty(),
		"selecting a skill clears stale ask_field and keeps command_field read-only")
	page.set_slot()
	await settle()
	check(str(skills.entry_at(2).get("name", "")) == "rescue",
		"replacing an asking command slot with a skill succeeds cleanly")

	var grid_src: Button = page.cell_buttons[3]
	var grid_dst: Button = page.cell_buttons[4]
	var grid_payload: Variant = grid_src._get_drag_data(Vector2.ZERO)
	check(grid_payload is Dictionary and grid_dst._can_drop_data(Vector2.ZERO, grid_payload),
		"SlotsPage GridCell accepts slot drag payload")
	grid_dst._drop_data(Vector2.ZERO, grid_payload)
	await settle()
	check(str(skills.entry_at(3).get("name", "")) == "rescue",
		"SlotsPage GridCell drag-and-drop swapped slot 3 into slot 4")

	var taunt_rm: Node = page.place_list.find_child("RemovePlace_taunt", true, false)
	var taunt_ed: Node = page.place_list.find_child("EditPlace_taunt", true, false)
	check(taunt_rm != null and taunt_ed != null, "SlotsPage lists saved Taunt place quick button with Edit and Remove")
	(taunt_ed as Button).pressed.emit()
	check(page.place_label_in.text == "Taunt" and page.place_cmd_in.text == "say orc" and page.place_word_in.text == "orc",
		"Edit on place quick button populates the form")
	page.place_cmd_in.text = "say $0"
	page._add_place_quick()
	await settle()
	check(page.place_cmd_in.text == "say $0" and not page.note.text.is_empty(),
		"invalid place quick preserves input fields and reports error in note: '%s'" % page.note.text)
	page.place_cmd_in.text = "say charge"
	page._add_place_quick()
	await settle()
	check(page.place_label_in.text.is_empty() and page.place_list.find_child("RemovePlace_taunt", true, false) != null,
		"saving updated place quick button clears form and keeps row")
	(page.place_list.find_child("RemovePlace_taunt", true, false) as Button).pressed.emit()
	await settle()
	check(page.place_list.find_child("RemovePlace_taunt", true, false) == null,
		"Remove on place quick button removes the saved rule")

	dialog.show_tab("actions")
	await settle()
	var polluted: Array = dialog.shown.filter(func(row: Array) -> bool: return str(row[0]).begins_with("#quick "))
	check(polluted.is_empty(), "saved #quick place rules no longer pollute Actions tab")

	dialog.show_tab("slots")
	await settle()
	page.quick_label_in.text = "WaveNow"
	page.quick_cmd_in.text = "wave"
	page._add_session_quick()
	await settle()
	check(hud.quick.labels().has("WaveNow"), "SlotsPage adds session quick button")
	var quick_ed: Button = page.quick_list.find_child("EditQuick_wavenow", true, false) as Button
	check(quick_ed != null, "SlotsPage offers Edit on session quick button")
	if quick_ed != null:
		quick_ed.pressed.emit()
		check(page.quick_label_in.text == "WaveNow" and page.quick_cmd_in.text == "wave",
			"Edit on session quick button populates form")
	page._remove_session_quick("WaveNow")
	await settle()
	check(not hud.quick.labels().has("WaveNow"), "SlotsPage removes session quick button")

	var menu := SlotMenuScript.new()
	root.add_child(menu)
	var ran: Array[String] = []
	menu.open_for("kick", Vector2(100, 100), func(_n: String) -> int: return 0, func(_s: int) -> String: return "",
		func(cmd: String) -> void: ran.append(cmd))
	var extra_sub: PopupMenu = menu.get_node_or_null(SlotMenuScript.EXTRA_SUBMENU) as PopupMenu
	check(extra_sub != null and extra_sub.item_count == 12, "SlotMenu exposes extra slots 13-24 submenu")
	extra_sub.id_pressed.emit(15)
	check(ran == ["#slot 15 kick"], "SlotMenu submenu dispatches #slot 15 command")
	menu.queue_free()

	app.main_menu.settings.close()
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: slot panel redesign (SlotPopover, HUD drag-and-drop, WYSIWYG SlotsPage, Quick manager, SlotMenu 1-24)")
	end_test(1 if failed else 0)
