# tier: fast
extends "res://tests/test_support.gd"

# Armed actions (TODO 8.13 step 5, docs/current/session-and-protocol.md, "Quick actions and armed actions"): armed is a
# highlighted suggestion and nothing more. MUME's rule (https://mume.org/rules/robots; the user chose option A,
# 2026-10-01): nothing is ever sent by itself, every command needs the player's press. Synthetic: a HUD alone under
# the root, the session's stores fed by hand, the action model bound as the session binds it, a clock of the test's
# own, and a send that records what would have gone to MUME **and fails the test when it is called outside a press**.
#
#   - arming Assist while nobody fights: its cell in the strip outlined, nothing sent; a press on the action that
#     is not yet possible sends nothing; the leader engages: nothing sent, the first cell says "Assist Gandalf ·
#     NOW" and pulses for two seconds; ONE press sends `assist gandalf`, and the action is armed no more;
#   - it ends after 60 s, when the room changes, when its target is gone, on a second right click on its cell,
#     and when the action is sent by the band's own button;
#   - at most three at once; never against a player (the fight action at one, an assist against one, the
#     followers' assist against one); nothing aggressive against a friend;
#   - Stand armed while asleep is lit once the character sits; Flee armed is a reminder at the wimpy;
#   - a right click on a cell and one on the band's Assist both arm;
#   - across the whole test the sender is called only inside a press.
#
#   ./run.sh --headless --script tests/armed_actions_smoke.gd

const Answers = preload("res://tests/command_answer_support.gd")
const TESTER: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 100, "maxhp": 100}
const GANDALF: Dictionary = {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "leader": true}
const WOLF: Dictionary = {"id": 30, "name": "a black wolf", "type": "npc", "label": "one", "mapid": 100, "hp": 100, "hp-string": "fine"}

var failed: bool = false
var sent: Array[String] = []
## Every command that went, the whole test long; and the ones that went while nothing was being pressed.
var all_sent: Array[String] = []
var unpressed: Array[String] = []
var pressing: bool = false
var presses: int = 0
var playing: bool = true
var clock_now: float = 1000.0
var room: String = "100"
var events: Array[String] = []

var hud: Hud
var console: ConsolePanel
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var friends: FriendRules
var model: ActionModel
var notice: ActionNotice
var bar: TargetBar
var orders: OrderBar
var panel: SmartPanel
var strip: QuickStrip

func _initialize() -> void:
	call_deferred("run")

## The one way anything reaches MUME here. Outside a press it is the failure this test is for.
func record(text: String) -> bool:
	sent.append(text)
	Answers.enrol(text)
	all_sent.append(text)
	if not pressing:
		unpressed.append(text)
		failed = true
		push_error("sent without a press: %s" % text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	tell()

func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": room}))
	look()

func look() -> void:
	bar.refresh()
	orders.refresh()
	panel.refresh()
	strip.refresh()

## Time passes: the model's clock is moved on as the reason line does it, and every control looks again.
func pass_time(seconds: float) -> void:
	clock_now += seconds
	model.tick()
	look()

## A press: a click on a button. Only here may anything be sent.
func act(action: Callable) -> Array[String]:
	sent.clear()
	pressing = true
	presses += 1
	action.call()
	pressing = false
	look()
	return sent.duplicate()

func arm_assist() -> void:
	panel.arm_action("assist")
	look()

func click(button: Button) -> Array[String]:
	sent.clear()
	pressing = true
	presses += 1
	button.pressed.emit()
	pressing = false
	look()
	return sent.duplicate()

func right_click(control: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	control.gui_input.emit(event)
	look()

func large_text() -> String:
	var offer: Dictionary = strip.shown[0] if strip.visible else {}
	return "" if offer.is_empty() else str(offer["words"]) + (" — NOW" if bool(offer.get("lit", false)) and not panel.holds(offer) else "")

func alt_words() -> Array[String]:
	var found: Array[String] = []
	for index: int in range(1, QuickStrip.CELLS):
		if strip.visible and strip.cells[index].visible:
			found.append(str(strip.shown[index]["words"]))
	return found

func armed_words() -> Array[String]:
	var found: Array[String] = []
	for entry: Dictionary in model.armed():
		found.append(str(entry["words"]))
	return found

func cell_of(words: String) -> Button:
	for index: int in range(QuickStrip.CELLS):
		if str(strip.shown[index].get("words", "")) == words:
			return strip.cells[index]
	check(false, "%s stands in no cell: %s %s" % [words, large_text(), alt_words()])
	return strip.cells[0]

func toggle(words: String) -> Array[String]:
	sent.clear()
	right_click(cell_of(words))
	return sent.duplicate()

func outlined(cell: Button) -> bool:
	var style := cell.get_theme_stylebox("normal") as StyleBoxFlat
	return style != null and style.border_color == SmartPanel.WARM and style.get_border_width(SIDE_TOP) == 1

func armed_keys() -> Array[String]:
	var found: Array[String] = []
	for entry: Dictionary in model.armed():
		found.append(str(entry["key"]))
	return found

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	console = ConsolePanel.new()
	hud.attach(console, [])
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	vitals.sheet = sheet
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director]:
		hud.add_child(node)
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	director.group = group
	var now: Callable = func() -> float: return clock_now
	chars.clock = now
	director.targets.pick_clock = now
	friends = FriendRules.new()
	friends.load_rules()
	friends.set_side("free")
	director.friends = friends
	bar = hud.target
	orders = hud.orders
	panel = hud.smart
	strip = hud.strip
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	# The slots show the character's own skills in the game; here the placeholder list is given by hand.
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	model = ActionModel.new()
	model.clock = now
	model.report_path = test_path("armed_actions_reports.log")
	model.load_rules()
	model.armed_changed.connect(func(armed_key: String, why: String) -> void: events.append("%s:%s" % [armed_key, why]))
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	notice = hud.notice()
	notice.clock = now

func calm_room() -> void:
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally"},
		{"id": 7, "name": "an orc", "type": "npc"},
		{"id": 8, "name": "an orc", "type": "npc"},
	])
	say("Char.Vitals", {"hp": 100, "maxhp": 100, "mp": 100, "maxmp": 100, "mood": "normal", "position": "standing", "opponent": null,
		"ride": false, "bashed": false, "buffer": null})
	director.targets.select(-1)
	pass_time(3.0)

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Group.Set", [GANDALF, TESTER])
	calm_room()
	await settle(2)
	await the_assist()
	the_endings()
	the_cap_and_the_players()
	stand_and_flee()
	await the_other_ways_to_arm()
	await a_fight_with_three_armed()
	check(unpressed.is_empty() and all_sent.size() <= presses, "across the whole test the sender was called only inside a press: %d commands, %d presses, outside: %s"
		% [all_sent.size(), presses, unpressed])
	hud.queue_free()
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: armed actions are a highlight: armed, lit as — NOW when possible, sent only by the press; ended by time, room, target, cancel and a send by hand; three at most; never against players or friends")
	end_test(0)

func the_assist() -> void:
	check(large_text().is_empty() and alt_words() == ["Assist Gandalf"] and not bool(strip.shown[1]["now"])
		and is_equal_approx(strip.cells[1].modulate.a, SmartPanel.NOT_YET_ALPHA),
		"calm, the leader here: Assist Gandalf stands in the second cell, dim: %s" % [alt_words()])
	check(click(strip.cells[1]).is_empty() and notice.shown_text().contains("not yet"), "a press on it now sends nothing, and the line says why: '%s'" % notice.shown_text())
	check(toggle("Assist Gandalf").is_empty() and armed_keys() == ["assist|gandalf"] and outlined(strip.cells[1]) and strip.hint_of(1) == "Assist Gandalf · armed",
		"a right click arms it: outlined, nothing sent: %s '%s'" % [armed_words(), strip.hint_of(1)])
	check(click(strip.cells[1]).is_empty() and click(strip.cells[0]).is_empty(), "armed and not yet possible: a press still sends nothing")
	say("Room.Chars.Update", {"id": 8, "fighting": 21})
	say("Room.Chars.Update", {"id": 21, "fighting": 8})
	for frame: int in range(6):
		pass_time(0.1)
		await settle(1)
	check(all_sent.is_empty(), "the leader engages: nothing is sent: %s" % [all_sent])
	check(large_text() == "Assist Gandalf — NOW" and strip.hint_of(0) == "Assist Gandalf · NOW" and strip.cells[0].self_modulate != Color.WHITE
		and "assist|gandalf:lit" in events, "the first cell says '%s', lit and pulsing" % strip.hint_of(0))
	check(armed_words() == ["Assist Gandalf"], "and it stays armed until the press")
	pass_time(2.5)
	await settle(2)
	check(large_text() == "Assist Gandalf — NOW" and strip.cells[0].self_modulate == Color.WHITE and all_sent.is_empty(),
		"after two seconds the pulse is over; it still waits for the press, and nothing went")
	check(click(strip.cells[0]) == ["assist gandalf"] and model.armed().is_empty() and "assist|gandalf:sent" in events,
		"ONE press sends `assist gandalf`, and it is armed no more")
	check(click(strip.cells[0]).is_empty() and all_sent == ["assist gandalf"], "a second press while it waits sends nothing: %s" % [all_sent])
	Answers.answer(bar)
	calm_room()

func the_endings() -> void:
	toggle("Assist Gandalf")
	pass_time(55.5)
	check(armed_keys() == ["assist|gandalf"], "55 s: still armed")
	pass_time(5.0)
	check(model.armed().is_empty() and not outlined(cell_of("Assist Gandalf")) and events.back() == "assist|gandalf:time", "after 60 s it is armed no more: %s" % events.back())
	toggle("Assist Gandalf")
	room = "101"
	tell()
	check(model.armed().is_empty() and events.back() == "assist|gandalf:room", "a room change ends it: %s" % events.back())
	toggle("Assist Gandalf")
	check(armed_keys() == ["assist|gandalf"], "armed again in the new room")
	say("Room.Chars.Remove", 21)
	check(model.armed().is_empty() and events.back() == "assist|gandalf:gone", "its target leaving ends it: %s" % events.back())
	calm_room()
	toggle("Assist Gandalf")
	check(toggle("Assist Gandalf").is_empty() and model.armed().is_empty() and events.back() == "assist|gandalf:cancel", "a second right click cancels it, and sends nothing")
	toggle("Assist Gandalf")
	say("Room.Chars.Update", {"id": 21, "fighting": 8})
	check(large_text() == "Assist Gandalf — NOW", "lit again")
	check(act(bar.press_assist) == ["assist gandalf"] and model.armed().is_empty() and events.back() == "assist|gandalf:sent",
		"sent by the fight line's own Assist: armed no more")
	Answers.answer(bar)
	calm_room()

# -- Three at most; never against players or friends ----------------------------------------------------

func the_cap_and_the_players() -> void:
	say("Group.Set", [GANDALF, TESTER, WOLF])
	say("Room.Chars.Add", {"id": 41, "name": "a black wolf", "type": "npc", "labels": ["one"]})
	say("Room.Chars.Add", {"id": 50, "name": "*Grishnakh*", "type": "enemy"})
	director.targets.select(7)
	pass_time(3.0)
	check(panel.arm_action("assist") and panel.arm_action("fight") and panel.arm_action("order.assist") and model.armed().size() == 3,
		"three armed: %s" % [armed_words()])
	check(armed_words() == ["Assist Gandalf", "Bash Orc", "Order assist"], "each by its name: %s" % [armed_words()])
	director.targets.select(8)
	pass_time(3.0)
	check(not panel.arm_action("fight") and model.armed().size() == 3 and notice.shown_text().ends_with(ActionModel.ARMED_FULL),
		"a fourth is refused: '%s'" % notice.shown_text())
	panel.cancel("fight|7")
	# Never against a player.
	director.targets.select(50)
	pass_time(3.0)
	var at_player: Dictionary = {}
	for offer: Dictionary in panel.offers:
		if str(offer["do"]) == "fight":
			at_player = offer
	check(str((at_player.get("about", {}) as Dictionary).get("kind", "")) == "player" and model.arm(at_player) == ActionModel.NEVER_PLAYERS
		and not panel.arm_action("fight") and model.armed().size() == 2 and notice.shown_text().ends_with(ActionModel.NEVER_PLAYERS),
		"the fight action at a player cannot be armed: '%s'" % notice.shown_text())
	# Nor against a friend.
	director.targets.select(21)
	pass_time(3.0)
	# Since 2026-10-02 the fight action at a friend is not among the offers at all (the user's inn: "Bash Innkeeper..."
	# beside "Do not anger: Innkeeper"), so there is nothing to arm; the model's own refusal stands for an offer
	# made by hand.
	var at_friend: Array[String] = []
	for offer: Dictionary in panel.offers:
		if str(offer["do"]) == "fight":
			at_friend.append(str(offer["words"]))
	check(at_friend.is_empty() and not panel.arm_action("fight") and model.armed().size() == 2,
		"nor at a friend: the fight action is not offered, and nothing arms it: %s" % [at_friend])
	check(model.arm({"arm_key": "fight|21", "row": "fight", "do": "fight", "words": "Bash Gandalf", "name": "gandalf", "figure": 21,
		"aggressive": true, "victim": true, "about": {"kind": "ally", "friend": true}}) == ActionModel.NEVER_FRIENDS and model.armed().size() == 2,
		"and an offer made by hand is refused by the model")
	director.targets.select(-1)
	pass_time(3.0)
	# The armed assist is not lit while the leader's opponent is a player.
	say("Room.Chars.Update", {"id": 21, "fighting": 50})
	say("Room.Chars.Update", {"id": 50, "fighting": 21})
	check(armed_keys().has("assist|gandalf") and not bool(panel.shown_large.get("lit", false)) and not large_text().contains("NOW")
		and large_text() == "Assist Gandalf", "the leader fights a player: the armed assist is not lit ('%s': his own to press)" % large_text())
	var held: Dictionary = {}
	for offer: Dictionary in panel.offers:
		if str(offer["row"]) == "assist":
			held = offer
	check(bool(held.get("held_back", false)) and bool(held.get("armed", false)), "the model holds it back")
	# The same fight against a creature lights it.
	say("Room.Chars.Update", {"id": 50, "fighting": null})
	say("Room.Chars.Update", {"id": 21, "fighting": 8})
	say("Room.Chars.Update", {"id": 8, "fighting": 21})
	check(large_text() == "Assist Gandalf — NOW", "against a creature it is lit: '%s'" % large_text())
	# The followers' assist, armed: lit when the player fights a creature, never against a player.
	say("Char.Vitals", {"position": "fighting", "opponent": "Grishnakh"})
	say("Room.Chars.Update", {"id": 50, "fighting": "you"})
	pass_time(1.0)
	check(armed_keys().has("order.assist|") and not large_text().contains("NOW"), "fighting a player: the followers' assist is not lit: '%s'" % large_text())
	say("Room.Chars.Update", {"id": 50, "fighting": null})
	say("Room.Chars.Update", {"id": 7, "fighting": "you"})
	say("Char.Vitals", {"position": "fighting", "opponent": "an orc"})
	pass_time(1.0)
	check(large_text() == "Order assist — NOW" and all_sent.size() == 2, "fighting a creature: '%s', and nothing went" % large_text())
	check(click(strip.cells[0]) == ["order followers assist"] and not armed_keys().has("order.assist|"), "the press sends the order, once")
	Answers.answer(orders)
	for armed_key: String in armed_keys():
		panel.cancel(armed_key)
	say("Room.Chars.Update", {"id": 7, "fighting": null})
	say("Room.Chars.Remove", 50)
	say("Room.Chars.Remove", 41)
	say("Group.Set", [GANDALF, TESTER])
	calm_room()

# -- Stand, and Flee as a reminder ----------------------------------------------------------------------

func stand_and_flee() -> void:
	say("Char.Vitals", {"position": "sleeping", "hp": 60})
	pass_time(1.0)
	check(large_text().is_empty() and alt_words() == ["Wake", "Stand"] and not bool(strip.shown[2]["now"]),
		"asleep: Wake in the second cell, Stand not yet: %s" % [alt_words()])
	check(toggle("Stand").is_empty() and armed_keys() == ["stand|"], "Stand armed")
	check(click(strip.cells[1]) == ["wake"], "Wake pressed")
	say("Char.Vitals", {"position": "sitting"})
	pass_time(0.5)
	check(large_text() == "Stand — NOW" and all_sent.back() == "wake", "woken and sitting: '%s', and nothing went by itself" % large_text())
	check(click(strip.cells[0]) == ["stand"] and model.armed().is_empty(), "the press sends `stand`")
	say("Char.Vitals", {"position": "standing", "hp": 100})
	pass_time(6.0)
	# Flee, armed in a fight: a reminder at the wimpy.
	say("MMapper.Char.Stat", {"wimpy": 30})
	say("Room.Chars.Update", {"id": 7, "fighting": "you"})
	say("Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine"})
	director.targets.select(7)
	pass_time(3.0)
	check(large_text() == "Bash Orc" and alt_words() == ["Flee", "Rescue Gandalf"],
		"fighting: Flee beside the fight action, and Rescue Gandalf not yet: %s" % [alt_words()])
	var before: int = all_sent.size()
	check(toggle("Flee").is_empty() and armed_keys() == ["flee|"] and outlined(cell_of("Flee")), "Flee armed: %s" % [armed_words()])
	say("Char.Vitals", {"hp": 20})
	pass_time(0.5)
	check(large_text() == "Flee — NOW" and all_sent.size() == before, "at the wimpy: '%s', and nothing was sent" % large_text())
	check(click(strip.cells[0]) == ["flee"] and model.armed().is_empty(), "the press flees")
	say("Char.Vitals", {"hp": 100})
	say("Room.Chars.Update", {"id": 7, "fighting": null})
	calm_room()

# -- The other ways to arm ------------------------------------------------------------------------------

func the_other_ways_to_arm() -> void:
	arm_assist()
	check(armed_keys() == ["assist|gandalf"] and all_sent.size() <= presses, "a right click on the band's Assist, not possible now, arms it")
	check(not panel.arm_action("assist") and notice.shown_text().ends_with(ActionModel.ARMED_ALREADY), "not twice: '%s'" % notice.shown_text())
	panel.cancel("assist|gandalf")
	# Possible now: there is nothing to arm.
	say("Room.Chars.Update", {"id": 21, "fighting": 8})
	arm_assist()
	check(model.armed().is_empty() and large_text() == "Assist Gandalf", "an action that is possible now is not armed: it is in the first cell")
	calm_room()

# -- A whole fight with three armed ---------------------------------------------------------------------

func a_fight_with_three_armed() -> void:
	say("Group.Set", [GANDALF, TESTER, WOLF])
	say("Room.Chars.Add", {"id": 41, "name": "a black wolf", "type": "npc", "labels": ["one"]})
	director.targets.select(7)
	pass_time(3.0)
	panel.arm_action("assist")
	panel.arm_action("fight")
	panel.arm_action("order.assist")
	check(model.armed().size() == 3, "three armed before the fight")
	var before: int = all_sent.size()
	var lit: PackedStringArray = []
	for step: Array in [
		["Room.Chars.Update", {"id": 8, "fighting": 21}],
		["Room.Chars.Update", {"id": 21, "fighting": 8}],
		["Room.Chars.Update", {"id": 7, "fighting": "you"}],
		["Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine"}],
		["Char.Vitals", {"bashed": true}],
		["Char.Vitals", {"bashed": false, "position": "sitting"}],
		["Char.Vitals", {"position": "fighting", "buffer": "Gandalf", "buffer-hits": "bad"}],
		["Group.Update", {"id": 2, "hp": 5}],
		["Char.Vitals", {"hp": 20}],
		["Char.Vitals", {"hp": 100, "position": "standing", "opponent": null, "buffer": null}],
		["Room.Chars.Update", {"id": 7, "fighting": null}],
	]:
		say(str(step[0]), step[1])
		model.heard("An orc sends you sprawling with a powerful bash.")
		model.heard("Your head stops stinging.")
		pass_time(0.6)
		await settle(2)
		if large_text().contains("NOW") and not large_text() in lit:
			lit.append(large_text())
	check(all_sent.size() == before, "a whole fight with three armed: nothing was sent: %s" % [all_sent.slice(before)])
	check(lit.size() >= 2, "and the armed actions were lit as their moments came: %s" % [lit])
