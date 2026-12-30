# tier: fast
extends "res://tests/test_support.gd"

# The shop window (src/runtime/hud/shop_window.gd) on its own: what it shows for a given MMapper.Shop.List, and what each
# click asks of MMapper. Synthetic, no map: the window stands in a real TradeWindows over a real TradeState, on a
# bare explorer handed over in typed contexts, with a link that records what would be sent. The window never sends
# a MUME command: a click is one `MMapper.Trade.Request {id, action, ...}` (docs/current/session-and-protocol.md, "The
# protocol"), which MMapper turns into `buy [count] <number>`, `sell <selector>` and the like, so "the command" a
# check compares is that request's payload, whole, without its id.
#
# tests/trade_windows_smoke.gd walks one happy path through all four windows; this one is the shop's own:
#   - the rows: MMapper's order, numbers, singular names, counts, condition and age, the price ceiling, a price of
#     nothing, a price only in words, no price, group rules, namesakes under their own numbers, an empty answer,
#     a long and an incomplete one, no row twice after a refresh;
#   - the purse: unknown, exactly enough, a copper short, per piece, and a purse stated later;
#   - Buy and Show: the request for a row, a count (1 to 20), a piece by its place or by its own number, nothing
#     chosen, a row that left the list;
#   - the filters: every chip's words, the search box, the local search, one answer kept per filter;
#   - the pieces: asked for once, given with the rows, kept open across a refresh;
#   - Yours: what a trade buys, namesakes numbered, stacks, MMapper's own selectors, Sell with and without its
#     confirmation, Sell ticked, Offer (`value`, FEAT.32) and a value MMapper reads;
#   - (Mend and Resize, the receipt, the tab only where the shop mends: tests/shop_mend_smoke.gd);
#   - the keeper's replies: bought, cannot afford, does not have it, closed; the operation's status line;
#   - the keeper leaving and the window closing with a request on its way, a late answer, opening again;
#   - thirty opens leave no node behind.
#
#   ./run.sh --headless --script tests/shop_window_smoke.gd

const TradeWindowsScript = preload("res://src/runtime/hud/trade_windows.gd")
const ShopWindowScript = preload("res://src/runtime/hud/shop_window.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

## The members of the explorer the feature reads.
class FakeApp extends Node:
	var link: MumeLink = null
	var char_sheet: CharSheet = null
	var room_chars: RoomChars = null
	var catalogue: MapCatalogue = null
	var body_room: String = ""
	var last_remote_position: Dictionary = {}
	var features: Array[Node] = []

## Angdil's stock: three helms in two groups, as in trade_windows_smoke, and the rows that try the edges.
const HELMS: Array = [
	{"number": 470, "count": 41, "name": "blood-encrusted helms", "singular": "blood-encrusted helm",
		"condition": "flawless", "age": "new", "price_copper": 9700, "price_text": "4 gold 17 silver", "group": 0},
	{"number": 513, "count": 14, "name": "great helms", "singular": "great helm",
		"condition": "flawless", "age": "new", "price_copper": 9701, "price_text": "4 gold 17 silver 1 copper", "group": 0},
	{"number": 636, "count": 1, "name": "a reinforced leather helm", "singular": "reinforced leather helm",
		"condition": "worn", "age": "", "price_copper": 441, "price_text": "4 silver 41 copper", "group": 1},
]
const EDGES: Array = [
	# A namesake of 513 under its own number, a price of nothing, a price only in words, no price at all, no
	# singular, and a name the classifier has never heard of.
	{"number": 514, "count": 1, "name": "a great helm", "singular": "great helm", "condition": "", "age": "old",
		"price_copper": 0, "group": 1},
	{"number": 700, "count": 1, "name": "a silmaril", "price_text": "more than you will ever own", "group": 1},
	{"number": 701, "count": 1, "name": "a zxqv of thrumbling", "group": 2},
]

var failed: bool = false
var app: FakeApp
var link: OfflineLink
var feature: TradeWindows
var trade: TradeState
var shop: ShopWindowScript
var items: CharItemsScript

func feed(package: String, payload: Variant) -> void:
	link.feed([[package, payload]])

## The request payloads sent since frame `from`, each without its id.
func requests(from: int = 0) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i: int in range(from, link.frames.size()):
		if link.frames[i][0] == TradeState.REQUEST:
			var payload: Dictionary = (link.frames[i][1] as Dictionary).duplicate(true)
			payload.erase("id")
			found.append(payload)
	return found

func last_request() -> Dictionary:
	var found: Array[Dictionary] = requests()
	return found[-1] if not found.is_empty() else {}

func mark() -> int:
	return link.frames.size()

## MMapper finishes the current request.
func finish(status: String = "done", extra: Dictionary = {}) -> void:
	var id: String = trade.current
	if id.is_empty():
		return
	var op: Dictionary = {"id": id, "action": trade.operation(id)["action"], "status": status}
	op.merge(extra, true)
	feed("MMapper.Trade.Operation", op)

func list(rows: Array, query: String = "", extra: Dictionary = {}) -> void:
	var payload: Dictionary = {"keeper": "Angdil", "query": query, "paged": false, "complete": true, "rows": rows}
	payload.merge(extra, true)
	feed("MMapper.Shop.List", payload)

func purse(gold: int, silver: int, copper: int) -> void:
	feed("MMapper.Char.Score", {"reply": "info", "gold": gold, "silver": silver, "copper": copper})

func carry(entries: Array) -> void:
	var listed: Array = []
	for entry: Variant in entries:
		var item: Dictionary = {"name": entry, "count": 1, "condition": null, "flags": []} if entry is String else entry
		listed.append(item)
	feed("MMapper.Char.Inventory", {"owner": "you", "peek": false, "items": listed})

## The stock's rows as drawn, top to bottom: [number text, name, count, condition, price] per row, the group rules
## included (their number text is empty).
func drawn() -> Array:
	var rows: Array = []
	var top: TreeItem = shop.stock.get_root()
	if top == null:
		return rows
	for item: TreeItem in top.get_children():
		rows.append([item.get_text(0), item.get_text(1), item.get_text(2), item.get_text(3), ShopWindowScript.price_of(item)])
	return rows

## The selectors of the rows Yours offers for sale (yours_controls also keeps the Mend rows' buttons).
func offered() -> Array:
	return shop.yours_controls.keys().filter(func(target: String) -> bool: return (shop.yours_controls[target] as Dictionary).has("tick"))

## Sells the Yours row of `target` as a pick and Sell do, nothing ticked (SH6).
func sell_row(target: String) -> void:
	for key: String in shop.yours_controls:
		if (shop.yours_controls[key] as Dictionary).has("tick"):
			(shop.yours_controls[key]["tick"] as CheckBox).button_pressed = false
	shop.pick_yours(target)
	shop.sell_ticked.pressed.emit()

func dimmed(number: int, piece: int = -1) -> bool:
	var item: TreeItem = shop.stock_item(number, piece)
	return item != null and item.get_custom_color(5) == ShopWindowScript.dimmed_ink()

func colour_of(label: Label) -> Color:
	return label.get_theme_color("font_color")

## The shop opened fresh on Angdil's plain list with `rows`.
func open_with(rows: Array, extra: Dictionary = {}) -> void:
	feature.close_all()
	trade.reset_shop()
	feature.open_shop("Angdil")
	list(rows, "", extra)
	finish()

func run() -> void:
	build()
	await settle(2)
	check_statics()
	check_bare_show()
	check_rows()
	check_purse()
	check_buy_and_show()
	check_late_show()
	check_filters()
	check_pieces()
	check_narrow_price()
	check_yours()
	check_replies()
	check_leaving()
	await check_long_and_repeated()
	app.queue_free()
	await settle(2)
	print("shop_window_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "all passed"])
	end_test(1 if failed else 0)

func build() -> void:
	app = FakeApp.new()
	link = OfflineLink.new()
	app.link = link
	app.add_child(link)
	app.char_sheet = CharSheet.new()
	app.char_sheet.listen(link)
	app.add_child(app.char_sheet)
	app.room_chars = RoomChars.new()
	app.add_child(app.room_chars)
	items = CharItemsScript.new()
	items.listen(link)
	app.add_child(items)
	items.set_process(false)
	app.features.append(items)
	app.catalogue = MapCatalogue.new()
	app.catalogue.room_table.add(room_record("smithy", {"fields": {"mobflag": ["SHOP", "WEAPON_SHOP"]}}))
	app.catalogue.room_table.add(room_record("armoury", {"fields": {"mobflag": ["SHOP", "ARMOUR_SHOP"]}}))
	app.catalogue.room_table.add(room_record("bakery", {"fields": {"mobflag": ["FOOD_SHOP"]}}))
	app.catalogue.room_table.add(room_record("market", {"fields": {"mobflag": ["SHOP"]}}))
	app.body_room = "market"
	feature = TradeWindowsScript.new()
	feature.use_state(TradeState.new())
	var contexts := Contexts.new()
	contexts.session.link = link
	contexts.session.readers.use_char_items(items)
	contexts.session.char_sheet = app.char_sheet
	contexts.session.room_chars = app.room_chars
	contexts.session._remote_echo = func() -> bool: return true
	contexts.session._last_position = func() -> Dictionary: return app.last_remote_position
	contexts.body._room = func() -> String: return app.body_room
	contexts.map._catalogue = func() -> MapCatalogue: return app.catalogue
	contexts.ui.features = app.features
	contexts.commands._send_to_mume = func(text: String, _echo: bool) -> bool: return link.send_command(text)
	feature.bind_contexts(contexts)
	root.add_child(app)
	app.add_child(feature)
	trade = feature.state
	shop = feature.ensure_shop()
	feed("MMapper.Session.State", {"role": "driving", "trade": 1})

# -- What needs no shop ---------------------------------------------------------------------------

func check_statics() -> void:
	check(ShopWindowScript.price_words({"price_copper": 9700, "price_text": "4 gold 17 silver"}) == "≤ 4g 17s",
		"a price is its ceiling in the purse's own figures")
	check(ShopWindowScript.price_words({"price_copper": 0}) == "≤ 0c", "a price of nothing is said, not left blank")
	check(ShopWindowScript.price_words({"price_copper": -1, "price_text": "a fortune"}) == "a fortune",
		"a price MMapper could not count is MUME's own words")
	check(ShopWindowScript.price_words({}) == "", "and no price at all is blank")
	check(ShopWindowScript.condition_words({"condition": "worn", "age": "old"}) == "worn, old", "condition, then age")
	check(ShopWindowScript.condition_words({"condition": "", "age": "old"}) == "old"
		and ShopWindowScript.condition_words({"condition": "worn"}) == "worn" and ShopWindowScript.condition_words({}) == "",
		"either alone, or neither")
	check(ShopWindowScript.clock(120.0) == "2:00" and ShopWindowScript.clock(119.2) == "2:00" and ShopWindowScript.clock(61.0) == "1:01"
		and ShopWindowScript.clock(0.0) == "0:00" and ShopWindowScript.clock(599.5) == "10:00", "a countdown rounds up to the second")
	check(not ShopWindowScript.damaged({"condition": "brand new"}) and not ShopWindowScript.damaged({}) and not ShopWindowScript.damaged({"condition": "flawless"})
		and not ShopWindowScript.damaged({"condition": "New"}) and ShopWindowScript.damaged({"condition": "cracked"}),
		"only a condition worse than flawless or new can be mended")
	check(ShopWindowScript._worn_filters() == PackedStringArray(["worn on arms", "worn on back", "worn on body", "worn on feet",
		"worn on finger", "worn on hands", "worn on head", "worn on legs", "worn on wrist", "worn about body", "worn across back",
		"worn as belt"]), "the Worn on chip's words are MUME's: %s" % ShopWindowScript._worn_filters())
	check(TradeWindows.trade_of(["SHOP", "ARMOUR_SHOP"]) == "armour" and TradeWindows.trade_of(["PET_SHOP"]) == "pet"
		and TradeWindows.trade_of(["SHOP"]) == "" and TradeWindows.trade_of([]) == "", "the trade comes from the room's flags")

# -- Shown with nothing known ---------------------------------------------------------------------

## The rule (the 2026-12-03 picture verdict): however the shop is shown, with no keeper, list or purse known, it has its
## head (a title, the purse's slot), its foot (Buy in its place) and one line in the stock's place, never a bare frame.
func check_bare_show() -> void:
	feature.close_all()
	shop.show()
	check(not shop.title.text.is_empty() and shop.title.is_visible_in_tree(), "a shown shop has a title: '%s'" % shop.title.text)
	check(shop.purse_money.get_parent() == shop.head_row and shop.purse_money.is_visible_in_tree()
		and shop.purse_money.get_child_count() > 0, "and its purse's slot in the head, a dash while unknown")
	check(shop.foot != null and shop.foot.is_visible_in_tree() and shop.buy_button.is_visible_in_tree()
		and shop.count.is_visible_in_tree(), "and its foot with the count and Buy")
	check(shop.empty_line.is_visible_in_tree() and not shop.empty_line.text.is_empty() and not shop.stock.visible,
		"and a line in the stock's place: '%s'" % shop.empty_line.text)
	shop.hide()

# -- The rows -------------------------------------------------------------------------------------

func check_rows() -> void:
	# Before anything is listed.
	var before: int = mark()
	feature.open_shop("Angdil")
	check(shop.visible and shop.title.text == "Angdil" and shop.tab == "sale", "the window is the keeper's, on For sale")
	check(requests(before) == [{"action": "shop.list"}], "opening asks for the plain list and nothing else: %s" % str(requests(before)))
	check(drawn().is_empty() and not shop.stock.visible and shop.empty_line.visible and shop.empty_line.text == "Asking the keeper…",
		"until it comes one line stands in the stock's place: %s" % shop.empty_line.text)
	check(shop.buy_button.disabled and shop.show_button.disabled, "with nothing chosen Buy and Show are off")
	check(shop.stock.columns == ShopWindowScript.STOCK_COLUMNS and shop.stock.get_column_title(0) == "No."
		and [shop.stock.get_column_title(5), shop.stock.get_column_title(6), shop.stock.get_column_title(7)] == ["", "", "Price"],
		"the stock's columns: four of facts, the ceiling's mark, then gold, silver and copper under one head, Price (SH1)")
	# The list: MMapper's order and its own fields.
	var rows: Array = HELMS.duplicate(true)
	rows.append_array(EDGES.duplicate(true))
	list(rows)
	finish()
	check(drawn() == [
		["470", "blood-encrusted helm", "41", "flawless, new", "≤ 4g 17s"],
		["513", "great helm", "14", "flawless, new", "≤ 4g 17s 1c"],
		["", "· · ·", "", "", ""],
		["636", "reinforced leather helm", "1", "worn", "≤ 4s 41c"],
		["514", "great helm", "1", "old", "≤ 0c"],
		["700", "a silmaril", "1", "", "more than you will ever own"],
		["", "· · ·", "", "", ""],
		["701", "a zxqv of thrumbling", "1", "", ""],
	], "the rows are MMapper's, in its order, a rule between groups: %s" % str(drawn()))
	check(not shop.long_note.visible, "and the note goes")
	var rule: TreeItem = shop.stock.get_root().get_child(2)
	check(not rule.is_selectable(0) and not rule.is_selectable(1) and rule.get_metadata(0) == null, "a rule is not a row to choose")
	check(shop.stock_item(470).get_child_count() == 1 and shop.stock_item(470).collapsed
		and shop.stock_item(636).get_child_count() == 0, "only a row of more than one piece opens")
	check(shop.stock_item(513) != shop.stock_item(514) and ShopWindowScript.price_of(shop.stock_item(514)) == "≤ 0c",
		"namesakes are two rows, each under its own number")
	check(shop.stock_item(999) == null and shop.stock_item(470, 3) == null, "no row for a number or a piece not listed")
	# A second answer to the same query replaces the first: no row twice.
	list(HELMS)
	check(drawn().size() == 4 and shop.stock_item(700) == null, "a new answer replaces the old one: %s" % str(drawn()))
	list(HELMS)
	shop.refresh()
	shop.rebuild_stock()
	var numbers: Array = drawn().map(func(row: Array) -> String: return row[0])
	check(numbers == ["470", "513", "", "636"], "and no row stands twice after a refresh: %s" % str(numbers))
	# An answer with nothing in it, and one MUME cut short.
	list([])
	check(drawn().is_empty() and shop.empty_line.visible and shop.empty_line.text == "The keeper has nothing for sale",
		"an empty answer draws no row and says so, not `asking`: %s" % shop.empty_line.text)
	check(shop.buy_button.disabled, "nor anything to buy")
	list(HELMS, "", {"paged": true, "complete": false})
	check(shop.long_note.visible and shop.long_note.text.contains("narrow it with a chip"), "a list MUME cut short says so: %s" % shop.long_note.text)
	list(HELMS)
	check(not shop.long_note.visible, "and a whole one does not")
	# A list with entries that are not rows is dropped whole at the edge (ADR 0223, FIX.839: the link's one decoder
	# types every field a reader reads): the shop keeps the last good list and the drop is counted.
	var last_good: Array = drawn()
	var dropped_before: int = link.decoder.dropped()
	list([HELMS[0], "junk", 7, null, HELMS[2]])
	check(drawn() == last_good and link.decoder.dropped() == dropped_before + 1,
		"a list with an entry that is no row is dropped at the edge and the last good list stays: %s" % str(drawn()))
	# A row with nothing but a name: unknown number, one piece.
	list([{"name": "a mystery"}])
	check(drawn() == [["-1", "a mystery", "1", "", ""]], "a row with only a name is shown as far as it is known: %s" % str(drawn()))
	feature.close_all()

# -- The purse ------------------------------------------------------------------------------------

func check_purse() -> void:
	# Never stated: nothing is dimmed.
	open_with(HELMS)
	check(shop.purse_words() == "Purse —", "a purse MUME never stated is a dash: %s" % shop.purse_words())
	# Drawn (FIX.857 point 1): the head says "Purse" before its dash, and the foot's total stands beside the count.
	check(shop.purse_word.is_visible_in_tree() and shop.purse_word.get_parent() == shop.head_row
		and shop.purse_word.get_index() < shop.purse_money.get_index(), "the purse is named in the head, before its coins")
	check(shop.buy_total.is_visible_in_tree() and not shop.buy_total.text.is_empty(),
		"the total stands in the foot on For sale, a dash until a priced row is picked: \"%s\"" % shop.buy_total.text)
	check(not dimmed(470) and not dimmed(513) and not dimmed(636), "and then no row is dimmed")
	# Stated while the list stands: the rows follow.
	purse(4, 17, 0)
	check(shop.purse_words() == "Purse 4g 17s", "the purse follows the character sheet: %s" % shop.purse_words())
	check(not dimmed(470), "a row the purse covers to the copper is not dimmed")
	check(dimmed(513), "a row one copper dearer is, once the purse is stated")
	check(not dimmed(636), "a cheaper one is not")
	check(shop.stock_item(513) != null and shop.stock_item(513).get_text(1) == "great helm", "dimmed, not hidden")
	# The colours of a row that is not dimmed: text, the condition muted.
	check(shop.stock_item(470).get_custom_color(1) == HudStyle.ink(null, &"text") and shop.stock_item(470).get_custom_color(3) == HudStyle.ink(null, &"text_dim"),
		"a row's condition is muted beside its name")
	# A price unknown or nothing is never out of reach.
	purse(0, 0, 0)
	var rows: Array = HELMS.duplicate(true)
	rows.append_array(EDGES.duplicate(true))
	list(rows)
	check(shop.purse_words() == "Purse 0c" and dimmed(636) and not dimmed(514) and not dimmed(700) and not dimmed(701),
		"with an empty purse a price of nothing and an unknown price stay undimmed")
	# The pieces are dimmed each by its own price.
	purse(4, 0, 0)
	feed("MMapper.Shop.List", {"keeper": "Angdil", "query": "470", "number": 470, "pieces": [
		{"condition": "flawless", "age": "new", "price_copper": 9700}, {"condition": "worn", "age": "old", "price_copper": 8000}]})
	check(dimmed(470) and dimmed(470, 0) and not dimmed(470, 1), "a piece the purse covers is not dimmed under a row that is")
	# A dimmed row can still be chosen and asked for: MUME decides.
	shop.choose(513)
	check(not shop.buy_button.disabled, "a dimmed row can still be bought: MUME has the last word")
	# A deal puts the purse in doubt.
	feed("MMapper.Shop.Deal", {"kind": "buy", "keeper": "Angdil", "amount_copper": 8000, "items": ["a blood-encrusted helm"], "said": "Thanks."})
	check(shop.purse_words() == "Purse 4g (stale)" and shop.purse.visible and shop.purse.text == "●" and shop.purse_money.tone == HudStyle.ink(null, &"text_dim"),
		"a deal puts the purse in doubt, a dot beside its coins (SH5): %s" % shop.purse_words())
	purse(0, 0, 12)
	check(shop.purse_words() == "Purse 12c" and not shop.purse.visible and shop.purse_money.get_parent() == shop.head_row,
		"until MUME states it again; the coins in the head: %s" % shop.purse_words())
	feed("MMapper.Shop.Deal", {"kind": "value", "keeper": "Angdil", "item": "helm", "amount_copper": 5})
	check(shop.purse_words() == "Purse 12c", "a value pays nothing and leaves the purse fresh")
	feature.close_all()

# -- Buy and Show ---------------------------------------------------------------------------------

func check_buy_and_show() -> void:
	purse(50, 0, 0)
	var rows: Array = HELMS.duplicate(true)
	rows.append_array(EDGES.duplicate(true))
	open_with(rows)
	var before: int = mark()
	check(shop.buy_chosen() == "" and shop.show_chosen() == "" and requests(before).is_empty(), "nothing chosen, nothing asked")
	# One of a row.
	shop.choose(636)
	check(shop.chosen == {"number": 636, "piece": -1} and not shop.buy_button.disabled and not shop.show_button.disabled,
		"a row chosen turns Buy and Show on")
	check(shop.count.editable and shop.count.min_value == 1.0 and shop.count.max_value == 20.0 and shop.count.value == 1.0,
		"the count runs from 1 to 20 and starts at 1")
	shop.buy_button.pressed.emit()
	check(requests(before) == [{"action": "shop.buy", "number": 636}], "Buy for one is the number alone: %s" % str(requests(before)))
	check(trade.busy() and shop.buy_receipt.text == "Buy: asked MMapper…" and shop.cancel_button.visible, "the receipt beside Buy says it was asked")
	# A second click while the first is on its way asks nothing.
	before = mark()
	shop.buy_button.pressed.emit()
	check(requests(before).is_empty() and shop.status.text == "Not sent: Waiting for MMapper to finish Buy.",
		"a second Buy waits for the first: %s" % shop.status.text)
	finish()
	check(shop.buy_receipt.text == "Buy: done." and not shop.cancel_button.visible, "and done is said")
	# A count.
	shop.count.value = 3
	before = mark()
	shop.buy_button.pressed.emit()
	check(requests(before).is_empty() and shop.buy_button.text == "Buy 3? Press again", "Buy for three asks once: %s" % shop.buy_button.text)
	shop.buy_button.pressed.emit()
	check(last_request() == {"action": "shop.buy", "number": 636, "count": 3}, "Buy for three sends the count: %s" % last_request())
	finish()
	shop.count.value = 25
	check(shop.count.value == 20.0, "the count stops at twenty")
	shop.buy_button.pressed.emit()
	shop.buy_button.pressed.emit()
	check(last_request() == {"action": "shop.buy", "number": 636, "count": 20}, "and twenty is the most asked for: %s" % last_request())
	finish()
	shop.count.value = 0
	shop.buy_button.pressed.emit()
	check(shop.count.value == 1.0 and last_request() == {"action": "shop.buy", "number": 636}, "nor fewer than one: %s" % last_request())
	finish()
	# Namesakes are bought by their numbers.
	shop.choose(514)
	shop.buy_button.pressed.emit()
	check(last_request() == {"action": "shop.buy", "number": 514}, "the second great helm is its own number: %s" % last_request())
	finish()
	shop.choose(513)
	shop.buy_button.pressed.emit()
	check(last_request() == {"action": "shop.buy", "number": 513}, "and the first its own: %s" % last_request())
	finish()
	# Show.
	shop.show_button.pressed.emit()
	check(last_request() == {"action": "shop.show", "number": 513}, "Show names the row: %s" % last_request())
	check(shop.show_box.visible and shop.show_pane.text == "Not seen yet", "the details pane waits for the reply (SH3)")
	finish("done", {"text": ["A great helm.", "It is flawless."]})
	check(shop.show_box.visible and shop.show_pane.text == "A great helm.\nIt is flawless.", "Show's reply fills the details pane: %s" % shop.show_pane.text)
	shop.show_button.pressed.emit()
	finish("done", {"text": "One line."})
	check(shop.show_pane.text == "One line.", "a reply in one string is taken too")
	shop.show_button.pressed.emit()
	finish("done", {"text": []})
	check(shop.show_pane.text == "Not seen yet", "an empty reply shows nothing seen")
	# A piece: by its place, the count left out.
	feed("MMapper.Shop.List", {"keeper": "Angdil", "query": "470", "number": 470, "pieces": [
		{"condition": "flawless", "age": "new", "price_copper": 9700}, {"condition": "worn", "age": "old", "price_copper": 8000}]})
	shop.count.value = 5
	shop.choose(470, 1)
	check(shop.chosen == {"number": 470, "piece": 1} and not shop.count.editable, "a piece chosen: the count is not for it")
	shop.buy_button.pressed.emit()
	check(last_request() == {"action": "shop.buy", "number": 470, "piece": 2}, "Buy on a piece is its place under the row, from 1: %s" % last_request())
	finish()
	shop.show_button.pressed.emit()
	check(last_request() == {"action": "shop.show", "number": 470}, "Show on a piece shows its row: %s" % last_request())
	finish()
	shop.choose(470)
	check(shop.count.editable, "back on the row the count is")
	shop.buy_button.pressed.emit()
	shop.buy_button.pressed.emit()
	check(last_request() == {"action": "shop.buy", "number": 470, "count": 5}, "and counts again: %s" % last_request())
	finish()
	shop.count.value = 1
	# A piece MMapper numbered on its own is bought by that number.
	var with_pieces: Array = [{"number": 800, "count": 2, "name": "bows", "singular": "bow", "price_copper": 100,
		"pieces": [{"number": 801, "condition": "new", "price_copper": 100}, {"number": 802, "condition": "worn", "price_copper": 60}]}]
	list(with_pieces)
	check(shop.stock_item(800).get_child_count() == 2 and shop.stock_item(800, 1).get_text(3) == "worn",
		"pieces that come with the rows stand under their row")
	shop.choose(800, 1)
	shop.buy_button.pressed.emit()
	check(last_request() == {"action": "shop.buy", "number": 802}, "a piece with its own number is bought by it: %s" % last_request())
	finish()
	# A row that left the list is not bought unseen.
	list(rows)
	shop.choose(636)
	list([HELMS[0]])
	before = mark()
	check(shop.stock_item(636) == null and shop.stock.get_selected() == null, "the chosen row left the list")
	check(shop.chosen.is_empty() and shop.buy_button.disabled and shop.show_button.disabled, "so nothing is chosen any more: %s" % str(shop.chosen))
	shop.buy_chosen()
	check(requests(before).is_empty(), "and Buy asks for nothing unseen: %s" % str(requests(before)))
	# A chosen row that stays is still chosen after a new answer.
	list(rows)
	shop.choose(513)
	list(rows)
	check(shop.chosen == {"number": 513, "piece": -1} and shop.stock.get_selected() == shop.stock_item(513), "a row still listed stays chosen")
	feature.close_all()

# -- The filters ----------------------------------------------------------------------------------

func check_filters() -> void:
	open_with(HELMS)
	var chips: Array[Button] = shop._chip_buttons
	var texts: Array = chips.map(func(chip: Button) -> String: return chip.text)
	check(texts == ["All", "Worn on ▾", "Weapons ▾", "Wielded ▾", "Edible", "Containers"], "the chips: %s" % str(texts))
	# Each chip is one filtered list.
	chips[4].pressed.emit()
	check(last_request() == {"action": "shop.list", "filter": "edible"} and shop.query == "edible", "Edible: %s" % last_request())
	check(drawn().size() == 4, "the last answer stays in view until the new one comes")
	list([{"number": 900, "count": 3, "name": "loaves of bread", "singular": "loaf of bread", "price_copper": 12, "group": 0}], "edible")
	finish()
	check(drawn() == [["900", "loaf of bread", "3", "", "≤ 12c"]], "the filter's answer replaces it: %s" % str(drawn()))
	chips[5].pressed.emit()
	check(last_request() == {"action": "shop.list", "filter": "containers"}, "Containers: %s" % last_request())
	finish()
	var wanted: Dictionary = {1: [0, "worn on arms"], 2: [3, "weapons that cleave"], 3: [1, "wielded with two hands"]}
	for chip: int in wanted:
		(chips[chip] as MenuButton).get_popup().id_pressed.emit(wanted[chip][0])
		check(last_request() == {"action": "shop.list", "filter": wanted[chip][1]}, "a menu chip's choice: %s" % last_request())
		finish()
	var weapons: PopupMenu = (chips[2] as MenuButton).get_popup()
	var kinds: Array = []
	for i: int in range(weapons.item_count):
		kinds.append(weapons.get_item_text(i))
	check(kinds == ["weapons that slash", "weapons that pierce", "weapons that crush", "weapons that cleave"], "Weapons' words: %s" % str(kinds))
	# SH2: one search. Typing narrows what is listed and asks nobody; where it matches nothing listed, Ask the keeper
	# stands beside it, and it or Enter asks the keeper, trimmed.
	var before: int = mark()
	shop.narrow.text = "blood helm"
	shop.narrow.text_changed.emit("blood helm")
	check(requests(before).is_empty() and drawn().is_empty(), "typing asks nobody")
	check(shop.ask_button.visible and shop.ask_button.text == "Ask the keeper for \"blood helm\"" and shop.ask_button.get_parent() == shop.narrow.get_parent(),
		"matching nothing, Ask the keeper stands beside the search: %s" % shop.ask_button.text)
	shop.narrow.text_submitted.emit("  blood helm ")
	check(requests(before) == [{"action": "shop.list", "filter": "blood helm"}], "Enter asks once, trimmed: %s" % str(requests(before)))
	check(shop.narrow.text == "" and shop.query == "blood helm", "the keeper's answer is the list now, the search cleared")
	finish()
	before = mark()
	shop.narrow.text = " blood helm"
	shop.narrow.text_changed.emit(" blood helm")
	shop.ask_button.pressed.emit()
	check(requests(before) == [{"action": "shop.list", "filter": "blood helm"}], "Ask asks the keeper once, as Enter does: %s" % str(requests(before)))
	finish()
	chips[0].pressed.emit()
	check(last_request() == {"action": "shop.list"} and shop.query == "", "All is the plain list: %s" % last_request())
	shop.narrow.text = "great"
	shop.narrow.text_changed.emit("great")
	check(not shop.ask_button.visible, "a search that matches what is listed asks nothing")
	shop.narrow.text = ""
	shop.narrow.text_changed.emit("")
	# One answer is kept per filter.
	check(drawn().size() == 4 and shop.stock_item(470) != null, "back on All its own last answer shows at once, before MUME answers")
	finish()
	chips[4].pressed.emit()
	check(drawn() == [["900", "loaf of bread", "3", "", "≤ 12c"]], "and Edible's too: %s" % str(drawn()))
	finish()
	chips[0].pressed.emit()
	finish()
	# The local search narrows without asking.
	before = mark()
	shop.narrow.text = "GREAT"
	shop.narrow.text_changed.emit("GREAT")
	check(drawn() == [["513", "great helm", "14", "flawless, new", "≤ 4g 17s 1c"]], "the local search narrows, whatever the case: %s" % str(drawn()))
	shop.narrow.text = "encrusted helms"
	shop.narrow.text_changed.emit("encrusted helms")
	check(drawn().size() == 1 and shop.stock_item(470) != null, "by the plural MUME listed as well as the singular")
	shop.narrow.text = "no such thing"
	shop.narrow.text_changed.emit("no such thing")
	check(drawn().is_empty(), "to nothing")
	shop.narrow.text = "  "
	shop.narrow.text_changed.emit("  ")
	check(drawn().size() == 4, "and blanks narrow nothing")
	check(requests(before).is_empty(), "all without asking anyone")
	# Opening again clears both boxes and the query.
	shop.narrow.text = "great"
	shop.query = "edible"
	feature.open_shop("Angdil")
	check(shop.narrow.text == "" and shop.query == "" and drawn().size() == 4, "opening again starts from the plain list")
	finish()
	feature.close_all()

# -- The pieces -----------------------------------------------------------------------------------

func check_pieces() -> void:
	open_with(HELMS)
	var before: int = mark()
	var row: TreeItem = shop.stock_item(470)
	check(row.get_first_child().get_text(1) == "…" and not row.get_first_child().is_selectable(1), "a closed row holds a place for its pieces")
	row.collapsed = false
	check(requests(before) == [{"action": "shop.pieces", "number": 470}], "opening it asks for its pieces: %s" % str(requests(before)))
	check(shop.expanded.has(470), "and it is kept open")
	# The pieces come: by `number`, or by the query being the number.
	feed("MMapper.Shop.List", {"keeper": "Angdil", "query": "470", "pieces": [
		{"condition": "flawless", "age": "new", "price_copper": 9700}, {"condition": "worn", "age": "old", "price_copper": 8000},
		{"condition": "", "age": "", "price_text": "ask"}]})
	finish()
	row = shop.stock_item(470)
	check(row.get_child_count() == 3 and not row.collapsed, "one sub-row per piece, the row still open")
	check(shop.stock_item(470, 0).get_text(1).strip_edges() == "piece 1" and ShopWindowScript.price_of(shop.stock_item(470, 2)) == "ask"
		and shop.stock_item(470, 2).get_text(3) == "", "each with its own condition and price")
	check(drawn().size() == 4 and trade.rows_of("").size() == 3, "the pieces leave the list as it was")
	# Closed and opened again: not asked for twice.
	before = mark()
	row.collapsed = true
	check(not shop.expanded.has(470), "closed, it stays closed")
	shop.rebuild_stock()
	check(shop.stock_item(470).collapsed, "through a redraw")
	shop.stock_item(470).collapsed = false
	check(requests(before).is_empty() and shop.expanded.has(470), "opened again, the pieces known are not asked for twice")
	# A new answer to the list keeps it open, with its pieces, once each.
	list(HELMS)
	check(not shop.stock_item(470).collapsed and shop.stock_item(470).get_child_count() == 3 and shop.stock_item(513).collapsed,
		"a refresh keeps the open row open and its pieces once each")
	check(requests(before).is_empty(), "and the redraw itself asks nobody")
	# Another keeper's shop: nothing of this one is left.
	feature.open_shop("Bob")
	check(trade.pieces.is_empty() and shop.expanded.is_empty() and drawn().is_empty() and shop.title.text == "Bob",
		"another keeper starts with nothing of the last one's")
	finish()
	feature.close_all()

## FEAT.435: at narrow widths each price stands whole in one right-aligned column, the coin columns folded away; wide
## again, the coins come back.
func check_narrow_price() -> void:
	open_with(HELMS)
	shop.fit_room(Vector2(ShopWindowScript.WIDE - 100.0, 800.0))
	var row: TreeItem = shop.stock_item(470)
	check(shop.narrowed and shop.stock.get_column_title(4) == "Price" and row.get_text(4) == "≤ 4g 17s" and row.get_text(5) == ""
		and shop.stock.get_column_title(5) == "", "narrow: the whole price in one column: %s" % row.get_text(4))
	shop.fit_room(Vector2(ShopWindowScript.WIDE + 100.0, 800.0))
	row = shop.stock_item(470)
	check(not shop.narrowed and row.get_text(4) == "≤" and row.get_text(5) == "4" and shop.stock.get_column_title(7) == "Price"
		and shop.stock.get_column_title(5) == "", "wide: the ceiling's mark and the coins again, under one head")
	check(shop.custom_minimum_size.y == roundf(800.0 * float(WindowPlace.CLASSES[&"workspace"]["tall"])),
		"one height for the window whatever the tab (SH4): %s" % shop.custom_minimum_size.y)
	feature.close_all()

# -- Yours ----------------------------------------------------------------------------------------

func check_yours() -> void:
	# Nothing known of the inventory yet.
	app.body_room = "market"
	open_with(HELMS)
	shop.show_tab("yours")
	check(shop.yours_pane.visible and not shop.sale_pane.visible and not shop.narrow.is_visible_in_tree() and not shop.buy_button.is_visible_in_tree()
		and not shop.count.is_visible_in_tree(), "Yours takes the place of For sale: the filters, Show, Buy and the count are For sale's alone (FIX.456)")
	check(shop.yours_controls.is_empty() and (shop.yours_rows.get_child(0) as Label).text == "Asking what you carry…",
		"before a listing, Yours says so")
	check(shop.sell_ticked.disabled, "and Sell is off")
	var cut: Dictionary = {"owner": "you", "peek": false, "complete": false,
		"items": [{"name": "a great helm", "count": 1, "condition": null, "flags": []}]}
	var asked: int = link.sent.size()
	feed("MMapper.Char.Inventory", cut)
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	check(link.sent.slice(asked) == ["inventory"] and (shop.yours_rows.get_child(0) as Label).text == "Asking what you carry…",
		"a list cut at the pager is asked for once more: %s" % [link.sent.slice(asked)])
	feed("MMapper.Char.Inventory", cut)
	items.process_frame_work(CharItemsScript.LISTING_WAIT_S)
	check(link.sent.size() == asked + 1 and shop.yours_controls.is_empty()
		and (shop.yours_rows.get_child(0) as Label).text.begins_with("Only part of what you carry was listed."),
		"cut again, Yours says so and asks no more: %s" % (shop.yours_rows.get_child(0) as Label).text)
	# What is carried: namesakes numbered, a stack, an unknown thing.
	carry(["a great helm", {"name": "a lembas wafer", "count": 2, "condition": null, "flags": []}, "a pot helm",
		"a long sword", "a zxqv of thrumbling"])
	check(shop.yours_controls.keys() == ["helm", "wafer", "2.helm", "sword", "zxqv"],
		"a row per carried item, named as MUME counts them: %s" % str(shop.yours_controls.keys()))
	var labels: Array = []
	for line: Node in shop.yours_rows.get_children():
		labels.append(((line as ListRow).cells()[2] as Label).text)
	check(labels == ["a great helm", "a lembas wafer ×2", "a pot helm", "a long sword", "a zxqv of thrumbling"], "a stack shows its count: %s" % str(labels))
	# What is worn is not offered.
	feed("MMapper.Char.Equipment", {"owner": "you", "items": [{"slot": "head", "label": "worn on head", "name": "a steel helm", "count": 1}]})
	check(shop.yours_controls.size() == 5, "what is worn is not offered")
	# SH6: no button on a row; Offer and Sell stand in the foot and act on the picked (or ticked) rows.
	check(shop.yours_rows.get_child(0) is ListRow and shop.yours_rows.get_child(0).find_children("*", "Button", true, false).all(
		func(b: Node) -> bool: return b is CheckBox), "the rows are ListRows with a tick and no button of their own")
	check(shop.offer_button.get_parent() == shop.foot and shop.sell_ticked.get_parent() == shop.foot and shop.offer_button.disabled,
		"Offer and Sell in the foot, Offer waiting for a picked row")
	# One item: sold at once, by its selector.
	var before: int = mark()
	sell_row("2.helm")
	check(requests(before) == [{"action": "shop.sell", "items": ["2.helm"]}] and not shop.confirm.visible,
		"one item is sold without asking, by its selector: %s" % str(requests(before)))
	finish()
	# A stack asks first; Keep sells nothing.
	before = mark()
	sell_row("wafer")
	check(requests(before).is_empty() and shop.confirm.visible and shop.confirm_text.text == "Sell 2 items?", "a stack asks first: %s" % shop.confirm_text.text)
	shop.confirm_no.pressed.emit()
	check(not shop.confirm.visible and shop._pending_sale.is_empty(), "Keep puts it away")
	shop.confirm_yes.pressed.emit()
	check(requests(before).is_empty(), "and a Sell after Keep sells nothing")
	sell_row("wafer")
	shop.confirm_yes.pressed.emit()
	check(requests(before) == [{"action": "shop.sell", "items": ["wafer", "wafer"]}], "confirmed, a stack is its selector once per piece: %s" % str(requests(before)))
	finish()
	# Ticked rows: one sale, the last carried first, so that each sale leaves the others' places alone.
	shop.pick_yours("")
	check(shop.sell_ticked.disabled, "Sell waits for a tick or a pick")
	for target: String in ["helm", "wafer", "2.helm"]:
		(shop.yours_controls[target]["tick"] as CheckBox).button_pressed = true
	check(not shop.sell_ticked.disabled, "and is on with one")
	before = mark()
	shop.sell_ticked.pressed.emit()
	check(requests(before).is_empty() and shop.confirm_text.text == "Sell 4 items?", "several ask first, counted in pieces: %s" % shop.confirm_text.text)
	shop.confirm_yes.pressed.emit()
	check(requests(before) == [{"action": "shop.sell", "items": ["2.helm", "wafer", "wafer", "helm"]}],
		"ticked rows are one sale, from the last carried to the first: %s" % str(requests(before)))
	finish()
	before = mark()
	(shop.yours_controls["helm"]["tick"] as CheckBox).button_pressed = false
	(shop.yours_controls["wafer"]["tick"] as CheckBox).button_pressed = false
	shop.sell_ticked.pressed.emit()
	check(requests(before) == [{"action": "shop.sell", "items": ["2.helm"]}], "one ticked row is sold without asking: %s" % str(requests(before)))
	finish()
	check(shop.sell([]) == "", "nothing ticked, nothing sold")
	# A sale waiting for its confirmation does not outlive the listing it was made from.
	before = mark()
	sell_row("wafer")
	check(shop.confirm.visible, "a stack waits for its confirmation")
	carry(["a lembas wafer", "a great helm"])
	check(not shop.confirm.visible and shop._pending_sale.is_empty(), "a new listing puts the question away: its selectors were the old listing's")
	shop.confirm_yes.pressed.emit()
	check(requests(before).is_empty(), "and nothing is sold by the old selectors: %s" % str(requests(before)))
	check(shop.yours_controls.keys() == ["wafer", "helm"], "the rows are the new listing's: %s" % str(shop.yours_controls.keys()))
	# Offer (FEAT.32): MMapper's shop.value on the item. Its reply is the Shop.Deal MMapper matched to the request: the
	# keeper's words whole in the status line, the money it read as coins beside that row and no other (FIX.351, FIX.363).
	carry(["a great helm", {"name": "a lembas wafer", "count": 2, "condition": null, "flags": []}, "a pot helm", "a long sword"])
	var before_offer: int = mark()
	shop.pick_yours("2.helm")
	check(not shop.offer_button.disabled and shop.offer_button.text == "Offer", "a picked row can be offered")
	shop.offer_button.pressed.emit()
	check(requests(before_offer) == [{"action": "shop.value", "item": "2.helm"}], "Offer asks for shop.value: %s" % str(requests(before_offer)))
	check(not (shop.yours_controls["2.helm"]["value"] as MoneyView).visible, "the row stays empty until the keeper answers")
	var offer_id: String = trade.current
	feed("MMapper.Shop.Deal", {"kind": "value", "keeper": "An armourer", "amount_copper": 136, "item": "2.helm", "request": offer_id,
		"said": "Well ... I wouldn't give more than one silver and thirty-six copper for that.",
		"mend_copper": 2, "mend_said": "Mending will cost you two copper"})
	finish()
	var coins: MoneyView = shop.yours_controls["2.helm"]["value"]
	check(coins.visible and coins.copper == 136 and not (shop.yours_controls["helm"]["value"] as MoneyView).visible,
		"the money is drawn beside the row asked about, and only there")
	check(shop.words.text == "An armourer: 'Well ... I wouldn't give more than one silver and thirty-six copper for that.'",
		"the keeper's words, whole, the price and not the mending quote: %s" % shop.words.text)
	check(shop.words.get_theme_font_size("font_size") == HudStyle.BODY_SIZE, "at the reading size (FIX.456)")
	# FEAT.435: Sell names the ticked count and what the keeper offered for them, where the Offers said.
	(shop.yours_controls["2.helm"]["tick"] as CheckBox).button_pressed = true
	(shop.yours_controls["wafer"]["tick"] as CheckBox).button_pressed = true
	check(shop.sell_ticked.text == "Sell 3" and shop.sell_quote.visible and shop.sell_quote.text == "offered %s for 1 of 3" % TradeState.money(136),
		"Sell counts the ticked pieces and names the part quoted: %s, %s" % [shop.sell_ticked.text, shop.sell_quote.text])
	(shop.yours_controls["wafer"]["tick"] as CheckBox).button_pressed = false
	check(shop.sell_ticked.text == "Sell pot helm · %s" % TradeState.money(136) and not shop.sell_quote.visible,
		"all quoted: Sell named for its outcome, the sum on it (guide 5.5): %s" % shop.sell_ticked.text)
	(shop.yours_controls["2.helm"]["tick"] as CheckBox).button_pressed = false
	shop.pick_yours("")
	check(shop.sell_ticked.text == "Sell" and not shop.sell_quote.visible, "nothing ticked or picked: no count, no quote")
	feed("MMapper.Shop.Deal", {"kind": "value", "keeper": "A weaponsmith", "item": "sword", "said": "I don't buy that kind of thing."})
	check(not (shop.yours_controls["sword"]["value"] as MoneyView).visible and shop.words.text == "A weaponsmith: 'I don't buy that kind of thing.'",
		"no money read: nothing in the row, never a cut sentence; the words in the status line")
	feed("MMapper.Shop.Deal", {"kind": "value", "amount_copper": 50, "said": "Fifty copper."})
	check(not (shop.yours_controls["helm"]["value"] as MoneyView).visible and (shop.yours_controls["2.helm"]["value"] as MoneyView).copper == 136,
		"a value naming no item is no row's: replies are matched to their request, never to the newest Offer")
	# MMapper's own selector is used where it gives one; a null one (a snapshot listing) is not.
	carry([{"name": "a great helm", "count": 1, "selector": "9.helm"}, {"name": "a pot helm", "count": 1, "selector": null, "handle": "s:1", "index": 1}])
	check(shop.yours_controls.keys() == ["9.helm", "2.helm"], "MMapper's selector, else MUME's count; never a null: %s" % str(shop.yours_controls.keys()))
	before = mark()
	sell_row(shop.yours_controls.keys()[1])
	check(requests(before) == [{"action": "shop.sell", "items": ["2.helm"]}], "and that is what is sold: %s" % str(requests(before)))
	finish()
	one_selection()
	# What a trade buys: the classifier's categories, and anything it cannot name.
	var sorter := ItemClassifier.new()
	check(sorter.classify("a long sword").category == "weapon" and sorter.classify("a great helm").category == "armour"
		and sorter.classify("a loaf of bread").category == "food" and not sorter.classify("a zxqv of thrumbling").matched,
		"(the classifier knows a sword, a helm and a loaf, and not a zxqv)")
	carry(["a long sword", "a great helm", "a loaf of bread", "a zxqv of thrumbling"])
	app.body_room = "smithy"
	feature.open_shop("Angdil")
	finish()
	check(shop.trade == "weapon" and shop.mends, "a weapon shop's flags make it a weapon trade that mends")
	shop.show_tab("yours")
	check(offered() == ["sword", "zxqv"], "a weaponsmith is offered weapons and what cannot be named: %s" % str(offered()))
	app.body_room = "bakery"
	feature.open_shop("Angdil")
	finish()
	shop.show_tab("yours")
	check(shop.trade == "food" and not shop.mends and offered() == ["bread", "zxqv"], "a baker food: %s" % str(offered()))
	carry(["a long sword"])
	check(offered().is_empty() and (shop.yours_rows.get_child(shop.yours_rows.get_child_count() - 1) as Label).text
		== "Nothing carried that this shop would buy", "and with only a sword carried, a baker is offered nothing")
	app.body_room = "market"
	feature.open_shop("Angdil")
	finish()
	shop.show_tab("yours")
	check(shop.trade == "" and offered() == ["sword"], "a shop of no known trade is offered everything")
	carry([])
	check(shop.yours_controls.is_empty(), "an empty inventory offers nothing")
	feature.close_all()

func row_of(target: String) -> ListRow:
	return shop.yours_controls[target]["row"]

func tick_of(target: String) -> CheckBox:
	return shop.yours_controls[target]["tick"]

func one_selection() -> void:
	carry(["a long sword", "a silver ring", {"name": "a lembas wafer", "count": 2}, "a reinforced leather helm with a very long name"])
	tick_of("sword").button_pressed = true
	row_of("ring").click()
	var straight: int = mark()
	shop.sell_ticked.pressed.emit()
	check(requests(straight) == [{"action": "shop.sell", "items": ["ring"]}], "one ticked, another clicked: Sell sells the clicked one: %s" % str(requests(straight)))
	finish()
	row_of("sword").click()
	check(row_of("sword").is_picked and shop.sell_ticked.text == "Sell long sword", "a click lights its row and names the item: %s" % shop.sell_ticked.text)
	row_of("ring").click()
	check(shop.selected() == ["ring"] and tick_of("ring").button_pressed and not tick_of("sword").button_pressed and not row_of("sword").is_picked,
		"a click on another row makes it the only selection: %s" % [shop.selected()])
	var before: int = mark()
	shop.offer_button.pressed.emit()
	check(requests(before) == [{"action": "shop.value", "item": "ring"}], "Offer asks about it: %s" % str(requests(before)))
	feed("MMapper.Shop.Deal", {"kind": "value", "amount_copper": 136, "item": "ring", "request": trade.current, "said": "One silver and thirty-six copper."})
	finish()
	check(shop.selected() == ["ring"] and shop.sell_ticked.text == "Sell silver ring · %s" % TradeState.money(136),
		"the keeper's answer leaves the selection and puts the price on Sell: %s" % shop.sell_ticked.text)
	before = mark()
	shop.sell_ticked.pressed.emit()
	check(requests(before) == [{"action": "shop.sell", "items": ["ring"]}] and not shop.confirm.visible, "and Sell sells it, not the one ticked before: %s" % str(requests(before)))
	finish()
	tick_of("wafer").button_pressed = true
	check(row_of("wafer").is_picked and shop.selected() == ["ring", "wafer"] and shop.sell_ticked.text == "Sell 3" and shop.offer_button.disabled,
		"a tick adds one; Offer asks about one item and waits: %s" % shop.sell_ticked.text)
	before = mark()
	shop.sell_ticked.pressed.emit()
	check(shop.confirm.visible and requests(before).is_empty(), "several ask first")
	row_of("sword").click()
	check(not shop.confirm.visible and shop.sell_ticked.is_visible_in_tree(), "another selection puts the question away")
	shop.confirm_yes.pressed.emit()
	check(requests(before).is_empty(), "and its Sell sells nothing")
	row_of("wafer").click()
	check(shop.sell_ticked.text == "Sell lembas wafer ×2", "a stack says its count: %s" % shop.sell_ticked.text)
	row_of("helm").click()
	check(shop.sell_ticked.text.ends_with("…") and shop.sell_ticked.text.length() <= 5 + ShopWindowScript.SELL_LETTERS, "a long name is cut: %s" % shop.sell_ticked.text)
	carry(["a silver ring", "a pot helm"])
	check(shop.selected().is_empty() and shop.sell_ticked.disabled and shop.offer_button.disabled and not row_of("helm").is_picked,
		"a new listing starts with nothing selected, also where the same word now means another thing")
	row_of("ring").click()
	feature.open_shop("Angdil")
	finish()
	shop.show_tab("yours")
	check(shop.selected().is_empty() and shop.sell_ticked.text == "Sell", "so does another visit to a shop")
	row_of("ring").click()
	shop.show_tab("sale")
	shop.show_tab("yours")
	check(shop.selected().is_empty(), "and a look at another tab")
	after_a_deal()

func after_a_deal() -> void:
	carry(["a great helm", "a pot helm", "a steel helm"])
	row_of("helm").click()
	shop.sell_ticked.pressed.emit()
	var sink := CommandSink.over(link)
	var busy: Array[String] = ["trade running"]
	sink.auto_wait = func() -> String: return busy[0]
	var before_sink: CommandSink = items.sink
	items.sink = sink
	var sent: int = link.sent.size()
	feed("MMapper.Shop.Deal", {"kind": "sell", "keeper": "Angdil", "amount_copper": 136, "items": ["a great helm"], "said": "Here you are."})
	finish()
	var before: int = mark()
	check(shop.yours_controls.is_empty() and shop.sell_ticked.disabled and held_note() == CharItemsScript.READING and shop.yours_rows.get_child_count() == 3,
		"sold: the two helms left share their word, so both are shown but held until the next listing: %s" % [shop.yours_controls.keys()])
	shop.sell_ticked.pressed.emit()
	check(requests(before).is_empty() and shop.sell_receipt.text.begins_with("Sold"), "a second press sells nothing, and the sale is still told: %s" % shop.sell_receipt.text)
	check(link.sent.size() == sent, "the listing waits while the trade runs")
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	busy[0] = ""
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	check(link.sent.slice(sent) == ["inventory"], "and is asked for once it may be: %s" % [link.sent.slice(sent)])
	items.sink = before_sink
	carry(["a pot helm", {"name": "a lembas wafer", "count": 2}])
	check(offered() == ["helm", "wafer"] and shop.selected().is_empty(), "the new listing is offered, nothing selected: %s" % [offered()])
	row_of("wafer").click()
	shop.sell_ticked.pressed.emit()
	check(shop.confirm.visible, "a question waits")
	feed("MMapper.Shop.Deal", {"kind": "sell", "keeper": "Angdil", "amount_copper": 5})
	before = mark()
	shop.confirm_yes.pressed.emit()
	check(not shop.confirm.visible and requests(before).is_empty(), "a sale made elsewhere puts it away")
	carry(["a pot helm", "a steel helm"])
	row_of("helm").click()
	shop.sell_ticked.pressed.emit()
	finish("stopped", {"step": 1, "steps": 1, "reason": "no clear answer", "unanswered": true})
	check(shop.yours_controls.is_empty(), "a sale that may have gone through leaves no old row to press")
	carry(["a pot helm"])
	words_of_their_own()
	a_command_under_way()
	a_quiet_listing()

func held_note() -> String:
	var note: Label = shop.yours_rows.get_node_or_null("HeldNote") as Label
	return note.text if note != null else ""

func words_of_their_own() -> void:
	carry(["a great helm", "a long sword", "a pot helm"])
	shop.pick_yours("helm")
	shop.offer_button.pressed.emit()
	feed("MMapper.Shop.Deal", {"kind": "value", "amount_copper": 136, "item": "helm", "request": trade.current, "said": "136."})
	finish()
	feed("MMapper.Char.Item", {"action": "wear", "item": "a great helm", "text": "You wear a great helm on your head."})
	check(offered() == ["sword", "helm"] and held_note() == "", "one helm worn: the helm left has its word for itself again: %s" % [offered()])
	check(not (shop.yours_controls["helm"]["value"] as MoneyView).visible, "and does not show what was offered for the one worn")
	feed("MMapper.Char.Item", {"action": "remove", "item": "a great helm", "text": "You stop using a great helm."})
	check(offered() == ["sword"] and held_note() == CharItemsScript.READING, "taken off again: two helms are held, the sword is not: %s" % [offered()])
	var before: int = mark()
	sell_row("sword")
	check(requests(before) == [{"action": "shop.sell", "items": ["sword"]}], "and the sword is sold: %s" % str(requests(before)))
	finish()
	carry(["a great helm", "a long sword", "a pot helm"])
	check(offered() == ["helm", "sword", "2.helm"] and held_note() == "", "a whole listing names them all: %s" % [offered()])
	feed("MMapper.Shop.Deal", {"kind": "buy", "keeper": "Angdil", "amount_copper": 9700, "items": ["a blood-encrusted helm"], "said": "Thanks."})
	check(offered() == ["sword"], "one more helm bought: no helm is offered: %s" % [offered()])
	feed("MMapper.Shop.Deal", {"kind": "sell", "keeper": "Angdil", "amount_copper": 5})
	check(offered().is_empty() and shop.yours_rows.get_child_count() == 5, "something sold that nobody named: nothing is offered: %s" % [offered()])
	carry(["a pot helm"])

func a_command_under_way() -> void:
	carry(["a long sword", "a silver ring"])
	row_of("sword").click()
	var before: int = mark()
	feed("MMapper.Char.Command", {"id": "typed", "command": "get broad corpse", "action": "get", "status": "pending"})
	shop.sell_ticked.pressed.emit()
	check(requests(before).is_empty() and offered().is_empty() and held_note() == CharItemsScript.READING,
		"a typed get is under way and may bring another sword: Sell sells nothing: %s" % str(requests(before)))
	feed("MMapper.Char.Command", {"id": "typed", "command": "get broad corpse", "action": "get", "status": "refused"})
	check(offered() == ["sword", "ring"] and held_note() == "", "refused, the rows can be sold again: %s" % [offered()])
	sell_row("sword")
	check(requests(before) == [{"action": "shop.sell", "items": ["sword"]}], "and the sword is: %s" % str(requests(before)))
	finish()
	carry(["a pot helm"])

func a_quiet_listing() -> void:
	var reader := QuietRead.new()
	settle_reads_at_once(reader)
	reader.playing = true
	reader.quiet = 1
	var asked: Array[Dictionary] = []
	reader.send_package = func(_package: String, payload: Dictionary) -> bool:
		asked.append(payload)
		return true
	items.quiet = reader
	var sent: int = link.sent.size()
	feed("MMapper.Shop.Deal", {"kind": "sell", "keeper": "Angdil", "amount_copper": 5})
	check(asked.size() == 1 and asked[0]["text"] == "inventory" and link.sent.size() == sent,
		"the listing is asked for as a quiet read, whose pages MMapper turns: %s, %s" % [asked, link.sent.slice(sent)])
	reader.receive("MMapper.Input.Reply", {"id": asked[0]["id"], "text": "inventory", "status": "refused", "reason": QuietRead.NOT_IDLE})
	items.process_frame_work(CharItemsScript.REFUSED_WAIT_S)
	check(asked.size() == 2, "refused while MUME is not idle, it is asked for again: %d" % asked.size())
	feed("MMapper.Char.Inventory", {"owner": "you", "peek": false, "complete": false, "items": [{"name": "a pot helm", "count": 1}]})
	reader.receive("MMapper.Input.Reply", {"id": asked[1]["id"], "text": "inventory", "status": "failed", "reason": "no reply"})
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	check(asked.size() == 3 and shop.yours_controls.is_empty(), "a list cut on the way does not end the asking: %d" % asked.size())
	carry(["a pot helm"])
	items.forget()
	items.want_carried()
	reader.receive("MMapper.Input.Reply", {"id": asked[2]["id"], "text": "inventory", "status": "refused", "reason": QuietRead.NOT_IDLE})
	items.process_frame_work(CharItemsScript.REFUSED_WAIT_S)
	check(asked.size() == 4, "nor does a first listing that was refused: %d" % asked.size())
	items.quiet = null
	reader.free()
	carry(["a pot helm"])

# -- The keeper's replies ---------------------------------------------------------------------------

func check_replies() -> void:
	purse(1, 0, 0)
	carry(["a great helm"])
	app.body_room = "market"
	open_with(HELMS)
	check(shop.words.visible and shop.words.text == "" and shop.words.custom_minimum_size.y > 0.0,
		"a new shop starts without the last keeper's words, their two lines kept so that the window does not grow (FIX.456)")
	# Bought.
	shop.choose(636)
	shop.buy_button.pressed.emit()
	feed("MMapper.Shop.Deal", {"kind": "buy", "keeper": "Angdil", "amount_copper": 441, "items": ["a reinforced leather helm"],
		"said": "May it serve you well! I'll take 4 silver 41 copper"})
	finish()
	check(shop.words.visible and shop.words.text == "Angdil: 'May it serve you well! I'll take 4 silver 41 copper'"
		and colour_of(shop.words) == HudStyle.ink(null, &"text"), "bought: the keeper's words, plain: %s" % shop.words.text)
	check(shop.buy_receipt.text == "Bought: a reinforced leather helm" and trade.last_deal["kind"] == "buy" and trade.last_deal["items"] == ["a reinforced leather helm"],
		"and the deal is kept")
	check(app.char_sheet.doubtful("gold"), "a purchase puts the purse in doubt")
	purse(1, 0, 0)
	check(not shop.buy_button.disabled and shop.chosen == {"number": 636, "piece": -1}, "the row stays chosen for another")
	# Cannot afford it: the keeper refuses, MMapper stops the operation with the reason.
	shop.choose(513)
	shop.buy_button.pressed.emit()
	feed("MMapper.Shop.Deal", {"kind": "refused", "keeper": "Angdil", "said": "You can't afford it."})
	finish("refused", {"reason": "You can't afford it."})
	check(shop.words.text == "Angdil: 'You can't afford it.'" and colour_of(shop.words) == HudStyle.ink(null, &"warning"), "cannot afford: the words in the warning colour")
	check(shop.buy_receipt.text == "Buy: refused — You can't afford it." and shop.buy_receipt.state == ActionReceipt.REFUSED,
		"and the status line gives the reason: %s" % shop.buy_receipt.text)
	check(not trade.busy() and not shop.cancel_button.visible and not shop.buy_button.disabled, "nothing is left on its way")
	check(not app.char_sheet.doubtful("gold"), "a refusal pays nothing: the purse is not in doubt")
	# The keeper does not have it (the stock ran out between the list and the click).
	shop.buy_button.pressed.emit()
	feed("MMapper.Shop.Deal", {"kind": "miss", "said": "I don't have that many."})
	finish("refused", {"step": 1, "steps": 1, "reason": "no such thing", "unanswered": false})
	check(shop.words.text == "Angdil: 'I don't have that many.'" and colour_of(shop.words) == HudStyle.ink(null, &"warning"),
		"does not have it: a reply that names no keeper is the window's: %s" % shop.words.text)
	check(shop.buy_receipt.text == "Buy: refused — no such thing", "the status line: %s" % shop.buy_receipt.text)
	# Selling something the keeper does not want.
	carry(["a great helm"])
	shop.show_tab("yours")
	sell_row("helm")
	feed("MMapper.Shop.Deal", {"kind": "refused", "keeper": "Angdil", "said": "I don't buy such things."})
	finish("refused", {"reason": "the keeper refused"})
	check(shop.words.text == "Angdil: 'I don't buy such things.'" and shop.sell_receipt.text == "Sell: refused — the keeper refused", "a sale refused: %s" % shop.sell_receipt.text)
	# A reply with nothing said leaves the last words.
	feed("MMapper.Shop.Deal", {"kind": "sell", "keeper": "Angdil", "amount_copper": 10})
	check(shop.words.text == "Angdil: 'I don't buy such things.'", "a reply without words leaves the last ones")
	check(app.char_sheet.doubtful("gold"), "a sale puts the purse in doubt")
	# The statuses of a request in between.
	shop.show_tab("sale")
	shop.buy_button.pressed.emit()
	finish("running", {"step": 2, "steps": 3})
	check(shop.buy_receipt.text == "Buy: running (step 2 of 3)…" and shop.cancel_button.visible, "a running request says its step: %s" % shop.buy_receipt.text)
	finish("running", {"step": 1, "steps": 1})
	check(shop.buy_receipt.text == "Buy: running…", "a single step says none: %s" % shop.buy_receipt.text)
	finish("failed", {"reason": "timeout", "unanswered": false})
	check(shop.buy_receipt.text == "Buy: failed — not sent to MUME" and shop.buy_receipt.state == ActionReceipt.DROPPED and not shop.cancel_button.visible,
		"and a failure its reason: %s" % shop.buy_receipt.text)
	shop.buy_button.pressed.emit()
	finish("stopped", {"step": 1, "steps": 1, "reason": "no clear answer", "unanswered": true})
	check(shop.buy_button.text == "Buy again" and (shop.buy_button.get_node(^"PendingLine") as ColorRect).visible,
		"an unclear purchase keeps the foot line: %s" % shop.buy_button.text)
	var unclear: String = TradeState.unclear_words({"action": "shop.buy"})
	var piece: Dictionary = shop.chosen.duplicate()
	feature.close(shop)
	feature.open_shop("Angdil")
	check(shop.buy_receipt.text == shop.BUY_AGAIN_WORDS, "reopening the shop says again that the purchase is unclear: %s" % shop.buy_receipt.text)
	list(HELMS)
	finish()
	shop.choose(int(piece["number"]), int(piece["piece"]))
	check(shop.buy_button.text == "Buy again", "closing the window is not leaving the shop: %s" % shop.buy_button.text)
	trade.operations.clear()
	shop.buy_button.pressed.emit()
	finish("running", {"step": 1, "steps": 1, "unanswered": false})
	feature.close(shop)
	feature.open_shop("Angdil")
	check(shop.pending() and shop.buy_receipt.text.is_empty(), "a purchase that runs on after the window closed keeps Buy locked")
	finish("cancelled", {"step": 1, "steps": 1, "reason": "cancelled", "unanswered": true})
	check(shop.buy_receipt.text in [unclear, shop.BUY_AGAIN_WORDS], "its end shows in the shop opened again: %s" % shop.buy_receipt.text)
	var here: String = trade.room
	trade.entered("another room")
	open_with(HELMS)
	shop.choose(int(piece["number"]), int(piece["piece"]))
	check(not trade.buy_unclear({}) and shop.buy_button.text == "Buy 1", "leaving the room forgets it: %s" % shop.buy_button.text)
	trade.entered(here)
	# Another window's request is not this window's to report.
	shop.say("untouched")
	feature.open_trophies()
	finish("done")
	check(shop.status.text == "untouched", "another window's request leaves this status line alone")
	feature.close(feature.trophies)
	# Closed.
	feed("MMapper.Shop.Deal", {"kind": "closed", "keeper": "A grocer", "said": "Sorry, we are closed. We will open in a couple of hours."})
	check(trade.closed and shop.buy_button.disabled and not shop.show_button.disabled, "closed: Buy off, Show still on")
	check(shop.words.text == "A grocer: 'Sorry, we are closed. We will open in a couple of hours.'" and colour_of(shop.words) == HudStyle.ink(null, &"warning"),
		"the closed line as the keeper said it: %s" % shop.words.text)
	check(shop.status.text == "The shop is closed: buying and selling wait until it opens.", "and the status line: %s" % shop.status.text)
	check(items.carried_asked() and items.carried_doubted, "the listing asked for before the unclear purchase has not come yet")
	var kept: Array = items.inventory.duplicate(true)
	carry(["a silver ring"])
	check(items.inventory == kept and items.carried_doubted, "its answer is older than that purchase and is passed over: %s" % [items.inventory])
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	check(items.carried_asked(), "and the list is asked for again")
	carry(["a great helm"])
	check(items.inventory.size() == 1 and not items.carried_doubted, "the answer to that one counts")
	shop.show_tab("yours")
	shop.pick_yours("helm")
	check(shop.sell_ticked.disabled and shop.offer_button.disabled, "Sell and Offer off: an Offer asks the keeper, who is closed")
	(shop.yours_controls["helm"]["tick"] as CheckBox).button_pressed = true
	check(shop.sell_ticked.disabled, "Sell off even with a tick")
	check(not (shop._chip_buttons[0] as Button).disabled and shop.narrow.editable, "listing stays")
	feed("MMapper.Shop.Deal", {"kind": "closed", "keeper": "A grocer"})
	check(shop.words.text == "A grocer: 'Closed.'", "a closed line without words is said plainly: %s" % shop.words.text)
	# An action MMapper does not run yet: its button stays off, the others on.
	trade.closed = false
	shop.update_buttons()
	sell_row("helm")
	finish("refused", {"reason": "unsupported"})
	check(shop.sell_ticked.disabled and not shop.offer_button.disabled,
		"an action MMapper refuses as unsupported is off, the others stay")
	check(shop.sell_receipt.text == "Sell: not yet — MMapper does not do it yet.", "and says so: %s" % shop.sell_receipt.text)
	trade.unsupported.clear()
	# MMapper stops trading: the buttons go; a hidden window hears no deal.
	feed("MMapper.Session.State", {"role": "driving", "trade": 0})
	shop.show_tab("sale")
	check(shop.buy_button.visible and shop.buy_button.disabled and shop.buy_button.tooltip_text == shop.NO_TRADE
		and (shop._chip_buttons[0] as Button).disabled,
		"when MMapper does not trade the asking controls keep their place, off, the reason their tooltip")
	var before: int = mark()
	shop.choose(636)
	check(shop.buy_chosen() == "" and requests(before).is_empty() and shop.buy_receipt.text.contains("does not trade"), "and a Buy asks nothing, the reason beside Buy: %s" % shop.buy_receipt.text)
	feed("MMapper.Session.State", {"role": "driving", "trade": 1})
	shop.show_tab("sale")
	check(shop.buy_button.visible and not (shop._chip_buttons[0] as Button).disabled and shop.buy_button.tooltip_text.is_empty(), "and back")
	feature.close_all()
	feed("MMapper.Shop.Deal", {"kind": "refused", "keeper": "Angdil", "said": "Said to a closed window."})
	check(not shop.words.text.contains("closed window"), "a window not open takes no deal's words")

# -- Leaving ----------------------------------------------------------------------------------------

func check_leaving() -> void:
	app.body_room = "market"
	app.last_remote_position = {"serverId": 100}
	feed("MMapper.Map.Position", {"serverId": 100})
	open_with(HELMS)
	# The keeper leaves with a request MMapper has not answered: it is given up at once.
	shop.choose(636)
	shop.buy_button.pressed.emit()
	var id: String = trade.current
	var leaving_from: int = mark()
	app.room_chars.occupant_removed.emit(7, {"name": "Angdil"})
	check(not shop.visible and not feature.any_open(), "the keeper leaving closes the shop")
	var cancels: Array = link.frames.slice(leaving_from).filter(func(frame: Array) -> bool: return frame[0] == TradeState.CANCEL)
	check(cancels == [[TradeState.CANCEL, {"id": id}]] and requests(leaving_from).is_empty(),
		"what was on its way is cancelled, once: %s" % str(link.frames.slice(leaving_from)))
	check(trade.operation(id)["status"] == "cancelled" and not trade.busy(), "and, never answered, given up at once")
	# A late answer changes nothing drawn, and breaks nothing.
	var drawn_before: Array = drawn()
	list([HELMS[2]])
	feed("MMapper.Trade.Operation", {"id": id, "action": "shop.buy", "status": "done"})
	check(drawn() == drawn_before and not shop.visible, "a list for a closed window is kept, not drawn")
	# Someone else leaving does not close it; an article and stars around the name are seen through.
	feature.open_shop("Angdil")
	check(drawn() == [["636", "reinforced leather helm", "1", "worn", "≤ 4s 41c"]], "opened again in the same room, the last answer shows at once: %s" % str(drawn()))
	finish()
	app.room_chars.occupant_removed.emit(8, {"name": "a hungry wolf"})
	check(shop.visible, "someone else leaving leaves the shop open")
	app.room_chars.occupant_removed.emit(8, {"name": ""})
	check(shop.visible, "nor does a nameless one")
	feature.close_all()
	feature.open_shop("grocer")
	finish()
	app.room_chars.occupant_removed.emit(9, {"name": "A grocer"})
	check(not shop.visible, "`A grocer` leaving closes the grocer's shop")
	# A running request is asked to stop and is over when MMapper says so.
	feature.open_shop("Angdil")
	finish("running", {"step": 1, "steps": 2})
	id = trade.current
	shop.close_button.pressed.emit()
	check(not shop.visible and link.frames[-1] == [TradeState.CANCEL, {"id": id}], "Close with a request running asks MMapper to stop it")
	check(trade.busy() and bool(trade.operation(id).get("cancelling", false)), "which is over only when MMapper says so")
	var before: int = mark()
	feature.open_shop("Angdil")
	check(requests(before).is_empty() and "waiting for a quiet moment" in shop.status.text, "until then a new open asks nothing and says it waits: %s" % shop.status.text)
	feed("MMapper.Trade.Operation", {"id": id, "action": "shop.list", "status": "cancelled"})
	check(not trade.busy() and requests(before).is_empty(), "then the old one is over and nothing is asked before the frame's look")
	trade.process_frame_work(0.0)
	var asked: Array[Dictionary] = requests(before)
	check(asked.size() == 1 and asked[0]["action"] == "shop.list" and trade.busy(), "the open's list is asked once the session is free: %s" % str(asked))
	finish()
	# Leaving the room closes it and a new room's shop starts empty.
	shop.choose(636)
	app.last_remote_position = {"serverId": 101}
	feed("MMapper.Map.Position", {"serverId": 101})
	check(not shop.visible, "leaving the room closes the shop")
	feature.open_shop("Angdil")
	check(drawn().is_empty() and shop.chosen.is_empty() and trade.lists.is_empty() and shop.empty_line.text == "Asking the keeper…",
		"the same name in another room is another shop")
	finish()
	# The link going away: everything closes and is forgotten.
	list(HELMS)
	feature.forget()
	check(not shop.visible and trade.lists.is_empty() and not trade.supported, "the link going away closes and forgets")
	feed("MMapper.Session.State", {"role": "driving", "trade": 1})

# -- A long list, and many opens --------------------------------------------------------------------

func check_long_and_repeated() -> void:
	var rows: Array = []
	for i: int in range(600):
		rows.append({"number": 1000 + i, "count": 1 + i % 3, "name": "thing %d" % i, "singular": "thing %d" % i,
			"condition": "new", "age": "", "price_copper": i * 10, "group": i / 200})
	var carried: Array = []
	for i: int in range(12):
		carried.append("a thing number%d" % i)
	carry(carried)
	purse(1, 0, 0)
	app.body_room = "smithy"
	open_with(rows)
	check(drawn().size() == 602 and trade.rows_of("").size() == 600, "six hundred rows and two rules: %d" % drawn().size())
	check(shop.stock.size_flags_vertical == Control.SIZE_EXPAND_FILL and shop.stock.scroll_vertical_enabled,
		"in a table that scrolls, filling the window's one height (SH4)")
	check(dimmed(1201) and not dimmed(1200), "each dimmed by its own price")
	list(rows)
	shop.refresh()
	var seen: Dictionary = {}
	var twice: int = 0
	for row: Array in drawn():
		if not str(row[0]).is_empty():
			twice += 1 if seen.has(row[0]) else 0
			seen[row[0]] = true
	check(drawn().size() == 602 and twice == 0 and seen.size() == 600, "after a second answer and a refresh, still each once: %d rows, %d twice" % [drawn().size(), twice])
	shop.choose(1599)
	shop.buy_button.pressed.emit()
	check(last_request() == {"action": "shop.buy", "number": 1599}, "the last of them is bought by its number: %s" % last_request())
	finish()
	shop.narrow.text = "thing 59"
	shop.narrow.text_changed.emit("thing 59")
	check(drawn().filter(func(row: Array) -> bool: return not str(row[0]).is_empty()).size() == 11,
		"and the local search finds its eleven: %s" % str(drawn().map(func(row: Array) -> String: return row[1])))
	shop.narrow.text = ""
	# Many opens leave nothing behind.
	feature.close_all()
	await settle(3)
	var nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var windows: int = root.find_children("ShopWindow*", "", true, false).size()
	for i: int in range(30):
		feature.open_shop("Angdil")
		list(rows.slice(0, 50))
		finish()
		shop.show_tab("yours")
		shop.show_tab("mend")
		carry(carried)
		feature.close_all()
	await settle(3)
	check(shop.yours_rows.get_child_count() == 12 and shop.mend_rows.get_child_count() == 1 and shop.yours_controls.size() == 12,
		"thirty opens leave one row per carried item, and on Mend only its one note (nothing damaged): %d, %d" % [shop.yours_rows.get_child_count(), shop.mend_rows.get_child_count()])
	check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) == nodes, "no node more than before: %d, was %d"
		% [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(nodes)])
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == orphans, "and none orphaned: %d, was %d"
		% [int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(orphans)])
	check(root.find_children("ShopWindow*", "", true, false).size() == windows, "and still one shop window")
	check(trade.operations.size() <= TradeState.OPERATIONS_KEPT, "the finished operations kept are bounded: %d" % trade.operations.size())
	carry([])

func check_late_show() -> void:
	open_with(HELMS)
	shop.choose(513)
	shop.show_chosen()
	var request: String = trade.current
	shop.choose(636)
	finish("done", {"text": "First description."})
	check(shop.show_pane.text == "Not seen yet", "Show cannot describe the newly selected row")
	shop.choose(513)
	check(shop.show_pane.text == "First description.", "Show follows the requested row")
	feed("MMapper.Trade.Operation", {"id": request, "action": "shop.show", "status": "done", "text": "Duplicate."})
	check(shop.show_pane.text == "First description." and shop.mine.is_empty(), "finished operations detach once")
	var quiet := QuietRead.new()
	app.add_child(quiet)
	settle_reads_at_once(quiet)
	quiet.playing = true
	quiet.quiet = 1
	quiet.send_package = link.send_package
	feature.ctx.session.quiet = quiet
	shop.choose(636)
	check(shop.show_chosen() == "quiet", "Show can use a quiet request")
	shop.choose(513)
	quiet.finish({"status": "done", "lines": ["Second description."]})
	check(shop.show_pane.text == "First description.", "a quiet reply cannot overwrite the visible row")
	shop.choose(636)
	check(shop.show_pane.text == "Second description.", "quiet Show remembers its original row")
	shop.show_chosen()
	open_with(HELMS)
	shop.choose(636)
	quiet.finish({"status": "done", "lines": ["Previous visit."]})
	check(shop.show_pane.text == "Not seen yet", "a closed visit cannot fill a new shop window")
	check(shop.show_chosen() == "quiet" and shop.show_button.disabled and not shop.buy_button.disabled, "a quiet Show locks Show, not Buy")
	shop.buy_button.pressed.emit()
	finish("refused", {"step": 0, "steps": 1, "reason": "busy", "unanswered": false})
	quiet.finish({"status": "done", "lines": ["Third description."]})
	check(shop.show_pane.text == "Third description." and shop.buy_receipt.text == "Buy: refused — busy",
		"Show's reply leaves Buy's refusal standing: %s / %s" % [shop.show_pane.text, shop.buy_receipt.text])
	feature.ctx.session.quiet = null
	quiet.queue_free()
