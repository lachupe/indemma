# tier: fast
extends "res://tests/test_support.gd"

# An attack goes at the first press, whoever is picked (ADR 0612; the user, 2026-12-30: "Remove the friend and do not
# anger sistem completely"), synthetic: a HUD alone with its real bindings (a bound command is done by
# tests/hud_keys_support.gd), the session's stores fed by hand, a clock of the test's own, and a send that records what
# would have gone to MUME. No map, no link, no world scene.
#
#   - Tab steps through everyone in the room's order (the user, 2026-10-03: "let tab iterate everyone, for now"):
#     1.orc, 2.orc and back, the next kind by its own action; never the mount the player sits on; Shift+Tab the other
#     way; a pick by Tab sends nothing;
#   - Hit, the attack key, a skill, a spell and the followers' orders at the group's member, an allied and a neutral
#     player, a keeper, a guard and one of the player's own side: sent at the first press, by the exact words, and the
#     fight line shows the bare name;
#   - nothing is ever sent without a press.
#
#   ./run.sh --headless --script tests/first_press_smoke.gd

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
var sides: FightSides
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
	sides = FightSides.new()
	sides.load_rules()
	sides.set_side("free")
	director.sides = sides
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
	sides.changed.connect(tell)
	notice = hud.notice()
	notice.clock = now

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "mp": 80, "maxmp": 100, "mood": "normal", "position": "standing", "opponent": null})
	say("Group.Set", [GANDALF, TESTER, WOLF])
	say("Room.Chars.Set", ROOM)
	await settle(2)
	tab_reaches()
	hit_at_anybody()
	key_at_anybody()
	await slots_and_orders()
	the_ally_key()
	await nothing_by_itself()
	hud.queue_free()
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: Tab steps through everyone in the room, and an attack at whoever is picked goes at the first press")
	end_test(0)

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
	director.targets.select(WIZARD)
	director.targets.cycle()
	check(director.targets.selected == PET, "from a pick by a click, Tab goes on to the next in the room, the follower: %d" % director.targets.selected)
	director.targets.select(-1)

const ANYBODY: Dictionary[int, String] = {WIZARD: "gandalf", BOROMIR: "boromir", BILL: "bill", KEEPER: "innkeeper", GUARD: "guard",
	BREE: "bree-lander", MAN: "2.man"}

func hit_at_anybody() -> void:
	for id: int in ANYBODY:
		director.targets.select(id)
		clock_now += 5.0
		tell()
		check(bar.target.text == RoomChars.title(chars.occupants[id]) and bar.target.get_theme_color("font_color") == HudStyle.ink(null, &"title"),
			"the fight line shows the bare name: '%s'" % bar.target.text)
		check(act(bar.press_hit) == ["kill " + ANYBODY[id]], "Hit at %s is sent at the first press: %s" % [ANYBODY[id], sent])
	director.targets.select(-1)

func key_at_anybody() -> void:
	for id: int in ANYBODY:
		director.targets.select(id)
		clock_now += 5.0
		tell()
		check(not director.targets.aim_held() and model.press(&"attack", bar.hit_about())
			and director.targets.command(TargetState.ATTACK_VERB) == "kill " + ANYBODY[id], "and so is the attack key at %s" % ANYBODY[id])
	director.targets.select(-1)

func slot(row: ActionButtons, entry_name: String) -> Array[String]:
	sent.clear()
	for entry: Dictionary in row.entries:
		if str(entry["name"]) == entry_name:
			row.use(entry)
	return sent.duplicate()

func slots_and_orders() -> void:
	for id: int in [WIZARD, KEEPER]:
		var word: String = ANYBODY[id]
		director.targets.select(id)
		clock_now += 5.0
		tell()
		check(slot(hud.skill_buttons, "bash") == ["bash " + word], "a bash at %s goes at the first press: %s" % [word, sent])
		clock_now += 5.0
		tell()
		check(slot(hud.spell_buttons, "magic missile") == ["cast 'magic missile' " + word], "and a magic missile: %s" % [sent])
	say("MMapper.Char.Followers", {"followers": [{"name": "a black wolf", "label": "one", "here": true, "state": "following"}]})
	await settle(2)
	director.targets.select(GUARD)
	clock_now += 5.0
	tell()
	check(orders.buttons.has("hit") and orders.visible, "the order row is shown with a follower in the room")
	if orders.buttons.has("hit"):
		check(click(orders.buttons["hit"]) == ["order followers hit guard"], "the followers' Hit at the guard is sent at once: %s" % [sent])
	clock_now += 5.0

func the_ally_key() -> void:
	director.targets.select(MAN)
	Keys.dispatch(hud, "#target ally")
	check(director.targets.selected == WIZARD, "#target ally picks the group's member: %d" % director.targets.selected)
	Keys.dispatch(hud, "#target kind")
	check(director.targets.selected == PET, "#target kind goes on to the next kind: %d" % director.targets.selected)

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
