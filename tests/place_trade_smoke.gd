# tier: fast
extends "res://tests/test_support.gd"

# Shops and guilds reachable without clicking a keeper (FIX.33, the user's live test of 2026-10-03): a stable has no
# keeper figure, some guildmasters walk about, and which shop serves a character depends on its race. The room
# card's header has Trade and Practise (InfoBar.show_place_verbs(), kept by NotableMobs.place_roles()) wherever the
# map's flags say shop or guild, the room has a stable (the STABLE load flag), a keeper of the role stands in it, or
# MUME answered a `list` or a `prac` there; a press opens the same window a keeper's Trade or Practise opens, which
# asks MMapper (`shop.list`, `guild.list`) and shows MUME's refusal. Nothing while this client only observes. The
# Character menu's Shop and Guild follow.
#
# Synthetic: the world scene on a small catalogue made here, a link that drives or observes and records what would
# be sent.
#
#   ./run.sh --headless --script tests/place_trade_smoke.gd

## A link that says it is attached, drives or only observes, and records what would have been sent.
var failed: bool = false
var app: Node3D
var link: OfflineLink
var keepers: Node
var windows: TradeWindows
var trade: TradeState
var info: InfoBar

func add_room(map: MapCatalogue, id: String, cell: Vector3i, name: String, mobflags: Array, loadflags: Array = []) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "mobflag": mobflags, "loadflag": loadflags, "description": ["A room."]}, "exits": {}})

func enter(room: String, there: Array = []) -> void:
	app.navigator.confirm_room(room, true)
	link.feed([[Protocol.MMAPPER_MAP_POSITION, {"serverId": 700 + int(room)}]])
	await settle(2)
	link.feed([ProtocolFrames.room_chars_set(there)])
	await settle(30)
	await worked_out()

## Past the next time the notables work the header's verbs out again (NotableMobs.PLACE_EVERY, real time).
func worked_out() -> void:
	await create_timer(keepers.PLACE_EVERY + 0.1).timeout
	await settle(2)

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
		return
	var op: Dictionary = {"id": id, "action": trade.operation(id)["action"], "status": status}
	op.merge(extra, true)
	link.feed([[Protocol.MMAPPER_TRADE_OPERATION, op]])

func press(word: String) -> void:
	for child: Node in info.place_verbs.get_children():
		if child is Button and (child as Button).text == word:
			(child as Button).pressed.emit()
			return
	check(false, "no %s on the room card's header" % word)

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "The Stables", [], ["STABLE"])
	add_room(map, "2", Vector3i(3, 0, 0), "The Rangers' Lodge", ["RANGER_GUILD"])
	add_room(map, "3", Vector3i(6, 0, 0), "A Quiet Lane", [])
	add_room(map, "4", Vector3i(9, 0, 0), "The Roadside Alehouse", [])
	add_room(map, "5", Vector3i(12, 0, 0), "A Market Square", [])
	add_room(map, "6", Vector3i(15, 0, 0), "The Armoury", ["WEAPON_SHOP"])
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
	app.window.configure(map, app.overlay, "1")
	keepers = app.keepers
	windows = app.trade_windows
	trade = windows.state
	info = app.hud.info
	check(not app.mob_db.persist, "the mob database is not written by the test")
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10, "race": "Man"})])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"})])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": true}]])
	await settle(2)

	# -- A stable with no keeper: Trade on the header, opening the shop, which asks `list` --
	await enter("1")
	check(keepers.place_roles() == ["shopkeeper"] and info.place_verbs_read() == PackedStringArray(["Trade"]) and info.place_verbs.visible,
		"a stable with no keeper to click has Trade on the room card's header: %s" % [info.place_verbs_read()])
	var before: int = link.packages.size()
	press("Trade")
	check(windows.shop.visible and asked(before) == PackedStringArray(["shop.list"]), "Trade opens the shop, which asks MUME's list: %s" % [asked(before)])
	link.feed([[Protocol.MMAPPER_TRADE_OPERATION, {"id": trade.current, "action": "shop.list", "status": "failed",
		"reason": "There is nobody here to trade with."}]])
	check(windows.shop.status.text.contains("There is nobody here to trade with"), "MUME's refusal stands in the window: %s" % windows.shop.status.text)
	windows.close_all()
	var registry: MenuRegistry = app.hud.menu.registry
	check(registry.find(&"character.shop").is_enabled() and not registry.find(&"character.guild").is_enabled(),
		"Character › Shop is there for the stable too, Guild is not")
	before = link.packages.size()
	registry.run(&"character.shop")
	check(windows.shop.visible and asked(before) == PackedStringArray(["shop.list"]), "and opens the same shop")
	finish()
	windows.close_all()

	# -- A guild whose master is out: Practise; a lane: nothing --
	await enter("2")
	check(info.place_verbs_read() == PackedStringArray(["Practise"]), "a guild flagged on the map has Practise though no master stands in it: %s" % [info.place_verbs_read()])
	before = link.packages.size()
	press("Practise")
	check(windows.guild.visible and asked(before) == PackedStringArray(["guild.list"]), "Practise opens the guild, which asks prac: %s" % [asked(before)])
	finish()
	windows.close_all()
	await enter("3")
	check(info.place_verbs_read().is_empty() and not info.place_verbs.visible, "a plain lane has neither")

	# -- A room the map flags nothing of, where a `list` returned a table: Trade from then on --
	await enter("4", [{"id": 41, "name": "a landlord", "type": "npc", "desc": "A landlord leans on the bar."}])
	check(info.place_verbs_read().is_empty(), "an unflagged bar has nothing before MUME answered there")
	link.feed([[Protocol.MMAPPER_SHOP_LIST, {"keeper": "The landlord", "rows": [{"number": 1, "name": "a mug of ale", "priceCopper": 5}]}]])
	await worked_out()
	check(info.place_verbs_read() == PackedStringArray(["Trade"]), "once a list returned a table there it has Trade: %s" % [info.place_verbs_read()])

	# -- A room with a known shopkeeper standing in it, the map flagging nothing --
	await enter("5", [{"id": 51, "name": "a merchant", "type": "npc", "desc": "A merchant is here, waiting to buy or sell."}])
	check(info.place_verbs_read() == PackedStringArray(["Trade"]), "a keeper of a shop standing here gives the place Trade: %s" % [info.place_verbs_read()])
	before = link.packages.size()
	press("Trade")
	check(windows.shop.visible and windows.shop.keeper.to_lower().contains("merchant") and asked(before) == PackedStringArray(["shop.list"]),
		"and it opens the shop of that keeper, as his own Trade does: %s" % windows.shop.keeper)
	finish()
	windows.close_all()

	# -- Observing: nothing --
	await enter("6")
	check(info.place_verbs_read() == PackedStringArray(["Trade"]), "a weapon shop has Trade")
	link.driving = false
	await worked_out()
	check(info.place_verbs_read().is_empty(), "while this client only observes the header has none")
	before = link.packages.size()
	check(not keepers.open_place("shopkeeper") and asked(before).is_empty(), "and nothing is asked")
	link.driving = true
	await worked_out()
	check(info.place_verbs_read() == PackedStringArray(["Trade"]), "driving again, Trade is back")
	print("place trade smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
