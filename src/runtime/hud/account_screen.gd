extends PanelContainer

signal play_requested(character: String)
signal closed
signal restore_available(available: bool)
signal offline_requested
signal log_out_requested
signal settings_requested
signal manage_requested(character: String)
signal pins_changed
signal character_created(facts: Dictionary)

const PANE_WIDTH: float = 320.0
const LEAST_NAME: float = 96.0
const INFO_LINES: int = 40
const INFO_HEIGHT: float = 140.0
const RACES: Dictionary = {"orc": "Orc", "dwa": "Dwarf", "elf": "Elf", "bn": "Black Númenórean", "man": "Man",
	"zau": "Zaugurz", "tro": "Troll", "hob": "Hobbit", "h-e": "Half-elf"}
const SUBRACES: Dictionary = {"dún": "Dúnadan", "roh": "Rohir", "eri": "Eriadorian", "fir": "Firebeard",
	"nol": "Noldo", "sil": "Sinda", "tar": "Tarkhnarb", "cav": "Cave"}
const CLASSES: Dictionary = {"W": "Warrior", "M": "Mage", "C": "Cleric", "T": "Thief", "R": "Ranger"}
const PLAYING: StringName = &"good"
const COLUMN_TITLES: Array[String] = ["Name", "Class and level", "Race", "Last on", "Rent", "Status"]
const AGE_UNITS: Dictionary = {"sec": "s", "min": "min", "hour": "h", "hr": "h", "day": "d", "week": "w", "wk": "w",
	"month": "mo", "mth": "mo", "year": "y", "yr": "y"}
const MENU_WORDS: Array[String] = ["menu", "rented", "quit"]
const OFFLINE_WORDS: String = "Offline Sandbox"
const ENTER_WORDS: String = "Enter Middle-earth"
const CREATE_NOTE: String = "Create a new MUME character here, with MUME's live output beside it."
const VISIBLE_ROWS: int = 11
const ALL_RACES: String = "All races"
const ALL_CLASSES: String = "All classes"
const SIDE_CHIPS: Array[Array] = [["All", &""], ["Free Peoples", RosterView.FREE], ["Dark Side", RosterView.SHADOW]]
var send: Callable
var note: Callable
var preview_of: Callable
var roster := RosterView.new()
var tab_mume := Button.new()
var tab_offline := Button.new()
var offline_button := Button.new()
var log_out_button := Button.new()
var settings_button := Button.new()
var tab_row := HBoxContainer.new()
var search := LineEdit.new()
var side_chips: Dictionary[StringName, Button] = {}
var race_filter := OptionButton.new()
var class_filter := OptionButton.new()
var sort_filter := OptionButton.new()
var filter_row := VBoxContainer.new()
var chip_row := BoxContainer.new()
var side_row := HBoxContainer.new()
var pick_row := HBoxContainer.new()
var pin_button := Button.new()
var manage_button := Button.new()
var create_note := HudStyle.text(CREATE_NOTE, HudStyle.TINY_SIZE, &"text_dim")
var portrait := RosterPreview.new()
var _race_ids: Array[String] = [RosterView.ALL]
var _class_ids: Array[String] = [RosterView.ALL]
var may_send: Callable = func() -> bool: return true
var asking: Callable = func() -> bool: return false
var profile_of: Callable
var before_play: Callable
var entry_refusal: Callable
var enter: Callable
var _wait_shown: String = ""
var game: String = ""
var menu: Dictionary = {}
var chars: Dictionary = {}
var list_sent: bool = false
var dismissed: bool = false
var held: bool = false
var viewing: bool = false
var list_head: ListRow.Head
var refresh_account := Button.new()
var order_menu := MenuButton.new()
var viewing_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var body := BoxContainer.new()
var pane_rule: Control
var details_pane := VBoxContainer.new()
var pane_name := HudStyle.text("", HudStyle.TITLE_SIZE, &"title")
var pane_sub := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var facts: GridContainer
var restriction_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var waits: Dictionary[String, int] = {}
var clock_ms: Callable = func() -> int: return Time.get_ticks_msec()
var _waits_shown: String = ""
var _played: String = ""
var creating: bool = false
var list_page := VBoxContainer.new()
var list_foot: HBoxContainer
var create_wizard := CharCreateWizard.new()
var race_table: ProfileRaces = null
var _pending_created: Dictionary = {}
var _awaiting_create: bool = false
var title := HudStyle.text("Characters", HudStyle.WINDOW_SIZE, &"title")
var account_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var close_button := Button.new()
var rows := VBoxContainer.new()
var rows_scroll: ScrollContainer
var count_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var more_row := HBoxContainer.new()
var more_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var more_button := Button.new()
var stop_button := Button.new()
var empty_label := HudStyle.text("Asking MUME…", HudStyle.SMALL_SIZE, &"text_dim")
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var create_button := Button.new()
var row_panels: Dictionary[String, ListRow] = {}
var selected: String = ""
var last_played: Callable = Callable()
var play_selected := Button.new()
var info_selected := Button.new()
var info_panel := VBoxContainer.new()
var info_lines := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var info_scroll := ScrollContainer.new()
var info_asked: String = ""
var _info_capturing: bool = false
var _info_text: String = ""
var _prompt_text: String = ""
var _answered_percent: int = -1
var _answered_rows: int = -1
var _waiting_line: String = ""
var _waiting_through: Callable = Callable()
var _waiting_play: String = ""
var _held_play: String = ""
var tell: Callable

func _init() -> void:
	HeldNodes.own(self)
	name = "AccountScreen"
	visible = false
	custom_minimum_size.x = WindowPlace.class_width(&"workspace", Vector2.ZERO)
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	close_button.name = "Close"
	var head_gap := Control.new()
	head_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.window_button(order_menu, "MUME order ▾")
	order_menu.name = "Order"
	order_menu.tooltip_text = "Ask MUME to list the characters in one of its own orders"
	order_menu.get_popup().id_pressed.connect(func(id: int) -> void:
		sort_by(str(order_menu.get_popup().get_item_metadata(order_menu.get_popup().get_item_index(id)))))
	refresh_account.name = "Refresh"
	HudStyle.window_button(refresh_account, "Refresh", &"", refresh)
	column.add_child(HudStyle.window_head(title, dismiss, [account_label, head_gap, order_menu, refresh_account] as Array[Control],
		close_button))
	title.size_flags_horizontal = Control.SIZE_FILL
	build_tabs()
	column.add_child(tab_row)
	list_page.name = "ListPage"
	list_page.add_theme_constant_override("separation", HudStyle.GAP)
	list_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(list_page)
	viewing_line.name = "ViewingLine"
	viewing_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	viewing_line.visible = false
	list_page.add_child(viewing_line)
	body.name = "Body"
	body.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_page.add_child(body)
	var list_pane := VBoxContainer.new()
	list_pane.name = "ListPane"
	list_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body.add_child(list_pane)
	build_filters()
	list_pane.add_child(filter_row)
	list_head = HudStyle.list_head(columns()) as ListRow.Head
	list_pane.add_child(list_head)
	list_pane.add_child(HudStyle.rule())
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	rows_scroll = HudStyle.scroll_body(rows)
	rows_scroll.custom_minimum_size.y = VISIBLE_ROWS * (HudStyle.LIST_ROW + HudStyle.GAP_LIST_ROW)
	list_pane.add_child(rows_scroll)
	list_pane.add_child(empty_label)
	count_label.name = "Count"
	list_pane.add_child(count_label)
	more_row.name = "More"
	more_row.visible = false
	more_row.add_theme_constant_override("separation", HudStyle.GAP)
	more_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	more_row.add_child(more_label)
	HudStyle.window_button(more_button, "More", &"", func() -> void: answer_pager(""))
	more_row.add_child(more_button)
	HudStyle.window_button(stop_button, "Stop", &"", func() -> void: answer_pager("q"))
	more_row.add_child(stop_button)
	list_pane.add_child(more_row)
	pane_rule = HudStyle.rule(true)
	body.add_child(pane_rule)
	build_pane()
	body.add_child(details_pane)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.visible = false
	column.add_child(notice)
	create_wizard.name = "CreateWizard"
	create_wizard.visible = false
	create_wizard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	create_wizard.send_command = func(line: String) -> bool: return send_line(line)
	create_wizard.cancelled.connect(hide_create)
	create_wizard.finished.connect(_on_wizard_finished)
	column.add_child(create_wizard)
	play_selected.name = "PlaySelected"
	HudStyle.window_button(play_selected, "Play", &"primary", play_selection)
	HudStyle.window_button(create_button, "Create character…", &"", show_create)
	list_foot = HudStyle.window_foot([create_button, play_selected] as Array[Button])
	column.add_child(list_foot)
	build_sorts()

func build_tabs() -> void:
	tab_row.name = "Tabs"
	tab_row.add_theme_constant_override("separation", HudStyle.GAP)
	var group := ButtonGroup.new()
	for tab: Button in [tab_mume, tab_offline]:
		tab.toggle_mode = true
		tab.button_group = group
	tab_mume.name = "TabMume"
	tab_offline.name = "TabOffline"
	HudStyle.window_button(tab_mume, "MUME Account")
	HudStyle.window_button(tab_offline, OFFLINE_WORDS, &"", func() -> void: offline_requested.emit())
	tab_mume.set_pressed_no_signal(true)
	tab_offline.tooltip_text = "Characters of your own, played offline: MUME is not asked"
	tab_row.add_child(tab_mume)
	tab_row.add_child(tab_offline)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_row.add_child(gap)
	offline_button.name = "PlayOffline"
	log_out_button.name = "LogOut"
	settings_button.name = "Settings"
	HudStyle.window_button(offline_button, "Play Offline", &"", func() -> void: offline_requested.emit())
	HudStyle.window_button(log_out_button, "Log out", &"", func() -> void: log_out_requested.emit())
	HudStyle.window_button(settings_button, "Settings", &"", func() -> void: settings_requested.emit())
	offline_button.tooltip_text = "Leave MUME and play a sandbox character offline"
	log_out_button.tooltip_text = "Close the link to MMapper and MUME"
	for button: Button in [offline_button, log_out_button, settings_button]:
		tab_row.add_child(button)

func build_filters() -> void:
	filter_row.name = "Filters"
	filter_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	chip_row.name = "Chips"
	side_row.name = "Sides"
	pick_row.name = "Picks"
	pick_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for row: BoxContainer in [chip_row, side_row, pick_row]:
		row.add_theme_constant_override("separation", HudStyle.GAP)
	chip_row.add_child(side_row)
	chip_row.add_child(pick_row)
	search.name = "Search"
	search.placeholder_text = "Search name, race, place"
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(text: String) -> void:
		roster.query = text
		build_rows())
	filter_row.add_child(search)
	filter_row.add_child(chip_row)
	var group := ButtonGroup.new()
	for chip: Array in SIDE_CHIPS:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.name = "Side_" + str(chip[1])
		var side_id: StringName = chip[1]
		HudStyle.window_button(button, str(chip[0]), &"", func() -> void:
			roster.side = side_id
			build_rows(), HudStyle.TINY_SIZE)
		button.set_pressed_no_signal(side_id == &"")
		side_chips[side_id] = button
		side_row.add_child(button)
	for pair: Array in [[race_filter, "RaceFilter", "Race"], [class_filter, "ClassFilter", "Class or role"], [sort_filter, "SortFilter", "Sort"]]:
		var dropdown: OptionButton = pair[0]
		dropdown.name = pair[1]
		dropdown.tooltip_text = pair[2]
		dropdown.clip_text = true
		dropdown.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(dropdown)
		dropdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick_row.add_child(dropdown)
	for sort_id: StringName in RosterView.SORTS:
		sort_filter.add_item(RosterView.SORT_NAMES[sort_id])
	race_filter.item_selected.connect(func(index: int) -> void:
		roster.race = _race_ids[clampi(index, 0, _race_ids.size() - 1)]
		build_rows())
	class_filter.item_selected.connect(func(index: int) -> void:
		roster.klass = _class_ids[clampi(index, 0, _class_ids.size() - 1)]
		build_rows())
	sort_filter.item_selected.connect(func(index: int) -> void:
		roster.sort = RosterView.SORTS[clampi(index, 0, RosterView.SORTS.size() - 1)]
		build_rows())
	fill_filter_choices()

func fill_filter_choices() -> void:
	var every: Array[Dictionary] = all_entries()
	_race_ids = [RosterView.ALL]
	race_filter.clear()
	race_filter.add_item(ALL_RACES)
	for code: String in RosterView.races_in(every):
		race_filter.add_item(str(RACES.get(code, code.capitalize())))
		_race_ids.append(code)
	_class_ids = [RosterView.ALL]
	class_filter.clear()
	class_filter.add_item(ALL_CLASSES)
	for letter: String in RosterView.classes_in(every):
		class_filter.add_item(str(CLASSES.get(letter, letter)))
		_class_ids.append(letter)
	if not _race_ids.has(roster.race):
		roster.race = RosterView.ALL
	if not _class_ids.has(roster.klass):
		roster.klass = RosterView.ALL
	race_filter.select(_race_ids.find(roster.race))
	class_filter.select(_class_ids.find(roster.klass))
	sort_filter.select(RosterView.SORTS.find(roster.sort))

func build_pane() -> void:
	details_pane.name = "Selection"
	details_pane.custom_minimum_size.x = PANE_WIDTH
	details_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	pane_name.name = "PaneName"
	pane_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	details_pane.add_child(pane_name)
	pane_sub.name = "PaneSub"
	pane_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_pane.add_child(pane_sub)
	details_pane.add_child(portrait)
	facts = HudStyle.fact_rows([])
	details_pane.add_child(facts)
	restriction_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	restriction_line.visible = false
	details_pane.add_child(restriction_line)
	info_panel.name = "InfoPanel"
	info_panel.visible = false
	info_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	info_panel.gui_input.connect(on_info_input)
	info_panel.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_panel.add_child(HudStyle.rule())
	info_scroll.custom_minimum_size.y = INFO_HEIGHT
	info_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	info_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_scroll.add_child(info_lines)
	info_panel.add_child(info_scroll)
	details_pane.add_child(info_panel)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details_pane.add_child(gap)
	info_selected.name = "InfoSelected"
	HudStyle.window_button(info_selected, "More from MUME", &"", info_selection)
	pin_button.name = "Pin"
	HudStyle.window_button(pin_button, "★ Pin to top", &"", toggle_pin)
	manage_button.name = "ManageProfile"
	HudStyle.window_button(manage_button, "Manage Profile", &"", func() -> void:
		if not selected.is_empty():
			manage_requested.emit(selected))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", HudStyle.GAP)
	actions.add_child(pin_button)
	actions.add_child(manage_button)
	actions.add_child(info_selected)
	details_pane.add_child(actions)
	create_note.name = "CreateNote"
	create_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_pane.add_child(create_note)

func columns(widths: Array[float] = []) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for at: int in COLUMN_TITLES.size():
		made.append({"title": COLUMN_TITLES[at], "width": widths[at] if at < widths.size() else (0.0 if at == 0 else 72.0),
			"align": HORIZONTAL_ALIGNMENT_RIGHT if at in [3, 4] else HORIZONTAL_ALIGNMENT_LEFT})
	return made

func bind(router: PackageRouter, sender: Callable, speaking: Callable = Callable()) -> void:
	send = sender
	if speaking.is_valid():
		may_send = speaking
	router.on_each([Protocol.MMAPPER_ACCOUNT_MENU, Protocol.MMAPPER_ACCOUNT_CHARS, Protocol.MMAPPER_ACCOUNT_REPLY,
		Protocol.CHAR_NAME, Protocol.ROOM_INFO], on_package)
	router.on_session_state(on_session_state)
	router.on_link_state(func(state: String) -> void:
		if state == "disconnected":
			forget())
	router.on_terminal(on_terminal_output)

func on_package(package: String, payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	match package:
		Protocol.MMAPPER_ACCOUNT_MENU:
			menu = fields
			build_sorts()
		Protocol.MMAPPER_ACCOUNT_CHARS:
			chars = fields
			HudStyle.account_menu_wait(refresh_account, false)
			build_rows()
			if _awaiting_create:
				if paging() and not answer_pager("q", true):
					_awaiting_create = false
					send_failed("create")
				return
			send_waiting()
			answer_page()
			if not _pending_created.is_empty() and not paging():
				var created: Dictionary = _pending_created
				_pending_created = {}
				select(str(created.get("name", "")))
				character_created.emit(created)
		Protocol.MMAPPER_ACCOUNT_REPLY:
			show_reply(fields)
		Protocol.CHAR_NAME, Protocol.ROOM_INFO:
			if game in MENU_WORDS:
				game = "playing"
				_enter_play()
				drop_held_play()
				update_visible()

func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	if state.gone():
		forget()
		return
	var was: String = game
	game = state.game
	if game != was:
		clear_waiting()
		drop_held_play()
	if game in MENU_WORDS:
		viewing = false
		if was not in MENU_WORDS:
			dismissed = false
		ask_list()
	elif game in ["playing", "void"]:
		_enter_play()
	update_visible()

func _enter_play() -> void:
	list_sent = false
	_answered_percent = -1
	_answered_rows = -1
	if chars.has("more"):
		chars = chars.duplicate()
		chars.erase("more")
	_pending_created = {}
	hide_create()
	notice.visible = false
	hide_info()
	clear_waiting()
	HudStyle.account_menu_wait(refresh_account, false)

func forget() -> void:
	game = ""
	viewing = false
	menu = {}
	chars = {}
	list_sent = false
	dismissed = false
	selected = ""
	waits.clear()
	_played = ""
	_answered_percent = -1
	_answered_rows = -1
	_pending_created = {}
	hide_create()
	clear_waiting()
	drop_held_play()
	notice.visible = false
	hide_info()
	build_sorts()
	HudStyle.account_menu_wait(refresh_account, false)
	build_rows()
	update_visible()

func ask_list() -> void:
	if list_sent or not send.is_valid() or not bool(may_send.call()) or bool(asking.call()):
		return
	list_sent = bool(send.call("list"))
	if list_sent:
		say_auto("list")
		HudStyle.account_menu_wait(refresh_account, true)

func say_auto(said: String) -> void:
	if note.is_valid():
		note.call(said, AutoCommands.SOURCE_CHARACTER_SELECT)

func fit_room(room: Vector2) -> void:
	var workspace: Dictionary = WindowPlace.CLASSES[&"workspace"]
	var width: float = WindowPlace.class_width(&"workspace", Vector2.ZERO)
	if room.x > 0.0:
		width = HudStyle.fitted_width(float(workspace["preferred"]), room.x, float(WindowPlace.CLASSES[&"compact"]["least"]))
	custom_minimum_size.x = width
	var folded: bool = width < maxf(float(workspace["least"]), side_by_side_width())
	fold(folded)
	chip_row.vertical = false
	if folded or room.x <= 0.0 or get_combined_minimum_size().x <= room.x:
		return
	chip_row.vertical = true
	if get_combined_minimum_size().x > room.x:
		chip_row.vertical = false
		fold(true)

func side_by_side_width() -> float:
	var widths: Array[float] = column_widths()
	var list: float = LEAST_NAME + 4.0 * HudStyle.GAP + HudStyle.GAP_COLUMN * (widths.size() - 1)
	for width: float in widths:
		list += width
	return ceilf(list + 2.0 * HudStyle.GAP_GROUP + 1.0 + PANE_WIDTH + 2.0 * HudStyle.WINDOW_MARGIN)

func fold(folded: bool) -> void:
	body.vertical = folded
	pane_rule.visible = not folded
	details_pane.custom_minimum_size.x = 0.0 if folded else PANE_WIDTH
	details_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL if folded else Control.SIZE_FILL
	create_wizard.set_folded(folded)

func refresh() -> void:
	if creating:
		return
	_awaiting_create = false
	if viewing:
		send_account()
	elif not send_line("list"):
		return
	HudStyle.account_menu_wait(refresh_account, true)

func sort_by(word: String) -> void:
	if word.is_empty() or viewing or creating:
		return
	send_line("list " + word)

func update_visible() -> void:
	restore_available.emit(game in MENU_WORDS and dismissed and not held)
	var show: bool = (game in MENU_WORDS or viewing) and not dismissed and not held
	for part: Control in [info_selected, play_selected, create_button, manage_button, tab_row]:
		part.visible = not viewing and not creating
	create_note.visible = not viewing
	order_menu.visible = not viewing and not creating and order_menu.get_popup().item_count > 0
	refresh_account.visible = not creating
	close_button.visible = not creating
	list_page.visible = not creating
	list_foot.visible = not creating and not viewing
	create_wizard.visible = creating
	viewing_line.visible = viewing
	viewing_line.text = viewing_words()
	if visible == show:
		return
	visible = show
	if show:
		build_rows()
	else:
		create_wizard.release_typing_focus()
		search.release_focus()
		portrait.clear()

func set_held(holding: bool) -> void:
	held = holding
	if holding:
		_awaiting_create = false
	elif game in MENU_WORDS and not dismissed:
		ask_list()
	update_visible()

func dismiss() -> void:
	dismissed = true
	viewing = false
	_pending_created = {}
	clear_waiting()
	drop_held_play()
	hide_create()
	update_visible()
	closed.emit()

func reopen() -> void:
	dismissed = false
	if not game.is_empty() and game not in MENU_WORDS:
		viewing = true
		send_account()
		build_rows()
		update_visible()
		return
	ask_list()
	answer_page()
	update_visible()

func send_account() -> void:
	if send.is_valid() and bool(may_send.call()) and bool(send.call("account")):
		say_auto("account")

func typing() -> bool:
	return visible and (create_wizard.typing() or search.is_editing())

func build_sorts() -> void:
	var popup: PopupMenu = order_menu.get_popup()
	popup.clear()
	for sort: Variant in menu.get("sorts", []):
		var word: String = str(sort)
		popup.add_item(word.capitalize())
		popup.set_item_metadata(popup.item_count - 1, word)
	order_menu.visible = not viewing and not creating and popup.item_count > 0
	list_head.columns = columns(column_widths())
	list_head.build()

func build_rows() -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	row_panels.clear()
	more_button.disabled = false
	stop_button.disabled = false
	viewing_line.text = viewing_words()
	var account: String = str(chars.get("account", ""))
	account_label.text = "· %s" % account if not account.is_empty() else ""
	fill_filter_choices()
	var listed: Array[Dictionary] = shown_entries()
	var every: int = all_entries().size()
	list_head.columns = columns(column_widths())
	list_head.build()
	for entry: Dictionary in listed:
		rows.add_child(build_row(entry, rows.get_child_count()))
	if not row_panels.has(selected):
		selected = preselected() if selected.is_empty() else ""
	show_selection()
	empty_label.visible = listed.is_empty()
	if chars.has("chars") and every == 0:
		empty_label.text = "No characters on this account yet · Create character…"
	elif every > 0:
		empty_label.text = "No character matches the search and filters."
	else:
		empty_label.text = "Asking MUME…"
	count_label.text = "%d character%s" % [every, "" if every == 1 else "s"] if listed.size() == every \
		else "%d of %d characters" % [listed.size(), every]
	count_label.visible = every > 0
	tab_mume.text = "MUME Account (%d)" % every if every > 0 else "MUME Account"
	more_row.visible = paging()
	if paging():
		var percent: Variant = chars.get("percent")
		more_label.text = "MUME's list goes on: %d characters so far%s. More asks MUME for the rest." % [every,
			" (%d %%)" % int(percent) if percent is float or percent is int else ""]
		var bar: VScrollBar = rows_scroll.get_v_scroll_bar()
		bar.changed.connect(func() -> void: rows_scroll.scroll_vertical = int(bar.max_value), CONNECT_ONE_SHOT)
	else:
		rows_scroll.scroll_vertical = 0

func all_entries() -> Array[Dictionary]:
	var listed: Array = chars.get("chars", []) if chars.get("chars") is Array else []
	var every: Array[Dictionary] = []
	for entry: Variant in listed:
		if entry is Dictionary:
			every.append(entry)
	return every

func shown_entries() -> Array[Dictionary]:
	return roster.filtered(all_entries())

static func rent_cell(entry: Dictionary) -> String:
	var raw: Variant = entry.get("rent")
	var word: String = str(raw).strip_edges() if raw != null else ""
	return short_age(word) if not word.is_empty() else "—"

func cells_of(entry: Dictionary) -> Array[String]:
	return [str(entry.get("name", "")), class_word(entry), race_word(str(entry.get("race", ""))),
		short_age(str(entry.get("logon", ""))), rent_cell(entry), status_of(entry)]

func column_widths() -> Array[float]:
	var font: Font = get_theme_font(&"font", &"Label")
	var widths: Array[float] = [0.0]
	for at: int in range(1, COLUMN_TITLES.size()):
		var widest: float = text_width(font, COLUMN_TITLES[at], HudStyle.WINDOW_META_SIZE)
		for entry: Dictionary in shown_entries():
			widest = maxf(widest, text_width(font, cells_of(entry)[at], HudStyle.WINDOW_CONTROL_SIZE))
		widths.append(ceilf(widest))
	return widths

static func text_width(font: Font, words: String, size: int) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if font != null else words.length() * size * 0.6

func paging() -> bool:
	return bool(chars.get("more", false))

func answer_pager(answer: String, by_itself: bool = false) -> bool:
	if not paging() or more_button.disabled or not send.is_valid():
		return false
	if not bool(send.call(answer)):
		return false
	if by_itself:
		say_auto("Return (the next page)" if answer.is_empty() else answer + " (leaving the pager)")
	more_label.text = "Asked MUME for the rest…" if answer.is_empty() else "Left MUME's list."
	more_button.disabled = true
	stop_button.disabled = true
	if not answer.is_empty():
		chars = chars.duplicate()
		chars.erase("more")
		more_row.visible = false
	return true

func answer_page() -> void:
	if not paging():
		_answered_percent = -1
		_answered_rows = -1
		return
	var percent: Variant = chars.get("percent")
	var at: int = int(percent) if percent is float or percent is int else -1
	var listed: int = (chars.get("chars", []) as Array).size() if chars.get("chars") is Array else 0
	if at == _answered_percent and listed == _answered_rows:
		return
	if not send.is_valid() or not bool(may_send.call()) or bool(asking.call()):
		return
	if answer_pager("", true):
		_answered_percent = at
		_answered_rows = listed

func preselected() -> String:
	var last: String = str(last_played.call()) if last_played.is_valid() else ""
	for character: String in row_panels:
		if character.to_lower() == last.to_lower() and not last.is_empty() and not bool(row_panels[character].get_meta("playing", false)):
			return character
	var free: Array[String] = []
	for character: String in row_panels:
		if not bool(row_panels[character].get_meta("playing", false)):
			free.append(character)
	return free[0] if free.size() == 1 else ""

func select_step(step: int) -> void:
	var order: Array[String] = []
	order.assign(row_panels.keys())
	if order.is_empty():
		return
	var at: int = order.find(selected)
	select(order[clampi(at + step, 0, order.size() - 1)] if at >= 0 else order[0 if step > 0 else order.size() - 1])

func select(character: String) -> void:
	if character != _held_play:
		drop_held_play()
	selected = character if row_panels.has(character) else ""
	show_selection()

func show_selection() -> void:
	for character: String in row_panels:
		row_panels[character].set_picked(character == selected)
	paint_play()
	info_selected.disabled = selected.is_empty()
	info_selected.tooltip_text = "Choose a character" if selected.is_empty() else ""
	show_details()

func show_details() -> void:
	var entry: Dictionary = row_entry(selected) if not selected.is_empty() else {}
	var at: int = facts.get_index()
	details_pane.remove_child(facts)
	facts.queue_free()
	if entry.is_empty():
		pane_name.text = ""
		pane_sub.text = "Choose a character; a double click plays it." if not row_panels.is_empty() else ""
		facts = HudStyle.fact_rows([])
		details_pane.add_child(facts)
		details_pane.move_child(facts, at)
		restriction_line.visible = false
		portrait.clear()
		portrait.visible = false
		pin_button.disabled = true
		manage_button.disabled = true
		return
	pin_button.disabled = false
	manage_button.disabled = false
	pin_button.text = "★ Unpin" if roster.is_pinned(selected) else "★ Pin to top"
	show_portrait(entry)
	pane_name.text = selected
	pane_name.tooltip_text = selected
	var kind: String = race_word(str(entry.get("race", "")), str(entry.get("sub", "")))
	var job: String = str(CLASSES.get(str(entry.get("class", "")), ""))
	var side_word: String = str(RosterView.SIDE_NAMES.get(RosterView.side_of(entry), ""))
	var level: String = "Level %s" % level_word(entry) if not level_word(entry).is_empty() else ""
	pane_sub.text = " · ".join(PackedStringArray([kind, side_word, job, level].filter(func(word: String) -> bool: return not word.is_empty())))
	var stored: String = str(profile_of.call(selected)) if profile_of.is_valid() else ""
	var rows: Array = [
		["Where", known(str(entry.get("area", "")))],
		["Last on", known(str(entry.get("logon", "")))],
		["Rent", known(str(entry.get("rent", "")))],
		["Delete", delete_words(entry), &"warning" if not deletion(entry).is_empty() else &"text"],
	]
	rows.append(["Profile", stored if not stored.is_empty() else "none yet (made on its first play)",
		&"text" if not stored.is_empty() else &"text_dim"])
	facts = HudStyle.fact_rows(rows)
	details_pane.add_child(facts)
	details_pane.move_child(facts, at)
	HudStyle.window_type(facts)
	restriction_line.text = ("%s must wait %s more before logging in again (its rent)" % [selected, wait_words(wait_left(selected))]) \
		if waits.has(selected) else ""
	restriction_line.visible = not restriction_line.text.is_empty()

func show_portrait(entry: Dictionary) -> void:
	var look: Dictionary = preview_of.call(selected, entry) if preview_of.is_valid() else {}
	var model: String = str(look.get("model", ""))
	portrait.visible = not model.is_empty()
	if model.is_empty():
		portrait.clear()
	elif visible:
		portrait.show_model(model, float(look.get("height", EntityView.HEIGHT)))

func toggle_pin() -> void:
	if selected.is_empty():
		return
	roster.set_pinned(selected, not roster.is_pinned(selected))
	build_rows()
	pins_changed.emit()
	if row_panels.has(selected):
		rows_scroll.ensure_control_visible(row_panels[selected])

func pin_settings() -> Dictionary:
	return {"roster_pins": Array(roster.pinned_names())}

func restore_pins(kept: Dictionary) -> void:
	roster.restore_pinned(kept.get("roster_pins"))
	if visible:
		build_rows()

func details_text() -> String:
	var lines: PackedStringArray = [pane_name.text, pane_sub.text]
	var cells: Array[Node] = facts.get_children()
	for at: int in range(0, cells.size() - 1, 2):
		lines.append("%s: %s" % [(cells[at] as Label).text, (cells[at + 1] as Label).text])
	if restriction_line.visible:
		lines.append(restriction_line.text)
	return "\n".join(lines)

static func known(value: String) -> String:
	return value.strip_edges() if not value.strip_edges().is_empty() else "—"

static func retired(entry: Dictionary) -> bool:
	return not bool(entry.get("playing", false)) and str(entry.get("delete", "")).strip_edges().to_lower() == "retired"

static func deletion(entry: Dictionary) -> String:
	var word: String = str(entry.get("delete", "")).strip_edges()
	return "" if word.to_lower() in ["", "never", "retired"] else word

static func delete_words(entry: Dictionary) -> String:
	if not deletion(entry).is_empty():
		return "in %s" % deletion(entry)
	var word: String = str(entry.get("delete", "")).strip_edges()
	return word if not word.is_empty() else "—"

func status_of(entry: Dictionary) -> String:
	var character: String = str(entry.get("name", ""))
	if bool(entry.get("playing", false)):
		return "● in the game"
	if waits.has(character):
		return "wait %s" % wait_words(wait_left(character))
	if retired(entry):
		return "retired"
	return ""

func status_token(entry: Dictionary) -> StringName:
	if bool(entry.get("playing", false)):
		return PLAYING
	if waits.has(str(entry.get("name", ""))):
		return &"warning"
	return &"text_dim"

static func short_age(words: String) -> String:
	var parts: PackedStringArray = words.strip_edges().split(" ", false)
	if parts.size() != 2 or not parts[0].is_valid_int():
		return words.strip_edges()
	for unit: String in AGE_UNITS:
		if parts[1].to_lower().begins_with(unit):
			return "%s %s" % [parts[0], AGE_UNITS[unit]]
	return words.strip_edges()

func viewing_words() -> String:
	var listed: Array = chars.get("chars", []) if chars.get("chars") is Array else []
	for entry: Variant in listed:
		if entry is Dictionary and bool((entry as Dictionary).get("playing", false)):
			return "%s is in the game: this list only shows. Rent or quit to play another character." % str((entry as Dictionary).get("name", ""))
	return "A character is in the game: this list only shows. Rent or quit to play another character."

func play_selection() -> void:
	if not selected.is_empty() and not play_selected.disabled:
		play_character(selected)

func build_row(entry: Dictionary, index: int) -> ListRow:
	var character: String = str(entry.get("name", ""))
	var playing: bool = bool(entry.get("playing", false))
	var words: Array[String] = cells_of(entry)
	var cells: Array = []
	var name_cell := HudStyle.text(("★ " if roster.is_pinned(character) else "") + words[0], HudStyle.SMALL_SIZE, &"title")
	name_cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_cell.tooltip_text = words[0]
	cells.append(name_cell)
	for at: int in range(1, words.size()):
		cells.append(words[at])
	var row := ListRow.new(cells, list_head.columns)
	row.name = "Row_" + character
	row.index = index
	row.set_meta("playing", playing)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.tint(row.cells()[COLUMN_TITLES.size() - 1], status_token(entry))
	row.picked.connect(func(_row: ListRow) -> void: select(character))
	row.activated.connect(func(_row: ListRow) -> void:
		select(character)
		if not playing:
			play_character(character))
	row_panels[character] = row
	row.paint()
	return row

static func race_word(race: String, subrace: String = "") -> String:
	var word: String = str(RACES.get(race, race.capitalize()))
	if subrace.is_empty():
		return word
	return "%s · %s" % [word, SUBRACES.get(subrace, subrace)]

static func class_word(entry: Dictionary) -> String:
	var letter: String = str(entry.get("class", ""))
	var level: Variant = entry.get("level")
	var numbered: bool = level is float or level is int
	if not letter.is_empty() and numbered:
		return "%s %d" % [CLASSES.get(letter, letter), int(level)]
	if numbered:
		return "Level %d" % int(level)
	return str(entry.get("lvl", ""))

static func level_word(entry: Dictionary) -> String:
	var level: Variant = entry.get("level")
	return str(int(level)) if level is float or level is int else str(entry.get("lvl", ""))

func waiting_for_page() -> bool:
	return paging() and more_button.disabled

func clear_waiting() -> void:
	_waiting_line = ""
	_waiting_through = Callable()
	_waiting_play = ""
	_awaiting_create = false

func send_failed(text: String) -> void:
	show_notice("Could not send '%s' to MUME." % text, &"warning")

func send_line(text: String, through: Callable = Callable()) -> bool:
	_awaiting_create = false
	var sender: Callable = through if through.is_valid() else send
	if not sender.is_valid():
		send_failed(text)
		return false
	if paging():
		if more_button.disabled:
			_waiting_play = ""
			_waiting_line = text
			_waiting_through = sender
			return true
		if not answer_pager("q", true):
			send_failed(text)
			return false
	if not bool(sender.call(text)):
		send_failed(text)
		return false
	return true

func send_waiting() -> void:
	if not _waiting_play.is_empty():
		var character: String = _waiting_play
		clear_waiting()
		play_now(character)
		return
	if _waiting_line.is_empty():
		return
	var line: String = _waiting_line
	var sender: Callable = _waiting_through if _waiting_through.is_valid() else send
	clear_waiting()
	if bool(asking.call()):
		show_notice("'%s' was not sent: MUME asks a question." % line, &"warning")
		return
	send_line(line, sender)

func play_character(character: String) -> void:
	if character == _held_play:
		return
	drop_held_play()
	notice.visible = false
	_played = character
	hide_info()
	if before_play.is_valid() and not bool(before_play.call(character, row_entry(character))):
		return
	play_now(character)

func play_now(character: String) -> void:
	if character != _held_play:
		drop_held_play()
	if not ready_to_play():
		_held_play = character
		show_notice("%s enters when the world is ready." % character, &"text_dim")
		return
	if not _held_play.is_empty():
		_held_play = ""
		notice.visible = false
	if waiting_for_page():
		clear_waiting()
		_waiting_play = character
		return
	if send_line("play " + character, enter):
		play_requested.emit(character)

func drop_held_play() -> void:
	if _held_play.is_empty():
		return
	var words: String = "%s no longer enters by itself." % _held_play
	_held_play = ""
	show_notice(words, &"warning")
	if tell.is_valid():
		tell.call(words)

func row_entry(character: String) -> Dictionary:
	var listed: Array = chars.get("chars", []) if chars.get("chars") is Array else []
	for entry: Variant in listed:
		if entry is Dictionary and str((entry as Dictionary).get("name", "")) == character:
			return entry
	return {}

func refresh_profiles() -> void:
	if visible:
		build_rows()

func info_selection() -> void:
	if selected.is_empty() or info_selected.disabled:
		return
	var character: String = selected
	if not send_line("info " + character):
		return
	info_asked = character
	info_lines.text = "Asking MUME…"
	HudStyle.tint(info_lines, &"text_dim")
	info_panel.visible = true
	_info_capturing = true
	_info_text = ""

func hide_info() -> void:
	info_asked = ""
	_info_capturing = false
	_info_text = ""
	info_panel.visible = false

func on_info_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		hide_info()
		info_panel.accept_event()

func on_terminal_output(text: String, source: String, go_ahead: bool) -> void:
	if source != "mud":
		return
	if creating:
		create_wizard.feed_output(text, go_ahead)
	if _info_capturing:
		_info_text += AnsiText.strip(text)

func prompt_word() -> String:
	return _prompt_text

func show_info_text(text: String) -> void:
	_info_capturing = false
	var kept: PackedStringArray = []
	for line: String in text.replace("\r", "").split("\n"):
		kept.append(line.strip_edges(false, true))
	while not kept.is_empty() and (kept[kept.size() - 1].strip_edges().is_empty() or (not prompt_word().is_empty() and kept[kept.size() - 1].strip_edges().begins_with(prompt_word()))):
		kept.remove_at(kept.size() - 1)
	while not kept.is_empty() and kept[0].strip_edges().is_empty():
		kept.remove_at(0)
	if kept.size() > INFO_LINES:
		kept = kept.slice(0, INFO_LINES)
		kept.append("…")
	info_lines.text = "\n".join(kept) if not kept.is_empty() else "MUME said nothing."
	HudStyle.tint(info_lines, &"text" if not kept.is_empty() else &"text_dim")
	info_panel.visible = true

func show_create() -> void:
	if _awaiting_create:
		return
	clear_waiting()
	drop_held_play()
	notice.visible = false
	if paging():
		_awaiting_create = true
		if not more_button.disabled and not answer_pager("q", true):
			_awaiting_create = false
			send_failed("create")
		return
	_begin_create()

func _begin_create() -> void:
	_awaiting_create = false
	creating = true
	create_wizard.visible = true
	update_visible()
	create_wizard.begin()
	if send_line("create"):
		create_wizard.note_sent("create")
	else:
		hide_create()

func hide_create() -> void:
	creating = false
	create_wizard.visible = false
	create_wizard.release_typing_focus()
	update_visible()

func _on_wizard_finished(created: Dictionary) -> void:
	hide_create()
	_pending_created = created.duplicate(true)
	var label: String = str(created.get("name", "character"))
	if send_line("list"):
		show_notice("Created %s. Refreshing account list…" % label, &"text_dim")
		return
	_pending_created = {}
	show_notice("Created %s. Could not refresh character list; press Refresh." % label, &"warning")

func show_reply(fields: Dictionary) -> void:
	match str(fields.get("kind", "")):
		"prompt":
			_prompt_text = str(fields.get("text", "")).strip_edges()
			if _awaiting_create:
				_begin_create()
			elif creating:
				create_wizard.on_account_prompt(race_table)
			elif _info_capturing and not _info_text.strip_edges().is_empty():
				show_info_text(_info_text)
		"wait":
			var seconds: int = int(fields.get("seconds", 0)) if fields.get("seconds") is float or fields.get("seconds") is int else 0
			if not _played.is_empty() and row_panels.has(_played):
				waits[_played] = int(clock_ms.call()) + seconds * 1000
				select(_played)
				build_rows()
			else:
				show_notice("You must wait %s before that character can log in again (its rent)." % wait_words(seconds), &"warning")
		"unknown":
			var command: String = str(fields.get("command", ""))
			show_notice("MUME's account menu does not know '%s'." % command if not command.is_empty()
				else str(fields.get("text", "MUME did not know that command.")), &"warning")
		_:
			var text: String = str(fields.get("text", ""))
			if not text.is_empty():
				show_notice(text, &"text_dim")

func wait_left(character: String) -> int:
	return maxi(0, ceili((waits.get(character, 0) - int(clock_ms.call())) / 1000.0)) if waits.has(character) else 0

func tick_waits() -> void:
	if waits.is_empty():
		return
	for character: String in waits.keys():
		if wait_left(character) <= 0:
			waits.erase(character)
	var words: PackedStringArray = []
	for character: String in waits:
		words.append(character + wait_words(wait_left(character)))
	var shown: String = ",".join(words)
	if shown != _waits_shown:
		_waits_shown = shown
		build_rows()

func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.account_screen")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.account_screen")

func process_frame_work(_delta: float) -> void:
	if visible:
		tick_waits()
		if play_wait_words() != _wait_shown:
			paint_play()
		if not _held_play.is_empty() and ready_to_play():
			play_now(_held_play)

func paint_play() -> void:
	var playing: bool = not selected.is_empty() and row_panels.has(selected) and bool(row_panels[selected].get_meta("playing", false))
	_wait_shown = play_wait_words()
	play_selected.text = ENTER_WORDS
	play_selected.disabled = selected.is_empty() or playing
	play_selected.tooltip_text = ("Choose a character" if selected.is_empty() else "%s is in the game" % selected) \
		if play_selected.disabled else "Play %s" % selected
	if not _wait_shown.is_empty() and not playing:
		play_selected.text = _wait_shown
		play_selected.disabled = true
		play_selected.tooltip_text = "Waiting for the world and its shaders"

func ready_to_play() -> bool:
	return play_wait_words().is_empty()

func play_wait_words() -> String:
	return str(entry_refusal.call()) if entry_refusal.is_valid() else ""

static func wait_words(seconds: int) -> String:
	if seconds <= 0:
		return "a little"
	if seconds < 60:
		return "%d sec" % seconds
	var minutes: int = ceili(seconds / 60.0)
	return "%d min" % minutes

func show_notice(text: String, token: StringName) -> void:
	notice.text = text
	HudStyle.tint(notice, token)
	notice.visible = true

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER) and not creating:
		if not play_selected.disabled:
			play_character(selected)
		get_viewport().set_input_as_handled()
		return
	if (key.keycode == KEY_UP or key.keycode == KEY_DOWN) and not creating:
		select_step(-1 if key.keycode == KEY_UP else 1)
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE:
		if creating:
			create_wizard.request_cancel()
		else:
			dismiss()
		get_viewport().set_input_as_handled()
