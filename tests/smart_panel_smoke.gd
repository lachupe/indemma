# tier: fast
extends "res://tests/test_support.gd"

const Answers = preload("res://tests/command_answer_support.gd")
const TESTER: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100}
const GANDALF: Dictionary = {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "leader": true}
const BASH_LINE: String = "An orc sends you sprawling with a powerful bash."

var failed: bool = false
var sent: Array[String] = []
var playing: bool = true
var clock_now: float = 1000.0
var room: String = "100"

var hud: Hud
var console: ConsolePanel
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var model: ActionModel
var notice: ActionNotice
var bar: TargetBar
var orders: OrderBar
var panel: SmartPanel
var strip: QuickStrip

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
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": room}))
	look()

func look() -> void:
	bar.refresh()
	orders.refresh()
	panel.refresh()
	strip.refresh()

func act(action: Callable) -> Array[String]:
	sent.clear()
	action.call()
	look()
	return sent.duplicate()

func arm_assist() -> void:
	panel.arm_action("assist")
	look()

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	look()
	return sent.duplicate()

func large_text() -> String:
	return str(strip.shown[0].get("words", "")) if strip.visible else ""

func large_why() -> String:
	return str(strip.shown[0].get("why", "")) if strip.visible else ""

func waiting_cell() -> bool:
	return is_equal_approx(strip.cells[0].modulate.a, HudStyle.HELD_ALPHA)

func alt_words() -> Array[String]:
	var found: Array[String] = []
	for index: int in range(1, QuickStrip.CELLS):
		if strip.visible and strip.cells[index].visible:
			found.append(str(strip.shown[index]["words"]))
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
	bar = hud.target
	orders = hud.orders
	panel = hud.smart
	strip = hud.strip
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	model = ActionModel.new()
	model.clock = now
	model.report_path = test_path("smart_panel_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	hud.group.watch(group)
	hud.group.send = record
	notice = hud.notice()
	notice.clock = now

func run() -> void:
	root.size = Vector2i(1600, 900)
	the_ranking()
	build()
	await settle(3)
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mood": "normal", "position": "standing", "opponent": null, "ride": false})
	await settle(2)
	the_switch()
	the_flat_state()
	the_beckon()
	await the_chain()
	the_fight_action()
	the_rescue()
	the_wimpy()
	the_bash()
	await the_key()
	await nothing_by_itself()
	await the_assist_offer()
	hud.queue_free()
	await settle(3)
	await the_menu()
	if failed:
		end_test(1)
		return
	print("PASS: the smart panel: its switch, every row of the ranking, the flat state, one command a click, the wait, Wake then Stand then Assist, the exact target, the friends' block, Rescue, Flee at the wimpy, Bashed, the press functions, nothing without a press")
	end_test(0)

func top(lone: ActionModel, parts: Dictionary, context: Dictionary = {}) -> Array[String]:
	lone.update(ActionFacts.from(parts))
	var chosen: Dictionary = lone.choose(lone.ranked(null, context))
	var found: Array[String] = [str(chosen["large"]["words"])]
	for offer: Dictionary in chosen["alts"]:
		found.append(str(offer["words"]))
	return found

func the_ranking() -> void:
	var lone := ActionModel.new()
	lone.clock = func() -> float: return clock_now
	check(lone.load_rules() and lone.load_ranking() and lone.ranking.size() >= 12, "the ranking is read from data/ui/smart_panel.json: %d rows" % lone.ranking.size())
	var ids: PackedStringArray = []
	for row: Dictionary in lone.ranking:
		ids.append(str(row["id"]))
	var order: PackedStringArray = ["helpless", "spellbound", "wake", "bashed", "stand", "flee", "rescue", "assist", "fight", "calm.wake", "calm.stand", "calm.ride", "calm.rest"]
	var places: Array[int] = []
	for id: String in order:
		places.append(ids.find(id))
	var sorted: Array[int] = places.duplicate()
	sorted.sort()
	check(not -1 in places and places == sorted, "the rows stand in the sketch's order, row 9 (dismount) and row 11 (places) left out: %s" % [ids])
	check(not "dismount" in ids and (JSON.parse_string(FileAccess.get_file_as_string(ActionModel.RANKING_PATH)) as Dictionary)["left_out"].has("dismount"),
		"no Dismount offer in a fight, and the file says why")
	var rescue: Dictionary = {"rescue_ready": true, "rescue_here": true, "rescue_title": "Gandalf", "rescue_name": "Gandalf",
		"rescue_why": "wounded · fought by Orc", "about": {"rescue": {"kind": "ally", "attacked": true}}}
	var assist: Dictionary = {"assist_ready": true, "assist_here": true, "assist_title": "Gandalf", "assist_name": "Gandalf",
		"assist_why": "fighting Orc", "about": {"assist": {"kind": "ally", "fighting": true}}}
	var fight: Dictionary = {"fight_ready": true, "fight_action": "bash", "fight_words": "Bash Orc", "fight_why": "bash 2.orc",
		"fight_figure": 8, "about": {"fight": {"kind": "creature", "id": 8, "engaged": true, "opponent": true}}}
	var fighting: Dictionary = {"position": "fighting", "opponent": "an orc", "hp": 90, "wimpy": 30}
	for position: String in ["stunned", "incapacitated", "dying", "dead"]:
		var helpless: Array[String] = top(lone, {"vitals": {"position": position}})
		check(helpless[0] == position.capitalize(), "1: %s says only the state: %s" % [position, helpless])
	check(top(lone, {"vitals": {"position": "sleeping", "slept": true}, "room": {"ally_fighting": true}})[0] == "Spell-bound",
		"2: asleep by a spell: Spell-bound, no Wake")
	check(top(lone, {"vitals": {"position": "sleeping"}, "room": {"ally_fighting": true}})[0] == "Wake", "3: asleep, the group fights: Wake")
	check(top(lone, {"vitals": {"position": "sleeping"}, "room": {"pinned": true}})[0] == "Wake", "3: asleep, attacked: Wake")
	var bashed: Array[String] = top(lone, {"vitals": {"position": "sitting", "bashed": true, "hp": 10, "wimpy": 30, "opponent": "an orc"}, "room": {"pinned": true}}, fight)
	check(bashed[0] == "Bashed", "4: bashed comes before Stand and Flee: %s" % [bashed])
	check(top(lone, {"vitals": {"position": "resting"}, "room": {"ally_fighting": true}})[0] == "Stand", "5: resting, the group fights: Stand")
	check(top(lone, {"vitals": {"position": "sitting"}, "room": {"enemy_here": true}})[0] == "Stand", "5: sitting, an enemy player here: Stand")
	var both: Dictionary = rescue.duplicate(true)
	both.merge(fight)
	(both["about"] as Dictionary).merge(fight["about"])
	var wimpy: Array[String] = top(lone, {"vitals": {"position": "fighting", "opponent": "an orc", "hp": 20, "wimpy": 30}, "room": {"pinned": true}}, both)
	check(wimpy == ["Flee", "Rescue Gandalf", "Bash Orc"], "6: at the wimpy Flee is large, Rescue and the fight action beside it: %s" % [wimpy])
	check(top(lone, {"vitals": {"position": "fighting", "opponent": "an orc", "hp": 20, "wimpy": 30, "mood": "berserk"}}, fight)[0] == "Bash Orc",
		"6: not while berserk")
	var saved: Array[String] = top(lone, {"vitals": fighting}, both)
	check(saved == ["Rescue Gandalf", "Flee", "Bash Orc"], "7: fighting, the ally wounded: Rescue, with Flee and the fight action: %s" % [saved])
	var helped: Array[String] = top(lone, {"vitals": {"position": "standing", "opponent": null}, "room": {"ally_fighting": true}}, assist)
	check(helped[0] == "Assist Gandalf" and helped[1] == "Flee", "8: standing, the leader fighting: Assist, Flee beside it: %s" % [helped])
	check(top(lone, {"vitals": {"position": "resting", "opponent": null}, "room": {"ally_fighting": true}}, assist)[0] == "Stand",
		"8: not while resting: Stand comes first")
	var blows: Array[String] = top(lone, {"vitals": fighting}, fight)
	check(blows == ["Bash Orc", "Flee"], "10: fighting, nothing above: the fight action, Flee beside it: %s" % [blows])
	var full: Dictionary = {"hp": 100, "maxhp": 100, "mp": 100, "maxmp": 100, "opponent": null, "ride": false}
	var asleep: Dictionary = full.merged({"position": "sleeping"}, true)
	check(top(lone, {"vitals": asleep})[0] == "Wake", "12: asleep and rested: Wake")
	check(top(lone, {"vitals": full.merged({"position": "resting"}, true)})[0] == "Stand", "12: resting and rested: Stand")
	var led: Dictionary = {"vitals": full.merged({"position": "standing"}, true), "followers": [{"kind": "mount", "here": true, "state": "following"}]}
	check(top(lone, led) == ["Standing · nothing to do", "Ride"], "12: the mount following and here: Ride beside the flat state, never large: %s" % [top(lone, led)])
	var inside: Dictionary = led.merged({"place": {"flags": ["indoors"]}})
	check(top(lone, inside) == ["Standing · nothing to do"], "12: not indoors: %s" % [top(lone, inside)])
	var stable: ActionFacts = ActionFacts.from(inside)
	stable.take_riding("RIDABLE", {})
	lone.update(stable)
	check(lone.ranked().any(func(offer: Dictionary) -> bool: return str(offer["do"]) == "ride"), "12: indoors where the map says the room takes mounts: Ride")
	var barred: ActionFacts = ActionFacts.from(led)
	barred.take_riding("NOT_RIDABLE", {})
	lone.update(barred)
	check("noride" in barred.place and not lone.ranked().any(func(offer: Dictionary) -> bool: return str(offer["do"]) == "ride"),
		"12: not where the map says the room takes none")
	check(top(lone, {"vitals": full.merged({"position": "resting"}, true), "followers": [{"kind": "mount", "here": true, "state": "following"}]}) == ["Stand"],
		"12: not while resting: %s" % [top(lone, {"vitals": full.merged({"position": "resting"}, true), "followers": [{"kind": "mount", "here": true, "state": "following"}]})])
	check(top(lone, {"vitals": full.merged({"position": "standing"}, true), "followers": [{"kind": "mount", "here": false, "state": "following"}]}) == ["Standing · nothing to do"],
		"12: not with the mount elsewhere")
	for spared: Dictionary in [{"kind": "creature", "id": 9, "anger": true, "title": "Innkeeper"}, {"kind": "ally", "id": 2, "friend": true, "title": "Gandalf"}]:
		var at: Dictionary = {"fight_ready": true, "fight_aimed": true, "fight_action": "bash", "fight_words": "Bash " + str(spared["title"]),
			"fight_why": "bash", "fight_figure": int(spared["id"]), "about": {"fight": spared}}
		for vitals_now: Dictionary in [fighting, full.merged({"position": "standing"}, true)]:
			lone.update(ActionFacts.from({"vitals": vitals_now}))
			var offered: Array[Dictionary] = lone.ranked(null, at)
			var chosen: Dictionary = lone.choose(offered)
			check(not offered.any(func(offer: Dictionary) -> bool: return str(offer["do"]) == "fight") and str(chosen["large"]["do"]) != "fight",
				"no attack on %s is offered, %s: %s" % [spared["title"], "fighting" if vitals_now == fighting else "calm", offered.map(func(offer: Dictionary) -> String: return str(offer["words"]))])
	var worn: Dictionary = {"hp": 40, "maxhp": 100, "mp": 100, "maxmp": 100, "opponent": null, "ride": false, "position": "standing"}
	check(top(lone, {"vitals": worn})[0] == "Rest", "12: tired, no enemy near: Rest")
	check(top(lone, {"vitals": worn, "room": {"enemy_here": true}})[0] == "Standing · nothing to do", "12: not with an enemy player in the room")
	var weary: Array[String] = top(lone, {"vitals": worn.merged({"position": "sleeping"}, true)})
	check(weary == ["Asleep · nothing to do", "Wake", "Stand"], "asleep and not rested: flat, Wake beside it, Stand not yet: %s" % [weary])
	check(top(lone, {"vitals": full.merged({"position": "standing"}, true)}) == ["Standing · nothing to do"], "13: otherwise flat: the state's words")
	check(top(lone, {"vitals": full.merged({"position": "standing", "ride": true}, true)})[0] == "Riding · nothing to do", "13: riding says so")
	lone.update(ActionFacts.from({"vitals": {"position": "sitting", "opponent": null}, "room": {"ally_fighting": true}}))
	var rows: PackedStringArray = []
	for offer: Dictionary in lone.ranked(null, assist):
		if bool(offer["now"]):
			rows.append(str(offer["row"]))
	check("stand" in rows and not "assist" in rows, "an action a checked rule blocks now is not offered: %s" % [rows])

func the_beckon() -> void:
	say("Group.Set", [TESTER])
	say("Room.Chars.Set", [{"id": 31, "name": "Gandalf", "type": "npc", "position": "standing"}])
	clock_now += 2.0
	sent.clear()
	group.following.beckon("Gandalf")
	look()
	check(not panel.shown_large.is_empty() and str(panel.shown_large["words"]) == "Follow Gandalf",
		"a beckon offers Follow large: %s" % [panel.shown_large])
	check(panel.press_large() and sent == ["follow gandalf"], "and a press sends `follow gandalf`: %s" % [sent])
	say("MMapper.Char.Followers", {"followers": [], "following": "Gandalf"})
	clock_now += 8.0
	look()
	check(panel.offers.all(func(offer: Dictionary) -> bool: return str(offer["do"]) != "follow"), "once followed, no Follow: %s" % [panel.offers])
	say("MMapper.Char.Followers", {"followers": [], "following": null})
	clock_now += 2.0
	look()
	check(panel.offers.all(func(offer: Dictionary) -> bool: return str(offer["do"]) != "follow"), "and stopping does not bring the old beckon back: %s" % [panel.offers])
	group.following.beckon("Gandalf")
	say("Room.Chars.Set", [])
	say("Room.Chars.Set", [{"id": 31, "name": "Gandalf", "type": "npc", "position": "standing"}])
	clock_now += 2.0
	look()
	check(panel.offers.all(func(offer: Dictionary) -> bool: return str(offer["do"]) != "follow"), "an ignored beckon is over once the beckoner has left: %s" % [panel.offers])
	say("Room.Chars.Set", [])

func the_switch() -> void:
	check(hud.quick_actions_shown() and panel.wanted and strip.visible and not panel.offers.is_empty(), "the quick actions switched on: ranked, and shown in the strip")
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Set", [{"id": 21, "name": "*Gandalf*", "type": "ally"}])
	clock_now += 2.0
	look()
	arm_assist()
	check(model.armed().size() == 1, "on: a right click on the band's Assist, not possible now, arms it")
	hud.set_quick_actions_shown(false)
	look()
	check(not panel.wanted and not strip.visible and panel.offers.is_empty() and model.armed().is_empty(), "switched off: nothing is ranked, and nothing stays armed")
	arm_assist()
	check(model.armed().is_empty() and not panel.arm_action("assist") and sent.is_empty(), "off: the right click arms nothing, and nothing was sent")
	hud.set_quick_actions_shown(true)
	say("Group.Set", [TESTER])
	say("Room.Chars.Set", [])
	check(strip.visible and not panel.offers.is_empty(), "on again it is back")

func the_menu() -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle(4)
	var entry: MenuRegistry.Entry = app.hud.menu.registry.find(&"view.quick_actions")
	check(entry != null and app.hud.quick_actions_shown() and app.hud.smart.wanted, "View › Quick actions is ticked before any settings are read")
	if entry != null:
		entry.action.call()
		check(not app.hud.quick_actions_shown() and not app.hud.smart.wanted, "unticked: nothing is ranked")
		entry.action.call()
		check(app.hud.quick_actions_shown() and app.hud.smart.wanted, "ticked again they are at work")
	app.queue_free()
	await settle(2)

func the_flat_state() -> void:
	check(hud.smart == panel and panel.model == model and strip.panel == panel, "the ranking is the strip's, bound to the one model")
	check(bool(panel.shown_large.get("flat", false)) and str(panel.shown_large["words"]) == "Standing · nothing to do" and strip.shown[0].is_empty()
		and alt_words() == ["Rest"], "nothing urgent: the first cell is empty, Rest beside it: %s" % [alt_words()])
	check(click(strip.cells[0]).is_empty() and panel.sends == 0 and panel.made == null, "and a press there does nothing")
	playing = false
	look()
	check(not strip.visible and panel.offers.is_empty(), "out of the game nothing is offered")
	playing = true
	look()
	check(strip.visible, "and back with the character")

func the_chain() -> void:
	var sent_before: int = panel.sends
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally", "fighting": 8},
		{"id": 7, "name": "an orc", "type": "npc"},
		{"id": 8, "name": "an orc", "type": "npc", "fighting": 21},
	])
	say("Char.Vitals", {"position": "sleeping"})
	clock_now += 2.0
	look()
	await settle(2)
	check(large_text() == "Wake" and large_why() == "a fight in the room" and is_equal_approx(strip.cells[0].modulate.a, 1.0),
		"asleep while the group fights: Wake, large and lit, with why: '%s' · '%s'" % [large_text(), large_why()])
	check(click(strip.cells[0]) == ["wake"], "a click sends `wake`, once")
	check(large_text() == "Wake" and waiting_cell() and panel.made.waits(),
		"while it waits the cell fades: '%s'" % large_text())
	var mashed: Array[String] = []
	for press: int in range(5):
		clock_now += 0.1
		mashed.append_array(click(strip.cells[0]))
	check(mashed.is_empty() and panel.sends == sent_before + 1, "clicks while it waits do nothing: %s" % [mashed])
	Answers.answer(strip)
	say("Char.Vitals", {"position": "sitting"})
	check(not panel.made.waits() and large_text() == "Stand", "MUME answers (sitting): the ranking is taken afresh: '%s'" % large_text())
	check(click(strip.cells[0]) == ["stand"] and waiting_cell(), "the next click sends `stand`")
	Answers.answer(strip)
	say("Char.Vitals", {"position": "standing"})
	check(large_text() == "Assist Gandalf" and large_why() == "fighting Orc", "standing, the leader fighting: '%s' · '%s'" % [large_text(), large_why()])
	check(alt_words().has("Flee"), "Flee stands beside it: %s" % [alt_words()])
	check(click(strip.cells[0]) == ["assist gandalf"] and bar.waiting("assist") and panel.made.waits(),
		"the next click sends `assist gandalf`, through the fight line's own wait")
	check(click(strip.cells[0]).is_empty() and act(bar.press_assist).is_empty(), "one wait: neither the panel nor the Assist button sends again")
	Answers.answer(strip)
	say("Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine"})
	check(not bar.waiting("assist") and not panel.made.waits() and panel.sends == sent_before + 3, "MUME answers (an opponent): three clicks, three commands")

func the_assist_offer() -> void:
	var member: Dictionary = {"id": 3, "name": "Kwarin", "type": "ally", "mapid": 100, "hp": 90, "maxhp": 100}
	var fox: Dictionary = {"id": 24, "name": "a brown fox", "type": "npc", "fighting": 12}
	var friend: Dictionary = {"id": 12, "name": "Kwarin", "type": "ally", "fighting": 24}
	var assist: Button = bar.find_child("Assist", true, false) as Button
	check(assist != null, "the fight bar has an Assist button")
	if assist == null:
		return
	for riding: bool in [false, true]:
		var how: String = "riding" if riding else "standing"
		for actions: bool in [true, false]:
			hud.set_quick_actions_shown(actions)
			say("Char.Vitals", {"position": "standing", "opponent": null, "ride": riding, "bashed": false})
			say("Group.Set", [GANDALF, TESTER, member])
			say("Room.Chars.Set", [{"id": 12, "name": "Kwarin", "type": "ally"}, {"id": 24, "name": "a brown fox", "type": "npc"}])
			clock_now += 10.0
			Answers.answer(bar)
			look()
			check(not assist.visible, "%s, nobody fights: no Assist" % how)
			say("Room.Chars.Set", [friend, fox])
			look()
			check(bar.visible and assist.visible and assist.text == "Assist Kwarin",
				"%s, quick actions %s, a member fights: the fight bar offers it: '%s'" % [how, "on" if actions else "off", assist.text])
			if actions:
				check(large_text() == "Assist Kwarin", "%s: the quick actions offer it too: '%s'" % [how, large_text()])
			check(click(assist) == ["assist kwarin"] and assist.disabled and click(assist).is_empty(), "%s: one press, one `assist kwarin`" % how)
	Answers.answer(bar)
	say("Room.Chars.Set", [friend, {"id": 24, "name": "*an elf*", "type": "enemy", "fighting": 12}])
	look()
	check(not assist.visible, "the member fights a player: no Assist is offered")
	say("Room.Chars.Set", [{"id": 12, "name": "Kwarin", "type": "ally", "fighting": "*an elf*"}])
	look()
	check(not assist.visible, "the member fights a starred name MUME lists no id for: no Assist")
	say("Room.Chars.Set", [{"id": 12, "name": "Kwarin", "type": "ally", "fighting": "an elf"}, {"id": 31, "name": "an elf", "type": "enemy"}])
	look()
	check(not assist.visible, "the member fights a listed player by name: no Assist")
	say("Room.Chars.Set", [{"id": 12, "name": "Kwarin", "type": "ally", "fighting": "a wolf"}])
	look()
	check(assist.visible, "the member fights an unlisted creature: Assist is offered")
	say("Room.Chars.Set", [{"id": 30, "name": "a stranger", "type": "ally", "fighting": 24}, fox])
	look()
	check(not assist.visible, "a stranger's fight is not offered on the bar")
	say("Room.Chars.Set", [friend, fox])
	say("Char.Vitals", {"position": "fighting", "opponent": "a brown fox"})
	look()
	check(not assist.visible, "the player fights: no Assist")
	say("Char.Vitals", {"position": "standing", "opponent": null, "ride": false})
	hud.set_quick_actions_shown(true)

func the_fight_action() -> void:
	director.targets.select(8)
	clock_now += 2.0
	look()
	check(large_text() == "Bash Orc" and large_why() == "bash 2.orc", "fighting: slot 1 at the exact target: '%s' · '%s'" % [large_text(), large_why()])
	check(click(strip.cells[0]) == ["bash 2.orc"], "a click sends the slot's command with the exact words")
	check(click(strip.cells[0]) == ["bash 2.orc"], "and again: a skill's press always goes")
	Answers.answer(strip)
	clock_now += 1.5
	look()
	director.targets.select(21)
	clock_now += 2.0
	look()
	var at_friend: Array[String] = []
	for offer: Dictionary in panel.offers:
		if str(offer["do"]) == "fight":
			at_friend.append(str(offer["words"]))
	check(at_friend.is_empty() and large_text().is_empty() and bool(panel.shown_large.get("flat", false)) and not alt_words().any(func(words: String) -> bool: return words.begins_with("Bash")),
		"a friend picked: no attack on him is offered, large or beside: '%s' %s %s" % [large_text(), alt_words(), at_friend])
	var mashed: Array[String] = []
	for press: int in range(6):
		clock_now += 0.1
		mashed.append_array(click(strip.cells[0]))
	check(mashed.is_empty(), "mashing the first cell sends nothing: %s" % [mashed])
	director.targets.select(8)
	clock_now += 3.0
	look()

func the_rescue() -> void:
	say("Char.Vitals", {"buffer": "Gandalf", "buffer-hits": "wounded"})
	check(large_text() == "Rescue Gandalf" and large_why() == "wounded · fought by Orc",
		"the orc is on Gandalf, wounded: '%s' · '%s'" % [large_text(), large_why()])
	check(alt_words() == ["Flee", "Bash Orc"], "Flee and the fight action beside it: %s" % [alt_words()])
	check(click(strip.cells[0]) == ["rescue gandalf"] and bar.waiting("rescue") and panel.made.waits(), "a click sends `rescue gandalf`, and the cell waits")
	check(click(strip.cells[0]).is_empty() and click(strip.cells[0]).is_empty(), "clicks while it waits do nothing")
	check(click(strip.cells[2]) == ["bash 2.orc"], "an alternative is its own action: one command")
	Answers.answer(hud)
	clock_now += 1.5
	say("Char.Vitals", {"buffer": "you", "buffer-hits": "fine"})
	say("Room.Chars.Update", {"id": 8, "fighting": "you"})
	check(not bar.waiting("rescue") and large_text() == "Bash Orc", "MUME answers (the orc is on the player): the fight action again: '%s'" % large_text())

func the_wimpy() -> void:
	say("MMapper.Char.Stat", {"wimpy": 30})
	say("Char.Vitals", {"hp": 20})
	check(model.current_facts().at_wimpy == ActionFacts.YES and large_text() == "Flee" and large_why() == "at the wimpy",
		"at the wimpy: Flee is the first cell: '%s' · '%s'" % [large_text(), large_why()])
	check(click(strip.cells[0]) == ["flee"] and panel.made.waits(), "a click sends `flee`, once")
	check(click(strip.cells[0]) == ["flee"], "and again: Flee is never held")
	check(click(bar.flee) == ["flee"] and click(bar.flee) == ["flee"],
		"Flee keeps its own button, which sends every press")
	clock_now += 2.0
	look()
	check(large_text() == "Flee", "still at the wimpy after the wait: Flee again")

func the_bash() -> void:
	say("Char.Vitals", {"bashed": true})
	check(large_text() == "Bashed", "bashed by Char.Vitals alone: no seconds known: '%s'" % large_text())
	model.heard(BASH_LINE)
	clock_now += 0.2
	look()
	check(large_text() == "Bashed · 7 s" and large_why().contains("Flee"), "MUME's line gives the seconds: '%s' · '%s'" % [large_text(), large_why()])
	check(click(strip.cells[0]) == ["flee"], "pinned and at the wimpy: a click sends Flee, which MUME holds")
	check(click(strip.cells[0]) == ["flee"], "and every press goes")
	clock_now += 2.0
	say("Char.Vitals", {"hp": 80})
	check(large_text() == "Bashed · 5 s" and large_why() == "wait it out", "the seconds count down: '%s' · '%s'" % [large_text(), large_why()])
	check(click(strip.cells[0]).is_empty(), "not at the wimpy: the click sends nothing")
	say("Char.Vitals", {"bashed": false})
	model.heard("Your head stops stinging.")
	look()
	check(large_text() == "Bash Orc", "the bash over: the fight action again")

func the_key() -> void:
	clock_now += 2.0
	look()
	sent.clear()
	var by_press: bool = panel.press_large()
	var by_call: Array[String] = sent.duplicate()
	clock_now += 2.0
	look()
	var by_click: Array[String] = click(strip.cells[0])
	check(by_press and by_call == ["bash 2.orc"] and by_call == by_click, "press_large() does what the click does: %s, %s" % [by_call, by_click])
	clock_now += 2.0
	look()
	sent.clear()
	var alt_text: String = alt_words()[0]
	panel.press_alt(0)
	var alt_call: Array[String] = sent.duplicate()
	check(alt_call == ["flee"] and alt_text == "Flee", "press_alt(0) is the first alternative: %s" % [alt_call])
	clock_now += 2.0
	look()
	var before: int = panel.sends
	hud.set_quick_actions_shown(false)
	look()
	sent.clear()
	check(not panel.press_large() and not panel.press_alt(0) and panel.sends == before and sent.is_empty(),
		"switched off: press_large() and press_alt() send nothing")
	check(not strip.visible, "and the strip is out of sight")
	hud.set_quick_actions_shown(true)
	clock_now += 2.0
	look()
	sent.clear()
	check(strip.visible and panel.press_large() and sent == by_call, "switched on again the press does its work: %s" % [sent])
	clock_now += 2.0
	look()
	playing = false
	sent.clear()
	panel.press_large()
	check(sent.is_empty(), "out of the game the press sends nothing")
	playing = true
	look()

func nothing_by_itself() -> void:
	sent.clear()
	var before: int = panel.sends
	var seen: PackedStringArray = []
	for step: Array in [
		["Char.Vitals", {"position": "standing", "opponent": null, "hp": 90, "buffer": null}],
		["Room.Chars.Update", {"id": 8, "fighting": 21}],
		["Char.Vitals", {"position": "sleeping"}],
		["Char.Vitals", {"position": "sitting"}],
		["Char.Vitals", {"position": "standing"}],
		["Room.Chars.Update", {"id": 8, "fighting": "you"}],
		["Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine"}],
		["Char.Vitals", {"buffer": "Gandalf", "buffer-hits": "bad"}],
		["Group.Update", {"id": 2, "hp": 5}],
		["Char.Vitals", {"bashed": true, "hp": 20}],
		["Char.Vitals", {"bashed": false, "position": "sitting"}],
		["Char.Vitals", {"position": "fighting", "hp": 4}],
		["Char.Vitals", {"position": "standing", "opponent": null, "hp": 90}],
		["Room.Chars.Remove", 8],
	]:
		say(str(step[0]), step[1])
		model.heard(BASH_LINE)
		model.heard("Your head stops stinging.")
		clock_now += 0.7
		model.tick()
		look()
		await settle(2)
		if not str(panel.shown_large.get("words", "")) in seen:
			seen.append(str(panel.shown_large.get("words", "")))
	check(sent.is_empty() and panel.sends == before, "a scripted fight, the panel showing %s: nothing is sent without a press: %s" % [seen, sent])
	check(seen.size() >= 6, "and the first offer changed with it: %d offers" % seen.size())
