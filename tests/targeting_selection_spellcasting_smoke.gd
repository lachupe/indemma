# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")
const InventoryScript = preload("res://src/runtime/hud/inventory.gd")
const InventoryWindowScript = preload("res://src/runtime/hud/inventory_window.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

var ROOT: String = "user://targeting_selection_spellcasting_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	run.call_deferred()

func typed(line: String) -> void:
	app.console.submit(line)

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
	var tester: Dictionary = app.profiles.create({"name": "Ennor", "side": "free", "race": "elf", "class": "mage"})
	app.profiles_controller.apply_profile(tester)
	await settle()

	var hud: Hud = app.hud
	var targets: TargetState = app.combat.targets
	var skills: ActionButtons = hud.skill_buttons
	var spells: ActionButtons = hud.spell_buttons
	var bar: ActionBar = hud.action_bar
	bar.set_process(false)

	var sent: Array[String] = []
	var playing: Callable = func() -> bool: return true
	var send: Callable = func(cmd: String) -> bool:
		sent.append(cmd)
		return true
	for row: ActionButtons in [skills, spells, hud.extra_buttons]:
		row.bind(targets, send, SessionGate.playing_when(playing))
	hud.variables.bind(targets, hud.doors, SessionGate.playing_when(playing))
	app.commands.engine.send = func(cmd: String) -> void: sent.append(cmd)

	link.feed([
		["Room.Chars.Set", [
			{"id": 10, "name": "Sam", "type": "ally"},
			{"id": 20, "name": "an orc", "type": "npc"},
		]],
		["Group.Set", [
			{"id": 1, "name": "Ennor", "type": "you", "here": true},
			{"id": 2, "name": "Sam", "type": "player", "here": true},
		]],
	])
	await settle(2)

	targets.select(20)
	await settle()
	check(targets.target_word() == "orc" and not hud.variables.selected_value.visible,
		"red target sets $target to orc while sel: pill stays hidden when nothing selected")

	check(hud.group.pick_member(2), "clicking ally in GroupFrames succeeds")
	await settle()
	check(targets.shown_id() == 10 and targets.selected == 20 and targets.selection_word() == "sam",
		"GroupFrames pick_member sets Blue Selection to ally without overwriting Red Target")
	check(hud.variables.selected_value.visible and hud.variables.selected_value.text == "sel: Sam",
		"VariablesLine shows blue sel: pill for selected ally: '%s'" % hud.variables.selected_value.text)
	check(str(app.commands.game_var("selected")) == "sam" and str(app.commands.game_var("selected_kind")) == "figure",
		"$selected and $selected_kind expose Blue Selection")

	spells.put(0, "fireball")
	spells.put(1, "cure serious")
	spells.put(2, "create light")
	spells.put(3, "curse")
	spells.put(4, "block door")
	spells.put(5, "identify")
	skills.put(0, "envenom")
	await settle()

	link.sent.clear()
	hud.stats.choose_spellcasting("quick")
	await settle()
	check(link.sent.is_empty() and hud.stats.effort_now() == "quick" and str(app.commands.game_var("effort")) == "quick",
		"client-local spellcasting speed updates $effort to quick without sending change spellcasting to MUME")

	sent.clear()
	spells.use(spells.entry_at(0))
	check(sent == ["cast quick 'fireball' orc"],
		"combat spell reads Red Target and applies Follow HUD speed by default: %s" % [sent])

	sent.clear()
	spells.use(spells.entry_at(1))
	check(sent == ["cast 'cure serious' sam"],
		"beneficial spell reads Blue Selection ally and leaves casting speed untouched by default: %s" % [sent])

	targets.select_self()
	await settle()
	check(hud.variables.selected_value.visible and hud.variables.selected_value.text == "sel: self",
		"select_self updates VariablesLine to sel: self")
	sent.clear()
	spells.use(spells.entry_at(1))
	check(sent == ["cast 'cure serious'"], "beneficial spell with self selected casts bare on self: %s" % [sent])

	targets.show(20)
	await settle()
	sent.clear()
	spells.use(spells.entry_at(1))
	check(sent == ["cast 'cure serious'"], "beneficial spell never heals a blue-selected hostile figure: %s" % [sent])

	targets.show(10)
	targets.select(-1)
	await settle()
	sent.clear()
	spells.use(spells.entry_at(3))
	check(sent.is_empty(), "curse never targets a blue-selected ally figure: %s" % [sent])

	targets.select_thing(TargetState.KIND_EQUIPMENT, {"word": "equipment.lantern", "raw_word": "lantern", "title": "a brass lantern (worn)"})
	await settle()
	check(hud.variables.selected_value.text == "sel: a brass lantern (worn)",
		"selecting worn equipment updates sel: pill")
	sent.clear()
	spells.use(spells.entry_at(2))
	check(sent == ["cast 'create light' equipment.lantern"],
		"object spell casts on blue-selected worn equipment: %s" % [sent])

	targets.select_thing(TargetState.KIND_INVENTORY, {"word": "inventory.dagger", "raw_word": "dagger", "title": "a steel dagger"})
	await settle()
	sent.clear()
	spells.use(spells.entry_at(3))
	check(sent == ["cast quick 'curse' inventory.dagger"],
		"dual-mode curse casts on blue-selected inventory object out of combat: %s" % [sent])
	sent.clear()
	spells.use(spells.entry_at(5))
	check(sent == ["cast 'identify' inventory.dagger"],
		"identify casts on blue-selected inventory object without effort: %s" % [sent])
	sent.clear()
	skills.use(skills.entry_at(0))
	check(sent == ["poison inventory.dagger"],
		"envenom uses poison command on selected weapon: %s" % [sent])

	targets.select_thing(TargetState.KIND_CONTAINER_ITEM, {"word": "ring", "raw_word": "ring", "title": "a gold ring", "container": "backpack"})
	await settle()
	sent.clear()
	spells.use(spells.entry_at(5))
	check(sent.is_empty(), "object spell refuses item still inside a container: %s" % [sent])

	targets.target_thing(TargetState.KIND_ROOM_ITEM, {"word": "room.web", "raw_word": "web", "title": "a sticky web", "thing": 0})
	await settle()
	check(targets.target_word() == "room.web" and hud.variables.target_value.text == "target: a sticky web",
		"red-targeting a room object updates target_word and VariablesLine: '%s'" % hud.variables.target_value.text)
	sent.clear()
	spells.use(spells.entry_at(0))
	check(sent == ["cast quick 'fireball' room.web"],
		"fireball casts on red-targeted room web: %s" % [sent])

	targets.select_thing(TargetState.KIND_DOOR, {"word": "gate east", "raw_word": "gate east", "title": "gate east", "dir": "east"})
	await settle()
	sent.clear()
	spells.use(spells.entry_at(4))
	check(sent == ["cast quick 'block door' gate east"],
		"block door casts on selected door with Follow HUD speed by default: %s" % [sent])

	targets.select_thing(TargetState.KIND_INVENTORY, {"word": "inventory.sword", "raw_word": "sword", "title": "a long sword"})
	targets.on_room_changed()
	await settle()
	check(targets.selection_word() == "inventory.sword" and targets.target_word().is_empty(),
		"on_room_changed preserves inventory selection while clearing room-bound object target")

	hud.variables.selected_value.pressed.emit()
	await settle()
	check(targets.selection_kind() == TargetState.KIND_NONE and not hud.variables.selected_value.visible,
		"clicking sel: pill clears selection and hides pill")

	typed("#alias mybolt=cast $effort 'lightning bolt' $target")
	targets.select(20)
	await settle()
	sent.clear()
	app.commands.run_typed("mybolt")
	check(sent == ["cast quick 'lightning bolt' orc"],
		"player alias reads client-local $effort cleanly: %s" % [sent])

	spells.open_slot(1)
	await settle()
	var pop: SlotPopover = app.commands.slot_popover
	check(pop != null and pop.visible and pop.speed_bar.visible and pop.speed_picker.selected == 1,
		"SlotPopover shows Casting speed picker defaulting to Server default for cure serious")
	pop.speed_picker.select(0)
	pop.speed_picker.item_selected.emit(0)
	await settle()
	targets.select_self()
	sent.clear()
	spells.use(spells.entry_at(1))
	check(sent == ["cast quick 'cure serious'"],
		"opting cure serious into Follow HUD in SlotPopover applies quick speed: %s" % [sent])
	pop.speed_picker.select(5)
	pop.speed_picker.item_selected.emit(5)
	await settle()
	sent.clear()
	spells.use(spells.entry_at(1))
	check(sent == ["cast careful 'cure serious'"],
		"pinning Fixed: careful in SlotPopover emits cast careful regardless of HUD speed: %s" % [sent])
	pop.manage_button.pressed.emit()
	await settle()
	var page: SlotsPage = app.commands.dialog.slots_page
	check(page.speed_bar.visible and page.speed_picker.selected == 5,
		"SlotsPage reflects pinned Casting speed for cure serious")
	app.main_menu.settings.close()
	await settle()

	var press_left := InputEventMouseButton.new()
	press_left.button_index = MOUSE_BUTTON_LEFT
	press_left.pressed = true
	targets.clear_selection()
	await settle()
	check(not hud.frame.chosen, "hero UnitFrame.chosen is false when self is not selected")
	hud.frame.gui_input.emit(press_left)
	await settle()
	check(targets.selection_kind() == TargetState.KIND_SELF and hud.frame.chosen,
		"left-clicking hero UnitFrame calls select_self and sets chosen border")
	hud.frame.queue_redraw()
	await settle()
	targets.clear_selection()
	await settle()
	check(not hud.frame.chosen, "clearing selection clears hero UnitFrame.chosen")
	hud.frame.queue_redraw()
	await settle()

	targets.show(10)
	targets.select(20)
	await settle()
	var sam_card: Control = hud.group.item_of(2)
	check(sam_card != null and bool(sam_card.get("chosen")) and not bool(sam_card.get("targeted")),
		"GroupFrames ally card highlights Blue Selection and not Red Target")
	targets.select(10)
	await settle()
	check(bool(sam_card.get("targeted")), "GroupFrames ally card highlights Red Target when targeted")
	targets.select(20)
	targets.clear_selection()
	await settle()

	var inv_feature: InventoryScript = null
	for feature: Node in app.features:
		if feature is InventoryScript:
			inv_feature = feature
	check(inv_feature != null, "Inventory feature is attached to MapExplorer")
	var inv_win: InventoryWindowScript = inv_feature.window
	var ci: CharItemsScript = app.session_controller.readers.char_items
	ci.inventory_known = true
	ci.carried_doubted = false
	ci.carried_unclear = false
	inv_win.model.char_items = ci
	inv_win.model.set_inventory([{"name": "a brass lantern", "count": 1}, {"name": "a leather backpack", "count": 1, "container": true}])
	inv_win.model.set_equipment([{"name": "a silk cloak", "slot": "about"}])
	var bag_tab: String = inv_win.model.set_container({"keyword": "backpack", "where": "carried", "items": [{"name": "a gold ring", "count": 1}]})
	inv_win.refresh()
	await settle()
	var lantern_cell: Control = inv_win.storage.pool[0]
	inv_win.select_item(lantern_cell)
	await settle()
	check(targets.selection_kind() == TargetState.KIND_INVENTORY and targets.selection_word() == "inventory.lantern"
		and inv_win.is_selected_source("inventory", 0, ""),
		"InventoryWindow.select_item publishes unambiguous inventory selection: %s" % targets.selection_word())
	inv_win._menu_source = inv_win.selected_source.duplicate(true)
	inv_win.target_selected_item()
	await settle()
	check(targets.target_kind == TargetState.KIND_INVENTORY and targets.target_word() == "inventory.lantern"
		and inv_win.is_target_source("inventory", 0, ""),
		"InventoryWindow.target_selected_item sets Red Target on inventory item: %s" % targets.target_word())

	ci.carried_doubted = true
	ci.carried_unclear = true
	inv_win.select_item(inv_win.storage.pool[0])
	await settle()
	check(targets.selection_kind() == TargetState.KIND_INVENTORY and targets.selection_word().is_empty(),
		"doubted inventory item refuses bare-keyword fallback: '%s'" % targets.selection_word())
	sent.clear()
	spells.use(spells.entry_at(5))
	check(sent.is_empty(), "identify refuses ambiguous inventory item with empty word: %s" % [sent])
	ci.carried_doubted = false
	ci.carried_unclear = false

	inv_win.select_item(inv_win.storage.pool[0])
	await settle()
	app.session_controller.readers.room_contents.on_contents({"serverId": 1, "seen": true, "entered": true, "objects": [
		{"index": 0, "line": "A wooden chest stands here.", "name": "a wooden chest", "count": 1, "container": true, "keyword": "chest", "target": "chest", "state": {}},
		{"index": 1, "line": "A torch lies here.", "name": null, "count": 2, "container": false, "keyword": "", "target": null, "state": {}},
	]})
	await settle()
	app.commands.select_thing_by_index(0)
	await settle(2)
	check(targets.selection_kind() == TargetState.KIND_ROOM_ITEM and targets.selection_word() == "room.chest"
		and inv_win.selected_source.is_empty() and not inv_win.is_selected_source("inventory", 0, "")
		and hud.info.things_list.picked == 0,
		"selecting a room item clears InventoryWindow selection and highlights RoomList: %s / %s" % [targets.selection_word(), hud.info.things_list.picked])
	app.commands.select_thing_by_index(1)
	await settle(2)
	check(targets.selection_kind() == TargetState.KIND_ROOM_ITEM and targets.selection_thing_index() == 1
		and targets.selection_word().is_empty() and hud.info.things_list.picked == 1,
		"ambiguous room item highlights RoomList without bare-keyword fallback: '%s'" % targets.selection_word())

	inv_win.choose_tab(1, true)
	await settle()
	inv_win.select_item(inv_win.storage.pool[0])
	await settle()
	var renamed: Dictionary[String, String] = {}
	renamed[bag_tab] = "bag2"
	inv_win.rename_tabs(renamed)
	await settle()
	check(targets.selection_kind() == TargetState.KIND_CONTAINER_ITEM
		and str((targets.selection.get("source", {}) as Dictionary).get("tab", "")) == "bag2",
		"rename_tabs keeps TargetState container source tab in sync")
	inv_win.selected_source = {"role": "ground", "index": 0, "tab": ""}
	targets.select_thing(TargetState.KIND_ROOM_ITEM, {"word": "room.chest", "title": "chest", "thing": 0, "source": inv_win.selected_source})
	inv_win.clear_selection()
	await settle()
	check(targets.selection_kind() == TargetState.KIND_NONE,
		"InventoryWindow.clear_selection clears KIND_ROOM_ITEM selection")

	link.feed([
		["Char.Vitals", {"hp": 90, "maxhp": 100, "position": "fighting", "opponent": "an orc", "opponent-hits": "fine"}],
		["Room.Chars.Update", {"id": 20, "fighting": "you"}],
	])
	await settle(2)
	targets.target_thing(TargetState.KIND_ROOM_ITEM, {"word": "room.web", "raw_word": "web", "title": "a sticky web", "thing": 0})
	app.combat.pick_opponent()
	await settle()
	check(targets.target_kind == TargetState.KIND_ROOM_ITEM and targets.target_word() == "room.web",
		"CombatDirector.pick_opponent does not overwrite red-targeted room object in combat")
	targets.target_thing(TargetState.KIND_DOOR, {"word": "gate east", "raw_word": "gate east", "title": "gate east", "dir": "east"})
	app.combat.pick_opponent()
	await settle()
	check(targets.target_kind == TargetState.KIND_DOOR and targets.target_word() == "gate east",
		"CombatDirector.pick_opponent does not overwrite red-targeted door in combat")
	targets.select(-1)
	app.combat.pick_opponent()
	await settle()
	check(targets.selected == 20, "CombatDirector.pick_opponent picks engaged foe once target is cleared")

	var in_fight_gate: SessionGate = SessionGate.playing_when(playing)
	in_fight_gate.vitals_source = func() -> CharVitals: return app.vitals
	spells.bind(targets, send, in_fight_gate)
	targets.select(20)
	targets.select_thing(TargetState.KIND_INVENTORY, {"word": "inventory.dagger", "raw_word": "dagger", "title": "a steel dagger"})
	await settle()
	sent.clear()
	spells.use(spells.entry_at(3))
	check(sent == ["cast quick 'curse' orc"],
		"curse in combat prioritizes Red Target foe over Blue-selected object: %s" % [sent])
	spells.bind(targets, send, SessionGate.playing_when(playing))
	link.feed([
		["Char.Vitals", {"hp": 90, "maxhp": 100, "position": "standing", "opponent": null}],
		["Room.Chars.Update", {"id": 20, "fighting": null}],
	])
	await settle(2)

	spells.put(0, "divination")
	spells.put(1, "lightning bolt")
	spells.put(2, "earthquake")
	spells.put(3, "break door")
	spells.put(4, "portal")
	skills.put(0, "bash")
	skills.put(1, "search")
	await settle()

	targets.select_thing(TargetState.KIND_INVENTORY, {"word": "inventory.dagger", "title": "a steel dagger"})
	targets.select(-1)
	sent.clear()
	spells.use(spells.entry_at(0))
	check(sent.is_empty(), "divination rejects selected object: %s" % [sent])
	targets.show(10)
	sent.clear()
	spells.use(spells.entry_at(0))
	check(sent == ["cast 'divination' sam"], "divination casts on selected figure: %s" % [sent])

	targets.target_thing(TargetState.KIND_ROOM_ITEM, {"word": "room.web", "title": "web", "thing": 0})
	sent.clear()
	spells.use(spells.entry_at(1))
	check(sent.is_empty(), "foe-only lightning bolt rejects red-targeted object: %s" % [sent])

	sent.clear()
	spells.use(spells.entry_at(2))
	check(sent == ["cast quick 'earthquake'"], "area spell casts bare with Follow HUD speed: %s" % [sent])

	targets.select_thing(TargetState.KIND_DOOR, {"word": "gate east", "title": "gate east", "dir": "east"})
	sent.clear()
	spells.use(spells.entry_at(3))
	check(sent == ["cast quick 'break door' gate east"], "door_or_object break door casts on selected door: %s" % [sent])
	targets.select(-1)
	sent.clear()
	skills.use(skills.entry_at(0))
	check(sent == ["bash gate east"], "bash out of combat targets selected door when no Red Target: %s" % [sent])
	sent.clear()
	skills.use(skills.entry_at(1))
	check(sent == ["search gate east"], "effort_or_dir search targets selected door: %s" % [sent])

	spells.run_cell = Callable()
	sent.clear()
	spells.use(spells.entry_at(4))
	check(sent.is_empty(), "prompted spell does not send bare command when prompt runner is unavailable: %s" % [sent])

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: targeting, unified selection, highlighting, MUME spell aiming, and client-local per-spell casting speed")
	end_test(1 if failed else 0)
