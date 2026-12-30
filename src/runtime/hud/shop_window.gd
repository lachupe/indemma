extends "res://src/runtime/hud/trade_window.gd"


const ItemCondition = preload("res://src/runtime/hud/item_condition.gd")
const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")
const WORN_ON: PackedStringArray = ["arms", "back", "body", "feet", "finger", "hands", "head", "legs", "wrist"]
const WORN_OTHER: PackedStringArray = ["about body", "across back", "as belt"]
const WEAPON_KINDS: PackedStringArray = ["slash", "pierce", "crush", "cleave"]
const WIELDED: PackedStringArray = ["with one hand", "with two hands", "dual"]
const MOST_AT_ONCE: int = 20

var classifier: ItemClassifier = SessionReaders.bare_classifier()
var item_stats: ItemStats = null
var item_database: ItemDatabase = null

var feature: Node = null
var keeper: String = ""
var trade: String = ""
var mends: bool = false
var query: String = ""
var expanded: Dictionary = {}
var chosen: Dictionary = {}
var show_texts: Dictionary[int, String] = {}
var visit: int = 0
const STOCK_COLUMNS: int = 8
var tab: String = "sale"
var opening_read_done: bool = false

var narrow := search_field("Find an item…")
var ask_button := small_button("Ask the keeper")
var chips := HBoxContainer.new()
const TAB_IDS: PackedStringArray = ["sale", "yours", "mend"]
var tabs := TabBar.new()
var sale_pane := VBoxContainer.new()
var stock := table(STOCK_COLUMNS)
var long_note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var empty_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var show_box := VBoxContainer.new()
var show_content := VBoxContainer.new()
var show_info := VBoxContainer.new()
var show_keeper_head := HudStyle.text("KEEPER'S DESCRIPTION", HudStyle.TINY_SIZE, &"text_dim")
var show_pane := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var show_scroll: ScrollContainer = HudStyle.scroll_body(show_content)
var show_button := small_button("Show me")
var buy_button := small_button("Buy")
var buy_total := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var prices: Dictionary[Vector2i, Array] = {}
var chips_row := HBoxContainer.new()
var filters := HBoxContainer.new()
var count := SpinBox.new()
var purse := HudStyle.text("", HudStyle.SMALL_SIZE, &"partial")
var purse_money := MoneyView.new()
var purse_word := HudStyle.text("Purse", HudStyle.SMALL_SIZE, &"text_dim")
var yours_pane := VBoxContainer.new()
var yours_rows := VBoxContainer.new()
var offer_button := small_button("Offer")
var sell_ticked := small_button("Sell", HudStyle.SMALL_SIZE, &"primary")
var sell_quote := HudStyle.text("", HudStyle.SMALL_SIZE, &"accent")
var yours_scroll := ScrollContainer.new()
var mend_scroll := ScrollContainer.new()
var confirm := HBoxContainer.new()
var confirm_text := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var confirm_yes := small_button("Sell", HudStyle.SMALL_SIZE, &"primary")
var confirm_no := small_button("Keep")
var mend_pane := VBoxContainer.new()
var mend_rows := VBoxContainer.new()
var mend_button := small_button("Mend", HudStyle.SMALL_SIZE, &"primary")
var resize_button := small_button("Resize")
var mend_confirm := HBoxContainer.new()
var mend_confirm_text := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var mend_confirm_yes := small_button("Mend", HudStyle.SMALL_SIZE, &"primary")
var mend_confirm_no := small_button("Keep")
var _pending_repair: Dictionary = {}
var mend_receipt: ActionReceipt = add_receipt(["shop.mend", "shop.resize"])
var receipts_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var receipts_scroll: ScrollContainer = HudStyle.scroll_body(receipts_label)
var buy_receipt: ActionReceipt = add_receipt(["shop.buy", "shop.show"])
var sell_receipt: ActionReceipt = add_receipt(["shop.sell", "shop.value"])
var _deal_at_ask: Dictionary = {}
var _showing: bool = false
var yours_controls: Dictionary = {}
var mend_picked: String = ""
var _chip_buttons: Array[Button] = []
var _pending_sale: Array = []
var _asking_count: int = 0
const BUY_AGAIN_WORDS: String = "No clear answer. MUME may have done it. This may buy a second one."
var _rebuilding: bool = false
var _dimmed_for: int = -1
const WIDE: float = 720.0
const SELL_LETTERS: int = 32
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
	title.text = "Shop"
	WindowPlace.fit(self, &"workspace", true)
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
	stock.custom_minimum_size.y = HudStyle.LIST_ROW * WindowPlace.LEAST_ROWS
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
	var show_card := PanelContainer.new()
	show_card.name = "DetailsCard"
	show_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 10.0, true))
	show_card.custom_minimum_size.x = 290.0
	show_card.visible = false
	show_box.name = "Details"
	show_box.add_theme_constant_override("separation", HudStyle.GAP)
	show_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	show_box.visible = false
	show_box.visibility_changed.connect(func() -> void: show_card.visible = show_box.visible)
	show_content.name = "DetailContent"
	show_content.add_theme_constant_override("separation", HudStyle.GAP)
	show_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	show_info.name = "ItemInfo"
	show_info.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	show_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	show_content.add_child(show_info)
	show_content.add_child(HudStyle.rule())
	show_content.add_child(show_keeper_head)
	show_pane.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	show_content.add_child(show_pane)
	show_box.add_child(show_scroll)
	show_button.name = "ShowButton"
	show_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	show_button.pressed.connect(show_chosen)
	show_box.add_child(show_button)
	show_card.add_child(show_box)
	listing.add_child(show_card)
	visibility_changed.connect(func() -> void:
		if not visible:
			clear_show_info())
	buy_receipt.settled.connect(func() -> void:
		_showing = false
		update_buttons())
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
	count.value_changed.connect(func(_value: float) -> void:
		_asking_count = 0
		update_buttons())
	HudStyle.set_role(buy_button, &"primary")
	buy_total.name = "BuyTotal"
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
	offer_button.pressed.connect(offer_selected)
	sell_ticked.name = "SellTickedButton"
	sell_ticked.pressed.connect(func() -> void: sell(rows_to_sell()))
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
	mend_pane.add_theme_constant_override("separation", HudStyle.GAP)
	mend_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mend_pane.visible = false
	column.add_child(mend_pane)
	mend_pane.add_child(HudStyle.list_head(MEND_COLUMNS))
	mend_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mend_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mend_scroll.custom_minimum_size.y = HudStyle.LIST_ROW * WindowPlace.LEAST_ROWS
	mend_rows.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	mend_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mend_scroll.add_child(mend_rows)
	mend_pane.add_child(mend_scroll)
	receipts_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	receipts_scroll.hide()
	mend_pane.add_child(receipts_scroll)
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
	add_footer([buy_button] as Array[Button], [buy_receipt, sell_receipt, mend_receipt] as Array[Control])
	for part: Control in [count, buy_total, confirm, sell_quote, offer_button, sell_ticked, mend_confirm, resize_button, mend_button]:
		foot.add_child(part)
		foot.move_child(part, buy_button.get_index())
	foot.move_child(buy_button, foot.get_child_count() - 1)
	update_purse()
	show_tab_buttons()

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
	visit += 1
	_showing = false
	show_texts.clear()
	show_box.visible = false
	narrow.text = ""
	confirm.visible = false
	_pending_sale = []
	reset_footer()
	if state != null and state.buy_unclear({}):
		buy_receipt.unclear(BUY_AGAIN_WORDS)
	title.text = who if not who.is_empty() else "Shop"
	tabs.set_tab_hidden(TAB_IDS.find("mend"), not mends)
	visible = true
	show_tab("sale")
	say_support()

static func search_words(typed: String) -> String:
	var words: String = typed.strip_edges()
	if words.to_lower() == "list":
		return ""
	if words.to_lower().begins_with("list "):
		return words.substr(5).strip_edges()
	return words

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
	sale_pane.visible = id == "sale"
	yours_pane.visible = id == "yours"
	mend_pane.visible = id == "mend"
	refresh()

func refresh() -> void:
	rebuild_stock()
	refresh_carried()
	update_purse()

func refresh_carried() -> void:
	confirm.visible = false
	_pending_sale = []
	mend_confirm.visible = false
	_pending_repair = {}
	rebuild_yours()
	rebuild_mend()
	update_buttons()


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
				waiting.set_text(1, pieces_words(number))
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
		chosen = {}
	show_details()
	fit_price_columns()
	var answer: Dictionary = state.lists.get(query, {}) if state != null else {}
	show_answer_state()
	long_note.visible = not answer.is_empty() and not bool(answer.get("complete", true))
	long_note.text = "MUME's list was long and is not all here: narrow it with a chip"
	if not query.is_empty() and not long_note.visible:
		long_note.visible = true
		long_note.text = "The keeper's list for \"%s\" · All lists everything" % query
	update_buttons()

func show_answer_state() -> void:
	var root: TreeItem = stock.get_root()
	if root == null:
		return
	for item: TreeItem in root.get_children():
		var first: TreeItem = item.get_first_child()
		if first != null and int(first.get_metadata(0)["piece"]) == -2:
			first.set_text(1, pieces_words(int(item.get_metadata(0)["number"])))
	var answer: Dictionary = state.lists.get(query, {}) if state != null else {}
	ActionReceipt.show_empty(stock, empty_line, root.get_child_count() == 0, empty_words(answer))

func pieces_words(number: int) -> String:
	if not expanded.has(number) or (awaiting("shop.pieces") and int(asked["shop.pieces"]["args"]["number"]) == number):
		return "…"
	return "no pieces came · close and open to ask again"

func empty_words(answer: Dictionary) -> String:
	if answer.is_empty():
		return list_words("shop.list", "Nothing listed yet · type what you want and press Enter to ask the keeper",
			"Asking the keeper…", "The keeper gave no list", "No list from the keeper")
	var typed: String = narrow.text.strip_edges()
	if not typed.is_empty():
		return "Nothing listed matches \"%s\" · Enter asks the keeper" % typed
	if not query.is_empty():
		return "The keeper has nothing for \"%s\" · All lists everything" % query
	return "The keeper has nothing for sale"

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
		item.set_text(5, price)
		item.set_text_alignment(5, HORIZONTAL_ALIGNMENT_RIGHT)

static func price_of(item: TreeItem) -> String:
	return str(item.get_metadata(4)) if item.get_metadata(4) != null else ""

func picture_of(item_name: String) -> Texture2D:
	return classifier.item_texture(item_name, str(classifier.classify(item_name).get("icon", "")))

func item_picture(item_name: String) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = "ItemPicture"
	picture.texture = picture_of(item_name)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(24, 24)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture

static func dim(item: TreeItem) -> void:
	var dimmed := dimmed_ink()
	for i: int in range(4, STOCK_COLUMNS):
		item.set_custom_color(i, dimmed)
		item.set_icon_modulate(i, dimmed)

static func dimmed_ink() -> Color:
	return Color(HudStyle.ink(null, &"text_dim"), 0.6)

static func condition_words(row: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in ["condition", "age"]:
		if not str(row.get(key, "")).is_empty():
			parts.append(str(row[key]))
	return ", ".join(parts)

static func price_words(row: Dictionary) -> String:
	var copper: int = int(row.get("price_copper", -1))
	if copper >= 0:
		return ("" if bool(row.get("price_exact", false)) else "≤ ") + TradeState.money(copper)
	return str(row.get("price_text", ""))

func on_stock_selected() -> void:
	var item: TreeItem = stock.get_selected()
	var meta: Variant = item.get_metadata(0) if item != null else null
	_asking_count = 0
	chosen = meta if meta is Dictionary and int(meta.get("piece", -1)) >= -1 else {}
	show_details()
	if state != null and not chosen.is_empty() and state.buy_unclear(chosen_piece()) and not buy_receipt.is_pending():
		buy_receipt.unclear(BUY_AGAIN_WORDS)
	update_buttons()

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

func choose(number: int, piece: int = -1) -> void:
	var item: TreeItem = stock_item(number, piece)
	if item != null:
		item.select(0)
		on_stock_selected()

func chosen_piece() -> Dictionary:
	var number: int = int(chosen["number"])
	var args: Dictionary = {"number": number}
	var piece: int = int(chosen.get("piece", -1))
	if piece >= 0:
		var known: Array = state.pieces.get(number, [])
		if piece < known.size() and (known[piece] as Dictionary).has("number"):
			args["number"] = int(known[piece]["number"])
		else:
			args["piece"] = piece + 1
	return args

func buy_chosen() -> String:
	if chosen.is_empty():
		return ""
	var args: Dictionary = chosen_piece()
	if int(chosen.get("piece", -1)) < 0 and int(count.value) > 1:
		args["count"] = int(count.value)
		if _asking_count != int(count.value):
			_asking_count = int(count.value)
			update_buttons()
			return ""
	_asking_count = 0
	_deal_at_ask = state.last_deal if state != null else {}
	return ask("shop.buy", args)

func show_number() -> int:
	if chosen.is_empty():
		return -1
	var number: int = int(chosen["number"])
	var piece: int = int(chosen.get("piece", -1))
	if piece >= 0 and state != null:
		var known: Array = state.pieces.get(number, [])
		if piece < known.size() and (known[piece] as Dictionary).has("number"):
			number = int(known[piece]["number"])
	return number

func show_chosen() -> String:
	var number: int = show_number()
	if number < 0 or _showing or pending("shop.show"):
		return ""
	if feature != null and feature.can_show_quietly():
		_showing = true
		if feature.show_item(number, show_reply.bind(number, visit)):
			if _showing and not pending("shop.buy"):
				buy_receipt.pending("Show: asked the keeper…")
			update_buttons()
			return "quiet"
		_showing = false
	return ask("shop.show", {"number": number})

func show_reply(text: String, number: int, requested_visit: int) -> void:
	if visit != requested_visit:
		return
	_showing = false
	if not visible:
		return
	shown_for(number, text)
	if buy_receipt.is_pending() and not pending("shop.buy"):
		buy_receipt.done("Show: done.")
	update_buttons()

func shown_for(number: int, text: String) -> void:
	if number >= 0:
		show_texts[number] = text
	show_details()

func chosen_stock_row() -> Dictionary:
	if chosen.is_empty() or state == null:
		return {}
	var number: int = int(chosen.get("number", -1))
	var listing_now: Dictionary = state.lists.get(state.last_query, {}) as Dictionary
	var rows: Array = listing_now.get("rows", [])
	for row: Variant in rows:
		if row is Dictionary and int((row as Dictionary).get("number", -1)) == number:
			return row as Dictionary
	return {}

func stats() -> ItemStats:
	if item_stats == null:
		item_stats = ItemStats.loaded()
	return item_stats

func clear_show_info() -> void:
	for child: Node in show_info.get_children():
		show_info.remove_child(child)
		child.queue_free()

func show_details() -> void:
	clear_show_info()
	show_box.visible = not chosen.is_empty()
	if chosen.is_empty():
		return
	var row: Dictionary = chosen_stock_row()
	var item_name: String = str(row.get("name", ""))
	if not item_name.is_empty():
		var card: PanelContainer = ItemTooltip.for_item(row, classifier, stats(), item_database)
		card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		card.custom_minimum_size.x = 0.0
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		show_info.add_child(card)
	var said: String = show_texts.get(show_number(), "")
	show_pane.text = said if not said.is_empty() else "Not seen yet"
	HudStyle.tint(show_pane, &"text" if not said.is_empty() else &"text_dim")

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
	var args: Dictionary = op["args"]
	var asked: int = int(args.get("count", 1)) if kind == "buy" else (args["items"] as Array).size()
	if not items.is_empty() and items.size() < asked:
		receipt.partial("%s %d of %d: %s%s" % [verb, items.size(), asked, went, price])
	else:
		receipt.done("%s: %s%s" % [verb, went, price])

func operation_done(op: Dictionary) -> void:
	if str(op.get("action", "")) == "shop.list" and not opening_read_done and feature != null:
		opening_read_done = true
		feature.read_unknowns_later()
	if str(op.get("action", "")) != "shop.show":
		return
	var lines: Variant = op.get("text", [])
	var args: Dictionary = op.get("args", {})
	shown_for(int(args.get("number", -1)), "\n".join(PackedStringArray(lines)) if lines is Array else str(lines))


const TRADE_BUYS: Dictionary = {
	"weapon": ["weapon", "ammo"],
	"armour": ["armour", "shield"],
	"food": ["food", "drink"],
}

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
			and feature.inventory_known() else feature.unknown_note() if feature != null else "Asking what you carry…", HudStyle.SMALL_SIZE, &"text_dim"))
	show_held(yours_rows, items)
	for at: int in items.size():
		var item: Dictionary = items[at]
		var target: String = item["target"]
		var tick := CheckBox.new()
		tick.name = "Tick"
		HudStyle.keep_keys_away(tick)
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
		tick.toggled.connect(func(on: bool) -> void:
			row.set_picked(on)
			selection_changed())
		if bool(item.get("held", false)):
			tick.disabled = true
			hold_row(row)
			yours_rows.add_child(row)
			continue
		row.picked.connect(func(_row: ListRow) -> void: pick_yours(target))
		row.activated.connect(func(_row: ListRow) -> void:
			pick_yours(target)
			offer(target))
		yours_rows.add_child(row)
		yours_controls[target] = {"tick": tick, "value": value, "row": row, "item": item}
	update_buttons()

func show_held(rows: Container, items: Array[Dictionary]) -> void:
	if not items.any(func(item: Dictionary) -> bool: return bool(item.get("held", false))):
		return
	var note: Label = HudStyle.text(str(feature.unknown_note()), HudStyle.SMALL_SIZE, &"text_dim")
	note.name = "HeldNote"
	rows.add_child(note)

func hold_row(row: ListRow) -> void:
	row.modulate.a = 0.55
	row.picked.connect(func(_row: ListRow) -> void: say(str(feature.unknown_note())))

func pick_yours(target: String) -> void:
	for key: String in yours_controls:
		var controls: Dictionary = yours_controls[key]
		if controls.has("tick"):
			(controls["tick"] as CheckBox).set_pressed_no_signal(key == target)
			(controls["row"] as ListRow).set_picked(key == target)
	selection_changed()

func selection_changed() -> void:
	confirm.visible = false
	_pending_sale = []
	update_buttons()

func selected() -> Array[String]:
	var targets: Array[String] = []
	for target: String in yours_controls:
		var controls: Dictionary = yours_controls[target]
		if controls.has("tick") and (controls["tick"] as CheckBox).button_pressed:
			targets.append(target)
	return targets

func show_offers() -> void:
	for target: String in yours_controls:
		var controls: Dictionary = yours_controls[target]
		if controls.has("value"):
			var value: MoneyView = controls["value"]
			value.set_copper(offer_copper(target))
			value.visible = offer_copper(target) >= 0

func pick_mend(target: String) -> void:
	mend_picked = target
	for key: String in yours_controls:
		if yours_controls[key].has("mend_row"):
			(yours_controls[key]["mend_row"] as ListRow).set_picked(key == target)
	update_buttons()

func offer_selected() -> void:
	var targets: Array[String] = selected()
	if targets.size() == 1:
		offer(targets[0])

func offer(target: String) -> String:
	return ask("shop.value", {"item": target})

func offer_copper(target: String) -> int:
	return int((state.values.get(target, {}) as Dictionary).get("amount_copper", -1)) if state != null else -1

func mend_copper(target: String) -> int:
	return int((state.values.get(target, {}) as Dictionary).get("mend_copper", -1)) if state != null else -1

func rows_to_sell() -> Array:
	return selected().map(func(target: String) -> Dictionary: return yours_controls[target]["item"])

func sell_words(quoted: Dictionary) -> String:
	var targets: Array[String] = selected()
	if targets.is_empty():
		return "Sell"
	var pieces: int = int(quoted["pieces"])
	var what: String = str(pieces)
	if targets.size() == 1:
		what = RoomChars.bare_name(yours_controls[targets[0]]["item"])
		if what.length() > SELL_LETTERS:
			what = what.left(SELL_LETTERS - 1).strip_edges() + "…"
		if pieces > 1:
			what += " ×%d" % pieces
	return "Sell %s · %s" % [what, TradeState.money(int(quoted["copper"]))] if int(quoted["known"]) == pieces else "Sell " + what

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
	_deal_at_ask = state.last_deal if state != null else {}
	return ask("shop.sell", {"items": selectors})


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
	var mendable: Array[Dictionary] = []
	for item: Dictionary in feature.carried():
		if not repair_verbs(item, category_of(item), trade, mends, mend_copper(str(item["target"])) >= 0).is_empty():
			mendable.append(item)
	show_held(mend_rows, mendable)
	for item: Dictionary in mendable:
		var verbs: Array[String] = repair_verbs(item, category_of(item), trade, mends, mend_copper(str(item["target"])) >= 0)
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
		if bool(item.get("held", false)):
			hold_row(row)
			mend_rows.add_child(row)
			listed += 1
			continue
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
		mend_rows.add_child(HudStyle.text(feature.unknown_note() if not feature.inventory_known()
			else "Nothing carried that this keeper could mend or resize", HudStyle.SMALL_SIZE, &"text_dim"))
	update_receipts()
	update_buttons()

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

func ticked_quote() -> Dictionary:
	var pieces: int = 0
	var known: int = 0
	var copper: int = 0
	for target: String in selected():
		var many: int = maxi(1, int((yours_controls[target]["item"] as Dictionary).get("count", 1)))
		pieces += many
		var each: int = offer_copper(target)
		if each >= 0:
			known += many
			copper += each * many
	return {"pieces": pieces, "known": known, "copper": copper}

func category_of(item: Dictionary) -> String:
	return str(item.get("category", "")) if bool(item.get("matched", false)) else ""

static func repair_verbs(item: Dictionary, category: String, trade: String, mends: bool, quoted: bool = false) -> Array[String]:
	var verbs: Array[String] = []
	if not mends:
		return verbs
	var deals_in: Array = TRADE_BUYS.get(trade, [])
	if (damaged(item) or quoted) and (deals_in.is_empty() or category.is_empty() or category in deals_in):
		verbs.append("mend")
	if trade == "armour" and category in ["armour", "shield"]:
		verbs.append("resize")
	return verbs

static func deal_words(deal: Dictionary) -> String:
	var said: String = str(deal.get("said", ""))
	if said.is_empty():
		return str(deal.get("text", ""))
	var keeper: String = str(deal.get("keeper", ""))
	if str(deal.get("kind", "")) != "value" or keeper.is_empty():
		return said
	return "%s: '%s'" % [keeper, said]

static func damaged(item: Dictionary) -> bool:
	var condition: String = str(item.get("condition", "")).to_lower()
	return not condition.is_empty() and not ItemCondition.pristine(condition)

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
	receipts_scroll.visible = not lines.is_empty()
	receipts_label.visible = receipts_scroll.visible

static func clock(seconds: float) -> String:
	var whole: int = ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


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
		keeper_said("", deal_words(deal))
	else:
		keeper_said(who, said, kind in ["refused", "miss"])
	if kind in ["value", "mend", "resize"]:
		show_offers()
		rebuild_mend()
	update_purse()
	update_buttons()

func update_purse() -> void:
	var copper: int = purse_copper()
	var freshness: String = feature.purse_state() if feature != null else "never"
	purse.text = "" if freshness in ["fresh", "never"] else "●"
	purse.tooltip_text = {"aging": "Purse · read a while ago", "stale": "Purse · in doubt since a deal"}.get(freshness, "")
	purse.visible = not purse.text.is_empty()
	purse_money.tone = HudStyle.ink(null, &"text") if freshness == "fresh" else HudStyle.ink(null, &"text_dim")
	purse_money.tooltip_text = "Purse" + {"aging": " · read a while ago", "stale": " · in doubt since a deal"}.get(freshness, "")
	if purse_money.copper != copper or purse_money.tone != purse_money.get_meta("shown_tone", Color()):
		purse_money.set_copper(copper)
		purse_money.set_meta("shown_tone", purse_money.tone)
	if copper != _dimmed_for and visible:
		rebuild_stock()

func purse_words() -> String:
	var freshness: String = feature.purse_state() if feature != null else "never"
	return "Purse %s%s" % [TradeState.money(purse_money.copper), {"aging": " ·", "stale": " (stale)"}.get(freshness, "")]

func purse_copper() -> int:
	return int(feature.purse_copper()) if feature != null else -1

func update_buttons() -> void:
	var open_shop: bool = state == null or not state.closed
	show_button.disabled = chosen.is_empty() or state == null or not (state.offers("shop.show") or feature != null) or _showing or pending("shop.show")
	enable(buy_button, "shop.buy", not chosen.is_empty() and open_shop)
	var many: int = int(count.value) if int(chosen.get("piece", -1)) < 0 else 1
	var price: Array = prices.get(Vector2i(int(chosen.get("number", -99)), int(chosen.get("piece", -1))), [-1, false])
	var each: int = int(price[0])
	if chosen.is_empty():
		buy_button.text = "Buy"
	else:
		var again: bool = state != null and state.buy_unclear(chosen_piece())
		buy_button.text = "Buy %d? Press again" % many if _asking_count == many else ("Buy again" if again else "Buy %d" % many)
		HudStyle.foot_line(buy_button, again or pending("shop.buy"))
		if again and buy_receipt.state in [ActionReceipt.IDLE, ActionReceipt.UNCLEAR]:
			buy_receipt.unclear(BUY_AGAIN_WORDS)
	buy_total.text = ("= %s" if bool(price[1]) else "≈ %s") % TradeState.money(each * many) if each >= 0 else "= —"
	var past_purse: bool = each >= 0 and purse_copper() >= 0 and each * many > purse_copper()
	HudStyle.tint(buy_total, &"warning" if past_purse else &"text_dim")
	count.editable = int(chosen.get("piece", -1)) < 0
	for target: String in yours_controls:
		var controls: Dictionary = yours_controls[target]
		if controls.has("tick"):
			(controls["tick"] as CheckBox).disabled = state != null and not state.supported
	var chosen_yours: int = selected().size()
	enable(sell_ticked, "shop.sell", chosen_yours > 0 and open_shop)
	enable(offer_button, "shop.value", chosen_yours == 1 and open_shop)
	var quoted: Dictionary = ticked_quote()
	var pieces: int = int(quoted["pieces"])
	sell_ticked.text = sell_words(quoted)
	sell_quote.visible = int(quoted["known"]) > 0 and int(quoted["known"]) < pieces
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

func show_tab_buttons() -> void:
	var sale: bool = tab == "sale"
	var yours: bool = tab == "yours" and not confirm.visible
	var mend: bool = tab == "mend" and not mend_confirm.visible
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
