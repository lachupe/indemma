extends "res://src/runtime/hud/trade_window.gd"

# The shop window (docs/current/session-and-protocol.md, "The shop window"): what the keeper sells, from MMapper's
# reading of `list` (MMapper.Shop.List), what the character carries that the shop could buy, and,
# where the shop's trade mends, a Mend and resize tab.
#
# - The chips and the search box are MUME's own `list` filters: each choice asks MMapper for one
#   filtered `shop.list`, on a click or on Enter, never while typing. A second search narrows what is
#   already listed without asking anyone. The last answer per filter is kept while the window is
#   open (TradeState.lists).
# - A row keeps MUME's stock number, the name in the singular, the count, the condition and age, and
#   the price ceiling ("≤ 4g 17s"); the price of a row the purse cannot cover is dimmed, the row is not. A row of more
#   than one piece opens on `shop.pieces`, one sub-row per piece, and Buy on a sub-row buys that
#   piece.
# - Buy asks for `shop.buy` with the number and a count from 1 to 20; Show for `shop.show`, whose
#   reply (the operation's text) goes in a side pane.
# - Yours lists the carried items (CharItems, through TradeWindows.carried()), filtered to what the
#   shop's trade could buy where the classifier can tell; Offer asks MMapper for `shop.value`, whose reply comes back as
#   one Shop.Deal matched to the request (FIX.351): the keeper's words whole in the status line, the money MMapper read as
#   coins beside the row, nothing else of the words (FIX.363). Sell, on one row or on the ticked rows, is one `shop.sell`
#   request with the selectors MMapper runs one at a time. Selling a stack asks first. Worn items are not offered.
# - Mend and resize lists only what the keeper could mend or resize (repair_verbs(), the inventory's menus' rule too,
#   FEAT.188), with the mending quote of the item's last Offer; `shop.mend` and `shop.resize` say the keeper's words.
# - The tabs are a TabBar; the filters, Show, Buy and the count belong to For sale alone (FIX.456).
# - The keeper's closed line disables Buy, Sell and Mend; listing stays, in case MUME still answers.
#
# The purse is the character sheet's (CharSheet: gold, silver, copper), with its freshness; after a
# deal TradeWindows puts it in doubt until MUME states it again.

const WORN_ON: PackedStringArray = ["arms", "back", "body", "feet", "finger", "hands", "head", "legs", "wrist"]
## The places MUME lists with other words than "worn on" (help `list.txt`).
const WORN_OTHER: PackedStringArray = ["about body", "across back", "as belt"]
const WEAPON_KINDS: PackedStringArray = ["slash", "pierce", "crush", "cleave"]
const WIELDED: PackedStringArray = ["with one hand", "with two hands", "dual"]
const MOST_AT_ONCE: int = 20
## A price the purse cannot pay: the palette's dim tone, a little fainter (no cool grey: the review's palette rule 5).
const DIMMED := Color(HudStyle.DIM, 0.6)

var classifier: ItemClassifier = SessionReaders.bare_classifier()

## The feature: purse_copper(), purse_state() and carried().
var feature: Node = null
var keeper: String = ""
## The shop's trade from the room's flags ("weapon", "armour", "food", "pet" or "") and whether
## it mends.
var trade: String = ""
var mends: bool = false
## The `list` query whose answer is shown ("" the plain list).
var query: String = ""
## The stock numbers whose pieces are open, and the row chosen: {number, piece} (piece -1 the row).
var expanded: Dictionary = {}
var chosen: Dictionary = {}
var show_text: String = ""
## How tall For sale's pane is at least (FIX.356); Yours and Mend fit their rows instead (FEAT.435, the review page 5).
const TAB_HEIGHT: float = 470.0
## The stock tree's columns: number, item, count, condition, the price as hidden words, then gold, silver and copper.
const STOCK_COLUMNS: int = 8
var tab: String = "sale"
## Whether this opening has asked for the carried list and the purse (FIX.356): once, after the first list.
var opening_read_done: bool = false

var search := search_field("an item word, Enter")
## The usual search over what is listed, first in the pane (FEAT.435, the review page 5: "Make Filter listed items the
## usual search and Ask the keeper a distinct server action").
var narrow := search_field("Filter listed items")
## Ask the keeper: the server action, its own button beside the keeper's field.
var ask_button := small_button("Ask")
var chips := HBoxContainer.new()
## The tabs (FIX.456): For sale, Yours and, where the shop mends, Mend and resize; TAB_IDS in their order.
const TAB_IDS: PackedStringArray = ["sale", "yours", "mend"]
var tabs := TabBar.new()
var sale_pane := VBoxContainer.new()
var stock := table(STOCK_COLUMNS)
var long_note := HudStyle.label("", HudStyle.TINY_SIZE, HudStyle.DIM)
var show_pane := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.TEXT)
var show_button := small_button("Show")
var buy_button := small_button("Buy")
## The chosen row's price times the count, beside Buy (FEAT.431).
var buy_total := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## Each stock row's price as listed, [copper (-1 unknown), exact], by Vector2i(number, piece (-1 the row)).
var prices: Dictionary[Vector2i, Array] = {}
## The keeper's filter chips' own row when the window is narrow (FEAT.431: the window type is larger).
var chips_row := HBoxContainer.new()
var filters := HBoxContainer.new()
var count := SpinBox.new()
var purse := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.TEXT)
## The purse's amount as coins (FEAT.185); `purse` keeps the word and the freshness mark.
var purse_money := MoneyView.new()
var yours_pane := VBoxContainer.new()
var yours_rows := VBoxContainer.new()
var sell_ticked := small_button("Sell ticked")
## By Sell: what the keeper quoted for the ticked items, when the Offers said (FEAT.435).
var sell_quote := HudStyle.text("", HudStyle.SMALL_SIZE, &"accent")
var yours_scroll := ScrollContainer.new()
var mend_scroll := ScrollContainer.new()
## How tall a Yours or Mend list grows before it scrolls; shorter lists fit their rows (FEAT.435, the review page 5).
const LIST_MOST_HEIGHT: float = 300.0
var confirm := HBoxContainer.new()
var confirm_text := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.WARNING)
## The confirmation's answers, [Keep][Sell]: dismiss left of the primary (FEAT.239).
var confirm_yes := small_button("Sell", HudStyle.SMALL_SIZE, &"primary")
var confirm_no := small_button("Keep")
var mend_pane := VBoxContainer.new()
var mend_rows := VBoxContainer.new()
## Mend and Resize in order (FEAT.435): the quote on the row, then this confirmation, then the receipt under it.
var mend_confirm := HBoxContainer.new()
var mend_confirm_text := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var mend_confirm_yes := small_button("Mend", HudStyle.SMALL_SIZE, &"primary")
var mend_confirm_no := small_button("Keep")
var _pending_repair: Dictionary = {}
var mend_receipt: ActionReceipt = add_receipt(["shop.mend", "shop.resize"])
var receipts_label := HudStyle.label("", HudStyle.TINY_SIZE, HudStyle.DIM)
## The receipts beside Buy (Buy and Show) and beside Sell ticked (Sell and Offer) (FEAT.433, TradeWindow.add_receipt()).
var buy_receipt: ActionReceipt = add_receipt(["shop.buy", "shop.show"])
var sell_receipt: ActionReceipt = add_receipt(["shop.sell", "shop.value"])
## How many pieces the last Buy and Sell asked for, to name a partial deal.
var _asked_pieces: Dictionary[String, int] = {}
## The keeper's last deal when the last Buy or Sell was asked: only a deal after it is that request's.
var _deal_at_ask: Dictionary = {}
## Per carried row: its selector -> {tick, value, value_button, sell_button, mend_button, resize_button}.
var yours_controls: Dictionary = {}
var _chip_buttons: Array[Button] = []
var _pending_sale: Array = []
## While the stock is being built again, when setting a row collapsed is not the player's click.
var _rebuilding: bool = false
## The purse the stock's rows were last dimmed against, in copper (-1 unknown).
var _dimmed_for: int = -1
## The stock beside the Show pane, and the stock's column (FIX.739): with less room than WIDTH beside the room panel the
## Show pane stands under the stock instead, and the stock and the narrowing field shrink (the stock scrolls sideways).
const WIDTH: float = 760.0
var listing := HBoxContainer.new()
var stock_column := VBoxContainer.new()
var narrowed: bool = false

func _init() -> void:
	super()
	name = "ShopWindow"
	custom_minimum_size = Vector2(WIDTH, 0)
	# The tabs, with the purse beside them: the purse matters on every tab.
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	column.add_child(tab_row)
	tabs.name = "Tabs"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.focus_mode = Control.FOCUS_NONE
	for id: String in TAB_IDS:
		tabs.add_tab({"sale": "For sale", "yours": "Yours", "mend": "Mend and resize"}[id])
	tabs.tab_changed.connect(func(index: int) -> void:
		if TAB_IDS[index] != tab:
			show_tab(TAB_IDS[index]))
	tab_row.add_child(tabs)
	tab_row.add_child(purse)
	tab_row.add_child(purse_money)
	# For sale: the keeper's filters (MUME's `list` words: asked on Enter or a chip), the local narrowing, each with its
	# label (FIX.456), the stock and the Show pane beside it, and Show, Buy and the count under them.
	sale_pane.add_theme_constant_override("separation", 6)
	column.add_child(sale_pane)
	sale_pane.custom_minimum_size.y = TAB_HEIGHT
	# First the usual search over what is listed (no round trip), then Ask the keeper, MUME's `list` words: a server
	# action with its own button and chips (FEAT.435).
	var narrowing := HBoxContainer.new()
	narrowing.add_theme_constant_override("separation", 6)
	sale_pane.add_child(narrowing)
	narrow.custom_minimum_size = Vector2(200, 0)
	narrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	narrow.text_changed.connect(func(_text: String) -> void: rebuild_stock())
	narrowing.add_child(narrow)
	filters.add_theme_constant_override("separation", 6)
	sale_pane.add_child(filters)
	chips_row.add_theme_constant_override("separation", 4)
	chips_row.visible = false
	sale_pane.add_child(chips_row)
	filters.add_child(HudStyle.label("Ask the keeper", HudStyle.SMALL_SIZE, HudStyle.DIM))
	search.custom_minimum_size = Vector2(170, 0)
	search.text_submitted.connect(func(text: String) -> void: list_by(search_words(text)))
	filters.add_child(search)
	ask_button.name = "AskButton"
	ask_button.pressed.connect(func() -> void: list_by(search_words(search.text)))
	filters.add_child(ask_button)
	chips.add_theme_constant_override("separation", 4)
	filters.add_child(chips)
	add_chip("All", "")
	add_menu_chip("Worn on", _worn_filters())
	add_menu_chip("Weapons", _prefixed("weapons that ", WEAPON_KINDS))
	add_menu_chip("Wielded", _prefixed("wielded ", WIELDED))
	add_chip("Edible", "edible")
	add_chip("Containers", "containers")
	listing.add_theme_constant_override("separation", 10)
	listing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sale_pane.add_child(listing)
	stock_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	listing.add_child(stock_column)
	stock.custom_minimum_size = Vector2(520, 300)
	stock.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Column 4 holds the "≤" of a price ceiling, before the coins, and the price as words in its metadata (for reading and
	# the tests); the price shows in three coin columns, a coin and its count each, all of one width and right-aligned
	# under their coin's name, so that prices line up (FEAT.185, FIX.456).
	for i: int in range(STOCK_COLUMNS):
		stock.set_column_title(i, ["No.", "Item", "Count", "Condition", "", "Gold", "Silver", "Copper"][i])
		stock.set_column_expand(i, i == 1)
		stock.set_column_custom_minimum_width(i, [44, 200, 52, 120, 18, 56, 56, 56][i])
		stock.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_RIGHT if i in [2, 5, 6, 7] else HORIZONTAL_ALIGNMENT_LEFT)
	stock.item_selected.connect(on_stock_selected)
	stock.item_collapsed.connect(on_stock_collapsed)
	stock_column.add_child(stock)
	long_note.visible = false
	stock_column.add_child(long_note)
	show_pane.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	show_pane.custom_minimum_size = Vector2(200, 0)
	show_pane.visible = false
	listing.add_child(show_pane)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	sale_pane.add_child(actions)
	show_button.name = "ShowButton"
	show_button.pressed.connect(show_chosen)
	actions.add_child(show_button)
	actions.add_child(buy_receipt)
	buy_button.name = "BuyButton"
	buy_button.pressed.connect(buy_chosen)
	count.min_value = 1
	count.max_value = MOST_AT_ONCE
	count.value = 1
	count.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	count.get_line_edit().add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(count)
	HudStyle.keep_keys_away(count.get_line_edit())
	count.value_changed.connect(func(_value: float) -> void: update_buttons())
	# Quantity, total, then Buy N, the primary named for its outcome beside them (FEAT.431, the review page 2).
	actions.add_child(count)
	buy_total.name = "BuyTotal"
	actions.add_child(buy_total)
	HudStyle.set_role(buy_button, &"primary")
	actions.add_child(buy_button)
	# Yours.
	yours_pane.add_theme_constant_override("separation", 6)
	yours_pane.visible = false
	column.add_child(yours_pane)
	yours_scroll.custom_minimum_size = Vector2(520, 0)
	yours_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	yours_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	yours_scroll.add_child(yours_rows)
	yours_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yours_pane.add_child(yours_scroll)
	var sell_line := HBoxContainer.new()
	sell_line.add_theme_constant_override("separation", 6)
	yours_pane.add_child(sell_line)
	sell_ticked.name = "SellTickedButton"
	sell_ticked.pressed.connect(sell_rows_ticked)
	sell_line.add_child(sell_ticked)
	sell_quote.name = "SellQuote"
	sell_quote.visible = false
	sell_line.add_child(sell_quote)
	confirm.add_theme_constant_override("separation", 6)
	confirm.visible = false
	confirm.add_child(confirm_text)
	confirm_yes.pressed.connect(func() -> void:
		confirm.visible = false
		sell(_pending_sale, true))
	confirm_no.pressed.connect(func() -> void:
		confirm.visible = false
		_pending_sale = [])
	confirm.add_child(confirm_no)
	confirm.add_child(confirm_yes)
	sell_line.add_child(confirm)
	sell_line.add_child(sell_receipt)
	# Mend and resize.
	mend_pane.add_theme_constant_override("separation", 6)
	mend_pane.visible = false
	column.add_child(mend_pane)
	mend_scroll.custom_minimum_size = Vector2(520, 0)
	mend_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mend_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mend_scroll.add_child(mend_rows)
	mend_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mend_pane.add_child(mend_scroll)
	mend_confirm.add_theme_constant_override("separation", 6)
	mend_confirm.visible = false
	mend_confirm.add_child(mend_confirm_text)
	mend_confirm_no.pressed.connect(func() -> void:
		mend_confirm.visible = false
		_pending_repair = {})
	mend_confirm_yes.pressed.connect(func() -> void: repair(str(_pending_repair.get("verb", "")), str(_pending_repair.get("target", "")), true))
	mend_confirm.add_child(mend_confirm_no)
	mend_confirm.add_child(mend_confirm_yes)
	mend_pane.add_child(mend_confirm)
	mend_pane.add_child(mend_receipt)
	receipts_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mend_pane.add_child(receipts_label)
	words_reserved = true
	add_footer()

## Fits the window to the room beside the room panel (FIX.739, WindowPlace.place()): its width within a list's size
## class, and with less room than WIDTH the narrow layout: the Show pane under the stock, a narrower stock (its columns
## scroll sideways) and narrowing field. With room enough the layout is the wide one.
func fit_room(room: Vector2) -> void:
	custom_minimum_size.x = HudStyle.fitted_width(WIDTH, room.x, HudStyle.LIST_WIDTH.x)
	var narrow_now: bool = room.x < WIDTH
	if narrow_now == narrowed:
		return
	narrowed = narrow_now
	show_pane.get_parent().remove_child(show_pane)
	(stock_column if narrowed else listing).add_child(show_pane)
	chips.get_parent().remove_child(chips)
	(chips_row if narrowed else filters).add_child(chips)
	chips_row.visible = narrowed
	show_pane.custom_minimum_size.x = 0.0 if narrowed else 200.0
	stock.custom_minimum_size.x = 320.0 if narrowed else 520.0
	narrow.custom_minimum_size.x = 120.0 if narrowed else 200.0
	set_price_columns()
	rebuild_stock()

## The stock's price columns: wide, the ceiling's mark then gold, silver and copper, each titled over its own coins
## (FIX.456); narrow, the whole price in one right-aligned column and the coin columns folded away (FEAT.435, the review
## page 5: "keep each price in one aligned column").
func set_price_columns() -> void:
	stock.set_column_title(4, "Price" if narrowed else "")
	stock.set_column_custom_minimum_width(4, 96 if narrowed else 18)
	stock.set_column_title_alignment(4, HORIZONTAL_ALIGNMENT_RIGHT)
	for k: int in range(3):
		stock.set_column_title(5 + k, "" if narrowed else ["Gold", "Silver", "Copper"][k])
		stock.set_column_custom_minimum_width(5 + k, 0 if narrowed else 56)

func bind(trade_state: TradeState) -> void:
	super(trade_state)
	state.shop_list_changed.connect(func() -> void:
		if visible:
			rebuild_stock())
	state.deal_seen.connect(on_deal)

func add_chip(text: String, filter: String) -> void:
	var button := small_button(text, HudStyle.TINY_SIZE)
	button.pressed.connect(func() -> void: list_by(filter))
	chips.add_child(button)
	_chip_buttons.append(button)

## A chip whose choices are MUME's words for one kind of filter.
func add_menu_chip(text: String, filters: PackedStringArray) -> void:
	var button := MenuButton.new()
	button.text = text + " ▾"
	button.flat = false
	button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	HudStyle.keep_keys_away(button)
	var popup: PopupMenu = button.get_popup()
	popup.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	for i: int in range(filters.size()):
		popup.add_item(filters[i], i)
	popup.id_pressed.connect(func(id: int) -> void: list_by(filters[id]))
	chips.add_child(button)
	_chip_buttons.append(button)

static func _worn_filters() -> PackedStringArray:
	var result: PackedStringArray = _prefixed("worn on ", WORN_ON)
	result.append_array(_prefixed("worn ", WORN_OTHER))
	return result

static func _prefixed(prefix: String, words_list: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = []
	for word: String in words_list:
		result.append(prefix + word)
	return result

# -- Opening -------------------------------------------------------------------------------------

func open_for(who: String, shop_trade: String = "", shop_mends: bool = false) -> void:
	keeper = who
	opening_read_done = false
	trade = shop_trade
	mends = shop_mends
	query = ""
	expanded.clear()
	chosen = {}
	show_text = ""
	show_pane.visible = false
	search.text = ""
	narrow.text = ""
	confirm.visible = false
	_pending_sale = []
	reset_footer()
	title.text = who if not who.is_empty() else "Shop"
	tabs.set_tab_hidden(TAB_IDS.find("mend"), not mends)
	visible = true
	show_tab("sale")
	say_support()

## Asks MMapper for MUME's `list` with `filter` ("" the plain list). The last answer to the same
## filter shows at once meanwhile.
## What the keeper field asks for: the words typed, without a leading "list" (the field's own command; FIX.352, a typed
## "list apple" went out as "list list apple" and the keeper had no such thing).
static func search_words(typed: String) -> String:
	var words: String = typed.strip_edges()
	if words.to_lower() == "list":
		return ""
	if words.to_lower().begins_with("list "):
		return words.substr(5).strip_edges()
	return words

func list_by(filter: String, auto_source: String = "", said: String = "") -> String:
	query = filter
	rebuild_stock()
	return ask("shop.list", {"filter": filter} if not filter.is_empty() else {}, auto_source, said)

func show_tab(id: String) -> void:
	if id == "mend" and not mends:
		id = "sale"
	tab = id
	tabs.current_tab = TAB_IDS.find(id)
	# Each pane holds its own controls (the filters, Show, Buy and the count only For sale: FIX.456), all panes of one
	# height so that the window does not change its height when the tab does (FIX.356).
	sale_pane.visible = id == "sale"
	yours_pane.visible = id == "yours"
	mend_pane.visible = id == "mend"
	refresh()

func refresh() -> void:
	# A sale waiting for its confirmation names the items by the listing it was made from: what is carried may
	# have changed (refresh() is what a new inventory listing calls), and its selectors with it, so it is put away
	# rather than sold by places that may now be other items'.
	confirm.visible = false
	_pending_sale = []
	mend_confirm.visible = false
	_pending_repair = {}
	rebuild_stock()
	rebuild_yours()
	rebuild_mend()
	update_purse()
	update_buttons()

# -- For sale ------------------------------------------------------------------------------------

## The answer to the shown query, narrowed by the local search.
func shown_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var wanted: String = narrow.text.strip_edges().to_lower()
	if state == null:
		return rows
	for row: Dictionary in state.rows_of(query):
		if wanted.is_empty() or str(row["name"]).to_lower().contains(wanted) or str(row["singular"]).to_lower().contains(wanted):
			rows.append(row)
	return rows

func rebuild_stock() -> void:
	_rebuilding = true
	stock.clear()
	var root: TreeItem = stock.create_item()
	var budget: int = purse_copper()
	_dimmed_for = budget
	var group: int = -1
	var restored: TreeItem = null
	for row: Dictionary in shown_rows():
		var number: int = row["number"]
		if group >= 0 and int(row["group"]) != group:
			var rule: TreeItem = stock.create_item(root)
			rule.set_text(1, "· · ·")
			rule.set_selectable(0, false)
			for i: int in range(STOCK_COLUMNS):
				rule.set_selectable(i, false)
				rule.set_custom_color(i, HudStyle.DIM)
		group = row["group"]
		var item: TreeItem = stock.create_item(root)
		fill(item, str(number), str(row["singular"]), str(row["count"]), condition_words(row), price_words(row), "", int(row.get("price_copper", -1)), bool(row.get("price_exact", false)))
		item.set_metadata(0, {"number": number, "piece": -1})
		prices[Vector2i(number, -1)] = [int(row.get("price_copper", -1)), bool(row.get("price_exact", false))]
		if budget >= 0 and int(row["price_copper"]) > budget:
			dim(item)
		if chosen.get("number", -99) == number and int(chosen.get("piece", -1)) == -1:
			restored = item
		if int(row["count"]) > 1:
			var known: Array = state.pieces.get(number, [])
			if known.is_empty():
				var waiting: TreeItem = stock.create_item(item)
				waiting.set_text(1, "…")
				waiting.set_metadata(0, {"number": number, "piece": -2})
				for i: int in range(STOCK_COLUMNS):
					waiting.set_selectable(i, false)
			for p: int in range(known.size()):
				var piece: Dictionary = known[p]
				var sub: TreeItem = stock.create_item(item)
				fill(sub, "", "  piece %d" % (p + 1), "", condition_words(piece), price_words(piece), str(row["singular"]), int(piece.get("price_copper", -1)), bool(piece.get("price_exact", false)))
				sub.set_metadata(0, {"number": number, "piece": p})
				prices[Vector2i(number, p)] = [int(piece.get("price_copper", -1)), bool(piece.get("price_exact", false))]
				if budget >= 0 and int(piece["price_copper"]) > budget:
					dim(sub)
				if chosen.get("number", -99) == number and int(chosen.get("piece", -1)) == p:
					restored = sub
			item.collapsed = not expanded.has(number)
	_rebuilding = false
	if restored != null:
		restored.select(0)
	else:
		# The chosen row is not in what is listed now (another filter's answer, the local search, a new list):
		# nothing is chosen, so that Buy and Show cannot ask for a row out of sight.
		chosen = {}
	var answer: Dictionary = state.lists.get(query, {}) if state != null else {}
	long_note.visible = not answer.is_empty() and not bool(answer.get("complete", true))
	long_note.text = "MUME's list was long and is not all here: narrow it with a filter."
	if answer.is_empty() and state != null and state.lists.is_empty():
		long_note.visible = true
		long_note.text = "Nothing listed yet."
	update_buttons()

func fill(item: TreeItem, number: String, name_text: String, count_text: String, condition: String, price: String,
		artwork_name: String = "", price_copper: int = -1, price_exact: bool = false) -> void:
	for i: int in range(4):
		item.set_text(i, [number, name_text, count_text, condition][i])
		item.set_custom_color(i, HudStyle.DIM if i == 3 else HudStyle.TEXT)
	item.set_text_alignment(2, HORIZONTAL_ALIGNMENT_RIGHT)
	item.set_icon(1, picture_of(name_text if artwork_name.is_empty() else artwork_name))
	item.set_icon_max_width(1, 24)
	# The price as words (price_of()); column 4 shows only the "≤" of a ceiling, so that the coins line up.
	item.set_metadata(4, price)
	item.set_custom_color(4, HudStyle.TEXT)
	if narrowed:
		item.set_text(4, price)
		item.set_text_alignment(4, HORIZONTAL_ALIGNMENT_RIGHT)
		return
	if price_copper >= 0:
		var shown: Dictionary[String, int] = {}
		for part: Dictionary in TradeState.coin_parts(price_copper):
			shown[str(part["coin"])] = int(part["count"])
		var coins: Array[String] = ["gold", "silver", "copper"]
		for k: int in range(coins.size()):
			var column: int = 5 + k
			item.set_text_alignment(column, HORIZONTAL_ALIGNMENT_RIGHT)
			item.set_custom_color(column, HudStyle.TEXT)
			if shown.has(coins[k]):
				item.set_text(column, str(shown[coins[k]]))
				item.set_icon(column, MoneyView.coin_texture(coins[k]))
				item.set_icon_max_width(column, MoneyView.COIN_PX)
		if not price_exact and not shown.is_empty():
			item.set_text(4, "≤")
			item.set_text_alignment(4, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		# MUME's own words where MMapper read no amount, across the coin columns' place.
		item.set_text(5, price)
		item.set_text_alignment(5, HORIZONTAL_ALIGNMENT_RIGHT)

## A stock row's price as words ("≤ 4g 17s", "4g", or MUME's own), as fill() kept it.
static func price_of(item: TreeItem) -> String:
	return str(item.get_metadata(4)) if item.get_metadata(4) != null else ""

## Use the inventory's exact item art and category fallback without changing server selectors.
func picture_of(item_name: String) -> Texture2D:
	return classifier.item_texture(item_name, str(classifier.classify(item_name).get("icon", "")))

func add_item_picture(line: HBoxContainer, item_name: String) -> void:
	var texture: Texture2D = picture_of(item_name)
	if texture == null:
		return
	var picture := TextureRect.new()
	picture.name = "ItemPicture"
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(24, 24)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(picture)

## A row the purse cannot pay: only its price is dimmed, the coins with it, so that the list does not look disabled (FIX.456).
static func dim(item: TreeItem) -> void:
	for i: int in range(4, STOCK_COLUMNS):
		item.set_custom_color(i, DIMMED)
		item.set_icon_modulate(i, DIMMED)

static func condition_words(row: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in ["condition", "age"]:
		if not str(row.get(key, "")).is_empty():
			parts.append(str(row[key]))
	return ", ".join(parts)

## "≤ 4g 17s" from the copper MMapper read ("4g 17s" where the price is the item's own), else MUME's own words.
static func price_words(row: Dictionary) -> String:
	var copper: int = int(row.get("price_copper", -1))
	if copper >= 0:
		return ("" if bool(row.get("price_exact", false)) else "≤ ") + TradeState.money(copper)
	return str(row.get("price_text", ""))

func on_stock_selected() -> void:
	var item: TreeItem = stock.get_selected()
	var meta: Variant = item.get_metadata(0) if item != null else null
	chosen = meta if meta is Dictionary and int(meta.get("piece", -1)) >= -1 else {}
	update_buttons()

## A row opened: its pieces are asked for once; closed again, it stays closed.
func on_stock_collapsed(item: TreeItem) -> void:
	var meta: Variant = item.get_metadata(0)
	if _rebuilding or not meta is Dictionary or int(meta.get("piece", -1)) != -1:
		return
	var number: int = int(meta["number"])
	if item.collapsed:
		expanded.erase(number)
		return
	expanded[number] = true
	if state != null and not state.pieces.has(number):
		ask("shop.pieces", {"number": number})

## The stock row with `number` (for the tests), or null.
func stock_item(number: int, piece: int = -1) -> TreeItem:
	var root: TreeItem = stock.get_root()
	if root == null:
		return null
	for item: TreeItem in root.get_children():
		var meta: Variant = item.get_metadata(0)
		if meta is Dictionary and int(meta["number"]) == number:
			if piece < 0:
				return item
			for sub: TreeItem in item.get_children():
				var sub_meta: Variant = sub.get_metadata(0)
				if sub_meta is Dictionary and int(sub_meta["piece"]) == piece:
					return sub
	return null

## Chooses a stock row as a click would.
func choose(number: int, piece: int = -1) -> void:
	var item: TreeItem = stock_item(number, piece)
	if item != null:
		item.select(0)
		on_stock_selected()

func buy_chosen() -> String:
	if chosen.is_empty():
		return ""
	var number: int = int(chosen["number"])
	var args: Dictionary = {"number": number}
	var piece: int = int(chosen.get("piece", -1))
	if piece >= 0:
		# A piece MMapper numbered on its own is bought by that number; else by its place under
		# the row, for MMapper to turn into MUME's words once the itemized reply has been seen.
		var known: Array = state.pieces.get(number, [])
		if piece < known.size() and (known[piece] as Dictionary).has("number"):
			args["number"] = int(known[piece]["number"])
		else:
			args["piece"] = piece + 1
	elif int(count.value) > 1:
		args["count"] = int(count.value)
	_asked_pieces["shop.buy"] = int(args.get("count", 1))
	_deal_at_ask = state.last_deal if state != null else {}
	return ask("shop.buy", args)

func show_chosen() -> String:
	if chosen.is_empty():
		return ""
	var number: int = int(chosen["number"])
	var piece: int = int(chosen.get("piece", -1))
	if piece >= 0 and state != null:
		var known: Array = state.pieces.get(number, [])
		if piece < known.size() and (known[piece] as Dictionary).has("number"):
			number = int(known[piece]["number"])
	# MMapper does not run shop.show: with a quiet reader `show <number>` goes as a quiet read of this client's own, its text in
	# the side pane; without one the request is asked (and refused as unsupported by an MMapper that lacks it).
	if feature != null and feature.can_show_quietly() and feature.show_item(number, show_reply):
		buy_receipt.pending("Show: asked the keeper…")
		return "quiet"
	return ask("shop.show", {"number": number})

func show_reply(text: String) -> void:
	show_text = text
	show_pane.text = text
	show_pane.visible = not text.is_empty()
	buy_receipt.done("Show: done.")

## A Buy or a Sell names what the keeper's deal said went (MMapper.Shop.Deal's items and amount), and how many of those
## asked for, a partial deal as such (FEAT.433); the rest as TradeWindow says.
func report_done(op: Dictionary, receipt: ActionReceipt, what: String) -> void:
	var action: String = str(op.get("action", ""))
	var deal: Dictionary = state.last_deal if state != null else {}
	var kind: String = {"shop.buy": "buy", "shop.sell": "sell"}.get(action, "")
	if kind.is_empty() or str(deal.get("kind", "")) != kind or is_same(deal, _deal_at_ask):
		super(op, receipt, what)
		return
	var items: Array = deal.get("items", [])
	var went: String = ", ".join(PackedStringArray(items)) if not items.is_empty() else str(deal.get("said", ""))
	var paid: String = str(deal.get("amount_text", ""))
	var verb: String = "Bought" if kind == "buy" else "Sold"
	var price: String = (" (%s)" % paid) if not paid.is_empty() else ""
	var asked: int = int(_asked_pieces.get(action, 1))
	if not items.is_empty() and items.size() < asked:
		receipt.partial("%s %d of %d: %s%s" % [verb, items.size(), asked, went, price])
	else:
		receipt.done("%s: %s%s" % [verb, went, price])

## Show's reply is the operation's text.
func operation_done(op: Dictionary) -> void:
	if str(op.get("action", "")) == "shop.list" and not opening_read_done and feature != null:
		opening_read_done = true
		feature.read_unknowns_later()
	if str(op.get("action", "")) != "shop.show":
		return
	var lines: Variant = op.get("text", [])
	show_text = "\n".join(PackedStringArray(lines)) if lines is Array else str(lines)
	show_pane.text = show_text
	show_pane.visible = not show_text.is_empty()

# -- Yours ---------------------------------------------------------------------------------------

## The categories each trade buys, as the classifier names them; a trade not here buys anything.
const TRADE_BUYS: Dictionary = {
	"weapon": ["weapon", "ammo"],
	"armour": ["armour", "shield"],
	"food": ["food", "drink"],
}

## The carried items this shop could buy: all of them where the trade is not known, or where the
## classifier cannot tell what an item is.
func sellable() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if feature == null:
		return result
	var buys: Array = TRADE_BUYS.get(trade, [])
	for item: Dictionary in feature.carried():
		if buys.is_empty() or not bool(item.get("matched", false)) or str(item.get("category", "")) in buys:
			result.append(item)
	return result

func rebuild_yours() -> void:
	for child: Node in yours_rows.get_children():
		yours_rows.remove_child(child)
		child.queue_free()
	yours_controls.clear()
	var items: Array[Dictionary] = sellable()
	if items.is_empty():
		yours_rows.add_child(HudStyle.label("Nothing carried that this shop would buy." if feature != null
			and feature.inventory_known() else "Inventory not known yet.", HudStyle.SMALL_SIZE, HudStyle.DIM))
	for item: Dictionary in items:
		var target: String = item["target"]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var tick := CheckBox.new()
		HudStyle.keep_keys_away(tick)
		tick.toggled.connect(func(_on: bool) -> void: update_buttons())
		line.add_child(tick)
		add_item_picture(line, str(item["name"]))
		var label := HudStyle.label("%s%s" % [item["name"], (" ×%d" % int(item["count"])) if int(item["count"]) > 1 else ""],
			HudStyle.SMALL_SIZE, HudStyle.TEXT)
		label.name = "ItemName"
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		line.add_child(label)
		# Only the money MMapper read out of the keeper's answer stands here, as coins; the keeper's words are in the status
		# line, whole (FIX.363). Nothing where no amount was read.
		var value := MoneyView.new()
		value.name = "OfferMoney"
		value.tone = HudStyle.DIM
		value.set_copper(offer_copper(target))
		value.visible = offer_copper(target) >= 0
		line.add_child(value)
		# Offer (FEAT.32, the user's word): MMapper's shop.value, the keeper's price without selling. FIX.776 SH1: one of
		# the two shows -- Offer until the keeper's price is known, then Sell beside it: a sale is made knowing its price.
		var value_button := small_button("Offer", HudStyle.TINY_SIZE)
		value_button.pressed.connect(func() -> void: offer(target))
		line.add_child(value_button)
		var sell_button := small_button("Sell", HudStyle.TINY_SIZE)
		sell_button.pressed.connect(func() -> void: sell([item]))
		line.add_child(sell_button)
		yours_rows.add_child(line)
		yours_controls[target] = {"tick": tick, "value": value, "value_button": value_button,
			"sell_button": sell_button, "item": item}
	fit_list(yours_scroll, yours_rows)
	update_buttons()

## Offer: MMapper's shop.value for `target`; the keeper's words come back as a Shop.Deal matched to this request (on_deal()).
func offer(target: String) -> String:
	return ask("shop.value", {"item": target})

## The money MMapper read out of the keeper's answer to the last Offer of `target`, or -1.
func offer_copper(target: String) -> int:
	return int((state.values.get(target, {}) as Dictionary).get("amount_copper", -1)) if state != null else -1

## The mending quote an armourer gave with the last Offer of `target`, or -1.
func mend_copper(target: String) -> int:
	return int((state.values.get(target, {}) as Dictionary).get("mend_copper", -1)) if state != null else -1

func sell_rows_ticked() -> void:
	var items: Array = []
	for target: String in yours_controls:
		if (yours_controls[target]["tick"] as CheckBox).button_pressed:
			items.append(yours_controls[target]["item"])
	sell(items)

## One `shop.sell` for `items`. A stack, or more than one item, asks first. The selectors go from
## the last carried item to the first, and a stack's own selector is repeated, so that each sale
## leaves the places of those still to be sold as they were.
func sell(items: Array, confirmed: bool = false) -> String:
	if items.is_empty():
		return ""
	var many: bool = items.size() > 1
	for item: Dictionary in items:
		many = many or int(item.get("count", 1)) > 1
	if many and not confirmed:
		_pending_sale = items
		var pieces_count: int = 0
		for item: Dictionary in items:
			pieces_count += maxi(1, int(item.get("count", 1)))
		confirm_text.text = "Sell %d item%s?" % [pieces_count, "" if pieces_count == 1 else "s"]
		confirm.visible = true
		return ""
	_pending_sale = []
	var ordered: Array = items.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("index", 0)) > int(b.get("index", 0)))
	var selectors: Array[String] = []
	for item: Dictionary in ordered:
		for i: int in range(maxi(1, int(item.get("count", 1)))):
			selectors.append(str(item["target"]))
	_asked_pieces["shop.sell"] = selectors.size()
	_deal_at_ask = state.last_deal if state != null else {}
	return ask("shop.sell", {"items": selectors})

# -- Mend and resize -------------------------------------------------------------------------------

## The Mend tab (FEAT.188, FIX.456): only the carried items the keeper could mend or resize (repair_verbs()),
## each with its condition, the mending quote of its last Offer as coins, and only the buttons that apply.
func rebuild_mend() -> void:
	for child: Node in mend_rows.get_children():
		mend_rows.remove_child(child)
		child.queue_free()
	for target: String in yours_controls.keys():
		var controls: Dictionary = yours_controls[target]
		controls.erase("mend_button")
		controls.erase("resize_button")
		if not controls.has("tick"):
			yours_controls.erase(target)
	if not mends or feature == null:
		return
	var listed: int = 0
	for item: Dictionary in feature.carried():
		var verbs: Array[String] = repair_verbs(item, category_of(item), trade, mends, mend_copper(str(item["target"])) >= 0)
		if verbs.is_empty():
			continue
		listed += 1
		var target: String = item["target"]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		add_item_picture(line, str(item["name"]))
		var label := HudStyle.label(str(item["name"]), HudStyle.SMALL_SIZE, HudStyle.TEXT)
		label.name = "ItemName"
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		line.add_child(label)
		var condition := HudStyle.label(str(item.get("condition", "")), HudStyle.SMALL_SIZE, HudStyle.DIM)
		condition.name = "ItemCondition"
		line.add_child(condition)
		var quote := MoneyView.new()
		quote.name = "MendQuote"
		quote.tone = HudStyle.DIM
		quote.set_copper(mend_copper(target))
		quote.visible = mend_copper(target) >= 0
		line.add_child(quote)
		var controls: Dictionary = yours_controls.get(target, {"item": item})
		for verb: String in verbs:
			var button := small_button(verb.capitalize(), HudStyle.TINY_SIZE)
			button.name = verb.capitalize() + "Button"
			button.pressed.connect(func() -> void: repair(verb, target))
			line.add_child(button)
			controls[verb + "_button"] = button
		yours_controls[target] = controls
		mend_rows.add_child(line)
	if listed == 0:
		mend_rows.add_child(HudStyle.label("Inventory not known yet." if not feature.inventory_known()
			else "Nothing carried that this keeper could mend or resize.", HudStyle.SMALL_SIZE, HudStyle.DIM))
	fit_list(mend_scroll, mend_rows)
	update_receipts()
	update_buttons()

## Mend or Resize `target`, in the review's order (FEAT.435): the quote stands on the row, this asks first with the
## quote where the Offer gave one, then the request goes and its receipt stands under the confirmation.
func repair(verb: String, target: String, confirmed: bool = false) -> String:
	if verb.is_empty() or target.is_empty():
		return ""
	if not confirmed:
		var controls: Dictionary = yours_controls.get(target, {})
		var item_name: String = str((controls.get("item", {}) as Dictionary).get("name", target))
		var copper: int = mend_copper(target) if verb == "mend" else -1
		_pending_repair = {"verb": verb, "target": target}
		mend_confirm_text.text = "%s %s%s?" % [verb.capitalize(), item_name,
			(" for " + TradeState.money(copper)) if copper >= 0 else ", for the keeper's price"]
		mend_confirm_yes.text = verb.capitalize()
		mend_confirm.visible = true
		return ""
	mend_confirm.visible = false
	_pending_repair = {}
	return ask("shop." + verb, {"item": target})

## A Yours or Mend list's height: its rows', up to LIST_MOST_HEIGHT, past which it scrolls (FEAT.435: a short list
## leaves no empty frame).
static func fit_list(scroll: ScrollContainer, rows: Control) -> void:
	scroll.custom_minimum_size.y = minf(rows.get_combined_minimum_size().y, LIST_MOST_HEIGHT)

## What the keeper quoted for the ticked items, by Sell: the sum where every ticked one has an Offer's answer, else
## how many of them do (FEAT.435).
func ticked_quote() -> Dictionary:
	var pieces: int = 0
	var known: int = 0
	var copper: int = 0
	for target: String in yours_controls:
		var controls: Dictionary = yours_controls[target]
		if not controls.has("tick") or not (controls["tick"] as CheckBox).button_pressed:
			continue
		var many: int = maxi(1, int((controls["item"] as Dictionary).get("count", 1)))
		pieces += many
		var each: int = offer_copper(target)
		if each >= 0:
			known += many
			copper += each * many
	return {"pieces": pieces, "known": known, "copper": copper}

## The classifier's category of a carried item, "" where it cannot tell.
func category_of(item: Dictionary) -> String:
	return str(item.get("category", "")) if bool(item.get("matched", false)) else ""

## Mend and resize as verbs of a carried item (FEAT.188), the one rule the shop's Mend tab and the inventory's menus
## share: only in a shop whose trade mends (`mends`), Mend where the condition says the item is worn (help mend.txt:
## "not possible to mend a brand new or already completely fixed equipment") and the trade deals in its kind, Resize
## on armour in an armour shop (help resize.txt). `category` is the classifier's ("" where it cannot tell); `quoted`:
## the keeper gave a mending quote for this item with its last Offer, which offers Mend whatever the condition says.
static func repair_verbs(item: Dictionary, category: String, trade: String, mends: bool, quoted: bool = false) -> Array[String]:
	var verbs: Array[String] = []
	if not mends:
		return verbs
	var deals_in: Array = TRADE_BUYS.get(trade, [])
	# A mending quote the keeper gave for this item (MMapper's reading of an Offer) outranks the condition words: on 2026-11-11
	# the King's Armoury quoted two copper to mend a "flawless" jerkin.
	if (damaged(item) or quoted) and (deals_in.is_empty() or category.is_empty() or category in deals_in):
		verbs.append("mend")
	if trade == "armour" and category in ["armour", "shield"]:
		verbs.append("resize")
	return verbs

## The keeper's words of a deal: to an Offer "An armourer: 'Well ... for that.'"; to Mend and Resize the keeper's words as
## MMapper read them, one line each (a resize's "X resizes ... to fit you." first); MUME's own lines where no tell came.
static func deal_words(deal: Dictionary) -> String:
	var said: String = str(deal.get("said", ""))
	if said.is_empty():
		return str(deal.get("text", ""))
	var keeper: String = str(deal.get("keeper", ""))
	if str(deal.get("kind", "")) != "value" or keeper.is_empty():
		return said
	return "%s: '%s'" % [keeper, said]

## Whether MUME's condition word says the item could be mended.
static func damaged(item: Dictionary) -> bool:
	var condition: String = str(item.get("condition", "")).to_lower()
	return not condition.is_empty() and condition != "flawless" and condition != "new"

## The receipts' countdowns: ready after two minutes, sold ten minutes after that.
func update_receipts() -> void:
	var lines: PackedStringArray = []
	if state != null:
		for receipt: Dictionary in state.receipts:
			var at: Dictionary = state.receipt_state(receipt)
			var item: String = str(receipt.get("item", "")) if not str(receipt.get("item", "")).is_empty() else "an item"
			match str(at["state"]):
				"waiting":
					lines.append("Receipt for %s: ready in %s." % [item, clock(float(at["seconds"]))])
				"ready":
					lines.append("Receipt for %s: ready; collect it here within %s." % [item, clock(float(at["seconds"]))])
				_:
					lines.append("Receipt for %s: not collected in time, sold." % item)
	receipts_label.text = "\n".join(lines)
	receipts_label.visible = not lines.is_empty()

static func clock(seconds: float) -> String:
	var whole: int = ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]

# -- What changes the window -----------------------------------------------------------------------

func on_deal(deal: Dictionary) -> void:
	if not visible:
		return
	var kind: String = str(deal.get("kind", ""))
	var said: String = str(deal.get("said", ""))
	var who: String = str(deal.get("keeper", "")) if not str(deal.get("keeper", "")).is_empty() else keeper
	if kind == "closed":
		keeper_said(who, said if not said.is_empty() else "Closed.", true)
		say("The shop is closed: buying and selling wait until it opens.", HudStyle.WARNING)
	elif kind in ["value", "mend", "resize"]:
		# The keeper's answer to an item's question, whole, as MMapper matched it to the request (FIX.351, FIX.363): to an
		# Offer the price only (the mending quote goes to the Mend tab); to Mend and Resize MUME's lines as they came.
		keeper_said("", deal_words(deal))
	else:
		keeper_said(who, said, kind in ["refused", "miss"])
	if kind in ["value", "mend", "resize"]:
		# Both, in this order: rebuild_yours() starts yours_controls anew, and the Mend rows' buttons are kept in
		# it too (rebuild_mend()); without them update_buttons() would no longer reach Mend and Resize.
		rebuild_yours()
		rebuild_mend()
	update_purse()
	update_buttons()

func update_purse() -> void:
	var copper: int = purse_copper()
	var freshness: String = feature.purse_state() if feature != null else "never"
	purse.text = "Purse%s" % {"fresh": "", "aging": " ·", "stale": " (stale)", "never": ""}.get(freshness, "")
	purse.add_theme_color_override("font_color", HudStyle.TEXT if freshness == "fresh" else HudStyle.DIM)
	purse_money.tone = HudStyle.TEXT if freshness == "fresh" else HudStyle.DIM
	if purse_money.copper != copper or purse_money.tone != purse_money.get_meta("shown_tone", Color()):
		purse_money.set_copper(copper)
		purse_money.set_meta("shown_tone", purse_money.tone)
	# The rows are dimmed against the purse: a purse MUME stated since they were drawn dims them anew.
	if copper != _dimmed_for and visible:
		rebuild_stock()

## The purse as one line of text, "Purse 4g 17s (stale)", for the tests and for anything that wants words: the word and the
## freshness mark from the label, the amount from the one money text.
func purse_words() -> String:
	var mark: String = purse.text.trim_prefix("Purse")
	return "Purse %s%s" % [TradeState.money(purse_money.copper), mark]

func purse_copper() -> int:
	return int(feature.purse_copper()) if feature != null else -1

func update_buttons() -> void:
	var open_shop: bool = state == null or not state.closed
	# Show is MMapper's shop.show where it runs it, else a quiet `show <number>` read of this client's own.
	show_button.visible = state == null or state.supported
	show_button.disabled = chosen.is_empty() or state == null or not (state.offers("shop.show") or feature != null) or pending()
	enable(buy_button, "shop.buy", not chosen.is_empty() and open_shop)
	count.visible = buy_button.visible
	var many: int = int(count.value) if int(chosen.get("piece", -1)) < 0 else 1
	buy_button.text = "Buy %d" % many if not chosen.is_empty() else "Buy"
	var price: Array = prices.get(Vector2i(int(chosen.get("number", -99)), int(chosen.get("piece", -1))), [-1, false])
	var each: int = int(price[0])
	buy_total.visible = buy_button.visible and not chosen.is_empty() and each >= 0
	buy_total.text = ("= %s" if bool(price[1]) else "≈ %s") % TradeState.money(each * many) if each >= 0 else ""
	# FIX.776 SH1: a total past the purse is said in warning.
	var past_purse: bool = each >= 0 and purse_copper() >= 0 and each * many > purse_copper()
	HudStyle.tint(buy_total, &"warning" if past_purse else &"text_dim")
	count.editable = int(chosen.get("piece", -1)) < 0
	var any_ticked: bool = false
	for target: String in yours_controls:
		var controls: Dictionary = yours_controls[target]
		if controls.has("tick"):
			any_ticked = any_ticked or (controls["tick"] as CheckBox).button_pressed
			enable(controls["value_button"], "shop.value", open_shop)
			enable(controls["sell_button"], "shop.sell", open_shop)
			(controls["tick"] as CheckBox).visible = (controls["sell_button"] as Button).visible
			var priced: bool = offer_copper(target) >= 0
			(controls["value_button"] as Button).visible = (controls["value_button"] as Button).visible and not priced
			(controls["sell_button"] as Button).visible = (controls["sell_button"] as Button).visible and priced
		if controls.has("mend_button"):
			enable(controls["mend_button"], "shop.mend", open_shop)
		if controls.has("resize_button"):
			enable(controls["resize_button"], "shop.resize", open_shop)
	enable(sell_ticked, "shop.sell", any_ticked and open_shop)
	var quoted: Dictionary = ticked_quote()
	sell_ticked.text = "Sell %d" % int(quoted["pieces"]) if int(quoted["pieces"]) > 0 else "Sell ticked"
	sell_quote.visible = int(quoted["known"]) > 0 and sell_ticked.visible
	if int(quoted["known"]) == int(quoted["pieces"]):
		sell_quote.text = "offered %s" % TradeState.money(int(quoted["copper"]))
	else:
		sell_quote.text = "offered %s for %d of %d" % [TradeState.money(int(quoted["copper"])), int(quoted["known"]), int(quoted["pieces"])]
	ask_button.visible = state == null or state.supported
	ask_button.disabled = state != null and not state.offers("shop.list")
	mend_confirm_yes.disabled = state != null and (state.closed or not state.offers("shop." + str(_pending_repair.get("verb", "mend"))))
	for chip: Button in _chip_buttons:
		chip.visible = state == null or state.supported
		chip.disabled = state != null and not state.offers("shop.list")
	search.editable = state == null or state.offers("shop.list")
