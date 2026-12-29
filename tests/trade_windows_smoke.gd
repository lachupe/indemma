# tier: fast
extends "res://tests/test_support.gd"

# The shop, guild, inn and trophies windows (src/runtime/hud/trade_windows.gd and its windows) over TradeState
# (src/runtime/session/trade_state.gd), fed the packages MMapper is to publish (docs/current/session-and-protocol.md, "The protocol"),
# built from the log lines the design quotes, through a fake link that records what would be sent.
#
# First on a bare explorer (a Node with the few members the feature reads, handed over in typed
# contexts as the explorer's add_feature() does): the money, nothing asked before MMapper says
# `trade`, nor while observing, typing a password or fighting; the
# requests each button makes; the shop's rows, dimming, local search, pieces, Show, Buy, Sell with
# its confirmation, Offer, the closed line and an action refused as unsupported; the guild's rows,
# done rows, practice updates in place and tabs; the inn's quote and confirmations; the trophies'
# sorting and search; timeouts, cancel, one request at a time; closing on leaving the room or when
# the keeper leaves; Escape. Then in the real explorer, without a map: `app.trade_windows`, the
# Game > Trophies entry, the subscription, and the quiet requests held while a trade runs.
#
#   ./run.sh --headless --script tests/trade_windows_smoke.gd

const TradeWindowsScript = preload("res://src/runtime/hud/trade_windows.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

## A collector that is in a fight when told, and never files or saves anything.
class FakeCollector extends Collector:
	var fight: bool = false

	func _init() -> void:
		super()
		exits.persist = false
		items.persist = false

	func fighting() -> bool:
		return fight

## The members of the explorer the feature reads.
class FakeApp extends Node:
	var link: MumeLink = null
	var hud: Hud = null
	var char_sheet: CharSheet = null
	var vitals: CharVitals = null
	var collector: Collector = null
	var remote_echo: bool = true
	var room_chars: RoomChars = null
	var catalogue: MapCatalogue = null
	var body_room: String = ""
	var last_remote_position: Dictionary = {}
	var features: Array[Node] = []

## Angdil's helms (powwow log-2005.10.26-01.18.32.txt:1044-1051), as MMapper is to read them.
const LIST: Dictionary = {"keeper": "Angdil", "query": "", "paged": false, "complete": true, "rows": [
	{"number": 470, "count": 41, "name": "blood-encrusted helms", "singular": "blood-encrusted helm",
		"condition": "flawless", "age": "new", "priceCopper": 9700, "priceText": "4 gold 17 silver", "group": 0},
	{"number": 513, "count": 14, "name": "great helms", "singular": "great helm",
		"condition": "flawless", "age": "new", "priceCopper": 17500, "priceText": "8 gold 15 silver", "group": 0},
	{"number": 636, "count": 32, "name": "reinforced leather helms", "singular": "reinforced leather helm",
		"condition": "flawless", "age": "new", "priceCopper": 441, "priceText": "4 silver 41 copper", "group": 1},
]}
## Erestor's table (2020-11-03_..._Hoobert.txt:61-75).
const TEACHER: Dictionary = {"teacher": "Erestor", "kind": "spells", "sessionsLeft": 11, "rows": [
	{"name": "Block door", "used": 8, "most": 11, "knowledgePct": 91, "difficulty": "Normal", "advice": "Hard to improve"},
	{"name": "Earthquake", "used": 16, "most": 16, "knowledgePct": 106, "difficulty": "Hard", "advice": "You know as much as I do"},
	{"name": "Portal", "used": 0, "most": 22, "knowledgePct": 0, "difficulty": "Very hard", "advice": "Takes a long time to learn"},
]}

var failed: bool = false
var app: FakeApp
var link: OfflineLink
var feature: TradeWindows
var trade: TradeState
var answers: Array[Array] = []
var checks: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	checks += 1
	if not condition:
		failed = true
		push_error(message)

func feed(package: String, payload: Variant) -> void:
	link.feed([[package, payload]])

## The requests sent since `from`, as payloads.
func requests(from: int = 0) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i: int in range(from, link.frames.size()):
		if link.frames[i][0] == "MMapper.Trade.Request":
			found.append(link.frames[i][1])
	return found

func last_request() -> Dictionary:
	var found: Array[Dictionary] = requests()
	return found[-1] if not found.is_empty() else {}

func check_dialog_boundaries() -> void:
	finish("stopped")
	var original: QuietRead = trade.reads
	var clock := SessionClock.frozen_at(100000.0)
	trade.reads = QuietRead.new()
	trade.reads.clock = clock.seconds
	trade.reads.quiet = 5
	feed("MMapper.Session.State", {"role": "driving", "trade": 1, "quiet": 5})
	for action: String in ["shop.list", "shop.pieces", "shop.value", "guild.list", "inn.offer", "char.trophies"]:
		clock.advance(6.0)
		var id: String = trade.request(action)
		check(not trade.reads.can_bracket(), "no second pair immediately after " + action)
		check(not id.is_empty() and last_request().get("bracket") == true, "bounded read: " + action)
		finish("done", {"processed": true, "complete": false})
		check(not trade.busy() and trade.operation(id).get("status") == "failed", "incomplete is not success: " + action)
	clock.advance(6.0)
	trade.request("guild.list")
	for kind: String in ["skills", "spells"]:
		feed("MMapper.Guild.Teacher", {"teacher": "A scout", "kind": kind, "rows": [{"name": kind}]})
	check(not trade.teachers.has("A scout"), "both tables wait for the same closing marker")
	finish("done", {"processed": true, "complete": true})
	check(trade.teachers.get("A scout", {}).get("rows", []).size() == 2, "one marked guild reply can contain two tables")
	for outcome: String in ["partial", "timeout", "confirmed"]:
		clock.advance(6.0)
		trade.request("shop.pieces", {"number": 921})
		feed("MMapper.Shop.List", {"number": 921, "pieces": [{"number": 922}], "complete": outcome != "partial"})
		check(not trade.pieces.has(921), "a piece cannot be bought before the closing marker")
		if outcome == "timeout":
			finish("failed")
		else:
			finish("done", {"processed": true, "complete": true})
		check(trade.pieces.has(921) == (outcome == "confirmed"), "only a complete confirmed lot is selectable: " + outcome)
	for action: String in ["shop.buy", "shop.sell", "shop.mend", "shop.resize", "guild.practise", "inn.rent", "inn.retire"]:
		var id: String = trade.request(action, {"number": 1, "bracket": true})
		check(not id.is_empty() and not last_request().has("bracket"), "no markers on " + action)
		finish("refused")
	feed("MMapper.Session.State", {"role": "driving", "trade": 1, "quiet": 4})
	trade.request("shop.list")
	check(not last_request().has("bracket"), "no marker extension on an older trade connection")
	finish()

	trade.reads.free()
	trade.reads = original

func check_guild_room_change() -> void:
	var guild: Variant = feature.guild
	feed("MMapper.Map.Position", {"serverId": 1001})
	feature.open_guild("Erestor")
	feed("MMapper.Guild.Teacher", TEACHER)
	finish()
	check(guild.title.text == "Erestor teaches spells" and guild.row_controls.size() == 3,
		"room 1 shows Erestor's table: %s (%d)" % [guild.title.text, guild.row_controls.size()])
	feed("MMapper.Map.Position", {"serverId": 1002})
	check(not guild.visible and trade.teachers.is_empty() and trade.last_teacher.is_empty(),
		"leaving the room clears stale teachers")
	feature.open_guild("Glorfindel")
	check(guild.title.text == "Glorfindel" and guild.row_controls.is_empty() and guild.empty_note != null
		and guild.empty_note.text == "Asking the teacher…",
		"new teacher in room 2 asks without showing old rows: %s / %s" % [guild.title.text, guild.empty_note.text if guild.empty_note != null else ""])
	finish("done")
	check(guild.title.text == "Glorfindel" and guild.row_controls.is_empty() and guild.empty_note != null
		and guild.empty_note.text == "No teacher answered here",
		"new teacher giving no table shows empty state: %s / %s" % [guild.title.text, guild.empty_note.text if guild.empty_note != null else ""])
	feature.close(guild)
	feature.open_guild("a tall elven warrior")
	feed("MMapper.Guild.Teacher", {"teacher": "Glorfindel", "kind": "skills", "sessionsLeft": 5, "rows": [
		{"name": "Slash", "used": 1, "most": 5, "knowledgePct": 20, "difficulty": "Easy", "advice": "Easy to improve"},
		{"name": "Parry", "used": 0, "most": 5, "knowledgePct": 0, "difficulty": "Normal", "advice": "Learn it or not, your choice"},
	]})
	finish("done")
	check(guild.teacher == "Glorfindel" and guild.title.text == "Glorfindel teaches skills"
		and guild.row_controls.size() == 2 and guild.empty_note == null,
		"keeper description differing from teacher name shows table: %s / %s (%d)" % [guild.teacher, guild.title.text, guild.row_controls.size()])
	feature.close(guild)

func check_ended_requests() -> void:
	var guild: Variant = feature.guild
	for ending: Array in [["done", {}, "No teacher answered here"], ["failed", {"reason": "no reply"}, "No teacher's table came · no reply"]]:
		trade.teachers.clear()
		feature.open_guild("Erestor")
		check(guild.empty_note.text == "Asking the teacher…", "while asking: %s" % guild.empty_note.text)
		finish(ending[0], ending[1])
		check(guild.empty_note.text == ending[2], "the table's request %s: %s" % [ending[0], guild.empty_note.text])
		feature.close(guild)
	for ending: Array in [["done", {}, "The keeper gave no list"], ["failed", {"reason": "no reply"}, "No list from the keeper · no reply"]]:
		trade.reset_shop()
		feature.open_shop("Angdil")
		check(feature.shop.empty_line.text == "Asking the keeper…", "while asking: %s" % feature.shop.empty_line.text)
		finish(ending[0], ending[1])
		check(feature.shop.empty_line.text == ending[2], "the list's request %s: %s" % [ending[0], feature.shop.empty_line.text])
		feature.close(feature.shop)
	feature.open_shop("Angdil")
	feed("MMapper.Shop.List", LIST)
	finish()
	var item: TreeItem = feature.shop.stock_item(470)
	item.collapsed = false
	check(item.get_first_child().get_text(1) == "…", "pieces on their way")
	finish("failed", {"reason": "no reply"})
	check(feature.shop.stock_item(470).get_first_child().get_text(1).begins_with("no pieces came"),
		"pieces that did not come: %s" % feature.shop.stock_item(470).get_first_child().get_text(1))
	feature.close(feature.shop)

## MMapper finishes the current request.
func finish(status: String = "done", extra: Dictionary = {}) -> void:
	var id: String = trade.current
	if id.is_empty():
		return
	var op: Dictionary = {"id": id, "action": trade.operation(id)["action"], "status": status}
	op.merge(extra, true)
	feed("MMapper.Trade.Operation", op)

const BUY_UNCLEAR: String = "No clear answer. It may have been bought. Check your purse and inventory."
const SALE_UNCLEAR: String = "No clear answer. It may have been sold. Check your purse and inventory."

func press_buy() -> String:
	feature.shop.buy_button.pressed.emit()
	return trade.current

func check_unclear_buy(ending: String) -> void:
	var shop: Variant = feature.shop
	check(shop.buy_receipt.text == BUY_UNCLEAR and shop.buy_receipt.state == ActionReceipt.UNCLEAR and not shop.cancel_button.visible,
		"%s: the purchase may have gone through: %s" % [ending, shop.buy_receipt.text])
	check(shop.buy_button.text == "Buy again" and not shop.buy_button.disabled and not trade.busy(), "%s: Buy again may be pressed: %s" % [ending, shop.buy_button.text])

func check_clear_buy(ending: String, words: String) -> void:
	var shop: Variant = feature.shop
	check(shop.buy_receipt.text == words and shop.buy_receipt.state == ActionReceipt.REFUSED, "%s: %s" % [ending, shop.buy_receipt.text])
	check(shop.buy_button.text == "Buy 1" and not shop.buy_button.disabled, "%s: Buy as before: %s" % [ending, shop.buy_button.text])

func fresh_buy() -> void:
	trade.unclear_buy = {}
	feature.shop.choose(470)
	check(feature.shop.buy_button.text == "Buy 1", "with nothing unclear it is a first Buy: %s" % feature.shop.buy_button.text)

func give_up_buy(running: bool) -> String:
	fresh_buy()
	var id: String = press_buy()
	if running:
		finish("running", {"step": 1, "steps": 1, "unanswered": false})
	trade.operations[id]["heard_at"] = trade.now() - TradeState.COSTLY_ANSWER_S + 1.0
	trade.expire()
	check(trade.busy() and feature.shop.buy_button.disabled, "MMapper has 5 s for its answer: not given up before")
	trade.operations[id]["heard_at"] = trade.now() - TradeState.COSTLY_ANSWER_S - 1.0
	trade.expire()
	return id

func late(id: String, status: String, extra: Dictionary = {}) -> void:
	var op: Dictionary = {"id": id, "action": "shop.buy", "status": status, "step": 1, "steps": 1, "unanswered": false}
	op.merge(extra, true)
	feed("MMapper.Trade.Operation", op)

func check_buy_endings() -> void:
	var shop: Variant = feature.shop
	fresh_buy()
	var from: int = link.frames.size()
	var id: String = press_buy()
	finish("running", {"step": 1, "steps": 1, "unanswered": false})
	shop.buy_receipt.wait(ActionReceipt.PENDING_SECONDS * 2.0)
	shop.update_buttons()
	check(shop.buy_receipt.is_pending() and shop.buy_button.disabled and trade.busy(), "due: Buy stays locked past the receipt's own clock: %s" % shop.buy_receipt.text)
	shop.buy_receipt.clear()
	shop.update_buttons()
	check(shop.buy_button.disabled, "due: the request holds the lock, not the receipt")
	check(trade.request("shop.buy", {"number": 470}).is_empty() and requests(from).size() == 1, "due: a second purchase is not sent")
	finish("stopped", {"step": 1, "steps": 1, "reason": "no clear answer", "text": ["A troll has arrived."], "unanswered": true})
	check_unclear_buy("no clear answer")
	check(requests(from).size() == 1, "nothing is asked again by itself")
	feed("MMapper.Trade.Operation", {"id": id, "action": "shop.buy", "status": "running", "step": 1, "steps": 1})
	check(not trade.busy() and str(trade.operation(id)["status"]) == "stopped", "a late running does not bring an ended request back")

	press_buy()
	check(requests(from).size() == 2 and shop.buy_button.disabled, "Buy again asks once more, and waits")
	finish("refused", {"step": 0, "steps": 1, "reason": "busy", "unanswered": false})
	check(shop.buy_receipt.text == "Buy: refused — busy" and shop.buy_button.text == "Buy again",
		"busy: this one never went, the one before is still unclear: %s / %s" % [shop.buy_receipt.text, shop.buy_button.text])
	press_buy()
	finish("refused", {"step": 1, "steps": 1, "reason": "refused", "text": ["You can't afford it."], "unanswered": false})
	check_clear_buy("MUME's refusal", "Buy: refused — You can't afford it.")

	for reason: String in ["player input", "overlapping command", "disconnected", "session released", "echo changed", "left the game"]:
		fresh_buy()
		press_buy()
		finish("stopped", {"step": 1, "steps": 1, "reason": reason, "text": ["You are hungry."], "unanswered": true})
		check_unclear_buy(reason)

	fresh_buy()
	id = press_buy()
	finish("running", {"step": 1, "steps": 1, "unanswered": false})
	shop.cancel_button.pressed.emit()
	check(shop.buy_button.disabled and trade.busy(), "cancelled after sending: locked until MMapper says so")
	finish("cancelled", {"step": 1, "steps": 1, "reason": "cancelled", "unanswered": true})
	check_unclear_buy("cancelled after sending")
	fresh_buy()
	press_buy()
	shop.cancel_button.pressed.emit()
	check_unclear_buy("cancelled before MMapper answered")

	fresh_buy()
	press_buy()
	finish("failed", {"step": 1, "steps": 1, "reason": "timeout", "unanswered": false})
	check_clear_buy("never sent", "Buy: failed — not sent to MUME")

	for reason: String in ["timeout", "no reply"]:
		fresh_buy()
		press_buy()
		finish("failed", {"step": 1, "steps": 1, "reason": reason, "text": ["A troll has arrived."]})
		check_unclear_buy("an older core's " + reason)

	for running: bool in [false, true]:
		give_up_buy(running)
		check_unclear_buy("given up, running %s" % running)
	id = give_up_buy(true)
	late(id, "done")
	check(shop.buy_receipt.state == ActionReceipt.DONE and shop.buy_button.text == "Buy 1", "a late done replaces the words: %s" % shop.buy_receipt.text)
	id = give_up_buy(true)
	late(id, "refused", {"reason": "refused", "text": ["You can't afford it."]})
	check_clear_buy("a late refusal replaces the words", "Buy: refused — You can't afford it.")
	id = give_up_buy(true)
	press_buy()
	finish("refused", {"step": 0, "steps": 1, "reason": "busy", "unanswered": false})
	check(shop.buy_button.text == "Buy again", "MMapper still busy with the first: it stays unclear")
	late(id, "done")
	check(shop.buy_receipt.state == ActionReceipt.DONE and shop.buy_button.text == "Buy 1", "and its late done clears it: %s" % shop.buy_receipt.text)
	id = give_up_buy(true)
	press_buy()
	late(id, "done")
	check(trade.busy() and shop.buy_receipt.is_pending() and shop.buy_button.disabled and shop.status.text.begins_with("Buy"),
		"a late done of the first leaves the second's receipt and lock alone: %s / %s" % [shop.buy_receipt.text, shop.status.text])
	finish("stopped", {"step": 1, "steps": 1, "reason": "no clear answer", "unanswered": true})
	check_unclear_buy("the second")
	fresh_buy()
	shop.count.value = 2
	id = press_buy()
	trade.operations[id]["heard_at"] = trade.now() - TradeState.COSTLY_ANSWER_S - 1.0
	trade.expire()
	shop.count.value = 3
	press_buy()
	finish("refused", {"step": 0, "steps": 1, "reason": "busy", "unanswered": false})
	feed("MMapper.Shop.Deal", {"kind": "buy", "keeper": "Angdil", "items": ["a helm", "a helm"]})
	late(id, "done")
	check(shop.buy_receipt.state == ActionReceipt.DONE and shop.buy_receipt.text.begins_with("Bought: a helm, a helm"),
		"a late done counts what its own request asked for: %s" % shop.buy_receipt.text)
	shop.count.value = 1
	give_up_buy(true)
	id = trade.request("shop.list")
	finish("running", {"step": 1, "steps": 1, "unanswered": false})
	trade.operations[id]["heard_at"] = trade.now() - TradeState.QUIET_S - 1.0
	trade.expire()
	check(trade.busy(), "a long paged list is not given up like a single step")
	finish()

	feature.shop.choose(513)
	check(shop.buy_button.text == "Buy 1", "Buy again belongs to the piece asked for: %s" % shop.buy_button.text)
	press_buy()
	finish()
	feature.shop.choose(470)
	check(shop.buy_button.text == "Buy again", "and is still unclear when that piece is chosen again: %s" % shop.buy_button.text)
	fresh_buy()
	press_buy()
	finish("stopped", {"step": 1, "steps": 1, "reason": "no clear answer", "unanswered": true})
	press_buy()
	feed("MMapper.Shop.Deal", {"kind": "buy", "keeper": "Angdil", "items": ["a blood-encrusted helm"]})
	finish("done", {"step": 1, "steps": 1, "unanswered": false})
	check(shop.buy_receipt.state == ActionReceipt.DONE and shop.buy_button.text == "Buy 1", "a purchase that is done is a clear answer: %s" % shop.buy_button.text)

func check_sale_endings() -> void:
	var shop: Variant = feature.shop
	shop.ask("shop.sell", {"items": ["3.helm", "2.helm", "helm"]})
	finish("stopped", {"step": 2, "steps": 3, "reason": "no clear answer", "text": ["A troll has arrived."], "unanswered": true})
	check(shop.sell_receipt.state == ActionReceipt.UNCLEAR and shop.sell_receipt.text == "1 of 3 sold. No clear answer for the next one. It may have been sold. Check your purse and inventory.",
		"a sale of three unclear at the second: %s" % shop.sell_receipt.text)
	shop.ask("shop.sell", {"items": ["2.helm", "helm"]})
	finish("stopped", {"step": 2, "steps": 2, "reason": "no such thing", "text": ["You don't have that."], "unanswered": false})
	check(shop.sell_receipt.state == ActionReceipt.PARTIAL and shop.sell_receipt.text == "Sell: 1 of 2 went; stopped — You don't have that.",
		"MUME's refusal of the second is clear: %s" % shop.sell_receipt.text)
	shop.ask("shop.sell", {"items": ["2.helm", "helm"]})
	finish("stopped", {"step": 2, "steps": 2, "reason": "no such thing"})
	check(shop.sell_receipt.state == ActionReceipt.PARTIAL, "an older core's refusal of the second too: %s" % shop.sell_receipt.text)
	check(TradeState.why({"action": "shop.list", "status": "stopped", "reason": "player input", "text": ["A troll has arrived."]}) == "player input",
		"an older core's interrupted list does not blame a stranger's line")
	shop.ask("shop.sell", {"items": ["helm"]})
	finish("stopped", {"step": 1, "steps": 1, "reason": "no clear answer", "unanswered": true})
	check(shop.sell_receipt.text == SALE_UNCLEAR, "one sale unclear: %s" % shop.sell_receipt.text)
	shop.ask("shop.list")
	finish("failed", {"step": 1, "steps": 1, "reason": "no reply", "text": ["A troll has arrived."], "unanswered": true})
	check(shop.status.text == "The list: failed — no reply", "a list costs nothing: it failed, and a foreign line is not its reason: %s" % shop.status.text)
	var words: Dictionary[String, String] = {
		"shop.mend": "No clear answer. It may have been mended. Check your purse and inventory.",
		"shop.resize": "No clear answer. It may have been resized. Check your purse and inventory.",
		"guild.practise": "No clear answer. It may have been practised. Check your practice sessions.",
		"inn.rent": "No clear answer. You may have rented. Check whether you are still in the game.",
		"inn.retire": "No clear answer. You may have retired. Check whether you are still in the game.",
	}
	for action: String in words:
		var op: Dictionary = {"action": action, "status": "stopped", "step": 1, "steps": 0, "reason": "no clear answer", "unanswered": true}
		check(TradeState.may_have_gone_through(op) and TradeState.unclear_words(op) == words[action], "%s: %s" % [action, TradeState.unclear_words(op)])
	check(TradeState.may_have_gone_through({"action": "inn.rent", "status": "failed", "reason": "not rented"}), "an older core's not rented may have gone through")
	check(TradeState.unclear_words({"action": "guild.practise", "step": 3, "steps": 0})
		== "2 practised. No clear answer for the next one. It may have been practised. Check your practice sessions.", "a practice to the limit names no total")

## FIX.351 and FIX.352: what the keeper field asks for and what an Offer's reply says of the price.
func check_words() -> void:
	var ShopScript: Variant = load("res://src/runtime/hud/shop_window.gd")
	check(ShopScript.search_words("list apple") == "apple", "a typed leading list is dropped (FIX.352)")
	check(ShopScript.search_words("  List  ") == "", "a lone list asks for everything")
	check(ShopScript.search_words("apple") == "apple" and ShopScript.search_words("") == "", "a word stays, empty stays empty")
	check(ShopScript.search_words("listing") == "listing", "only the word list is dropped")
	# The keeper's words are MMapper's reading, never the client's (FIX.363): no wording reader is left here.
	var methods: Array = (TradeWindowsScript as Script).get_script_method_list().map(func(m: Dictionary) -> String: return str(m["name"]))
	for gone: String in ["offer_answer", "keeper_words", "told"]:
		check(not methods.has(gone), "TradeWindows reads no keeper wording: %s is gone" % gone)

func run() -> void:
	check_money()
	check_words()
	await unopened_windows_free_whole()
	await bare_explorer()
	await real_explorer()
	print("trade_windows_smoke: %d checks, %s" % [checks, "FAILED" if failed else "all passed"])
	end_test(1 if failed else 0)

## A window put up and taken down without ever being opened leaves no node behind: every member Control is parented
## when the window is built, never first when used (the guild's hint leaked so, 2026-12-03). Each window alone in the
## tree, freed, and the engine's orphan nodes counted before and after.
func unopened_windows_free_whole() -> void:
	for script: GDScript in [TradeWindows.ShopWindowScript, TradeWindows.GuildWindowScript, TradeWindows.InnDialogScript,
			TradeWindows.TrophiesWindowScript]:
		var before: int = Node.get_orphan_node_ids().size()
		var window: Control = script.new()
		root.add_child(window)
		await process_frame
		window.free()
		var left: Array[int] = Node.get_orphan_node_ids()
		var names: PackedStringArray = []
		for id: int in left:
			var node := instance_from_id(id) as Node
			if node != null:
				names.append("%s (%s)" % [node.name, node.get_class()])
		check(left.size() == before, "%s, freed unopened, leaves no orphan node: %s"
			% [script.resource_path.get_file(), ", ".join(names)])

func check_money() -> void:
	check(TradeState.money(0) == "0c", "no money is 0c")
	check(TradeState.money(9703) == "4g 17s 3c", "copper as gold, silver and copper: %s" % TradeState.money(9703))
	check(TradeState.money(9700) == "4g 17s", "zero parts are left out")
	check(TradeState.money(441) == "4s 41c", "silver and copper")
	check(TradeState.money(2000) == "1g", "a gold is 2,000 copper")
	check(TradeState.money(-1) == "—", "unknown money is a dash")
	check(TradeState.copper_of(1, 2, 3) == 2203, "gold, silver and copper as copper")
	check(TradeState.copper_of(null, 5, null) == 500, "a part not known counts as none")

## The guild window is one compact line per skill or spell, skills and spells grouped, the whole table on a 1366x768
## screen with no scroll (FIX.32, the user, 2026-10-03). The ranger's table is the user's own of the live test
## (MMapper.Guild.Teacher at 11:23:18 in archive: tasks/live-test-2026-10-03/ (git tag docs-archive-2026-10-21)), with a table of spells beside it.
func compact_guild(window: Variant) -> void:
	feed("MMapper.Char.Skills", {"sessionsLeft": 11, "rows": [{"name": "Bandage", "knowledge": "Bad"},
		{"name": "Swim", "knowledge": "Average"}]})
	var skills: Array = []
	for row: Array in [["Awareness", 0, 22, 0, "Normal", "Learn it or not, your choice"],
			["Bandage", 3, 10, 27, "Easy", "Learning more could help you"], ["Climb", 1, 3, 21, "Very easy", "Easy to improve"],
			["Command", 0, 8, 0, "Normal", "Learn it or not, your choice"], ["Leadership", 0, 27, 0, "Normal", "Learn it or not, your choice"],
			["Ride", 0, 13, 0, "Very easy", "Definitely learn this skill"], ["Swim", 3, 3, 48, "Very easy", "You know as much as I do"],
			["Track", 0, 27, 0, "Normal", "Learn it or not, your choice"], ["Wilderness", 2, 27, 24, "Normal", "Easy to improve"]]:
		skills.append({"name": row[0], "used": row[1], "most": row[2], "knowledgePct": row[3], "difficulty": row[4], "advice": row[5]})
	var spells: Array = []
	for i: int in range(21):
		spells.append({"name": "Spell number %d" % i, "used": i % 4, "most": 11, "knowledgePct": i * 3, "difficulty": "Hard",
			"advice": "Takes a long time to learn"})
	feed("MMapper.Guild.Teacher", {"teacher": "A ranger", "kind": "skills", "sessionsLeft": 11, "rows": skills})
	feed("MMapper.Guild.Teacher", {"teacher": "A ranger", "kind": "spells", "sessionsLeft": 11, "rows": spells})
	window.teacher = "A ranger"
	window.rebuild()
	await settle(2)
	check(window.title.text == "A ranger teaches skills and spells" and window.row_controls.size() == 30,
		"a teacher's skills and spells are one table, the second not hiding the first: %s, %d rows" % [window.title.text, window.row_controls.size()])
	var bandage: Dictionary = window.row_controls["bandage"]
	check(bandage["row"] is ListRow and bandage["word"].get_parent() == bandage["figures"].get_parent(),
		"one ListRow per skill (guide 9.1): the name, the knowledge and the sessions on one line")
	check(bandage["word"].text == "Bad" and bandage["meter"].figures.text == "27 %" and bandage["figures"].text == "3 / 10",
		"the row has MUME's knowledge word, the teacher's percentage as a meter and the sessions: %s %s %s"
		% [bandage["word"].text, bandage["meter"].figures.text, bandage["figures"].text])
	check(window.find_children("*", "Button", true, false).filter(func(b: Node) -> bool:
		return (b as Button).text.begins_with("Practise")).size() == 1, "one Practise, in the foot, none on the rows (G1)")
	check(bool(window.row_controls["swim"]["row"].get_meta("done", false)) and window.row_controls["swim"]["row"].state == &"text_dim",
		"a skill learnt to the teacher's limit is done, dim")
	var order: Array = window.rows_box.get_children().map(func(child: Node) -> String: return str(child.name))
	check(str(order[0]) == "GroupSkills" and order.find("GroupSpells") == 10, "skills first under their word, then spells under theirs: %s" % [order.slice(0, 2)])
	var row_height: float = bandage["row"].get_combined_minimum_size().y
	check(row_height <= HudStyle.LIST_ROW_PICTURE + 0.5, "a row with a picture is a list row: %s px" % row_height)
	check(window.body.is_in_group(HudStyle.SCROLL_BODY_GROUP) and window.get_meta(WindowPlace.SIZE_CLASS, &"") == &"list",
		"the rows scroll in the window's body, the window a List (WindowPlace.fit())")
	window.sort_by(&"pct")
	await settle()
	var first: String = str(window.rows_box.get_child(1).name)
	check(first == "RowSwim", "sorting by the teacher's percentage puts the highest first in each group: %s" % first)
	window.sort_by(&"")

func bare_explorer() -> void:

	app = FakeApp.new()
	link = OfflineLink.new()
	app.link = link
	app.add_child(link)
	app.char_sheet = CharSheet.new()
	app.char_sheet.listen(link)
	app.add_child(app.char_sheet)
	app.collector = FakeCollector.new()
	app.add_child(app.collector)
	app.room_chars = RoomChars.new()
	app.add_child(app.room_chars)
	var items: CharItemsScript = CharItemsScript.new()
	items.listen(link)
	app.add_child(items)
	app.features.append(items)
	feature = TradeWindowsScript.new()
	feature.use_state(TradeState.new())
	feature.bind_contexts(contexts_of(app))
	root.add_child(app)
	app.add_child(feature)
	trade = feature.state
	trade.keeper_answered.connect(func(keeper: String, role: String, refused: bool, words: String) -> void:
		answers.append([keeper, role, refused, words]))
	await settle(2)
	check(MumeLink.MODULES.has("MMapper.Shop 1") and MumeLink.MODULES.has("MMapper.Trade 1")
		and MumeLink.MODULES.has("MMapper.Guild 1") and MumeLink.MODULES.has("MMapper.Inn 1")
		and MumeLink.MODULES.has("MMapper.View 1"), "the client subscribes to the trade modules")

	# -- Before MMapper says it trades: nothing asked, the buttons hidden --
	feed("MMapper.Char.Score", {"reply": "info", "gold": 5, "silver": 3, "copper": 40})
	feature.open_shop("Angdil")
	check(feature.shop.visible, "the shop opens")
	check(requests().is_empty(), "nothing is asked before MMapper says `trade`")
	check(feature.shop.buy_button.visible and feature.shop.buy_button.disabled, "the Buy button keeps its place, off, while MMapper does not trade")
	check(feature.shop.status.text.contains("does not trade"), "the status line says MMapper does not trade: %s" % feature.shop.status.text)
	feature.close_all()
	feed("MMapper.Session.State", {"role": "driving", "trade": 1, "viewer": "external"})
	check(trade.supported and trade.viewer == "external", "Session.State's trade and viewer are read")

	# -- Nothing is asked while observing, typing a password or fighting --
	link.driving = false
	feature.open_shop("Angdil")
	check(requests().is_empty(), "nothing is asked while observing")
	check(feature.shop.status.text.begins_with("Observing"), "the status line says why: %s" % feature.shop.status.text)
	link.driving = true
	app.remote_echo = false
	feature.shop.list_by("")
	check(requests().is_empty() and trade.last_refusal.contains("password"), "nothing is asked while a password is typed")
	app.remote_echo = true
	(app.collector as FakeCollector).fight = true
	feature.shop.list_by("")
	check(requests().is_empty() and trade.last_refusal.contains("fight"), "nothing is asked in a fight")
	(app.collector as FakeCollector).fight = false

	# -- The shop: the list --
	feature.open_shop("Angdil")
	var asked: Dictionary = last_request()
	check(asked.get("action") == "shop.list" and not asked.has("filter") and str(asked.get("id", "")).begins_with("m3d-"),
		"opening the shop asks for the plain list: %s" % asked)
	check(trade.busy(), "the request is on its way")
	finish("running", {"step": 1, "steps": 1})
	check(feature.shop.status.text.contains("running"), "the status line follows the operation: %s" % feature.shop.status.text)
	check(feature.shop.cancel_button.visible, "Cancel shows while it runs")
	feed("MMapper.Shop.List", LIST)
	finish()
	check(not trade.busy() and feature.shop.status.text.contains("done"), "the operation is done")
	check(answers.size() == 1 and answers[0] == ["Angdil", "shopkeeper", false, ""], "the list names its keeper: %s" % str(answers))
	var stock: Tree = feature.shop.stock
	var top: Array = stock.get_root().get_children()
	check(top.size() == 4, "three rows and a group rule: %d" % top.size())
	var first: TreeItem = feature.shop.stock_item(470)
	check(first != null and first.get_text(1) == "blood-encrusted helm" and first.get_text(2) == "41"
		and first.get_text(3) == "flawless, new" and feature.shop.price_of(first) == "≤ 4g 17s" and first.get_text(4) == "≤",
		"a row keeps number, name, count, condition and price; the ceiling's mark stands apart from the coins")
	check((top[2] as TreeItem).get_text(1) == "· · ·", "the group rule stands between the groups")
	check(feature.shop.stock_item(513).get_custom_color(5) == TradeWindows.ShopWindowScript.dimmed_ink() and feature.shop.stock_item(513).get_custom_color(1) != TradeWindows.ShopWindowScript.dimmed_ink(),
		"a row the purse cannot cover has its price dimmed, not its name (FIX.456)")
	check(first.get_custom_color(5) != TradeWindows.ShopWindowScript.dimmed_ink(), "one it covers is not")
	check(feature.shop.purse_words().begins_with("Purse 5g 3s 40c"), "the purse comes from the character sheet: %s" % feature.shop.purse_words())
	feature.shop.narrow.text = "great"
	feature.shop.rebuild_stock()
	check(stock.get_root().get_child_count() == 1 and feature.shop.stock_item(513) != null, "the local search narrows the rows")
	check(requests().size() == 1, "and asks nobody")
	feature.shop.narrow.text = ""
	feature.shop.rebuild_stock()

	# -- The pieces --
	first = feature.shop.stock_item(470)
	check(first.collapsed and first.get_child_count() == 1, "a row of many pieces opens")
	first.collapsed = false
	asked = last_request()
	check(asked.get("action") == "shop.pieces" and int(asked.get("number", 0)) == 470, "opening it asks for the pieces: %s" % asked)
	feed("MMapper.Shop.List", {"keeper": "Angdil", "query": "470", "number": 470, "pieces": [
		{"condition": "flawless", "age": "new", "priceCopper": 9700, "priceText": "4 gold 17 silver"},
		{"condition": "worn", "age": "old", "priceCopper": 8000, "priceText": "4 gold"}]})
	finish()
	check(trade.rows_of("").size() == 3, "the pieces leave the listing as it was")
	first = feature.shop.stock_item(470)
	check(first.get_child_count() == 2 and not first.collapsed, "one sub-row per piece, still open")
	check(feature.shop.stock_item(470, 1).get_text(3) == "worn, old" and feature.shop.price_of(feature.shop.stock_item(470, 1)) == "4g",
		"a piece shows its own condition, age and price")
	feature.shop.choose(470, 1)
	feature.shop.buy_button.pressed.emit()
	asked = last_request()
	check(asked.get("action") == "shop.buy" and int(asked.get("number", 0)) == 470 and int(asked.get("piece", 0)) == 2,
		"Buy on a piece names it: %s" % asked)
	finish()

	# -- Buy with a count, Show --
	feature.shop.choose(636)
	feature.shop.count.value = 3
	feature.shop.buy_button.pressed.emit()
	asked = last_request()
	check(asked.get("action") == "shop.buy" and int(asked.get("number", 0)) == 636 and int(asked.get("count", 0)) == 3,
		"Buy sends the number and the count: %s" % asked)
	check(feature.shop.buy_receipt.is_pending() and feature.shop.buy_receipt.get_parent() == feature.shop.buy_button.get_parent(),
		"Buy's request is pending in the receipt beside Buy: %s" % feature.shop.buy_receipt.text)
	check(feature.shop.buy_button.disabled and not feature.shop.show_button.disabled, "only Buy waits while it is pending")
	var before: int = link.frames.size()
	feature.shop.show_button.pressed.emit()
	check(requests(before).is_empty() and feature.shop.status.text == "Waiting for MMapper to finish Buy." and feature.shop.buy_receipt.is_pending(),
		"Show pressed meanwhile says what is waited for: %s" % feature.shop.status.text)
	feed("MMapper.Shop.Deal", {"kind": "buy", "keeper": "Angdil", "amountCopper": 9700, "amountText": "4 gold 17 silver",
		"items": ["a blood-encrusted helm"], "said": "May it serve you well! I'll take 4 gold 17 silver"})
	finish()
	check(feature.shop.buy_receipt.state == ActionReceipt.PARTIAL
		and feature.shop.buy_receipt.text == "Bought 1 of 3: a blood-encrusted helm (4 gold 17 silver)",
		"one of three bought: a partial result, named beside Buy: %s" % feature.shop.buy_receipt.text)
	check(not feature.shop.buy_button.disabled, "and Buy is back")
	feature.shop.count.value = 1
	check(feature.shop.words.text == "Angdil: 'May it serve you well! I'll take 4 gold 17 silver'", "the keeper's words: %s" % feature.shop.words.text)
	check(app.char_sheet.doubtful("gold") and feature.shop.purse_words().contains("stale"), "a deal puts the purse in doubt: %s" % feature.shop.purse_words())
	feature.shop.choose(470)
	feature.shop.show_button.pressed.emit()
	check(last_request().get("action") == "shop.show", "Show asks for shop.show")
	finish("done", {"text": ["A blood-encrusted helm.", "It is in flawless condition."]})
	check(feature.shop.show_pane.visible and feature.shop.show_pane.text.contains("flawless condition"), "Show's reply goes in the side pane")
	feature.shop.show_button.pressed.emit()
	finish("refused", {"reason": "unsupported"})
	check(trade.unsupported.has("shop.show") and not feature.shop.show_button.disabled, "an unsupported shop.show leaves Show on: it reads `show <number>` itself")
	check(feature.shop.buy_receipt.text.contains("not yet"), "and the receipt beside Buy says not yet: %s" % feature.shop.buy_receipt.text)
	check(not feature.shop.buy_button.disabled, "the others stay")
	# A refusal: MUME's own words beside Buy, the selection kept.
	feature.shop.buy_button.pressed.emit()
	finish("refused", {"text": ["There is no such thing for sale."]})
	check(feature.shop.buy_receipt.state == ActionReceipt.REFUSED and feature.shop.buy_receipt.text.contains("There is no such thing for sale."),
		"a refused Buy says MUME's words beside Buy: %s" % feature.shop.buy_receipt.text)
	check(int(feature.shop.chosen.get("number", -1)) == 470 and feature.shop.stock.get_selected() != null, "and the chosen row stays selected")

	check_buy_endings()
	check_sale_endings()

	# -- The filters --
	before = link.frames.size()
	(feature.shop._chip_buttons[4] as Button).pressed.emit() # Edible
	check(requests(before).size() == 1 and requests(before)[0].get("filter") == "edible", "a chip is MUME's list filter")
	finish()
	var worn: MenuButton = feature.shop._chip_buttons[1]
	worn.get_popup().id_pressed.emit(6)
	check(last_request().get("filter") == "worn on head", "a place under Worn on: %s" % last_request())
	finish()
	feature.shop.narrow.text = "blood helm"
	feature.shop.narrow.text_changed.emit("blood helm")
	feature.shop.narrow.text_submitted.emit("blood helm")
	check(last_request().get("filter") == "blood helm", "the search asks the keeper on Enter where it matches nothing listed")
	finish()
	(feature.shop._chip_buttons[0] as Button).pressed.emit() # All
	check(not last_request().has("filter"), "All is the plain list")
	finish()

	# -- Yours: sell with a confirmation, value --
	var older: Dictionary = {"owner": "you", "peek": false, "items": [{"name": "a silver ring", "count": 1, "condition": null, "flags": []}]}
	check(items.carried_asked(), "the first list, asked for before the unclear deals, has not come yet")
	feed("MMapper.Char.Inventory", older)
	check(items.carried_doubted and items.carried_unclear, "a list older than those deals shows, but nothing in it can be named for a sale")
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	check(items.carried_asked(), "and the list is asked for again")
	feed("MMapper.Char.Inventory", {"owner": "you", "peek": false, "items": [
		{"name": "a great helm", "count": 1, "condition": "flawless", "flags": []},
		{"name": "a lembas wafer", "count": 2, "condition": null, "flags": []},
		{"name": "a pot helm", "count": 1, "condition": "cracked", "flags": []}]})
	feature.shop.show_tab("yours")
	check(feature.shop.yours_controls.size() == 3 and feature.shop.yours_controls.has("2.helm"), "Yours lists what is carried: %s" % str(feature.shop.yours_controls.keys()))
	before = link.frames.size()
	feature.shop.pick_yours("wafer")
	feature.shop.sell_ticked.pressed.emit()
	check(requests(before).is_empty() and feature.shop.confirm.visible and feature.shop.confirm.get_parent() == feature.shop.foot,
		"selling a stack asks first, a step in the foot")
	feature.shop.confirm_yes.pressed.emit()
	asked = last_request()
	check(asked.get("action") == "shop.sell" and asked.get("items") == ["wafer", "wafer"], "a stack is sold piece by piece: %s" % asked)
	finish()
	feature.shop.pick_yours("helm")
	(feature.shop.yours_controls["2.helm"]["tick"] as CheckBox).button_pressed = true
	feature.shop.sell_ticked.pressed.emit()
	feature.shop.confirm_yes.pressed.emit()
	asked = last_request()
	check(asked.get("items") == ["2.helm", "helm"], "ticked rows are one sale, the last carried first: %s" % asked)
	check(feature.shop.sell_receipt.is_pending() and feature.shop.sell_receipt.get_parent() == feature.shop.sell_ticked.get_parent(),
		"the sale is pending in the foot beside Sell")
	finish()
	# Offer (FEAT.32) is MMapper's shop.value; the reply is matched to the request by the item MMapper names (FIX.351).
	feature.shop.pick_yours("helm")
	feature.shop.offer_button.pressed.emit()
	asked = last_request()
	check(asked.get("action") == "shop.value" and asked.get("item") == "helm", "Offer asks for shop.value on the item: %s" % asked)
	var offer_id: String = trade.current
	feed("MMapper.Shop.Deal", {"kind": "value", "keeper": "An armourer", "amountCopper": 3818, "amountText": "one gold, eighteen silver and eighteen copper",
		"said": "Well ... I wouldn't give more than one gold, eighteen silver and eighteen copper for that.", "item": "helm",
		"request": offer_id, "mendCopper": 6, "mendSaid": "Mending will cost you six copper"})
	finish("done")
	check(trade.values.has("helm") and (feature.shop.yours_controls["helm"]["value"] as MoneyView).copper == 3818,
		"the money MMapper read is drawn beside the row as coins")
	check(feature.shop.sell_receipt.state == ActionReceipt.QUOTE, "an Offer is a quote, not a sale: %s" % feature.shop.sell_receipt.text)
	check(feature.shop.words.text == "An armourer: 'Well ... I wouldn't give more than one gold, eighteen silver and eighteen copper for that.'",
		"the keeper's words whole, the price and not the mending quote: %s" % feature.shop.words.text)

	# -- Closed --
	feed("MMapper.Shop.Deal", {"kind": "closed", "keeper": "A grocer", "said": "Sorry, we are closed. We will open in a couple of hours."})
	check(trade.closed and feature.shop.buy_button.disabled and feature.shop.sell_ticked.disabled,
		"closed disables Buy and Sell")
	check(feature.shop.words.text.contains("we are closed") and feature.shop.status.text.contains("closed"), "and says so")
	check((feature.shop._chip_buttons[0] as Button).disabled == false, "listing stays")

	# -- One request at a time, give up, cancel --
	(feature.shop._chip_buttons[0] as Button).pressed.emit()
	var id: String = trade.current
	check(not id.is_empty() and trade.request("shop.list").is_empty() and trade.last_refusal.contains("Waiting"), "one request at a time")
	trade.operations[id]["heard_at"] = trade.now() - TradeState.FIRST_ANSWER_S - 1.0
	trade.expire()
	check(trade.operation(id)["status"] == "failed" and not trade.busy(), "a request MMapper never answers is given up")
	(feature.shop._chip_buttons[0] as Button).pressed.emit()
	id = trade.current
	feature.shop.cancel_button.pressed.emit()
	check(link.frames[-1][0] == "MMapper.Trade.Cancel" and link.frames[-1][1] == {"id": id}, "Cancel asks MMapper to stop")
	check(trade.operation(id)["status"] == "cancelled" and not trade.busy(), "one never answered is cancelled at once")

	# -- Leaving the room closes the shop --
	feed("MMapper.Map.Position", {"serverId": 4242})
	check(not feature.shop.visible, "leaving the room closes the shop")

	# -- The guild --
	answers.clear()
	feature.open_guild("Erestor")
	check(last_request().get("action") == "guild.list", "opening the guild asks for the table")
	feed("MMapper.Guild.Teacher", TEACHER)
	finish()
	check(answers.size() == 1 and answers[0][0] == "Erestor" and answers[0][1] == "guildmaster", "the table names its teacher")
	var guild: Variant = feature.guild
	check(guild.title.text == "Erestor teaches spells" and guild.row_controls.size() == 3, "a row per spell: %s" % guild.title.text)
	check(guild.sessions_left_words() == "11", "the sessions left, a tile in the head (G3)")
	check(bool(guild.row_controls["earthquake"]["row"].get_meta("done", false)), "a row the teacher has no more to give is done")
	check(guild.row_controls["block door"]["figures"].text == "8 / 11" and guild.row_controls["block door"]["meter"].figures.text == "91 %",
		"used / most and knowledge")
	check(guild.details.get_node("Hint").text == "Pick a skill or spell to practise." and guild.many_button.disabled, "nothing chosen, nothing to practise")
	guild.choose("Portal")
	check(str(guild.picked_facts().get("Advice", "")).contains("Takes a long time"), "the advice stands in the picked row's facts (G2)")
	guild.choose("Block door")
	# FIX.772 G1: Practise [N] with N at one to begin with (it was all that was left), named for the row (G1).
	check(guild.picked_facts().get("Sessions", "") == "8 / 11 · 3 more now" and guild.many_button.text == "Practise 1 · Block door",
		"the chosen row's sessions, and the count starts at one: %s / %s" % [guild.picked_facts(), guild.many_button.text])
	check(guild.many_button.get_meta(HudStyle.ROLE, &"") == &"primary" and guild.many_button.get_parent() == guild.foot
		and guild.count_field.get_index() < guild.many_button.get_index() and guild.many_button.get_index() == guild.foot.get_child_count() - 1,
		"the count, then Practise N, the primary, rightmost in the foot")
	guild.count_field.value = 2
	check(guild.many_button.text == "Practise 2 · Block door", "N follows the field")
	var before_ask: int = requests().size()
	guild.many_button.pressed.emit()
	check(requests().size() == before_ask and guild.many_button.text.begins_with("Spend 2 sessions?"),
		"more than one session asks first: %s" % guild.many_button.text)
	guild.many_button.pressed.emit()
	asked = last_request()
	check(asked.get("action") == "guild.practise" and asked.get("name") == "Block door" and int(asked.get("times", 0)) == 2,
		"Practise 2: %s" % asked)
	feed("MMapper.Guild.Practised", {"name": "Block door", "used": 10, "most": 11, "knowledgePct": 64})
	check(guild.row_controls["block door"]["figures"].text == "10 / 11" and guild.row_controls["block door"]["meter"].figures.text == "64 %",
		"a practice updates its row in place")
	check(guild.sessions_left_words() == "9" and guild.picked_facts().get("Sessions", "") == "10 / 11 · 1 more now",
		"and the sessions left: %s / %s" % [guild.sessions_left_words(), guild.picked_facts()])
	check(requests().filter(func(r: Dictionary) -> bool: return r.get("action") == "guild.list").size() == 1, "with no second prac")
	feed("MMapper.Guild.Practised", {"refused": "You have to stand in order to practice anything."})
	check(guild.words.text.contains("You have to stand"), "a refusal goes to the status line")
	finish("stopped", {"reason": "refused"})
	guild.count_field.value = 1
	guild.row_controls["block door"]["row"].activated.emit(guild.row_controls["block door"]["row"])
	check(last_request().get("times") == 1, "a double click on a row practises it once")
	finish()
	feed("MMapper.Guild.Teacher", {"teacher": "Glorfindel", "kind": "skills", "sessionsLeft": 11, "rows": []})
	check(guild.tabs is TabBar and guild.tabs.visible and guild.tabs.tab_count == 2, "two teachers are two tabs of a TabBar (G4)")
	await compact_guild(guild)
	app.room_chars.occupant_removed.emit(7, {"name": "Erestor"})
	check(not guild.visible, "the guild closes when its master leaves")
	check_guild_room_change()
	check_ended_requests()

	# -- The inn --
	answers.clear()
	before = link.frames.size()
	feature.open_inn("the innkeeper")
	check(requests(before).is_empty(), "the inn asks nothing on opening")
	var inn: Variant = feature.inn
	# FEAT.435: before the price, Offer is the foot's primary, rightmost; once it is here, Rent.
	var foot_end: int = inn.confirm_no.get_index() - 1
	check(inn.action_foot == inn.foot and inn.find_children("WindowFoot", "", true, false).size() == 1, "the inn has one foot")
	check(inn.action_foot.get_child(foot_end) == inn.offer_button and inn.offer_button.get_meta(HudStyle.ROLE, &"") == &"primary"
		and inn.rent_button.get_meta(HudStyle.ROLE, &"") == &"", "before the price, Offer is the primary")
	inn.offer_button.pressed.emit()
	check(last_request().get("action") == "inn.offer", "Offer asks for the quote")
	var sorry: String = "An elven innkeeper tells you 'I am sorry, but you can't rent now.'"
	finish("failed", {"reason": "timeout", "unanswered": false, "text": [sorry]})
	check(inn.inn_receipt.state == ActionReceipt.REFUSED and inn.inn_receipt.text == "Offer: " + sorry,
		"an answer MMapper does not read is shown in the innkeeper's words, not as never sent: %s" % inn.inn_receipt.text)
	inn.offer_button.pressed.emit()
	feed("MMapper.Inn.Offer", {"keeper": "the innkeeper", "perDayCopper": 24594,
		"perDayText": "12 gold coins, 5 silver pennies, and 94 copper pennies",
		"lastsText": "You have enough money for at least five years!"})
	finish()
	check(inn.inn_receipt.state == ActionReceipt.QUOTE and inn.inn_receipt.get_parent() == inn.action_foot and inn.inn_receipt.text.contains("nothing is rented"),
		"the inn's offer is a quote, in its action foot, never a rent: %s" % inn.inn_receipt.text)
	check(inn.action_foot.get_child(foot_end) == inn.rent_button and inn.rent_button.get_meta(HudStyle.ROLE, &"") == &"primary"
		and inn.offer_button.get_meta(HudStyle.ROLE, &"") == &"", "the price here, Rent comes forward as the primary")
	check(inn.rent_money.words() == "12g 5s 94c" and inn.rent_money.visible and inn.lasts.text.contains("five years"), "the quote (as coins) and how long it lasts: %s" % inn.rent_money.words())
	# The user's innkeeper of 2026-10-02, as MMapper sends it: "Rent per day: —" was all the window said.
	feed("MMapper.Inn.Offer", {"keeper": "The innkeeper", "perDayCopper": 26, "perDayText": "26 copper pennies",
		"lastsText": "You have enough money for seven months.", "said": "It will cost you 26 copper pennies per day.",
		"retireAsksRepeat": false, "text": "The innkeeper tells you 'It will cost you 26 copper pennies per day.'\nYou have enough money for seven months."})
	check(inn.rent_money.words() == "26c" and inn.quote.text.contains("26 copper pennies") and inn.lasts.text == "You have enough money for seven months.",
		"MMapper's own field names are read: the price a day and how long the money lasts: '%s', '%s'" % [inn.rent_money.words(), inn.lasts.text])
	check(TradeState.named({"perDayCopper": 1, "rows": [{"knowledgePct": 2, "name": "x"}], "sessions_left": 3})
		== {"per_day_copper": 1, "rows": [{"knowledge_pct": 2, "name": "x"}], "sessions_left": 3}, "a payload's names, at any depth, either way")
	check(answers.size() == 2 and answers[0][1] == "innkeeper", "the offer names its keeper")
	before = link.frames.size()
	inn.rent_button.pressed.emit()
	check(requests(before).is_empty() and inn.confirm.visible, "Rent asks first")
	inn.confirm_yes.pressed.emit()
	check(last_request().get("action") == "inn.rent", "then rents")
	check(inn.inn_receipt.is_pending() and not inn.offer_button.disabled and inn.rent_button.disabled, "Rent is pending and only Rent waits")
	finish("stopped", {"step": 1, "steps": 1, "reason": "no clear answer", "text": ["A troll has arrived."], "unanswered": true})
	check(inn.inn_receipt.state == ActionReceipt.UNCLEAR and inn.inn_receipt.text == "No clear answer. You may have rented. Check whether you are still in the game."
		and not inn.rent_button.disabled, "an unclear rent says so: %s" % inn.inn_receipt.text)
	finish()
	before = link.frames.size()
	inn.retire_button.pressed.emit()
	check(inn.confirm_text.text.contains("thirty days") and inn.confirm_text.text.contains("Here that is %s, taken now." % TradeState.money(26 * 30))
		and inn.confirm_yes.text == "Retire for %s" % TradeState.money(26 * 30),
		"Retire explains itself and names its cost here: %s / %s" % [inn.confirm_text.text, inn.confirm_yes.text])
	inn.confirm_no.pressed.emit()
	check(requests(before).is_empty() and not inn.confirm.visible, "and Not now asks nothing")
	inn.retire_button.pressed.emit()
	inn.confirm_yes.pressed.emit()
	check(last_request().get("action") == "inn.retire", "Retire, confirmed")
	finish()

	# -- The trophies --
	# The rule (the 2026-12-03 picture verdict): a list window shown by any path, with nothing listed, has its Refresh in
	# the head and one empty-state line in the list's place, never a zero-row strip.
	feature.ensure_trophies().show()
	check(feature.trophies.empty_line.is_visible_in_tree() and not feature.trophies.empty_line.text.is_empty()
		and not feature.trophies.list.visible and feature.trophies.refresh_button.get_parent() == feature.trophies.head_row
		and feature.trophies.refresh_button.is_visible_in_tree(), "an empty list window: Refresh in its head, a line in its list's place")
	feature.trophies.hide()
	feature.open_trophies()
	check(last_request().get("action") == "char.trophies", "the trophies are asked for once")
	# FEAT.435: with nothing to show, a short line in place of the table, the search kept.
	check(not feature.trophies.list.visible and feature.trophies.empty_line.visible and feature.trophies.search.visible
		and feature.trophies.empty_line.text.begins_with("No trophies listed yet"), "nothing listed: a short line: %s" % feature.trophies.empty_line.text)
	# The rule (FIX.857 point 13): the line names Refresh only while Refresh can be pressed.
	feature.trophies.update_buttons()
	feature.trophies.rebuild()
	check(feature.trophies.empty_line.text.contains("Refresh") == (not feature.trophies.refresh_button.disabled),
		"the empty line names Refresh only while it can be pressed: \"%s\", Refresh %s" % [feature.trophies.empty_line.text,
		"off" if feature.trophies.refresh_button.disabled else "on"])
	feed("MMapper.Char.Trophies", {"paged": true, "complete": true, "rows": [
		{"name": "a hungry wolf", "kills": 12, "knowledgePct": 45},
		{"name": "the cave troll", "kills": 3, "knowledgePct": 80},
		{"name": "Balin", "kills": 1, "knowledgePct": 5, "player": true}]})
	finish()
	var trophies: Variant = feature.trophies
	check(trophies.shown_names() == PackedStringArray(["a hungry wolf", "the cave troll", "● Balin"]), "by kills first: %s" % trophies.shown_names())
	trophies.sort_by(&"knowledge_pct")
	check(trophies.shown_names()[0] == "the cave troll", "by knowledge")
	trophies.sort_by(&"name")
	check(trophies.shown_names() == PackedStringArray(["a hungry wolf", "● Balin", "the cave troll"]), "by name: %s" % trophies.shown_names())
	trophies.sort_by(&"name")
	check(trophies.shown_names()[0] == "the cave troll", "a second click turns the order round")
	trophies.search.text = "wolf"
	trophies.rebuild()
	check(trophies.shown_names() == PackedStringArray(["a hungry wolf"]) and trophies.summary.text.contains("1 shown"), "the search narrows them")
	trophies.search.text = "dragon"
	trophies.rebuild()
	check(not trophies.list.visible and trophies.empty_line.text == "No trophy matches \"dragon\"" and trophies.summary.text.contains("0 shown"),
		"none found: the short line says so and the count stays: %s / %s" % [trophies.empty_line.text, trophies.summary.text])
	trophies.search.text = "wolf"
	trophies.rebuild()
	check(trophies.list.visible and not trophies.empty_line.visible, "found again, the table is back")
	trophies.search.text = ""
	trophies.players_chip.button_pressed = true
	check(trophies.shown_names() == PackedStringArray(["● Balin"]), "the Players chip shows the players alone (T3): %s" % trophies.shown_names())
	trophies.players_chip.button_pressed = false
	check(trophies.rows_box.get_child(0) is ListRow and trophies.list_head.get_parent() == trophies.column
		and trophies.refresh_button.get_parent() == trophies.head_row, "ListRows under one list head; Refresh in the head (T4)")

	# -- Escape closes the window last opened, and letters stay off the world --
	feature.open_inn("the innkeeper")
	await key(KEY_ESCAPE)
	check(trophies.visible and not inn.visible, "Escape closes the top window first")
	await key(KEY_ESCAPE)
	check(not trophies.visible and not feature.any_open(), "and then the next")
	# FIX.772 K1: an open window leaves the letters their play keys; only a search being typed in keeps them.
	var probe := LetterProbe.new()
	root.add_child(probe)
	root.move_child(probe, 0) # the last to hear an unhandled key: it hears it only if no window took it
	feature.open_inn("the innkeeper")
	await settle(2)
	await key(KEY_Q)
	check(probe.heard.has(KEY_Q), "with a window open and nothing typed in, a letter goes on to its play key")
	feature.close_all()
	probe.heard.clear()
	feature.ensure_trophies().show()
	await settle(2)
	feature.trophies.search.grab_focus()
	await key(KEY_Q)
	await key(KEY_M)
	check(feature.typing() and probe.heard.is_empty(),
		"a search typed in keeps every letter, a #window key's too: %s" % [probe.heard])
	feature.trophies.search.release_focus()
	feature.close_all()
	probe.queue_free()

	check_dialog_boundaries()
	# -- The stubs and the link going away --
	feed("MMapper.Char.Skills", {"sessionsLeft": 3, "rows": [{"name": "Swim", "knowledge": "Good"}]})
	check(trade.skills.get("sessions_left") == 3.0, "Char.Skills reaches its stub")
	feature.forget()
	check(not trade.supported and trade.lists.is_empty() and trade.teachers.is_empty(), "the link going away forgets it all")
	app.queue_free()
	await settle(2)

## Hears the keys no one before it took.
class LetterProbe extends Node:
	var heard: Array[int] = []
	func _unhandled_key_input(event: InputEvent) -> void:
		var pressed := event as InputEventKey
		if pressed != null and pressed.pressed:
			heard.append(pressed.keycode)

## The typed contexts the explorer's add_feature() would give, over the bare explorer's members;
## what the tests change later (remote_echo, the position, the body's room) is read through it.
func contexts_of(host: FakeApp) -> Contexts:
	var contexts := Contexts.new()
	contexts.session.link = host.link
	for feature: Node in host.features:
		if feature is CharItemsScript:
			contexts.session.readers.use_char_items(feature)
	contexts.session.char_sheet = host.char_sheet
	contexts.session.vitals = host.vitals
	contexts.session.collector = host.collector
	contexts.session.room_chars = host.room_chars
	contexts.session._remote_echo = func() -> bool: return host.remote_echo
	contexts.session._last_position = func() -> Dictionary: return host.last_remote_position
	contexts.body._room = func() -> String: return host.body_room
	contexts.map._catalogue = func() -> MapCatalogue: return host.catalogue
	contexts.ui.hud = host.hud
	contexts.ui.features = host.features
	return contexts

func key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func real_explorer() -> void:
	var world: Node = load("res://scenes/world.tscn").instantiate()
	world.auto_load = false
	world.persist_settings = false
	var fake := OfflineLink.new()
	world.link.free()
	world.link = fake
	root.add_child(world)
	await settle(3)
	var windows: Variant = world.get("trade_windows")
	check(windows is TradeWindows and windows in world.features, "the explorer has app.trade_windows as a feature")
	var game: PopupMenu = world.hud.menu.popup_of("Character")
	var labels: PackedStringArray = []
	for i: int in range(game.item_count):
		labels.append(game.get_item_text(i))
	check("Trophies" in labels, "Character > Trophies, with no key: %s" % labels)
	fake.feed([["MMapper.Session.State", {"role": "driving", "trade": 1, "echo": true}]])
	var inventory: Node = null
	for node: Node in world.features:
		if node.has_method("may_speak"):
			inventory = node
	check(inventory != null and inventory.may_speak(), "the inventory may speak while no trade runs")
	(windows as TradeWindows).open_trophies()
	check(world.trade_running() and not inventory.may_speak(), "its quiet requests wait while a trade runs")
	fake.feed([["MMapper.Trade.Operation", {"id": (windows as TradeWindows).state.current, "action": "char.trophies", "status": "done"}]])
	check(not world.trade_running() and inventory.may_speak(), "and go again once it ended")
	await opening_waits_for_quiet_read(world, fake, windows)
	world.queue_free()
	await settle(2)

## FIX.1645: Info, then Guild at once. The sheet's `info` is a quiet read out, so the practice table may not be asked yet
## (FIX.1644); it waits and goes once the read is answered, and a window closed meanwhile asks nothing.
func opening_waits_for_quiet_read(world: Node, fake: OfflineLink, windows: TradeWindows) -> void:
	var gate: SessionGate = world.contexts.session.gate
	var gate_seconds: Array[float] = [0.0]
	gate.clock = func() -> float:
		gate_seconds[0] += 10.0
		return gate_seconds[0]
	gate.answered_source = func() -> bool: return true
	var quiet: QuietRead = world.contexts.session.quiet
	settle_reads_at_once(quiet)
	fake.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true,
		"quiet": 1, "trade": 1}]])
	fake.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90,
		"position": "standing"})])
	fake.feed([ProtocolFrames.room_chars_set([])])
	await settle(3)
	for read: int in range(6):
		await answer_quiet(fake, quiet)
	check(quiet.out.is_empty() and quiet.held.is_empty() and quiet.queue.is_empty(), "the login's reads are all answered: %s" % [quiet.out])
	quiet.ask("info", Callable(), AutoCommands.SOURCE_CHARACTER_SHEET, "info")
	check(quiet.reading(), "the sheet's `info` is out")
	var before: int = fake.packages.size()
	windows.open_guild("Erestor")
	await settle(3)
	check(guild_lists(fake, before) == 0, "the practice table is not asked while the read is out")
	var line: String = windows.guild.status.text
	check(line.contains("waiting"), "the guild says it waits to ask: %s" % line)
	await answer_quiet(fake, quiet)
	check(guild_lists(fake, before) == 1, "once the read is answered the practice table is asked, once: %d" % guild_lists(fake, before))
	check(windows.state.busy() and str(windows.state.operation(windows.state.current)["action"]) == "guild.list",
		"and it is the request running")
	fake.feed([["MMapper.Trade.Operation", {"id": windows.state.current, "action": "guild.list", "status": "done"}]])
	windows.close(windows.guild)
	await settle(2)
	quiet.ask("info", Callable(), AutoCommands.SOURCE_CHARACTER_SHEET, "info")
	before = fake.packages.size()
	windows.open_guild("Erestor")
	windows.close(windows.guild)
	await answer_quiet(fake, quiet)
	check(guild_lists(fake, before) == 0 and not windows.state.busy(), "a window closed while it waited asks nothing")

func answer_quiet(fake: OfflineLink, quiet: QuietRead) -> void:
	if not quiet.out.is_empty():
		fake.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str(quiet.out["id"]), "text": str(quiet.out["text"]), "status": "done", "lines": []}]])
	await settle(3)

func guild_lists(fake: OfflineLink, since: int) -> int:
	var count: int = 0
	for one: Array in fake.packages.slice(since):
		if one[0] == Protocol.MMAPPER_TRADE_REQUEST and str((one[1] as Dictionary).get("action", "")) == "guild.list":
			count += 1
	return count
