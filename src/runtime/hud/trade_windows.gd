class_name TradeWindows
extends Node

# The windows for trading with MUME's keepers (docs/current/session-and-protocol.md, "Shops and guilds"): the shop (shop_window.gd),
# the guild (guild_window.gd), the inn (inn_dialog.gd) and the trophies (trophies_window.gd), over
# TradeState (src/runtime/session/trade_state.gd), which asks MMapper and keeps what it answers. MMapper
# holds the conversation with MUME; these windows only ask and draw.
#
# Opened by Trade and Practise on a keeper's card (src/runtime/hud/thing_card.gd), the room's right-click
# menu and the Character menu (src/runtime/features/notable_mobs.gd, which calls open_shop(), open_guild() and
# open_inn() and listens to TradeState.keeper_answered), and the trophies by Character > Trophies.
# An innkeeper's card asks the inn's price and rents through the inn's dialog's own ask(), with the
# dialog shut; the dialog itself, with Retire, opens from the menus. No letter key: the keyboard
# stays for play. While a window is open Escape closes it and the other letters stay off the world,
# as with the character sheet; I, P, M and V are let through, and a search field typed in keeps its
# keys.
#
# Nothing is asked while this client only observes, while a password is typed, or in a fight: the
# same tests the inventory makes before it speaks (inventory.gd, may_speak()), given to TradeState
# as its gate. A window closes when the player leaves the room, and the keeper's window when the
# keeper leaves it; either stops what MMapper has not sent yet. After a buy, a sale or a mend the
# purse is put in doubt on the character sheet (CharSheet.mark_stale()) until MUME states it again.
#
# It joins the explorer as a feature (add_feature), reachable as `app.trade_windows`, and reads the
# explorer through the typed contexts: the link, the HUD, the character sheet, the vitals, the
# collector, whether MUME echoes, the room's people, the map, the body's room, the last position
# and the features (for CharItems).

const ShopWindowScript = preload("res://src/runtime/hud/shop_window.gd")
const GuildWindowScript = preload("res://src/runtime/hud/guild_window.gd")
const SlotMenu = preload("res://src/runtime/hud/slot_menu.gd")
const InnDialogScript = preload("res://src/runtime/hud/inn_dialog.gd")
const TrophiesWindowScript = preload("res://src/runtime/hud/trophies_window.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

signal quit_asked

## The figures of the character sheet the purse is made of.
const PURSE_KEYS: PackedStringArray = ["gold", "silver", "copper"]
## The deals that change the purse.
## Whether a deal put the purse in doubt and no statement of the silver or the copper has come since.
var _purse_doubted: bool = false

const PAYING_DEALS: PackedStringArray = ["buy", "sell", "mend", "resize"]
## How often an open shop redraws its receipts' countdowns and the purse, in seconds.
const REDRAW_S: float = 1.0

## What is read of the explorer, typed; set by its add_feature() through bind_contexts(), before
## _ready(). Null for windows standing on their own, which then ask nothing of the explorer.
var ctx: Contexts = null
## The key table: the HUD's, or the defaults where there is no HUD (a test's bare explorer).
var bindings: InputBindings:
	get:
		if bindings == null:
			bindings = InputBindings.as_shipped()
		return bindings
var state: TradeState = null
var shop: ShopWindowScript = null
var guild: GuildWindowScript = null
var inn: InnDialogScript = null
var trophies: TrophiesWindowScript = null
var sheet: CharSheet = null
var char_items: CharItemsScript = null
var classifier: ItemClassifier = null
## The room the windows were opened in (MMapper.Map.Position's server or external id).
var room_key: String = ""
## Who asked an item's question (offer(), repair()), by the request's id: told the keeper's words.
var _answers: Dictionary = {}
var _session: int = 0
## MMapper's room flags of a shop (as the minimap and the map's labels read them).
const SHOP_FLAGS: PackedStringArray = ["SHOP", "FOOD_SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "PET_SHOP"]
## The windows in the order they were opened, the last on top: Escape closes the last.
var opened: Array[Control] = []
var _since_redraw: float = 0.0

func _init() -> void:
	HeldNodes.own(self)
	name = "TradeWindows"
	set_process(false)

func use_state(given: TradeState) -> void:
	state = given
	state.name = "TradeState"
	add_child(state)
	for window: Variant in windows():
		window.bind(state)
	state.gate = gate
	state.deal_seen.connect(on_deal)
	state.operation_changed.connect(on_answer_ended)

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	if ctx == null:
		return
	var link: MumeLink = ctx.session.link
	if link != null:
		# A context built without a host sink (a test's) gets one over its link.
		state.sink = ctx.commands.sink if ctx.commands.sink != null else CommandSink.over(link)
		state.reads = ctx.session.quiet
		state.listen(link)
		ctx.session.router().on_position(on_position)
	sheet = ctx.session.char_sheet
	if sheet != null:
		sheet.changed.connect(func(section: String) -> void:
			var said: Dictionary = sheet.sections.get(section, {}) if not section.is_empty() else {}
			if _purse_doubted and (said.has("silver") or said.has("copper")):
				_purse_doubted = false
			if shop != null and shop.visible:
				shop.update_purse())
	classifier = ctx.session.readers.classifier()
	char_items = ctx.session.readers.char_items
	if char_items != null:
		char_items.ask_through(ctx.session.quiet, ctx.sink())
		char_items.inventory_changed.connect(func(_items: Array) -> void:
			state.values.clear()
			if shop != null and shop.visible:
				shop.refresh())
		char_items.carried_doubt_changed.connect(func() -> void:
			state.values.clear()
			if shop != null and shop.visible:
				shop.refresh_carried())
	var chars: RoomChars = ctx.session.room_chars
	if chars != null:
		chars.occupant_removed.connect(on_someone_left)
	var hud: Hud = ctx.ui.hud
	if hud != null:
		bindings = hud.bindings
		hud.menu.windows.add("trophies", "Trophies", open_trophies, func() -> void: close(trophies), trophies_open)
		hud.menu.registry.add_check(&"character.trophies", "Character", "Trophies", hud.menu.windows.toggle.bind("trophies"), hud.menu.windows.is_open.bind("trophies"), 30, "#window trophies")

func _mount_window(window: Control) -> void:
	window.closed.connect(func() -> void: close(window))
	if state != null:
		window.call("bind", state)
	var hud: Hud = ctx.ui.hud if ctx != null else null
	if hud != null:
		hud.add_popup(window, false)
		DialogStack.join(window, close.bind(window))
	else:
		add_child(window)

func ensure_shop() -> ShopWindowScript:
	if shop != null:
		return shop
	shop = ShopWindowScript.new()
	shop.feature = self
	shop.classifier = classifier
	if ctx != null:
		shop.item_stats = ctx.session.readers.stats()
		shop.item_database = ctx.session.collector.items if ctx.session.collector != null else null
	_mount_window(shop)
	return shop

func ensure_guild() -> GuildWindowScript:
	if guild != null:
		return guild
	guild = GuildWindowScript.new()
	_mount_window(guild)
	var hud: Hud = ctx.ui.hud if ctx != null else null
	if hud != null:
		guild.slot_of = hud.slot_of
		var slot_menu := SlotMenu.new()
		guild.add_child(slot_menu)
		guild.slot_requested.connect(func(entry_name: String, at: Vector2) -> void:
			slot_menu.open_for(entry_name, at, hud.slot_of, hud.name_in_slot, func(command: String) -> void:
				ctx.commands.run(command)
				guild.rebuild.call_deferred()))
	return guild

func ensure_inn() -> InnDialogScript:
	if inn != null:
		return inn
	inn = InnDialogScript.new()
	_mount_window(inn)
	inn.quit_pressed.connect(func() -> void:
		close(inn)
		quit_asked.emit())
	return inn

func ensure_trophies() -> TrophiesWindowScript:
	if trophies != null:
		return trophies
	trophies = TrophiesWindowScript.new()
	_mount_window(trophies)
	return trophies

func windows() -> Array[Control]:
	var out: Array[Control] = []
	for window: Control in [shop, guild, inn, trophies]:
		if window != null:
			out.append(window)
	return out


# -- Opening and closing ------------------------------------------------------------------------

func open_shop(keeper: String) -> void:
	var target: ShopWindowScript = ensure_shop()
	var here: String = current_room()
	if here != room_key or keeper != target.keeper:
		state.reset_shop()
	room_key = here
	if char_items != null and not inventory_known():
		char_items.want_carried(2.0 * REDRAW_S)
	var flags: Array = room_flags()
	target.open_for(keeper, trade_of(flags), "WEAPON_SHOP" in flags or "ARMOUR_SHOP" in flags)
	on_top(target)
	target.list_by("", AutoCommands.SOURCE_SHOP, "list")
	start_redraw()

func open_guild(keeper: String) -> void:
	var target: GuildWindowScript = ensure_guild()
	var here: String = current_room()
	if here != room_key:
		state.reset_guild()
	room_key = here
	target.open_for(keeper)
	on_top(target)
	target.ask("guild.list", {}, AutoCommands.SOURCE_GUILD, "prac")

func open_inn(keeper: String) -> void:
	var target: InnDialogScript = ensure_inn()
	room_key = current_room()
	target.open_for(keeper)
	on_top(target)

func open_trophies() -> void:
	var target: TrophiesWindowScript = ensure_trophies()
	target.open()
	on_top(target)
	var queries: DialogQueries = ctx.session.readers.dialog_queries if ctx != null and ctx.session.readers != null else null
	var stale: bool = queries == null or not queries.is_fresh("trophies")
	if state.trophies.is_empty() or stale:
		target.ask("char.trophies", {}, AutoCommands.SOURCE_TROPHIES, "trop")

func trophies_open() -> bool:
	return trophies != null and trophies.visible

func on_top(window: Control) -> void:
	opened.erase(window)
	opened.append(window)
	if window.visible:
		DialogStack.raise(window)

func close(window: Control) -> void:
	if window == null:
		return
	window.visible = false
	opened.erase(window)
	var mine: Dictionary = window.get("mine")
	for id: String in state.owed.duplicate():
		if mine.has(id):
			state.cancel(id)
	if state.busy() and mine.has(state.current):
		state.cancel(state.current)
	if window == shop and ctx != null and ctx.session.quiet != null:
		ctx.session.quiet.cancel_pending(shop)
	if shop == null or not shop.visible:
		set_process(false)

func close_all() -> void:
	for window: Control in windows():
		if window.visible:
			close(window)

func any_open() -> bool:
	for window: Control in windows():
		if window.visible:
			return true
	return false

func typing() -> bool:
	if shop != null and shop.narrow.is_visible_in_tree() and shop.narrow.has_focus():
		return true
	if trophies != null and trophies.search.is_visible_in_tree() and trophies.search.has_focus():
		return true
	return false

## The link went away: nothing observed outlives it.
func forget() -> void:
	close_all()
	_answers.clear()
	_purse_doubted = false
	_session += 1
	state.clear()

# -- The room and its keepers ---------------------------------------------------------------------

func current_room() -> String:
	return position_key(ctx.session.last_position()) if ctx != null else ""

static func position_key(position: Dictionary) -> String:
	return MumeLink.room_token(position)

## The player moved: the windows of the room left behind close (the trophies are no one's), and what its inn
## offered goes with it (TradeState.entered()).
func on_position(position: Dictionary) -> void:
	var key: String = position_key(position)
	# A place MUME gives no id is still another place than the inn left behind, and names no inn of its own: the
	# trade's room is MUME's id or nothing (ADR 0169); the windows close on any other place (room_token()).
	state.entered(MumeLink.server_token(position))
	if key.is_empty() or key == room_key:
		return
	room_key = key
	for window: Control in [shop, guild, inn]:
		if window != null and window.visible:
			close(window)

func on_someone_left(_id: int, mob: Dictionary) -> void:
	var gone: String = RoomChars.bare_name(mob).to_lower()
	if gone.is_empty():
		return
	for window: Control in [shop, guild, inn]:
		if window == null:
			continue
		var keeper: String = str(window.get("keeper")).to_lower()
		if window.visible and not keeper.is_empty() and (keeper.contains(gone) or gone.contains(keeper)):
			close(window)

func room_flags() -> Array:
	if ctx == null:
		return []
	var catalogue: MapCatalogue = ctx.map.catalogue()
	var room: String = ctx.body.room()
	if catalogue == null or room.is_empty() or not catalogue.room_table.has(room):
		return []
	return catalogue.room_table.values(room, "mobflag")

static func trade_of(flags: Array) -> String:
	for pair: Array in [["WEAPON_SHOP", "weapon"], ["ARMOUR_SHOP", "armour"], ["FOOD_SHOP", "food"], ["PET_SHOP", "pet"]]:
		if pair[0] in flags:
			return pair[1]
	return ""

# -- What the windows read --------------------------------------------------------------------------

## The purse in copper from the character sheet, or -1 while MUME never stated it.
func purse_copper() -> int:
	if sheet == null:
		return -1
	var gold: Variant = sheet.value("gold")
	var silver: Variant = sheet.value("silver")
	var copper: Variant = sheet.value("copper")
	# `stat` states only the gold; the purse is known once `info` gave the silver or the copper too.
	if silver == null and copper == null:
		return -1
	return TradeState.copper_of(gold, silver, copper)

## The purse's freshness, as the character sheet's dot: "fresh", "aging", "stale" or "never".
func purse_state() -> String:
	if sheet == null:
		return "never"
	# The freshest figure of the purse: `info` states no gold where there is none, so the gold's own old statement must not
	# hold the purse in doubt. A deal puts it in doubt until any figure is stated after it (FIX.350).
	var newest: float = -1.0
	for key: String in PURSE_KEYS:
		var age: float = sheet.key_age(key)
		if age >= 0.0 and (newest < 0.0 or age < newest):
			newest = age
	if newest < 0.0:
		return "never"
	if _purse_doubted:
		return "stale"
	return CharSheet.dot(newest)

## The carried items, each with its selector (MMapper's where it gave one, else the inventory's way
## of naming it: "2.helm"), its place in the listing and what the classifier makes of it; `held` without a target while
## no word is sure (CharItems.carried_word()).
func carried() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if char_items == null:
		return result
	if classifier == null:
		classifier = SessionReaders.bare_classifier()
	if char_items.classifier == null:
		char_items.classifier = classifier
	var items: Array = char_items.inventory
	for i: int in range(items.size()):
		var item: Dictionary = items[i]
		var kind: Dictionary = classifier.classify(str(item.get("name", "")))
		# MMapper writes `selector: null` on the items of a snapshot listing: only a selector in words counts.
		var given: Variant = item.get("selector") if not char_items.carried_doubted else null
		var word: String = str(given) if given is String else ""
		if word.is_empty():
			word = char_items.carried_word(items, i)
		result.append({"name": str(item.get("name", "")), "count": maxi(1, int(item.get("count", 1))),
			"condition": str(item.get("condition", "")) if item.get("condition") != null else "",
			"target": word,
			"held": word.is_empty(),
			"index": i,
			"category": kind["category"], "matched": kind["matched"]})
	return result

## Whether the body's room is a shop (any of MMapper's shop flags), where carried things get Offer and Sell (FEAT.32).
func in_shop() -> bool:
	for flag: Variant in room_flags():
		if str(flag) in SHOP_FLAGS:
			return true
	return false

func keeper_here() -> String:
	if not in_shop():
		return ""
	var trade: String = trade_of(room_flags())
	return "general" if trade.is_empty() else trade

## Offer (FEAT.32): MMapper's shop.value, `value <item>`, the keeper's price without selling. MMapper reads the reply and
## matches it to this request (FIX.351): one Shop.Deal of kind value with the item, the keeper's words as said and the
## money it read (FIX.363). `on_line` hears the keeper's words, or why nothing was asked. False where nothing went.
func offer(target: String, on_line: Callable = Callable()) -> bool:
	return ask_for_item("shop.value", target, on_line)

## The one way an item's question goes to the keeper: a request, its reply told to `on_line` by the request's id.
func ask_for_item(action: String, target: String, on_line: Callable) -> bool:
	if target.is_empty():
		return false
	var id: String = state.request(action, {"item": target})
	if id.is_empty():
		if on_line.is_valid():
			on_line.call(state.last_refusal if not state.last_refusal.is_empty() else "The shop cannot be asked now.")
		return false
	if on_line.is_valid():
		_answers[id] = on_line
	return true

## Beside a carried item: what the keeper would give for it, as MMapper read the money of the last Offer, or -1.
func offer_copper(target: String) -> int:
	return int((state.values.get(target, {}) as Dictionary).get("amount_copper", -1))

## Whether the shop here mends (an armourer or weaponsmith, by MMapper's room flags).
func mends_here() -> bool:
	var flags: Array = room_flags()
	return "WEAPON_SHOP" in flags or "ARMOUR_SHOP" in flags

## The repair verbs here of the carried item at `index` (in carried()'s list: its condition, the classifier's category, its
## selector, whose mending quote may stand in state.values), by ShopWindow.repair_verbs() with this room's trade.
func repair_verbs_of(index: int) -> Array[String]:
	for item: Dictionary in carried():
		if int(item["index"]) == index:
			var quoted: bool = int((state.values.get(str(item["target"]), {}) as Dictionary).get("mend_copper", -1)) >= 0
			var category: String = str(item["category"]) if bool(item["matched"]) else ""
			return ShopWindowScript.repair_verbs(item, category, trade_of(room_flags()), mends_here(), quoted)
	return []

func can_show_quietly() -> bool:
	return ctx != null and ctx.session.quiet != null and ctx.session.quiet.quiet >= 1

## MUME's `show <number>` (an item or one piece of a stack, by its stock or piece number) as a quiet read, for where MMapper has no
## shop.show: the lines of the reply go to `on_text` as one text (the description and the keeper's price). Typed where the quiet
## read is not there: the answer is in the Log. False where nothing went.
func show_item(number: int, on_text: Callable) -> bool:
	if ctx == null or number < 0:
		return false
	var text: String = "show %d" % number
	var reader: QuietRead = ctx.session.quiet
	if reader == null or reader.quiet < 1:
		on_text.call("Show is unavailable without quiet reads.")
		return false
	var way: QuietRead.Way = reader.ask_dialog(text, func(reply: Dictionary) -> void:
		var lines: PackedStringArray = []
		for line: Variant in reply.get("lines", []):
			if not str(line).strip_edges().is_empty():
				lines.append(str(line).strip_edges())
		if lines.is_empty():
			on_text.call("Show: %s." % str(reply.get("reason", reply.get("status", "no answer"))))
		else:
			on_text.call("\n".join(lines)),
		AutoCommands.SOURCE_SHOP, true, shop)
	return way != QuietRead.Way.NONE

func say_closed(op: Dictionary) -> void:
	var action: String = str(op.get("action", ""))
	if ctx == null or not action in TradeState.COSTLY or not str(op["status"]) in TradeState.FINISHED or TradeState.lines_open(op) \
			or bool(op.get("local", false)):
		return
	var window: Control = shop if action.begins_with("shop.") else guild if action.begins_with("guild.") else inn
	if window == null or window.is_visible_in_tree():
		return
	var what: String = TradeState.label_of(action)
	what = what.left(1).to_upper() + what.substr(1)
	if TradeState.may_have_gone_through(op):
		ctx.ui.status.say("%s: %s" % [what, TradeState.unclear_words(op)], HudStyle.markup_colour(&"partial"))
	elif str(op["status"]) == "done":
		ctx.ui.status.say("%s: done." % what, HudStyle.markup_colour(&"good"))
	elif TradeState.mume_refused(op):
		ctx.ui.status.say("%s: %s" % [what, TradeState.why(op)], HudStyle.markup_colour(&"danger"))
	else:
		ctx.ui.status.say("%s: not sent." % what, HudStyle.markup_colour(&"text_dim"))

func on_answer_ended(op: Dictionary) -> void:
	say_closed(op)
	var id: String = str(op.get("id", ""))
	var how: String = str(op.get("status", ""))
	if str(op.get("action", "")) == "char.trophies" and how == "done":
		var queries: DialogQueries = ctx.session.readers.dialog_queries if ctx != null and ctx.session.readers != null else null
		if queries != null:
			queries.mark_fresh_kind("trophies")
	if char_items != null and str(op.get("action", "")).begins_with("shop.") and TradeState.may_have_gone_through(op):
		char_items.carried_unknown()
		char_items.want_carried()
	if not _answers.has(id) or how in ["sent", "running", "done"]:
		return
	var reason: String = TradeState.reason_words(op).trim_suffix(".")
	var what: String = TradeState.label_of(str(op.get("action", "")))
	var words: String = "%s: %s." % [what.left(1).to_upper() + what.substr(1), reason if not reason.is_empty() else how]
	(_answers[id] as Callable).call(TradeState.unclear_words(op) if TradeState.may_have_gone_through(op) else words)
	if not TradeState.may_have_gone_through(op):
		_answers.erase(id)

## Sell (FEAT.32) asked from the inventory: one shop.sell with `selectors`, the last carried first, as the shop window's
## Sell asks it. The request's id, or "" where it was refused here (state.last_refusal says why).
func sell_carried(selectors: Array[String]) -> String:
	if selectors.is_empty():
		return ""
	return state.request("shop.sell", {"items": selectors})

func on_deal(deal: Dictionary) -> void:
	var asked: String = str(deal.get("request", ""))
	if _answers.has(asked):
		(_answers[asked] as Callable).call(ShopWindowScript.deal_words(deal))
		_answers.erase(asked)
	var kind: String = str(deal.get("kind", ""))
	if not kind in PAYING_DEALS:
		return
	if char_items != null and (kind in ["buy", "sell"] or int(deal.get("amount_copper", -1)) >= 0):
		carried_dealt(kind, deal)
		char_items.want_carried()
	if sheet != null:
		_purse_doubted = true
		sheet.mark_stale("", PURSE_KEYS)
		read_purse(1.0)

func carried_dealt(kind: String, deal: Dictionary) -> void:
	if kind not in ["buy", "sell"]:
		char_items.doubt_carried()
		return
	var names: Array = deal.get("items", [])
	if names.is_empty():
		names = [str(deal.get("item", ""))]
	for given: Variant in names:
		var item: String = str(given) if given is String else ""
		if item.is_empty():
			char_items.carried_unknown()
		elif kind == "buy":
			char_items.carried_gained(item)
		else:
			char_items.carried_lost(item)

## What a shop needs and a fresh login lacks (FIX.356): the carried list and the purse, read before the shop speaks. Only what is
## not known; the purse by a quiet `info` (the character sheet's own read).
## Once the shop's list is done (MMapper runs one request at a time, and the quiet reads wait for it) the opening reads go.
func read_unknowns_later() -> void:
	if shop == null:
		return
	var visit: int = shop.visit
	await get_tree().create_timer(0.6).timeout
	if shop != null and shop.visible and shop.visit == visit:
		read_unknowns()

func read_unknowns() -> bool:
	if ctx == null or not gate().is_empty():
		return false
	var asked: bool = false
	if char_items != null and not inventory_known():
		char_items.want_carried()
		asked = true
	if purse_copper() < 0:
		read_purse()
		asked = true
	return asked

func inventory_known() -> bool:
	return char_items != null and char_items.inventory_known

func unknown_note() -> String:
	return char_items.carried_note() if char_items != null else CharItemsScript.ASKING

## The purse by a quiet `info`, `after` seconds from now: MMapper's quiet reads wait while a trade operation runs (QuietRead.allowed()),
## so after a deal the read comes when it has finished.
func read_purse(after: float = 0.0) -> void:
	if after > 0.0:
		var session: int = _session
		await get_tree().create_timer(after).timeout
		if session != _session:
			return
	if ctx == null or not gate().is_empty() or ctx.session.quiet == null:
		return
	ctx.session.quiet.ask("info", Callable(), AutoCommands.SOURCE_CHARACTER_SHEET, "info for the purse")

# -- When not to ask ----------------------------------------------------------------------------------

## TradeState's gate: why nothing may be asked now, or "". The inventory's tests: no password being
## typed (MMapper's echo off), no fight in the room.
func gate() -> String:
	if ctx == null:
		return ""
	match ctx.session.gate.why_not(SessionGate.TRADE):
		SessionGate.ECHO_OFF:
			return "Not while a password is being typed."
		SessionGate.FIGHTING:
			return "Not in a fight."
	return ""

# -- Keys and time ------------------------------------------------------------------------------------

func start_redraw() -> void:
	_since_redraw = 0.0
	set_process(true)

## An open shop's receipts count down, and its purse's dot ages.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.trade_windows")
	process_frame_work(delta)
	FrameBudget.end(&"hud.trade_windows")

func process_frame_work(delta: float) -> void:
	if shop == null:
		set_process(false)
		return
	_since_redraw += delta
	if _since_redraw >= REDRAW_S:
		_since_redraw = 0.0
		shop.update_receipts()
		shop.update_purse()

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not any_open():
		return
	if bindings.is_bound_to(key, "#back"):
		for i: int in range(opened.size() - 1, -1, -1):
			if opened[i].visible:
				close(opened[i])
				break
		get_viewport().set_input_as_handled()
		return
	if typing() and DialogStack.keeps_letter(key, bindings, get_viewport()):
		get_viewport().set_input_as_handled()
