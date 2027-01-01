# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")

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
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: targeting, unified selection, highlighting, MUME spell aiming, and client-local per-spell casting speed")
	end_test(1 if failed else 0)
