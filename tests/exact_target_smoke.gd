# tier: fast
extends "res://tests/test_support.gd"

# Exact targets (TODO 8.13 step 2b, docs/current/session-and-protocol.md, "Friend guard and exact targets"), synthetic: a HUD alone with its real
# key table, the session's stores fed by hand, clocks of the test's own, and a send that records what would have
# gone to MUME. No map, no link, no world scene.
#
#   - what to type for a figure: the keyword nobody else answers to, `N.keyword`, its label; never a bare keyword
#     another figure answers to (two "man"s, the enemy second: `kill 2.man`);
#   - the fight line shows the very words Hit sends;
#   - Tab steps through the figures of the pick's keyword, 1.orc, 2.orc, 3.orc and round, Shift+Tab back; the next
#     kind by its own action; from the only one of its kind Tab goes on to the next kind, the guard like anybody
#     (the user, 2026-10-03: "let tab iterate everyone, for now"); with nothing picked in a fight it takes whoever
#     is fighting the player;
#   - the room changing under the pick: the words follow (`2.orc` becomes `3.orc`), the press just after sends
#     nothing and says so, mashing through the half second sends nothing, the press after it sends the new words;
#   - the target dies: nothing is sent until a new pick, by Hit, a slot or an order; the one fighting the player
#     is the target only while he picked nobody himself; a `look` keeps the pick;
#   - Label it: `label 2.orc a`, once; the label arriving makes the words `kill a`, whoever comes or goes; Target a
#     picks it; a label landing on another figure is said;
#   - the order the Adds predicted is checked by the next Set; nothing is ever sent without a press.
#
#   ./run.sh --headless --script tests/exact_target_smoke.gd

const Answers = preload("res://tests/command_answer_support.gd")
const TESTER: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100}
const VERB: String = TargetState.ATTACK_VERB
const GUARD: int = 11
const MAN: int = 12
const ORC_1: int = 13
const ORC_2: int = 14
const ORC_3: int = 15
const ROOM: Array = [
	{"id": 11, "name": "a man of the Tower guard", "type": "npc"},
	{"id": 12, "name": "a wild man", "type": "npc"},
	{"id": 13, "name": "an orc", "type": "npc"},
	{"id": 14, "name": "an orc", "type": "npc"},
	{"id": 15, "name": "a snaga orc", "type": "npc"},
	{"id": 16, "name": "a warg", "type": "npc"},
]

const Keys = preload("res://tests/hud_keys_support.gd")

var failed: bool = false
var sent: Array[String] = []
var clock_now: float = 1000.0

var hud: Hud
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var model: ActionModel
var friends: FriendRules
var bar: TargetBar

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	Answers.enrol(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	tell()

func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects))
	Answers.answer(bar)
	Answers.answer(hud.orders)
	bar.refresh()
	hud.orders.refresh()

func act(action: Callable) -> Array[String]:
	sent.clear()
	action.call()
	return sent.duplicate()

func hit() -> Array[String]:
	bar.refresh()
	return act(bar.press_hit)

func slot(row: ActionButtons, entry_name: String) -> Array[String]:
	sent.clear()
	for entry: Dictionary in row.entries:
		if str(entry["name"]) == entry_name:
			row.use(entry)
	return sent.duplicate()

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [])
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director]:
		hud.add_child(node)
	var now: Callable = func() -> float: return clock_now
	chars.clock = now
	director.targets.pick_clock = now
	friends = FriendRules.new()
	friends.load_rules()
	friends.set_side("free")
	director.friends = friends
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	director.group = group
	director.watch_pick()
	bar = hud.target
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return true))
	# The slots show the character's own skills in the game; here the placeholder list is given by hand.
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	model = ActionModel.new()
	model.clock = now
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return true))
	hud.notice().clock = now

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "mp": 80, "maxmp": 100, "mood": "normal", "position": "standing", "opponent": null})
	say("Group.Set", [TESTER])
	say("Room.Chars.Set", ROOM)
	await settle(2)
	the_words()
	listed_targets()
	two_men()
	tab_steps()
	await the_room_changes()
	await the_target_dies()
	await the_opponent()
	await labels()
	the_order_check()
	await nothing_by_itself()
	hud.queue_free()
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: a command names exactly the figure picked, Tab steps through one kind, a lost pick sends nothing, and a label holds")
	end_test(0)

func the_words() -> void:
	check(chars.exact_for(16) == "warg" and chars.exact_for(GUARD) == "guard", "a keyword nobody else answers to is sent bare: %s, %s" % [chars.exact_for(16), chars.exact_for(GUARD)])
	check(chars.exact_for(ORC_1) == "1.orc" and chars.exact_for(ORC_2) == "2.orc" and chars.exact_for(ORC_3) == "3.orc" and chars.exact_for(MAN) == "2.man",
		"one of several by its place among those answering: %s %s %s, %s" % [chars.exact_for(ORC_1), chars.exact_for(ORC_2), chars.exact_for(ORC_3), chars.exact_for(MAN)])
	check(chars.answering("man") == [GUARD, MAN] and chars.answering("orc") == [ORC_1, ORC_2, ORC_3], "who answers to a keyword, in the room's order")
	check(chars.exact_for(99).is_empty(), "nobody is no word")

func two_men() -> void:
	director.targets.select(MAN)
	bar.refresh()
	check(director.targets.command(VERB) == VERB + " 2.man",
		"beside Hit stand the words it sends: '%s'" % director.targets.command(VERB))
	check(director.targets.aim_beside_friend() and not director.targets.label_command().is_empty(),
		"in the warning colour while a guard answers to the same keyword, with Label it beside")
	check(hit() == [VERB + " 2.man"], "Hit at the enemy, the second man, sends `2.man`, never `man`: %s" % [sent])
	director.targets.select(16)
	bar.refresh()
	check(director.targets.command(VERB) == VERB + " warg" and hit() == [VERB + " warg"], "the only warg by its keyword")

func tab_steps() -> void:
	director.targets.select(ORC_1)
	var forward: Array[String] = []
	for press: int in range(4):
		director.targets.cycle()
		forward.append(director.targets.target_word())
	check(forward == ["2.orc", "3.orc", "1.orc", "2.orc"], "Tab steps 1.orc, 2.orc, 3.orc and round: %s" % [forward])
	var back: Array[String] = []
	for press: int in range(3):
		director.targets.cycle(-1)
		back.append(director.targets.target_word())
	check(back == ["1.orc", "3.orc", "2.orc"], "Shift+Tab the other way: %s" % [back])
	director.targets.cycle_kind()
	check(director.targets.selected == 16, "the next kind after the orcs is the warg: %d" % director.targets.selected)
	director.targets.cycle()
	check(director.targets.selected == GUARD, "the only one of its kind picked, Tab goes on to the next kind, round to the guard at the room's head: %d" % director.targets.selected)
	director.targets.select(-1)
	director.targets.cycle()
	check(director.targets.selected == GUARD, "with nothing picked Tab takes the first of the room, the guard too: %d" % director.targets.selected)
	director.targets.cycle()
	check(director.targets.selected == MAN and director.targets.target_word() == "2.man", "and on to the wild man, the next kind: %d" % director.targets.selected)
	director.targets.cycle(-1)
	check(director.targets.selected == GUARD, "Shift+Tab from him goes back to the guard: %d" % director.targets.selected)
	director.targets.cycle()
	director.targets.cycle()
	check(director.targets.selected == ORC_1, "the guard answers to `man` but is addressed as `guard`: no namesake of the wild man's, and Tab goes on to the orcs instead of back and forth between the two: %d" % director.targets.selected)
	director.targets.select(-1)
	director.targets.cycle(-1)
	check(director.targets.selected == 16, "with nothing picked Shift+Tab takes the last of the room: %d" % director.targets.selected)

func the_room_changes() -> void:
	director.targets.select(ORC_2)
	bar.refresh()
	check(director.targets.command(VERB) == VERB + " 2.orc" and hit() == [VERB + " 2.orc"], "the second orc picked: %s" % [sent])
	clock_now += 2.0
	# A `look` restates the room with an orc that came in before the target.
	var restated: Array = ROOM.duplicate(true)
	restated.insert(2, {"id": 40, "name": "an orc", "type": "npc"})
	say("Room.Chars.Set", restated)
	check(director.targets.selected == ORC_2 and director.targets.own_pick, "a restated room keeps the pick")
	check(director.targets.command(VERB) == VERB + " 3.orc", "an orc before the target: the words follow, 2.orc is 3.orc now: '%s'" % director.targets.command(VERB))
	check(hit().is_empty() and bar.held_words == TargetState.CHANGED_WORDS and hud.notice().shown_text() == TargetState.CHANGED_WORDS,
		"the first press after the change sends nothing and asks again: '%s'" % hud.notice().shown_text())
	var mashed: Array[String] = []
	for press: int in range(4):
		clock_now += 0.1
		mashed.append_array(hit())
	check(mashed.is_empty(), "mashing through the half second sends nothing: %s" % [mashed])
	clock_now += 0.2
	check(hit() == [VERB + " 3.orc"], "the press after it sends the words as they are now: %s" % [sent])
	clock_now += 2.0
	# An arrival is put last; the count before it stands, but is not trusted for half a second.
	say("Room.Chars.Add", {"id": 41, "name": "an orc", "type": "npc"})
	check(director.targets.command(VERB) == VERB + " 3.orc" and chars.exact_for(41) == "5.orc" and not chars.order_certain("orc") and chars.order_certain("man"),
		"an orc arrives: listed last, and the orcs' count is unsure, the men's is not")
	check(hit().is_empty() and slot(hud.skill_buttons, "bash").is_empty(), "Hit and a slot send nothing in that half second")
	director.targets.select(MAN)
	check(hit() == [VERB + " 2.man"], "a man is hit all the same: nobody answering to `man` came or went")
	director.targets.select(ORC_2)
	clock_now += 0.6
	check(hit() == [VERB + " 3.orc"] and slot(hud.skill_buttons, "bash") == ["bash 3.orc"], "after it they go: %s" % [sent])
	clock_now += 2.0
	# The orc before it leaves: the words follow again.
	say("Room.Chars.Remove", 40)
	check(director.targets.command(VERB) == VERB + " 2.orc" and hit().is_empty(), "an orc before the target leaves: 2.orc again, and not sent at once")
	clock_now += 0.6
	check(hit() == [VERB + " 2.orc"], "sent after the half second")
	say("Room.Chars.Remove", 41)
	clock_now += 2.0
	await settle(1)

func the_target_dies() -> void:
	director.targets.select(ORC_2)
	say("Char.Vitals", {"opponent": "a warg", "opponent-hits": "fine", "position": "fighting"})
	say("Room.Chars.Update", {"id": 16, "fighting": "you"})
	say("Room.Chars.Remove", ORC_2)
	clock_now += 2.0
	await settle(1)
	bar.refresh()
	check(director.targets.selected == -1 and director.targets.lost and director.targets.target_id() == -1 and director.targets.target_word().is_empty(),
		"the player's own pick dies: nothing is picked, and the warg fighting him is not taken in its place")
	check(bar.visible and director.targets.lost,
		"the line says '%s'" % director.targets.command(VERB))
	check(hit().is_empty() and bar.held_words == TargetState.NO_TARGET_WORDS and hud.notice().shown_text() == TargetState.NO_TARGET_WORDS,
		"Hit sends nothing and says so")
	check(slot(hud.skill_buttons, "bash").is_empty() and slot(hud.spell_buttons, "magic missile").is_empty(), "a slot that names the target sends nothing")
	check(slot(hud.spell_buttons, "armour") == ["cast 'armour'"], "a spell that names nobody goes")
	clock_now += 30.0
	await settle(2)
	check(director.targets.lost and hit().is_empty(), "however long the fight goes on")
	director.targets.cycle()
	bar.refresh()
	check(not director.targets.lost and director.targets.own_pick and director.targets.selected == 16 and hit() == [VERB + " warg"],
		"Tab picks again, the warg fighting him before anybody the room lists first, and Hit sends: %s" % [sent])
	# Out of every fight for two seconds, the lost pick is forgotten.
	director.targets.select(ORC_1)
	say("Room.Chars.Remove", ORC_1)
	check(director.targets.lost, "lost again")
	say("Room.Chars.Update", {"id": 16, "fighting": null})
	say("Char.Vitals", {"opponent": null, "position": "standing"})
	await settle(2)
	clock_now += 2.5
	await settle(2)
	check(not director.targets.lost and director.targets.target_id() == -1, "two seconds out of every fight end it")

func the_opponent() -> void:
	# The player picked nobody: whoever fights him is the target, and the next one after it.
	say("Room.Chars.Set", ROOM)
	clock_now += 2.0
	say("Room.Chars.Update", {"id": ORC_1, "fighting": "you"})
	say("Char.Vitals", {"opponent": "an orc", "opponent-hits": "fine", "position": "fighting"})
	await settle(2)
	bar.refresh()
	check(director.targets.selected == ORC_1 and not director.targets.own_pick and director.targets.command(VERB) == VERB + " 1.orc" and hit() == [VERB + " 1.orc"],
		"with nobody picked, the one fighting the player is the target, by its exact words: %s" % [sent])
	say("Room.Chars.Update", {"id": 16, "fighting": "you"})
	say("Room.Chars.Remove", ORC_1)
	say("Char.Vitals", {"opponent": "a warg", "opponent-hits": "fine"})
	await settle(2)
	bar.refresh()
	check(not director.targets.lost and director.targets.target_id() == 16 and director.targets.command(VERB) == VERB + " warg",
		"it dies and MUME names the next opponent: that one is the target (he had no pick of his own): '%s'" % director.targets.command(VERB))
	# A click on the opponent makes it his own pick.
	director.targets.select(16)
	check(director.targets.own_pick, "a click on it makes it his own")
	say("Room.Chars.Update", {"id": ORC_2, "fighting": "you"})
	say("Room.Chars.Remove", 16)
	say("Char.Vitals", {"opponent": "an orc", "opponent-hits": "fine"})
	await settle(2)
	check(director.targets.lost and director.targets.target_id() == -1 and hit().is_empty(), "and when that dies nothing jumps to the orc now fighting him")
	say("Room.Chars.Update", {"id": ORC_2, "fighting": null})
	say("Char.Vitals", {"opponent": null, "position": "standing"})
	say("Room.Chars.Set", ROOM)
	clock_now += 5.0
	await settle(2)
	clock_now += 5.0
	await settle(2)

func labels() -> void:
	director.targets.select(ORC_2)
	bar.refresh()
	check(not director.targets.label_command().is_empty() and not director.targets.label_waiting(), "the exact target can be labelled")
	check(act(bar.press_label) == ["label 2.orc a"], "it labels the exact target with the first free label: %s" % [sent])
	bar.refresh()
	check(act(bar.press_label).is_empty() and director.targets.label_waiting(), "once: it waits for Room.Chars")
	check(director.targets.command(VERB) == VERB + " 2.orc", "meanwhile the words are the count's")
	say("Room.Chars.Update", {"id": ORC_2, "labels": ["a"]})
	bar.refresh()
	check(not director.targets.label_waiting() and director.targets.command(VERB) == VERB + " a" and director.targets.label_command().is_empty(), "the label arrives: the words are '%s'" % director.targets.command(VERB))
	check(hit() == [VERB + " a"], "Hit sends `%s a`: %s" % [VERB, sent])
	check(director.targets.room_labels().has("a") and not director.targets.room_labels().has("b"), "the label a is in the room")
	# Whoever comes or goes, a label holds.
	say("Room.Chars.Add", {"id": 42, "name": "an orc", "type": "npc"})
	say("Room.Chars.Remove", ORC_1)
	check(director.targets.command(VERB) == VERB + " a" and hit() == [VERB + " a"], "an orc comes and one goes: `%s a` is sent at once" % VERB)
	clock_now += 2.0
	director.targets.select(MAN)
	check(act(func() -> void: bar.press_target("a")).is_empty() and director.targets.selected == ORC_2 and director.targets.own_pick, "Target a picks the labelled figure, and sends nothing")
	director.targets.select(MAN)
	Keys.dispatch(hud, "#target a")
	check(director.targets.selected == ORC_2, "and so does `#target a`")
	# The next label is b; a label that lands on another figure is said.
	director.targets.select(ORC_3)
	bar.refresh()
	check(act(bar.press_label) == ["label 2.orc b"], "the next free label is b, for the snaga, the second orc now: %s" % [sent])
	say("Room.Chars.Update", {"id": 42, "labels": ["b"]})
	bar.refresh()
	check(not director.targets.label_waiting() and bar.held_words == "Label b went to Orc", "a label that landed on another figure is said: '%s'" % bar.held_words)
	Keys.dispatch(hud, "#target label")
	check(sent[-1] == "label 2.orc c", "`#target label` labels too: %s" % [sent])
	clock_now += 60.0
	check(director.targets.label_waiting(), "it waits however long MUME takes")
	Answers.end(director.targets.label_press, CommandLine.REFUSED)
	check(not director.targets.label_waiting(), "a refused label is waited for no longer")
	director.targets.select(ORC_2)
	say("Room.Chars.Update", {"id": ORC_2, "labels": []})
	bar.refresh()
	var words: String = chars.target_for(ORC_2)
	check(act(bar.press_label_ff).is_empty(), "words that just changed hold Label ff: %s" % [sent])
	clock_now += RoomChars.SETTLE_SECONDS + 1.0
	check(act(bar.press_label_ff) == ["label %s ff" % words], "Label ff labels the exact target: %s" % [sent])
	say("Room.Chars.Update", {"id": ORC_2, "labels": ["ff"]})
	bar.refresh()
	check(act(bar.press_label_ff).is_empty() and director.targets.command(VERB) == VERB + " ff", "once it carries ff nothing more is sent, and `ff` is its word: '%s'" % director.targets.command(VERB))
	director.targets.label_words = PackedStringArray(["orc", "snaga", "ff", "quince"])
	check(director.targets.fresh_word() == "quince", "a word in the room, or answered to there, is never chosen")
	# A label another figure answers to is not used.
	say("Room.Chars.Set", [{"id": 50, "name": "an orc", "type": "npc", "labels": ["warg"]}, {"id": 51, "name": "an orc", "type": "npc"}, {"id": 52, "name": "a warg", "type": "npc"}])
	check(chars.label_for(50).is_empty() and chars.exact_for(50) == "1.orc", "a label that is another's keyword is not trusted: %s" % chars.exact_for(50))
	clock_now += 5.0
	await settle(1)

func the_order_check() -> void:
	var checks: int = chars.order_checks
	var wrong: int = chars.order_mismatches
	say("Room.Chars.Set", ROOM)
	say("Room.Chars.Add", {"id": 60, "name": "a crow", "type": "npc"})
	var with_crow: Array = ROOM.duplicate(true)
	with_crow.append({"id": 60, "name": "a crow", "type": "npc"})
	say("Room.Chars.Set", with_crow)
	check(chars.order_checks == checks + 1 and chars.order_mismatches == wrong, "a Set that lists the newcomer last agrees with the order the Add predicted")
	say("Room.Chars.Add", {"id": 61, "name": "a rat", "type": "npc"})
	var rat_first: Array = with_crow.duplicate(true)
	rat_first.insert(0, {"id": 61, "name": "a rat", "type": "npc"})
	say("Room.Chars.Set", rat_first)
	check(chars.order_checks == checks + 2 and chars.order_mismatches == wrong + 1, "one that lists it first is counted as a mismatch, for the live check")
	clock_now += 5.0

func nothing_by_itself() -> void:
	sent.clear()
	director.targets.select(-1)
	say("Room.Chars.Set", ROOM)
	director.targets.select(ORC_2)
	say("Char.Vitals", {"opponent": "an orc", "opponent-hits": "hurt", "position": "fighting"})
	say("Room.Chars.Update", {"id": ORC_2, "fighting": "you"})
	say("Room.Chars.Add", {"id": 70, "name": "an orc", "type": "npc", "fighting": "you"})
	say("Room.Chars.Update", {"id": ORC_2, "labels": ["a"]})
	say("Room.Chars.Remove", ORC_2)
	say("Char.Vitals", {"opponent": "an orc", "opponent-hits": "fine"})
	say("Room.Chars.Remove", 70)
	say("Char.Vitals", {"opponent": null, "position": "standing"})
	clock_now += 10.0
	await settle(3)
	check(sent.is_empty(), "nothing is sent without a press across a scripted fight: %s" % [sent])

func listed_targets() -> void:
	var room := RoomChars.new()
	check_listing(room, "empty")
	var first: Array[Dictionary] = [
		{"id": 31, "name": "a man, guard man", "type": "npc", "labels": ["X", "wolf", "guard", "last"]},
		{"id": 19, "name": "a man of the hills", "type": "npc", "labels": "x"},
		{"id": 12, "name": "a wolf wolf", "type": "npc"},
		{"id": 45, "name": "a wolf", "type": "npc"},
		{"id": 15, "name": "*Vera!*", "type": "ally"},
		{"id": 28, "labels": 4},
		{"id": 8},
	]
	room.apply_set(first)
	check_listing(room, "shared labels, repeated words, decorated player and missing names")
	var targets := room.exact_targets()
	check(targets[31] == "guard" and targets[12] == "1.wolf" and targets[45] == "2.wolf" and targets[15] == "vera!" and targets[28] == "4" and targets[8] == "", "exact words include unique own labels")
	first.reverse()
	room.apply_restated(first)
	check_listing(room, "restated in reverse order")
	room.apply_update({"id": 15, "type": "npc"})
	room.apply_update({"id": 19, "name": "a wolf", "labels": ["wolf", "guard"]})
	check_listing(room, "changed type, name and label")
	room.apply_remove(19)
	check_listing(room, "departed")
	room.apply_add({"id": 88, "name": "a wolf hunter", "type": "npc", "labels": ["x", "last"]})
	check_listing(room, "new arrival answers to another's keyword")
	for size: int in [1, 8, 24]:
		var people: Array[Dictionary] = []
		for id: int in range(100, size + 100):
			people.append({"id": id, "name": "a renegade uruk" if id % 2 == 0 else "an uruk scout", "type": "npc"})
		room.apply_set(people)
		check_listing(room, "%d occupants" % size)
		time_listing(room)
	room.free()

func check_listing(room: RoomChars, reason: String) -> void:
	var targets := room.exact_targets()
	check(targets.keys() == room.order, "all targets in room order, " + reason)
	for id: int in room.order:
		check(targets[id] == room.exact_for(id), "exact target of %d, %s" % [id, reason])
	check(list_entries(room, true) == list_entries(room, false), "listed entries match commands, " + reason)

static func list_entries(room: RoomChars, batch: bool) -> Array[Dictionary]:
	var people: Array[Dictionary] = []
	var targets: Dictionary[int, String] = {}
	if batch:
		targets = room.exact_targets()
	for id: int in room.order:
		people.append(InfoBar.person_entry(room, id, targets[id] if batch else room.exact_for(id)))
	return people

static func time_listing(room: RoomChars) -> void:
	var repeats: int = 16
	var start: int = Time.get_ticks_usec()
	for i: int in range(repeats):
		list_entries(room, false)
	var middle: int = Time.get_ticks_usec()
	for i: int in range(repeats):
		list_entries(room, true)
	var end: int = Time.get_ticks_usec()
	print("Room list preparation, %d people, %d runs, mean usec per list, single %.1f, batch %.1f" % [room.order.size(), repeats, float(middle - start) / repeats, float(end - middle) / repeats])
