# tier: fast
extends "res://tests/test_support.gd"

# The smart panel (TODO 8.13 step 4, docs/current/session-and-protocol.md, "Quick actions and armed actions"), synthetic: first the
# ranking alone (ActionModel.ranked() and choose() over facts made by hand, one case per row of
# data/ui/smart_panel.json, in the file's order), then a HUD alone under the root with its real bindings, the
# session's stores fed by hand, the action model bound as the session binds it, clocks of the test's own, and a
# send that records what would have gone to MUME. No map, no link, no world scene.
#
#   - every row of the ranking gives its large button and alternatives; with nothing to offer the button is flat
#     and says the state, and never goes away while a character is in the game;
#   - a click sends at most one command; while it waits the large button fades, says "… Wake" and takes no click;
#     when MUME answers the next click does the next right thing: Wake, Stand, Assist Gandalf;
#   - the fight action is slot 1 at the exact target ("bash 2.orc"), and is not offered at all, large or beside, at
#     a friend or one not to be angered; Ride is only ever an alternative, and not indoors or where no mount goes;
#   - Rescue for the opponent's buffer, wounded; Flee at the wimpy on the large button while Flee keeps its own
#     button; Bashed with its seconds, sending Flee once only pinned and at the wimpy;
#   - the panel's own press (`press_large()`, `press_alt()`, what the keys will call at FEAT.370) does what the click does;
#   - with the followers' orders at 1366 and at 1600 wide: nothing over anything, the orders with no key folded
#     behind "…" and standing over the panel where the two do not fit side by side (HUD v1's narrower band);
#   - nothing is ever sent without a press, across a scripted fight;
#   - the panel on the band is off as shipped (the user, 2026-10-02): out of sight in the game, taking no room, the
#     door row in the selected row over the cells (HUD v1); switched on (Hud.set_band_panel_shown(), which no menu
#     has) it shows on the upper row over the fight row and the door row does not move. View › Quick actions, on as
#     shipped, shows the strip over the action block (tests/quick_strip_smoke.gd), not this panel: the strip is
#     switched off here, so that the panel is tested alone, and with both off the press and the right click that
#     arms do nothing and nothing stays armed.
#
#   ./run.sh --headless --script tests/smart_panel_smoke.gd

const TESTER: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100}
const GANDALF: Dictionary = {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100}
const BASH_LINE: String = "An orc sends you sprawling with a powerful bash."
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")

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

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	tell()

## The facts, as the session puts them together after a package; then every control as it would be next frame.
func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": room}))
	look()

func look() -> void:
	bar.refresh()
	orders.refresh()
	panel.refresh()

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	look()
	return sent.duplicate()

func alt_words() -> Array[String]:
	var found: Array[String] = []
	for button: Button in panel.alts:
		if button.visible:
			found.append(button.text)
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
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	# The slots show the character's own skills in the game; here the placeholder list is given by hand.
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	model = ActionModel.new()
	model.clock = now
	model.report_path = test_path("smart_panel_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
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
	await off_as_shipped()
	hud.set_band_panel_shown(true) # off as shipped, and the panel on the band is what is tested from here
	look()
	the_flat_state()
	await the_chain()
	the_fight_action()
	the_rescue()
	the_wimpy()
	the_bash()
	await the_key()
	await beside_the_orders()
	await nothing_by_itself()
	hud.queue_free()
	await settle(3)
	await the_menu()
	if failed:
		end_test(1)
		return
	print("PASS: the smart panel: off as shipped and its toggle, every row of the ranking, the flat state, one command a click, the wait, Wake then Stand then Assist, the exact target, the friends' block, Rescue, Flee at the wimpy, Bashed, the key, beside the orders at both widths, nothing without a press")
	end_test(0)

# -- The ranking alone ------------------------------------------------------------------------------

## The large button's words, then the alternatives', for facts made by hand and what the panel would add.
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
	# Row 1 and 2: only the state.
	for position: String in ["stunned", "incapacitated", "dying", "dead"]:
		var helpless: Array[String] = top(lone, {"vitals": {"position": position}})
		check(helpless[0] == position.capitalize(), "1: %s says only the state: %s" % [position, helpless])
	check(top(lone, {"vitals": {"position": "sleeping", "slept": true}, "room": {"ally_fighting": true}})[0] == "Spell-bound",
		"2: asleep by a spell: Spell-bound, no Wake")
	# Row 3: asleep while there is a fight.
	check(top(lone, {"vitals": {"position": "sleeping"}, "room": {"ally_fighting": true}})[0] == "Wake", "3: asleep, the group fights: Wake")
	check(top(lone, {"vitals": {"position": "sleeping"}, "room": {"pinned": true}})[0] == "Wake", "3: asleep, attacked: Wake")
	# Row 4: bashed, above Stand and Flee.
	var bashed: Array[String] = top(lone, {"vitals": {"position": "sitting", "bashed": true, "hp": 10, "wimpy": 30, "opponent": "an orc"}, "room": {"pinned": true}}, fight)
	check(bashed[0] == "Bashed", "4: bashed comes before Stand and Flee: %s" % [bashed])
	# Row 5: down while there is a fight.
	check(top(lone, {"vitals": {"position": "resting"}, "room": {"ally_fighting": true}})[0] == "Stand", "5: resting, the group fights: Stand")
	check(top(lone, {"vitals": {"position": "sitting"}, "room": {"enemy_here": true}})[0] == "Stand", "5: sitting, an enemy player here: Stand")
	# Row 6: the wimpy, over Rescue and the fight action.
	var both: Dictionary = rescue.duplicate(true)
	both.merge(fight)
	(both["about"] as Dictionary).merge(fight["about"])
	var wimpy: Array[String] = top(lone, {"vitals": {"position": "fighting", "opponent": "an orc", "hp": 20, "wimpy": 30}, "room": {"pinned": true}}, both)
	check(wimpy == ["Flee", "Rescue Gandalf", "Bash Orc"], "6: at the wimpy Flee is large, Rescue and the fight action beside it: %s" % [wimpy])
	check(top(lone, {"vitals": {"position": "fighting", "opponent": "an orc", "hp": 20, "wimpy": 30, "mood": "berserk"}}, fight)[0] == "Bash Orc",
		"6: not while berserk")
	# Row 7: rescue.
	var saved: Array[String] = top(lone, {"vitals": fighting}, both)
	check(saved == ["Rescue Gandalf", "Flee", "Bash Orc"], "7: fighting, the ally wounded: Rescue, with Flee and the fight action: %s" % [saved])
	# Row 8: assist.
	var helped: Array[String] = top(lone, {"vitals": {"position": "standing", "opponent": null}, "room": {"ally_fighting": true}}, assist)
	check(helped[0] == "Assist Gandalf" and helped[1] == "Flee", "8: standing, the leader fighting: Assist, Flee beside it: %s" % [helped])
	check(top(lone, {"vitals": {"position": "resting", "opponent": null}, "room": {"ally_fighting": true}}, assist)[0] == "Stand",
		"8: not while resting: Stand comes first")
	# Row 10: the fight action.
	var blows: Array[String] = top(lone, {"vitals": fighting}, fight)
	check(blows == ["Bash Orc", "Flee"], "10: fighting, nothing above: the fight action, Flee beside it: %s" % [blows])
	# Row 12: the calm.
	var full: Dictionary = {"hp": 100, "maxhp": 100, "mp": 100, "maxmp": 100, "opponent": null, "ride": false}
	var asleep: Dictionary = full.merged({"position": "sleeping"}, true)
	check(top(lone, {"vitals": asleep})[0] == "Wake", "12: asleep and rested: Wake")
	check(top(lone, {"vitals": full.merged({"position": "resting"}, true)})[0] == "Stand", "12: resting and rested: Stand")
	# Since 2026-10-02 (the user's inn: "Ride · your mount is here" as the large button under a roof) Ride is never
	# the large button, only an alternative, and only where the room takes mounts.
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
	# An attack on a friend or on one not to be angered is never offered: not large, not beside, not dim to be armed.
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
	# Row 13: flat.
	check(top(lone, {"vitals": full.merged({"position": "standing"}, true)}) == ["Standing · nothing to do"], "13: otherwise flat: the state's words")
	check(top(lone, {"vitals": full.merged({"position": "standing", "ride": true}, true)})[0] == "Riding · nothing to do", "13: riding says so")
	# A row whose action a checked rule blocks now is left out: no Assist while resting.
	lone.update(ActionFacts.from({"vitals": {"position": "sitting", "opponent": null}, "room": {"ally_fighting": true}}))
	var rows: PackedStringArray = []
	for offer: Dictionary in lone.ranked(null, assist):
		if bool(offer["now"]):
			rows.append(str(offer["row"]))
	check("stand" in rows and not "assist" in rows, "an action a checked rule blocks now is not offered: %s" % [rows])

# -- Off as shipped ---------------------------------------------------------------------------------

func right_click(control: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	control.gui_input.emit(event)
	look()

func laid_out() -> void:
	await settle(3)
	hud.layout()
	await settle(2)

func off_as_shipped() -> void:
	check(not hud.band_panel_shown() and not panel.band and not panel.visible and hud.quick_actions_shown() and panel.wanted and playing,
		"as shipped the panel on the band is off, out of sight with a character in the game; the quick actions are at work for the strip")
	# The strip off from here: the panel on the band alone, and with it off as well nothing is ranked or armed.
	hud.set_quick_actions_shown(false)
	look()
	check(not panel.wanted and not hud.strip.visible and panel.offers.is_empty(), "the strip switched off: nothing is ranked")
	# At a door: the row stands in the selected row over the cells (HUD v1, no longer on the upper row where the panel
	# would be), and the band is no taller than the fight row asks.
	var door_state := DoorStateScript.new()
	hud.add_child(door_state)
	door_state.on_package(Protocol.ROOM_INFO, {"id": int(room), "exits": {"e": {"name": "gate", "flags": ["closed"]}}})
	var at_door: Dictionary = {"room": room, "room_keys": ["mume:" + room, room],
		"doors": door_state.doors_for([{"dir": "east", "name": "gate", "flags": []}], room)}
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, at_door))
	hud.doors.refresh()
	look()
	await laid_out()
	var off_at: Rect2 = hud.doors.get_global_rect()
	var off_x: float = off_at.position.x
	var off_height: float = hud.bars.size.y
	var reach: float = roundf(hud.screen.x * 0.5 - hud.bars.position.x - hud.bars.size.x * Hud.SMART_REACH)
	check(hud.doors.visible and not hud.doors.folded and not panel.visible and hud.doors.get_parent() == hud.selected_row
		and off_at.end.y <= hud.cell_row.get_global_rect().position.y + 0.5
		and is_equal_approx(off_height, hud.fight_row.get_combined_minimum_size().y),
		"off, at a door: the door row stands over the cells, the band only the fight row high: %s, band %.0f" % [off_at, off_height])
	hud.set_band_panel_shown(true)
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, at_door))
	look()
	await laid_out()
	check(hud.band_panel_shown() and panel.visible and panel.large_text() == "Standing · nothing to do",
		"switched on, it shows: '%s'" % panel.large_text())
	check(absf(panel.position.x - reach) < 1.5 and hud.doors.get_global_rect().is_equal_approx(off_at)
		and panel.get_global_rect().end.y <= off_at.position.y + 0.5 and hud.bars.size.y > off_height,
		"on: the panel at x %.0f (its place %.0f) over the fight row, the door row unmoved at %s, the band %.0f high (off: %.0f)"
		% [panel.position.x, reach, hud.doors.get_global_rect(), hud.bars.size.y, off_height])
	hud.set_band_panel_shown(false)
	look()
	await laid_out()
	check(not panel.visible and absf(hud.doors.get_global_rect().position.x - off_x) < 1.5 and is_equal_approx(hud.bars.size.y, off_height),
		"off again it takes no room: the door row at x %.0f, the band %.0f high" % [hud.doors.get_global_rect().position.x, hud.bars.size.y])
	# Armed with the panel on, then off: nothing stays armed, and the right click that arms does nothing.
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Set", [{"id": 21, "name": "*Gandalf*", "type": "ally"}])
	hud.set_band_panel_shown(true)
	clock_now += 2.0
	look()
	right_click(bar.assist)
	check(model.armed().size() == 1 and panel.pills.visible, "on: a right click on the band's Assist, not possible now, arms it")
	hud.set_band_panel_shown(false)
	look()
	check(not panel.visible and model.armed().is_empty() and panel.offers.is_empty(), "switched off: out of sight, and nothing stays armed")
	right_click(bar.assist)
	check(model.armed().is_empty() and not panel.arm_first() and not panel.arm_action("assist") and sent.is_empty(),
		"off: the right click arms nothing, and nothing was sent")
	# The room as the rest of the test finds it: nobody here, no door.
	say("Group.Set", [TESTER])
	say("Room.Chars.Set", [])
	door_state.queue_free()
	await laid_out()
	check(not hud.doors.visible and not panel.visible, "no door, the panel off: nothing on the upper row")

# -- The menu and the kept setting ------------------------------------------------------------------

## The explorer with no map (as tests/menu_smoke.gd starts it): View › Quick actions shows the strip under the
## minimap (tests/quick_strip_smoke.gd), never the panel on the band, which only set_band_panel_shown() shows.
func the_menu() -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle(4)
	var entry: MenuRegistry.Entry = app.hud.menu.registry.find(&"view.quick_actions")
	check(entry != null and not app.hud.band_panel_shown() and not app.hud.smart.band and app.hud.quick_actions_shown() and app.hud.smart.wanted,
		"as shipped the panel on the band is off; View › Quick actions is ticked, for the strip")
	if entry != null:
		entry.action.call()
		check(not app.hud.quick_actions_shown() and not app.hud.smart.wanted and not app.hud.band_panel_shown(),
			"View › Quick actions unticked: nothing is ranked, and the panel on the band did not come instead")
		app.hud.set_band_panel_shown(true)
		check(app.hud.smart.band and app.hud.smart.wanted and not app.settings.saved().has("band_panel"),
			"the panel on the band is asked for by set_band_panel_shown() alone, and is not kept")
		entry.action.call()
		app.hud.set_band_panel_shown(false)
		check(app.hud.quick_actions_shown() and app.hud.smart.wanted and not app.hud.smart.band, "the strip ticked again keeps the quick actions at work without the panel")
		entry.action.call()
		check(not app.hud.smart.wanted, "both off: nothing is ranked")
	app.queue_free()
	await settle(2)

# -- The flat state ---------------------------------------------------------------------------------

func the_flat_state() -> void:
	check(hud.smart == panel and panel.model == model and panel.get_parent() == hud.bars, "the panel stands on the band, bound to the one model")
	check(panel.visible and panel.large_text() == "Standing · nothing to do" and not panel.why.visible
		and is_equal_approx(panel.large.modulate.a, SmartPanel.FLAT_ALPHA), "nothing urgent: flat, dim, the state's words: '%s'" % panel.large_text())
	check(click(panel.large).is_empty() and panel.sends == 0 and panel.pending.is_empty(), "and its click does nothing")
	playing = false
	look()
	check(not panel.visible, "out of the game the panel is gone")
	playing = true
	look()
	check(panel.visible, "and back with the character")

# -- Wake, Stand, Assist ----------------------------------------------------------------------------

func the_chain() -> void:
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
	check(panel.large_text() == "Wake" and panel.why.text == "a fight in the room" and is_equal_approx(panel.large.modulate.a, 1.0),
		"asleep while the group fights: Wake, large and lit, with why: '%s' · '%s'" % [panel.large_text(), panel.why.text])
	check(click(panel.large) == ["wake"], "a click sends `wake`, once")
	check(panel.large_text() == "… Wake" and is_equal_approx(panel.large.modulate.a, SmartPanel.WAITING_ALPHA) and not panel.pending.is_empty(),
		"while it waits the button fades and says so: '%s'" % panel.large_text())
	var mashed: Array[String] = []
	for press: int in range(5):
		clock_now += 0.1
		mashed.append_array(click(panel.large))
	check(mashed.is_empty() and panel.sends == 1, "clicks while it waits do nothing: %s" % [mashed])
	say("Char.Vitals", {"position": "sitting"})
	check(panel.pending.is_empty() and panel.large_text() == "Stand", "MUME answers (sitting): the ranking is taken afresh: '%s'" % panel.large_text())
	check(click(panel.large) == ["stand"] and panel.large_text() == "… Stand", "the next click sends `stand`")
	say("Char.Vitals", {"position": "standing"})
	check(panel.large_text() == "Assist Gandalf" and panel.why.text == "fighting Orc", "standing, the leader fighting: '%s' · '%s'" % [panel.large_text(), panel.why.text])
	check(alt_words().has("Flee"), "Flee stands beside it: %s" % [alt_words()])
	check(click(panel.large) == ["assist gandalf"] and bar.waiting("assist") and panel.large_text() == "… Assist Gandalf",
		"the next click sends `assist gandalf`, through the fight line's own wait")
	check(click(panel.large).is_empty() and click(bar.assist).is_empty(), "one wait: neither the panel nor the Assist button sends again")
	say("Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine"})
	check(not bar.waiting("assist") and panel.pending.is_empty() and panel.sends == 3, "MUME answers (an opponent): three clicks, three commands")

# -- The fight action -------------------------------------------------------------------------------

func the_fight_action() -> void:
	director.targets.select(8)
	clock_now += 2.0
	look()
	check(panel.large_text() == "Bash Orc" and panel.why.text == "bash 2.orc", "fighting: slot 1 at the exact target: '%s' · '%s'" % [panel.large_text(), panel.why.text])
	check(click(panel.large) == ["bash 2.orc"], "a click sends the slot's command with the exact words")
	check(click(panel.large).is_empty(), "and not again while it waits")
	clock_now += 1.5
	look()
	# A friend picked: the friends' block, as on the slot itself.
	director.targets.select(21)
	clock_now += 2.0
	look()
	# Since 2026-10-02 the panel does not offer the attack at all (it was "Bash Gandalf", dimmed, with "Friend: Gandalf"
	# under it): the deliberate second press is the fight row's, its slots' and their keys'.
	var at_friend: Array[String] = []
	for offer: Dictionary in panel.offers:
		if str(offer["do"]) == "fight":
			at_friend.append(str(offer["words"]))
	check(at_friend.is_empty() and panel.large_text() == "Fighting · nothing to do" and not alt_words().any(func(words: String) -> bool: return words.begins_with("Bash")),
		"a friend picked: no attack on him is offered, large or beside: '%s' %s %s" % [panel.large_text(), alt_words(), at_friend])
	var mashed: Array[String] = []
	for press: int in range(6):
		clock_now += 0.1
		mashed.append_array(click(panel.large))
	check(mashed.is_empty(), "mashing the large button sends nothing: %s" % [mashed])
	director.targets.select(8)
	clock_now += 3.0
	look()

# -- Rescue -----------------------------------------------------------------------------------------

func the_rescue() -> void:
	say("Char.Vitals", {"buffer": "Gandalf", "buffer-hits": "wounded"})
	check(panel.large_text() == "Rescue Gandalf" and panel.why.text == "wounded · fought by Orc",
		"the orc is on Gandalf, wounded: '%s' · '%s'" % [panel.large_text(), panel.why.text])
	check(alt_words() == ["Flee", "Bash Orc"], "Flee and the fight action beside it: %s" % [alt_words()])
	check(click(panel.large) == ["rescue gandalf"] and bar.waiting("rescue") and panel.large_text() == "… Rescue Gandalf"
		and is_equal_approx(panel.large.modulate.a, SmartPanel.WAITING_ALPHA), "a click sends `rescue gandalf`, and the button waits")
	check(click(panel.large).is_empty() and click(panel.large).is_empty(), "clicks while it waits do nothing")
	check(click(panel.alts[1]) == ["bash 2.orc"], "an alternative is its own action: one command")
	clock_now += 1.5
	say("Char.Vitals", {"buffer": "you", "buffer-hits": "fine"})
	say("Room.Chars.Update", {"id": 8, "fighting": "you"})
	check(not bar.waiting("rescue") and panel.large_text() == "Bash Orc", "MUME answers (the orc is on the player): the fight action again: '%s'" % panel.large_text())

# -- Flee at the wimpy ------------------------------------------------------------------------------

func the_wimpy() -> void:
	say("MMapper.Char.Stat", {"wimpy": 30})
	say("Char.Vitals", {"hp": 20})
	check(model.current_facts().at_wimpy == ActionFacts.YES and panel.large_text() == "Flee" and panel.why.text == "at the wimpy",
		"at the wimpy: Flee is the large button: '%s' · '%s'" % [panel.large_text(), panel.why.text])
	check(click(panel.large) == ["flee"] and panel.large_text() == "… Flee", "a click sends `flee`, once")
	check(click(panel.large).is_empty(), "not twice by the panel")
	check(click(bar.flee) == ["flee"] and click(bar.flee) == ["flee"],
		"Flee keeps its own button, which sends every press")
	clock_now += 2.0
	look()
	check(panel.large_text() == "Flee", "still at the wimpy after the wait: Flee again")

# -- Bashed -----------------------------------------------------------------------------------------

func the_bash() -> void:
	say("Char.Vitals", {"bashed": true})
	check(panel.large_text() == "Bashed", "bashed by Char.Vitals alone: no seconds known: '%s'" % panel.large_text())
	model.heard(BASH_LINE)
	clock_now += 0.2
	look()
	check(panel.large_text() == "Bashed · 7 s" and panel.why.text.contains("Flee"), "MUME's line gives the seconds: '%s' · '%s'" % [panel.large_text(), panel.why.text])
	check(click(panel.large) == ["flee"], "pinned and at the wimpy: a click sends Flee, which MUME holds")
	check(click(panel.large).is_empty() and click(panel.large).is_empty(), "once")
	clock_now += 2.0
	say("Char.Vitals", {"hp": 80})
	check(panel.large_text() == "Bashed · 5 s" and panel.why.text == "wait it out", "the seconds count down: '%s' · '%s'" % [panel.large_text(), panel.why.text])
	check(click(panel.large).is_empty(), "not at the wimpy: the click sends nothing")
	say("Char.Vitals", {"bashed": false})
	model.heard("Your head stops stinging.")
	look()
	check(panel.large_text() == "Bash Orc", "the bash over: the fight action again")

# -- The key ----------------------------------------------------------------------------------------

func the_key() -> void:
	clock_now += 2.0
	look()
	sent.clear()
	var by_press: bool = panel.press_large()
	var by_call: Array[String] = sent.duplicate()
	clock_now += 2.0
	look()
	var by_click: Array[String] = click(panel.large)
	check(by_press and by_call == ["bash 2.orc"] and by_call == by_click, "press_large() does what the click does: %s, %s" % [by_call, by_click])
	clock_now += 2.0
	look()
	sent.clear()
	var alt_text: String = panel.alts[0].text
	panel.press_alt(0)
	var alt_call: Array[String] = sent.duplicate()
	check(alt_call == ["flee"] and alt_text == "Flee", "press_alt(0) is the first alternative: %s" % [alt_call])
	clock_now += 2.0
	look()
	# With the panel off its presses do nothing, and no hint of them is drawn.
	var before: int = panel.sends
	hud.set_band_panel_shown(false)
	look()
	sent.clear()
	check(not panel.press_large() and not panel.press_alt(0) and panel.sends == before and sent.is_empty(),
		"the panel off: press_large() and press_alt() send nothing")
	check(not panel.large.is_visible_in_tree() and not panel.alts[0].is_visible_in_tree(), "and their hints stand nowhere: the buttons are out of sight")
	hud.set_band_panel_shown(true)
	clock_now += 2.0
	look()
	sent.clear()
	check(panel.visible and panel.press_large() and sent == by_call, "switched on again the press does its work: %s" % [sent])
	clock_now += 2.0
	look()
	# Out of the game a press sends nothing.
	playing = false
	sent.clear()
	panel.press_large()
	check(sent.is_empty(), "out of the game the press sends nothing")
	playing = true
	look()

# -- Beside the followers' orders -------------------------------------------------------------------

func beside_the_orders() -> void:
	say("Group.Set", [GANDALF, TESTER, {"id": 30, "name": "a black wolf", "type": "npc", "label": "one", "mapid": 100, "hp": 100, "hp-string": "fine"}])
	say("Room.Chars.Add", {"id": 41, "name": "a black wolf", "type": "npc", "labels": ["one"]})
	clock_now += 2.0
	look()
	await settle(3)
	for size: Vector2i in [Vector2i(1366, 768), Vector2i(1600, 900)]:
		root.size = size
		await settle(2)
		hud.layout(Vector2(size))
		await settle(2)
		hud.layout(Vector2(size))
		var smart: Rect2 = panel.get_rect()
		var order: Rect2 = orders.get_rect()
		# HUD v1: the band is narrower (the log and the lower right beside it), so the orders, folded, stand over the
		# panel where the two do not fit side by side (place_bars()).
		var side_by_side: bool = smart.end.x + Hud.SMART_GAP <= order.position.x + 0.5
		check(panel.visible and orders.visible and not smart.intersects(order)
			and (side_by_side or (orders.folded and order.end.y + Hud.ORDER_GAP <= smart.position.y + 0.5)),
			"%d wide: the panel, and the orders to its right or folded over it: %s, %s (folded: %s)" % [size.x, smart, order, orders.folded])
		check(smart.position.x >= 0.0 and order.end.x <= hud.bars.size.x + 0.5 and smart.end.y <= hud.fight_row.position.y + 0.5
			and order.end.y <= hud.fight_row.position.y + 0.5, "and both inside the band, over the fight row: %s, %s in %s over %s" % [smart, order, hud.bars.get_rect(), hud.fight_row.get_rect()])
		check(not Rect2(hud.bars.position + order.position, order.size).intersects(hud.status_corner.words_rect()), "clear of the stats corner")
	# The fold itself: a band too narrow for the two side by side (the window is not let below 1280 wide here).
	hud.place_bars(900.0, 450.0)
	var away: PackedStringArray = orders.fold_keys()
	check(orders.folded and away == PackedStringArray(["rest", "sleep", "wake", "flee"]) and orders.more.visible
		and orders.buttons["rest"].get_parent() == orders.more_row and orders.buttons["stand"].get_parent() == orders.row
		and not orders.more_box.visible, "a band 900 wide: the orders with no key are folded behind the pill: %s" % [away])
	hud.place_bars(900.0, 450.0)
	check(panel.get_rect().end.x + Hud.SMART_GAP <= orders.get_rect().position.x + 0.5 and orders.get_rect().end.x <= 900.5 and panel.get_rect().position.x >= 0.0,
		"and the two stand side by side inside it: %s, %s" % [panel.get_rect(), orders.get_rect()])
	orders.more.pressed.emit()
	check(orders.more_box.visible, "a click on the pill opens their strip")
	check(click(orders.buttons["rest"]) == ["order followers rest"], "and a folded order is still its order")
	orders.pending.clear()
	# Wide enough for the whole row: since HUD v1 the band is what the log and the lower right leave in the middle.
	root.size = Vector2i(2400, 900)
	await settle(2)
	hud.layout(Vector2(2400.0, 900.0))
	await settle(3)
	var names: PackedStringArray = []
	for child: Node in orders.row.get_children():
		if child is OrderBar.OrderButton and (child as Control).visible:
			names.append((child as OrderBar.OrderButton).words)
	check(not orders.folded and not orders.more.visible and names == PackedStringArray(["Assist", "Hit", "Kill", "Bash", "Rescue me", "Stand", "Rest", "Sleep", "Wake", "Flee"]),
		"wide again: every order back on the row, in its order: %s" % [names])
	root.size = Vector2i(1600, 900)
	await settle(2)
	hud.layout(Vector2(1600.0, 900.0))
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Remove", 41)
	await settle(2)

# -- Nothing by itself ------------------------------------------------------------------------------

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
		if not panel.large_text() in seen:
			seen.append(panel.large_text())
	check(sent.is_empty() and panel.sends == before, "a scripted fight, the panel showing %s: nothing is sent without a press: %s" % [seen, sent])
	check(seen.size() >= 6, "and the large button changed with it: %d offers" % seen.size())
