# tier: fast
extends "res://tests/test_support.gd"

# The friend guard (TODO 8.13 step 2b, docs/current/session-and-protocol.md, "Friend guard and exact targets"), synthetic: a HUD alone with its
# real bindings (a bound command is done by tests/hud_keys_support.gd), the session's stores fed by hand, the friends' rules as shipped (data/ui/friends.json), clocks of
# the test's own, and a send that records what would have gone to MUME. No map, no link, no world scene.
#
#   - FriendRules.judge(), plain data in: the group, a follower, the mount, players by MUME's word, guards and
#     keepers, NPCs by the side their name tells, both sides; unknown is no friend; the one fighting the player is
#     neither; the hand list, both ways;
#   - Tab steps through everyone in the room's order (the user, 2026-10-03: "let tab iterate everyone, for now"): the
#     guard, the wild man, the orcs (1.orc, 2.orc and back, as before; the next kind by its own action), the group's
#     member, the follower, the enemy, the allied and the neutral player, the keeper, the Bree-lander; never the
#     mount the player sits on; Shift+Tab the other way; a pick by Tab sends nothing;
#   - a friend and a keeper picked by Tab are stopped as one picked by a click is: by Hit and by the attack key;
#   - a click picks a friend: Hit reads "Friend: Gandalf" in the warning colour, ten presses in a second send
#     nothing, a press after a pause of 0.6 s sends once; a do-not-anger guard is blocked the same way;
#   - the slots and the followers' Hit, Kill and Bash obey the same block; a rescue does not;
#   - the hand list: Mark as friend, Do not anger, never a friend, Clear;
#   - the typed warning: "Careful: man is ... (do not anger)";
#   - the commands `#target friend` and `#target kind`; nothing is ever sent without a press.
#
#   ./run.sh --headless --script tests/friend_guard_smoke.gd

const Keys = preload("res://tests/hud_keys_support.gd")
const TESTER: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100}
const GANDALF: Dictionary = {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100}
const WOLF: Dictionary = {"id": 3, "name": "a black wolf", "type": "npc", "label": "one", "mapid": 100, "hp": 100, "hp-string": "fine"}
const GUARD: int = 11
const MAN: int = 12
const ORC: int = 13
const WIZARD: int = 21
const PET: int = 22
const HORSE: int = 23
const ELF: int = 24
const BOROMIR: int = 25
const BILL: int = 26
const KEEPER: int = 27
const BREE: int = 28
const ROOM: Array = [
	{"id": 11, "name": "a man of the Tower guard", "type": "npc"},
	{"id": 12, "name": "a wild man", "type": "npc"},
	{"id": 13, "name": "an orc", "type": "npc"},
	{"id": 14, "name": "an orc", "type": "npc"},
	{"id": 21, "name": "Gandalf", "type": "ally"},
	{"id": 22, "name": "a black wolf", "type": "npc", "labels": ["one"]},
	{"id": 23, "name": "a trained horse", "type": "npc", "riding": "you"},
	{"id": 24, "name": "*an Elf*", "type": "enemy"},
	{"id": 25, "name": "Boromir", "type": "ally"},
	{"id": 26, "name": "Bill", "type": "neutral"},
	{"id": 27, "name": "the innkeeper", "type": "npc"},
	{"id": 28, "name": "a Bree-lander", "type": "npc"},
]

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
var notice: ActionNotice
var bar: TargetBar
var orders: OrderBar

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	tell()

func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects))
	bar.pending.clear()
	orders.pending.clear()
	bar.refresh()
	orders.refresh()

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	return sent.duplicate()

func act(action: Callable) -> Array[String]:
	sent.clear()
	action.call()
	return sent.duplicate()

## Ten presses of `button`, a tenth of a second apart: what they sent.
func mash(action: Callable) -> Array[String]:
	var all: Array[String] = []
	for press: int in range(10):
		clock_now += 0.1
		all.append_array(act(action))
	return all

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
	orders = hud.orders
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return true))
	# The slots show the character's own skills in the game; here the placeholder list is given by hand.
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	model = ActionModel.new()
	model.clock = now
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return true))
	friends.changed.connect(tell)
	notice = hud.notice()
	notice.clock = now

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	the_verdicts()
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "mp": 80, "maxmp": 100, "mood": "normal", "position": "standing", "opponent": null})
	say("Group.Set", [GANDALF, TESTER, WOLF])
	say("Room.Chars.Set", ROOM)
	await settle(2)
	the_room()
	tab_reaches()
	tab_gate()
	await the_friend()
	await the_guard()
	await slots_and_orders()
	the_hand_list()
	the_typed_warning()
	the_friend_key()
	await nothing_by_itself()
	hud.queue_free()
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: Tab steps through everyone in the room, and friends and those not to be angered are stopped until a deliberate second press")
	end_test(0)

func judge(figure: Dictionary, side: String = "free", hand: Dictionary = {}) -> String:
	return str(FriendRules.judge(figure, friends.rules, side, hand)["verdict"])

func the_verdicts() -> void:
	check(judge({"name": "Gandalf", "kind": "ally", "type": "ally"}) == "friend" and judge({"name": "a black wolf", "kind": "follower", "type": "npc"}) == "friend"
		and judge({"name": "a trained horse", "kind": "mount", "type": "npc"}) == "friend", "the group, a follower and the player's mount are friends")
	check(judge({"name": "Boromir", "kind": "player", "type": "ally"}) == "friend" and judge({"name": "*an Elf*", "kind": "player", "type": "enemy"}) == ""
		and judge({"name": "Bill", "kind": "player", "type": "neutral"}) == "anger" and judge({"name": "Somebody", "kind": "player", "type": ""}) == "",
		"a player by MUME's own word: an ally is a friend, an enemy a target, a neutral not to be angered, one MUME said nothing of no friend")
	check(judge({"name": "a fortress guard", "kind": "creature", "type": "npc"}) == "anger" and judge({"name": "a fortress guard", "kind": "creature", "type": "npc"}, "shadow") == "anger"
		and judge({"name": "a fortress guard", "kind": "creature", "type": "npc"}, "") == "anger", "a guard of no side that its name tells is not to be angered, whoever plays")
	check(judge({"name": "an elven guard", "kind": "creature", "type": "npc"}) == "anger" and judge({"name": "an elven guard", "kind": "creature", "type": "npc"}, "shadow") == ""
		and judge({"name": "an orc-guard", "kind": "creature", "type": "npc"}, "shadow") == "anger" and judge({"name": "an orc-guard", "kind": "creature", "type": "npc"}) == "",
		"a guard of the player's side is not to be angered; one of the other side is a target")
	check(judge({"name": "a hobbit", "kind": "creature", "type": "npc"}) == "friend" and judge({"name": "a hobbit", "kind": "creature", "type": "npc"}, "shadow") == ""
		and judge({"name": "an orc", "kind": "creature", "type": "npc"}, "shadow") == "friend" and judge({"name": "an orc", "kind": "creature", "type": "npc"}) == ""
		and judge({"name": "an orc", "kind": "creature", "type": "npc"}, "") == "", "an NPC of the player's own side is a friend; with the side not known, nobody is")
	check(judge({"name": "a wild man", "kind": "creature", "type": "npc"}) == "" and judge({"name": "a bandit guard", "kind": "creature", "type": "npc"}) == "",
		"somebody nothing speaks of is no friend, and a bandit's guard is a target")
	check(judge({"name": "Angdil", "kind": "creature", "type": "npc", "flags": ["shop"]}) == "anger", "a keeper by the mob database's flag is not to be angered")
	check(judge({"name": "Gandalf", "kind": "ally", "type": "ally", "engaged": true}) == "" and judge({"name": "a fortress guard", "kind": "creature", "type": "npc", "engaged": true}) == "",
		"whoever is already fighting the player is neither")
	check(judge({"name": "a wild man", "kind": "creature", "type": "npc"}, "free", {"wild man": "friend"}) == "friend"
		and judge({"name": "a wild man", "kind": "creature", "type": "npc"}, "free", {"wild man": "anger"}) == "anger"
		and judge({"name": "a fortress guard", "kind": "creature", "type": "npc"}, "free", {"fortress guard": "foe"}) == ""
		and judge({"name": "Gandalf", "kind": "ally", "type": "ally"}, "free", {"gandalf": "foe"}) == "", "the hand list decides before the rules, both ways")

func verdict(id: int) -> String:
	return str(friends.verdict_of(chars, group, id)["verdict"])

func the_room() -> void:
	var said: Array[String] = []
	for entry: Dictionary in ROOM:
		said.append(verdict(int(entry["id"])))
	check(said == ["anger", "", "", "", "friend", "friend", "friend", "", "friend", "anger", "anger", "friend"], "the room's figures: %s" % [said])
	check(str(friends.verdict_of(chars, group, PET)["reason"]) == "follower" and str(friends.verdict_of(chars, group, HORSE)["reason"]) == "your mount"
		and str(friends.verdict_of(chars, group, WIZARD)["reason"]) == "group", "each with its reason")

## What `presses` presses of Tab (Shift+Tab with `step` -1) land on, one after the other.
func tabbed(presses: int, step: int = 1) -> Array[int]:
	var landed: Array[int] = []
	for press: int in range(presses):
		Keys.dispatch(hud, "#target next" if step > 0 else "#target prev")
		landed.append(director.targets.selected)
	return landed

func tab_reaches() -> void:
	check(director.targets.selected == -1, "nothing is picked at first")
	sent.clear()
	# The room's order from its head: the guard, the wild man (no namesake of the guard, who is addressed as `guard`),
	# then the orcs, where Tab stays as before: 1.orc, 2.orc and back.
	var forward: Array[int] = tabbed(6)
	check(forward == [GUARD, MAN, ORC, 14, ORC, 14] and director.targets.target_word() == "2.orc",
		"Tab from nothing takes the room in its order, the guard first, and steps 1.orc, 2.orc and back: %s" % [forward])
	# On from a kind of several by the next kind's own action; every kind of one is left by Tab itself.
	Keys.dispatch(hud, "#target kind")
	var onward: Array[int] = [director.targets.selected]
	onward.append_array(tabbed(7))
	check(onward == [WIZARD, PET, ELF, BOROMIR, BILL, KEEPER, BREE, GUARD],
		"and on: the group's member, the follower, the enemy, the allied and the neutral player, the keeper, the Bree-lander, and round to the guard: %s" % [onward])
	director.targets.select(-1)
	var back: Array[int] = tabbed(10, -1)
	check(back == [BREE, KEEPER, BILL, BOROMIR, ELF, PET, WIZARD, 14, ORC, 14], "Shift+Tab from nothing takes it from its end: %s" % [back])
	var all: Array[int] = forward + onward + back
	var in_room: Array[int] = []
	in_room.assign(ROOM.map(func(entry: Dictionary) -> int: return int(entry["id"])))
	check(not HORSE in all and all.all(func(id: int) -> bool: return id in in_room) and in_room.all(func(id: int) -> bool: return id == HORSE or id in all),
		"everybody in the room is landed on but the mount the player sits on, and nobody else (the player is no figure of his room)")
	check(sent.is_empty() and director.targets.own_pick, "and none of those presses sent anything: %s" % [sent])
	# From a friend picked by a click, Tab goes on in the room's order like from anybody.
	director.targets.select(WIZARD)
	director.targets.cycle()
	check(director.targets.selected == PET, "from a friend, Tab goes on to the next in the room, the follower: %d" % director.targets.selected)
	director.targets.select(-1)

## A friend and a keeper landed on by Tab are only picked: the attack is stopped as it is for one picked by a click.
func tab_gate() -> void:
	director.targets.select(ELF)
	sent.clear()
	director.targets.cycle()
	tell()
	check(director.targets.selected == BOROMIR and sent.is_empty() and bar.target.text == "Friend: Boromir" and bar.target.get_theme_color("font_color") == HudStyle.ink(null, &"warning"),
		"Tab lands on an allied player: picked, nothing sent, and Hit reads '%s' in the warning colour" % bar.target.text)
	check(act(bar.press_hit).is_empty() and notice.shown_text() == "Friend: Boromir" + ActionModel.PAUSE_WORDS and mash(bar.press_hit).is_empty(),
		"Hit at him sends nothing, however often, and the line says why: '%s'" % notice.shown_text())
	clock_now += 0.6
	check(act(bar.press_hit) == ["kill boromir"], "only the deliberate second press sends: %s" % [sent])
	clock_now += 5.0
	# The keeper, two presses on, by the attack key's own gate (InputController.play_action(): aim_held(), then the
	# model's press with what Hit is aimed at).
	sent.clear()
	var landed: Array[int] = tabbed(2)
	tell()
	var title: String = RoomChars.title(chars.occupants[KEEPER])
	check(landed == [BILL, KEEPER] and sent.is_empty() and bar.target.text == "Do not anger: " + title, "Tab lands on the keeper: picked, nothing sent, '%s'" % bar.target.text)
	var held: Array[bool] = []
	for press: int in range(10):
		clock_now += 0.1
		held.append(director.targets.aim_held() or not model.press(&"attack", bar.hit_about()))
	check(not false in held and notice.shown_text() == "Do not anger: %s%s" % [title, ActionModel.PAUSE_WORDS],
		"the attack key at him is stopped by the model, ten presses in a second: '%s'" % notice.shown_text())
	clock_now += 0.6
	check(not director.targets.aim_held() and model.press(&"attack", bar.hit_about()) and director.targets.command(TargetState.ATTACK_VERB) == "kill innkeeper",
		"and goes after the deliberate pause, as `%s`" % director.targets.command(TargetState.ATTACK_VERB))
	clock_now += 5.0
	director.targets.select(-1)

func the_friend() -> void:
	director.targets.select(WIZARD)
	bar.refresh()
	check(bar.target.text == "Friend: Gandalf" and bar.target.get_theme_color("font_color") == HudStyle.ink(null, &"warning"),
		"a friend picked by a click: Hit reads '%s', in the warning colour" % bar.target.text)
	check(act(bar.press_hit).is_empty() and notice.shown_text() == "Friend: Gandalf" + ActionModel.PAUSE_WORDS,
		"a press sends nothing and the line says why: '%s'" % notice.shown_text())
	check(mash(bar.press_hit).is_empty(), "ten presses in a second send nothing")
	clock_now += 0.6
	check(act(bar.press_hit) == ["kill gandalf"], "a press after a pause of 0.6 s sends once: %s" % [sent])
	check(act(bar.press_hit).is_empty(), "and the next press at once is stopped again")
	clock_now += 1.5
	check(act(bar.press_hit).is_empty(), "a press after too long a pause (1.5 s) only begins the wait again")
	clock_now += 0.5
	check(act(bar.press_hit) == ["kill gandalf"], "and one 0.5 s after that sends")
	clock_now += 5.0
	# Fighting the player, a friend is a friend no more.
	say("Room.Chars.Update", {"id": WIZARD, "fighting": "you"})
	check(not bar.target.text.begins_with("Friend") and not bar.target.text.begins_with("Do not anger") and act(bar.press_hit) == ["kill gandalf"], "one who fights the player is hit at once: %s" % bar.target.text)
	say("Room.Chars.Update", {"id": WIZARD, "fighting": null})
	clock_now += 5.0
	await settle(1)

func the_guard() -> void:
	director.targets.select(GUARD)
	bar.refresh()
	var title: String = RoomChars.title(chars.occupants[GUARD])
	check(bar.target.text == "Do not anger: " + title and bar.target.get_theme_color("font_color") == HudStyle.ink(null, &"warning"), "the guard picked: '%s'" % bar.target.text)
	check(mash(bar.press_hit).is_empty() and notice.shown_text() == "Do not anger: %s%s" % [title, ActionModel.PAUSE_WORDS],
		"ten presses in a second send nothing: '%s'" % notice.shown_text())
	clock_now += 0.6
	check(act(bar.press_hit) == ["kill guard"], "the deliberate second press sends: %s" % [sent])
	clock_now += 5.0
	director.targets.select(BILL)
	bar.refresh()
	check(bar.target.text == "Do not anger: Bill" and act(bar.press_hit).is_empty(), "a neutral player is not to be angered either")
	clock_now += 5.0
	director.targets.select(MAN)
	bar.refresh()
	check(not bar.target.text.begins_with("Friend") and not bar.target.text.begins_with("Do not anger") and act(bar.press_hit) == ["kill 2.man"], "the wild man is hit at once, by his place: %s" % [sent])
	clock_now += 5.0
	await settle(1)

func slot(row: ActionButtons, entry_name: String) -> Array[String]:
	sent.clear()
	for entry: Dictionary in row.entries:
		if str(entry["name"]) == entry_name:
			row.use(entry)
	return sent.duplicate()

func slots_and_orders() -> void:
	director.targets.select(WIZARD)
	tell()
	check(slot(hud.skill_buttons, "bash").is_empty() and slot(hud.spell_buttons, "magic missile").is_empty()
		and notice.shown_text().begins_with("Friend: Gandalf"), "a bash and a magic missile at a friend send nothing: '%s'" % notice.shown_text())
	check(slot(hud.skill_buttons, "rescue") == ["rescue gandalf"], "a rescue is no attack: %s" % [sent])
	clock_now += 0.6
	check(slot(hud.skill_buttons, "bash") == ["bash gandalf"], "the bash after a pause sends")
	clock_now += 5.0
	# The followers' orders: at the guard they are stopped, at the wild man they go.
	say("MMapper.Char.Followers", {"followers": [{"name": "a black wolf", "label": "one", "here": true, "state": "following"}]})
	await settle(2)
	director.targets.select(GUARD)
	tell()
	if orders.buttons.has("hit") and orders.visible:
		var hit: Button = orders.buttons["hit"]
		check(click(hit).is_empty() and mash(hit.pressed.emit).is_empty() and notice.shown_text().begins_with("Do not anger: "),
			"the followers' Hit at the guard sends nothing, however often: '%s'" % notice.shown_text())
		clock_now += 0.6
		check(click(hit) == ["order followers hit guard"], "and after a pause it is sent: %s" % [sent])
		clock_now += 5.0
		director.targets.select(MAN)
		tell()
		check(click(orders.buttons["kill"]) == ["order followers kill 2.man"], "at the wild man the order goes at once, by his place: %s" % [sent])
	else:
		check(false, "the order row is shown with a follower in the room")
	clock_now += 5.0

func the_hand_list() -> void:
	friends.mark("a wild man", FriendRules.FRIEND)
	check(verdict(MAN) == "friend" and friends.hand == {"wild man": "friend"}, "Mark as friend: the wild man is one: %s" % [friends.hand])
	director.targets.select(GUARD)
	director.targets.cycle()
	check(director.targets.selected == MAN, "and Tab lands on him all the same: %d" % director.targets.selected)
	tell()
	check(bar.target.text == "Friend: Wild man" and act(bar.press_hit).is_empty(), "and Hit is stopped: '%s'" % bar.target.text)
	clock_now += 5.0
	friends.mark("a wild man", FriendRules.ANGER)
	check(verdict(MAN) == "anger", "Do not anger: marked so")
	friends.mark("a wild man", "")
	check(verdict(MAN) == "" and friends.hand.is_empty(), "Clear mark: a target again")
	# The other way: never a friend.
	check(friends.unmarked_verdict(chars, group, GUARD) == "anger" and friends.mark_of("a man of the Tower guard") == "", "the guard is one by the rules, with no mark")
	friends.mark("a man of the Tower guard", FriendRules.FOE)
	director.targets.select(GUARD)
	tell()
	check(verdict(GUARD) == "" and not bar.target.text.begins_with("Friend") and not bar.target.text.begins_with("Do not anger") and act(bar.press_hit) == ["kill guard"], "marked never a friend, the guard is hit at once: %s" % [sent])
	director.targets.select(-1)
	director.targets.cycle()
	check(director.targets.selected == GUARD, "and Tab lands on him, at the head of the room")
	friends.mark("a man of the Tower guard", "")
	check(verdict(GUARD) == "anger", "the mark taken away, the rules hold again")
	clock_now += 5.0

func the_typed_warning() -> void:
	var title: String = RoomChars.title(chars.occupants[GUARD])
	check(friends.typed_warning("kill man", chars, group) == "Careful: man is %s (do not anger)" % title
		and friends.typed_warning("k man", chars, group) == "Careful: man is %s (do not anger)" % title,
		"a typed `kill man` whose first man is the guard is warned of: '%s'" % friends.typed_warning("kill man", chars, group))
	check(friends.typed_warning("hit gandalf", chars, group) == "Careful: gandalf is Gandalf (friend)" and friends.typed_warning("bash one", chars, group) == "Careful: one is Black wolf (friend)",
		"a friend by name, and a follower by its label")
	check(friends.typed_warning("kill 2.man", chars, group).is_empty() and friends.typed_warning("kill orc", chars, group).is_empty()
		and friends.typed_warning("look man", chars, group).is_empty() and friends.typed_warning("cast 'cure light' gandalf", chars, group).is_empty()
		and friends.typed_warning("kill", chars, group).is_empty() and friends.typed_warning("say kill man", chars, group).is_empty(),
		"the second man, an orc, a look, a spell, a bare kill and speech are not")
	check(friends.typed_warning("kill 1.man", chars, group).contains("do not anger"), "`1.man` typed is the guard too")

func the_friend_key() -> void:
	director.targets.select(MAN)
	Keys.dispatch(hud, "#target friend")
	check(director.targets.selected == WIZARD, "#target friend picks the next friend: %d" % director.targets.selected)
	Keys.dispatch(hud, "#target friend")
	check(director.targets.selected == PET, "and the next, the follower: %d" % director.targets.selected)
	Keys.dispatch(hud, "#target kind")
	check(director.targets.selected == ELF, "#target kind goes on to the next kind, past the mount the player sits on: %d" % director.targets.selected)

func nothing_by_itself() -> void:
	sent.clear()
	director.targets.select(MAN)
	say("Char.Vitals", {"opponent": "a wild man", "opponent-hits": "hurt", "position": "fighting"})
	say("Room.Chars.Update", {"id": MAN, "fighting": "you"})
	say("Room.Chars.Add", {"id": 31, "name": "a man of the Tower guard", "type": "npc", "fighting": "you"})
	say("Room.Chars.Update", {"id": WIZARD, "fighting": MAN})
	say("Room.Chars.Remove", MAN)
	say("Char.Vitals", {"opponent": "a man of the Tower guard", "opponent-hits": "fine"})
	say("Room.Chars.Remove", 31)
	say("Char.Vitals", {"opponent": null, "position": "standing"})
	clock_now += 10.0
	await settle(3)
	check(sent.is_empty(), "nothing is sent without a press across a scripted fight: %s" % [sent])
