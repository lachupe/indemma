# tier: fast
extends "res://tests/test_support.gd"

# The slots beside the fight line show the character's own skills and spells (ActionButtons bound to KnownSkills,
# data/ui/skills.json), and the `prac` table is kept fresh (KnownSkills). Synthetic: a HUD alone under the root with
# its real key table, the session's stores fed by hand as MMapper would feed them, a profile store that writes
# nothing, a sender that records, and KnownSkills on a clock the test moves (no real waiting). KnownSkills sends
# through QuietRead, here with a recorder for the quiet command (the quiet
# command's side is tests/quiet_read_smoke.gd).
#   - before a table: no buttons, no "+", the rows hidden;
#   - a warrior's table: the default slots by the preference order, passive skills never, a row the data does not
#     know selectable but no default; what a click sends (the skill's word, the target's word where it takes one, a
#     rescue bare while the one picked is no friend); the hint with MUME's word, and no tooltip;
#   - the slots' menu: a right click lists the known usable ones in no place, with MUME's word, and "Empty this
#     slot"; the "+" adds; the choice is in the profile at once, survives a new table and a reload, and a chosen
#     name a whole table lacks stands dim and still sends; another character has its own;
#   - a mage's table: two attack spells, a heal, a protection; `cast '<name>'`, the mana in the hint; a cure with an
#     orc picked is cast bare, with a member of the group picked at him;
#   - keeping the table fresh: one quiet `prac` a session, with the character's first room after it came into the
#     game (not on the session state alone, not again with later rooms, not at all where a replayed table is
#     there, owed until this client drives); a practice makes the skill known at once and sends nothing, nor does a
#     teacher's table or a level gained, nor nine hours of play; a table that comes unasked (the player's own
#     `prac`) is taken; "Refresh skills" at the end of every slots' menu sends one, is dim while one is unanswered,
#     and never makes two outstanding.
#
#   ./run.sh --headless --script tests/skill_slots_smoke.gd

var failed: bool = false
var hud: Hud
var console: ConsolePanel
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var known: KnownSkills
var skills: ActionButtons
var spells: ActionButtons
var store: ProfileStore
var profile: Dictionary
var sent: Array[String] = []
## What KnownSkills sent, and whether its sender lets a request through.
var quiet: Array[String] = []
var accept: bool = true
var quiet_id: String = ""
var playing: bool = false
## KnownSkills' clock, seconds.
var t: float = 1000.0

const WARRIOR: Array = [
	{"name": "Climb", "knowledge": "Fair", "class": "None"}, {"name": "Ride", "knowledge": "Good", "class": "None"},
	{"name": "Swim", "knowledge": "Good", "class": "None"}, {"name": "Track", "knowledge": "Superb", "class": "None"},
	{"name": "Leadership", "knowledge": "Poor", "class": "None"}, {"name": "Dodge", "knowledge": "Bad", "class": "Thief"},
	{"name": "Frobnicate", "knowledge": "Average", "class": "Warrior"},
	{"name": "Rescue", "knowledge": "Average", "class": "Warrior"}, {"name": "Bash", "knowledge": "Fair", "class": "Warrior"},
	{"name": "Endurance", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"},
	{"name": "Parry", "knowledge": "Fair", "class": "Warrior"}, {"name": "Slashing weapons", "knowledge": "Good", "class": "Warrior"},
	{"name": "Zap of doom", "knowledge": "Poor", "class": "Magic User", "mana": 9, "casting": "Short"},
]
const MAGE: Array = [
	{"name": "Climb", "knowledge": "Fair", "class": "None"},
	{"name": "Magic missile", "knowledge": "Superb", "class": "Magic User", "mana": 3, "casting": "Very short"},
	{"name": "Armour", "knowledge": "Good", "class": "Magic User", "mana": 30, "casting": "Very short"},
	{"name": "Burning hands", "knowledge": "Very good", "class": "Magic User", "mana": 7, "casting": "Very short"},
	{"name": "Lightning bolt", "knowledge": "Good", "class": "Magic User", "mana": 11, "casting": "Very short"},
	{"name": "Shield", "knowledge": "Good", "class": "Magic User", "mana": 31, "casting": "Very short"},
	{"name": "Breath of briskness", "knowledge": "Good", "class": "Cleric", "mana": 25, "casting": "Short"},
	{"name": "Cure light", "knowledge": "Average", "class": "Cleric", "mana": 10, "casting": "Very short"},
	{"name": "Zap of doom", "knowledge": "Poor", "class": "Magic User", "mana": 9, "casting": "Short"},
]

func record(text: String) -> bool:
	sent.append(text)
	return true

## KnownSkills' way out: the quiet command MMapper would be sent; its id is kept so that a table can end it.
func record_quiet(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_INPUT_QUIET:
		quiet.append(str((payload as Dictionary).get("text", "")))
		quiet_id = str((payload as Dictionary).get("id", ""))

## One package to everything that reads it, as the link would hand it out.
func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed, known]:
		reader.call("receive", package, payload)

func table(rows: Array, whole: bool = true) -> void:
	say(Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 4, "rows": rows, "paged": not whole, "complete": whole})
	# MMapper's reply to the quiet `prac` that asked for it ends the read.
	if not quiet_id.is_empty():
		var id: String = quiet_id
		quiet_id = ""
		known.reader.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": id, "text": "prac", "status": "done", "reason": "", "lines": [], "paged": false, "complete": true})

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	return sent.duplicate()

func right_click(row: ActionButtons, entry_name: String) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	(row.buttons[row.place_named(entry_name)] as Button).gui_input.emit(press)

func words(row: ActionButtons) -> Array:
	return row.entries.map(func(entry: Dictionary) -> String: return str((row.buttons[row.place_named(str(entry["name"]))] as Button).text))

func hint(row: ActionButtons, entry_name: String) -> String:
	return KeyHints.hint_of(row.buttons[row.place_named(entry_name)])

## Whether "Refresh skills" is the last line of a row's menu as it is open now, and whether it is dim.
func refresh_line(row: ActionButtons) -> Array:
	var at: int = row.menu.get_item_index(ActionButtons.REFRESH_ID)
	return [at == row.menu.item_count - 1 and row.menu.get_item_text(at) == "Refresh skills", row.menu.is_item_disabled(at)]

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
	known = KnownSkills.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director, known]:
		hud.add_child(node)
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	director.group = group
	known.clock = func() -> float: return t
	# The helper every quiet read goes through: the quiet command, to the recorder.
	var reader := QuietRead.new()
	settle_reads_at_once(reader)
	hud.add_child(reader)
	reader.playing = true
	reader.quiet = 1
	reader.may_send = func() -> bool: return accept
	reader.send_package = record_quiet
	known.reader = reader
	skills = hud.skill_buttons
	spells = hud.spell_buttons
	# The rows as pills, PLACES each, with the "+": the slots' menu, the defaults and the words are the same in the HUD's
	# cells (HUD v1; tests/hud_action_block_smoke.gd has the cells).
	skills.use_pills()
	spells.use_pills()
	store = ProfileStore.new(test_path("skill-slots-smoke"), false)
	profile = store.create({"name": "Tester"})

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	hud.bind_profiles(store)
	store.open_profile(profile)
	skills.bind_skills(known)
	spells.bind_skills(known)
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50})
	playing = true
	await settle(3)
	await before_a_table()
	await a_warrior()
	await the_menu()
	await the_choice_kept()
	await a_mage()
	await the_table_kept_fresh()
	if not failed:
		print("PASS: the slots are the character's own: defaults from the prac table, the menu, the choice kept; the table is asked for again once with the first room and when the player says so, and at no other time")
	end_test(1 if failed else 0)

func before_a_table() -> void:
	check(profile.has("slug") and skills.store == store and spells.profile == profile, "the rows have the profile the group's frames were given")
	check(skills.entries.is_empty() and spells.entries.is_empty() and skills.buttons.is_empty() and spells.buttons.is_empty(),
		"before any table, with no choice saved: no buttons, not the placeholder's")
	check(not skills.visible and not spells.visible and not skills.add.visible and not spells.add.visible,
		"the rows are hidden, and there is no \"+\": nothing is known to put in a place")
	check(hud.fight_keys().slot_entry(1).is_empty(), "and no slot holds anything")

func a_warrior() -> void:
	table(WARRIOR)
	await settle(3)
	check(skills.cell_names() == ["bash", "kick", "rescue"] and words(skills) == ["Bash", "Kick", "Rescue"],
		"a warrior's table: the fight's verbs he knows, by the preference order, not the table's: %s" % [skills.cell_names()])
	check(not skills.cell_names().has("parry") and not skills.cell_names().has("dodge") and not skills.cell_names().has("endurance") and not skills.cell_names().has("slashing weapons"),
		"passive skills are never a button")
	check(not skills.cell_names().has("frobnicate") and not skills.cell_names().has("track"),
		"a row the data does not know is no default, nor is a skill that is not the fight's")
	check(Array(skills.offered()) == ["track", "frobnicate"],
		"both can be chosen, in the table's order; the passive ones cannot: %s" % [skills.offered()])
	check(skills.visible and skills.add.visible and skills.get_child(0) == skills.add and skills.add.text == "+",
		"a place is free and there is something for it: a \"+\" at the group's outer end")
	check(spells.entries.is_empty() and Array(spells.offered()) == ["zap of doom"] and spells.add.visible and spells.visible,
		"a row with mana that the data does not know is a spell: no default, but offered behind the spells' \"+\": %s" % [spells.offered()])
	check(skills.slots == {0: 1, 1: 2, 2: 3}, "the keys' slots follow: %s" % [skills.slots])
	# What a click sends.
	check(click(skills.buttons[skills.place_named("bash")]) == ["bash"] and click(skills.buttons[skills.place_named("rescue")]) == ["rescue"], "nobody picked: the bare word: %s" % [sent])
	chars.apply_set([{"id": 7, "name": "a big orc", "type": "npc"}, {"id": 9, "name": "Gandalf", "type": "ally"}])
	group.apply_set([{"id": 1, "name": "Tester", "type": "you"}, {"id": 2, "name": "Gandalf", "type": "pc"}])
	director.targets.select(7)
	check(click(skills.buttons[skills.place_named("bash")]) == ["bash orc"] and click(skills.buttons[skills.place_named("kick")]) == ["kick orc"], "an orc picked: at it: %s" % [sent])
	check(click(skills.buttons[skills.place_named("rescue")]) == ["rescue"], "a rescue does not name an orc: bare: %s" % [sent])
	skills.refresh()
	check(hint(skills, "bash") == "F1 · bash orc · Fair" and hint(skills, "rescue") == "F3 · rescue · Average",
		"the hint outside a cell: the slot's shipped key once, what a click sends now, MUME's word; nothing else: %s | %s" % [hint(skills, "bash"), hint(skills, "rescue")])
	director.targets.select(9)
	check(click(skills.buttons[skills.place_named("rescue")]) == ["rescue gandalf"], "a member of the group picked: rescue names him: %s" % [sent])
	director.targets.select(-1)
	skills.refresh()
	check(hint(skills, "kick") == "F2 · kick · Good", "and with nobody picked the hint says the bare word: %s" % hint(skills, "kick"))
	var bound := InputProfile.new()
	bound.bindings["play|9"] = FightKeys.slot_command(2)
	check(hud.bindings.lay([bound]).is_empty(), "the player binds a key of their own to slot 2")
	skills.refresh()
	check(hint(skills, "kick") == "9 · kick · Good", "and the hint begins with it, not with the shipped F2: %s" % hint(skills, "kick"))
	# A use that improved the skill since the table (MMapper.Char.Improved): its word says it may have moved.
	say(Protocol.MMAPPER_CHAR_IMPROVED, {"skill": "kick", "text": "Yes! You're beginning to get the idea."})
	await settle(2)
	check(hint(skills, "kick") == "9 · kick · Good, improved since", "an improved skill's word says so: %s" % hint(skills, "kick"))
	known.improved = {}
	known.changed.emit()
	await settle(2)
	check(skills.buttons.values().all(func(b: Button) -> bool: return b.tooltip_text.is_empty()) and skills.add.tooltip_text.is_empty(),
		"no tooltip on any of them")
	check(KeyHints.hint_of(skills.add) == "add a skill · right click a slot: change", "the \"+\" says what it is, and what a right click does, in its hint: %s" % KeyHints.hint_of(skills.add))

func the_menu() -> void:
	right_click(skills, "kick")
	check(skills.menu.visible and skills.menu_place == 1, "a right click on a slot opens its menu")
	check(Array(skills.menu_words()) == ["Track · Superb", "Frobnicate · Average", "Empty this slot", "Refresh skills"],
		"the known usable skills in no place, with MUME's word, then Empty this slot, and Refresh skills at the end: %s" % [skills.menu_words()])
	check(click(skills.buttons[skills.place_named("kick")]) == ["kick"], "the left click is what it was")
	skills.menu.id_pressed.emit(1)
	skills.menu.hide()
	await settle(2)
	check(skills.cell_names() == ["bash", "frobnicate", "rescue"] and words(skills) == ["Bash", "Frobnic", "Rescue"],
		"the place holds the one taken, its word made from its name: %s %s" % [skills.cell_names(), words(skills)])
	check(click(skills.buttons[skills.place_named("frobnicate")]) == ["frobnicate"], "and it sends its name")
	var kept: Variant = profile.get(ActionButtons.SLOTS_FIELD)
	check(kept is Dictionary and (kept as Dictionary).get("Tester") is Dictionary and (kept["Tester"] as Dictionary).get("skills") == ["bash", "frobnicate", "rescue"]
		and (kept["Tester"] as Dictionary).get("spells") == [], "the choice is in the profile, by character (the spells' row filled once, with none): %s" % [kept])
	var again: Dictionary = store.load_profile(str(profile["slug"]))
	check(again.get(ActionButtons.SLOTS_FIELD) == kept, "and written at once: %s" % [again.get(ActionButtons.SLOTS_FIELD)])
	# Empty this slot, and the "+".
	skills.open_menu(0)
	check(Array(skills.menu_words()) == ["Track · Superb", "Kick · Good", "Empty this slot", "Refresh skills"], "kick is offered again: %s" % [skills.menu_words()])
	skills.menu.id_pressed.emit(ActionButtons.EMPTY_ID)
	skills.menu.hide()
	await settle(2)
	check(skills.cell_names() == ["frobnicate", "rescue"] and skills.add.visible, "Empty this slot takes it out: %s" % [skills.cell_names()])
	skills.add.pressed.emit()
	check(skills.menu.visible and Array(skills.menu_words()) == ["Track · Superb", "Bash · Fair", "Kick · Good", "Refresh skills"],
		"the \"+\" opens the same menu, with nothing to empty: %s" % [skills.menu_words()])
	skills.menu.id_pressed.emit(1)
	skills.menu.hide()
	await settle(2)
	check(skills.cell_names() == ["frobnicate", "rescue", "bash"], "and adds at the end: %s" % [skills.cell_names()])
	spells.add.pressed.emit()
	check(Array(spells.menu_words()) == ["Zap of doom · Poor", "Refresh skills"], "the spells' menu: %s" % [spells.menu_words()])
	spells.menu.id_pressed.emit(0)
	spells.menu.hide()
	await settle(2)
	check(spells.cell_names() == ["zap of doom"] and words(spells) == ["Zap"] and click(spells.buttons[spells.place_named("zap of doom")]) == ["cast 'zap of doom'"]
		and not spells.add.visible, "a spell the data does not know, chosen: cast by its name; nothing is left to add: %s" % [sent])
	spells.refresh()
	check(hint(spells, "zap of doom").contains("cast 'zap of doom' · Poor · 9 mana"), "its hint has the table's word and mana: %s" % hint(spells, "zap of doom"))

func the_choice_kept() -> void:
	# A new table, whole, that has neither frobnicate nor rescue.
	table(MAGE)
	await settle(3)
	check(skills.cell_names() == ["frobnicate", "rescue", "bash"], "the saved choice wins over a new table: %s" % [skills.cell_names()])
	check(is_equal_approx((skills.buttons[skills.place_named("frobnicate")] as Button).modulate.a, ActionButtons.MISSING_ALPHA)
		and is_equal_approx((skills.buttons[skills.place_named("bash")] as Button).modulate.a, ActionButtons.MISSING_ALPHA) and not (skills.buttons[skills.place_named("bash")] as Button).disabled,
		"what a whole table does not have stands dim: %s" % (skills.buttons[skills.place_named("frobnicate")] as Button).modulate.a)
	check(click(skills.buttons[skills.place_named("bash")]) == ["bash"], "and still takes the press: MUME answers")
	check(hint(skills, "bash").ends_with("bash"), "its hint invents no knowledge: %s" % hint(skills, "bash"))
	check(not skills.add.visible, "the mage knows no skill to add: no \"+\"")
	table(MAGE, false)
	await settle(3)
	check((skills.buttons[skills.place_named("bash")] as Button).modulate.a == 1.0, "a table the pager cut says nothing of what it lacks: not dim")
	table(WARRIOR)
	await settle(3)
	check((skills.buttons[skills.place_named("bash")] as Button).modulate.a == 1.0 and hint(skills, "bash").ends_with("bash · Fair"), "known again: lit, with its word")
	# A reload of the profile.
	var again: Dictionary = store.load_profile(str(profile["slug"]))
	store.open_profile(again)
	await settle(2)
	check(skills.cell_names() == ["frobnicate", "rescue", "bash"] and spells.cell_names() == ["zap of doom"],
		"the choice survives a reload of the profile: %s %s" % [skills.cell_names(), spells.cell_names()])
	profile = again
	# Another character of the same profile has its own.
	say("Char.StatusVars", {"name": "Other", "level": 10})
	await settle(3)
	check(skills.cell_names() == ["bash", "kick", "rescue"] and spells.entries.is_empty(), "another character has no choice yet: the defaults: %s" % [skills.cell_names()])
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	await settle(3)
	check(skills.cell_names() == ["frobnicate", "rescue", "bash"], "and the first one's is still his")

func a_mage() -> void:
	say("Char.StatusVars", {"name": "Mage", "level": 10})
	table(MAGE)
	await settle(3)
	check(spells.cell_names() == ["lightning bolt", "burning hands", "cure light", "shield"] and words(spells) == ["Bolt", "Burn", "CLight", "Shield"],
		"a mage's table: the two strongest attack spells, a heal, a protection: %s %s" % [spells.cell_names(), words(spells)])
	check(not spells.add.visible and Array(spells.offered()) == ["magic missile", "armour", "breath of briskness", "zap of doom"],
		"the group is full: no \"+\"; the rest is in the menu: %s" % [spells.offered()])
	check(skills.entries.is_empty() and not skills.add.visible and not skills.visible, "he knows no skill to use: the skills' row is gone")
	check(spells.slots == {0: 1, 1: 2, 2: 3, 3: 4}, "with no skills the spells take all four keys: %s" % [spells.slots])
	check(click(spells.buttons[spells.place_named("lightning bolt")]) == ["cast 'lightning bolt'"] and click(spells.buttons[spells.place_named("shield")]) == ["cast 'shield'"], "bare with nobody picked: %s" % [sent])
	director.targets.select(7)
	check(click(spells.buttons[spells.place_named("lightning bolt")]) == ["cast 'lightning bolt' orc"], "an attack spell at the orc picked: %s" % [sent])
	check(click(spells.buttons[spells.place_named("cure light")]) == ["cast 'cure light'"] and click(spells.buttons[spells.place_named("shield")]) == ["cast 'shield'"],
		"a cure with an orc picked is cast on oneself, and a shield names nobody: %s" % [sent])
	spells.refresh()
	check(hint(spells, "lightning bolt") == "F1 · cast 'lightning bolt' orc · Good · 11 mana",
		"the hint: the slot's key, what a click sends, MUME's word, the table's mana: %s" % hint(spells, "lightning bolt"))
	check(hint(spells, "shield") == "F4 · cast 'shield' · Good · 31 mana · right click: change",
		"the group is full and has no \"+\": its outermost button says what a right click does: %s" % hint(spells, "shield"))
	director.targets.select(9)
	check(click(spells.buttons[spells.place_named("cure light")]) == ["cast 'cure light' gandalf"], "with a member of the group picked the cure is his: %s" % [sent])
	director.targets.select(-1)
	right_click(spells, "shield")
	check(Array(spells.menu_words()) == ["Magic missile · Superb", "Armour · Good", "Breath of briskness · Good", "Zap of doom · Poor", "Empty this slot", "Refresh skills"],
		"the menu names the spells as prac writes them: %s" % [spells.menu_words()])
	spells.menu.hide()
	var mage_kept: Variant = (profile.get(ActionButtons.SLOTS_FIELD) as Dictionary).get("Mage")
	check(mage_kept is Dictionary and (mage_kept as Dictionary).get("spells") == spells.entries.map(func(entry: Dictionary) -> String: return str(entry["name"])),
		"the defaults are kept once, at the first table (FEAT.60: filled once): %s" % [mage_kept])

func the_table_kept_fresh() -> void:
	# Coming into the game: one request, with the first room.
	known.forget()
	quiet.clear()
	known.on_session_state({"game": "playing", "upstream": "connected"})
	check(quiet.is_empty() and known.due, "in the game, no room yet: nothing is sent")
	known.receive(Protocol.ROOM_INFO, {"id": 100, "name": "A street"})
	check(quiet == ["prac"] and known.outstanding() and not known.due, "the first room: one quiet prac")
	known.receive(Protocol.ROOM_INFO, {"id": 101, "name": "A lane"})
	t += 20.0
	known.receive(Protocol.ROOM_INFO, {"id": 102, "name": "A yard"})
	known.on_session_state({"game": "playing", "upstream": "connected"})
	check(quiet.size() == 1, "and no second one with the rooms after it, answered or not: %s" % [quiet])
	table(WARRIOR)
	check(not known.outstanding() and known.sessions_left == 4, "the table answers it, with the sessions left: %d" % known.sessions_left)
	# Not driving when the first room comes: owed until it goes.
	known.on_session_state({"game": "menu", "upstream": "connected"})
	known.forget()
	quiet.clear()
	accept = false
	known.on_session_state({"game": "playing", "upstream": "connected"})
	known.receive(Protocol.ROOM_INFO, {"id": 100})
	check(quiet.is_empty() and known.due, "while this client does not drive nothing goes, and it stays owed")
	accept = true
	known.receive(Protocol.ROOM_INFO, {"id": 101})
	check(quiet == ["prac"] and not known.due, "and goes with the next room")
	table(WARRIOR)
	# The room may come before the state says the character plays.
	known.on_session_state({"game": "menu", "upstream": "connected"})
	known.forget()
	quiet.clear()
	known.receive(Protocol.ROOM_INFO, {"id": 100})
	check(quiet.is_empty(), "a room alone, out of the game, sends nothing")
	known.on_session_state({"game": "playing", "upstream": "connected"})
	check(quiet == ["prac"], "the room first, then the state: one")
	table(WARRIOR)
	# A table MMapper replayed is there already: no request.
	known.on_session_state({"game": "menu", "upstream": "connected"})
	known.forget()
	quiet.clear()
	table(WARRIOR)
	known.on_session_state({"game": "playing", "upstream": "connected"})
	known.receive(Protocol.ROOM_INFO, {"id": 100})
	known.receive(Protocol.ROOM_INFO, {"id": 101})
	check(quiet.is_empty() and not known.due, "a replayed table makes the request unnecessary: none")

	# Practising, a teacher's table and a level keep what is known up to date and send nothing.
	check(known.knows("charge") == ActionFacts.NO, "(charge is not in the table)")
	say(Protocol.MMAPPER_GUILD_PRACTISED, {"name": "charge", "used": 1, "most": 11, "knowledgePct": 12, "text": "You took 1 out of 11 sessions in this skill. Your knowledge is now 12%."})
	check(known.knows("charge") == ActionFacts.YES and known.knowledge("charge").is_empty(),
		"a practice makes the skill known at once, with no word invented for how well")
	say(Protocol.MMAPPER_GUILD_PRACTISED, {"name": "charge", "used": 2, "most": 11, "knowledgePct": 20})
	say(Protocol.MMAPPER_GUILD_PRACTISED, {"refused": "You have to stand in order to practice anything.", "name": "kick"})
	say(Protocol.MMAPPER_GUILD_TEACHER, {"teacher": "Erestor", "kind": "spells", "sessionsLeft": 11, "complete": true, "paged": false, "rows": [
		{"name": "block door", "used": 0, "most": 11, "knowledgePct": 0}, {"name": "detect magic", "used": 3, "most": 8, "knowledgePct": 79}]})
	check(known.knows("detect magic") == ActionFacts.YES and known.knows("block door") == ActionFacts.NO and known.sessions_left == 11
		and spells.is_kind("detect magic"), "a teacher's table makes known what it shows sessions taken in, and says the sessions left")
	say("Char.StatusVars", {"level": 11})
	say("Char.StatusVars", {"level": 12})
	for hour: int in range(9):
		t += 3600.0
		known.receive(Protocol.ROOM_INFO, {"id": 200 + hour})
		await settle(1)
	check(quiet.is_empty(), "practising, a teacher, two levels gained and nine hours of walking: nothing is sent by itself: %s" % [quiet])
	# The player's own prac, typed away from a guild: the table that comes is what is known.
	table(MAGE)
	check(known.knows("charge") == ActionFacts.NO and known.knows("lightning bolt") == ActionFacts.YES and quiet.is_empty(),
		"a table that comes unasked is taken as it is")

	# Refresh skills: the player's own request.
	await settle(2)
	right_click(spells, "shield")
	check(refresh_line(spells) == [true, false], "Refresh skills is the last line of a slot's menu, and can be taken: %s" % [refresh_line(spells)])
	spells.menu.id_pressed.emit(ActionButtons.REFRESH_ID)
	spells.menu.hide()
	check(quiet == ["prac"] and known.outstanding(), "it sends one quiet prac: %s" % [quiet])
	check(spells.cell_names() == ["lightning bolt", "burning hands", "cure light", "shield"], "and changes no slot")
	right_click(spells, "shield")
	check(refresh_line(spells) == [true, true], "while that one is unanswered the line is dim")
	spells.menu.id_pressed.emit(ActionButtons.REFRESH_ID)
	spells.menu.hide()
	check(quiet.size() == 1, "and a press on it all the same sends no second one: never two outstanding")
	t += 11.0
	# MMapper's own answer to a read it gave up (QuietRead gives up after a minute; the read here after ten seconds).
	known.reader.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": quiet_id, "text": "prac", "status": "failed", "reason": "no answer", "lines": []})
	quiet_id = ""
	right_click(spells, "shield")
	check(refresh_line(spells) == [true, false], "ten seconds without an answer: it can be asked again")
	spells.menu.id_pressed.emit(ActionButtons.REFRESH_ID)
	spells.menu.hide()
	table(WARRIOR)
	await settle(2)
	check(quiet == ["prac", "prac"] and not known.outstanding(), "and the table that comes answers it")
	skills.add.pressed.emit()
	check(refresh_line(skills) == [true, false] and not Array(skills.menu_words()).has("Empty this slot"), "the \"+\" menu has the line too: %s" % [skills.menu_words()])
	skills.menu.hide()
	accept = false
	skills.menu.id_pressed.emit(ActionButtons.REFRESH_ID)
	check(quiet.size() == 2 and not known.outstanding(), "while this client does not drive nothing goes, and nothing waits")
	accept = true
	known.on_session_state({"game": "menu", "upstream": "connected"})
	skills.menu.id_pressed.emit(ActionButtons.REFRESH_ID)
	check(quiet.size() == 2 and quiet.all(func(line: String) -> bool: return line == "prac"),
		"out of the game nothing is asked; and nothing but prac was ever sent")
