extends "res://src/runtime/hud/trade_window.gd"

# The shop window (docs/current/session-and-protocol.md, "The shop window"): what the keeper sells, from MMapper's
# reading of `list` (MMapper.Shop.List), what the character carries that the shop could buy, and,
# where the shop's trade mends, a Mend and resize tab.
#
# A size class Workspace that folds where narrow (WindowPlace.fit()) of one height whatever the tab (SH4), its purse as coins in the head (SH5),
# one foot for the three tabs (SH3; docs/current/ui-style.md 8.1): the receipts left, the tab's buttons right, the primary
# rightmost, a confirmation in their place while it asks (guide 8.6). The Fable review of 2026-12-03, SH1-SH6.
#
# - One search (SH2, guide 9.6): typing narrows what is listed at once and asks nobody; where the words match nothing
#   listed, "Ask the keeper for "…"" stands beside it, and it or Enter asks MMapper for MUME's `list <words>`. The chips
#   after it are MUME's own `list` filters, each a `shop.list` on a click. The last answer per filter is kept while the
#   window is open (TradeState.lists).
# - A row keeps MUME's stock number, the name in the singular, the count, the condition and age, and the price ceiling
#   under one head, "Price" (SH1): the "≤" of a ceiling, then the gold, silver and copper cells, each as wide as its
#   widest figure, so that the coins line up; the price of a row the purse cannot cover is dimmed, the row is not. A
#   row of more than one piece opens on `shop.pieces`, one sub-row per piece, and Buy on a sub-row buys that piece.
# - Picking a row opens its details pane (right of the stock, under it when narrow): what the keeper said when showing
#   it, and Ask to see (`shop.show`, or a quiet `show <number>`). The foot: the count, the total, "Buy N" (`shop.buy`,
#   1 to 20); a double click buys.
# - Yours lists the carried items (CharItems, through TradeWindows.carried()) as ListRows with a tick (SH6), filtered to
#   what the shop's trade could buy where the classifier can tell. Offer asks MMapper for `shop.value` on the picked row,
#   whose reply comes back as one Shop.Deal matched to the request (FIX.351): the keeper's words whole in the keeper's
#   line, the money MMapper read as coins in the row's Offered column (FIX.363). Sell sells the ticked rows, else the
#   picked one, as one `shop.sell` request with the selectors MMapper runs one at a time; named for its outcome ("Sell 3
#   · 1s 36c") once every price is known. Selling a stack or more than one item asks first. Worn items are not offered.
# - Mend and resize lists only what the keeper could mend or resize (repair_verbs(), the inventory's menus' rule too,
#   FEAT.188) as ListRows with the mending quote of the item's last Offer; Mend and Resize in the foot act on the
#   picked row, asking first; `shop.mend` and `shop.resize` say the keeper's words.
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
## What the keeper said when shown each stock number (Ask to see), by number.
var show_texts: Dictionary[int, String] = {}
var show_text: String = ""
## The stock tree's columns: number, item, count, condition, the ceiling's mark (or the whole price when narrow), then
## gold, silver and copper under one head, "Price" (SH1).
const STOCK_COLUMNS: int = 8
var tab: String = "sale"
## Whether this opening has asked for the carried list and the purse (FIX.356): once, after the first list.
var opening_read_done: bool = false

## The one search (SH2, guide 9.6): it narrows what is listed at once and asks nobody; where the typed words match
## nothing listed, "Ask the keeper for "…"" stands beside it, and Enter asks the keeper as it does (MUME's `list` words).
var narrow := search_field("Find an item…")
## Ask the keeper: shown only while the search matches nothing listed (SH2).
var ask_button := small_button("Ask the keeper")
## The chips ask the keeper (MUME's `list` filters), after the search in the one tools row.
var chips := HBoxContainer.new()
## The tabs (FIX.456): For sale, Yours and, where the shop mends, Mend and resize; TAB_IDS in their order.
const TAB_IDS: PackedStringArray = ["sale", "yours", "mend"]
var tabs := TabBar.new()
var sale_pane := VBoxContainer.new()
var stock := table(STOCK_COLUMNS)
var long_note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The short line in the stock's place while no row shows (guide 8.8, ActionReceipt.show_empty()): asking, nothing
## listed, nothing for sale, nothing matching.
var empty_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## The picked row's details pane (SH3): what the keeper last said when showing it, and Ask to see.
var show_box := VBoxContainer.new()
var show_pane := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var show_button := small_button("Ask to see")
var buy_button := small_button("Buy")
## The chosen row's price times the count, beside Buy (FEAT.431).
var buy_total := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## Each stock row's price as listed, [copper (-1 unknown), exact], by Vector2i(number, piece (-1 the row)).
var prices: Dictionary[Vector2i, Array] = {}
## The keeper's filter chips' own row when the window is narrow (FEAT.431: the window type is larger).
var chips_row := HBoxContainer.new()
var filters := HBoxContainer.new()
var count := SpinBox.new()
## The purse's state in the head (SH5): a `partial` dot while it is in doubt, its age the tooltip; "" while fresh.
var purse := HudStyle.text("", HudStyle.SMALL_SIZE, &"partial")
## The purse's amount as coins (FEAT.185), right-aligned in the head (SH5).
var purse_money := MoneyView.new()
## The word before it: a purse MUME has not stated is a dash, and a bare dash beside the close button read as a
## minimise button, no purse at all (the picture verdict of 2026-12-03, FIX.857 point 1).
var purse_word := HudStyle.text("Purse", HudStyle.SMALL_SIZE, &"text_dim")
var yours_pane := VBoxContainer.new()
var yours_rows := VBoxContainer.new()
## Yours' foot (SH6): Offer asks the keeper's price of the picked row; Sell sells the ticked rows, else the picked one.
var offer_button := small_button("Offer")
var sell_ticked := small_button("Sell", HudStyle.SMALL_SIZE, &"primary")
## By Sell: what the keeper quoted for the ticked items, when the Offers said (FEAT.435).
var sell_quote := HudStyle.text("", HudStyle.SMALL_SIZE, &"accent")
var yours_scroll := ScrollContainer.new()
var mend_scroll := ScrollContainer.new()
## A sale's confirmation, a step in the foot (guide 8.6): its words, [Keep][Sell] in place of Yours' buttons.
var confirm := HBoxContainer.new()
var confirm_text := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
## The confirmation's answers, [Keep][Sell]: dismiss left of the primary (FEAT.239).
var confirm_yes := small_button("Sell", HudStyle.SMALL_SIZE, &"primary")
var confirm_no := small_button("Keep")
var mend_pane := VBoxContainer.new()
var mend_rows := VBoxContainer.new()
## Mend's foot (SH6): Mend and Resize act on the picked row.
var mend_button := small_button("Mend", HudStyle.SMALL_SIZE, &"primary")
var resize_button := small_button("Resize")
## Mend and Resize in order (FEAT.435): the quote on the row, then this confirmation in the foot, then the receipt.
var mend_confirm := HBoxContainer.new()
var mend_confirm_text := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var mend_confirm_yes := small_button("Mend", HudStyle.SMALL_SIZE, &"primary")
var mend_confirm_no := small_button("Keep")
var _pending_repair: Dictionary = {}
var mend_receipt: ActionReceipt = add_receipt(["shop.mend", "shop.resize"])
var receipts_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The receipts beside Buy (Buy and Show) and beside Sell (Sell and Offer) (FEAT.433, TradeWindow.add_receipt()).
var buy_receipt: ActionReceipt = add_receipt(["shop.buy", "shop.show"])
var sell_receipt: ActionReceipt = add_receipt(["shop.sell", "shop.value"])
## How many pieces the last Buy and Sell asked for, to name a partial deal.
var _asked_pieces: Dictionary[String, int] = {}
## The keeper's last deal when the last Buy or Sell was asked: only a deal after it is that request's.
var _deal_at_ask: Dictionary = {}
## Per carried row: its selector -> {item, row (Yours' ListRow), tick, value (the offer's MoneyView), mend_row, verbs}.
var yours_controls: Dictionary = {}
## The picked row of Yours and of Mend, by selector ("" none).
var yours_picked: String = ""
var mend_picked: String = ""
var _chip_buttons: Array[Button] = []
var _pending_sale: Array = []
## While the stock is being built again, when setting a row collapsed is not the player's click.
var _rebuilding: bool = false
## The purse the stock's rows were last dimmed against, in copper (-1 unknown).
var _dimmed_for: int = -1
## The stock beside the details pane, and the stock's column (FIX.739): with less room than WIDE beside the room panel
## the details pane stands under the stock instead (guide 8.5) and the price is one column.
const WIDE: float = 720.0
## Yours' and Mend's columns (guide 9.2): the tick, the picture, the name expanding, then the condition and the price.
const YOURS_COLUMNS: Array[Dictionary] = [
	{"title": "", "width": 24.0, "align": HORIZONTAL_ALIGNMENT_LEFT},
	{"title": "", "width": 24.0, "align": HORIZONTAL_ALIGNMENT_LEFT},
	{"title": "Item", "width": 0.0, "align": HORIZONTAL_ALIGNMENT_LEFT},
	{"title": "Offered", "width": 96.0, "align": HORIZONTAL_ALIGNMENT_RIGHT},
]
const MEND_COLUMNS: Array[Dictionary] = [
	{"title": "", "width": 24.0, "align": HORIZONTAL_ALIGNMENT_LEFT},
	{"title": "Item", "width": 0.0, "align": HORIZONTAL_ALIGNMENT_LEFT},
	{"title": "Condition", "width": 96.0, "align": HORIZONTAL_ALIGNMENT_LEFT},
	{"title": "Mending", "width": 96.0, "align": HORIZONTAL_ALIGNMENT_RIGHT},
]
var listing := HBoxContainer.new()
var stock_column := VBoxContainer.new()
var narrowed: bool = false

func _init() -> void:
	super()
	name = "ShopWindow"
	# The head is never empty: "Shop" until a keeper is named (open_for()).
	title.text = "Shop"
	# A workspace that folds its details pane under the stock where it is narrow (guide 8.5), so it may narrow below
	# the class's least beside the room panel.
	WindowPlace.fit(self, &"workspace", true)
	# The purse in the head, right-aligned, coins only (SH5): it matters on every tab.
	purse.name = "PurseState"
	purse.mouse_filter = Control.MOUSE_FILTER_STOP
	purse_money.name = "Purse"
	purse_word.name = "PurseWord"
	for part: Control in [purse_word, purse, purse_money]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_row.add_child(part)
		head_row.move_child(part, close_button.get_index())
	tabs.name = "Tabs"
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.focus_mode = Control.FOCUS_NONE
	for id: String in TAB_IDS:
		tabs.add_tab({"sale": "For sale", "yours": "Yours", "mend": "Mend and resize"}[id])
	tabs.tab_changed.connect(func(index: int) -> void:
		if TAB_IDS[index] != tab:
			show_tab(TAB_IDS[index]))
	column.add_child(tabs)
	# For sale: one tools row (SH2: the search, Ask the keeper where it matches nothing, the keeper's chips), the stock
	# with its details pane, the price under one head (SH1). The panes fill the window's one height (SH4).
	sale_pane.add_theme_constant_override("separation", HudStyle.GAP)
	sale_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(sale_pane)
	filters.name = "Tools"
	filters.add_theme_constant_override("separation", HudStyle.GAP)
	sale_pane.add_child(filters)
	narrow.name = "Search"
	narrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	narrow.text_changed.connect(func(_text: String) -> void: rebuild_stock())
	narrow.text_submitted.connect(func(_text: String) -> void:
		if ask_button.visible and not ask_button.disabled:
			ask_keeper())
	filters.add_child(narrow)
	ask_button.name = "AskButton"
	ask_button.visible = false
	ask_button.pressed.connect(ask_keeper)
	filters.add_child(ask_button)
	chips.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	filters.add_child(chips)
	chips_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	chips_row.visible = false
	sale_pane.add_child(chips_row)
	add_chip("All", "")
	add_menu_chip("Worn on", _worn_filters())
	add_menu_chip("Weapons", _prefixed("weapons that ", WEAPON_KINDS))
	add_menu_chip("Wielded", _prefixed("wielded ", WIELDED))
	add_chip("Edible", "edible")
	add_chip("Containers", "containers")
	listing.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	listing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sale_pane.add_child(listing)
	stock_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stock_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	listing.add_child(stock_column)
	stock.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Column 4 holds the "≤" of a price ceiling, before the coins, and the price as words in its metadata (for reading and
	# the tests); the price shows in three coin cells under one head, "Price", each as wide as its widest figure and its
	# coin, so that prices line up down the list and the name gets the room (SH1).
	for i: int in range(STOCK_COLUMNS):
		stock.set_column_title(i, ["No.", "Item", "Count", "Condition", "", "", "", "Price"][i])
		stock.set_column_expand(i, i == 1)
		stock.set_column_custom_minimum_width(i, [44, 160, 48, 104, 0, 0, 0, 48][i])
		stock.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_RIGHT if i in [2, 4, 5, 6, 7] else HORIZONTAL_ALIGNMENT_LEFT)
	stock.item_selected.connect(on_stock_selected)
	stock.item_collapsed.connect(on_stock_collapsed)
	stock.item_activated.connect(func() -> void:
		if not buy_button.disabled:
			buy_chosen())
	stock_column.add_child(stock)
	empty_line.name = "EmptyLine"
	empty_line.visible = false
	stock_column.add_child(empty_line)
	long_note.visible = false
	stock_column.add_child(long_note)
	show_box.name = "Details"
	show_box.add_theme_constant_override("separation", HudStyle.GAP)
	show_box.custom_minimum_size.x = 240.0
	show_box.visible = false
	show_pane.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	show_box.add_child(show_pane)
	show_button.name = "ShowButton"
	show_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	show_button.pressed.connect(show_chosen)
	show_box.add_child(show_button)
	listing.add_child(show_box)
	buy_button.name = "BuyButton"
	buy_button.pressed.connect(buy_chosen)
	count.name = "BuyCount"
	count.min_value = 1
	count.max_value = MOST_AT_ONCE
	count.value = 1
	count.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	count.get_line_edit().add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(count)
	HudStyle.keep_keys_away(count.get_line_edit())
	count.value_changed.connect(func(_value: float) -> void: update_buttons())
	HudStyle.set_role(buy_button, &"primary")
	buy_total.name = "BuyTotal"
	# Yours (SH6): ListRows with a tick; Offer and Sell in the foot.
	yours_pane.add_theme_constant_override("separation", HudStyle.GAP)
	yours_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	yours_pane.visible = false
	column.add_child(yours_pane)
	yours_pane.add_child(HudStyle.list_head(YOURS_COLUMNS))
	yours_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	yours_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	yours_rows.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	yours_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yours_scroll.add_child(yours_rows)
	yours_pane.add_child(yours_scroll)
	offer_button.name = "OfferButton"
	offer_button.pressed.connect(func() -> void: offer(yours_picked))
	sell_ticked.name = "SellTickedButton"
	sell_ticked.pressed.connect(sell_rows_ticked)
	sell_quote.name = "SellQuote"
	sell_quote.visible = false
	confirm.name = "SellConfirm"
	confirm.add_theme_constant_override("separation", HudStyle.GAP)
	confirm.visible = false
	confirm.add_child(confirm_text)
	confirm_yes.pressed.connect(func() -> void:
		confirm.visible = false
		sell(_pending_sale, true))
	confirm_no.pressed.connect(func() -> void:
		confirm.visible = false
		_pending_sale = []
		update_buttons())
	confirm.add_child(confirm_no)
	confirm.add_child(confirm_yes)
	# Mend and resize (SH6): ListRows; Mend and Resize in the foot for the picked row.
	mend_pane.add_theme_constant_override("separation", HudStyle.GAP)
	mend_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mend_pane.visible = false
	column.add_child(mend_pane)
	mend_pane.add_child(HudStyle.list_head(MEND_COLUMNS))
	mend_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mend_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mend_rows.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	mend_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mend_scroll.add_child(mend_rows)
	mend_pane.add_child(mend_scroll)
	receipts_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mend_pane.add_child(receipts_label)
	mend_button.name = "MendButton"
	mend_button.pressed.connect(func() -> void: repair("mend", mend_picked))
	resize_button.name = "ResizeButton"
	resize_button.pressed.connect(func() -> void: repair("resize", mend_picked))
	mend_confirm.name = "MendConfirm"
	mend_confirm.add_theme_constant_override("separation", HudStyle.GAP)
	mend_confirm.visible = false
	mend_confirm.add_child(mend_confirm_text)
	mend_confirm_no.pressed.connect(func() -> void:
		mend_confirm.visible = false
		_pending_repair = {}
		update_buttons())
	mend_confirm_yes.pressed.connect(func() -> void: repair(str(_pending_repair.get("verb", "")), str(_pending_repair.get("target", "")), true))
	mend_confirm.add_child(mend_confirm_no)
	mend_confirm.add_child(mend_confirm_yes)
	words_reserved = true
	# One foot for the three tabs (SH3, guide 8.1): the receipts left; each tab's own buttons right, the primary
	# rightmost; a confirmation swaps in for its tab's buttons (guide 8.6).
	add_footer([buy_button] as Array[Button], [buy_receipt, sell_receipt, mend_receipt] as Array[Control])
	for part: Control in [count, buy_total, confirm, sell_quote, offer_button, sell_ticked, mend_confirm, resize_button, mend_button]:
		foot.add_child(part)
		foot.move_child(part, buy_button.get_index())
	foot.move_child(buy_button, foot.get_child_count() - 1)
	# The purse's slot shows from the start: a dash until the purse is known (SH5).
	update_purse()
	show_tab_buttons()

## Fits the window to the room beside the room panel (FIX.739, WindowPlace.place()); its width is its class's
## (WindowPlace.fit(), workspace, folding). One height whatever the tab (SH4: the class's share of the room; the panes fill it and
## scroll inside), and with less room than WIDE the narrow layout: the details pane under the stock (guide 8.5), the
## chips on their own row and the price in one column.
func fit_room(room: Vector2) -> void:
	custom_minimum_size.y = roundf(room.y * float(WindowPlace.CLASSES[&"workspace"]["tall"])) if room.y > 0.0 else 0.0
	var narrow_now: bool = room.x < WIDE
	if narrow_now == narrowed:
		return
	narrowed = narrow_now
	show_box.get_parent().remove_child(show_box)
	(stock_column if narrowed else listing).add_child(show_box)
	chips.get_parent().remove_child(chips)
	(chips_row if narrowed else filters).add_child(chips)
	chips_row.visible = narrowed
	show_box.custom_minimum_size.x = 0.0 if narrowed else 240.0
	set_price_columns()
	rebuild_stock()

## The stock's price columns: wide, the ceiling's mark then gold, silver and copper under one head, "Price", each as
## wide as its widest figure and its coin (SH1); narrow, the whole price in one right-aligned column, the coin columns
## folded away (FEAT.435).
func set_price_columns(widths: Array[int] = [0, 0, 0], ceiling: bool = false) -> void:
	stock.set_column_title(4, "Price" if narrowed else "")
	stock.set_column_custom_minimum_width(4, 96 if narrowed else (16 if ceiling else 0))
	for k: int in range(3):
		stock.set_column_title(5 + k, "Price" if not narrowed and k == 2 else "")
		var least: int = 40 if k == 2 else 0
		stock.set_column_custom_minimum_width(5 + k, 0 if narrowed else maxi(widths[k], least))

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

## Shown by any path (open_for() or a plain show()): the head, the purse and the foot as they stand, the stock or its
## empty-state line (TradeWindow.on_shown()).
func on_shown() -> void:
	refresh()
	say_support()

func open_for(who: String, shop_trade: String = "", shop_mends: bool = false) -> void:
	keeper = who
	opening_read_done = false
	trade = shop_trade
	mends = shop_mends
	query = ""
	expanded.clear()
	chosen = {}
	show_text = ""
	show_texts.clear()
	show_box.visible = false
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

## Asks the keeper for the words typed in the search (SH2): MUME's `list <words>`; the search is cleared, as the
## keeper's answer is the list now (its query named under the stock).
func ask_keeper() -> String:
	var wanted: String = search_words(narrow.text)
	narrow.set_block_signals(true)
	narrow.text = ""
	narrow.set_block_signals(false)
	return list_by(wanted)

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
	prices.clear()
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
				rule.set_custom_color(i, HudStyle.ink(null, &"text_dim"))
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
	show_details()
	fit_price_columns()
	var answer: Dictionary = state.lists.get(query, {}) if state != null else {}
	ActionReceipt.show_empty(stock, empty_line, stock.get_root().get_child_count() == 0, empty_words(answer))
	long_note.visible = not answer.is_empty() and not bool(answer.get("complete", true))
	long_note.text = "MUME's list was long and is not all here: narrow it with a chip"
	if not query.is_empty() and not long_note.visible:
		long_note.visible = true
		long_note.text = "The keeper's list for \"%s\" · All lists everything" % query
	update_buttons()

## Why the stock shows no row, naming the way out (guide 8.8).
func empty_words(answer: Dictionary) -> String:
	if answer.is_empty():
		if state != null and state.supported and (state.lists.is_empty() or pending()):
			return "Asking the keeper…"
		return "Nothing listed yet · type what you want and press Enter to ask the keeper"
	var typed: String = narrow.text.strip_edges()
	if not typed.is_empty():
		return "Nothing listed matches \"%s\" · Enter asks the keeper" % typed
	if not query.is_empty():
		return "The keeper has nothing for \"%s\" · All lists everything" % query
	return "The keeper has nothing for sale"

## Each coin column as wide as its widest figure plus its coin (SH1), from the prices listed.
func fit_price_columns() -> void:
	var widest: Array[int] = [0, 0, 0]
	var ceiling: bool = false
	var font: Font = stock.get_theme_font(&"font")
	var size: int = stock.get_theme_font_size(&"font_size")
	for key: Vector2i in prices:
		var price: Array = prices[key]
		if int(price[0]) < 0:
			continue
		ceiling = ceiling or not bool(price[1])
		for part: Dictionary in TradeState.coin_parts(int(price[0])):
			var k: int = ["gold", "silver", "copper"].find(str(part["coin"]))
			var wide: float = font.get_string_size(str(part["count"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if font != null else 8.0
			widest[k] = maxi(widest[k], ceili(wide) + MoneyView.COIN_PX + HudStyle.GAP * 2)
	set_price_columns(widest, ceiling)

func fill(item: TreeItem, number: String, name_text: String, count_text: String, condition: String, price: String,
		artwork_name: String = "", price_copper: int = -1, price_exact: bool = false) -> void:
	for i: int in range(4):
		item.set_text(i, [number, name_text, count_text, condition][i])
		item.set_custom_color(i, HudStyle.ink(null, &"text_dim") if i == 3 else HudStyle.ink(null, &"text"))
	item.set_text_alignment(2, HORIZONTAL_ALIGNMENT_RIGHT)
	item.set_icon(1, picture_of(name_text if artwork_name.is_empty() else artwork_name))
	item.set_icon_max_width(1, 24)
	# The price as words (price_of()); column 4 shows only the "≤" of a ceiling, so that the coins line up.
	item.set_metadata(4, price)
	item.set_custom_color(4, HudStyle.ink(null, &"text"))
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
			item.set_custom_color(column, HudStyle.ink(null, &"text"))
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

## An item's picture for a row (28 px rows carry a picture, guide 9.3); an empty one of the same size where none is known.
func item_picture(item_name: String) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = "ItemPicture"
	picture.texture = picture_of(item_name)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(24, 24)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture

## A row the purse cannot pay: only its price is dimmed, the coins with it, so that the list does not look disabled (FIX.456).
static func dim(item: TreeItem) -> void:
	var dimmed := dimmed_ink()
	for i: int in range(4, STOCK_COLUMNS):
		item.set_custom_color(i, dimmed)
		item.set_icon_modulate(i, dimmed)

## The colour of a price the purse cannot pay: the palette's text_dim, faded further.
static func dimmed_ink() -> Color:
	return Color(HudStyle.ink(null, &"text_dim"), 0.6)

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
	show_details()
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
	shown_for(int(chosen.get("number", -1)), text)
	buy_receipt.done("Show: done.")

## What the keeper said when showing stock `number`, kept for the details pane (SH3).
func shown_for(number: int, text: String) -> void:
	show_text = text
	if number >= 0:
		show_texts[number] = text
	show_details()

## The details pane of the chosen row (SH3): what the keeper last said of it, else a dim line; Ask to see under it.
func show_details() -> void:
	show_box.visible = not chosen.is_empty()
	if chosen.is_empty():
		return
	var said: String = show_texts.get(int(chosen.get("number", -1)), "")
	show_pane.text = said if not said.is_empty() else "Not seen yet"
	HudStyle.tint(show_pane, &"text" if not said.is_empty() else &"text_dim")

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
	shown_for(int(chosen.get("number", -1)), "\n".join(PackedStringArray(lines)) if lines is Array else str(lines))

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
		yours_rows.add_child(HudStyle.text("Nothing carried that this shop would buy" if feature != null
			and feature.inventory_known() else "Asking what you carry…", HudStyle.SMALL_SIZE, &"text_dim"))
	var found: bool = false
	for at: int in items.size():
		var item: Dictionary = items[at]
		var target: String = item["target"]
		var tick := CheckBox.new()
		tick.name = "Tick"
		HudStyle.keep_keys_away(tick)
		tick.toggled.connect(func(_on: bool) -> void: update_buttons())
		# Only the money MMapper read out of the keeper's answer stands here, as coins; the keeper's words are in the
		# keeper's line, whole (FIX.363). Nothing where no amount was read.
		var value := MoneyView.new()
		value.name = "OfferMoney"
		value.tone = HudStyle.ink(null, &"text_dim")
		value.set_copper(offer_copper(target))
		value.visible = offer_copper(target) >= 0
		var row := ListRow.new([tick, item_picture(str(item["name"])), "%s%s" % [item["name"],
			(" ×%d" % int(item["count"])) if int(item["count"]) > 1 else ""], value], YOURS_COLUMNS)
		row.name = "Yours_%d" % at
		row.index = at
		row.custom_minimum_size.y = HudStyle.LIST_ROW_PICTURE
		row.set_picked(target == yours_picked)
		found = found or target == yours_picked
		row.picked.connect(func(_row: ListRow) -> void: pick_yours(target))
		row.activated.connect(func(_row: ListRow) -> void:
			pick_yours(target)
			offer(target))
		yours_rows.add_child(row)
		yours_controls[target] = {"tick": tick, "value": value, "row": row, "item": item}
	if not found:
		yours_picked = ""
	update_buttons()

## Picks the Yours row of `target`: Offer asks its price, and Sell sells it while nothing is ticked (SH6).
func pick_yours(target: String) -> void:
	yours_picked = target
	for key: String in yours_controls:
		if yours_controls[key].has("row"):
			(yours_controls[key]["row"] as ListRow).set_picked(key == target)
	update_buttons()

## Picks the Mend row of `target`: Mend and Resize act on it (SH6).
func pick_mend(target: String) -> void:
	mend_picked = target
	for key: String in yours_controls:
		if yours_controls[key].has("mend_row"):
			(yours_controls[key]["mend_row"] as ListRow).set_picked(key == target)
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

## Sell: the ticked rows, else the picked one (SH6).
func sell_rows_ticked() -> void:
	sell(rows_to_sell())

## The items Sell would sell: the ticked rows, else the picked row, else none.
func rows_to_sell() -> Array:
	var items: Array = []
	for target: String in yours_controls:
		var controls: Dictionary = yours_controls[target]
		if controls.has("tick") and (controls["tick"] as CheckBox).button_pressed:
			items.append(controls["item"])
	if items.is_empty() and yours_controls.has(yours_picked) and yours_controls[yours_picked].has("tick"):
		items.append(yours_controls[yours_picked]["item"])
	return items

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
		update_buttons()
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
		controls.erase("mend_row")
		controls.erase("verbs")
		if not controls.has("tick"):
			yours_controls.erase(target)
	if not mends or feature == null:
		return
	var listed: int = 0
	var found: bool = false
	for item: Dictionary in feature.carried():
		var verbs: Array[String] = repair_verbs(item, category_of(item), trade, mends, mend_copper(str(item["target"])) >= 0)
		if verbs.is_empty():
			continue
		var target: String = item["target"]
		var quote := MoneyView.new()
		quote.name = "MendQuote"
		quote.tone = HudStyle.ink(null, &"text_dim")
		quote.set_copper(mend_copper(target))
		quote.visible = mend_copper(target) >= 0
		var row := ListRow.new([item_picture(str(item["name"])), str(item["name"]), str(item.get("condition", "")), quote],
			MEND_COLUMNS)
		row.name = "Mend_%d" % listed
		row.index = listed
		row.custom_minimum_size.y = HudStyle.LIST_ROW_PICTURE
		(row.cells()[1] as Label).name = "ItemName"
		(row.cells()[2] as Label).name = "ItemCondition"
		HudStyle.tint(row.cells()[2], &"text_dim")
		row.set_picked(target == mend_picked)
		found = found or target == mend_picked
		row.picked.connect(func(_row: ListRow) -> void: pick_mend(target))
		row.activated.connect(func(_row: ListRow) -> void:
			pick_mend(target)
			repair(verbs[0], target))
		mend_rows.add_child(row)
		listed += 1
		var controls: Dictionary = yours_controls.get(target, {"item": item})
		controls["mend_row"] = row
		controls["verbs"] = verbs
		yours_controls[target] = controls
	if not found:
		mend_picked = ""
	if listed == 0:
		mend_rows.add_child(HudStyle.text("Asking what you carry…" if not feature.inventory_known()
			else "Nothing carried that this keeper could mend or resize", HudStyle.SMALL_SIZE, &"text_dim"))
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
		update_buttons()
		return ""
	mend_confirm.visible = false
	_pending_repair = {}
	return ask("shop." + verb, {"item": target})

## What the keeper quoted for the ticked items, by Sell: the sum where every ticked one has an Offer's answer, else
## how many of them do (FEAT.435).
func ticked_quote() -> Dictionary:
	var pieces: int = 0
	var known: int = 0
	var copper: int = 0
	for target: String in yours_controls:
		var controls: Dictionary = yours_controls[target]
		if not controls.has("tick") or not controls["item"] in rows_to_sell():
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
		say("The shop is closed: buying and selling wait until it opens.", HudStyle.ink(null, &"warning"))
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
	# The purse's state (SH5): nothing while fresh, a `partial` dot while in doubt, its age as the tooltip.
	purse.text = "" if freshness in ["fresh", "never"] else "●"
	purse.tooltip_text = {"aging": "Purse · read a while ago", "stale": "Purse · in doubt since a deal"}.get(freshness, "")
	purse.visible = not purse.text.is_empty()
	purse_money.tone = HudStyle.ink(null, &"text") if freshness == "fresh" else HudStyle.ink(null, &"text_dim")
	purse_money.tooltip_text = "Purse" + {"aging": " · read a while ago", "stale": " · in doubt since a deal"}.get(freshness, "")
	if purse_money.copper != copper or purse_money.tone != purse_money.get_meta("shown_tone", Color()):
		purse_money.set_copper(copper)
		purse_money.set_meta("shown_tone", purse_money.tone)
	# The rows are dimmed against the purse: a purse MUME stated since they were drawn dims them anew.
	if copper != _dimmed_for and visible:
		rebuild_stock()

## The purse as one line of text, "Purse 4g 17s (stale)", for the tests and for anything that wants words.
func purse_words() -> String:
	var freshness: String = feature.purse_state() if feature != null else "never"
	return "Purse %s%s" % [TradeState.money(purse_money.copper), {"aging": " ·", "stale": " (stale)"}.get(freshness, "")]

func purse_copper() -> int:
	return int(feature.purse_copper()) if feature != null else -1

func update_buttons() -> void:
	var open_shop: bool = state == null or not state.closed
	# Ask to see is MMapper's shop.show where it runs it, else a quiet `show <number>` read of this client's own.
	show_button.disabled = chosen.is_empty() or state == null or not (state.offers("shop.show") or feature != null) or pending()
	enable(buy_button, "shop.buy", not chosen.is_empty() and open_shop)
	var many: int = int(count.value) if int(chosen.get("piece", -1)) < 0 else 1
	var price: Array = prices.get(Vector2i(int(chosen.get("number", -99)), int(chosen.get("piece", -1))), [-1, false])
	var each: int = int(price[0])
	# Named for its outcome (guide 5.5): "Buy 3", the total beside it.
	buy_button.text = "Buy %d" % many if not chosen.is_empty() else "Buy"
	# The total always stands beside the count on For sale, a dash until a row with a price is picked (FIX.857 point 1:
	# a foot with a count and no total read as no total at all).
	buy_total.text = ("= %s" if bool(price[1]) else "≈ %s") % TradeState.money(each * many) if each >= 0 else "= —"
	# FIX.776 SH1: a total past the purse is said in warning.
	var past_purse: bool = each >= 0 and purse_copper() >= 0 and each * many > purse_copper()
	HudStyle.tint(buy_total, &"warning" if past_purse else &"text_dim")
	count.editable = int(chosen.get("piece", -1)) < 0
	for target: String in yours_controls:
		var controls: Dictionary = yours_controls[target]
		if controls.has("tick"):
			(controls["tick"] as CheckBox).disabled = state != null and not state.supported
	var to_sell: Array = rows_to_sell()
	enable(sell_ticked, "shop.sell", not to_sell.is_empty() and open_shop)
	enable(offer_button, "shop.value", not yours_picked.is_empty() and open_shop)
	var quoted: Dictionary = ticked_quote()
	var pieces: int = int(quoted["pieces"])
	var all_known: bool = pieces > 0 and int(quoted["known"]) == pieces
	sell_ticked.text = ("Sell %d · %s" % [pieces, TradeState.money(int(quoted["copper"]))] if all_known
		else "Sell %d" % pieces) if pieces > 0 else "Sell"
	sell_quote.visible = int(quoted["known"]) > 0 and not all_known
	sell_quote.text = "offered %s for %d of %d" % [TradeState.money(int(quoted["copper"])), int(quoted["known"]), pieces]
	var verbs: Array = (yours_controls.get(mend_picked, {}) as Dictionary).get("verbs", [])
	enable(mend_button, "shop.mend", "mend" in verbs and open_shop)
	enable(resize_button, "shop.resize", "resize" in verbs and open_shop)
	ask_button.disabled = state != null and not state.offers("shop.list")
	mend_confirm_yes.disabled = state != null and (state.closed or not state.offers("shop." + str(_pending_repair.get("verb", "mend"))))
	for chip: Button in _chip_buttons:
		chip.disabled = state != null and not state.offers("shop.list")
		chip.tooltip_text = NO_TRADE if state != null and not state.supported else ""
	show_tab_buttons()

## Each tab's own buttons in the foot, the others hidden; a confirmation in place of its tab's buttons (guide 8.6).
func show_tab_buttons() -> void:
	var sale: bool = tab == "sale"
	var yours: bool = tab == "yours" and not confirm.visible
	var mend: bool = tab == "mend" and not mend_confirm.visible
	# A tab's buttons always stand in its foot (off, with the reason, while they cannot ask: TradeWindow.enable()).
	buy_button.visible = sale
	count.visible = sale
	buy_total.visible = sale
	confirm.visible = confirm.visible and tab == "yours"
	offer_button.visible = yours
	sell_ticked.visible = yours
	sell_quote.visible = sell_quote.visible and yours
	mend_confirm.visible = mend_confirm.visible and tab == "mend"
	mend_button.visible = mend
	resize_button.visible = mend
	ask_button.visible = sale and not search_words(narrow.text).is_empty() and shown_rows().is_empty()
	ask_button.text = "Ask the keeper for \"%s\"" % search_words(narrow.text) if ask_button.visible else "Ask the keeper"
	narrow.editable = true
