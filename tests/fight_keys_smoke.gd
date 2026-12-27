# tier: fast
extends "res://tests/test_support.gd"

# The keys for the fight (TODO 8.7; FightKeys, src/runtime/hud/fight_keys.gd), synthetic: a HUD alone under the root with
# its real bindings (hud.bindings, the classic preset laid for the assist and rescue keys) and a command line
# (ConsolePanel), the fight's state fed by hand as GMCP and MMapper packages, and a send that records what would have
# gone to MUME. No map, no link, no world scene. A key goes through the resolver and its command is done by the part
# the click reaches (tests/hud_keys_support.gd), as InputController does, with its rule that a key that would type
# a character waits while a line is being typed;
#   - assist and rescue: the key sends what the click sends, for the same ally (the picked one, else the leader;
#     the picked ally, else the buffer), nothing with nobody and never a bare `assist`; one wait for both;
#   - the mood: the pill's steps (the action the mood keys had), one wait, stopping at either end;
#   - the slots: which entries they are, the key in each one's corner, the command by key and by click with and
#     without a target; the ring on the slot that began a cast, stepping, cleared after done and after broken, none
#     for a cast no slot began; dimmed, deaf and sending nothing while the player cannot act;
#   - typing: a digit typed into the command line is a digit, and does nothing while the line holds text; the
#     function keys work meanwhile;
#   - the band's hints follow a rebinding: Hit, Assist, the buffer's rescue key, a slot's corner; the old keys do nothing.
#
#   ./run.sh --headless --script tests/fight_keys_smoke.gd

const Keys = preload("res://tests/hud_keys_support.gd")

var failed: bool = false
var sent: Array[String] = []
var accept: bool = true
var playing: bool = false

var hud: Hud
var console: ConsolePanel
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var fight: FightKeys
var keys: InputBindings
var bar: TargetBar
var badges: ModeBadges
var skills: ActionButtons
var spells: ActionButtons

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	if accept:
		sent.append(text)
	return accept

## One package to everything that reads it, as the link would hand it out.
func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	bar.refresh()
	hud.stats.refresh()

## Nothing waits for MUME any more: the next press is taken.
func answered() -> void:
	bar.pending.clear()
	badges.pending.clear()
	bar.refresh()
	badges.refresh()

## A chord ("F4", "1") pressed: the command it is bound to, done; what it sent.
func key(chord: String, _unicode: int = 0) -> Array[String]:
	sent.clear()
	Keys.press(hud, chord)
	await settle(1)
	return sent.duplicate()

## A digit of the number row as a keyboard gives it, with its character.
func digit(number: int) -> Array[String]:
	return await key(str(number), 48 + number)

## What a click on `button` sends: its own `pressed`, as a click gives it.
func act(action: Callable) -> Array[String]:
	sent.clear()
	action.call()
	return sent.duplicate()

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	return sent.duplicate()

static func assist_words(bar: TargetBar) -> String:
	var ally: Dictionary = bar.assist_ally()
	return "Assist %s" % ally["title"] if not ally.is_empty() else "Assist"

static func assist_off(bar: TargetBar) -> bool:
	return bar.assist_ally().is_empty() or bar.waiting("assist")

static func faded(control: Control) -> bool:
	return control.modulate.a < 0.6

## A left or right press on the mood's pill, as the engine gives it to the button.
func mood_press(index: MouseButton, double: bool = false) -> InputEventMouseButton:
	var press := InputEventMouseButton.new()
	press.button_index = index
	press.pressed = true
	press.double_click = double
	return press

## A press on the mood's pill, and what was sent after the double click's time ran out.
func press_mood_pill(index: MouseButton) -> Array[String]:
	sent.clear()
	badges.mood.gui_input.emit(mood_press(index))
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	return sent.duplicate()

func face(row: ActionButtons, entry_name: String) -> ActionButtons.Face:
	return row.faces[row.place_named(entry_name)]

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	console = ConsolePanel.new()
	hud.attach(console, [])
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director]:
		hud.add_child(node)
	# The fight without a crowd or a figure of the player's own: what the bars and the keys read needs neither.
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	keys = hud.bindings
	bar = hud.target
	badges = hud.stats.badges
	skills = hud.skill_buttons
	spells = hud.spell_buttons

func run() -> void:
	root.size = Vector2i(1600, 900)
	var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	build()
	await settle(3)
	the_table()
	# The slots as they were planned before the twelve cells (the first two skills, then the first two spells, four
	# slots): FightKeys.positional off. The twelve cells' plan, one slot per cell, is tests/hud_round3_smoke.gd's.
	hud.fight_keys().positional = false
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	# The slots show the character's own skills in the game; here the placeholder list is given by hand.
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	fight = hud.fight_keys()
	await settle(3)
	aim_hints()
	await out_of_the_game()
	await the_assist()
	await the_rescue()
	await the_mood()
	await the_slots()
	await the_ring()
	await cannot_act()
	await typing()
	await rebinding()
	await other_lists()

	hud.queue_free()
	await settle(3)
	var left: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	check(left <= orphans, "nothing left behind: %d nodes without a parent, %d before" % [left, orphans])
	if failed:
		end_test(1)
		return
	print("PASS: the fight's keys: assist and rescue, the mood, the slots with their ring and dimming, typing, rebinding")
	end_test(0)

# -- The table -----------------------------------------------------------------------------------

class CountedBindings extends InputBindings:
	var reads: int = 0

	func entries() -> Array[Dictionary]:
		reads += 1
		return super.entries()

func aim_hints() -> void:
	var table := CountedBindings.new()
	table.lay([])
	bar.bind_keys(table)
	bar.refresh()
	var expected: String = KeyHints.hint_of(bar.flee)
	check(expected == "Space", "the shipped aim key is shown")
	var started: int = Time.get_ticks_usec()
	for repeat: int in 60:
		for entry: Dictionary in table.entries():
			if entry["context"] == InputBindings.PLAY and InputBindings.first_word(str(entry["command"])) == "#aim":
				var spec: InputBindings.Spec = InputBindings.parse(str(entry["input"]))
				if spec != null and spec.chord != null and spec.event != "release":
					check(spec.chord.shown() == expected, "the first eligible aim key matches the list")
					break
	var scanned: int = Time.get_ticks_usec() - started
	table.reads = 0
	started = Time.get_ticks_usec()
	for repeat: int in 60:
		check(bar.key_of(&"flee") == expected, "the indexed flee hint stays current")
	var indexed: int = Time.get_ticks_usec() - started
	print("Flee hint, 60 lookups: list %d us, indexed %d us" % [scanned, indexed])
	var profile := InputProfile.new()
	profile.bindings["global|F1"] = "#aim flee"
	profile.bindings["play|release:F2"] = "#aim flee"
	profile.bindings["play|Middle"] = "#aim flee"
	profile.bindings["play|F3"] = "#aimless"
	profile.bindings["play|F4"] = "#aim look"
	profile.bindings["play|hold:F5"] = "#aim flee"
	profile.bindings["play|F6"] = "flee"
	table.shipped = [profile]
	check(table.lay([]).is_empty(), "the custom hint bindings lay")
	bar.refresh()
	check(KeyHints.hint_of(bar.flee) == "F4", "use the first Play aim key regardless of argument")
	var changed := InputProfile.new()
	changed.bindings["play|F4"] = ""
	table.lay_one(changed)
	bar.refresh()
	check(KeyHints.hint_of(bar.flee) == "F5", "unbinding reveals the next aim key")
	changed.bindings["play|hold:F5"] = ""
	table.lay([changed])
	bar.refresh()
	check(KeyHints.hint_of(bar.flee) == "F6", "fall back to flee after a full relayout")
	check(table.reads == 0, "refresh never builds the full binding list")
	bar.bind_keys(keys)
	bar.refresh()

func the_table() -> void:
	# The rest of this test plays with the function keys of the classic preset (F1 kill, F4 assist, F9 rescue).
	check(keys.lay([fixture_layer("input/fight_keys.txt")]).is_empty() and keys.command_for(InputBindings.PLAY, InputBindings.parse_chord("F4").event()) == "#assist",
		"the classic preset lays")

# -- Out of the game -----------------------------------------------------------------------------

func out_of_the_game() -> void:
	check(hud.get_node_or_null("FightKeys") == fight and fight.bindings == keys and bar.bindings == keys and skills.bindings == keys,
		"the HUD has one FightKeys, and the band reads the same bindings")
	say("Group.Set", [{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "leader": true}, {"id": 1, "name": "Tester", "type": "you", "mapid": 100}])
	say("Room.Chars.Set", [{"id": 21, "name": "*Gandalf*", "type": "ally"}])
	var all: Array[String] = []
	for chord: String in ["F4", "F9", "F12"]:
		all.append_array(await key(chord))
	for number: int in [1, 2, 3, 4]:
		all.append_array(await digit(number))
	check(all.is_empty(), "no key sends anything while no character is in the game: %s" % [all])
	playing = true
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "mood": "normal", "alertness": "normal", "position": "standing"})
	say("Group.Set", [{"id": 1, "name": "Tester", "type": "you", "mapid": 100}])
	say("Room.Chars.Set", [])
	await settle(3)

# -- Assist --------------------------------------------------------------------------------------

func the_assist() -> void:
	check(assist_words(bar) == "Assist" and assist_off(bar), "nobody to assist: the button is disabled, and says no key: %s" % assist_words(bar))
	check((await key("F4")).is_empty() and not bar.waiting("assist"), "F4 with nobody sends nothing, never a bare assist")
	say("Group.Set", [
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "leader": true},
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100},
		{"id": 3, "name": "Sam", "type": "ally", "mapid": 100, "hp": 60, "maxhp": 90},
	])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally", "fighting": 8},
		{"id": 22, "name": "*Sam*", "type": "ally"},
		{"id": 25, "name": "*Grishnakh*", "type": "enemy"},
		{"id": 7, "name": "a big orc", "type": "npc"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": 21},
	])
	await settle(2)
	check(bar.visible and assist_words(bar) == "Assist Gandalf" and not assist_off(bar),
		"the leader, fighting: Assist names him: %s" % assist_words(bar))
	var by_key: Array[String] = await key("F4")
	check(by_key == ["assist gandalf"] and bar.waiting("assist") and assist_off(bar) and bar.waiting("assist"),
		"F4 sends assist for him, and the button waits, faded: %s" % [by_key])
	check((await key("F4")).is_empty() and act(bar.press_assist).is_empty(), "neither the key nor a click is sent while it waits")
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "Gandalf"})
	check(not bar.waiting("assist") and not bar.waiting("assist"), "MUME's answer ends the wait the key began")
	var by_click: Array[String] = act(bar.press_assist)
	check(by_click == by_key and bar.waiting("assist"), "the click sends the same, and waits the same: %s" % [by_click])
	bar.pending["assist"]["at"] = float(bar.pending["assist"]["at"]) - TargetBar.AWAIT_SECONDS - 1.0
	bar.refresh()
	check(not bar.waiting("assist") and not bar.waiting("assist"), "five seconds end the wait")
	director.targets.select(22)
	await settle(2)
	by_key = await key("F4")
	answered()
	by_click = act(bar.press_assist)
	answered()
	check(assist_words(bar) == "Assist Sam" and by_key == ["assist sam"] and by_click == by_key,
		"a picked ally comes before the leader, for the key as for the click: %s %s" % [by_key, by_click])
	director.targets.select(25)
	await settle(2)
	by_key = await key("F4")
	answered()
	check(by_key == ["assist gandalf"], "an enemy picked is nobody to assist: the leader again: %s" % [by_key])
	accept = false
	check((await key("F4")).is_empty() and not bar.waiting("assist"), "a send that refuses leaves no wait")
	accept = true
	director.targets.select(-1)

# -- Rescue --------------------------------------------------------------------------------------

func the_rescue() -> void:
	check((await key("F9")).is_empty() and not bar.waiting("rescue"), "F9 with no buffer and nobody picked sends nothing")
	say("Char.Vitals", {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "buffer": "Gandalf", "buffer-hits": "wounded"})
	await settle(2)
	check(bar.buffer.visible and bar.buffer.text == "→ Gandalf wounded" and KeyHints.hint_of(bar.buffer) == "F9 · rescue" and not bar.buffer.disabled,
		"the buffer's pill is his state, F9 · rescue is its hint: %s / %s" % [bar.buffer.text, KeyHints.hint_of(bar.buffer)])
	var by_key: Array[String] = await key("F9")
	check(by_key == ["rescue gandalf"] and bar.waiting("rescue") and bar.buffer.disabled and faded(bar.buffer),
		"F9 rescues the buffer, and the pill waits, faded: %s" % [by_key])
	check((await key("F9")).is_empty() and click(bar.buffer).is_empty(), "neither the key nor a click is sent while it waits")
	say("MMapper.Combat.Event", {"kind": "rescue", "actor": "you", "target": "Gandalf"})
	check(not bar.waiting("rescue") and not faded(bar.buffer), "MUME's answer ends the wait the key began")
	var by_click: Array[String] = click(bar.buffer)
	answered()
	check(by_click == by_key, "the click sends the same: %s" % [by_click])
	# A picked ally comes first for the key. The line is then about the ally, and says no buffer.
	director.targets.select(22)
	await settle(2)
	check(not bar.buffer.visible and bar.key_rescue_word() == "sam" and bar.rescue_word() == "gandalf",
		"with another ally picked the key is for that one, the pill's click still for the buffer")
	by_key = await key("F9")
	check(by_key == ["rescue sam"] and bar.waiting("rescue"), "F9 rescues the picked ally: %s" % [by_key])
	answered()
	by_click = click(bar.buffer)
	answered()
	check(by_click == ["rescue gandalf"], "and the pill's own press the one it names: %s" % [by_click])
	director.targets.select(21)
	by_key = await key("F9")
	answered()
	check(by_key == ["rescue gandalf"], "the buffer himself picked: him, once: %s" % [by_key])
	# The buffer is the player, or no ally: nothing to rescue.
	director.targets.select(-1)
	say("Char.Vitals", {"buffer": "Tester", "buffer-hits": "hurt"})
	await settle(2)
	check(bar.buffer.text == "→ you" and (await key("F9")).is_empty(), "the opponent is on the player: no key on the words, and F9 sends nothing")
	say("Char.Vitals", {"buffer": "Grishnakh", "buffer-hits": "fine"})
	await settle(2)
	check(bar.buffer.text == "→ Grishnakh fine" and (await key("F9")).is_empty(), "an enemy is not rescued: %s" % bar.buffer.text)
	director.targets.select(25)
	check((await key("F9")).is_empty(), "nor an enemy picked")
	director.targets.select(22)
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "position": "standing", "buffer": "", "buffer-hits": ""})
	await settle(2)
	by_key = await key("F9")
	answered()
	check(by_key == ["rescue sam"], "out of a fight a picked ally is still rescued by the key: %s" % [by_key])
	playing = false
	check((await key("F9")).is_empty(), "and nothing out of the game")
	playing = true
	director.targets.select(-1)
	await settle(2)

# -- The mood ------------------------------------------------------------------------------------

func the_mood() -> void:
	badges.press_mood(1)
	check(sent.back() == "change mood brave" and badges.waiting("mood") and faded(badges.mood), "the next mood, and the pill waits: %s" % [sent])
	sent.clear()
	badges.press_mood(1)
	badges.press_mood(-1)
	check(sent.is_empty(), "nothing more while it waits")
	answered()
	# HUD v1 round 3 (the user: "Let it be clickable and selectable"): the pill's click opens every mood at once and sends
	# nothing by itself.
	sent.clear()
	badges.mood.gui_input.emit(mood_press(MOUSE_BUTTON_LEFT))
	var menu_open: bool = badges.mood_menu.visible
	badges.mood_menu.hide()
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	answered()
	check(menu_open and sent.is_empty(), "the pill's click opens every mood, and sends nothing: %s" % [sent])
	sent.clear()
	badges.press_mood(-1)
	var prev_step: Array[String] = sent.duplicate()
	answered()
	sent.clear()
	badges.mood_menu.hide()
	badges.mood.gui_input.emit(mood_press(MOUSE_BUTTON_RIGHT))
	var opened: bool = badges.mood_menu.visible
	badges.mood_menu.hide()
	check(opened and sent.is_empty(), "a right click opens the moods' menu and sends nothing: %s" % [sent])
	sent.clear()
	badges.mood_menu.id_pressed.emit(CharModes.MOODS.find("prudent"))
	var prev_click: Array[String] = sent.duplicate()
	answered()
	check(prev_step == ["change mood prudent"] and prev_click == prev_step, "the one before by its step, as a choice in the menu: %s %s" % [prev_step, prev_click])
	say("Char.Vitals", {"mood": "berserk"})
	sent.clear()
	badges.press_mood(1)
	check(sent.is_empty() and not badges.waiting("mood"), "at berserk the next sends nothing: no wrapping round")
	badges.press_mood(-1)
	answered()
	check(sent == ["change mood aggressive"], "and the one before goes back: %s" % [sent])
	say("Char.Vitals", {"mood": "wimpy"})
	sent.clear()
	badges.press_mood(-1)
	check(sent.is_empty() and not badges.waiting("mood"), "at wimpy the one before sends nothing")
	badges.press_mood(1)
	answered()
	check(sent == ["change mood prudent"], "and the next goes on: %s" % [sent])
	# FEAT.413 (the user chose both): MUME's own `change` line, however it went and however short, makes the word wait;
	# one parser reads it (CharModes.change_of()), the same names serve #change.
	check(CharModes.change_of("cha mo agg") == ["mood", "aggressive"] and CharModes.change_of("change spellcasting q") == ["spell-effort", "quick"]
		and CharModes.change_of("change alertness paranoid") == ["alertness", "paranoid"] and CharModes.change_of("chan wi 30") == ["wimpy", "30"],
		"change lines, abbreviated as MUME takes them: %s" % [CharModes.change_of("cha mo agg")])
	check(CharModes.change_of("chat hello there").is_empty() and CharModes.change_of("ch mood wimpy").is_empty() and CharModes.change_of("change mood").is_empty(),
		"no other line is a change")
	check(CharModes.setting_of("cast") == "spellcasting" and CharModes.setting_of("alert") == "alertness" and CharModes.setting_of("m") == "",
		"the client's short names for #change")
	hud.line_sent("cha mo wimpy")
	hud.line_sent("change spellcasting quick")
	check(badges.waiting("mood") and faded(badges.mood) and hud.stats.waiting("spell-effort"), "a typed change makes the mood and the effort wait")
	hud.line_sent("say change mood wimpy")
	answered()
	hud.stats.pending.clear()
	hud.stats.refresh()
	check(InputBindings.normal(keys.command_for(InputBindings.PLAY, InputBindings.parse_chord("Alt+P").event())) == "#peek stat",
		"Alt+P is bound to #peek stat (FEAT.479, FEAT.670)")
	say("Char.Vitals", {"mood": "normal", "opponent": "", "opponent-hits": "", "position": "standing"})

# -- The slots -----------------------------------------------------------------------------------

func the_slots() -> void:
	var plan: Dictionary = fight.slot_plan()
	check(plan.keys() == [1, 2, 3, 4] and plan[1] == [skills, skills.place_named("bash")] and plan[2] == [skills, skills.place_named("kick")]
		and plan[3] == [spells, spells.place_named("magic missile")] and plan[4] == [spells, spells.place_named("chill touch")],
		"the slots: the first two skills, then the first two spells")
	check(skills.slots == {0: 1, 1: 2} and spells.slots == {0: 3, 1: 4},
		"each row knows its own: %s %s" % [skills.slots, spells.slots])
	await settle(2)
	check(face(skills, "bash").hint == keys.hint("#slot 1") and face(skills, "kick").hint == keys.hint("#slot 2") and face(spells, "magic missile").hint == keys.hint("#slot 3")
		and face(spells, "chill touch").hint == keys.hint("#slot 4") and not keys.hint("#slot 1").is_empty(), "each slot's button carries its key in the corner")
	check(face(skills, "rescue").hint.is_empty() and face(skills, "disengage").hint.is_empty() and face(spells, "armour").hint.is_empty(),
		"a button that is no slot carries none")
	check(face(skills, "bash").mouse_filter == Control.MOUSE_FILTER_IGNORE and face(skills, "bash").get_parent() == skills.buttons[skills.place_named("bash")]
		and face(skills, "bash").size == (skills.buttons[skills.place_named("bash")] as Button).size, "drawn over the button, taking no click: %s" % face(skills, "bash").size)
	check(KeyHints.hint_of(skills.buttons[skills.place_named("bash")]).begins_with("bash") and not KeyHints.hint_of(skills.buttons[skills.place_named("bash")]).contains("F10")
		and KeyHints.hint_of(spells.buttons[spells.place_named("chill touch")]).begins_with("cast 'chill touch'") and KeyHints.hint_of(skills.buttons[skills.place_named("rescue")]).begins_with("rescue")
		and (skills.buttons[skills.place_named("bash")] as Button).tooltip_text.is_empty(),
		"the hint says what a click sends and not the key again, which stands in the corner, and no button has a tooltip: %s" % KeyHints.hint_of(skills.buttons[skills.place_named("bash")]))
	# No target.
	var wanted: Array = ["bash", "kick", "cast 'magic missile'", "cast 'chill touch'"]
	var names: Array = [[skills, skills.place_named("bash")], [skills, skills.place_named("kick")], [spells, spells.place_named("magic missile")], [spells, spells.place_named("chill touch")]]
	for number: int in [1, 2, 3, 4]:
		var by_key: Array[String] = await digit(number)
		var row: ActionButtons = names[number - 1][0]
		var by_click: Array[String] = click(row.buttons[names[number - 1][1]])
		check(by_key == [wanted[number - 1]] and by_click == by_key, "slot %d with no target, by key and by click: %s %s" % [number, by_key, by_click])
	# A target.
	director.targets.select(8)
	check(director.targets.target_word() == "2.orc", "the second orc picked is 2.orc")
	wanted = ["bash 2.orc", "kick 2.orc", "cast 'magic missile' 2.orc", "cast 'chill touch' 2.orc"]
	for number: int in [1, 2, 3, 4]:
		var by_key: Array[String] = await digit(number)
		var row: ActionButtons = names[number - 1][0]
		var by_click: Array[String] = click(row.buttons[names[number - 1][1]])
		check(by_key == [wanted[number - 1]] and by_click == by_key, "slot %d at the target, by key and by click: %s %s" % [number, by_key, by_click])
	var other: Array[String] = await key("F12")
	check(other == ["bash 2.orc"], "F12 is the first slot too: %s" % [other])
	click(skills.buttons[skills.place_named("bash")])
	check(face(skills, "bash").lit > 0.0 and skills._lit.has(skills.place_named("bash")), "a slot that was used lights up")
	await create_timer(ActionButtons.PRESS_SECONDS + 0.15).timeout
	await settle(2)
	check(face(skills, "bash").lit == 0.0 and skills._lit.is_empty() and skills.ring.is_empty(), "for a moment, and with no delayed action no ring")
	check((await digit(5)).is_empty() and (await key("Shift+1")).is_empty() and (await key("Ctrl+1")).is_empty(),
		"a digit with no slot, and a slot's digit with a modifier, do nothing")
	accept = false
	check((await digit(1)).is_empty() and not skills._lit.has(skills.place_named("bash")), "a send that refuses lights nothing")
	accept = true

# -- The ring ------------------------------------------------------------------------------------

func the_ring() -> void:
	fight.armed = {}
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	await settle(2)
	check(spells.ring.is_empty() and skills.ring.is_empty() and fight.ring_row == null, "a cast no slot began (typed) puts a ring on no slot")
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "you"})
	var began: Array[String] = await digit(3)
	check(began == ["cast 'magic missile' 2.orc"] and fight.armed.get("place") == spells.place_named("magic missile"), "slot 3 used: it is the one a cast would be: %s" % [began])
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "Gandalf"})
	check(spells.ring.is_empty(), "somebody else's cast is not the slot's")
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	await settle(2)
	check(spells.ring_state(spells.place_named("magic missile")) == "holding" and fight.ring_row == spells and face(spells, "magic missile").state == "holding",
		"the player's cast begins: the ring is on that slot")
	check(spells.ring_state(spells.place_named("chill touch")).is_empty() and face(spells, "chill touch").state.is_empty() and skills.ring.is_empty(), "and on no other")
	var before: float = face(spells, "magic missile").progress
	for i: int in range(4):
		say("MMapper.Combat.Event", {"kind": "cast", "phase": "step", "actor": "you", "text": "|"})
	await settle(2)
	check(int(spells.ring["steps"]) == 4 and spells.ring_progress() >= CastRing.stepped(4) - 0.001
		and face(spells, "magic missile").progress > before, "each turn of MUME's spinner moves it on, on the curve of the ring by the name: %.2f" % spells.ring_progress())
	check(skills.dimmed and spells.dimmed and (skills.buttons[skills.place_named("bash")] as Button).disabled and faded(skills.buttons[skills.place_named("bash")])
		and not faded(spells.buttons[spells.place_named("magic missile")]), "meanwhile the player is busy: the others are dimmed, the slot casting stays lit")
	check((await digit(1)).is_empty() and (await digit(3)).is_empty() and click(skills.buttons[skills.place_named("kick")]).is_empty(),
		"and no slot sends anything, by key or by click")
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "you"})
	await settle(1)
	check(spells.ring_state(spells.place_named("magic missile")) == "done" and fight.ring_row == null and not skills.dimmed,
		"done: the ring flashes, and the slots are free again")
	await create_timer(CastRing.FLASH_SECONDS + 0.2).timeout
	await settle(2)
	check(spells.ring.is_empty() and face(spells, "magic missile").state.is_empty(), "and is gone")
	# Broken.
	await digit(4)
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	await settle(2)
	check(spells.ring_state(spells.place_named("chill touch")) == "holding" and fight.armed.is_empty(), "the next cast, from slot 4: the ring is on it")
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "broken", "actor": "you"})
	await settle(1)
	check(spells.ring_state(spells.place_named("chill touch")) == "broken" and face(spells, "chill touch").state == "broken" and not spells.dimmed,
		"broken: the ring breaks, red")
	await create_timer(CastRing.SHATTER_SECONDS + 0.2).timeout
	await settle(2)
	check(spells.ring.is_empty() and face(spells, "chill touch").state.is_empty(), "and is gone")
	# Refused, a skill's slot, an old press, the timeout.
	await digit(3)
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "refused", "detail": "resting"})
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	check(fight.armed.is_empty() and spells.ring.is_empty(), "a cast refused disarms the slot")
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "you"})
	await digit(1)
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	await settle(1)
	check(skills.ring_state(skills.place_named("bash")) == "holding" and fight.ring_row == skills, "a skill's slot carries the ring of its delayed action as well")
	skills.ring["quiet"] = CastRing.CAST_TIMEOUT + 1.0
	await settle(2)
	check(skills.ring_state(skills.place_named("bash")) == "fading" and fight.ring_row == null, "a ring nobody ends fades after the cast's timeout")
	await create_timer(CastRing.FADE_SECONDS + 0.2).timeout
	await digit(1)
	fight.armed["at"] = float(fight.armed["at"]) - FightKeys.ARM_SECONDS - 1.0
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	check(skills.ring.is_empty(), "a cast long after the slot was used is not taken as its")
	say("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "you"})
	await settle(2)

# -- While the player cannot act -----------------------------------------------------------------

func cannot_act() -> void:
	# What the character can do is the action model's to say since TODO 8.13 step 2 (docs/current/session-and-protocol.md, "Action rules"): it is
	# bound here as the session binds it, and given its facts from the same stores after each package. The checks
	# below moved with it, each for the reason it states: a blocked slot is dimmed and still takes the press (the
	# second press within a second sends anyway), a rule nobody verified only warns, and a state in which MUME holds
	# the command (bashed, a delayed command) dims the slot but sends: MUME runs it when the state ends.
	var model := ActionModel.new()
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	var tell: Callable = func() -> void: model.update(ActionFacts.gather(vitals, modes, chars, group, null))
	var all: Array = skills.get_children() + spells.get_children()
	tell.call()
	await settle(2)
	check(not skills.dimmed and not (skills.buttons[skills.place_named("bash")] as Button).disabled
		and not faded(skills.buttons[skills.place_named("bash")]), "standing: the slots are lit")
	# Was "every button is dimmed and takes no click, nothing sent": these three rules have no source (helpless.*
	# in data/ui/action_rules.json, unverified), so the buttons are dimmed lighter and a press is sent with a warning.
	for word: String in ["incapacitated", "stunned", "dying"]:
		say("Char.Vitals", {"position": word})
		tell.call()
		await settle(2)
		check(skills.dimmed and spells.dimmed and all.all(func(b: Button) -> bool:
			return not b.disabled and is_equal_approx(b.modulate.a, ActionNotice.USELESS_ALPHA)),
			"%s: every button is dimmed, the lighter way (the rule is not verified), and takes the click" % word)
		check((await digit(1)) == ["bash 2.orc"] and str(model.last_notice.get("line", "")).ends_with(ActionModel.UNVERIFIED_WORDS)
			and bool(model.last_notice.get("sent", false)), "and a press is sent, with a warning: %s" % [model.last_notice.get("line", "")])
	# Sleeping is verified for a cast ("In your dreams, or what?"): nothing is sent, by key or by click.
	say("Char.Vitals", {"position": "sleeping"})
	tell.call()
	await settle(2)
	check(spells.dimmed and spells.get_children().all(func(b: Button) -> bool: return not b.disabled and faded(b)),
		"sleeping: the spells are dimmed, and take the click")
	var went: Array[String] = []
	fight.armed = {}
	went.append_array(await digit(3))
	went.append_array(await digit(4))
	went.append_array(click(spells.buttons[spells.place_named("armour")]))
	check(went.is_empty() and fight.armed.is_empty() and str(model.last_notice.get("line", "")).begins_with("In your dreams, or what?"),
		"and no spell's slot sends anything, by key or by click; the reason is MUME's own: %s (%s)" % [went, model.last_notice.get("line", "")])
	check(click(spells.buttons[spells.place_named("armour")]) == ["cast 'armour'"], "the same button again within a second sends anyway")
	fight.armed = {}
	await create_timer(ActionModel.new().override_seconds + 0.1).timeout
	# Was "resting and sitting: the player can act". The rules block a cast in both, in MUME's words
	# (cast.resting, cast.sitting, verified in the logs); the slots follow the rules now.
	# (A button apiece: the same one pressed again within a second would be the override.)
	for pair: Array in [["resting", "cure light"], ["sitting", "chill touch"]]:
		var word: String = pair[0]
		say("Char.Vitals", {"position": word})
		tell.call()
		await settle(2)
		check(faded(spells.buttons[spells.place_named(pair[1])]) and click(spells.buttons[spells.place_named(pair[1])]).is_empty(), "%s: a cast is blocked (%s)" % [word, model.last_notice.get("line", "")])
	for word: String in ["fighting", "standing"]:
		say("Char.Vitals", {"position": word})
		tell.call()
		await settle(2)
		check(not skills.dimmed and not spells.dimmed, "%s: the player can act" % word)
	check(not skills.dimmed and not (spells.buttons[spells.place_named("armour")] as Button).disabled and not faded(spells.buttons[spells.place_named("armour")]), "and the slots are lit again")
	for pair: Array in [["bashed", 1, "bash"], ["waiting", 2, "kick"]]:
		var flag: String = pair[0]
		say("Char.Vitals", {flag: true})
		tell.call()
		await settle(2)
		# Was "dimmed, nothing sent". MUME holds a command typed in this state and runs it afterwards (docs/current/session-and-protocol.md, "Action rules";
		# the user: "it might make sense to pre-spam it"): dimmed, sent once, and the line says so.
		check(faded(skills.buttons[skills.place_named(pair[2])]) and not (skills.buttons[skills.place_named(pair[2])] as Button).disabled
			and (await digit(pair[1])) == ["%s 2.orc" % pair[2]] and str(model.last_notice.get("line", "")).contains(": MUME runs it")
			and bool(model.last_notice.get("held", false)), "Char.Vitals' %s: dimmed, sent once, MUME keeps it (%s)" % [flag, model.last_notice.get("line", "")])
		fight.armed = {}
		say("Char.Vitals", {flag: false})
		tell.call()
		await settle(2)
		check(not skills.dimmed and (await digit(pair[1])) == ["%s 2.orc" % pair[2]], "and back")
		fight.armed = {}
	# Was "slept: dimmed, nothing sent". No line of MUME's is known for it (helpless.slept, unverified): dimmed, and
	# sent with a warning.
	say("Char.Vitals", {"slept": true})
	tell.call()
	await settle(2)
	check(skills.dimmed and (await digit(1)) == ["bash 2.orc"] and str(model.last_notice.get("rule", "")) == "helpless.slept",
		"Char.Vitals' slept: dimmed, and sent with a warning")
	say("Char.Vitals", {"slept": false})
	tell.call()
	await settle(2)
	check(not skills.dimmed, "and back")
	check((await key("F4")) == ["assist gandalf"], "assist is no slot: it is not held back")
	answered()
	# The rest of the test is about the keys, not the state: the model is taken away again.
	hud.bind_actions(null, SessionGate.playing_when(func() -> bool: return playing))
	fight.armed = {}

# -- Typing --------------------------------------------------------------------------------------

func typing() -> void:
	console.input.text = "say 1"
	check(not console.is_typing() and fight.line_busy(), "the command line holds text, without the caret: a line is being typed")
	var went: Array[String] = []
	for number: int in [1, 2, 3, 4]:
		went.append_array(await digit(number))
	check(went.is_empty() and console.input.text == "say 1", "the number row does nothing then: %s" % [went])
	check((await key("F12")) == ["bash 2.orc"] and (await key("F4")) == ["assist gandalf"], "the function keys still play")
	answered()
	console.input.text = ""
	console.focus_input()
	await settle(2)
	check(console.is_typing() and fight.line_busy(), "the caret in the empty command line: typing")
	went = []
	for number: int in [1, 2, 3, 4]:
		went.append_array(await digit(number))
	check(went.is_empty(), "digits typed there are digits, and send nothing: %s" % [went])
	check((await key("F12")) == ["bash 2.orc"] and (await key("F9")).is_empty(), "F12 plays while typing")
	var chord: Callable = func(text: String) -> InputEventKey: return InputBindings.parse_chord(text).event()
	check(not Keys.may_press(hud, chord.call("1")) and Keys.may_press(hud, chord.call("F12")),
		"a key that would type a character waits while a line is typed, a function key does not")
	check(FightKeys.types_a_character(chord.call("1")) and FightKeys.types_a_character(chord.call("Shift+1"))
		and FightKeys.types_a_character(chord.call("Space")) and not FightKeys.types_a_character(chord.call("F12"))
		and not FightKeys.types_a_character(chord.call("Ctrl+1")) and not FightKeys.types_a_character(chord.call("Alt+1")),
		"which keys would type a character")
	console.input.text = ""
	console.input.release_focus()
	await settle(2)
	check(not fight.line_busy() and (await digit(2)) == ["kick 2.orc"], "the line left, empty: the number row plays again")

# -- Rebinding -----------------------------------------------------------------------------------

func rebinding() -> void:
	say("Char.Vitals", {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "buffer": "Gandalf", "buffer-hits": "wounded"})
	director.targets.select(-1)
	await settle(3)
	check(bar.flee.text == "Flee" and bar.buffer.text == "→ Gandalf wounded"
		and KeyHints.hint_of(bar.flee) == "Space" and KeyHints.hint_of(bar.buffer) == "F9 · rescue",
		"the band is its words, the default keys are its hints: %s / %s" % [bar.flee.text, bar.buffer.text])
	check(bar.flee.tooltip_text.is_empty(), "no tooltip on Flee")
	check(hud.fight_row.get_global_rect().end.x <= hud.status_corner.left()
		and hud.fight_row.get_global_rect().position.x >= hud.left_row.get_global_rect().end.x,
		"and the row still stands between the corners: %s" % hud.fight_row.get_global_rect())
	var own := InputProfile.new()
	for gone: String in ["F1", "F4", "F9", "Space", "1", "F12", "3"]:
		own.bindings["play|" + gone] = ""
	own.bindings["play|F5"] = "kill $target"
	own.bindings["play|F6"] = "#assist"
	own.bindings["play|F7"] = "#rescue"
	own.bindings["play|5"] = "#slot 1"
	own.bindings["play|F8"] = "#slot 1"
	check(keys.lay([fixture_layer("input/fight_keys.txt"), own]).is_empty(), "other keys are taken by the bindings")
	await settle(3)
	check(bar.buffer.text == "→ Gandalf wounded" and KeyHints.hint_of(bar.buffer) == "F7 · rescue",
		"and the hint follows: %s" % KeyHints.hint_of(bar.buffer))
	check(bar.flee.text == "Flee" and not KeyHints.hint_of(bar.flee).begins_with("Space"),
		"Space unbound: no word of Space held on Flee: %s" % KeyHints.hint_of(bar.flee))
	check(face(skills, "bash").hint == keys.hint("#slot 1") and face(spells, "magic missile").hint.is_empty() and face(skills, "kick").hint == "2"
		and KeyHints.hint_of(skills.buttons[skills.place_named("bash")]).begins_with("bash") and KeyHints.hint_of(spells.buttons[spells.place_named("magic missile")]).begins_with("cast 'magic missile'"),
		"the slots' corners follow, and no hint says the key again: %s" % KeyHints.hint_of(skills.buttons[skills.place_named("bash")]))
	check((await key("F4")).is_empty() and (await key("F9")).is_empty() and (await digit(1)).is_empty() and (await digit(3)).is_empty()
		and (await key("F12")).is_empty(), "the old keys do nothing")
	var assisted: Array[String] = await key("F6")
	var rescued: Array[String] = await key("F7")
	answered()
	check(assisted == ["assist gandalf"] and rescued == ["rescue gandalf"] and (await digit(5)) == ["bash"]
		and (await key("F8")) == ["bash"], "the new ones do the same: %s %s" % [assisted, rescued])
	for gone: String in ["F5", "F6", "F7"]:
		own.bindings["play|" + gone] = ""
	keys.lay([fixture_layer("input/fight_keys.txt"), own])
	await settle(3)
	check(bar.flee.text == "Flee" and assist_words(bar) == "Assist Gandalf" and bar.buffer.text == "→ Gandalf wounded"
		and KeyHints.hint_of(bar.buffer).is_empty(),
		"every key of the band can be unbound, and then the buttons are only their words, with no hints: %s / %s" % [bar.flee.text, bar.buffer.text])
	check(click(bar.flee) == ["flee"] and act(bar.press_assist) == ["assist gandalf"], "the clicks still work")
	answered()
	keys.lay([fixture_layer("input/fight_keys.txt")])
	await settle(3)
	check(KeyHints.hint_of(bar.flee) == "Space" and face(skills, "bash").hint == keys.hint("#slot 1")
		and face(spells, "magic missile").hint == keys.hint("#slot 3"), "back at the defaults, the band and the slots are as before")
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "buffer": "", "buffer-hits": "", "position": "standing"})
	await settle(3)
	# A fight line standing alone, with no key table, carries no keys.
	var alone := TargetBar.new()
	root.add_child(alone)
	alone.bind(director.targets, record, SessionGate.playing_when(func() -> bool: return playing), group)
	alone.refresh()
	check(alone.bindings == null and alone.flee.text == "Flee", "a fight line with no bindings says no keys: %s" % alone.flee.text)
	alone.queue_free()

# -- Other lists ---------------------------------------------------------------------------------

func other_lists() -> void:
	director.targets.select(-1)
	spells.load_entries([{"name": "armour", "slot": 1}, {"name": "sleep", "target": true}, {"name": "bless", "slot": 9},
		{"name": "shield", "slot": 1}])
	await settle(3)
	var plan: Dictionary = fight.slot_plan()
	check(plan[1] == [spells, spells.place_named("armour")] and plan[2] == [skills, skills.place_named("bash")] and plan[3] == [skills, skills.place_named("kick")] and plan[4] == [spells, spells.place_named("sleep")],
		"a list that says a slot has it; the others fill the rest, and a slot that cannot be is none")
	check(spells.slots == {0: 1, 1: 4} and skills.slots == {0: 2, 1: 3} and face(spells, "armour").hint == "1"
		and face(skills, "bash").hint == "2" and face(spells, "bless").hint.is_empty() and face(spells, "shield").hint.is_empty(),
		"the rows are told again when a list changes: %s %s" % [skills.slots, spells.slots])
	check((await digit(1)) == ["cast 'armour'"] and (await digit(2)) == ["bash"] and (await digit(4)) == ["cast 'sleep'"],
		"and the keys send the new slots' commands")
	spells.load_entries([])
	await settle(3)
	check(fight.slot_plan().keys() == [1, 2, 3, 4] and skills.slots == {0: 1, 1: 2, 2: 3, 3: 4},
		"with no spells the skills take all four: %s" % [skills.slots])
	skills.load_entries([])
	await settle(3)
	check(fight.slot_plan().is_empty() and (await digit(1)).is_empty(), "with nothing in the lists a slot's key sends nothing")
