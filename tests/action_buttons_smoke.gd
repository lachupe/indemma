# tier: fast
extends "res://tests/test_support.gd"

# The skill and spell buttons beside the fight line (ActionButtons, src/runtime/hud/action_buttons.gd), synthetic: the
# class alone under the root, a CombatDirector that has only its RoomChars (never in the tree), and a sender that
# records what would have gone to MUME. tests/bottom_bars_smoke.gd has them inside the whole HUD (their place
# beside the fight line, two tooltips, three clicks at the opponent); here:
#   - a row by itself shows nothing; the placeholder lists (data/ui/dummy_skills.json, which only the tests and the
#     capture tools read now), given by hand: which buttons, in which order, their short words, node names, the
#     pill's height and look, their hints and that none has a tooltip; the word made for an entry that has no `short`
#     (tests/skill_slots_smoke.gd has the character's own list, from the `prac` table);
#   - when the row shows: only in the game, and only with something in it; no button is disabled while the player
#     can act;
#   - slots and dimming, as far as a row alone goes: no slot and no key until they are given, and every button
#     dimmed, deaf and sending nothing while the player cannot act (tests/fight_keys_smoke.gd has the keys, the
#     ring and what Char.Vitals says);
#   - what a click sends, exactly, for each button: the skill's word or `cast '<name>'`, then the target's word
#     where the entry takes one -- `2.orc` for the second orc, a player's own name, the last word of a long name --
#     and bare with no target, with a target that has left the room, with no director;
#   - the edges: no sender, an empty list, items that are not entries, a list given again and again (no button left
#     over, none renamed, the old ones freed), figures given as floats, nothing left behind at the end.
#
#   ./run.sh --headless --script tests/action_buttons_smoke.gd

var failed: bool = false
var sent: Array[String] = []
var playing: bool = false

func record(text: String) -> bool:
	sent.append(text)
	return true

## What pressing the button of `entry_name` sends: the button's own `pressed`, as a click gives it.
func press(row: ActionButtons, entry_name: String) -> Array[String]:
	sent.clear()
	(row.buttons[row.place_named(entry_name)] as Button).pressed.emit()
	return sent.duplicate()

func texts(row: ActionButtons) -> Array:
	return row.get_children().map(func(child: Node) -> String: return (child as Button).text)

func orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

func run() -> void:
	await settle(2)
	var orphans_before: int = orphans()

	# -- The placeholder lists, given by hand --
	var skills := ActionButtons.new("skills")
	var spells := ActionButtons.new("spells")
	check(skills.entries.is_empty() and skills.get_child_count() == 0 and spells.get_child_count() == 0,
		"a row by itself shows nothing: the placeholder list is not read unless it is given")
	skills.load_entries(ActionButtons.read_dummy("skills"))
	spells.load_entries(ActionButtons.read_dummy("spells"))
	check(skills.name == "Skills" and spells.name == "Spells" and skills.kind == "skills" and spells.kind == "spells",
		"the two rows are named for what they hold")
	check(not skills.visible and not spells.visible, "hidden until the game says a character is in it")
	check(skills.alignment == BoxContainer.ALIGNMENT_END and spells.alignment == BoxContainer.ALIGNMENT_BEGIN,
		"skills lean on the fight line from the left, spells from the right")
	check(skills.cell_names() == ["bash", "kick", "rescue", "disengage"] and texts(skills) == ["Bash", "Kick", "Rescue", "Diseng"],
		"the skills, in the file's order, each a short word: %s %s" % [skills.cell_names(), texts(skills)])
	check(spells.cell_names() == ["magic missile", "chill touch", "cure light", "armour"]
		and texts(spells) == ["Missile", "Chill", "Cure", "Armour"], "the spells likewise: %s %s" % [spells.cell_names(), texts(spells)])
	check(skills.get_child_count() == skills.entries.size() and spells.get_child_count() == spells.entries.size(),
		"one button per entry")
	check((spells.buttons[spells.place_named("magic missile")] as Button).name == "MagicMissile" and (skills.buttons[skills.place_named("bash")] as Button).name == "Bash",
		"a button's node is named for its entry")
	var all_buttons: Array = skills.get_children() + spells.get_children()
	check(all_buttons.all(func(b: Button) -> bool: return b.custom_minimum_size == Vector2(0.0, ActionButtons.PILL_HEIGHT) and b.size_flags_vertical == Control.SIZE_SHRINK_END),
		"every button is a pill of the fight line's height standing on the row's bottom, as wide as its word")
	check(skills.custom_minimum_size.y == ActionButtons.HEIGHT and spells.custom_minimum_size.y == ActionButtons.HEIGHT, "and the row is as high as it was")
	var family := Button.new()
	HudStyle.soft_button(family, "Flee")
	var bash_pill: Button = skills.buttons[skills.place_named("bash")]
	var kick_pill: Button = skills.buttons[skills.place_named("kick")]
	var wide_pill: Button = skills.buttons[skills.place_named("disengage")]
	check(bash_pill.get_theme_font_size("font_size") == family.get_theme_font_size("font_size")
		and (bash_pill.get_theme_stylebox("normal") as StyleBoxFlat).corner_radius_top_left == (family.get_theme_stylebox("normal") as StyleBoxFlat).corner_radius_top_left
		and (bash_pill.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == (family.get_theme_stylebox("normal") as StyleBoxFlat).bg_color,
		"of the fight line's own look: the type, the round ends and the ground of Flee and Hit")
	family.free()
	check(wide_pill.get_combined_minimum_size().x > bash_pill.get_combined_minimum_size().x
		and bash_pill.get_combined_minimum_size().x > kick_pill.get_combined_minimum_size().x - 8.0 and bash_pill.get_combined_minimum_size().x < 60.0,
		"a longer word makes a wider pill: %s, %s, %s" % [bash_pill.get_combined_minimum_size().x, kick_pill.get_combined_minimum_size().x,
			wide_pill.get_combined_minimum_size().x])
	check(ActionButtons.short_of({"name": "magic missile", "short": "Missile"}) == "Missile" and ActionButtons.short_of({"name": "track"}) == "Track"
		and ActionButtons.short_of({"name": "backstab"}) == "Backstab" and ActionButtons.short_of({"name": "disengage"}) == "Disenga"
		and ActionButtons.short_of({"name": "chill touch"}) == "Chill" and ActionButtons.short_of({"name": "protection from evil"}) == "Protect"
		and ActionButtons.short_of({"name": "bash", "short": " "}) == "Bash" and ActionButtons.short_of({}) == "",
		"the word is the entry's `short`; without one, a one-word name whole up to eight letters and cut to seven past that, a longer name by its first word")
	check(all_buttons.all(func(b: Button) -> bool: return b.focus_mode == Control.FOCUS_NONE and b.mouse_filter == Control.MOUSE_FILTER_STOP),
		"taking the mouse and never the keyboard")
	check(all_buttons.all(func(b: Button) -> bool: return not b.disabled), "and none is disabled")
	check(ActionButtons.read_dummy("skills").size() == 4 and ActionButtons.read_dummy("nothing such").is_empty(),
		"a kind the file does not have gives no entries")

	# -- Hints, and no tooltips --
	skills.refresh()
	spells.refresh()
	check(all_buttons.all(func(b: Button) -> bool: return b.tooltip_text.is_empty()), "no button has a tooltip: play mode has none")
	check(KeyHints.hint_of(skills.buttons[skills.place_named("bash")]) == "bash · 85% · 12 moves",
		"a skill's hint: what a click sends, and what the list states of it: %s" % KeyHints.hint_of(skills.buttons[skills.place_named("bash")]))
	check(KeyHints.hint_of(skills.buttons[skills.place_named("disengage")]) == "disengage · 55% · 4 moves", "another")
	check(KeyHints.hint_of(spells.buttons[spells.place_named("magic missile")]) == "cast 'magic missile' · 90% · 10 mana",
		"a spell's: cast with the name in quotes, and its mana: %s" % KeyHints.hint_of(spells.buttons[spells.place_named("magic missile")]))
	check(KeyHints.hint_of(spells.buttons[spells.place_named("armour")]) == "cast 'armour' · 95% · 8 mana", "a spell without a target")

	# -- When the row shows --
	root.add_child(skills)
	root.add_child(spells)
	await settle(2)
	check(not skills.visible and not spells.visible, "not bound to anything, in the tree: still hidden, and no error")
	check(press(skills, "bash").is_empty(), "and a press sends nothing while there is no sender")
	var director := CombatDirector.new()
	var chars := RoomChars.new()
	director.chars = chars
	check(orphans() >= orphans_before + 2, "(the orphan count sees the director and the room, kept out of the tree: %d)" % orphans())
	skills.bind(director.targets, record, SessionGate.playing_when(func() -> bool: return playing))
	spells.bind(director.targets, record, SessionGate.playing_when(func() -> bool: return playing))
	await settle(2)
	check(not skills.visible and not spells.visible, "bound, with no character in the game: hidden")
	playing = true
	await settle(2)
	check(skills.visible and spells.visible, "a character in the game: both rows show")
	playing = false
	await settle(2)
	check(not skills.visible and not spells.visible, "and they go when it leaves")
	playing = true
	await settle(2)

	# -- What a click sends --
	check(press(skills, "bash") == ["bash"] and press(spells, "magic missile") == ["cast 'magic missile'"],
		"nobody picked and no fight: the bare skill or spell, for MUME to use the opponent or ask")
	chars.apply_set([
		{"id": 7, "name": "a big orc", "type": "npc"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
		{"id": 9, "name": "*Gandalf*", "type": "ally"},
		{"id": 10, "name": "a large, hairy spider", "type": "npc"},
	])
	check(press(skills, "bash") == ["bash"], "a full room and nobody picked: still bare")
	director.targets.select(8)
	check(director.targets.target_word() == "2.orc", "the second orc picked is 2.orc")
	check(press(skills, "bash") == ["bash 2.orc"], "bash at it: %s" % [sent])
	check(press(skills, "kick") == ["kick 2.orc"], "kick at it: %s" % [sent])
	check(press(skills, "rescue") == ["rescue 2.orc"], "rescue names the target too: %s" % [sent])
	check(press(skills, "disengage") == ["disengage"], "disengage takes no target: %s" % [sent])
	check(press(spells, "magic missile") == ["cast 'magic missile' 2.orc"], "a spell at it: %s" % [sent])
	check(press(spells, "chill touch") == ["cast 'chill touch' 2.orc"], "the other one: %s" % [sent])
	check(press(spells, "cure light") == ["cast 'cure light'"] and press(spells, "armour") == ["cast 'armour'"],
		"spells on oneself go bare, whoever is picked")
	director.targets.select(7)
	check(press(skills, "bash") == ["bash 1.orc"], "the first of two orcs is 1.orc: %s" % [sent])
	director.targets.select(9)
	check(press(skills, "rescue") == ["rescue gandalf"] and press(spells, "magic missile") == ["cast 'magic missile' gandalf"],
		"a player goes by name, without the asterisks: %s" % [sent])
	director.targets.select(10)
	check(press(skills, "kick") == ["kick spider"], "a long name by its last word: %s" % [sent])
	chars.apply_remove(7)
	director.targets.select(8)
	# Step 2b: for half a second after an orc left, the orcs' count is not trusted and a press sends nothing.
	check(press(skills, "bash").is_empty(), "just after an orc left, a bash at an orc is held back: %s" % [sent])
	chars.clock = func() -> float: return Time.get_ticks_msec() / 1000.0 + 1.0
	director.targets.pick_clock = chars.clock
	check(press(skills, "bash") == ["bash orc"], "the only orc left needs no number: %s" % [sent])
	chars.apply_remove(8)
	check(press(skills, "bash") == ["bash"] and press(spells, "chill touch") == ["cast 'chill touch'"],
		"the one picked has left the room: bare, not its old word: %s" % [sent])
	director.targets.select(-1)
	sent.clear()
	for i: int in range(3):
		(skills.buttons[skills.place_named("kick")] as Button).pressed.emit()
	check(sent == ["kick", "kick", "kick"], "one command per press")
	skills.bind(null, record, SessionGate.playing_when(func() -> bool: return playing))
	check(press(skills, "bash") == ["bash"], "no director at all: bare")
	skills.bind(director.targets, Callable(), SessionGate.playing_when(func() -> bool: return playing))
	check(press(skills, "bash").is_empty(), "no sender: nothing, and no error")
	skills.bind(director.targets, record, SessionGate.playing_when(func() -> bool: return playing))
	check(skills.command_for({"name": "bash"}, "") == "bash" and skills.command_for({"name": "bash"}, "2.orc") == "bash 2.orc"
		and spells.command_for({"name": "sleep"}, "troll") == "cast 'sleep' troll", "command_for, the one place a command is put together")

	# -- Slots, and while the player cannot act --
	check(skills.slots.is_empty() and skills.hint_of(skills.place_named("bash")).is_empty() and skills.entry_in_slot(1).is_empty() and skills.bindings == null,
		"a row alone has no slots and no key table")
	skills.set_slots({1: 2, 9: 3})
	check(skills.slots == {1: 2} and skills.entry_in_slot(2).get("name") == "kick" and skills.hint_of(skills.place_named("kick")).is_empty()
		and (skills.faces[skills.place_named("kick")] as ActionButtons.Face).hint.is_empty(), "slots are given from outside; with no key table no key is shown")
	check(not KeyHints.hint_of(skills.buttons[skills.place_named("bash")]).contains("F10"), "and the hint names no key: the list's own `key` is not one")
	check(skills.busy().is_empty() and not skills.dimmed, "the player can act: the row is lit")
	skills.casting_slot = true
	await settle(2)
	check(skills.busy() == "busy" and skills.dimmed and skills.get_children().all(func(b: Button) -> bool:
		return b.disabled and is_equal_approx(b.modulate.a, ActionButtons.DIM_ALPHA)), "busy with a slot's cast: every button dimmed and disabled")
	check(press(skills, "bash").is_empty() and press(skills, "disengage").is_empty(), "and a press sends nothing")
	skills.casting_slot = false
	await settle(2)
	check(not skills.dimmed and skills.get_children().all(func(b: Button) -> bool: return not b.disabled and b.modulate.a == 1.0)
		and press(skills, "bash") == ["bash"], "free again: lit, and a press sends")
	check((skills.faces[skills.place_named("bash")] as ActionButtons.Face).lit > 0.0, "the button that was used lights up")
	skills.start_ring(skills.place_named("bash"))
	skills.step_ring()
	check(skills.ring_state(skills.place_named("bash")) == "holding" and skills.ring_state(skills.place_named("kick")).is_empty() and skills.ring_progress() > 0.0
		and (skills.faces[skills.place_named("bash")] as ActionButtons.Face).state == "holding", "a ring started on a button is that button's")
	skills.end_ring("broken")
	check(skills.ring_state(skills.place_named("bash")) == "broken", "and breaks")
	skills.ring = {}
	skills.set_slots({})
	playing = false
	check(press(skills, "bash").is_empty(), "out of the game a press sends nothing")
	playing = true

	# -- Other lists, and the edges --
	var old: Array = skills.get_children()
	var given: Array = [{"name": "track", "knowledge": 40.0, "moves": 3.0}, 7, "bash", null, {}, {"name": ""},
		{"short": "Zz"}, {"name": "backstab", "short": "Stab", "target": true, "mana": 0}]
	skills.load_entries(given)
	check(skills.cell_names() == ["track", "backstab"] and skills.get_child_count() == 2 and skills.entries.size() == 2,
		"a new list replaces the old at once, and what is not an entry with a name is left out: %s, %d buttons"
		% [skills.cell_names(), skills.get_child_count()])
	check(texts(skills) == ["Track", "Stab"], "an entry without a short word gets one made from its name: %s" % [texts(skills)])
	skills.refresh()
	check(KeyHints.hint_of(skills.buttons[skills.place_named("track")]) == "track · 40% · 3 moves",
		"figures read from JSON as floats are shown whole: %s" % KeyHints.hint_of(skills.buttons[skills.place_named("track")]))
	check(KeyHints.hint_of(skills.buttons[skills.place_named("backstab")]) == "backstab · 0 mana",
		"what the entry does not state is left out of the hint: %s" % KeyHints.hint_of(skills.buttons[skills.place_named("backstab")]))
	director.targets.select(10)
	check(press(skills, "backstab") == ["backstab spider"] and press(skills, "track") == ["track"], "and the new buttons send: %s" % [sent])
	check(KeyHints.hint_of(skills.buttons[skills.place_named("backstab")]) == "backstab spider · 0 mana",
		"and the hint says what a click sends now, at the one picked: %s" % KeyHints.hint_of(skills.buttons[skills.place_named("backstab")]))
	for i: int in range(3):
		skills.load_entries(given)
	check(skills.get_child_count() == 2 and skills.buttons.size() == 2,
		"the same list given three times in one frame leaves two buttons, not eight: %d" % skills.get_child_count())
	check((skills.buttons[skills.place_named("track")] as Button).name == "Track" and (skills.buttons[skills.place_named("backstab")] as Button).name == "Backstab",
		"and their names are not taken by the ones before: %s" % (skills.buttons[skills.place_named("track")] as Button).name)
	check(skills.buttons[skills.place_named("track")] == skills.get_child(0) and skills.buttons[skills.place_named("backstab")] == skills.get_child(1),
		"the buttons kept by name are the ones in the row")
	await settle(2)
	check(old.all(func(b: Variant) -> bool: return not is_instance_valid(b)), "the old buttons are freed")
	check(skills.visible, "a row with something in it stays up")
	skills.load_entries([])
	await settle(2)
	check(skills.get_child_count() == 0 and skills.buttons.is_empty() and skills.entries.is_empty() and not skills.visible,
		"an empty list: no buttons, and the row is hidden even in the game")
	skills.load_entries(ActionButtons.read_dummy("skills"))
	await settle(2)
	check(skills.visible and skills.cell_names() == ["bash", "kick", "rescue", "disengage"], "and the list given back brings it up again")

	# -- Nothing left behind --
	skills.queue_free()
	spells.queue_free()
	director.free()
	chars.free()
	await settle(3)
	check(orphans() == orphans_before, "no node is left over: %d orphans, %d before" % [orphans(), orphans_before])

	if not failed:
		print("PASS: the skill and spell buttons: lists, hints, when they show, what each click sends, the edges")
	end_test(1 if failed else 0)
