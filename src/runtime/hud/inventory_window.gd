extends PanelContainer

# The inventory window: the character on the left, over most of the width, with what they wear in large slots at
# their places on the body (the Equipment doll, equipment_doll.gd; FEAT.25), and on the right what they carry and
# what is in each of their containers; the Room drawer beside that. Items are dragged between the three, Diablo-style, and each drag becomes the
# MUME command it means: onto a slot, wear, wield or hold; off one, remove; into a container, put;
# out of one, get; onto the drop area, drop. The window only draws and asks: the commands are the
# model's (inventory_model.gd) and they go out through the inventory feature (inventory.gd),
# which knows whether this client may speak.
#
# Search fields accept typing; other controls leave game hotkeys alone. Item rows retain
# original listing indices through search/sort and recycle only their visible controls.

const Model = preload("res://src/runtime/hud/inventory_model.gd")
const ItemSlot = preload("res://src/runtime/hud/item_slot.gd")
const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")
const Browser = preload("res://src/runtime/hud/item_browser.gd")

## The doll's cells by name, for the wear-slot chooser and the fixture's preview lines.
const CAPTIONS: Dictionary = {"about": "Cloak", "across_back": "Across back", "waist": "Belt", "hand": "Hand",
	"buckler": "Buckler", "two_handed": "Both hands", "back": "Back", "hands": "Gloves", "legs": "Greaves",
	"arms": "Vambraces", "body": "Chest", "feet": "Boots"}
const GROUND_TAB: String = "@ground"
const DOLL_CELL: float = 42.0
const GRID_CELL: float = 44.0
const GRID_COLUMNS: int = 8
const GRID_ROWS: int = 3
const GAP: float = 5.0

signal closed
## Give mode (FEAT.58): a carried item was clicked to be given (its source), or coins to be given ({coin, amount}).
signal give_item(source: Dictionary)
signal give_coins(coin: String, amount: int)
signal give_left

var classifier: ItemClassifier
var model: Model
## The inventory feature: driving(), perform(command, source, target) and look_in(tab_id).
var controller: Object
## What players wrote down about gear, for the item card's stats block; read on the first card (stats()).
var item_stats: ItemStats = null
## What examining things showed this client (the collector's), for the item card; null where there is none.
var item_database: ItemDatabase = null

const TITLE_WORDS: String = "Equipment & inventory"
const COINS: Array[String] = ["gold", "silver", "copper"]
var title := HudStyle.label(TITLE_WORDS, HudStyle.WINDOW_SIZE, &"title")
var give_to: Dictionary = {}
var give_bar := HBoxContainer.new()
var give_coin_buttons := HBoxContainer.new()
var give_amount := LineEdit.new()
var give_ask := HBoxContainer.new()
var give_coins_button := Button.new()
var give_receipt := ActionReceipt.new()
var _give_coin: String = ""
var head: HBoxContainer
var head_actions := HBoxContainer.new()
var close_button := Button.new()
var doll: EquipmentDoll
var equipment_note := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
## The doll's cells (EquipmentDoll.cells).
var equipment_cells: Array[Control] = []
var other_row := HBoxContainer.new()
## The doll's column and the carried list's, whose shares of the width fit_doll() sets.
var _doll_side: Control
## fit_doll(), asked by the body's and the doll's resizes, run once (LayoutOnce, FIX.818).
var _fit_doll: LayoutOnce
var _info_side: Control
var carried_note := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var tab_bar := TabBar.new()
var container_note := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var cancel_button := Button.new()
var bulk_button := MenuButton.new()
var bulk_dialog := ConfirmationDialog.new()
var bulk_keyword := LineEdit.new()
var bulk_preview := Label.new()
var _bulk_tab: String = ""
var _bulk_container: Dictionary = {}
var look_button := Button.new()
var drop_cell: Control
var inventory_target: Control
var container_target: Control
var ground_target: Control
var storage := Browser.new()
var ground_browser := Browser.new()
var room_browser := Browser.new()
var search := LineEdit.new()
var categories := OptionButton.new()
var sorting := OptionButton.new()
var stack_button := Button.new()
var view_button := Button.new()
var quick_actions: Array[Dictionary] = []
var _destination_kind: String = ""
var actions_button := Button.new()
var room_button := Button.new()
var room_panel := VBoxContainer.new()
var room_search := LineEdit.new()
var hide_mobs := CheckButton.new()
var ground_toggle := Button.new()
var ground_maximize := Button.new()
var ground_restore := Button.new()
var ground_panel := VBoxContainer.new()
var ground_maximized: bool = false
var previous_storage_tab: String = ""
var tab_states: Dictionary = {}
var ground_content := VBoxContainer.new()
var split := VSplitContainer.new()
var ground_note := HudStyle.label("Waiting for room observations…", HudStyle.TINY_SIZE, &"text_dim")
var ground_items: Array[Dictionary] = []
var people: Array[Dictionary] = []
## The card of one of the room's people, beside the row the pointer rests on: the lines of the 3D hover card
## (HoverCard.describe()), from the controller's person_lines(id). Not an item card (FIX.222).
var person_card := PanelContainer.new()
var _person_column := VBoxContainer.new()
var _person_cell: Control = null
var selected_source: Dictionary = {}
var targets: TargetState = null

func bind_targets(source: TargetState) -> void:
	if targets != null and targets != source:
		if targets.selection_changed.is_connected(_on_targets_selection_changed):
			targets.selection_changed.disconnect(_on_targets_selection_changed)
		if targets.target_changed.is_connected(_on_targets_changed):
			targets.target_changed.disconnect(_on_targets_changed)
	targets = source
	if targets != null:
		if not targets.selection_changed.is_connected(_on_targets_selection_changed):
			targets.selection_changed.connect(_on_targets_selection_changed)
		if not targets.target_changed.is_connected(_on_targets_changed):
			targets.target_changed.connect(_on_targets_changed)

func _on_targets_selection_changed(info: Dictionary) -> void:
	var kind: StringName = StringName(str(info.get("kind", "")))
	var src: Variant = info.get("source")
	if kind in [TargetState.KIND_INVENTORY, TargetState.KIND_EQUIPMENT, TargetState.KIND_CONTAINER_ITEM, TargetState.KIND_ROOM_ITEM] \
			and src is Dictionary and not (src as Dictionary).is_empty():
		selected_source = (src as Dictionary).duplicate(true)
		doll.selected_source = selected_source
		actions_button.disabled = false
		refresh_action_bar()
	elif not selected_source.is_empty():
		selected_source.clear()
		doll.selected_source = {}
		actions_button.disabled = true
		refresh_action_bar()
	_redraw_slots()

func _on_targets_changed() -> void:
	_redraw_slots()

func _redraw_slots() -> void:
	for cell_view: Control in equipment_cells + storage.pool + ground_browser.pool:
		cell_view.queue_redraw()

func is_target_source(role: String, idx: int, tab_id: String) -> bool:
	if targets == null or not targets.target_is_object():
		return false
	var src: Variant = targets.target_object.get("source")
	if src is Dictionary and not (src as Dictionary).is_empty():
		var d: Dictionary = src
		return str(d.get("role", "")) == role and int(d.get("index", -1)) == idx and str(d.get("tab", "")) == tab_id
	if role == "ground" and targets.target_kind == TargetState.KIND_ROOM_ITEM:
		var thing_idx: int = targets.target_thing_index()
		if thing_idx >= 0 and idx >= 0 and idx < ground_items.size():
			return TypedRead.int_of(ground_items[idx], "index", idx) == thing_idx
	return false

func is_selected_source(role: String, idx: int, tab_id: String) -> bool:
	if targets != null:
		if not targets.selection_is_object():
			return false
		var src: Variant = targets.selection.get("source")
		if src is Dictionary and not (src as Dictionary).is_empty():
			var d: Dictionary = src
			return str(d.get("role", "")) == role and int(d.get("index", -1)) == idx and str(d.get("tab", "")) == tab_id
		if role == "ground" and targets.selection_kind() == TargetState.KIND_ROOM_ITEM:
			var thing_idx: int = targets.selection_thing_index()
			if thing_idx >= 0 and idx >= 0 and idx < ground_items.size():
				return TypedRead.int_of(ground_items[idx], "index", idx) == thing_idx
		return false
	return not selected_source.is_empty() and str(selected_source.get("role", "")) == role \
		and int(selected_source.get("index", -1)) == idx and str(selected_source.get("tab", "")) == tab_id
var scroll_positions: Dictionary = {}
var context_menu := PopupMenu.new()
var destination_dialog := ConfirmationDialog.new()
var destination_search := LineEdit.new()
var destination_list := ItemList.new()
var destinations: Array[Dictionary] = []
var shown_destinations: Array[Dictionary] = []
var _category_ids: Array[String] = ["", "armour", "weapon", "shield", "container", "food", "drink", "jewel", "gem", "tool", "light", "scroll", "key", "money", "ammo", "lockpick", "book", "herb", "pipe", "potion", "trophy", "misc"]
var _menu_source: Dictionary = {}
var _prefs := ConfigFile.new()
var status := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var feedback := ItemFeedback.new()
const BAR_SHOWN: int = 5
const CARRIED_TO_GROUND: float = 2.0
var action_bar := HFlowContainer.new()
var more_button := Button.new()
var custom_row := HBoxContainer.new()
var custom_field := LineEdit.new()
var custom_run := Button.new()
## Shift+drag's question (FEAT.25 decision 30): how many of a stack, a number and Enter; Escape puts it away.
var amount_bar := HBoxContainer.new()
var amount_words := HudStyle.label("", HudStyle.SMALL_SIZE, &"accent")
var amount_field := LineEdit.new()
## The move the amount is asked for: {source, target}; empty while nothing is asked.
var _amount_move: Dictionary = {}
var sell_cell: Control
var _keeper: String = ""
## The lantern chooser (FEAT.31): `1.lantern (worn on belt)`, ... in MUME's order, at the pointer.
var fill_menu := PopupMenu.new()
var _fill_flask: Dictionary = {}
var _fill_choices: Array[Dictionary] = []
## The card of a set examined on pointing that is showing, and its cell, to be built again when its words come.
var _own_card: Control = null
var _own_cell: Control = null
## How often refresh_own_card() rebuilt a card, for the tests.
var _own_card_refreshed: int = 0
## The tab shown, by id; "" for none.
var shown_tab: String = ""
var _tab_ids: Array[String] = []
## The doll always stands beside the carried list, in every size, tab and state (FIX.820; the user, 2026-12-03: "I
## wanted character silhoute to always be there"): FEAT.434's Equipment / Carried switch, which showed one column at a
## time in a narrow window, is gone. A narrow window shrinks both columns to these least widths (the doll keeps its
## shape, its cells scale with it; the list's tool rows wrap); narrower still, the sheet runs on over the minimap
## (Hud.sheet_region()), never over the room info panel and never without the doll.
const DOLL_LEAST: float = 0.45
const CARRIED_LEAST: float = 250.0
## The chooser's line naming the source and the destination chosen, and the amount of a stack it moves or gives.
var destination_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var destination_amount := SpinBox.new()
const BODY_GAP: float = 14.0

func _init(sorter: ItemClassifier = null, kept: Model = null) -> void:
	name = "InventoryWindow"
	visible = false
	classifier = sorter if sorter != null else SessionReaders.bare_classifier()
	model = kept if kept != null else Model.new(classifier)
	doll = EquipmentDoll.new(classifier)
	doll.attach(self)
	equipment_cells = doll.cells
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.set_fill(self)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	head_actions.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	close_button.name = "CloseButton"
	head = HudStyle.window_head(title, func() -> void: closed.emit(), [head_actions] as Array[Control], close_button)
	column.add_child(head)
	room_button.text = "Room ▸"
	room_button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	room_button.toggle_mode = true
	HudStyle.keep_keys_away(room_button)
	room_button.toggled.connect(func(open: bool) -> void:
		room_panel.visible = open
		room_button.text = "Room (%d) %s" % [present_people().size(), "◂" if open else "▸"]
		# Allow the popup to shrink again after closing its drawer.
		set_deferred("size", get_combined_minimum_size()))
	room_button.mouse_entered.connect(func() -> void:
		if get_viewport().gui_is_dragging():
			room_button.button_pressed = true)
	head_actions.add_child(room_button)
	build_give_bar(column)
	build_person_card()
	visibility_changed.connect(func() -> void:
		if not visible:
			hide_person()
			leave_give())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", int(BODY_GAP))
	# The body takes the sheet's height, so the doll can use it.
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	_doll_side = build_doll_side()
	body.add_child(_doll_side)
	_info_side = build_info_side()
	body.add_child(_info_side)
	body.add_child(build_room_side())
	# Once per frame however many resizes ask, with a lap cap (LayoutOnce; FIX.818).
	_fit_doll = LayoutOnce.new(fit_doll, "inventory doll")
	for grows: Control in [body, doll]:
		grows.resized.connect(_fit_doll.request)
	build_action_bar(_info_side)
	_info_side.add_child(feedback)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	_info_side.add_child(foot)
	drop_cell = make_cell("drop", DOLL_CELL)
	drop_cell.custom_minimum_size = Vector2(DOLL_CELL * 2.0, DOLL_CELL * 0.7)
	drop_cell.caption = "Drop"
	# Keep the existing live drop action, placed beside the Ground heading below.
	drop_cell.visible = false
	foot.add_child(drop_cell)
	build_amount_bar(foot)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(status)
	carried_note.hide()
	add_child(carried_note)
	for role: String in ["inventory", "container", "ground"]:
		var target := make_cell(role, 1)
		target.hide()
		add_child(target)
		match role:
			"inventory": inventory_target = target
			"container": container_target = target
			"ground": ground_target = target
	build_actions()
	_prefs.load("user://inventory_ui.cfg")
	storage.grid_mode = bool(_prefs.get_value("storage", "grid", false))
	storage.stack_mode = bool(_prefs.get_value("storage", "stack", true))
	ground_browser.stack_mode = storage.stack_mode
	stack_button.text = "Stacked" if storage.stack_mode else "Separate"
	view_button.text = "List" if storage.grid_mode else "Grid"
	split.split_offset = int(_prefs.get_value("storage", "split", 0))

func keep_split() -> void:
	_prefs.set_value("storage", "split", split.split_offset)
	_prefs.save("user://inventory_ui.cfg")

func share_split() -> void:
	split.collapsed = ground_maximized or not ground_content.visible
	ground_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL if ground_content.visible else Control.SIZE_FILL

## The strip give mode shows under the head (FEAT.58): a line of what to do, a button per kind of coin the player has,
## and, once one is chosen, the amount to give. Hidden outside give mode.
func build_give_bar(column: VBoxContainer) -> void:
	give_bar.name = "GiveBar"
	give_bar.visible = false
	give_bar.add_theme_constant_override("separation", 6)
	give_bar.add_child(HudStyle.label("Click what to give · Escape or Give again to stop", HudStyle.SMALL_SIZE, &"accent"))
	give_coin_buttons.name = "Coins"
	give_coin_buttons.add_theme_constant_override("separation", 4)
	give_bar.add_child(give_coin_buttons)
	give_ask.name = "Amount"
	give_ask.visible = false
	give_ask.add_theme_constant_override("separation", 4)
	give_amount.name = "AmountField"
	give_amount.placeholder_text = "amount"
	give_amount.custom_minimum_size = Vector2(80.0, 0.0)
	give_amount.text_submitted.connect(func(_text: String) -> void: commit_coins())
	give_ask.add_child(give_amount)
	give_coins_button.name = "GiveCoins"
	give_coins_button.text = "Give"
	give_coins_button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(give_coins_button)
	give_coins_button.pressed.connect(commit_coins)
	give_ask.add_child(give_coins_button)
	give_bar.add_child(give_ask)
	give_receipt.name = "GiveReceipt"
	give_receipt.guard([give_coins_button, give_amount] as Array[Control])
	give_bar.add_child(give_receipt)
	column.add_child(give_bar)

func build_amount_bar(foot: HBoxContainer) -> void:
	amount_bar.name = "AmountBar"
	amount_bar.visible = false
	amount_bar.add_theme_constant_override("separation", 4)
	amount_bar.add_child(amount_words)
	amount_field.name = "HowMany"
	amount_field.custom_minimum_size = Vector2(64.0, 0.0)
	amount_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	amount_field.text_submitted.connect(func(_text: String) -> void: commit_amount())
	amount_field.gui_input.connect(func(event: InputEvent) -> void:
		var key := event as InputEventKey
		if key != null and key.pressed and key.keycode == KEY_ESCAPE:
			cancel_amount()
			amount_field.accept_event())
	amount_bar.add_child(amount_field)
	foot.add_child(amount_bar)

## Shift+drag of a stack: the small field asks how many (1 to the stack's count) for the move `target`.
func ask_amount(source: Dictionary, target: Dictionary) -> void:
	_amount_move = {"source": source.duplicate(true), "target": target.duplicate(true)}
	var count: int = maxi(1, int(source.get("count", 1)))
	amount_words.text = "How many %s? (1–%d)" % [str(source.get("name", "")), count]
	amount_field.text = ""
	amount_field.placeholder_text = str(count)
	amount_bar.visible = true
	amount_field.grab_focus()

func amount_asked() -> bool:
	return not _amount_move.is_empty()

func cancel_amount() -> void:
	_amount_move = {}
	amount_bar.visible = false
	amount_field.release_focus()

func commit_amount() -> void:
	if _amount_move.is_empty():
		return
	var count: int = maxi(1, int((_amount_move.source as Dictionary).get("count", 1)))
	var said: String = amount_field.text.strip_edges()
	var amount: int = said.to_int() if said.is_valid_int() else count if said.is_empty() else 0
	if amount < 1 or amount > count:
		say("How many? A number from 1 to %d." % count, HudStyle.ink(null, &"warning"))
		return
	var move: Dictionary = _amount_move
	cancel_amount()
	move_copies(move.source, move.target, amount)

func give_mode() -> bool:
	return not give_to.is_empty()

## Give mode for `person` ({id, name, word}): titled "Give to <name>"; `coins` {gold, silver, copper} are what the
## player has (a kind with none is not offered).
func enter_give(person: Dictionary, coins: Dictionary = {}) -> void:
	give_to = person.duplicate()
	title.text = "Give to %s" % str(person.get("name", ""))
	title.visible = true
	give_bar.visible = true
	give_ask.visible = false
	give_receipt.clear()
	_give_coin = ""
	for child: Node in give_coin_buttons.get_children():
		give_coin_buttons.remove_child(child)
		child.queue_free()
	for coin: String in COINS:
		if int(coins.get(coin, 0)) <= 0:
			continue
		var button := Button.new()
		button.name = coin
		button.text = "%s (%d)" % [coin.capitalize(), int(coins[coin])]
		button.icon = MoneyView.coin_texture(coin)
		button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(button)
		button.pressed.connect(ask_coins.bind(coin))
		give_coin_buttons.add_child(button)
	DialogStack.join(self, leave_give, give_mode)
	DialogStack.raise(self)

func leave_give() -> void:
	if give_to.is_empty():
		return
	give_to = {}
	_give_coin = ""
	title.text = TITLE_WORDS
	give_bar.visible = false
	give_ask.visible = false
	give_receipt.clear()
	give_left.emit()

## A kind of coin chosen: the amount is asked for in the strip.
func ask_coins(coin: String) -> void:
	_give_coin = coin
	give_amount.text = ""
	give_ask.visible = true
	give_amount.placeholder_text = "how many %s" % coin
	give_amount.grab_focus()

func commit_coins() -> void:
	if give_receipt.is_pending():
		return
	var amount: int = give_amount.text.strip_edges().to_int()
	if _give_coin.is_empty() or amount <= 0:
		say("Give how many %s? A number above 0." % (_give_coin if not _give_coin.is_empty() else "coins"))
		return
	var coin: String = _give_coin
	give_ask.visible = false
	_give_coin = ""
	give_amount.release_focus()
	give_coins.emit(coin, amount)

## Whether the doll's column and the carried list's are shown now: both, always, while the window is (FIX.820).
func shows_equipment() -> bool:
	return _doll_side.is_visible_in_tree() and doll.is_visible_in_tree() and doll.size.x > 0.0 and doll.size.y > 0.0

func shows_carried() -> bool:
	return _info_side.is_visible_in_tree()

## Shows the tab of `id` ("" the inventory, a container's tab id, GROUND_TAB), as a click on it would without asking.
func show_tab(id: String) -> void:
	choose_tab(_tab_ids.find(id), false)

func build_doll_side() -> Control:
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 2.2
	doll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	doll.custom_minimum_size = EquipmentDoll.DESIGN * DOLL_LEAST
	side.add_child(doll)
	equipment_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(equipment_note)
	other_row.alignment = BoxContainer.ALIGNMENT_CENTER
	other_row.add_theme_constant_override("separation", int(GAP))
	other_row.visible = false
	side.add_child(other_row)
	return side

## Gives the doll as much of the width as its height can use (the user, 2026-10-16: "space below the doll may be
## still used"): the doll keeps its shape, so a sheet taller than the doll is wide gives the doll more width and the
## carried list less, down to the list's least width. Only the columns' stretch ratio changes, never a least size, so
## the window still fits wherever the sheet stands.
##
## It reads only what its own write cannot move: the doll's height and the body's width, less the gaps and the Room
## drawer (which keeps its least width). The columns' own widths were read before (FIX.818): they round to whole
## pixels by the ratio written, so the space to share flipped by one pixel each lap, the ratio by 0.05, and the
## layout never settled within the frame.
func fit_doll() -> void:
	if _doll_side == null or _info_side == null or doll.size.y <= 0.0:
		return
	var body: Control = _doll_side.get_parent() as Control
	var columns: float = body.size.x - BODY_GAP
	if room_panel.visible:
		columns -= BODY_GAP + room_panel.get_combined_minimum_size().x
	var wanted: float = doll.size.y * EquipmentDoll.DESIGN.x / EquipmentDoll.DESIGN.y
	var doll_least: float = _doll_side.get_combined_minimum_size().x
	var extra: float = columns - doll_least - _info_side.get_combined_minimum_size().x
	if extra <= 1.0:
		return
	var share: float = clampf(wanted / columns, 0.05, 0.97)
	var ratio: float = share / (1.0 - share)
	if absf(ratio - _doll_side.size_flags_stretch_ratio) > 0.01:
		_doll_side.size_flags_stretch_ratio = ratio

## Whether a drop of `data` on `cell` is the slot the item is made for, which a drag lights as a hint (the user,
## 2026-10-16: "dragging cloak highlights everything"). Any slot still takes the drop and sends the command; MUME
## decides (FEAT.25 decision 5). Cells that are not the doll's light wherever they take the drop.
func hints(cell: Control, data: Dictionary) -> bool:
	if cell.role != "equipment":
		return true
	if drop_target(cell).get("role") == "container":
		return true
	var name: String = str(data.get("name", ""))
	match str(classifier.classify(name).get("slot", "")):
		"":
			return false
		"wielded":
			return cell.slot in ["hand", "two_handed"]
		"held", "light":
			return cell.slot == "hand"
		"shield":
			return cell.slot == "buckler" if EquipmentDoll.buckler_named({"name": name}, stats()) else cell.slot == "hand" and cell.place == 1
		var slot:
			return cell.slot == slot

func build_info_side() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = CARRIED_LEAST
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	tab_bar.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tab_bar.clip_tabs = true
	tab_bar.max_tab_width = 110
	tab_bar.set_drag_forwarding(Callable(), _can_drop_tab, _drop_tab)
	HudStyle.keep_keys_away(tab_bar)
	tab_bar.tab_clicked.connect(func(at: int) -> void: choose_tab(at, true))
	side.add_child(tab_bar)
	# The tool rows wrap where the column is narrow (FIX.820), so the doll keeps its room beside them.
	var toolbar := HFlowContainer.new()
	side.add_child(toolbar)
	search.placeholder_text = "Search…"
	search.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.custom_minimum_size.x = 120
	search.text_changed.connect(func(_text: String) -> void: filter_storage())
	toolbar.add_child(search)
	# Option buttons as wide as their choice, not their longest: the window must fit beside the room panel.
	categories.fit_to_longest_item = false
	sorting.fit_to_longest_item = false
	for category: String in _category_ids:
		categories.add_item("All types" if category.is_empty() else "Jewellery" if category == "jewel" else category.capitalize())
	categories.item_selected.connect(func(_i: int) -> void: filter_storage())
	toolbar.add_child(categories)
	for label: String in ["Server order", "Name", "Type"]:
		sorting.add_item(label)
	sorting.item_selected.connect(func(_i: int) -> void: filter_storage())
	toolbar.add_child(sorting)
	view_button.text = "Grid"
	view_button.pressed.connect(func() -> void:
		storage.grid_mode = not storage.grid_mode
		view_button.text = "List" if storage.grid_mode else "Grid"
		storage.scroll_vertical = 0
		storage.render_visible()
		_prefs.set_value("storage", "grid", storage.grid_mode)
		_prefs.save("user://inventory_ui.cfg"))
	toolbar.add_child(view_button)
	stack_button.text = "Stacked"
	stack_button.tooltip_text = "Group matching items (Shift+drag asks how many)"
	stack_button.pressed.connect(func() -> void:
		storage.stack_mode = not storage.stack_mode
		ground_browser.stack_mode = storage.stack_mode
		stack_button.text = "Stacked" if storage.stack_mode else "Separate"
		storage.rebuild()
		ground_browser.rebuild()
		update_storage_note()
		_prefs.set_value("storage", "stack", storage.stack_mode)
		_prefs.save("user://inventory_ui.cfg"))
	toolbar.add_child(stack_button)
	container_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container_note.clip_text = true
	side.add_child(container_note)
	var tools := HFlowContainer.new()
	side.add_child(tools)
	look_button.text = "Look in"
	look_button.pressed.connect(func() -> void:
		if controller != null and not shown_tab.is_empty():
			if bool(model.contents_of(shown_tab).get("closed", false)) and controller.has_method("open_container") and bool(controller.get("confirmed_mode")):
				controller.call("open_container", shown_tab)
			else:
				controller.call("look_in", shown_tab))
	tools.add_child(look_button)
	bulk_button.text = "Get…"
	bulk_button.tooltip_text = "Retrieve all items, or all items matching a MUME keyword"
	bulk_button.get_popup().add_item("Get all", 0)
	bulk_button.get_popup().add_item("Get all matching a keyword…", 1)
	bulk_button.get_popup().id_pressed.connect(func(id: int) -> void:
		if controller == null or not controller.has_method("get_all"):
			return
		if id == 0:
			controller.call("get_all", shown_tab)
		else:
			open_bulk_dialog())
	tools.add_child(bulk_button)
	cancel_button.name = "CancelRemaining"
	cancel_button.text = "Cancel remaining"
	cancel_button.visible = false
	cancel_button.pressed.connect(func() -> void:
		if controller != null and controller.has_method("cancel_operation"):
			controller.call("cancel_operation"))
	tools.add_child(cancel_button)
	ground_restore.text = "Restore split"
	ground_restore.visible = false
	ground_restore.pressed.connect(restore_ground)
	tools.add_child(ground_restore)
	actions_button.text = "Actions…"
	actions_button.tooltip_text = "Actions for the selected item"
	actions_button.disabled = true
	actions_button.pressed.connect(show_actions_menu)
	tools.add_child(actions_button)
	sell_cell = make_cell("sell", DOLL_CELL)
	sell_cell.name = "SellHere"
	sell_cell.custom_minimum_size = Vector2(DOLL_CELL * 1.6, 26.0)
	sell_cell.caption = "Sell"
	sell_cell.visible = false
	tools.add_child(sell_cell)
	for control: Control in [categories, sorting, view_button, stack_button, look_button, bulk_button, cancel_button, ground_restore, actions_button]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(control)
	# Cancel remaining stops the steps not yet sent, and only them: in the warning colour, apart from the sheet's "×",
	# which closes the window (FEAT.434).
	HudStyle.tint(cancel_button, &"warning")
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	HudStyle.shrinkable(split, 384)
	split.drag_ended.connect(keep_split)
	split.add_theme_constant_override("separation", 10)
	split.dragger_visibility = SplitContainer.DRAGGER_VISIBLE
	side.add_child(split)
	storage.owner_window = self
	storage.custom_minimum_size.y = 130
	storage.size_flags_stretch_ratio = CARRIED_TO_GROUND
	ground_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(storage)
	split.add_child(ground_panel)
	var ground_header := HBoxContainer.new()
	ground_panel.add_child(ground_header)
	ground_toggle.name = "GroundDrawer"
	ground_toggle.text = "Ground"
	ground_toggle.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	ground_toggle.toggle_mode = true
	ground_toggle.button_pressed = true
	ground_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	ground_toggle.pressed.connect(func() -> void:
		ground_content.visible = ground_toggle.button_pressed
		share_split()
		label_ground())
	HudStyle.keep_keys_away(ground_toggle)
	ground_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ground_header.add_child(ground_toggle)
	ground_maximize.text = "Maximize"
	ground_maximize.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(ground_maximize)
	ground_maximize.pressed.connect(maximize_ground)
	ground_header.add_child(ground_maximize)
	ground_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ground_panel.add_child(ground_content)
	ground_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ground_content.add_child(ground_note)
	ground_browser.owner_window = self
	ground_browser.custom_minimum_size.y = 80
	ground_content.add_child(ground_browser)
	return side

func build_room_side() -> Control:
	room_panel.custom_minimum_size.x = 210
	room_panel.visible = false
	room_panel.add_theme_constant_override("separation", 6)
	room_panel.add_child(HudStyle.text("IN THIS ROOM", HudStyle.BODY_SIZE, &"title"))
	room_panel.add_child(HudStyle.text("Group first · players · mobs", HudStyle.TINY_SIZE, &"text_dim"))
	room_search.placeholder_text = "Find someone…"
	room_search.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	room_search.clear_button_enabled = true
	room_search.text_changed.connect(func(_q: String) -> void: refresh_people())
	room_panel.add_child(room_search)
	hide_mobs.text = "Hide mobs"
	hide_mobs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(hide_mobs)
	hide_mobs.toggled.connect(func(_on: bool) -> void: refresh_people())
	room_panel.add_child(hide_mobs)
	room_browser.owner_window = self
	room_browser.custom_minimum_size.y = 160
	room_panel.add_child(room_browser)
	return room_panel

func build_person_card() -> void:
	person_card.name = "PersonCard"
	person_card.top_level = true
	person_card.visible = false
	person_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	person_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 6.0, true))
	_person_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_person_column.add_theme_constant_override("separation", 1)
	person_card.add_child(_person_column)
	add_child(person_card)

## Shows the card of the person in a Room row, beside the row so that it leaves the row's badge in view.
func show_person(cell: Control) -> void:
	if cell == null or cell.item.is_empty():
		hide_person()
		return
	var id: String = str(cell.item.get("recipient_id", cell.tab))
	var lines: Array = []
	if controller != null and controller.has_method("person_lines"):
		lines = controller.call("person_lines", id)
	if lines.is_empty():
		lines = [{"text": HoverCard.first_up(str(cell.item.get("name", ""))), "size": HudStyle.BODY_SIZE, "colour": HudStyle.ink(null, &"title")}]
	for child: Node in _person_column.get_children():
		_person_column.remove_child(child)
		child.queue_free()
	for line: Variant in lines:
		var label := HudStyle.label(str(line["text"]), int(line["size"]), line["colour"])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# As on the hover card: a short card is as narrow as its longest line, a longer line wraps.
		var font: Font = label.get_theme_font("font")
		if font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(line["size"])).x > HoverCard.WIDTH:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = HoverCard.WIDTH
		_person_column.add_child(label)
	_person_cell = cell
	person_card.visible = true
	place_person_card(cell.get_global_rect())

## Puts the card away; with a cell given, only when the card is that cell's.
func hide_person(cell: Control = null) -> void:
	if cell != null and cell != _person_cell:
		return
	_person_cell = null
	person_card.visible = false

## The card beside `row` (global): right of it where the screen has room, else left of it, never over it.
func place_person_card(row: Rect2) -> void:
	person_card.reset_size()
	var extent: Vector2 = person_card.get_combined_minimum_size()
	var bounds: Rect2 = get_viewport_rect()
	var corner := Vector2(row.end.x + 6.0, row.position.y)
	if corner.x + extent.x > bounds.end.x - 4.0:
		corner.x = row.position.x - extent.x - 6.0
	corner.y = clampf(corner.y, bounds.position.y + 4.0, maxf(bounds.position.y + 4.0, bounds.end.y - extent.y - 4.0))
	person_card.global_position = corner
	person_card.size = extent

func make_cell(role: String, side: float) -> Control:
	var control: Control = ItemSlot.new(side)
	control.role = role
	control.window = self
	return control

# -- Showing --------------------------------------------------------------------------------------

## Draws everything again from the model.
func refresh() -> void:
	refresh_equipment()
	refresh_carried()
	refresh_tabs()
	refresh_ground()
	refresh_people()

func refresh_equipment() -> void:
	doll.item_stats = stats()
	doll.item_database = item_database
	doll.show_items(model.equipment)
	# Whatever no cell of the doll takes -- a label a newer MUME words differently, a third thing held -- stands in a
	# row of its own, so that nothing worn goes unseen.
	for child: Node in other_row.get_children():
		child.queue_free()
	var other: Array = doll.arrangement.get("other", [])
	for index: int in other:
		var control: Control = make_cell("equipment", DOLL_CELL)
		control.slot = str(model.equipment[index].get("slot", ""))
		put(control, model.equipment[index], index)
		other_row.add_child(control)
	other_row.visible = not other.is_empty()
	equipment_note.text = "" if model.equipment_known else "Equipment not known yet"

func refresh_carried() -> void:
	carried_note.text = "Not known yet" if not model.inventory_known else ""

func rename_tabs(renamed: Dictionary[String, String]) -> void:
	shown_tab = renamed.get(shown_tab, shown_tab)
	previous_storage_tab = renamed.get(previous_storage_tab, previous_storage_tab)
	_bulk_tab = renamed.get(_bulk_tab, _bulk_tab)
	_tab_ids.assign(_tab_ids.map(func(id: String) -> String: return renamed.get(id, id)))
	if selected_source.has("tab"):
		var from: String = str(selected_source["tab"])
		selected_source["tab"] = renamed.get(from, from)
		if targets != null and targets.selection_kind() == TargetState.KIND_CONTAINER_ITEM:
			_publish_selection(selected_source)
	for held: Dictionary in [scroll_positions, tab_states]:
		var was: Dictionary = held.duplicate()
		for id: String in renamed:
			held.erase(id)
		for id: String in renamed:
			if was.has(id):
				held[renamed[id]] = was[id]

func refresh_tabs() -> void:
	var wanted: String = shown_tab
	tab_bar.clear_tabs()
	_tab_ids.assign([""])
	tab_bar.add_tab("Inventory (%d)" % count_of(model.inventory) if model.inventory_known else "Inventory")
	for tab: Dictionary in model.tabs:
		var known: Dictionary = model.contents_of(str(tab.id))
		var suffix: String = ""
		if model.contents_complete(str(tab.id)):
			suffix = " (%d)" % count_of(known["items"])
		elif known.get("complete") == false and known.get("closed") != true:
			suffix = " (partial)"
		tab_bar.add_tab(tab_title(tab) + suffix)
		_tab_ids.append(str(tab.id))
	_tab_ids.append(GROUND_TAB)
	tab_bar.add_tab("Ground")
	var at: int = maxi(0, _tab_ids.find(wanted))
	choose_tab(at, false)

## A tab's title: the container's noun ("Pouch"), numbered among its namesakes ("Pouch 2"); a sable pouch keeps
## its short name, "Sable pouch", as players call it a sable (FIX.221: the tab said "Sable", its first word).
func tab_title(tab: Dictionary) -> String:
	var word: String = str(tab.keyword).capitalize()
	if "sable" in str(tab.name).to_lower() and str(tab.keyword) != "sable":
		word = "Sable " + str(tab.keyword)
	var id: String = str(tab.id)
	if tab.source == "room":
		# One lying here, by what a command names it: "Corpse", "Corpse 2" for "2.corpse" (FIX.819).
		var place: String = str(tab.get("target", "")).get_slice(".", 0)
		return word if not place.is_valid_int() else "%s %s" % [word, place]
	if id.ends_with("|1") or tab.source == "listing":
		return word
	return "%s %s" % [word, id.get_slice("|", 2)]

func maximize_ground() -> void:
	choose_tab(_tab_ids.find(GROUND_TAB), false)

func restore_ground() -> void:
	choose_tab(maxi(0, _tab_ids.find(previous_storage_tab)), false)

func choose_tab(at: int, clicked: bool) -> void:
	if at < 0 or at >= _tab_ids.size():
		return
	var next_tab: String = _tab_ids[at]
	var changed: bool = shown_tab != next_tab
	if changed:
		scroll_positions[shown_tab] = storage.scroll_vertical
		tab_states[shown_tab] = {"query": search.text, "category": categories.selected, "sort": sorting.selected}
		var saved: Dictionary = tab_states.get(next_tab, {})
		search.text = str(saved.get("query", ""))
		categories.select(int(saved.get("category", 0)))
		sorting.select(int(saved.get("sort", 0)))
		storage.query = search.text.strip_edges()
		storage.category = _category_ids[categories.selected]
		storage.sort_mode = sorting.selected
	var maximize: bool = next_tab == GROUND_TAB
	if maximize and not ground_maximized:
		previous_storage_tab = shown_tab
	ground_maximized = maximize
	ground_panel.visible = not maximize
	share_split()
	ground_restore.visible = maximize
	search.placeholder_text = "Search ground…" if maximize else "Search…"
	shown_tab = next_tab
	tab_bar.current_tab = at
	if container_target != null and not shown_tab.is_empty() and not maximize:
		container_target.tab = shown_tab
	var listing: Dictionary = model.contents_of(shown_tab)
	var items: Array = ground_items if maximize else model.inventory if shown_tab.is_empty() else listing.get("items", [])
	var role: String = "ground" if maximize else "inventory" if shown_tab.is_empty() else "container"
	storage.set_items(items, role, "" if maximize else shown_tab)
	if changed:
		storage.scroll_vertical = int(scroll_positions.get(shown_tab, 0))
		storage.render_visible()
	look_button.visible = not shown_tab.is_empty() and not maximize
	update_storage_note()
	if clicked and not shown_tab.is_empty() and not maximize and listing.is_empty() and controller != null:
		# The window's own look at a tab opened with nothing listed: said in the Log (FIX.213).
		controller.call("look_in", shown_tab, AutoCommands.SOURCE_INVENTORY)

func filter_storage() -> void:
	storage.query = search.text.strip_edges()
	storage.category = _category_ids[categories.selected]
	storage.sort_mode = sorting.selected
	storage.scroll_vertical = 0
	storage.rebuild()
	update_storage_note()

func update_storage_note() -> void:
	var listing: Dictionary = model.contents_of(shown_tab)
	bulk_button.visible = not shown_tab.is_empty() and not ground_maximized and controller != null and controller.has_method("get_all") and bool(controller.get("confirmed_mode"))
	bulk_button.disabled = bool(listing.get("closed", false)) or listing.get("complete") == false
	var from: String = tab_title(model.tab_of(shown_tab)) if not shown_tab.is_empty() and not model.tab_of(shown_tab).is_empty() else ""
	bulk_button.get_popup().set_item_text(0, get_all_words(from, count_of(listing.get("items", [])) if model.contents_complete(shown_tab) else -1))
	bulk_button.get_popup().set_item_text(1, "Get all matching a keyword from %s…" % from if not from.is_empty() else "Get all matching a keyword…")
	look_button.text = "Open" if bool(listing.get("closed", false)) and controller != null and controller.has_method("open_container") and bool(controller.get("confirmed_mode")) else "Examine" if controller != null and controller.has_method("get_all") and bool(controller.get("confirmed_mode")) else "Look in"
	if ground_maximized:
		if storage.entries.is_empty():
			container_note.text = "Ground · " + ("Empty" if controller != null and controller.has_method("demo_drop") else "Contents not loaded")
		elif storage.order.is_empty():
			container_note.text = "Ground · No matching items"
		else:
			container_note.text = "Ground · %d rows · %d items" % [storage.order.size(), storage.visible_quantity()]
		return
	if not shown_tab.is_empty() and listing.is_empty():
		container_note.text = unread_words()
	elif shown_tab.is_empty() and not model.inventory_known:
		container_note.text = "Contents not loaded"
	elif bool(listing.get("closed", false)) and not shown_tab.is_empty():
		container_note.text = "Contents not loaded · container is closed"
	elif listing.get("complete") == false:
		container_note.text = "Partial listing · Examine again"
	elif storage.entries.is_empty():
		container_note.text = "Empty"
	elif listing.get("listingMode") == "grouped":
		container_note.text = "Grouped listing · Examine for item order"
	elif storage.order.is_empty():
		container_note.text = "No matching items"
	else:
		container_note.text = "%d rows · %d items" % [storage.order.size(), storage.visible_quantity()]
	if shown_tab.is_empty() and model.inventory_known and model.char_items != null and not model.char_items.carried_note().is_empty():
		container_note.text = model.char_items.carried_note()

func unread_words() -> String:
	if controller != null and controller.has_method("waits_to_look") and bool(controller.call("waits_to_look", shown_tab)):
		return "Contents not loaded · waiting to look inside"
	if controller != null and controller.has_method("looks_into") and bool(controller.call("looks_into", shown_tab)):
		return "Contents not loaded · looking inside…"
	return "Not looked inside yet"

func held_or(otherwise: String, source: Dictionary, target: Dictionary = {}) -> String:
	var held: String = str(controller.call("held_words", source, target)) if controller != null and controller.has_method("held_words") else ""
	return held if not held.is_empty() else otherwise

## How many things `items` are, a stack counted by its count.
static func count_of(items: Array) -> int:
	var things: int = 0
	for item: Variant in items:
		things += maxi(1, int((item as Dictionary).get("count", 1))) if item is Dictionary else 1
	return things

## Get all's words: the count where the listing is known ("Get all 5 from Pouch"), else only the container.
static func get_all_words(from: String, count: int) -> String:
	var words: String = "Get all" if count < 0 else "Get all %d" % count
	return words + (" from " + from if not from.is_empty() else "")

func put(cell: Control, item: Dictionary, index: int) -> void:
	if item.is_empty():
		cell.show_item({}, -1)
		return
	var info: Dictionary = classifier.classify(str(item.get("name", "")))
	# In a shop, what the keeper said to an Offer stands beside the carried row (FEAT.32).
	if cell.role == "inventory" and controller != null and controller.has_method("offer_line"):
		var line: String = str(controller.call("offer_line", index))
		if not line.is_empty():
			item = item.duplicate()
			item["offer"] = line
	cell.show_item(item, index, info, classifier.item_texture(str(item.get("name", "")), str(info.icon)))

func refresh_ground() -> void:
	ground_browser.set_items(ground_items, "ground")
	# The drawer's frame only where something lies there; the note under its label says why it is empty.
	ground_browser.visible = not ground_items.is_empty()
	label_ground()
	if ground_maximized:
		storage.set_items(ground_items, "ground")
		update_storage_note()

## The Ground drawer's label (FEAT.434): its name, how many things lie there, and whether it is open.
func label_ground() -> void:
	ground_toggle.text = "Ground (%d) %s" % [count_of(ground_items), "▾" if ground_toggle.button_pressed else "▸"]

func present_people() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for person: Dictionary in people:
		if bool(person.get("present", false)):
			result.append(person)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var rank_a: int = person_rank(a)
		var rank_b: int = person_rank(b)
		return str(a.name).naturalnocasecmp_to(str(b.name)) < 0 if rank_a == rank_b else rank_a < rank_b)
	return result

static func person_rank(person: Dictionary) -> int:
	if bool(person.get("group", false)):
		return 0
	return 1 if person.get("kind", "") == "player" else 2

func refresh_people() -> void:
	var entries: Array[Dictionary] = []
	for person: Dictionary in present_people():
		if hide_mobs.button_pressed and person.get("kind", "") == "mob":
			continue
		var badge: String = "Group" if person.get("group", false) else ("Player" if person.get("kind", "") == "player" else "Mob" if person.get("kind", "") == "mob" else "Here")
		entries.append({"name": person.name, "recipient_id": person.id, "badge": badge, "count": 1})
	room_browser.query = room_search.text.strip_edges()
	room_browser.set_items(entries, "recipient")
	# The rows were redrawn: the card follows whoever is now under the pointer's row, or goes.
	if _person_cell != null:
		if is_instance_valid(_person_cell) and _person_cell.visible and _person_cell.role == "recipient":
			show_person(_person_cell)
		else:
			hide_person()
	room_button.text = "Room (%d) %s" % [present_people().size(), "◂" if room_panel.visible else "▸"]

## A serialized operation's progress (Inventory's operations): Cancel remaining shows while one runs and names how many
## steps are not yet sent ("Cancel remaining 3"); none left, it only stops waiting for the step sent.
func show_operation(active: bool, left: int) -> void:
	cancel_button.visible = active
	cancel_button.text = "Cancel remaining %d" % left if left > 0 else "Stop waiting"

func say(text: String, colour: Color = HudStyle.ink(null, &"text_dim")) -> void:
	status.text = text
	status.add_theme_color_override("font_color", colour)

# -- Dragging ---------------------------------------------------------------------------------------

## Whether `data`, dragged out of a cell, may land on `cell`: only while this client may send
## commands, and only where the drop means a command.
func can_drop(cell: Control, data: Dictionary) -> bool:
	return can_transfer(data, drop_target(cell))

func drop_target(cell: Control) -> Dictionary:
	if cell.role == "equipment" and cell.slot == "belt" and cell.index >= 0:
		var tab_id: String = model.tab_for("equipment", cell.index)
		if not tab_id.is_empty():
			return {"role": "container", "tab": tab_id}
	return cell.target()

func can_transfer(data: Dictionary, target: Dictionary, preview: bool = false) -> bool:
	if str(data.get("kind", "")) != "mume_item" or controller == null:
		return false
	var current: Dictionary = {}
	if data.get("role") == "ground":
		var index: int = int(data.get("index", -1))
		if index >= 0 and index < ground_items.size():
			current = ground_items[index]
	else:
		current = model.item_at(data)
	if current.is_empty() or current.get("name") != data.get("name"):
		return false
	if data.has("observed_item") and data.observed_item != current:
		return false
	# Ground moves are direct pickups, to the carried list or onto the figure (get, then wear, wield or hold: FIX.819).
	if data.get("role") == "ground":
		if target.get("role") not in ["inventory", "equipment"]:
			return false
		var into: Dictionary = model.item_at(target)
		if not into.is_empty() and classifier.classify(str(into.get("name", ""))).container:
			return false
	if target.get("role") in ["ground", "drop"] and data.get("role") != "inventory":
		return false
	# The oil flask onto a lantern, worn or carried (FEAT.31): a fill, whatever the drag would otherwise mean.
	if fills(data, target):
		return controller.has_method("fill_lantern") and bool(controller.call("driving"))
	# The shop's Sell target takes what is carried (not in a container, not worn: FEAT.32).
	if target.get("role") == "sell":
		return data.get("role") == "inventory" and controller.has_method("sell_item") and bool(controller.call("driving"))
	if controller.has_method("demo_can_drop"):
		return controller.call("demo_can_drop", data, target)
	if target.get("role") == "recipient" and controller.has_method("can_give_to"):
		return data.get("role") == "inventory" and bool(controller.call("can_give_to", str(target.get("tab", ""))))
	if not bool(controller.call("driving")):
		return false
	if preview and controller.has_method("preview_command_for"):
		return not str(controller.call("preview_command_for", data, command_target(target))).is_empty()
	return not transfer_command(data, command_target(target)).is_empty()

func transfer_command(source: Dictionary, target: Dictionary) -> String:
	if controller != null and controller.has_method("command_for"):
		return str(controller.call("command_for", source, target))
	return model.command_for(source, target)

func command_target(target: Dictionary) -> Dictionary:
	return {"role": "drop"} if target.get("role") == "ground" else target

func drop(cell: Control, data: Dictionary) -> void:
	transfer(data, drop_target(cell))

func transfer(data: Dictionary, target: Dictionary) -> void:
	if not can_transfer(data, target):
		return
	if fills(data, target):
		fill_onto(data, target)
	elif controller.has_method("demo_drop"):
		controller.call("demo_drop", data, target)
	elif target.get("role") == "recipient" and controller.has_method("begin_give"):
		give_dropped(data, target)
	else:
		var actual: Dictionary = command_target(target)
		if moves_stack(data, actual) and bool(data.get("ask_amount", false)):
			ask_amount(data, actual)
		elif moves_stack(data, actual) or actual.get("role") == "sell":
			move_copies(data, actual, maxi(1, int(data.get("count", 1))))
		else:
			controller.call("perform", transfer_command(data, actual), data, actual)
	clear_selection()

func clear_selection() -> void:
	var had: bool = not selected_source.is_empty()
	selected_source.clear()
	doll.selected_source = {}
	actions_button.disabled = true
	refresh_action_bar()
	_redraw_slots()
	if had and targets != null and targets.selection_kind() in [TargetState.KIND_INVENTORY, TargetState.KIND_EQUIPMENT, TargetState.KIND_CONTAINER_ITEM, TargetState.KIND_ROOM_ITEM]:
		targets.clear_selection()

func show_shop(keeper: String) -> void:
	sell_cell.visible = not keeper.is_empty()
	if keeper == _keeper:
		return
	_keeper = keeper
	refresh_action_bar()

func give_dropped(data: Dictionary, target: Dictionary, amount: int = 0) -> void:
	if not bool(controller.call("begin_give", str(target.get("tab", "")))):
		return
	var whole: int = amount if amount > 0 else maxi(1, int(data.get("count", 1)))
	if amount <= 0 and whole > 1 and bool(data.get("ask_amount", false)):
		ask_amount(data, {"role": "give"})
	else:
		move_copies(data, {"role": "give"}, whole)

## Whether a drop of `data` on `target` moves a whole stack (FEAT.25 decision 30): a row of more than one put, got,
## dropped, picked up, given or sold. Wearing, wielding and removing are of one thing.
func moves_stack(data: Dictionary, target: Dictionary) -> bool:
	if int(data.get("count", 1)) <= 1 or str(data.get("role", "")) == "equipment":
		return false
	return str(target.get("role", "")) in ["drop", "ground", "container", "inventory", "sell", "give", "recipient"]

## `amount` copies of the stack `source` moved to `target`: each copy its own command (Inventory.commands_for()), a
## sale one shop.sell of them all (Inventory.sell_item()).
func move_copies(source: Dictionary, target: Dictionary, amount: int) -> void:
	if controller == null:
		return
	var moved: Dictionary = source.duplicate(true)
	moved["members"] = stack_members(source)
	moved["amount"] = amount
	match str(target.get("role", "")):
		"sell":
			controller.call("sell_item", moved)
		"give":
			give_item.emit(moved)
		_:
			if not controller.has_method("commands_for"):
				controller.call("perform", transfer_command(source, target), source, target)
				return
			var commands: Array = controller.call("commands_for", moved, target, moved["members"], amount)
			if commands.is_empty():
				say(held_or("Cannot tell which ones to move; use the command line.", source, target), HudStyle.ink(null, &"warning"))
			else:
				controller.call("perform_all", commands, source, target)

## The rows the Stacked view drew as the one row `source` was dragged from (its own index first); just that row where
## nothing was stacked with it.
func stack_members(source: Dictionary) -> Array[int]:
	var index: int = int(source.get("index", -1))
	var role: String = str(source.get("role", ""))
	var browser: Browser = ground_browser if role == "ground" and not ground_maximized else storage
	var members: Array[int] = [index]
	if browser.role != role or (role == "container" and browser.tab != str(source.get("tab", ""))):
		return members
	for other: Variant in browser.representatives:
		if int(other) != index and int(browser.representatives[other]) == index:
			members.append(int(other))
	return members

## Whether `data` is the oil flask dropped on a lantern, worn or carried (FEAT.31).
func fills(data: Dictionary, target: Dictionary) -> bool:
	if str(data.get("role", "")) not in ["inventory", "equipment"] or str(target.get("role", "")) not in ["inventory", "equipment"]:
		return false
	if not model.is_oil(model.item_at(data)):
		return false
	var lantern: Dictionary = model.item_at(target)
	return not lantern.is_empty() and model.is_lantern(lantern)

## The flask dropped on a lantern: `fill <N.lantern> <flask>` for that very lantern; where it is one of several alike
## in one row (MUME grouped them, or the Stacked view did), which one is not known, so the chooser asks.
func fill_onto(flask: Dictionary, target: Dictionary) -> void:
	var lantern: Dictionary = model.item_at(target)
	var role: String = str(target.get("role", ""))
	var alike: bool = int(lantern.get("count", 1)) > 1
	if role == "inventory":
		alike = alike or stack_members({"role": "inventory", "index": int(target.get("index", -1))}).size() > 1
	if alike:
		choose_lantern(flask)
	else:
		controller.call("fill_lantern", flask, {"role": role, "index": int(target.get("index", -1))})

## The chooser of FEAT.31: every lantern worn or carried, in MUME's order, with where it is; the one chosen is filled
## from `flask`. With none, the window says so.
func choose_lantern(flask: Dictionary) -> void:
	_fill_flask = flask.duplicate(true)
	_fill_choices = model.lanterns()
	fill_menu.clear()
	if _fill_choices.is_empty():
		var held: String = ""
		for index: int in range(model.inventory.size()):
			if held.is_empty() and model.is_lantern(model.inventory[index]):
				held = held_or("", {"role": "inventory", "index": index})
		say(held if not held.is_empty() else "No lantern worn or carried.")
		return
	for i: int in range(_fill_choices.size()):
		fill_menu.add_item(str(_fill_choices[i]["label"]), i)
	if is_inside_tree():
		WindowPlace.menu_at(fill_menu, get_viewport().get_mouse_position())

func refresh_storage() -> void:
	storage.render_visible()

func tab_ids() -> Array[String]:
	return _tab_ids

func tab_target(index: int) -> Dictionary:
	if _tab_ids[index] == GROUND_TAB:
		return {"role": "ground"}
	return {"role": "inventory", "index": -1} if _tab_ids[index].is_empty() else {"role": "container", "tab": _tab_ids[index]}

func _can_drop_tab(at: Vector2, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var index: int = tab_bar.get_tab_idx_at_point(at)
	if index < 0 or index >= _tab_ids.size():
		return false
	var accepted: bool = can_transfer(data, tab_target(index))
	if accepted and shown_tab != _tab_ids[index]:
		choose_tab(index, false)
	return accepted

func _drop_tab(at: Vector2, data: Variant) -> void:
	if _can_drop_tab(at, data):
		transfer(data, tab_target(tab_bar.get_tab_idx_at_point(at)))

func tooltip_for(cell: Control, pointed: bool = true) -> Control:
	if cell.role == "recipient":
		return null # a person has the person card (show_person()), not an item's
	var own: Dictionary = {}
	if controller != null and controller.has_method("own_examine"):
		own = controller.call("own_examine", cell, pointed)
	var card: PanelContainer = ItemTooltip.for_item(cell.item, classifier, stats(), item_database, own, cell.info)
	if not own.is_empty():
		_own_card = card
		_own_cell = cell
	return card

## A set's examine words came (FEAT.56): the card the pointer still rests on is built again in place, with no examine
## sent for it, and its window fitted to it.
func refresh_own_card() -> void:
	if not is_instance_valid(_own_card) or not is_instance_valid(_own_cell) or not _own_card.is_inside_tree():
		return
	var card: Control = _own_card
	var fresh: Control = tooltip_for(_own_cell, false)
	_own_card = card
	if fresh == null:
		return
	for old: Node in _own_card.get_children():
		_own_card.remove_child(old)
		old.queue_free()
	for part: Node in fresh.get_children():
		fresh.remove_child(part)
		_own_card.add_child(part)
	fresh.free()
	_own_card_refreshed += 1
	# The tooltip's own popup, never the game's window.
	var host: Window = _own_card.get_window()
	if host is Popup:
		host.reset_size()

## The gear stats, read from data/items/item_stats.json the first time a card wants them; empty where the file
## is not there.
func stats() -> ItemStats:
	if item_stats == null:
		item_stats = ItemStats.loaded()
	return item_stats

## The cell showing the item at `index` of a role's list, for the tests and the feature.
func cell_for(role: String, index: int, tab: String = "") -> Control:
	match role:
		"inventory":
			if not shown_tab.is_empty():
				choose_tab(0, false)
			return storage.cell_for(index)
		"container":
			if not tab.is_empty() and shown_tab != tab:
				choose_tab(_tab_ids.find(tab), false)
			return storage.cell_for(index)
		"ground":
			return storage.cell_for(index) if ground_maximized else ground_browser.cell_for(index)
		"equipment":
			for cell: Control in equipment_cells:
				if cell.index == index:
					return cell
	return null

## The doll's cell for a slot id and which of its cells. MUME's hand slots name the Hand that shows them: "wielded",
## "held" or "light" the Hand with such an item (the `place`th), else the first free Hand, else the right; "shield"
## the left Hand or the buckler's cell, whichever has it, else the left Hand.
func slot_cell(slot: String, place: int = 0) -> Control:
	if slot in ["wielded", "held", "light", "shield"]:
		var found: Array[Control] = []
		for cell: Control in [doll.hand("right"), doll.hand("left"), doll.cell("buckler")]:
			if cell.index >= 0 and cell.index < model.equipment.size() and Model.cell_of(model.equipment[cell.index]) == slot \
					and not cell.shared:
				found.append(cell)
		if place < found.size():
			return found[place]
		if slot == "shield":
			return doll.hand("left")
		for cell: Control in [doll.hand("right"), doll.hand("left")]:
			if cell.is_empty():
				return cell
		return doll.hand("right")
	return doll.cell(slot, place)

# -- Alternatives to dragging ---------------------------------------------------------------

func build_actions() -> void:
	bulk_dialog.title = "Get all matching items"
	bulk_dialog.ok_button_text = "Get items"
	add_child(bulk_dialog)
	var bulk_body := VBoxContainer.new()
	bulk_dialog.add_child(bulk_body)
	bulk_body.add_child(HudStyle.text("MUME keyword (for example: flask)", HudStyle.BODY_SIZE))
	bulk_keyword.placeholder_text = "flask"
	bulk_keyword.custom_minimum_size.x = 410
	bulk_body.add_child(bulk_keyword)
	bulk_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bulk_preview.custom_minimum_size = Vector2(410, 64)
	bulk_body.add_child(bulk_preview)
	bulk_keyword.text_changed.connect(func(_text: String) -> void: update_bulk_preview())
	bulk_dialog.confirmed.connect(func() -> void:
		var tab: Dictionary = model.tab_of(_bulk_tab)
		if tab.is_empty() or model.item_at({"role": tab.get("source"), "index": tab.get("index", -1)}) != _bulk_container:
			say("Container changed. Reopen Get to choose its current contents.", HudStyle.ink(null, &"warning"))
			return
		controller.call("get_all", _bulk_tab, bulk_keyword.text))
	fill_menu.name = "FillChooser"
	add_child(fill_menu)
	fill_menu.id_pressed.connect(func(id: int) -> void:
		if id >= 0 and id < _fill_choices.size() and controller != null:
			controller.call("fill_lantern", _fill_flask, _fill_choices[id]))
	add_child(context_menu)
	context_menu.id_pressed.connect(func(id: int) -> void:
		if id >= 100:
			run_quick_action(id - 100)
		elif id == 3:
			target_selected_item()
		else:
			open_destinations(["move", "equip", "give"][id]))

	destination_dialog.title = "Choose a destination"
	destination_dialog.ok_button_text = "Move here"
	destination_dialog.min_size = Vector2i(460, 380)
	add_child(destination_dialog)
	var body := VBoxContainer.new()
	destination_dialog.add_child(body)
	destination_search.placeholder_text = "Search destinations…"
	destination_search.clear_button_enabled = true
	destination_search.text_changed.connect(func(_q: String) -> void: filter_destinations())
	body.add_child(destination_search)
	destination_list.custom_minimum_size = Vector2(430, 270)
	destination_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(destination_list)
	# Then the source and where it goes, the amount of a stack, and the action named by what it does (FEAT.434).
	destination_line.name = "DestinationLine"
	destination_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(destination_line)
	var amount_row := HBoxContainer.new()
	amount_row.add_child(HudStyle.text("How many", HudStyle.SMALL_SIZE, &"text_dim"))
	destination_amount.name = "DestinationAmount"
	destination_amount.min_value = 1
	destination_amount.rounded = true
	destination_amount.value_changed.connect(func(_v: float) -> void: name_destination_action())
	amount_row.add_child(destination_amount)
	body.add_child(amount_row)
	destination_list.item_selected.connect(func(_i: int) -> void:
		destination_dialog.get_ok_button().disabled = false
		name_destination_action())
	destination_list.item_activated.connect(func(_i: int) -> void: commit_destination())
	destination_dialog.confirmed.connect(commit_destination)

func open_bulk_dialog() -> void:
	_bulk_tab = shown_tab
	var tab: Dictionary = model.tab_of(_bulk_tab)
	_bulk_container = model.item_at({"role": tab.get("source"), "index": tab.get("index", -1)}).duplicate(true)
	var selected: Dictionary = model.item_at(selected_source)
	bulk_keyword.text = classifier.keyword(str(selected.get("name", "")), int(selected.get("count", 1))) if selected_source.get("role") == "container" and selected_source.get("tab") == _bulk_tab else ""
	update_bulk_preview()
	WindowPlace.popup(bulk_dialog, Vector2i(440, 180))
	bulk_keyword.grab_focus()

func update_bulk_preview() -> void:
	var word: String = bulk_keyword.text.strip_edges().to_lower()
	bulk_dialog.get_ok_button().disabled = WordLists.compiled("^[a-z][a-z0-9]*(?:-[a-z][a-z0-9]*)*$").search(word) == null
	# The keyword and the container first (FEAT.434): the title and the button say what goes from where.
	var tab: Dictionary = model.tab_of(_bulk_tab)
	var from: String = tab_title(tab) if not tab.is_empty() else "this container"
	bulk_dialog.title = "Get all %s from %s" % [word if not word.is_empty() else "…", from]
	bulk_dialog.ok_button_text = "Get all.%s" % word if not word.is_empty() else "Get all"
	var command: String = SubjectVerbs.get_all_from(model.container_target(_bulk_tab), word)
	bulk_preview.text = "%s\nTakes every matching item in this container, including different stacks. Search filters do not limit this command." % command

func select_item(cell: Control, shift: bool = false) -> void:
	if give_mode():
		if give_receipt.is_pending():
			return
		if cell.role == "inventory":
			var source: Dictionary = cell.source()
			source.kind = "mume_item"
			if int(source.get("count", 1)) > 1 and shift:
				ask_amount(source, {"role": "give"})
			else:
				move_copies(source, {"role": "give"}, int(source.get("count", 1)))
		else:
			say("Only what you carry can be given.")
		return
	selected_source = cell.source()
	selected_source.kind = "mume_item"
	doll.selected_source = selected_source
	_publish_selection(selected_source)
	actions_button.disabled = false
	for cell_view: Control in equipment_cells + storage.pool + ground_browser.pool:
		cell_view.queue_redraw()
	refresh_action_bar()
	if cell.role == "ground" and controller != null and controller.has_method("pickup_hint"):
		say(str(controller.call("pickup_hint", selected_source)))
	else:
		say(held_or("%s · Actions or right-click to move" % str(cell.item.get("name", "")), selected_source))

func click_acts(cell: Control) -> bool:
	return cell.role == "ground" and ground_maximized and not give_mode()

func press_ground_row(cell: Control, press: InputEventMouseButton) -> void:
	if not bool(cell.item.get("container", false)):
		collect_actions()
		run_quick_action(0)
	elif controller != null and controller.has_method("press_ground"):
		controller.call("press_ground", cell.source(), press)

func context_for(cell: Control) -> void:
	if give_mode():
		return
	select_item(cell)
	show_actions_menu()

func show_actions_menu() -> void:
	collect_actions()
	WindowPlace.menu_at(context_menu, get_viewport().get_mouse_position())

func collect_actions() -> void:
	_menu_source = selected_source.duplicate(true)
	quick_actions.clear()
	context_menu.clear()
	var role: String = str(_menu_source.get("role", ""))
	var item: Dictionary = model.item_at(_menu_source)
	if role == "ground":
		add_quick_action("Pick up", {"role": "inventory", "index": -1})
		add_room_container_actions()
	elif role == "equipment":
		add_quick_action("Remove", {"role": "inventory", "index": -1})
		add_use_action()
		add_grip_action(item)
	elif role in ["inventory", "container"] and not item.is_empty():
		if role == "container":
			add_quick_action("Get", {"role": "inventory", "index": -1})
		var info: Dictionary = classifier.classify(str(item.get("name", "")))
		var weapon: bool = info.get("category") == "weapon"
		# The server chooses the default wear position. The demo uses its known fixture slot.
		var slot: String = "wielded" if weapon else "auto"
		if controller != null and controller.has_method("demo_drop") and slot == "auto":
			slot = str(info.get("slot", ""))
		add_quick_action("Wield" if weapon else "Wear", {"role": "equipment", "slot": slot})
		# Only where the weapon is known to allow both modes (decision 14); a plain Wield is one-handed.
		if weapon and role == "inventory" and EquipmentDoll.allows_both_modes(str(item.get("name", "")), stats()):
			add_quick_action("Wield two-handed", {"role": "equipment", "slot": "two_handed"})
		add_quick_action("Hold", {"role": "equipment", "slot": "held"})
		if role == "inventory":
			add_use_action()
			add_quick_action("Drop", {"role": "ground"})
			add_shop_actions()
	add_item_actions()
	context_menu.add_separator()
	context_menu.add_item("Move to…", 0)
	if role in ["inventory", "container"]:
		context_menu.add_item("Choose wear slot…", 1)
	# Live giving is not implemented; do not offer an empty destination chooser.
	if controller != null and (controller.has_method("demo_drop") or controller.has_method("begin_give")) and role == "inventory":
		context_menu.add_item("Give to…", 2)
	if targets != null and role in ["inventory", "equipment", "ground"]:
		context_menu.add_item("Set as combat target", 3)

func _selection_info_for(source: Dictionary) -> Dictionary:
	var role: String = str(source.get("role", ""))
	var idx: int = int(source.get("index", -1))
	var item: Dictionary = ground_items[idx] if role == "ground" and idx >= 0 and idx < ground_items.size() else model.item_at(source)
	var item_name: String = str(item.get("name", source.get("name", ""))).strip_edges()
	var raw_word: String = ""
	var kind: StringName = TargetState.KIND_NONE
	var container_name: String = ""
	var thing_idx: int = -1
	if role == "inventory":
		kind = TargetState.KIND_INVENTORY
		raw_word = model.carried_word(idx) if idx >= 0 else ""
	elif role == "equipment":
		kind = TargetState.KIND_EQUIPMENT
		raw_word = model.worn_word(idx) if idx >= 0 else ""
	elif role == "ground":
		kind = TargetState.KIND_ROOM_ITEM
		thing_idx = TypedRead.int_of(item, "index", idx)
		if controller != null and controller.has_method("ground_target") and idx >= 0:
			raw_word = str(controller.call("ground_target", idx))
	elif role == "container":
		kind = TargetState.KIND_CONTAINER_ITEM
		var tab_id: String = str(source.get("tab", ""))
		container_name = model.container_target(tab_id)
		if container_name.is_empty():
			container_name = tab_id
	var qualified: String = TargetState.qualify_word(kind, raw_word)
	var title: String = item_name if not item_name.is_empty() else raw_word
	if role == "equipment" and not title.is_empty():
		title += " (worn)"
	return {
		"kind": kind,
		"word": qualified,
		"raw_word": raw_word,
		"title": title,
		"thing": thing_idx,
		"container": container_name,
		"source": source.duplicate(true),
	}

func _publish_selection(source: Dictionary) -> void:
	if targets == null:
		return
	var info: Dictionary = _selection_info_for(source)
	var kind: StringName = StringName(str(info.get("kind", "")))
	if kind == TargetState.KIND_NONE:
		return
	targets.select_thing(kind, info)

func target_selected_item() -> void:
	if targets == null or _menu_source.is_empty():
		return
	var info: Dictionary = _selection_info_for(_menu_source)
	var kind: StringName = StringName(str(info.get("kind", "")))
	if kind in [TargetState.KIND_INVENTORY, TargetState.KIND_EQUIPMENT, TargetState.KIND_ROOM_ITEM] \
			and not str(info.get("word", "")).is_empty():
		targets.target_thing(kind, info)

func build_action_bar(column: VBoxContainer) -> void:
	action_bar.name = "ActionBar"
	action_bar.add_theme_constant_override("h_separation", 8)
	action_bar.visible = false
	column.add_child(action_bar)
	custom_row.name = "CustomCommand"
	custom_row.visible = false
	custom_field.placeholder_text = "Custom cmd: $item, $target"
	custom_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_field.text_submitted.connect(func(_text: String) -> void: run_custom())
	custom_row.add_child(custom_field)
	HudStyle.soft_button(custom_run, "Run")
	HudStyle.keep_keys_away(custom_run)
	custom_run.pressed.connect(run_custom)
	custom_row.add_child(custom_run)
	column.add_child(custom_row)
	HudStyle.soft_button(more_button, "More ▾")
	HudStyle.keep_keys_away(more_button)
	more_button.pressed.connect(show_actions_menu)
	more_button.visible = false
	action_bar.add_child(more_button)

func refresh_action_bar() -> void:
	for child: Node in action_bar.get_children():
		if child != more_button:
			action_bar.remove_child(child)
			child.queue_free()
	var chosen: bool = not selected_source.is_empty() and not give_mode()
	action_bar.visible = chosen
	custom_row.visible = chosen and controller != null and controller.has_method("run_custom")
	if not chosen:
		more_button.visible = false
		return
	collect_actions()
	var ranked: Array[Dictionary] = []
	for at: int in range(context_menu.item_count):
		var id: int = context_menu.get_item_id(at)
		if id >= 100 and not context_menu.is_item_disabled(at):
			ranked.append({"id": id, "text": context_menu.get_item_text(at), "rank": action_rank(quick_actions[id - 100])})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rank"] < b["rank"] or (a["rank"] == b["rank"] and a["id"] < b["id"]))
	for entry: Dictionary in ranked.slice(0, BAR_SHOWN):
		var button := Button.new()
		HudStyle.soft_button(button, str(entry["text"]))
		HudStyle.keep_keys_away(button)
		button.pressed.connect(run_quick_action.bind(int(entry["id"]) - 100))
		action_bar.add_child(button)
	if more_button.get_parent() != action_bar:
		action_bar.add_child(more_button)
	action_bar.move_child(more_button, -1)
	more_button.visible = true

func action_rank(action: Dictionary) -> int:
	if action.has("shop"):
		return 0
	if action.has("verb"):
		return 4 if action["verb"] == "consider" else 1
	if action.has("room_container") or action.has("grip"):
		return 1
	if action.get("use", false):
		return 3
	return 2

func run_custom() -> void:
	if controller == null or not controller.has_method("run_custom") or custom_field.text.strip_edges().is_empty():
		return
	if bool(controller.call("run_custom", custom_field.text, selected_source.duplicate(true))):
		custom_field.text = ""

## A corpse or a container lying on the ground: Look in opens its tab here, Get all takes everything out (FIX.819; the
## room menu's Look in and Get everything, SubjectVerbs.container()).
func add_room_container_actions() -> void:
	if controller == null or not controller.has_method("open_ground_container"):
		return
	var index: int = int(_menu_source.get("index", -1))
	if index < 0 or index >= ground_items.size() or not bool(ground_items[index].get("container", false)):
		return
	for pair: Array in [["Look in", false], ["Get all", true]]:
		quick_actions.append({"label": pair[0], "room_container": pair[1]})
		context_menu.add_item(str(pair[0]), 99 + quick_actions.size())
		context_menu.set_item_disabled(context_menu.item_count - 1, not bool(controller.call("driving")))

func add_quick_action(label: String, target: Dictionary) -> void:
	var id: int = quick_actions.size()
	quick_actions.append({"label": label, "target": target})
	context_menu.add_item(label, 100 + id)
	context_menu.set_item_disabled(context_menu.item_count - 1, not can_transfer(_menu_source, target, true))

## The wielded weapon's grip (FEAT.25 decision 29, MUME's help wield.txt): `wield 2` takes it in both hands, `wield 1`
## in one; offered only for a weapon known to allow both modes, as Wield two-handed is.
func add_grip_action(item: Dictionary) -> void:
	if controller == null or not controller.has_method("grip") or str(item.get("slot", "")) != "wielded":
		return
	if not EquipmentDoll.allows_both_modes(str(item.get("name", "")), stats()):
		return
	var two: bool = bool(item.get("twoHanded", false))
	quick_actions.append({"label": "grip", "grip": 1 if two else 2})
	context_menu.add_item("Grip with one hand" if two else "Grip with both hands", 99 + quick_actions.size())
	context_menu.set_item_disabled(context_menu.item_count - 1, not bool(controller.call("driving")))

## In a shop, a carried thing (not in a container, not worn) has Offer, Sell (FEAT.32: the menu sells one, a drag on Sell the
## stack) and where the keeper would, Mend and Resize (FEAT.188, ShopWindow.repair_verbs()).
func add_shop_actions() -> void:
	if controller == null or not controller.has_method("in_shop") or not bool(controller.call("in_shop")):
		return
	for verb: String in ["offer", "sell"] + controller.call("repair_verbs", _menu_source):
		quick_actions.append({"label": verb.capitalize(), "shop": verb})
		context_menu.add_item(verb.capitalize(), 99 + quick_actions.size())
		context_menu.set_item_disabled(context_menu.item_count - 1, not bool(controller.call("driving")))

func add_use_action() -> void:
	if controller == null or not controller.has_method("use_item"):
		return
	quick_actions.append({"label": "Use", "use": true})
	context_menu.add_item("Use", 99 + quick_actions.size())
	context_menu.set_item_tooltip(context_menu.item_count - 1, "Use this item. MUME may require you to hold it first or specify a target.")
	context_menu.set_item_disabled(context_menu.item_count - 1, not bool(controller.get("tracked_use")))

func add_item_actions() -> void:
	if controller == null or not controller.has_method("item_action"):
		return
	var role: String = str(_menu_source.get("role", ""))
	if role not in ["inventory", "equipment", "ground"]:
		return
	var info: Dictionary = classifier.classify(str(_menu_source.get("name", "")))
	var choices: Array[String] = ["consider"]
	if role != "ground" and info.category == "food":
		choices.append_array(["eat", "taste"])
		if role == "inventory" and info.kind in ["meat", "fish"]:
			choices.append("cook")
	if info.category in ["drink", "potion"] or info.kind == "cup":
		choices.append_array(["drink", "sip", "pour", "water"])
		if role != "ground":
			choices.append("pour_out")
	if role in ["ground", "inventory"] and "corpse" in str(_menu_source.get("name", "")).to_lower():
		choices.append_array(["butcher", "scalp"])
	if info.category in ["book", "scroll"]:
		choices.append("read")
		# A magic scroll is recited, on oneself where no target is named (help recite.txt).
		if info.kind == "scroll" and role != "ground":
			choices.append("recite")
	if info.category == "light":
		choices.append_array(["light", "snuff"])
		if info.kind == "lantern":
			choices.append("fill")
	# The oil flask fills a lantern (FEAT.31): the chooser lists the lanterns worn and carried.
	if info.kind == "oil" and role != "ground" and controller.has_method("fill_lantern"):
		choices.append("fill_lantern")
	if info.container:
		choices.append_array(["open", "close", "lock", "unlock"])
		if role != "ground":
			choices.append("empty")
	# A whetstone sharpens the weapon wielded (help whetstone.txt): offered on the whetstone and on the weapon.
	if role != "ground" and ("whetstone" in str(_menu_source.get("name", "")).to_lower() or str(model.item_at(_menu_source).get("slot", "")) == "wielded"):
		choices.append("whet")
	for verb: String in choices:
		quick_actions.append({"label": verb.capitalize(), "verb": verb})
		var label: String = {"fill": "Fill with oil", "fill_lantern": "Fill lantern…", "pour": "Pour into…", "water": "Fill from room water",
			"pour_out": "Pour out", "whet": "Whet the wielded weapon"}.get(verb, verb.capitalize())
		context_menu.add_item(label, 99 + quick_actions.size())
		var needs: String = "pour_actions" if verb in ["pour", "water", "pour_out"] else "more_actions" if verb in ["empty", "recite", "whet"] else "item_actions"
		context_menu.set_item_disabled(context_menu.item_count - 1, not bool(controller.get(needs)))
		context_menu.set_item_tooltip(context_menu.item_count - 1, "MUME decides whether this item can be used this way. Results appear in the transcript.")

func run_quick_action(index: int) -> void:
	if index < 0 or index >= quick_actions.size():
		return
	var action: Dictionary = quick_actions[index]
	if action.get("verb") == "pour":
		open_destinations("pour")
	elif action.get("verb") == "water":
		controller.call("pour_liquid", {}, _menu_source, true)
	elif action.get("verb") == "fill_lantern":
		choose_lantern(_menu_source)
	elif action.has("grip"):
		controller.call("grip", int(action.grip))
	elif action.get("shop") in ["offer", "mend", "resize"]:
		controller.call("ask_keeper", {"offer": "value"}.get(action["shop"], action["shop"]), _menu_source)
	elif action.get("shop") == "sell":
		var one: Dictionary = _menu_source.duplicate(true)
		one["amount"] = 1
		controller.call("sell_item", one)
	elif action.has("verb"):
		controller.call("item_action", action.verb, _menu_source)
	elif action.get("use", false):
		controller.call("use_item", _menu_source)
	elif action.has("room_container"):
		controller.call("open_ground_container", _menu_source, bool(action.room_container))
	elif can_transfer(_menu_source, action.target):
		transfer(_menu_source, action.target)
	else:
		say(held_or("Wait for the current operation to finish, or select the item again if it changed.", _menu_source, action.target), HudStyle.ink(null, &"warning"))

func browse_container(cell: Control) -> void:
	if cell.role == "ground":
		if bool(cell.item.get("container", false)) and controller != null and controller.has_method("open_ground_container"):
			controller.call("open_ground_container", cell.source())
		return
	var id: String = model.tab_for(cell.role, cell.index)
	if not id.is_empty():
		choose_tab(_tab_ids.find(id), true)

func open_destinations(kind: String) -> void:
	_destination_kind = kind
	_menu_source = selected_source.duplicate(true)
	destinations.clear()
	if kind == "pour":
		for pair: Array in [["inventory", model.inventory], ["equipment", model.equipment], ["ground", ground_items]]:
			for index: int in range(pair[1].size()):
				var entry: Dictionary = pair[1][index]
				var info: Dictionary = classifier.classify(str(entry.get("name", "")))
				if info.category not in ["drink", "potion"] and info.kind != "cup":
					continue
				var target: Dictionary = {"kind": "mume_item", "role": pair[0], "index": index, "name": entry.get("name"), "observed_item": entry.duplicate(true)}
				var selector: String = controller.call("liquid_selector", target)
				if not selector.is_empty() and selector != str(controller.call("liquid_selector", _menu_source)):
					destinations.append({"label": str(entry.get("name")) + " · " + str(pair[0]), "target": target})
	if kind in ["all", "move"]:
		add_destination("Inventory", {"role": "inventory", "index": -1})
		for tab: Dictionary in model.tabs:
			add_destination("Container · " + tab_title(tab), {"role": "container", "tab": tab.id})
		add_destination("Ground", {"role": "ground"})
	if kind in ["all", "equip"]:
		for cell: Control in equipment_cells:
			var label: String = str(CAPTIONS.get(cell.slot, str(cell.slot).capitalize()))
			if cell.slot in ["finger", "neck", "wrist", "belt"]:
				label += " " + str(cell.place + 1)
			elif cell.slot == "hand":
				label = "Right hand" if cell.place == 0 else "Left hand"
			add_destination("Equip · " + label, cell.target())
	if kind in ["all", "give"]:
		for person: Dictionary in present_people():
			add_destination("Give · " + str(person.name), {"role": "recipient", "tab": person.id})
	destination_search.text = ""
	var count: int = maxi(1, int(model.item_at(_menu_source).get("count", _menu_source.get("count", 1))))
	destination_amount.max_value = count
	destination_amount.set_value_no_signal(count)
	(destination_amount.get_parent() as Control).visible = count > 1 and kind in ["move", "give", "all"]
	filter_destinations()
	destination_dialog.title = destination_title(kind, str(_menu_source.get("name", "item")))
	name_destination_action()
	WindowPlace.popup(destination_dialog)
	destination_search.grab_focus()

## The chooser's title: what it does to which item, the source first (FEAT.434).
static func destination_title(kind: String, item: String) -> String:
	match kind:
		"equip":
			return "Wear %s" % item
		"give":
			return "Give %s" % item
		"pour":
			return "Pour from %s" % item
	return "Move %s" % item

## The chooser's action and line, named by what it does and where (FEAT.434): Wear here, Move here, Pour here,
## Give [N]; the line "<item> → <destination>" once one is chosen.
func name_destination_action() -> void:
	var item: String = str(_menu_source.get("name", "item"))
	var amount: int = int(destination_amount.value) if (destination_amount.get_parent() as Control).visible else 1
	var chosen: PackedInt32Array = destination_list.get_selected_items()
	var where: String = ""
	if not chosen.is_empty() and chosen[0] < shown_destinations.size():
		where = str(shown_destinations[chosen[0]].label)
	destination_dialog.ok_button_text = destination_action(_destination_kind, amount, where)
	var what: String = item if amount <= 1 else "%d × %s" % [amount, item]
	destination_line.text = "%s → %s" % [what, where] if not where.is_empty() else "Choose where %s goes." % what

## The action's words for `kind`: Give names the amount ("Give 3") and the person chosen.
static func destination_action(kind: String, amount: int, where: String) -> String:
	match kind:
		"equip":
			return "Wear here"
		"pour":
			return "Pour here"
		"give":
			var words: String = "Give" if amount <= 1 else "Give %d" % amount
			return words + (" to " + where.trim_prefix("Give · ") if not where.is_empty() else "")
	return "Move here"

func add_destination(label: String, target: Dictionary) -> void:
	if can_transfer(_menu_source, target, true):
		destinations.append({"label": label, "target": target.duplicate(true)})

func filter_destinations() -> void:
	destination_list.clear()
	shown_destinations.clear()
	for choice: Dictionary in destinations:
		if destination_search.text.is_empty() or destination_search.text.to_lower() in str(choice.label).to_lower():
			shown_destinations.append(choice)
			destination_list.add_item(choice.label)
	destination_dialog.get_ok_button().disabled = true
	name_destination_action()
	if shown_destinations.is_empty():
		destination_list.add_item("No available destinations")
		destination_list.set_item_disabled(0, true)

func commit_destination() -> void:
	var selected: PackedInt32Array = destination_list.get_selected_items()
	if selected.is_empty() or selected[0] >= shown_destinations.size():
		return
	var target: Dictionary = shown_destinations[selected[0]].target
	var amount: int = int(destination_amount.value) if (destination_amount.get_parent() as Control).visible else 0
	if _destination_kind == "pour":
		controller.call("pour_liquid", _menu_source, target)
	elif target.get("role") == "recipient" and amount > 0 and can_transfer(_menu_source, target) and controller.has_method("begin_give"):
		give_dropped(_menu_source, target, amount)
		clear_selection()
	elif amount > 0 and amount < int(_menu_source.get("count", 1)) and can_transfer(_menu_source, target) \
			and not controller.has_method("demo_drop") and moves_stack(_menu_source, command_target(target)):
		# Part of a stack: that many copies, each its own command (move_copies()).
		move_copies(_menu_source, command_target(target), amount)
		clear_selection()
	elif can_transfer(_menu_source, target):
		transfer(_menu_source, target)
	else:
		say(held_or("The item or destination changed. Select it again.", _menu_source, target), HudStyle.ink(null, &"warning"))
	destination_dialog.hide()
