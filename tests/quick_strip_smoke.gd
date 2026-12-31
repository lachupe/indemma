# tier: fast
extends "res://tests/test_support.gd"

# The quick actions over the action block (QuickStrip, src/runtime/hud/quick_strip.gd; the user's answer 7;
# docs/current/hud-and-input.md, "Smart panel and quick actions"), synthetic, as tests/smart_panel_smoke.gd builds it: a HUD alone under the root
# with its real bindings, the session's stores fed by hand, the action model bound as the session binds it, a
# clock of the test's own, and a send that records what would have gone to MUME. No map, no link, no world scene
# (the last part starts the explorer with no map, for the menu's entry and the kept setting).
#
#   - on as shipped (the user, 2026-10-02: "On by default"); switched off (Hud.set_quick_actions_shown(), View ›
#     Quick actions): no strip, nothing ranked; the room under the minimap is the game time's alone either way
#     (HUD v1 moved the strip off the minimap's foot, docs/specs/hud-v1.md);
#   - centred over the action block (Hud.STRIP_GAP over the bars' top), exactly the minimap's width, one row
#     QuickStrip.HEIGHT high, three equal cells in their order;
#   - nothing to do (standing, the pools full): no strip; a lone alternative ("Rest", the pools not full) stands in
#     the SECOND cell's place, the first left empty: places do not move;
#   - a cell shows the verb alone, whole: "Assist", "Bash", "Rescue"; whom it is at is in the cell's hint; every
#     row of the ranking, every fight action of the slots' lists and every place action fits a cell at 1422 and
#     at 1280 logical pixels wide, uncut;
#   - a press is the panel's press: Wake, Stand, Assist, each one command, the wait in between, the same counter
#     and the same gate (out of the game, while it waits, a row that only says a state);
#   - an action not possible now is dim; a right click arms it and outlines its cell, and when its moment comes
#     it is the first cell, lit, and nothing was sent; a right click on an armed cell takes it back;
#   - the side panels start under the minimap and the game time (Hud.under_map()), clear of the strip, and do not
#     move with the switch; the opened-up log (bottom left, HUD v1) stays clear of it whatever the switch;
#   - hidden under the large map; out of the game; switched off again its press and the right click do nothing;
#   - the menu's entry is a tick with no key, ticked as shipped, kept in the user settings and restored: a file
#     that says nothing of it means on, a stored false means off.
#
#   ./run.sh --headless --script tests/quick_strip_smoke.gd

const Answers = preload("res://tests/command_answer_support.gd")
const TESTER: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100}
const GANDALF: Dictionary = {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "leader": true}
const BASH_LINE: String = "An orc sends you sprawling with a powerful bash."
const FULL: Dictionary = {"hp": 100, "maxhp": 100, "mp": 100, "maxmp": 100}

var failed: bool = false
var sent: Array[String] = []
var all_sent: int = 0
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
var bar: TargetBar
var orders: OrderBar
var panel: SmartPanel
var strip: QuickStrip

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	Answers.enrol(text)
	all_sent += 1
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
	strip.refresh()

## Time passes, and the ranking is taken afresh.
func pass_time(seconds: float = 2.0) -> void:
	clock_now += seconds
	model.tick()
	look()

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

func right_click(control: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	control.gui_input.emit(event)
	look()

## The cells' words, "" for an empty place.
func words() -> Array[String]:
	var found: Array[String] = []
	for cell: Button in strip.cells:
		found.append(cell.text if cell.visible else "")
	return found

func style_of(cell: Button) -> String:
	for name: String in strip._styles:
		if name != "hover" and cell.get_theme_stylebox("normal") == strip._styles[name]:
			return name
	return "?"

func laid_out(size: Vector2) -> void:
	await settle(2)
	hud.layout(size)
	await settle(2)
	hud.layout(size)
	look()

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
	# The slots show the character's own skills in the game; here the placeholder list is given by hand.
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	model = ActionModel.new()
	model.clock = now
	model.report_path = test_path("quick_strip_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	hud.notice().clock = now

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mood": "normal", "position": "standing", "opponent": null, "ride": false})
	await laid_out(Vector2(1422.0, 800.0))
	on_as_shipped()
	await under_the_minimap()
	places_do_not_move()
	await the_chain()
	the_fight()
	armed()
	await words_whole()
	await the_room_under_it()
	await off_again()
	nothing_by_itself()
	offers_for_needs()
	offers_for_water()
	hud.queue_free()
	await settle(3)
	await the_menu()
	if failed:
		end_test(1)
		return
	print("PASS: the quick actions over the action block: on as shipped and nothing when switched off, the minimap's width and three equal cells, no strip with nothing to do, a lone alternative in the second place, the verb alone and whom in the hint, every word whole at 1422 and 1280, the panel's own press and gate, dim and armed and lit, the side panels under the minimap and the log clear of it, hidden under the large map and out of the game, the menu's tick kept and restored")
	end_test(0)

# -- Thirst and hunger ------------------------------------------------------------------------------

func offers_for_needs() -> void:
	var carried := NeedOffers.CharItemsScript.new()
	carried.classifier = ItemClassifier.new()
	hud.add_child(carried)
	var room := NeedOffers.RoomContentsScript.new()
	hud.add_child(room)
	hud.bind_items(carried, room, FixedObjects.new())
	var ran: Array[String] = []
	hud.quick.run = func(command: String, _values: Dictionary) -> void: ran.append(command)
	var offered: Callable = func() -> Array:
		hud.effects.refresh()
		return Array(hud.quick.labels()).filter(func(label: String) -> bool:
			return label.begins_with("Drink · ") or label.begins_with("Eat · "))
	say("Char.Vitals", {"thirsty": true, "hungry": false})
	check(offered.call() == [], "thirsty with nothing known to be carried: no offer: %s" % [hud.quick.labels()])
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [{"name": "a loaf of bread"}, {"name": "a wolf skin"}]})
	check(offered.call() == [], "thirsty with no container: nothing, and bread is not offered for thirst: %s" % [hud.quick.labels()])
	carried.receive(Protocol.MMAPPER_CHAR_EQUIPMENT, {"owner": "you", "items": [{"name": "a water skin", "slot": "belt"}]})
	var drink: Array = offered.call()
	check(drink.size() == 1 and str(drink[0]).begins_with("Drink · ") and ran.is_empty(),
		"a water skin on the belt is offered and nothing is sent: %s %s" % [drink, ran])
	if drink.size() == 1:
		hud.quick.press(str(drink[0]))
		check(ran == ["drink equipment." + str(drink[0]).trim_prefix("Drink · ")],
			"the click drinks from the worn skin, not from a carried pelt: %s" % [ran])
	say("Char.Vitals", {"thirsty": false, "hungry": true})
	var eat: Array = offered.call()
	check(eat.size() == 1 and str(eat[0]).begins_with("Eat · "), "hunger is treated alike, and the drink offer is gone: %s" % [eat])
	say("Char.Vitals", {"hungry": false})
	check(offered.call() == [], "fed and watered: no offer")
	carried.queue_free()

# -- Water in the room --------------------------------------------------------------------------------

func offers_for_water() -> void:
	var carried := NeedOffers.CharItemsScript.new()
	carried.classifier = ItemClassifier.new()
	hud.add_child(carried)
	var room := NeedOffers.RoomContentsScript.new()
	room.classifier = carried.classifier
	hud.add_child(room)
	var fixed := FixedObjects.new()
	hud.bind_items(carried, room, fixed)
	var ran: Array[String] = []
	hud.quick.run = func(command: String, _values: Dictionary) -> void: ran.append(command)
	var offered: Callable = func() -> Array:
		hud.effects.refresh()
		return Array(hud.quick.labels()).filter(func(label: String) -> bool: return label.begins_with("Fill · "))
	var fountain: Dictionary = {"line": "A large fountain, made from grey stone, pours water from its centre.", "name": "a large fountain"}
	var here: Callable = func(objects: Array) -> void:
		room.receive(Protocol.MMAPPER_ROOM_CONTENTS, {"seen": true, "entered": true, "objects": objects})
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [{"name": "a leather waterskin"}]})
	here.call([{"line": "A wooden bench stands here.", "name": "a wooden bench"}])
	check(offered.call() == [], "a waterskin where there is no water: no offer: %s" % [hud.quick.labels()])
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [{"name": "a short sword"}]})
	here.call([fountain])
	check(offered.call() == [], "a fountain with nothing known to fill: no offer: %s" % [hud.quick.labels()])
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [{"name": "a leather waterskin"}]})
	check(offered.call() == ["Fill · waterskin"] and ran.is_empty(), "at a fountain the waterskin is offered to be filled and nothing is sent: %s %s" % [offered.call(), ran])
	var card: Array = FixtureVerbs.verbs(fountain, "fountain", fixed.kind_named("a large fountain"), carried, carried.classifier, true).filter(
		func(verb: Dictionary) -> bool: return verb["id"] == &"fill")
	hud.quick.press("Fill · waterskin")
	check(ran == ["pour fountain waterskin"] and card.size() == 1 and card[0]["command"] == ran[0], "the click is the thing card's Fill: %s %s" % [ran, card])
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": []})
	check(offered.call() == [], "the container gone, the offer is gone")
	carried.receive(Protocol.MMAPPER_CHAR_EQUIPMENT, {"owner": "you", "items": [{"name": "a water skin", "slot": "belt"}]})
	ran.clear()
	check(offered.call() == ["Fill · skin"], "a skin worn on the belt is offered: %s" % [offered.call()])
	hud.quick.press("Fill · skin")
	check(ran == ["pour fountain equipment.skin"], "and filled where it hangs: %s" % [ran])
	here.call([])
	check(offered.call() == [], "gone from the fountain, no offer")
	var shown: Callable = func() -> Array:
		return Array(hud.quick.labels()).filter(func(label: String) -> bool: return label.begins_with("Fill · "))
	var walk: Callable = func(id: int, objects: Array) -> void:
		room.receive(Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": id, "seen": true, "entered": true, "objects": objects})
	carried.receive(Protocol.MMAPPER_CHAR_EQUIPMENT, {"owner": "you", "items": []})
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [{"name": "a leather waterskin"}]})
	walk.call(1, [fountain])
	check(shown.call() == ["Fill · waterskin"], "walking to water offers at once, with no effect or need changing: %s" % [shown.call()])
	walk.call(2, [])
	check(shown.call() == [], "and walking away takes it: %s" % [shown.call()])
	walk.call(1, [fountain])
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": []})
	check(shown.call() == [], "the carried list changing takes it at once: %s" % [shown.call()])
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [{"name": "a leather waterskin"}]})
	check(shown.call() == ["Fill · waterskin"], "and brings it at once")
	hud.quick.run = func(command: String, _values: Dictionary) -> void: hud.needs.line_sent(command)
	hud.quick.press("Fill · waterskin")
	check(shown.call() == [], "once the fill is sent it is not offered again here: %s" % [shown.call()])
	walk.call(1, [fountain])
	check(shown.call() == [], "a new look at the same room keeps it withdrawn: %s" % [shown.call()])
	walk.call(2, [])
	walk.call(1, [fountain])
	check(shown.call() == ["Fill · waterskin"], "back after leaving, it is offered again: %s" % [shown.call()])
	hud.needs.line_sent("pour waterskin out")
	hud.needs.line_sent("poke fountain waterskin")
	check(shown.call() == ["Fill · waterskin"], "emptying it or another verb is no fill: %s" % [shown.call()])
	hud.needs.line_sent("po fount inventory.waterskin")
	check(shown.call() == [], "a fill typed by hand withdraws it too: %s" % [shown.call()])
	walk.call(2, [])
	carried.receive(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [{"name": "a leather waterskin"}, {"name": "a silver flagon"}]})
	walk.call(1, [fountain])
	hud.needs.line_sent("pour fountain waterskin")
	check(shown.call() == ["Fill · flagon"], "with a second container that one is next: %s" % [shown.call()])
	hud.needs.line_sent("pour fountain flagon")
	check(shown.call() == [], "both filled, nothing offered: %s" % [shown.call()])
	carried.queue_free()
	room.queue_free()

# -- On as shipped ----------------------------------------------------------------------------------

func on_as_shipped() -> void:
	check(strip.get_parent() == hud.top and strip.panel == panel and hud.quick_actions_shown() and strip.wanted and panel.wanted,
		"the strip is on the minimap's layer, bound to the smart panel, and on")
	check(strip.visible and words() == ["", "Rest", ""] and playing, "in the game with the pools not full: the strip, with Rest: %s" % [words()])
	check(is_equal_approx(hud.under_map(), hud.map_row.get_rect().end.y),
		"and the room under the minimap is kept for the minimap's own row")
	hud.set_quick_actions_shown(false)
	look()
	check(not strip.visible and not hud.quick_actions_shown() and not panel.wanted and panel.offers.is_empty()
		and is_equal_approx(hud.under_map(), hud.map_row.get_rect().end.y), "switched off: no strip, nothing ranked, the room under the minimap unchanged")
	check(not strip.press(1) and sent.is_empty(), "and no press")
	hud.set_quick_actions_shown(true)
	look()
	check(strip.visible and words() == ["", "Rest", ""], "switched on again it is back")

# -- Under the minimap ------------------------------------------------------------------------------

func under_the_minimap() -> void:
	hud.set_quick_actions_shown(true)
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally"},
		{"id": 7, "name": "an orc", "type": "npc"},
		{"id": 8, "name": "an orc", "type": "npc", "fighting": "you"},
	])
	say("Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine"})
	director.targets.select(8)
	pass_time()
	for size: Vector2 in [Vector2(1422.0, 800.0), Vector2(1280.0, 800.0), Vector2(1280.0, 960.0)]:
		await laid_out(size)
		var corner: Rect2 = hud.map_corner
		var bars_top: float = hud.bars.position.y if hud.bars.visible else size.y - Hud.BOTTOM_INSET
		check(strip.visible and is_equal_approx(strip.position.x + strip.size.x * 0.5, size.x * 0.5) and is_equal_approx(strip.size.x, corner.size.x)
			and is_equal_approx(strip.get_rect().end.y, bars_top - Hud.STRIP_GAP) and is_equal_approx(strip.size.y, QuickStrip.HEIGHT),
			"%s: centred over the action block, the minimap's width, one row %d high: %s over the bars at %.0f, the minimap %s" % [size, int(QuickStrip.HEIGHT), strip.get_rect(), bars_top, corner])
		var wide: float = strip.cell_width()
		var equal: bool = true
		for index: int in range(QuickStrip.CELLS):
			var cell: Button = strip.cells[index]
			equal = equal and cell.visible and is_equal_approx(cell.size.x, wide) and is_equal_approx(cell.size.y, QuickStrip.HEIGHT) \
				and is_equal_approx(cell.position.x, index * (wide + QuickStrip.GAP)) and cell.position.x + cell.size.x <= strip.size.x + 0.5
		check(equal and wide * 3.0 + QuickStrip.GAP * 2.0 > strip.size.x - 3.0, "three equal cells %.0f wide, side by side, inside the strip" % wide)
	await laid_out(Vector2(1422.0, 800.0))
	check(words() == ["Bash", "Flee", "Rescue"], "a fight beside Gandalf: the fight action, Flee, and Rescue: %s" % [words()])
	check(strip.cells[0].get_theme_color("font_color") == HudStyle.ink(null, &"title") and strip.cells[1].get_theme_color("font_color") == HudStyle.ink(null, &"text_dim"),
		"the main action in the title colour, the alternatives dim")
	check(is_equal_approx(strip.cells[2].modulate.a, SmartPanel.NOT_YET_ALPHA) and is_equal_approx(strip.cells[1].modulate.a, 1.0),
		"Rescue, not possible now, is dimmer still")
	check(KeyHints.hint_of(strip.cells[0]) == "Bash Orc" and KeyHints.hint_of(strip.cells[2]) == "Rescue Gandalf · not yet"
		and KeyHints.hint_of(strip.cells[1]) == "", "whom each is at stands in the hint, and a cell that says it all has none: '%s', '%s'"
		% [KeyHints.hint_of(strip.cells[0]), KeyHints.hint_of(strip.cells[2])])
	say("Char.Vitals", {"position": "standing", "opponent": null})
	say("Room.Chars.Set", [])
	say("Group.Set", [TESTER])
	pass_time()

# -- Nothing to do, and a lone alternative ----------------------------------------------------------

func places_do_not_move() -> void:
	say("Char.Vitals", FULL)
	pass_time()
	check(not strip.visible and panel.shown_alts.is_empty() and bool(panel.shown_large.get("flat", false)), "standing, the pools full: nothing to do, no strip")
	say("Char.Vitals", {"hp": 80, "mp": 80})
	pass_time()
	check(strip.visible and words() == ["", "Rest", ""] and is_equal_approx(strip.cells[1].position.x, strip.cell_width() + QuickStrip.GAP),
		"the pools not full: Rest alone, in the second cell's place, the first left empty: %s" % [words()])
	check(strip.press(0) == false and sent.is_empty(), "the empty place takes no press")
	check(click(strip.cells[1]) == ["rest"], "a click on Rest sends `rest`")
	say("Char.Vitals", {"position": "resting"})
	say("Char.Vitals", FULL)
	pass_time(6.0)
	check(words() == ["Stand", "", ""] and KeyHints.hint_of(strip.cells[0]) == "Stand · rested", "resting, rested: Stand in the first cell: %s, '%s'"
		% [words(), KeyHints.hint_of(strip.cells[0])])
	say("Char.Vitals", {"position": "standing"})
	pass_time()
	check(not strip.visible, "standing again, rested: the strip is gone")

# -- Wake, Stand, Assist: the panel's own press -----------------------------------------------------

func the_chain() -> void:
	var before: int = panel.sends
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally", "fighting": 8},
		{"id": 7, "name": "an orc", "type": "npc"},
		{"id": 8, "name": "an orc", "type": "npc", "fighting": 21},
	])
	say("Char.Vitals", {"position": "sleeping"})
	pass_time()
	await settle(2)
	check(words()[0] == "Wake" and KeyHints.hint_of(strip.cells[0]) == "Wake · a fight in the room", "asleep while the group fights: Wake: %s" % [words()])
	check(click(strip.cells[0]) == ["wake"] and panel.sends == before + 1 and panel.made.waits(),
		"a click sends `wake`, once, by the panel's press: its counter and its wait")
	check(is_equal_approx(strip.cells[0].modulate.a, HudStyle.HELD_ALPHA) and strip.cells[0].text == "Wake", "while it waits the cell fades, its word whole")
	var mashed: Array[String] = []
	for press: int in range(5):
		clock_now += 0.1
		mashed.append_array(click(strip.cells[0]))
	check(mashed.is_empty() and panel.sends == before + 1, "clicks while it waits do nothing: %s" % [mashed])
	Answers.answer(strip)
	say("Char.Vitals", {"position": "sitting"})
	check(not panel.made.waits() and words()[0] == "Stand", "MUME answers (sitting): the ranking is taken afresh: %s" % [words()])
	check(click(strip.cells[0]) == ["stand"], "the next click sends `stand`")
	Answers.answer(strip)
	say("Char.Vitals", {"position": "standing"})
	check(words().slice(0, 2) == ["Assist", "Flee"] and KeyHints.hint_of(strip.cells[0]) == "Assist Gandalf",
		"standing, the leader fighting: the verb alone, whom in the hint: %s, '%s'" % [words(), KeyHints.hint_of(strip.cells[0])])
	playing = false
	look()
	check(not strip.visible and not strip.press(0) and sent.size() == 1, "out of the game: no strip, and no press")
	playing = true
	pass_time()
	check(click(strip.cells[0]) == ["assist gandalf"] and bar.waiting("assist"), "the next click sends `assist gandalf`, through the fight line's own wait")
	check(click(strip.cells[0]).is_empty() and act(bar.press_assist).is_empty(), "one wait: neither the cell nor the Assist button sends again")
	Answers.answer(strip)
	say("Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine"})
	check(not bar.waiting("assist") and not panel.made.waits() and panel.sends == before + 3, "MUME answers (an opponent): three clicks, three commands")

# -- The fight: an alternative's press, a state that is no action ------------------------------------

func the_fight() -> void:
	director.targets.select(8)
	pass_time()
	check(words() == ["Bash", "Flee", "Rescue"], "fighting: %s" % [words()])
	check(click(strip.cells[1]) == ["flee"], "a click on the second cell is the first alternative's press: `flee`")
	pass_time()
	check(click(strip.cells[2]).is_empty() and hud.notice().shown_text().contains("not yet"), "a click on Rescue, not possible now, sends nothing and says so: '%s'"
		% hud.notice().shown_text())
	say("Char.Vitals", {"bashed": true})
	model.heard(BASH_LINE)
	pass_time(0.2)
	check(words()[0].begins_with("Bashed ") and strip.cells[0].get_theme_color("font_color") == HudStyle.ink(null, &"warning") and strip.fits(words()[0]),
		"bashed: the state and its seconds in the warning colour, whole: %s" % [words()])
	check(click(strip.cells[0]).is_empty(), "and not at the wimpy its click sends nothing")
	say("Char.Vitals", {"bashed": false})
	model.heard("Your head stops stinging.")
	pass_time()

# -- Armed, then lit ----------------------------------------------------------------------------------

func armed() -> void:
	var before: int = all_sent
	check(words() == ["Bash", "Flee", "Rescue"] and style_of(strip.cells[1]) == "normal", "before: %s, plain" % [words()])
	right_click(strip.cells[1])
	check(model.is_armed("flee|") and style_of(strip.cells[1]) == "armed" and KeyHints.hint_of(strip.cells[1]) == "Flee · armed"
		and all_sent == before, "a right click on Flee arms it: the cell is outlined, its hint says so, nothing is sent")
	right_click(strip.cells[1])
	check(model.armed().is_empty() and style_of(strip.cells[1]) == "normal", "a right click on the armed cell takes it back")
	right_click(strip.cells[1])
	say("MMapper.Char.Stat", {"wimpy": 30})
	say("Char.Vitals", {"hp": 20})
	pass_time(0.6)
	check(words()[0] == "Flee" and style_of(strip.cells[0]) == "lit" and strip.cells[0].get_theme_color("font_color") == SmartPanel.WARM
		and KeyHints.hint_of(strip.cells[0]) == "Flee · NOW" and all_sent == before,
		"at the wimpy the armed Flee is the first cell, lit, and nothing was sent: %s, '%s'" % [words(), KeyHints.hint_of(strip.cells[0])])
	check(click(strip.cells[0]) == ["flee"] and model.armed().is_empty(), "the press flees, and it is armed no more")
	# The band's own button arms as well, and the strip shows it.
	say("Char.Vitals", {"hp": 100, "position": "standing", "opponent": null})
	say("Room.Chars.Set", [{"id": 21, "name": "*Gandalf*", "type": "ally"}, {"id": 8, "name": "an orc", "type": "npc"}])
	pass_time(6.0)
	arm_assist()
	pass_time()
	var at: int = words().find("Assist")
	check(model.is_armed("assist|gandalf") and at > 0 and style_of(strip.cells[at]) == "armed" and is_equal_approx(strip.cells[at].modulate.a, SmartPanel.NOT_YET_ALPHA),
		"a right click on the band's Assist, not possible now, arms it: its cell outlined and dim: %s" % [words()])
	say("Room.Chars.Update", {"id": 21, "fighting": 8})
	say("Room.Chars.Update", {"id": 8, "fighting": 21})
	pass_time(0.6)
	check(words()[0] == "Assist" and style_of(strip.cells[0]) == "lit" and all_sent == before + 1, "Gandalf fights: Assist is the first cell, lit, and nothing was sent")
	panel.cancel("assist|gandalf")
	say("Room.Chars.Set", [])
	say("Group.Set", [TESTER])
	pass_time()

# -- Every word whole ---------------------------------------------------------------------------------

## Every word a cell can be given: the ranking's rows (their `short`, else their words), the fight actions of
## both lists as their buttons say them, the place actions' first words, the states' words with seconds.
func every_word() -> PackedStringArray:
	var found: PackedStringArray = []
	var verbs: PackedStringArray = []
	for buttons: ActionButtons in [hud.skill_buttons, hud.spell_buttons]:
		for entry: Variant in buttons.entries:
			verbs.append(ActionButtons.short_of(entry as Dictionary))
	var places: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/place_actions.json"))
	var labels: PackedStringArray = []
	collect_labels(places, labels)
	for row: Dictionary in model.ranking:
		if bool(row.get("state", false)) and not row.has("short"):
			continue
		var word: String = str(row.get("short", row.get("words", "")))
		if word == "{fight_verb}":
			found.append_array(verbs)
		elif word == "{place_verb}":
			for label: String in labels:
				found.append(label.get_slice(" ", 0))
		else:
			found.append(word + (" 10" if row.has("timer") else ""))
	return found

func collect_labels(data: Variant, into: PackedStringArray) -> void:
	if data is Dictionary:
		for name: Variant in data:
			if str(name) == "label" and not str(data[name]) in into:
				into.append(str(data[name]))
			collect_labels(data[name], into)
	elif data is Array:
		for one: Variant in data:
			collect_labels(one, into)

func words_whole() -> void:
	var all: PackedStringArray = every_word()
	check(all.size() >= 20 and "Assist" in all and "Bash" in all and "Rescue" in all and "Melt" in all, "the words a cell can be given: %s" % [all])
	for size: Vector2 in [Vector2(1422.0, 800.0), Vector2(1280.0, 800.0)]:
		await laid_out(size)
		var cut: PackedStringArray = []
		for word: String in all:
			if word.contains("{") or word.is_empty() or not strip.fits(word):
				cut.append(word)
		check(cut.is_empty(), "%s: every word stands whole in a cell %.0f wide; cut: %s" % [size, strip.cell_width(), cut])
	for row: Dictionary in model.ranking:
		var word: String = str(row.get("short", row.get("words", "")))
		check(not word.contains(" ") or bool(row.get("state", false)), "the row %s shows one word: '%s'" % [row["id"], word])
	await laid_out(Vector2(1422.0, 800.0))

# -- The side panels and the log beside it -------------------------------------------------------------------

func the_room_under_it() -> void:
	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(200.0, 100.0)
	hud.add_side_panel(side)
	say("Char.Vitals", FULL)
	pass_time()
	await laid_out(Vector2(1422.0, 800.0))
	var place: float = hud.map_row.get_rect().end.y
	check(not strip.visible and is_equal_approx(hud.under_map(), place) and is_equal_approx(side.position.y, place + Hud.MARGIN),
		"switched on, with nothing to do: the side panel starts under the minimap, at %.0f" % side.position.y)
	say("Char.Vitals", {"hp": 80})
	pass_time()
	await laid_out(Vector2(1422.0, 800.0))
	check(strip.visible and is_equal_approx(side.position.y, place + Hud.MARGIN)
		and not side.get_rect().intersects(strip.get_rect()), "with the strip showing nothing moves, and the panel is clear of it: %s under %s" % [side.get_rect(), strip.get_rect()])
	var on_limit: float = hud.dock_limits().y
	console.set_expanded(true)
	await laid_out(Vector2(1422.0, 800.0))
	check(console.expanded and not console.get_rect().intersects(strip.get_rect()) and console.get_rect().end.x < strip.position.x,
		"the log opened up stands in the bottom left, clear of the strip over the action block: %s, the strip %s" % [console.get_rect(), strip.get_rect()])
	console.set_expanded(false)
	hud.set_map_large(true)
	await laid_out(Vector2(1422.0, 800.0))
	check(not strip.visible, "under the large map the strip is out of sight")
	hud.set_map_large(false)
	await laid_out(Vector2(1422.0, 800.0))
	check(strip.visible, "and back with the map in its corner")
	hud.set_quick_actions_shown(false)
	await laid_out(Vector2(1422.0, 800.0))
	check(is_equal_approx(side.position.y, place + Hud.MARGIN) and is_equal_approx(hud.dock_limits().y, on_limit),
		"switched off the side panel has not moved; the log, on the other side, may open as high as before")
	hud.set_quick_actions_shown(true)
	side.visible = false
	pass_time()

# -- Switched off again -------------------------------------------------------------------------------

func off_again() -> void:
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Set", [{"id": 21, "name": "*Gandalf*", "type": "ally"}, {"id": 8, "name": "an orc", "type": "npc", "fighting": "you"}])
	say("Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine", "hp": 100})
	director.targets.select(8)
	pass_time()
	pass_time()
	# The slot's own guard holds for the cell as for the panel: the first press after the room changed is stopped.
	check(click(strip.cells[0]).is_empty() and hud.notice().shown_text().contains("press again"),
		"the room just changed: the first press is stopped by the slot's own guard, which says so: '%s'" % hud.notice().shown_text())
	pass_time()
	var by_click: Array[String] = click(strip.cells[0])
	check(by_click.size() == 1 and by_click[0].begins_with("bash"), "the first cell's click sends the main action: %s" % [by_click])
	pass_time()
	right_click(strip.cells[2])
	check(model.armed().size() == 1, "Rescue armed")
	hud.set_quick_actions_shown(false)
	look()
	var before: int = panel.sends
	arm_assist()
	check(not strip.visible and not hud.quick_actions_shown() and not panel.wanted and model.armed().is_empty()
		and not strip.press(0) and panel.sends == before, "switched off: no strip, nothing armed, the press and the right click do nothing")
	hud.set_quick_actions_shown(true)
	pass_time()
	check(strip.visible and words()[0] == "Bash", "and on again it is back: %s" % [words()])

# -- Nothing by itself --------------------------------------------------------------------------------

func nothing_by_itself() -> void:
	var before: int = all_sent
	var seen: PackedStringArray = []
	for step: Array in [
		["Char.Vitals", {"position": "standing", "opponent": null, "hp": 90}],
		["Room.Chars.Update", {"id": 21, "fighting": 8}],
		["Char.Vitals", {"position": "sleeping"}],
		["Char.Vitals", {"position": "sitting"}],
		["Char.Vitals", {"position": "standing"}],
		["Char.Vitals", {"position": "fighting", "opponent": "an orc", "opponent-hits": "fine"}],
		["Char.Vitals", {"bashed": true, "hp": 20}],
		["Char.Vitals", {"bashed": false, "position": "sitting"}],
		["Char.Vitals", {"position": "standing", "opponent": null, "hp": 90}],
		["Room.Chars.Set", []],
	]:
		say(str(step[0]), step[1])
		model.heard(BASH_LINE)
		model.heard("Your head stops stinging.")
		pass_time(0.7)
		if not str(words()) in seen:
			seen.append(str(words()))
	check(all_sent == before, "a scripted fight, the strip showing %s: nothing is sent without a press" % [seen])
	check(seen.size() >= 5, "and the cells changed with it: %d rows of three" % seen.size())

# -- The menu and the kept setting --------------------------------------------------------------------

## The explorer with no map (as tests/menu_smoke.gd starts it): View › Quick actions is the switch, ticked as
## shipped, and the user settings keep it as it keeps Room description; a file without it means on.
func the_menu() -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle(4)
	var entry: MenuRegistry.Entry = app.hud.menu.registry.find(&"view.quick_actions")
	check(entry != null and entry.label == "Quick actions" and entry.path == SettingsWindow.PATH + "/" + SettingsWindow.INTERFACE and entry.kind == MenuRegistry.Kind.CHECK
		and entry.key.is_empty(), "Settings › Interface › Quick actions is a tick, with no key")
	if entry != null:
		check(bool(entry.state.call()) and app.hud.quick_actions_shown() and app.hud.strip.wanted and app.hud.smart.wanted
			and bool(app.settings.saved()["quick_strip"]), "ticked before any settings are read: the strip wanted, and so kept")
		entry.action.call()
		check(not bool(entry.state.call()) and not app.hud.strip.wanted and not app.hud.smart.wanted and app.settings.saved()["quick_strip"] == false,
			"chosen: unticked, nothing wanted, and kept as false")
		var kept: Dictionary = app.settings.saved()
		app.hud.set_quick_actions_shown(true)
		app.settings.restore_one(&"hud", kept)
		check(not app.hud.quick_actions_shown() and not bool(entry.state.call()), "the next start restores the stored false from the user settings: off")
		app.settings.restore_one(&"hud", {})
		check(not app.hud.quick_actions_shown() and not bool(entry.state.call()), "a file that says nothing of it: off (FEAT.60, hidden for now)")
		app.settings.restore_one(&"hud", {"quick_actions": true})
		check(not app.hud.quick_actions_shown(), "the old key's stored true no longer brings it back")
		app.settings.restore_one(&"hud", {"quick_strip": true})
		check(app.hud.quick_actions_shown() and app.hud.smart.wanted and bool(entry.state.call()), "a stored true under the new key: on")
	app.queue_free()
	await settle(2)
