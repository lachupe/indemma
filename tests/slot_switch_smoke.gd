# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://slot_switch_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink
var engine: CommandEngine
var skills: ActionButtons
var fight: FightKeys
var sent: Array[String] = []
var notes: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func press(chord: String) -> void:
	var down: InputEventKey = InputBindings.parse_chord(chord).event()
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func typed(line: String) -> void:
	notes.clear()
	app.console.submit(line)

func mark_at(place: int) -> String:
	var entry: Dictionary = skills.entry_at(place)
	if entry.is_empty():
		return "empty"
	var face: ActionButtons.Face = skills.faces[skills.place_named(str(entry["name"]))]
	return face.mark

func hint_at(place: int) -> String:
	var face: ActionButtons.Face = skills.faces[skills.place_named(str(skills.entry_at(place)["name"]))]
	return face.hint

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
	app.main_menu.load_key_layers()
	engine = app.commands.engine
	engine.listening = func() -> bool: return true
	engine.send = func(text: String) -> void: sent.append(text)
	engine.said.connect(func(text: String, _bad: bool) -> void: notes.append(text))
	var playing: Callable = func() -> bool: return true
	var send: Callable = func(command: String) -> bool:
		sent.append(command)
		return true
	var known := KnownSkills.new()
	app.hud.add_child(known)
	skills = app.hud.skill_buttons
	for row: ActionButtons in [skills, app.hud.spell_buttons]:
		row.bind(app.combat.targets, send, SessionGate.playing_when(playing))
		row.bind_skills(known)
	fight = app.hud.fight_keys()
	fight.bind(app.hud.bindings, null, null, skills, app.hud.spell_buttons, app.combat.targets, SessionGate.playing_when(playing))
	await settle()
	for place: int in range(skills.places):
		skills.put(place, "")
	await settle()

	forms()
	await switches()
	await keys()
	await exchanges()
	await injection()
	await page()

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: a cell holds an action's switch, and an action exchanges what a cell holds")
	end_test(1 if failed else 0)

func forms() -> void:
	check(CommandEngine.switch_of("#action !idle") == ["action", "idle"], "#action !idle is a switch")
	check(CommandEngine.switch_of("#gag !noise") == ["gag", "noise"], "#gag !noise is one too")
	for line: String in ["", "look", "#action", "#action !", "#action +idle", "#action !a b", "#action !a=b", "#print !idle"]:
		check(CommandEngine.switch_of(line).is_empty(), "'%s' is no switch" % line)

func switches() -> void:
	typed("#bind 1=#slot 1")
	typed("#action >idle ^You feel idle.=stand")
	typed("#slot 1 idle=#action !idle")
	await settle()
	check(mark_at(0) == "on", "the cell shows the action is on: '%s'" % mark_at(0))
	await press("1")
	check(engine.switch_state("action", "idle") == "off" and mark_at(0) == "off", "a press turns it off, and the cell shows it: '%s'" % mark_at(0))
	sent.clear()
	engine.hear("You feel idle.")
	check(sent.is_empty(), "an action switched off by its cell does not run: %s" % [sent])
	await press("1")
	check(mark_at(0) == "on", "the next press turns it on")
	engine.hear("You feel idle.")
	check(sent == ["stand"], "and it runs again: %s" % [sent])
	typed("#action -idle")
	await settle()
	check(mark_at(0) == "off", "a typed #action -idle shows on the cell")
	engine.set_key_on(str(engine.effective_actions().filter(func(action: Dictionary) -> bool: return str(action["label"]) == "idle")[0]["key"]), true)
	await settle()
	check(mark_at(0) == "on", "the settings editor's tick shows on the cell")
	for turn: int in range(CommandEngine.FIRE_LIMIT + 2):
		engine.hear("You feel idle.")
	await settle()
	check(mark_at(0) == "off", "an action the fire bound stopped shows off")
	await press("1")
	check(mark_at(0) == "on", "and one press switches it on again")
	for line: String in ["#gag >hum You hear a hum", "#level >low You see dust=3", "#mark >red You see blood=red"]:
		typed(line)
		var verb: String = line.get_slice(" ", 0).trim_prefix("#")
		var label: String = line.get_slice(" ", 1).trim_prefix(">")
		check(engine.switch_state(verb, label) == "on", "%s %s stands: %s" % [verb, label, notes])
		typed("#slot 2 %s=#%s !%s" % [label, verb, label])
		await settle()
		check(mark_at(1) == "on", "a cell shows a %s is on" % verb)
		fight.press_slot(2)
		await settle()
		check(engine.switch_state(verb, label) == "off" and mark_at(1) == "off", "and a press turns the %s off" % verb)
	typed("#unaction idle")
	await settle()
	check(mark_at(0) == "gone", "a cell whose label is gone says so: '%s'" % mark_at(0))
	notes.clear()
	sent.clear()
	fight.press_slot(1)
	check(notes.size() == 1 and "no action labelled idle" in notes[0] and sent.is_empty(), "and a press is a plain notice: %s" % [notes])

func keys() -> void:
	check(hint_at(0) == "1", "a switch with no key of its own shows the slot's: '%s'" % hint_at(0))
	typed("#bind F9=#action !idle")
	await settle()
	check(hint_at(0) == "F9", "with a key of its own it shows that: '%s'" % hint_at(0))
	typed("#alias heal=cast 'cure light'")
	typed("#slot 1 heal=heal")
	await settle()
	check(hint_at(0) == "1", "an alias with no key shows the slot's: '%s'" % hint_at(0))
	typed("#bind F10=heal")
	await settle()
	check(hint_at(0) == "F10", "an alias with a key shows its own: '%s'" % hint_at(0))
	check(mark_at(0).is_empty(), "an alias is no switch and shows no state")

func exchanges() -> void:
	typed("#slot 1 Rest=rest")
	typed("#action >bow ^You wield a bow.=#slot 1 Shoot=shoot orc")
	typed("#action >bare ^You stop using &1.=#unslot 1")
	await settle()
	var saved: String = JSON.stringify(skills.saved_items())
	sent.clear()
	await press("1")
	check(sent == ["rest"], "the key runs what the cell holds: %s" % [sent])
	sent.clear()
	engine.hear("You wield a bow.")
	fight.press_slot(1)
	check(sent == ["shoot orc"], "a press in the frame of the exchange runs the new content whole: %s" % [sent])
	await press("1")
	check(sent == ["shoot orc", "shoot orc"], "and the key runs it with no rebinding: %s" % [sent])
	check(JSON.stringify(skills.saved_items()) == saved and not "Shoot" in JSON.stringify(skills.record(false)), "an exchange by an action is not saved")
	skills.rebuild()
	check(str(skills.entry_at(0).get("name", "")) == "Shoot", "it outlasts the row built again")
	typed("#slot 3 Look=look")
	check(str(skills.entry_at(0).get("name", "")) == "Shoot" and not "Shoot" in JSON.stringify(skills.record(false)), "another cell put by the player saves without it")
	engine.hear("You stop using a bow.")
	check(skills.entry_at(0).is_empty() and "Rest" in JSON.stringify(skills.record(false)), "an action's #unslot empties the cell, the saved one stays")
	engine.hear("You wield a bow.")
	typed("#slot 1 Sit=sit")
	check(str(skills.entry_at(0).get("name", "")) == "Sit" and "Sit" in JSON.stringify(skills.record(false)), "what the player puts there replaces the exchange and is saved")
	typed("#action >skilled ^You feel skilled.=#slot 1 bandage")
	engine.hear("You feel skilled.")
	check(str(skills.entry_at(0).get("name", "")) == "bandage", "an action may put a skill")
	typed("#slot 2 bandage")
	check(str(skills.entry_at(1).get("name", "")) == "bandage" and str(skills.entry_at(0).get("name", "")) == "Sit", "a skill stands in one cell only: the player's own place wins")
	typed("#unslot 2")
	check(str(skills.entry_at(0).get("name", "")) == "Sit", "and the exchange it replaced does not come back")

func injection() -> void:
	typed("#action >growl ^&1 growls at you.=#slot 1 Hit=kill $1")
	for foe: String in ["a wolf;flee", "a \"wolf' {x}", "a $target $1 wolf", "a wolf=#quit"]:
		engine.hear(foe + " growls at you.")
		sent.clear()
		fight.press_slot(1)
		check(sent == ["kill " + foe], "a mob's name is data in the cell: %s" % [sent])
	typed("#action >named ^&1 bows to you.=#slot 1 $1=nod")
	engine.hear("a;b=c bows to you.")
	sent.clear()
	fight.press_slot(1)
	check(str(skills.entry_at(0).get("name", "")) == "a;b=c" and sent == ["nod"], "and data in the label: %s %s" % [skills.entry_at(0), sent])
	typed("#action >bad ^&1 waves.=#slot 1 $1")
	notes.clear()
	engine.hear("an elf waves.")
	check(str(skills.entry_at(0).get("name", "")) == "a;b=c" and not notes.is_empty(), "a skill named by a variable is refused: %s" % [notes])
	typed("#unslot 1")
	await settle()

func page() -> void:
	typed("#action >nap ^You yawn.=sleep")
	app.commands.open_dialog()
	await settle()
	var slots: SlotsPage = app.commands.keys_page().slots_page
	slots.refresh()
	slots.pick(1)
	var at: int = slots.hold_names.find(SlotsPage.SWITCH_PREFIX + "#action !nap")
	check(at >= 0, "the slot editor lists the action's switch")
	check(slots.hold_names.has(SlotsPage.SWITCH_PREFIX + "#gag !hum"), "and a gag's")
	if at < 0:
		return
	slots.holds.select(at)
	slots.show_fields()
	slots.set_slot()
	await settle()
	check(str(skills.entry_at(0).get("command", "")) == "#action !nap" and mark_at(0) == "on", "Set puts it on the cell")
	check(slots.holds.selected == slots.hold_names.find(SlotsPage.SWITCH_PREFIX + "#action !nap"), "and the editor shows it held")
	typed("#unaction nap")
	slots.refresh()
	slots.pick(1)
	check("no action labelled nap" in slots.note.text, "the editor says the label is gone: '%s'" % slots.note.text)
