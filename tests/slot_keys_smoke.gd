# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func press(fight: FightKeys, bindings: InputBindings, chord: String) -> bool:
	var event: InputEventKey = InputBindings.parse_chord(chord).event()
	event.pressed = true
	var command: String = bindings.command_for(InputBindings.PLAY, event)
	if not command.begins_with("#slot "):
		return false
	return fight.press_slot(int(command.substr(6)))

func run() -> void:
	root.size = Vector2i(1440, 880)
	var hud := Hud.new()
	root.add_child(hud)
	for frame: int in range(3):
		await process_frame
	var vitals := CharVitals.new()
	var director := CombatDirector.new()
	director.vitals = vitals
	hud.add_child(vitals)
	hud.add_child(director)
	vitals.character = "Idwar"
	var sent: Array[String] = []
	var playing: Callable = func() -> bool: return true
	var send: Callable = func(command: String) -> bool:
		sent.append(command)
		return true
	var known := KnownSkills.new()
	hud.add_child(known)
	var model := ActionModel.new()
	model.load_rules()
	for row: ActionButtons in [hud.skill_buttons, hud.spell_buttons]:
		row.bind(director.targets, send, SessionGate.playing_when(playing))
		row.bind_skills(known)
		row.bind_actions(model)
	var fight: FightKeys = hud.fight_keys()
	fight.bind(hud.bindings, null, null, hud.skill_buttons, hud.spell_buttons, director.targets, SessionGate.playing_when(playing))
	await process_frame

	for number: int in range(1, FightKeys.last_slot(fight.rows) + 1):
		if number == 11:  # F11 reports a bug.
			check(hud.bindings.chords_of(FightKeys.slot_command(number)).is_empty(), "slot 11 ships with no key")
			continue
		check(hud.bindings.hint(FightKeys.slot_command(number)) == "F%d" % number, "slot %d ships bound to F%d" % [number, number])
	var slots := InputProfile.new()
	for pair: Array in [["1", 1], ["F2", 2], ["F3", 3], ["7", 7], ["F12", 12]]:
		slots.bindings["play|" + str(pair[0])] = FightKeys.slot_command(int(pair[1]))
	check(hud.bindings.lay([slots]).is_empty(), "the player's own keys are bound to slots")

	hud.skill_buttons.put(0, "bandage")
	hud.skill_buttons.put(1, "kick")
	hud.spell_buttons.put(0, "lightning bolt")
	await process_frame
	check(hud.skill_buttons.entries[0]["name"] == "bandage" and hud.skill_buttons.entries[1]["name"] == "kick"
		and hud.skill_buttons.slots.get(hud.skill_buttons.place_named("bandage")) == 1 and hud.skill_buttons.slots.get(hud.skill_buttons.place_named("kick")) == 2,
		"the picked skills stand in cells 1 and 2, slots 1 and 2: %s" % [hud.skill_buttons.slots])
	sent.clear()
	check(press(fight, hud.bindings, "1") and sent == ["bandage"], "1 sends bandage: %s" % [sent])
	sent.clear()
	check(press(fight, hud.bindings, "F2") and sent == ["kick"], "F2 sends kick: %s" % [sent])
	sent.clear()
	check(press(fight, hud.bindings, "7") and sent == ["cast 'lightning bolt'"], "7 casts the spells' first cell: %s" % [sent])

	var own := InputProfile.new()
	own.bindings["play|Alt+Y"] = "cast 'magic missile' $target"
	hud.bindings.lay([slots, own])
	await process_frame
	check(hud.bindings.command_for(InputBindings.PLAY, InputBindings.parse_chord("F2").event()) == "#slot 2"
		and hud.bindings.command_for(InputBindings.PLAY, InputBindings.parse_chord("F12").event()) == "#slot 12",
		"a later layer leaves the slots their keys")
	sent.clear()
	check(press(fight, hud.bindings, "F2") and sent == ["kick"], "and F2 still sends kick: %s" % [sent])

	hud.skill_buttons.put(2, "slashing weapons")
	await process_frame
	sent.clear()
	check(press(fight, hud.bindings, "F3") and sent.is_empty() and hud.notice().shown_text().contains("passive"),
		"a passive skill sends nothing, and the line says why: %s" % hud.notice().shown_text())

	hud.queue_free()
	for frame: int in range(5):
		await process_frame
	if not failed:
		print("PASS: slots ship bound to F1-F12 but 11; the player's own keys use picked skills and spells, a passive one explained")
	end_test(1 if failed else 0)
