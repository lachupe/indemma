# tier: fast
extends "res://tests/test_support.gd"

# The keeper's card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog", landing C), synthetic: the world scene on a small catalogue made
# here -- a room flagged SHOP, a plain lane, an unflagged bar, a clearing, two rooms flagged RENT -- a link that
# says it is attached, drives or only observes and records what would have been sent, the explorer's own trade
# windows over it, fed Room.Chars and the packages MMapper answers a trade with, named as MMapper names them.
#
# The role's verbs alone (SubjectVerbs.keeper()) and the offer's words (TradeState.offer_line()). Who is a keeper,
# as tests/keeper_button_smoke.gd held it before the word over a keeper's head went: the room's flags, the mob
# database, the keeper's own line, what MUME answered (kept in the mob database, marked observed live), a refusal
# kept with the character's race; the room menu's entries for the room's keepers, there for a click beside them
# and left out on a keeper, whose own verbs stand under his name instead; with no trade windows one line says so.
# That a keeper's card and the right-click menu on him have the same list for each role, the role's verbs first;
# that Trade and Practise open the window of the keeper clicked and that opening his card asks nothing. Of the
# innkeeper: that a direct click, on him or on his row, asks `inn.offer` once a visit, and Tab, a hover, the
# menu's opening, entering the room and the card going up again never do; the price line from MMapper.Inn.Offer;
# one rent button (FIX.241): Rent asks the price, and once it came the same button reads "Rent now" with the inn's
# warning one muted line under the price and no orange; that a press on it within ThingCard.ARM_GUARD is ignored and
# one after it sends `inn.rent` once; that closing the card puts it back to Rent; the dim line of a refused and of an
# unanswered asking, and that nothing is asked again by itself; that the offer goes when the character leaves its
# room and is not shown at the next inn, on the card or in the inn's dialog; that with two keepers the price stands
# on the card of the one the offer names, else of the one clicked; that observing, in a fight and with an MMapper
# that does not trade every role's verb is off with the reason; that a keeper who fights the player has none; that
# in Discovery mode a role's verbs are there once the role was seen in play (at once for a room's own Inn flag, whose
# innkeeper is offered his Rent); and that no word stands over a picked keeper's head any more.
#
#   ./run.sh --headless --script tests/keeper_card_smoke.gd

const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")

## A link that says it is attached, drives or only observes, and records what would have been sent.
const MARKS: PackedStringArray = ["Mark as friend", "Do not anger", "(Clear mark)"]
const CREATURE: PackedStringArray = ["Examine", "Ask", "Say", "Nod", "Group", "Track"]
## The rooms' people.
const ARMOURY: Array = [{"id": 11, "name": "a plump potter", "type": "npc"}, {"id": 12, "name": "a stray dog", "type": "npc"},
	{"id": 13, "name": "an elven tailor", "type": "npc"}]
const PONY: Array = [{"id": 51, "name": "the innkeeper", "type": "npc", "desc": "The innkeeper is here, polishing a mug."},
	{"id": 52, "name": "a hobbit", "type": "npc", "desc": "A hobbit sits here, smoking his pipe."}]
const FORSAKEN: Array = [{"id": 61, "name": "a landlord", "type": "npc", "desc": "A landlord leans on the bar."},
	{"id": 62, "name": "a barmaid", "type": "npc", "desc": "A barmaid carries a tray."}]
## The user's innkeeper of 2026-10-02, as MMapper sends it.
const OFFER: Dictionary = {"keeper": "The innkeeper", "perDayCopper": 26, "perDayText": "26 copper pennies",
	"lastsText": "You have enough money for seven months.", "said": "It will cost you 26 copper pennies per day."}
const PRICE_LINE: String = "26 copper a day · enough for seven months"

var failed: bool = false
var app: Node3D
var link: OfflineLink
var card: ThingCard
var keepers: Node
var trade: TradeState
var windows: TradeWindows
var people: RoomList
## The card's clock, which the test moves by hand.
var clock_now: float = 100.0
var presses: Array[StringName] = []
var model_press: Callable

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, name: String, mobflags: Array) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "mobflag": mobflags, "description": ["A room."]}, "exits": {}})

## The pointer at a point of the canvas.
func pointer(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await settle(2)

## A press and release at a point of the canvas, as the mouse gives it.
func click_at(at: Vector2) -> void:
	await pointer(at)
	var point: Vector2 = root.get_final_transform() * at
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

func open_card(at: Vector2, id: int) -> void:
	app.examine_popup.close()
	var lines: int = link.sent.size()
	await click_at(at)
	while link.sent.size() > lines:
		link.sent.remove_at(link.sent.size() - 1)
	app.examine_popup.close()
	card.click_figure(id)
	await settle(2)

## A key pressed and let go, as the keyboard gives it.
func key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await settle(2)

## The middle of the row of the people's list whose figure is `wanted`, on the canvas.
func row_point(wanted: int) -> Vector2:
	for index: int in range(people.rows.size()):
		if people.rows[index]["key"] == wanted:
			return people.get_global_rect().position + people.row_rect(index).get_center()
	check(false, "no row for %d in %s" % [wanted, people.text()])
	return Vector2.ZERO

## Where a figure of the room is on screen, at its chest.
func figure_point(id: int) -> Vector2:
	var view: EntityView = app.occupants.view_of(id)
	return app.get_viewport().get_camera_3d().unproject_position(view.global_position + Vector3(0.0, 1.0, 0.0))

## A point of the body's room on screen with no figure and no container under it.
func beside_point() -> Vector2:
	var hud: Hud = app.hud
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	for y: float in [0.5, 0.6, 0.4, 0.7, 0.3]:
		for x: float in [0.5, 0.4, 0.6, 0.3, 0.7, 0.45, 0.55, 0.35, 0.65]:
			var at: Vector2 = hud.free_rect.position + hud.free_rect.size * Vector2(x, y)
			if app.occupants.figure_at(at, camera) < 0 and card.container_at(at) < 0 and app.room_menu.room_at_screen(at) == app.body_view.body_room:
				return at
	check(false, "no point of the room beside its figures found")
	return hud.free_rect.get_center()

## Stands the player in a room with these people, as MMapper says where the character is.
func enter(room: String, there: Array) -> void:
	card.close()
	app.navigator.confirm_room(room, true)
	link.feed([[Protocol.MMAPPER_MAP_POSITION, {"serverId": 700 + int(room)}]])
	await settle(2)
	link.feed([ProtocolFrames.room_chars_set(there)])
	# Until everyone has walked to their place and the camera has come round: nobody's place on the screen, nor the
	# player's, has moved for ten frames (a hundred frames whatever happened, until 2026-10-08; the clicks below are
	# aimed at those places).
	await settle(3)
	var state: Dictionary = {"at": PackedVector2Array(), "still": 0}
	await await_until(func() -> bool:
		var camera: Camera3D = app.get_viewport().get_camera_3d()
		var at: PackedVector2Array = [camera.unproject_position(app.actor.global_position)]
		for id: Variant in app.occupants.views:
			var view: EntityView = app.occupants.views[id]
			if is_instance_valid(view):
				at.append(camera.unproject_position(view.global_position))
		var same: bool = at.size() == (state["at"] as PackedVector2Array).size()
		if same:
			for index: int in range(at.size()):
				same = same and at[index].distance_to(state["at"][index]) < 0.01
		state["still"] = int(state["still"]) + 1 if same else 0
		state["at"] = at
		return int(state["still"]) >= 10, 10.0, "the people of room %s standing still" % room)

## The trade requests sent since `from`, by their actions.
func asked(from: int = 0) -> PackedStringArray:
	var found: PackedStringArray = []
	for i: int in range(from, link.packages.size()):
		if link.packages[i][0] == Protocol.MMAPPER_TRADE_REQUEST:
			found.append(str(link.packages[i][1].get("action", "")))
	return found

## MMapper ends the request that is on its way.
func finish(status: String = "done", extra: Dictionary = {}) -> void:
	var id: String = trade.current
	if id.is_empty():
		check(false, "no request is on its way to be ended as %s" % status)
		return
	var op: Dictionary = {"id": id, "action": trade.operation(id)["action"], "status": status}
	op.merge(extra, true)
	link.feed([[Protocol.MMAPPER_TRADE_OPERATION, op]])

func creature(id: int) -> PackedStringArray:
	var words: PackedStringArray = CREATURE.duplicate()
	words.insert(words.find("Group"), "Follow %s" % RoomChars.title(app.room_chars.occupants[id]))
	return words

func read(verbs: Array[Dictionary]) -> PackedStringArray:
	return SubjectVerbs.read(verbs)

func verb_of(verbs: Array[Dictionary], id: StringName) -> Dictionary:
	for one: Dictionary in verbs:
		if one["id"] == id:
			return one
	return {}

## FEAT.58: a right-click on a figure opens the details dialog instead of a menu. Its buttons, as SubjectVerbs.read()
## writes a list ("(Open)" for a disabled one), with Examine, which opened the dialog, put back before Ask or Tell.
func dialog_words() -> PackedStringArray:
	var words: PackedStringArray = []
	for button: Node in app.examine_popup.actions.get_children() + app.examine_popup.foot.get_children():
		# Consider and Give are the dialog's own buttons, not figure verbs (FEAT.58 step 2).
		if button is Button and not str(button.name) in ["consider", "give"]:
			words.append("(%s)" % (button as Button).text if (button as Button).disabled else (button as Button).text)
	var at: int = -1
	for word: String in ["Ask", "(Ask)", "Tell", "(Tell)"]:
		if at < 0:
			at = words.find(word)
	words.insert(maxi(at, 0), "Examine" if app.examine_popup.examine_allowed else "(Examine)")
	return words

## A button of the open dialog pressed, by its text.
func press_dialog(text: String) -> bool:
	for button: Node in app.examine_popup.actions.get_children() + app.examine_popup.foot.get_children():
		if button is Button and (button as Button).text == text:
			(button as Button).pressed.emit()
			return true
	return false

## The room menu's entries under the heading `named`, as tests/thing_card_smoke.gd reads them: down to the next
## heading or the second line with no words (the first is the one over the marks).
func menu_words(named: String) -> PackedStringArray:
	if app.examine_popup.up():
		return dialog_words()
	var menu: PopupMenu = app.room_context
	var words: PackedStringArray = []
	var inside: bool = false
	var lines: int = 0
	for index: int in range(menu.item_count):
		if menu.is_item_separator(index):
			if menu.get_item_text(index) == named:
				inside = true
				lines = 0
			elif not menu.get_item_text(index).is_empty():
				inside = false
			else:
				lines += 1
				inside = inside and lines < 2
			continue
		if inside:
			words.append("(%s)" % menu.get_item_text(index) if menu.is_item_disabled(index) else menu.get_item_text(index))
	return words

## Every entry of the open room menu that is no heading.
func menu_all() -> PackedStringArray:
	if app.examine_popup.up():
		return dialog_words()
	var menu: PopupMenu = app.room_context
	var words: PackedStringArray = []
	for index: int in range(menu.item_count):
		if not menu.is_item_separator(index):
			words.append(menu.get_item_text(index))
	return words

func menu_id(text: String) -> int:
	var menu: PopupMenu = app.room_context
	for index: int in range(menu.item_count):
		if menu.get_item_text(index) == text and not menu.is_item_separator(index):
			return menu.get_item_id(index)
	return -1

func open_menu(at: Vector2) -> void:
	app.examine_popup.close()
	app.room_context.clear()
	app.room_menu.show_room_context(at)

func menu_on(id: int) -> PackedStringArray:
	app.examine_popup.close()
	app.room_context.clear()
	card.examine_dialog(id)
	return menu_words(RoomChars.bare_name(app.room_chars.occupants[id]))

func hide_menu() -> void:
	app.room_context.hide()
	await settle(2)

## The room's entries for its keepers, as the notables offer them for the player's room.
func menu_labels() -> Array[String]:
	var labels: Array[String] = []
	for entry: Array in keepers.context_items(Vector2.ZERO, app.body_view.body_room):
		labels.append(str(entry[0]))
	return labels

## The marks at the end of a figure's list, as they read: which are on depends on what the friend rules say of it.
func marks_of(id: int) -> PackedStringArray:
	var words: PackedStringArray = []
	for one: Dictionary in card.figure_verbs(id):
		if one["kind"] == SubjectVerbs.MARK:
			words.append(str(one["text"]) if bool(one["enabled"]) else "(%s)" % one["text"])
	return words

## The role's verbs at the head of a figure's list, as they read.
func role_words(id: int) -> PackedStringArray:
	var words: PackedStringArray = []
	for one: Dictionary in card.figure_verbs(id):
		if bool(one.get("role", false)):
			words.append(str(one["text"]) if bool(one["enabled"]) else "(%s)" % one["text"])
	return words

func run() -> void:
	lists_alone()
	await begin()
	await who_keeps()
	await shop_and_guild()
	await the_inn()
	await two_keepers()
	await refusals()
	await discovery()
	link.feed([ProtocolFrames.room_chars_set([])])
	await settle(2)
	app.contexts.commands._press = model_press
	print("keeper card smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

## The role's verbs and the offer's words from what is handed in alone.
func lists_alone() -> void:
	var shop: Array[Dictionary] = SubjectVerbs.keeper(["shopkeeper"])
	check(read(shop) == PackedStringArray(["Trade"]) and shop[0]["kind"] == SubjectVerbs.WINDOW and shop[0]["command"] == "shopkeeper"
		and shop[0]["hint"] == "opens the shop" and shop[0]["action"] == &"list" and shop[0]["role"] == true,
		"a shopkeeper: Trade, which opens the shop, asked of the action model as a list: %s" % [shop])
	var guild: Array[Dictionary] = SubjectVerbs.keeper(["guildmaster"])
	check(read(guild) == PackedStringArray(["Practise"]) and guild[0]["kind"] == SubjectVerbs.WINDOW and guild[0]["command"] == "guildmaster"
		and guild[0]["hint"] == "opens the guild" and guild[0]["action"] == &"practise", "a guildmaster: Practise, which opens the guild: %s" % [guild])
	var inn: Array[Dictionary] = SubjectVerbs.keeper(["innkeeper"])
	check(read(inn) == PackedStringArray(["Rent"]) and inn[0]["id"] == &"rent" and inn[0]["kind"] == SubjectVerbs.REQUEST and inn[0]["command"] == "inn.offer"
		and inn[0]["hint"] == SubjectVerbs.RENT_HINT and inn[0]["action"] == &"offer", "an innkeeper: Rent, which asks the price first: %s" % [inn])
	check(read(SubjectVerbs.keeper(["innkeeper"], {"asking": true})) == PackedStringArray(["(Rent)"]), "off while the answer is awaited")
	var priced: Array[Dictionary] = SubjectVerbs.keeper(["innkeeper"], {"priced": true})
	check(read(priced) == PackedStringArray(["Rent"]) and priced[0]["command"] == "inn.offer",
		"with a price known that its press did not ask: still Rent, which asks it: %s" % [priced])
	var armed: Array[Dictionary] = SubjectVerbs.keeper(["innkeeper"], {"priced": true, "armed": true})
	check(read(armed) == PackedStringArray(["Rent now"]) and armed[0]["id"] == &"rent" and armed[0]["kind"] == SubjectVerbs.REQUEST
		and armed[0]["command"] == "inn.rent" and armed[0]["action"] == &"rent" and not armed[0].has("warm") and armed[0]["hint"] == SubjectVerbs.RENT_NOW_HINT,
		"the price its press asked come: the same button, \"Rent now\", which rents (FIX.241): %s" % [armed])
	check(read(SubjectVerbs.keeper(["innkeeper"], {"priced": true, "armed": true, "renting": true})) == PackedStringArray(["(Rent now)"]),
		"off while the renting is asked")
	check(read(SubjectVerbs.keeper(["innkeeper", "guildmaster", "shopkeeper"])) == PackedStringArray(["Trade", "Practise", "Rent"]),
		"one who keeps all three: Trade, Practise, then the inn's")
	var why: String = "Observing: another client drives this session, so nothing is asked from here."
	check(read(SubjectVerbs.keeper(["shopkeeper", "guildmaster", "innkeeper"], {"priced": true, "armed": true}, why))
		== PackedStringArray(["(Trade)", "(Practise)", "(Rent now)"]), "with a reason why nothing may be asked, every one is off")
	check(SubjectVerbs.keeper([]).is_empty() and SubjectVerbs.keeper(["notable"]).is_empty(), "nobody's role, no verbs")
	var none: Array[Dictionary] = []
	var smith: Array[Dictionary] = SubjectVerbs.figure({"name": "a burly weaponsmith", "type": "npc"}, "weaponsmith", none, "", "", true, shop)
	check(read(smith) == PackedStringArray(["Trade"]) + CREATURE + MARKS, "a keeper's list: his role's verbs first, then a creature's: %s" % [read(smith)])
	var rows: Array = SubjectVerbs.rows(smith)
	check(rows.size() == 3 and read(rows[0]) == PackedStringArray(["Trade"]) and read(rows[1]) == CREATURE and read(rows[2]) == MARKS,
		"on a card in three rows: the role's, the creature's, the marks")
	check(SubjectVerbs.rows(SubjectVerbs.figure({"name": "a big orc", "type": "npc"}, "orc", none, "", "")).size() == 2
		and read(SubjectVerbs.parted(smith)[0]) == PackedStringArray(["Trade"]) + CREATURE, "a creature's in two; a menu has the role's with the others")
	# The offer's words, one function for the inn's dialog and the card.
	var offer: Dictionary = {"keeper": "The innkeeper", "per_day_copper": 26, "per_day_text": "26 copper pennies",
		"lasts_text": "You have enough money for seven months.", "confiscated": null}
	check(TradeState.offer_line(offer) == PRICE_LINE, "the card's line is MUME's own words: \"%s\"" % TradeState.offer_line(offer))
	var said: Dictionary = TradeState.offer_words(offer)
	check(said["price"] == "26c" and said["said"] == "26 copper pennies" and said["lasts"] == "You have enough money for seven months." and said["confiscated"] == "",
		"the same words in parts, as the inn's dialog writes them: %s" % [said])
	check(TradeState.offer_line({"per_day_copper": 24594, "per_day_text": "12 gold coins, 5 silver pennies, and 94 copper pennies",
		"lasts_text": "You have enough money for at least five years!"}) == "12 gold, 5 silver, and 94 copper a day · enough for at least five years",
		"a dear inn's line")
	check(TradeState.offer_line({"per_day_copper": 26, "per_day_text": "", "lasts_text": ""}) == "26c a day"
		and TradeState.offer_line({"per_day_copper": -1, "per_day_text": "", "lasts_text": "You cannot afford to stay."}) == "You cannot afford to stay."
		and TradeState.offer_line({}).is_empty() and TradeState.offer_words({"confiscated": ["a sword", "a shield"]})["confiscated"] == "a sword, a shield",
		"a number with no words is money; a line that does not begin as usual stands as it is; nothing known, nothing said")

## The world scene, the fake link, a character in the game, an MMapper that trades.
func begin() -> void:
	root.size = Vector2i(1280, 960)
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "The Armoury", ["SHOP"])
	add_room(map, "2", Vector3i(3, 0, 0), "A Quiet Lane", [])
	add_room(map, "3", Vector3i(6, 0, 0), "The Roadside Alehouse", [])
	add_room(map, "4", Vector3i(9, 0, 0), "A Clearing", [])
	add_room(map, "5", Vector3i(12, 0, 0), "The Prancing Pony", ["RENT"])
	add_room(map, "6", Vector3i(15, 0, 0), "The Forsaken Inn", ["RENT"])
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(3)
	app.catalogue = map
	app.overlay = MapOverlay.new()
	check_eq(BakedFixture.layout(map, app.overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, app.overlay), "", "the made-up map's edges and ways are baked")
	app.window.configure(map, app.overlay, "1")
	model_press = app.contexts.commands._press
	app.contexts.commands._press = func(action: StringName, about: Dictionary) -> bool:
		presses.append(action)
		return bool(model_press.call(action, about))
	card = app.thing_card
	keepers = app.keepers
	windows = app.trade_windows
	trade = windows.state
	people = app.hud.info.people_list
	card.clock = func() -> float: return clock_now
	check(keepers != null and keepers.get_script() == NotableMobsScript and keepers in app.context_providers, "the notables offer items in the room menu")
	check(card.keepers == keepers and card.trade == windows and card.roles.is_valid(), "the card knows the notables, the trade windows and how a figure's roles are read")
	check(not app.mob_db.persist, "the mob database is not written by the test")
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10, "race": "Man"})])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"})])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": true}]])
	await settle(2)
	check(trade.supported and trade.refusal().is_empty(), "MMapper trades, and nothing stands in the way of asking: \"%s\"" % trade.refusal())

## Who is a keeper, and the room menu's entries for the room's keepers (tests/keeper_button_smoke.gd's checks, which
## stood on the word over a keeper's head, on his card's verbs now).
func who_keeps() -> void:
	var database: MobDatabase = app.mob_db
	var db_before: String = FileAccess.get_file_as_string(MobDatabase.DEFAULT_PATH)
	# -- A SHOP room: its smith, its armourer, and a dog --
	await enter("1", ARMOURY)
	check(app.occupants.views.size() == 3, "the armoury's three are drawn: %d" % app.occupants.views.size())
	check(menu_labels() == ["Trade with Plump potter", "Trade with Elven tailor"],
		"the keepers of a SHOP room get Trade on the room menu, the dog nothing: %s" % [menu_labels()])
	check(keepers.keeper_sources(11, app.room_chars.occupants[11], "1") == {"shopkeeper": "room flags"},
		"the potter is known from the room's flags: %s" % [keepers.keeper_sources(11, app.room_chars.occupants[11], "1")])
	check(keepers.keeper_sources(13, app.room_chars.occupants[13], "1").get("shopkeeper") == "mob database",
		"the tailor from the mob database's shop flag, the stronger source: %s" % [keepers.keeper_sources(13, app.room_chars.occupants[13], "1")])
	check(keepers.context_items(Vector2.ZERO, "2").is_empty(), "nothing for a room other than the player's")
	check(role_words(11) == PackedStringArray(["Trade"]) and role_words(13) == PackedStringArray(["Trade"]) and role_words(12).is_empty(),
		"and on their cards the potter and the tailor have Trade, the dog nothing of the kind: %s" % [read(card.figure_verbs(12))])
	# The room's entries: there beside the keepers, left out on one.
	var beside: Vector2 = beside_point()
	open_menu(beside)
	check(app.room_context.visible and "Trade with Plump potter" in menu_all() and "Trade with Elven tailor" in menu_all(),
		"a right click beside the keepers lists the room's keepers: %s" % [menu_all()])
	var before: int = link.packages.size()
	app.room_menu.on_context_item(menu_id("Trade with Plump potter"))
	check(windows.shop.visible and windows.shop.keeper == "Plump potter" and asked(before) == PackedStringArray(["shop.list"]),
		"and its entry opens the shop of the one it names, which asks for the list: %s, %s" % [windows.shop.keeper, asked(before)])
	windows.close_all()
	await hide_menu()
	var on_smith: PackedStringArray = menu_on(11)
	check(on_smith == read(card.figure_verbs(11)) and on_smith == PackedStringArray(["Trade"]) + creature(11) + marks_of(11) and marks_of(11).size() == 3,
		"a right click on the smith lists his own verbs under his name, Trade first: %s" % [on_smith])
	check(not "Trade with Plump potter" in menu_all() and not "Trade with Elven tailor" in menu_all() and menu_all().count("Trade") == 1,
		"and leaves the room's entries for its keepers out: no keeper's verb is listed twice: %s" % [menu_all()])
	await hide_menu()
	menu_on(12)
	check(app.examine_popup.up() and not "Trade" in menu_all(), "a right click on the dog opens its dialog, with no Trade: %s" % [menu_all()])
	await hide_menu()

	# -- No trade windows --
	var real: TradeWindows = app.trade_windows
	app.trade_windows = null
	var logged: int = keepers.missing_windows
	keepers.context_items(Vector2.ZERO, app.body_view.body_room)
	app.room_menu.on_context_item(400)
	check(keepers.missing_windows == logged + 1, "with no trade windows one line says so")
	app.trade_windows = real
	await settle(2)

	# -- Observing: no entry for the room's keepers, and the keeper's own verb off --
	link.driving = false
	await settle(2)
	check(menu_labels().is_empty() and role_words(11) == PackedStringArray(["(Trade)"]), "while the client only observes, no entry, and Trade is off: %s" % [role_words(11)])
	link.driving = true
	await settle(2)
	check(menu_labels().size() == 2 and role_words(11) == PackedStringArray(["Trade"]), "driving again, both are back")

	# -- A plain room --
	await enter("2", [{"id": 21, "name": "a tall man", "type": "npc"}])
	check(menu_labels().is_empty() and role_words(21).is_empty(), "a man in a plain room gets no entry and no role's verb")

	# -- A keeper's own line --
	await enter("4", [{"id": 41, "name": "an old ranger", "type": "npc", "desc": "An old ranger is here, willing to teach his art."}])
	check(menu_labels() == ["Practise with Old ranger"] and role_words(41) == PackedStringArray(["Practise"]),
		"a guildmaster known by his room line anywhere: %s" % [menu_labels()])
	trade.keeper_answered.emit("the ranger", "innkeeper", false, "")
	await settle(2)
	check("Inn: Old ranger" in menu_labels() and role_words(41) == PackedStringArray(["Practise", "Rent"]),
		"an answer from the explorer's own TradeState is learnt, and he keeps two roles: %s, %s" % [menu_labels(), role_words(41)])

	# -- An unflagged bar that answered a list --
	await enter("3", [{"id": 31, "name": "a fat barman", "type": "npc"}])
	check(menu_labels().is_empty() and role_words(31).is_empty(), "a barman in a room the map flags nothing of is offered nothing")
	check(not "shop" in keepers.flag_words("3"), "and the panel says no shop: %s" % [keepers.flag_words("3")])
	trade.keeper_answered.emit("The barman", "shop", false, "")
	await settle(2)
	check(menu_labels() == ["Trade with Fat barman"] and role_words(31) == PackedStringArray(["Trade"]),
		"after MUME answers his list the room is a shop: %s" % [menu_labels()])
	check("shop" in keepers.flag_words("3"), "the room panel says shop: %s" % [keepers.flag_words("3")])
	var kept: Dictionary = database.seen_of("fat barman").get("keeper", {})
	check(str(kept.get("provenance", "")) == "observed live" and kept.get("roles", {}).get("mume:703", []) == ["shopkeeper"],
		"kept in the mob database, observed live: %s" % [kept])
	keepers.learn_keepers(database)
	await settle(2)
	check(menu_labels() == ["Trade with Fat barman"], "read back from the mob database, he is still a shop")

	# -- A refusal for the character's race --
	app.vitals.status["race"] = "Orc"
	var orc: Dictionary = keepers.character_standing()
	trade.keeper_answered.emit("the barman", "shop", true, "We don't serve your kind here!")
	await settle(2)
	kept = database.seen_of("fat barman").get("keeper", {})
	var refusals: Array = kept.get("refused", [])
	check(refusals.size() == 1 and str(refusals[0]["race"]) == str(orc["race"]) and not str(orc["race"]).is_empty()
		and str(refusals[0]["room"]) == "mume:703", "the refusal is kept with the race: %s" % [refusals])
	check(role_words(31).is_empty() and menu_labels().is_empty(), "a keeper known to refuse the character has no role's verb and no entry")
	keepers.learn_keepers(database)
	await settle(2)
	check(menu_labels().is_empty() and role_words(31).is_empty(), "and the refusal is read back from the mob database")
	app.vitals.status["race"] = "Elf"
	await settle(2)
	check(menu_labels() == ["Trade with Fat barman"] and role_words(31) == PackedStringArray(["Trade"]), "another race is still offered the shop")
	trade.keeper_answered.emit("the barman", "shop", false, "")
	app.vitals.status["race"] = "Orc"
	await settle(2)
	check(menu_labels().is_empty(), "serving an elf does not take back the orc's refusal")
	app.vitals.status["race"] = "Man"
	check(FileAccess.get_file_as_string(MobDatabase.DEFAULT_PATH) == db_before, "the mob database file is untouched")

## Trade and Practise: the card's and the menu's, the window of the keeper clicked, nothing asked by the card.
func shop_and_guild() -> void:
	await enter("1", ARMOURY)
	var before: int = link.packages.size()
	link.sent.clear()
	await open_card(figure_point(11), 11)
	check(card.up() and card.kind == ThingCard.FIGURE and card.key == 11 and app.combat.targets.shown == 11, "the card of the smith, selected by the click")
	check(read(card.verbs) == PackedStringArray(["Trade"]) + creature(11) + marks_of(11) and asked(before).is_empty() and link.sent.is_empty(),
		"a shopkeeper's card: Trade first, then a creature's verbs; opening it asks nothing: %s, %s" % [read(card.verbs), asked(before)])
	var trade_button: Button = card.button_of(&"trade")
	check(trade_button != null and not trade_button.disabled and trade_button.tooltip_text.is_empty() and KeyHints.hint_of(trade_button) == "opens the shop"
		and trade_button.get_global_rect().end.y <= card.button_of(&"examine").get_global_rect().position.y,
		"Trade is a word on a button in a row of its own over the others, what it does in its Alt hint, no tooltip")
	check(menu_on(11) == read(card.verbs), "the right-click menu on him has the same list: %s" % [menu_words("plump potter")])
	await hide_menu()
	# The world has no word over the picked keeper's head any more.
	var words: PackedStringArray = []
	for found: Node in app.find_children("*", "Label3D", true, false):
		if (found as Label3D).text in ["Trade", "Practise", "Inn"] or found.get_parent().name == "KeeperPlate":
			words.append((found as Label3D).text)
	var plate: Node = app.occupants.view_of(11).plate
	check(words.is_empty() and plate.get_node_or_null("KeeperPlate") == null and not "plate_id" in keepers and not keepers.has_method("update_plate"),
		"no word stands over the picked keeper's head: the plate is gone: %s" % [words])
	card.close()
	await open_card(row_point(11), 11)
	check(card.up() and card.key == 11, "his card, from his row")
	trade_button = card.button_of(&"trade")
	presses.clear()
	trade_button.pressed.emit()
	await settle(2)
	check(windows.shop.visible and windows.shop.keeper == "Plump potter" and asked(before) == PackedStringArray(["shop.list"]) and not card.up(),
		"Trade opens the shop of the keeper clicked, which asks for the list as it always did; the card goes: %s, %s" % [windows.shop.keeper, asked(before)])
	check(presses == [&"list"], "once the action model was asked, as a list: %s" % [presses])
	finish()
	windows.close_all()
	await open_card(row_point(13), 13)
	check(card.up() and card.key == 13 and read(card.verbs).slice(0, 1) == PackedStringArray(["Trade"]), "the tailor's card")
	card.button_of(&"trade").pressed.emit()
	await settle(2)
	check(windows.shop.visible and windows.shop.keeper == "Elven tailor", "his Trade opens his shop: %s" % windows.shop.keeper)
	finish()
	windows.close_all()
	# The menu's Trade does what the card's does.
	before = link.packages.size()
	menu_on(11)
	press_dialog("Trade")
	await settle(2)
	check(windows.shop.visible and windows.shop.keeper == "Plump potter" and asked(before) == PackedStringArray(["shop.list"]),
		"the menu's Trade opens the same window: %s" % windows.shop.keeper)
	finish()
	windows.close_all()
	# Where the model says no, nothing opens.
	var real_press: Callable = app.contexts.commands._press
	app.contexts.commands._press = func(_action: StringName, _about: Dictionary) -> bool: return false
	before = link.packages.size()
	await open_card(row_point(11), 11)
	card.button_of(&"trade").pressed.emit()
	check(not windows.shop.visible and asked(before).is_empty() and card.up(), "where the action model says no, the shop does not open and nothing is asked")
	app.contexts.commands._press = real_press
	card.close()

	# -- A guildmaster --
	await enter("4", [{"id": 41, "name": "an old ranger", "type": "npc", "desc": "An old ranger is here, willing to teach his art."},
		{"id": 42, "name": "a young scout", "type": "npc", "desc": "A young scout is here, willing to teach what little he knows."}])
	before = link.packages.size()
	await open_card(figure_point(42), 42)
	check(card.up() and card.key == 42 and read(card.verbs) == PackedStringArray(["Practise"]) + creature(42) + marks_of(42) and asked(before).is_empty(),
		"a guildmaster's card: Practise first; opening it asks nothing: %s" % [read(card.verbs)])
	check(KeyHints.hint_of(card.button_of(&"practise")) == "opens the guild" and menu_on(42) == read(card.verbs), "its hint says so, and the menu on him has the same list")
	await hide_menu()
	card.close()
	await open_card(row_point(42), 42)
	card.button_of(&"practise").pressed.emit()
	await settle(2)
	check(windows.guild.visible and windows.guild.keeper == "Young scout" and asked(before) == PackedStringArray(["guild.list"]) and not card.up(),
		"Practise opens the guild of the one clicked, which asks for the table: %s, %s" % [windows.guild.keeper, asked(before)])
	finish()
	windows.close_all()
	# The old ranger answered as an innkeeper too (who_keeps()): his card has both roles' verbs, and a click on him
	# asks the inn's price as on any innkeeper.
	before = link.packages.size()
	await open_card(row_point(41), 41)
	check(card.key == 41 and read(card.verbs).slice(0, 2) == PackedStringArray(["Practise", "(Rent)"]) and asked(before) == PackedStringArray(["inn.offer"]),
		"one who keeps a guild and an inn: Practise, then the inn's: %s, %s" % [read(card.verbs), asked(before)])
	check(menu_on(41) == read(card.verbs), "and the menu on him the same")
	await hide_menu()
	finish("refused", {"reason": "He has no rooms to let."})
	card.close()

## The innkeeper: when the price is asked and when not, the price line, Rent's two presses, what came to nothing.
func the_inn() -> void:
	var before: int = link.packages.size()
	link.sent.clear()
	await enter("5", PONY)
	check(asked(before).is_empty() and trade.room == "705", "entering an inn asks nothing")
	check(role_words(51) == PackedStringArray(["Rent"]) and role_words(52).is_empty(), "the innkeeper has Rent, the hobbit nothing: %s" % [role_words(51)])
	# What must not ask: a hover, Tab, a pick that is no click, the menu's opening.
	await pointer(figure_point(51))
	await settle(40)
	check(asked(before).is_empty() and not card.up(), "a rest of the pointer on him asks nothing")
	await key(KEY_TAB)
	await key(KEY_TAB)
	app.combat.targets.select(51)
	await settle(3)
	check(app.combat.targets.selected == 51 and asked(before).is_empty() and not card.up(), "Tab, and his being the target, ask nothing")
	var in_menu: PackedStringArray = menu_on(51)
	check(in_menu == PackedStringArray(["Rent"]) + creature(51) + marks_of(51) and in_menu == read(card.figure_verbs(51)) and asked(before).is_empty(),
		"the right-click menu on him has Rent first and asks nothing by opening: %s" % [in_menu])
	check(not "Inn: Innkeeper" in menu_all(), "and leaves the room's \"Inn: Innkeeper\" out: %s" % [menu_all()])
	await hide_menu()
	open_menu(beside_point())
	check("Inn: Innkeeper" in menu_all(), "which a right click beside him has, the way to the inn's dialog and Retire: %s" % [menu_all()])
	await hide_menu()
	check(asked(before).is_empty(), "nothing was asked of the keeper by any of it (the dialog's own examines aside)")

	# -- A direct click: the price is asked, once --
	presses.clear()
	await open_card(figure_point(51), 51)
	check(card.up() and card.key == 51 and asked(before) == PackedStringArray(["inn.offer"]), "a click on the innkeeper opens his card and asks the price: %s" % [asked(before)])
	check(presses.count(&"offer") == 1, "once the action model was asked, as an offer: %s" % [presses])
	check(ThingCard.ASKING in card.text() and card.text().split("\n")[-1] == ThingCard.ASKING and read(card.verbs) == PackedStringArray(["(Rent)"]) + creature(51) + marks_of(51),
		"while the answer is awaited the card says so, dim, and Rent is off: %s | %s" % [card.text().replace("\n", " / "), read(card.verbs)])
	var asking: Label = null
	for child: Node in card.column.get_children():
		if child is Label and (child as Label).text == ThingCard.ASKING:
			asking = child
	check(asking != null and asking.get_theme_color("font_color") == HudStyle.ink(null, &"text_dim"), "in the dim colour")
	check(KeyHints.hint_of(card.button_of(&"rent")) == SubjectVerbs.RENT_HINT and card.button_of(&"rent").tooltip_text.is_empty(), "Rent's hint says that it asks the price first")
	check(menu_on(51) == read(card.verbs), "the menu on him follows: %s" % [menu_words("innkeeper")])
	await hide_menu()
	await click_at(figure_point(51))
	check(not card.up(), "a second click closes the card")
	await open_card(figure_point(51), 51)
	check(card.up() and asked(before) == PackedStringArray(["inn.offer"]), "and the card going up again asks nothing more: %s" % [asked(before)])

	# -- The price --
	link.feed([[Protocol.MMAPPER_INN_OFFER, OFFER]])
	finish()
	await settle(2)
	check(trade.offer_here().get("room") == "705" and int(trade.offer_here().get("per_day_copper", -1)) == 26, "the offer is kept with its room: %s" % [trade.offer_here()])
	check(PRICE_LINE in card.text() and not ThingCard.ASKING in card.text() and read(card.verbs) == PackedStringArray(["Rent"]) + creature(51) + marks_of(51),
		"the card reads MUME's own words for the price, and has Rent: %s | %s" % [card.text().replace("\n", " / "), read(card.verbs)])
	var price: Label = null
	for child: Node in card.column.get_children():
		if child is Label and (child as Label).text == PRICE_LINE:
			price = child
	check(price != null and price.get_theme_color("font_color") == HudStyle.ink(null, &"text") and price.get_theme_font_size("font_size") == HudStyle.BODY_SIZE,
		"the price in the text's own colour and the body's size")
	check(menu_on(51) == read(card.verbs), "the menu on him has Rent too: %s" % [menu_words("innkeeper")])
	await hide_menu()
	card.close()
	await open_card(figure_point(51), 51)
	check(card.up() and asked(before) == PackedStringArray(["inn.offer"]), "with the price known a click asks nothing")
	windows.open_inn("Innkeeper")
	check(windows.inn.quote.text == "Rent per day:  (26 copper pennies)" and windows.inn.rent_money.words() == "26c" and windows.inn.lasts.text == "You have enough money for seven months.",
		"the inn's dialog writes the same offer from the same words: %s" % windows.inn.quote.text)
	windows.close_all()

	# -- Rent: one button (FIX.241, the user 2026-10-17): Rent asks the price, then the same button reads "Rent now" --
	var rent: Button = card.button_of(&"rent")
	check(rent.text == "Rent" and KeyHints.hint_of(rent) == SubjectVerbs.RENT_HINT and not TradeWindows.InnDialogScript.RENT_WARNING in card.text(),
		"before Rent is pressed: Rent, and no warning")
	var rent_at: Rect2 = rent.get_global_rect()
	before = link.packages.size()
	await click_at(rent_at.get_center())
	check(asked(before) == PackedStringArray(["inn.offer"]) and read(card.verbs) == PackedStringArray(["(Rent)"]) + creature(51) + marks_of(51),
		"a press on Rent asks the price, and waits for it: %s | %s" % [asked(before), read(card.verbs)])
	link.feed([[Protocol.MMAPPER_INN_OFFER, OFFER]])
	finish()
	await settle(3)
	check(card.up() and read(card.verbs) == PackedStringArray(["Rent now"]) + creature(51) + marks_of(51) and card.button_of(&"rent_now") == null,
		"the price come, the same button reads \"Rent now\"; no second one beside it: %s" % [read(card.verbs)])
	rent = card.button_of(&"rent")
	check(rent.get_theme_color("font_color") == HudStyle.ink(null, &"text") and KeyHints.hint_of(rent) == SubjectVerbs.RENT_NOW_HINT and rent.tooltip_text.is_empty(),
		"in the text's own colour, no orange, its hint saying that it rents")
	check(rent.get_global_rect().position.distance_to(rent_at.position) < 1.0,
		"it stays where it was pressed: %s was %s" % [rent.get_global_rect(), rent_at])
	var price_label: Label = null
	var warning: Label = null
	for child: Node in card.column.get_children():
		if child is Label and (child as Label).text == PRICE_LINE:
			price_label = child
		if child is Label and (child as Label).text == TradeWindows.InnDialogScript.RENT_WARNING:
			warning = child
	check(warning != null and price_label != null and warning.get_theme_color("font_color") == HudStyle.ink(null, &"text_dim")
		and warning.get_index() > price_label.get_index() and warning.get_global_rect().end.y <= rent.get_global_rect().position.y + 0.5,
		"the inn's warning, one muted line under the price, over the button: %s" % [warning.get_global_rect() if warning != null else Rect2()])
	check(card.world_rect().encloses(card.card.get_global_rect()) and not card.card.get_global_rect().intersects(card.subject_rect()),
		"the card still stands in the world's part of the screen and off the innkeeper: %s" % card.card.get_global_rect())
	# A double click on Rent: the second click falls on "Rent now", deaf to a press so soon.
	before = link.packages.size()
	clock_now += ThingCard.ARM_GUARD - 0.01
	card.button_of(&"rent").pressed.emit()
	check(asked(before).is_empty() and card.button_of(&"rent").text == "Rent now", "a press within %.1f s of its change does nothing" % ThingCard.ARM_GUARD)
	# No timer: it stays while the card is up.
	clock_now += 600.0
	card.step(600.0)
	await settle(30)
	check(card.up() and card.button_of(&"rent").text == "Rent now" and asked(before).is_empty(), "it stays while the card is up, however long, and rents nothing by itself")
	# Closing puts it back to Rent.
	card.close()
	await open_card(row_point(51), 51)
	check(card.up() and read(card.verbs).slice(0, 2) == PackedStringArray(["Rent", "Examine"]) and not TradeWindows.InnDialogScript.RENT_WARNING in card.text(),
		"closing the card puts the button back to Rent, the warning gone: %s" % [read(card.verbs)])
	check(not card.rent_now(51) and asked(before).is_empty(), "and nothing rents without it")
	# The dialog's Rent: the card comes up, the price is asked, then "Rent now" there too.
	card.close()
	menu_on(51)
	press_dialog("Rent")
	await settle(2)
	check(card.up() and card.key == 51 and asked(before) == PackedStringArray(["inn.offer"]), "the dialog's Rent asks the price on his card: %s" % [asked(before)])
	link.feed([[Protocol.MMAPPER_INN_OFFER, OFFER]])
	finish()
	await settle(2)
	check(card.button_of(&"rent") != null and card.button_of(&"rent").text == "Rent now", "and the button then reads \"Rent now\"")
	card.button_of(&"rent").pressed.emit()
	check(asked(before) == PackedStringArray(["inn.offer"]), "which is deaf to a press so soon there too")
	clock_now += ThingCard.ARM_GUARD + 0.01
	var real_press: Callable = app.contexts.commands._press
	app.contexts.commands._press = func(_action: StringName, _about: Dictionary) -> bool: return false
	card.button_of(&"rent").pressed.emit()
	check(asked(before) == PackedStringArray(["inn.offer"]) and card.button_of(&"rent").text == "Rent now", "where the action model says no, nothing is rented")
	app.contexts.commands._press = real_press
	presses.clear()
	card.button_of(&"rent").pressed.emit()
	check(asked(before) == PackedStringArray(["inn.offer", "inn.rent"]) and presses == [&"rent"],
		"a press after that rents: `inn.rent`, once, once the action model was asked: %s" % [asked(before)])
	check(windows.inn.mine.has(trade.current), "asked as the inn's dialog asks it once confirmed (its own ask())")
	check(ThingCard.RENTING in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["(Rent)"]),
		"the card says that it rents, and Rent waits: %s | %s" % [card.text().replace("\n", " / "), read(card.verbs)])
	card.press(0)
	check(asked(before) == PackedStringArray(["inn.offer", "inn.rent"]), "a press on it meanwhile does nothing")
	finish("refused", {"reason": "The innkeeper says 'You cannot rent while your horse is here.'"})
	await settle(2)
	check("You cannot rent while your horse is here." in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["Rent"])
		and asked(before) == PackedStringArray(["inn.offer", "inn.rent"]),
		"refused, the card says why in MMapper's words and Rent is back; nothing is asked again: %s" % card.text().replace("\n", " / "))
	# With the card unable to come up (Space held: the click escapes), the dialog's Rent opens the inn's dialog.
	card.close()
	menu_on(51)
	app.input_controller._aiming = true
	press_dialog("Rent")
	app.input_controller._aiming = false
	await settle(2)
	check(not card.up() and windows.inn.visible and windows.inn.keeper == "Innkeeper" and asked(before) == PackedStringArray(["inn.offer", "inn.rent"]),
		"where the card cannot come up, the dialog's Rent opens the inn's dialog, which asks before it rents too")
	windows.close_all()

	# -- Leaving the room: the offer goes, and the next visit asks again, once --
	await enter("2", [{"id": 21, "name": "a tall man", "type": "npc"}])
	check(trade.inn_offer.is_empty() and trade.offer_here().is_empty() and trade.room == "702", "leaving the inn drops its offer")
	before = link.packages.size()
	await enter("5", PONY)
	check(asked(before).is_empty() and role_words(51) == PackedStringArray(["Rent"]), "back in the inn nothing is asked by entering, and the price is not known: %s" % [role_words(51)])
	# Another request is on its way: the click's asking is refused here, and says so.
	windows.open_trophies()
	check(trade.busy() and asked(before) == PackedStringArray(["char.trophies"]), "the trophies are being asked for")
	await open_card(row_point(51), 51)
	check(card.up() and asked(before) == PackedStringArray(["char.trophies"]) and "Waiting for MMapper to finish the trophies." in card.text()
		and read(card.verbs).slice(0, 1) == PackedStringArray(["Rent"]),
		"a click on his row while another request runs asks nothing; the dim line says why, and Rent is there: %s" % card.text().replace("\n", " / "))
	finish()
	windows.close_all()
	clock_now += 60.0
	card.step(60.0)
	await settle(40)
	await open_card(row_point(51), 51)
	await open_card(row_point(51), 51)
	check(card.up() and asked(before) == PackedStringArray(["char.trophies"]), "nothing is asked again by itself, nor by the card going up again: %s" % [asked(before)])
	card.button_of(&"rent").pressed.emit()
	check(asked(before) == PackedStringArray(["char.trophies", "inn.offer"]) and ThingCard.ASKING in card.text() and not "Waiting" in card.text(),
		"a press on Rent asks: %s" % [asked(before)])
	# Unanswered: after TradeState's ten seconds the dim line says so, and nothing is asked again.
	trade.operations[trade.current]["heard_at"] = trade.now() - TradeState.FIRST_ANSWER_S - 1.0
	trade.expire()
	await settle(2)
	check(not trade.busy() and "No answer from MMapper." in card.text() and not ThingCard.ASKING in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["Rent"]),
		"unanswered for %d s: the dim line says so and Rent asks again when pressed: %s" % [int(TradeState.FIRST_ANSWER_S), card.text().replace("\n", " / ")])
	clock_now += 600.0
	card.step(600.0)
	await settle(60)
	check(asked(before) == PackedStringArray(["char.trophies", "inn.offer"]), "nothing retries by itself: %s" % [asked(before)])
	card.button_of(&"rent").pressed.emit()
	finish("refused", {"reason": "unsupported"})
	await settle(2)
	check(asked(before).size() == 3 and "MMapper does not do this yet." in card.text(), "an MMapper that does not ask the price yet is said so: %s" % card.text().replace("\n", " / "))
	# The menu's Rent asks too, and brings the card up to read the answer on.
	card.close()
	trade.unsupported.clear()
	menu_on(51)
	press_dialog("Rent")
	await settle(2)
	check(asked(before).size() == 4 and asked(before)[-1] == "inn.offer" and card.up() and card.key == 51 and ThingCard.ASKING in card.text(),
		"the menu's Rent asks, the choice being the press, and the card comes up for the answer")
	link.feed([[Protocol.MMAPPER_INN_OFFER, OFFER]])
	finish()
	await settle(2)
	check(PRICE_LINE in card.text(), "which it shows")

## The offer belongs to its room, and with two keepers to the one it names.
func two_keepers() -> void:
	check(not trade.offer_here().is_empty(), "the Pony's offer is known")
	var before: int = link.packages.size()
	await enter("6", FORSAKEN)
	check(trade.offer_here().is_empty() and trade.inn_offer.is_empty(), "at the next inn the last inn's offer is gone")
	check(role_words(61) == PackedStringArray(["Rent"]) and role_words(62) == PackedStringArray(["Rent"]), "both of its keepers have Rent, neither a price")
	windows.open_inn("Landlord")
	check(not "26" in windows.inn.quote.text and windows.inn.quote.text.begins_with("Offer asks") and windows.inn.lasts.text.is_empty(),
		"and the inn's dialog shows no stale offer: \"%s\"" % windows.inn.quote.text)
	windows.close_all()
	await open_card(figure_point(61), 61)
	check(card.up() and card.key == 61 and asked(before) == PackedStringArray(["inn.offer"]) and not PRICE_LINE in card.text() and ThingCard.ASKING in card.text(),
		"a click on the landlord asks this inn's price, and the Pony's is not on his card: %s" % card.text().replace("\n", " / "))
	# MUME decides who answers a bare `offer`: here the barmaid.
	link.feed([[Protocol.MMAPPER_INN_OFFER, {"keeper": "The barmaid", "perDayCopper": 40, "perDayText": "40 copper pennies",
		"lastsText": "You have enough money for five months."}]])
	finish()
	await settle(2)
	check(not "40 copper" in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["Rent"]),
		"the offer names the barmaid: the landlord's card has no price: %s" % card.text().replace("\n", " / "))
	await open_card(row_point(62), 62)
	check(card.key == 62 and "40 copper a day · enough for five months" in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["Rent"])
		and asked(before) == PackedStringArray(["inn.offer"]),
		"it stands on hers, with Rent; a click on her asks nothing, the room's offer being known: %s" % card.text().replace("\n", " / "))
	# An offer that names nobody: on the card of the one who was clicked.
	await enter("2", [{"id": 21, "name": "a tall man", "type": "npc"}])
	before = link.packages.size()
	await enter("6", FORSAKEN)
	await open_card(row_point(62), 62)
	check(asked(before) == PackedStringArray(["inn.offer"]), "another visit: a click on the barmaid asks")
	link.feed([[Protocol.MMAPPER_INN_OFFER, {"keeper": "", "perDayCopper": 40, "perDayText": "40 copper pennies", "lastsText": ""}]])
	finish()
	await settle(2)
	check(card.key == 62 and "40 copper a day" in card.text(), "an offer that names nobody stands on the card of the one clicked: %s" % card.text().replace("\n", " / "))
	await open_card(row_point(61), 61)
	check(card.key == 61 and not "40 copper" in card.text() and asked(before) == PackedStringArray(["inn.offer"]), "and not on the other's")
	# An answer that comes after the character walked on is not the new room's.
	await enter("5", PONY)
	before = link.packages.size()
	await open_card(row_point(51), 51)
	check(asked(before) == PackedStringArray(["inn.offer"]), "at the Pony again the price is asked")
	await enter("2", [{"id": 21, "name": "a tall man", "type": "npc"}])
	link.feed([[Protocol.MMAPPER_INN_OFFER, OFFER]])
	finish()
	check(trade.offer_here().is_empty() and trade.inn_offer.is_empty(), "an answer that comes once the character has walked on is not kept")
	# A place MMapper cannot name is another place too.
	await enter("5", PONY)
	await open_card(row_point(51), 51)
	link.feed([[Protocol.MMAPPER_INN_OFFER, OFFER]])
	finish()
	check(not trade.offer_here().is_empty(), "the Pony's offer again")
	link.feed([[Protocol.MMAPPER_MAP_POSITION, {"name": "A Place Off The Map"}]])
	await settle(2)
	check(trade.offer_here().is_empty() and trade.room.is_empty(), "a position MMapper cannot name drops it as well")

func refusals() -> void:
	await enter("5", PONY)
	var before: int = link.packages.size()
	link.driving = false
	await open_card(row_point(51), 51)
	var why: String = "Observing: another client drives this session, so nothing is asked from here."
	check(card.up() and asked(before).is_empty() and why in card.text() and read(card.verbs) == PackedStringArray(["(Rent)", "(Examine)", "(Ask)", "(Say)", "(Nod)", "(Follow Innkeeper)", "(Group)", "(Track)"]) + marks_of(51),
		"observing, a click on the innkeeper asks nothing; the card says why, dim, and has Rent, off: %s | %s" % [card.text().replace("\n", " / "), read(card.verbs)])
	var reason: Label = null
	for child: Node in card.column.get_children():
		if child is Label and (child as Label).text == why:
			reason = child
	check(reason != null and reason.get_theme_color("font_color") == HudStyle.ink(null, &"text_dim"), "in the dim colour")
	check(menu_on(51) == read(card.verbs), "the menu on him the same: %s" % [menu_words("innkeeper")])
	await hide_menu()
	card.press(0)
	check(asked(before).is_empty(), "a press on it does nothing")
	link.driving = true
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	await settle(30)
	check(asked(before).is_empty() and not why in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["Rent"]),
		"driving again the reason goes and Rent is on; nothing was asked by itself: %s" % card.text().replace("\n", " / "))
	card.button_of(&"rent").pressed.emit()
	link.feed([[Protocol.MMAPPER_INN_OFFER, OFFER]])
	finish()
	await settle(2)
	check(asked(before) == PackedStringArray(["inn.offer"]) and PRICE_LINE in card.text(), "Rent asks, and the price comes")
	link.driving = false
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	check(PRICE_LINE in card.text() and why in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["(Rent now)"]),
		"observing with the price known: the price, the reason, and Rent now off: %s" % card.text().replace("\n", " / "))
	link.driving = true
	# An MMapper that does not trade.
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 0, "echo": true}]])
	await settle(2)
	check("MMapper does not trade yet" in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["(Rent now)"]),
		"with an MMapper that does not trade: the reason, and Rent off: %s" % card.text().replace("\n", " / "))
	await enter("1", ARMOURY)
	await open_card(row_point(11), 11)
	check(card.up() and "MMapper does not trade yet" in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["(Trade)"]) and menu_on(11) == read(card.verbs),
		"a shopkeeper's Trade is off for the same reason, on his card and in the menu: %s" % card.text().replace("\n", " / "))
	await hide_menu()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": true}]])
	# A pass phrase being typed.
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": false}]])
	await settle(2)
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	check(not app.contexts.session.remote_echo(), "MMapper says a pass phrase is being typed")
	if not app.contexts.session.remote_echo():
		check("Not while a password is being typed." in card.text() and read(card.verbs).slice(0, 1) == PackedStringArray(["(Trade)"]),
			"while a pass phrase is typed, the same: %s" % card.text().replace("\n", " / "))
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": true}]])
	await settle(2)
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	check(read(card.verbs).slice(0, 1) == PackedStringArray(["Trade"]), "and on again after")
	# A fight: no figure's card, and the menu's role's verbs off.
	await enter("5", PONY)
	before = link.packages.size()
	app.combat_camera.delay = 3600.0
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": 52, "fighting": "you", "position": "fighting"}]])
	link.feed([ProtocolFrames.char_vitals({"opponent": "a hobbit", "position": "fighting"})])
	await settle(4)
	check(card.ctx.session.gate.in_fight_self() and windows.gate() == "Not in a fight.", "a fight with the hobbit")
	await click_at(row_point(51))
	check(not card.up() and app.examine_popup.up() and app.combat.targets.shown == 51 and asked(before).is_empty(), "in a fight a click on the innkeeper selects him and opens his dialog, and asks nothing")
	check(menu_on(51) == PackedStringArray(["(Rent)"]) + creature(51) + marks_of(51) and menu_words("innkeeper") == read(card.figure_verbs(51)),
		"the menu on him has his role's verb off: %s" % [menu_words("innkeeper")])
	await hide_menu()
	# The innkeeper himself fights the player: no role's verbs at all.
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": 51, "fighting": "you", "position": "fighting"}]])
	await settle(3)
	check(role_words(51).is_empty() and menu_on(51) == CREATURE + marks_of(51), "a keeper who fights the player has no role's verbs: %s" % [menu_words("innkeeper")])
	check(not "Inn: Innkeeper" in menu_all(), "nor are the room's entries listed on him")
	await hide_menu()
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": 51, "fighting": null, "position": "standing"}]])
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": 52, "fighting": null, "position": "standing"}]])
	link.feed([ProtocolFrames.char_vitals({"opponent": "", "position": "standing"})])
	app.combat_camera.delay = 0.0
	await settle(60)
	check(not card.ctx.session.gate.in_fight_self() and role_words(51) == PackedStringArray(["Rent"]) and asked(before).is_empty(), "the fight over, his Rent is back, and nothing was asked")

## Discovery mode: the role and its verbs only where seen in play.
func discovery() -> void:
	await enter("6", FORSAKEN)
	var before: int = link.packages.size()
	check(role_words(61) == PackedStringArray(["Rent"]), "with Discovery mode off the landlord has Rent")
	app.profile = {"mode": "explorer"}
	app.refresh_present()
	check(app.discovery.discovery_enabled() and role_words(61) == PackedStringArray(["Rent"]),
		"in Discovery mode the room's Inn flag still gives its standing keeper Rent: %s" % [read(card.figure_verbs(61))])
	check(role_words(62) == PackedStringArray(["Rent"]), "the barmaid, whose offer MUME gave this character here (two_keepers()), was seen in play and has hers: %s" % [role_words(62)])
	check(keepers.roles_seen_in_play(61, app.room_chars.occupants[61]) == ["innkeeper"] and keepers.offered_roles(61, app.room_chars.occupants[61]) == ["innkeeper"],
		"the room's Inn flag counts as seen for its standing keeper")
	await open_card(row_point(61), 61)
	check(card.up() and read(card.verbs).slice(0, 1) == PackedStringArray(["(Rent)"]) and asked(before) == PackedStringArray(["inn.offer"]) and people.rows[0]["state"] == "innkeeper",
		"a click on him asks the price at once and his card shows it: %s, asked %s" % [read(card.verbs), asked(before)])
	check(menu_on(61) == read(card.verbs) and not "Inn: Landlord" in menu_all(), "the menu on him the same, without the room's entries")
	await hide_menu()
	finish("done")
	trade.keeper_answered.emit("The landlord", "innkeeper", false, "")
	await settle(3)
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	check(keepers.roles_seen_in_play(61, app.room_chars.occupants[61]) == ["innkeeper"] and role_words(61) == PackedStringArray(["Rent"])
		and people.rows[0]["state"] == "innkeeper" and read(card.verbs).slice(0, 1) == PackedStringArray(["Rent"]),
		"once MUME has answered him he is an innkeeper, on his card and his row: %s" % [role_words(61)])
	check(not PRICE_LINE in card.text() and not "copper" in card.text(), "and the card shows no price until the offer is answered: none yet")
	await enter("4", [{"id": 42, "name": "a young scout", "type": "npc", "desc": "A young scout is here, willing to teach what little he knows."},
		{"id": 43, "name": "a fat merchant", "type": "npc", "desc": "A fat merchant is here, waiting to buy or sell some goods."}])
	check(role_words(42) == PackedStringArray(["Practise"]) and role_words(43) == PackedStringArray(["Trade"]),
		"one the room's own line says teaches, or buys and sells, has his role's verb in Discovery mode: %s, %s" % [role_words(42), role_words(43)])
	await enter("1", ARMOURY)
	check(role_words(11).is_empty() and role_words(13).is_empty(), "the potter of a room flagged SHOP and the mob database's tailor have none")
	app.profile = {}
	app.refresh_present()
	check(role_words(11) == PackedStringArray(["Trade"]), "and with Discovery mode off again they have")
