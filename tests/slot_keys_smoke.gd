# tier: fast
extends "res://tests/test_support.gd"

# The twelve cells' function keys (HUD v1 round 4; the user, 2026-10-11: "F1 F2 etc do not work. I placed bandage and i
# placed slashing weapons. didnt work"), synthetic, no map: a warrior's profile, the shipped rules (ActionModel), a
# skill put in a cell through the picker, and the very key event asked of the resolver (hud.bindings), whose answer
# (`#slot N`) presses the cell as the game's input controller does:
#   - F1 on bandage sends `bandage`; F2 on kick sends `kick`; F7 on a spell in the spells' cells casts it;
#   - a binding of the player's own on another key leaves the cells their function keys;
#   - a passive skill (slashing weapons) is not offered as usable: pressed, it sends nothing and says so.
#
#   ./run.sh --headless --script tests/slot_keys_smoke.gd

var failed: bool = false

## The key event through the resolver; its `#slot N` presses the cell, as `run_bound` does.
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

	# Through the picker, as the user did.
	hud.skill_buttons.open_picker(0)
	hud.skill_buttons.picker.picked.emit("bandage")
	hud.skill_buttons.open_picker(1)
	hud.skill_buttons.picker.picked.emit("kick")
	hud.spell_buttons.open_picker(0)
	hud.spell_buttons.picker.picked.emit("lightning bolt")
	for picker: SkillPicker in [hud.skill_buttons.picker, hud.spell_buttons.picker]:
		picker.hide()
	await process_frame
	check(hud.skill_buttons.entries[0]["name"] == "bandage" and hud.skill_buttons.entries[1]["name"] == "kick"
		and hud.skill_buttons.slots.get("bandage") == 1 and hud.skill_buttons.slots.get("kick") == 2,
		"the picked skills stand in cells 1 and 2, slots 1 and 2: %s" % [hud.skill_buttons.slots])
	sent.clear()
	check(press(fight, hud.bindings, "F1") and sent == ["bandage"], "F1 sends bandage: %s" % [sent])
	sent.clear()
	check(press(fight, hud.bindings, "F2") and sent == ["kick"], "F2 sends kick: %s" % [sent])
	sent.clear()
	check(press(fight, hud.bindings, "F7") and sent == ["cast 'lightning bolt'"], "F7 casts the spells' first cell: %s" % [sent])

	# A binding of the player's own on Alt+Y: the cells keep F2 and F12.
	var own := InputProfile.new()
	own.bindings["play|Alt+Y"] = "cast 'magic missile' $target"
	hud.bindings.lay([own])
	await process_frame
	check(hud.bindings.command_for(InputBindings.PLAY, InputBindings.parse_chord("F2").event()) == "#slot 2"
		and hud.bindings.command_for(InputBindings.PLAY, InputBindings.parse_chord("F12").event()) == "#slot 12",
		"with a layer of the player's own the cells keep F2 and F12")
	sent.clear()
	check(press(fight, hud.bindings, "F2") and sent == ["kick"], "and F2 still sends kick: %s" % [sent])

	# A passive skill.
	hud.skill_buttons.open_picker(2)
	hud.skill_buttons.picker.picked.emit("slashing weapons")
	hud.skill_buttons.picker.hide()
	await process_frame
	sent.clear()
	check(press(fight, hud.bindings, "F3") and sent.is_empty() and hud.notice().shown_text().contains("passive"),
		"a passive skill sends nothing, and the line says why: %s" % hud.notice().shown_text())

	hud.queue_free()
	for frame: int in range(5):
		await process_frame
	if not failed:
		print("PASS: the cells' function keys: picked skills and spells on F1-F12, over a layer of the player's own, a passive one explained")
	end_test(1 if failed else 0)
