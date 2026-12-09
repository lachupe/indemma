extends PanelContainer

# The character select (TODO 11.9): MUME's account menu as a window. MMapper.Session.State's `game` says
# whether a character is in the game; while it is one of MENU_WORDS -- "menu" (MUME waits at `Account> `
# after the pass phrase), "rented" or "quit" (at the menu that follows a rent or a quit, where MMapper
# keeps the word that says more, docs/specs/mmapper_frontend_protocol_spec.md section 4) -- MUME is at
# its account menu, and it shows the account's characters from MMapper.Account.Chars (the same spec,
# section 35) as rows: the name, the race, the class and level, where the character is, when it last
# logged on, its rent and its delete state, a playing one marked; a Play button on each sends
# `play <name>`. The sorts MMapper.Account.Menu names send `list <sort>`, and "Create character"
# asks a name and sends `create <name>`: MUME's questions after that are plain terminal text, answered
# on the command line. MMapper.Account.Reply says why a play was refused (the rent cooldown) or that
# MUME did not know a command, in a line under the list.
#
# A list longer than MUME's screen stops at MUME's pager ("*** Return: continue, b: back, r: redisplay,
# q: quit (84%) ***"): Chars then comes with `more`. Since 2026-10-03 MMapper tells MUME of a screen
# taller than any list (FrontendSession's NAWS), so the pager should not come; where it does (a list taller
# than that), the rows so far are shown and the window answers the
# pager by itself with the Return that continues, once a page (FIX.25), so that the list pages through
# without a click. More (that Return) and Stop (`q`) stay under the rows for a page left waiting. A line
# of the menu's sent while the pager waits -- Play, a sort, Create -- leaves the pager with `q` first,
# since the pager would read it as its own answer; the menu reads the line after it. The rows scroll
# where they are more than the window holds.
#
# A click on a row selects it, and the one Play [name] in the foot plays the character selected; a double click plays it
# at once (FIX.24). FIX.817 (the Fable review of 2026-12-03, A1-A6; the user: "Info for character appears BELOW, while
# there is plenty of space to the right", "dropped important information from the original list - last login, retired
# or not", "Char seletion screen uses too big font"): a Workspace window, the list pane | a rule | the details pane.
# The list keeps MUME's columns a player chooses by (Name, Class and level, Race, Last on, Status: in the game, a rent
# wait, retired), in ListRows at the list size, MUME's "retired" as its word, neither dimmed nor sorted last (Q5,
# read again 2026-12-03); its column heads sort by MUME's `list <sort>`, the sorts no column stands for in the head's
# Order menu, Refresh in the head. The pane holds the selected character's facts (Level, Where, Last on, Rent, Delete,
# Profile) and MUME's `info` reply. Narrower than a
# Workspace, the pane folds under the list. Create character… stands apart in the foot and opens its own step; while
# playing, the window names the character in the game and why it only shows.
#
# Window 2 of the start (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"): each row names the profile stored for
# its character (one profile per MUME character, ProfileStore.find_character(); `profile_of` says which), or "new".
# Play asks `before_play` first: the profiles controller loads the character's profile and lets the play go, or,
# where the character has none, has one made first and plays it once made (play_now()).
#
# "More from MUME" (FIX.61's Info, the user's pick of 2026-10-03) sends the account menu's `info <name>` for the selected
# character and shows MUME's reply, as MUME printed it up to its next prompt, in the details pane; a click on it, Play or
# another ask closes or replaces it. Nothing of the reply is read here: it is shown.
#
# At the menu with no Chars yet it sends `list` once, through the one send path (echoed once, as
# anything typed is); again only after MUME connects anew. The window goes when the game starts: `game`
# becoming "playing", or MUME's own Char.Name or first Room.Info, whichever comes first, never a timer.
# Escape (or Close) puts it away until MUME is back at its menu.
#
# It takes no key but Escape, and letters only in its own name field while the name is typed: the
# command line and the world's hotkeys keep theirs. It does not stop the world either (a popup that
# does not block), since the new character's questions are answered on the command line.

## A Play button was pressed and `play <name>` went out.
signal play_requested(character: String)
## Closed by Escape or by Close.
signal closed

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

## The details pane's width beside the list (guide 8.5: 280-360).
const PANE_WIDTH: float = 320.0
## The least the Name column is given beside the pane before the pane folds under the list.
const LEAST_NAME: float = 96.0
## The most lines of MUME's reply to `info` the pane keeps.
const INFO_LINES: int = 40
## The height the pane gives MUME's `info` reply before it scrolls.
const INFO_HEIGHT: float = 140.0
## MUME's race columns, as its list prints them (the spec's values seen), in words; `bn` read as Black
## Númenórean and `zau` as Zaugurz (data/races.json), neither checked against a current list. Others stay
## as MUME prints them.
const RACES: Dictionary = {"orc": "Orc", "dwa": "Dwarf", "elf": "Elf", "bn": "Black Númenórean", "man": "Man",
	"zau": "Zaugurz", "tro": "Troll", "hob": "Hobbit", "h-e": "Half-elf"}
## The Sub column's abbreviations in words, as far as they are known (the user's list of 2026-10-02 against
## data/races.json's subraces); another stays as MUME prints it.
const SUBRACES: Dictionary = {"dún": "Dúnadan", "roh": "Rohir", "eri": "Eriadoran", "fir": "Firebeard",
	"nol": "Noldo", "sil": "Sinda", "tar": "Tarkhnarb", "cav": "Cave"}
## The class letters of the Lvl column.
const CLASSES: Dictionary = {"W": "Warrior", "M": "Mage", "C": "Cleric", "T": "Thief", "R": "Ranger"}
## The character in the game: the palette's `good` (FIX.453).
const PLAYING: StringName = &"good"
## The list's columns (guide 9.2, 9.5; FIX.817, the user 2026-12-03: "dropped important information from the original
## list - last login, retired or not"), with the sort of MUME's `list <sort>` a column's head sends where the menu names
## it. Where, Rent and Profile are the details pane's.
const COLUMN_TITLES: Array[String] = ["Name", "Class and level", "Race", "Last on", "Status"]
const COLUMN_SORTS: Array[String] = ["alphabetic", "level", "race", "", ""]
## MUME's age units, as its Logon column writes them, to the list's short ones ("2 d", "5 w").
const AGE_UNITS: Dictionary = {"sec": "s", "min": "min", "hour": "h", "hr": "h", "day": "d", "week": "w", "wk": "w",
	"month": "mo", "mth": "mo", "year": "y", "yr": "y"}

## MMapper.Session.State's `game` words for MUME waiting at its account menu, with the session up: after
## the pass phrase, after a rent and after a quit (FIX.145). Anything else -- "playing", "unknown", or ""
## before MMapper has said -- means a character is in the game, or MUME is not there.
const MENU_WORDS: Array[String] = ["menu", "rented", "quit"]

## Sends a line to MUME as typed input, (text: String) -> bool; the explorer's send_to_mume.
var send: Callable
## (said: String, source: String): a line this window sent by itself, not at a click for it, went (AutoCommands.note(),
## FIX.213): the `list` at the menu, the Return that pages it on, the `q` that leaves MUME's pager before a click's line.
var note: Callable
## Whether this client may speak now, () -> bool; a client that only observes shows but never sends.
var may_send: Callable = func() -> bool: return true
## The name of the profile stored for a character, (character: String) -> String, "" for none (TODO 11.10).
var profile_of: Callable
## Asked before a character is played, (character: String, row: Dictionary) -> bool: true lets the play go now;
## false holds it, and play_now() sends it later (the character's profile being made first).
var before_play: Callable
## "" when a character may be put in the game now, else the words of the wait (CommandSink.entry_refusal(), the one
## gate; ADR 0209 item 3, ADR 0242 item 9), and the gated send Play goes through (CommandSink.send_entry()). Not given
## (the tests), Play never waits and goes through `send`.
var entry_refusal: Callable
var enter: Callable
## What Play's words last said of the wait ("" when ready), so that _process() repaints only on a change.
var _wait_shown: String = ""

## MMapper.Session.State's `game`, "" until it says.
var game: String = ""
## The last MMapper.Account.Menu and .Chars payloads, {} until they come.
var menu: Dictionary = {}
var chars: Dictionary = {}
## `list` went out since MUME last connected, whether asked for here or not.
var list_sent: bool = false
## Escape or Close put the window away; it stays away until MUME is back at its menu.
var dismissed: bool = false
## Another window stands where this one would (the profile screen); it waits behind it.
var held: bool = false
## FIX.470 (decided by Fable, 2026-11-12): opened in the game by the Account button, which sends MUME's `account`: the
## list of that reply read only (no Play, Info, sorts or Create: they are the menu's commands), with Refresh.
var viewing: bool = false
## The list's head (guide 9.2): its columns sort by MUME's `list <sort>` where the menu names one (A4).
var list_head: ListRow.Head
## Refresh, in the window's head (P3): `list` at the menu, `account` in the game; pending until the list comes.
var refresh_account := Button.new()
## MUME's other sorts, those no column stands for ("side", "custom"), in one small menu at the head (A4).
var order_menu := MenuButton.new()
## While playing (FEAT.436): which character is in the game and why the list only shows (viewing_words()).
var viewing_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## The list pane | a rule | the details pane (guide 8.5; A1); folded under the list where the window is narrow.
var body := BoxContainer.new()
var pane_rule: Control
## The details pane (A1): the selected character's name, race and class, its facts, a rent wait, MUME's `info`.
var details_pane := VBoxContainer.new()
var pane_name := HudStyle.text("", HudStyle.TITLE_SIZE, &"title")
var pane_sub := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var facts: GridContainer
var restriction_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
## The rent waits MUME gave, by character: when each ends, on clock_ms (FIX.776 A2: it was the words MUME said, which
## never counted down or went). The status column and the pane show the time left; a wait that has passed goes.
var waits: Dictionary[String, int] = {}
var clock_ms: Callable = func() -> int: return Time.get_ticks_msec()
## What the waits said when last shown: the rows are built again only when a word of it changes.
var _waits_shown: String = ""
## The character last asked to play: a wait reply is its.
var _played: String = ""
## Create character's own step (FEAT.436): the list's parts hide while it shows.
var creating: bool = false
## FIX.776 A3: the list's page (everything under the head down to the list's foot) and the Create page are shown one at
## a time; the Create page's problem stands under its field and its buttons in a foot of its own.
var list_page := VBoxContainer.new()
var list_foot: HBoxContainer
var create_foot: HBoxContainer
var create_title := HudStyle.text("Create a character", HudStyle.SMALL_SIZE, &"title")

var title := HudStyle.text("Characters", HudStyle.WINDOW_SIZE, &"title")
## The account's name, dim beside the title (A6).
var account_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var close_button := Button.new()
var rows := VBoxContainer.new()
## The rows' scrolling body: as tall as they are, shortened by WindowPlace to the room (guide 8.3).
var rows_scroll: ScrollContainer
## The count under the list (guide 9.6).
var count_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## MUME's pager waits: what it says, and the two answers.
var more_row := HBoxContainer.new()
var more_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var more_button := Button.new()
var stop_button := Button.new()
var empty_label := HudStyle.text("Asking MUME…", HudStyle.SMALL_SIZE, &"text_dim")
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var create_button := Button.new()
var create_row := HBoxContainer.new()
var create_field := LineEdit.new()
var create_go := Button.new()
var create_cancel := Button.new()
var create_problem := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The rows, by character name, in the order shown, and the one a click selected ("" none): Play plays it.
var row_panels: Dictionary[String, ListRow] = {}
var selected: String = ""
## The character played last, () -> String ("" for none): preselected when the list comes (FIX.772 A1).
var last_played: Callable = Callable()
var play_selected := Button.new()
## "More from MUME" at the pane's foot (FIX.61), and the part of the pane MUME's reply fills; the character asked about.
var info_selected := Button.new()
var info_panel := VBoxContainer.new()
var info_lines := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var info_scroll := ScrollContainer.new()
var info_asked: String = ""
## MUME's reply to `info` gathered so far, while it is awaited.
var _info_capturing: bool = false
var _info_text: String = ""
## The prompt MMapper last named in an Account.Reply of kind "prompt" ("Account>", ARCH.8 slice 7). The end of the `info`
## reply and the prompt line to cut come from that event, not from the text.
var _prompt_text: String = ""
## The pager's page last answered by itself (its percent and the rows by then), so that a page MUME shows
## again is not answered twice; -1 while no pager waits.
var _answered_percent: int = -1
var _answered_rows: int = -1
## A line of the menu's (Play, a sort, Create) pressed while the pager's next page was on its way: it goes
## when that page has come (send_waiting()).
var _waiting_line: String = ""
var _waiting_through: Callable = Callable()

func _init() -> void:
	name = "AccountScreen"
	visible = false
	custom_minimum_size.x = WindowPlace.class_width(&"workspace", Vector2.ZERO)
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	close_button.name = "Close"
	# The head (A6, P3, A4): Characters · the account, then the other sorts, Refresh and ×.
	var head_gap := Control.new()
	head_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.window_button(order_menu, "Order ▾")
	order_menu.name = "Order"
	order_menu.tooltip_text = "MUME's other orders for the list"
	order_menu.get_popup().id_pressed.connect(func(id: int) -> void:
		sort_by(str(order_menu.get_popup().get_item_metadata(order_menu.get_popup().get_item_index(id)))))
	refresh_account.name = "Refresh"
	HudStyle.window_button(refresh_account, "Refresh", &"", refresh)
	column.add_child(HudStyle.window_head(title, dismiss, [account_label, head_gap, order_menu, refresh_account] as Array[Control],
		close_button))
	title.size_flags_horizontal = Control.SIZE_FILL
	# The list's page: the read-only line, then the list pane | rule | details pane.
	list_page.name = "ListPage"
	list_page.add_theme_constant_override("separation", HudStyle.GAP)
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
	list_head = HudStyle.list_head(columns()) as ListRow.Head
	list_head.sort.connect(func(key: StringName) -> void: sort_by(String(key)))
	list_pane.add_child(list_head)
	list_pane.add_child(HudStyle.rule())
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	rows_scroll = HudStyle.scroll_body(rows)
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
	# The Return MUME's pager waits for, and its `q`: sent on the press, never by themselves.
	HudStyle.window_button(more_button, "More", &"", func() -> void: answer_pager(""))
	more_row.add_child(more_button)
	HudStyle.window_button(stop_button, "Stop", &"", func() -> void: answer_pager("q"))
	more_row.add_child(stop_button)
	list_pane.add_child(more_row)
	pane_rule = HudStyle.rule(true)
	body.add_child(pane_rule)
	build_pane()
	body.add_child(details_pane)
	# MUME's notice stays on both pages: a name MUME refuses is said there while Create shows.
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.visible = false
	column.add_child(notice)
	# Create character's own step (FEAT.436): its title, then [field], its problem, and [Cancel] [Create] in its foot.
	create_title.visible = false
	column.add_child(create_title)
	create_row.visible = false
	create_row.add_theme_constant_override("separation", HudStyle.GAP)
	create_field.placeholder_text = "The new character's name"
	create_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	create_field.text_submitted.connect(func(_text: String) -> void: create_character())
	create_field.text_changed.connect(func(_text: String) -> void: check_name())
	create_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_row.add_child(create_field)
	column.add_child(create_row)
	create_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	create_problem.visible = false
	column.add_child(create_problem)
	HudStyle.window_button(create_cancel, "Cancel", &"", hide_create)
	HudStyle.window_button(create_go, "Create character", &"primary", create_character)
	# The foot (A1, guide 5.4): Create character… a secondary left of Play [name], the default, rightmost.
	play_selected.name = "PlaySelected"
	HudStyle.window_button(play_selected, "Play", &"primary", play_selection)
	HudStyle.window_button(create_button, "Create character…", &"", show_create)
	list_foot = HudStyle.window_foot([create_button, play_selected] as Array[Button])
	column.add_child(list_foot)
	create_foot = HudStyle.window_foot([create_cancel, create_go] as Array[Button])
	create_foot.name = "CreateFoot"
	create_foot.visible = false
	column.add_child(create_foot)
	build_sorts()

## The details pane (A1): name, race and class, the facts (fact_rows), a rent wait, MUME's `info` reply once asked, and
## "More from MUME" at its foot.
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
	info_selected.size_flags_horizontal = Control.SIZE_SHRINK_END
	details_pane.add_child(info_selected)

## The list's columns (guide 9.2): the name expands; every other column as wide as its widest value (column_widths());
## a head sorts where MUME's menu names its sort and the list is MUME's menu, not `account`'s reply.
func columns(widths: Array[float] = []) -> Array[Dictionary]:
	var sorts: Array = menu.get("sorts", []) if menu.get("sorts") is Array else []
	var made: Array[Dictionary] = []
	for at: int in COLUMN_TITLES.size():
		var sort: String = COLUMN_SORTS[at]
		made.append({"title": COLUMN_TITLES[at], "width": widths[at] if at < widths.size() else (0.0 if at == 0 else 72.0),
			"align": HORIZONTAL_ALIGNMENT_RIGHT if at == 3 else HORIZONTAL_ALIGNMENT_LEFT,
			"sort_key": StringName(sort) if not sort.is_empty() and sort in sorts and not viewing else &""})
	return made

## Listens to MMapper's packages on `router` and speaks through `sender`, (text: String) -> bool.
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

# -- What MMapper says ---------------------------------------------------------------------

func on_package(package: String, payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	match package:
		Protocol.MMAPPER_ACCOUNT_MENU:
			menu = fields
			build_sorts()
		Protocol.MMAPPER_ACCOUNT_CHARS:
			chars = fields
			list_sent = true
			build_rows()
			send_waiting()
			answer_page()
		Protocol.MMAPPER_ACCOUNT_REPLY:
			show_reply(fields)
		Protocol.CHAR_NAME, Protocol.ROOM_INFO:
			# MUME's own word that the character is in the game, whether or not MMapper's `game` has said so yet:
			# the window goes at once, at the menu after a rent or a quit as at any other (FIX.145).
			if game in MENU_WORDS:
				game = "playing"
				hide_create()
				notice.visible = false
				hide_info()
				_waiting_line = ""
				update_visible()

func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	if state.gone():
		# MMapper forgets the account on a new MUME connection; so does this window.
		forget()
		return
	var was: String = game
	game = state.game
	if game in MENU_WORDS:
		viewing = false
		# A menu MUME has come back to: the answer to the character that has just left, and the window
		# that was put away with it, comes back too (FIX.145).
		if was not in MENU_WORDS:
			dismissed = false
		ask_list()
	elif game == "playing":
		hide_create()
		notice.visible = false
		hide_info()
		_waiting_line = ""
	update_visible()

## Everything about the account, as when MUME was never there.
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
	_waiting_line = ""
	notice.visible = false
	hide_info()
	build_sorts()
	build_rows()
	update_visible()

## `list` once, at the menu with no Chars yet, where this client may speak.
func ask_list() -> void:
	if list_sent or not chars.is_empty() or not send.is_valid() or not bool(may_send.call()):
		return
	list_sent = bool(send.call("list"))
	if list_sent:
		say_auto("list")

func say_auto(said: String) -> void:
	if note.is_valid():
		note.call(said, AutoCommands.SOURCE_CHARACTER_SELECT)

## Fits the window to the room beside the room panel (FIX.739, WindowPlace.place()): a Workspace window (guide 8.2),
## its preferred width where the room allows it, else the room, never below a Compact window's; under the Workspace's
## least the details pane folds under the list (guide 8.5).
func fit_room(room: Vector2) -> void:
	var workspace: Dictionary = WindowPlace.CLASSES[&"workspace"]
	var width: float = WindowPlace.class_width(&"workspace", Vector2.ZERO)
	if room.x > 0.0:
		width = HudStyle.fitted_width(float(workspace["preferred"]), room.x, float(WindowPlace.CLASSES[&"compact"]["least"]))
	custom_minimum_size.x = width
	fold(width < maxf(float(workspace["least"]), side_by_side_width()))

## The least width the list and the pane need side by side: the list's fixed columns, its name's least and the row
## padding, the rule and its gaps, the pane and the window's margins.
func side_by_side_width() -> float:
	var widths: Array[float] = column_widths()
	var list: float = LEAST_NAME + 4.0 * HudStyle.GAP + HudStyle.GAP_COLUMN * (widths.size() - 1)
	for width: float in widths:
		list += width
	return ceilf(list + 2.0 * HudStyle.GAP_GROUP + 1.0 + PANE_WIDTH + 2.0 * HudStyle.WINDOW_MARGIN)

## The details pane beside the list (`folded` false), or under it.
func fold(folded: bool) -> void:
	body.vertical = folded
	pane_rule.visible = not folded
	details_pane.custom_minimum_size.x = 0.0 if folded else PANE_WIDTH
	details_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL if folded else Control.SIZE_FILL

## Refresh in the head (P3): the menu's `list`, or MUME's `account` in the game; pending until the list comes.
func refresh() -> void:
	if viewing:
		send_account()
	elif not send_line("list"):
		return
	HudStyle.pending(refresh_account, true)

## A column head's press, or the Order menu's: MUME's `list <sort>`, the column shown sorted.
func sort_by(word: String) -> void:
	if word.is_empty() or viewing:
		return
	send_line("list " + word)
	list_head.set_sorted(StringName(word) if word in COLUMN_SORTS else &"")

func update_visible() -> void:
	var show: bool = (game in MENU_WORDS or viewing) and not dismissed and not held
	for part: Control in [info_selected, play_selected, create_button]:
		part.visible = not viewing and not creating
	order_menu.visible = not viewing and order_menu.get_popup().item_count > 0
	list_page.visible = not creating
	list_foot.visible = not creating and not viewing
	create_foot.visible = creating
	viewing_line.visible = viewing
	viewing_line.text = viewing_words()
	if visible == show:
		return
	visible = show
	if show:
		build_rows()
	else:
		create_field.release_focus()

func set_held(holding: bool) -> void:
	held = holding
	update_visible()

## Escape or Close: away until MUME is at its menu again.
func dismiss() -> void:
	dismissed = true
	viewing = false
	hide_create()
	update_visible()
	closed.emit()

## Brings the window back while MUME is at its menu (Game > Characters…, the Account button). With a character in the
## game it sends MUME's own `account` instead (the user, 2026-10-16: "account button should send account, not just
## list"): `list` there is the shops' command; the window opens read only (`viewing`) and fills with the reply (FIX.470).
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

## MUME's own `account`, in the game: its reply is the account's list (MMapper.Account.Chars).
func send_account() -> void:
	if send.is_valid() and bool(may_send.call()) and bool(send.call("account")):
		say_auto("account")

## Whether its name field is being typed into, so that no hotkey acts on what is typed.
func typing() -> bool:
	return visible and create_field.is_editing()

# -- Building ------------------------------------------------------------------------------

## MUME's sorts (Account.Menu): the column heads that stand for one sort by it (A4); the rest go in the Order menu.
func build_sorts() -> void:
	var popup: PopupMenu = order_menu.get_popup()
	popup.clear()
	for sort: Variant in menu.get("sorts", []):
		var word: String = str(sort)
		if word in COLUMN_SORTS:
			continue
		popup.add_item(word.capitalize())
		popup.set_item_metadata(popup.item_count - 1, word)
	order_menu.visible = not viewing and popup.item_count > 0
	list_head.columns = columns(column_widths())
	list_head.build()

func build_rows() -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	row_panels.clear()
	more_button.disabled = false
	stop_button.disabled = false
	HudStyle.pending(refresh_account, false)
	viewing_line.text = viewing_words()
	var account: String = str(chars.get("account", ""))
	account_label.text = "· %s" % account if not account.is_empty() else ""
	var listed: Array = shown_entries()
	list_head.columns = columns(column_widths())
	list_head.build()
	for entry: Dictionary in listed:
		rows.add_child(build_row(entry, rows.get_child_count()))
	# The selection outlives a new list where its character is still in it.
	# A first list preselects (FIX.772 A1); a selection whose character left the list is dropped, not replaced.
	if not row_panels.has(selected):
		selected = preselected() if selected.is_empty() else ""
	show_selection()
	empty_label.visible = listed.is_empty()
	if chars.has("chars") and listed.is_empty():
		empty_label.text = "No characters on this account yet · Create character…"
	else:
		empty_label.text = "Asking MUME…"
	count_label.text = "%d character%s" % [listed.size(), "" if listed.size() == 1 else "s"]
	count_label.visible = not listed.is_empty()
	# As tall as the rows; WindowPlace.fit_bodies() shortens it to the room (guide 8.3).
	rows_scroll.custom_minimum_size.y = listed.size() * (HudStyle.LIST_ROW + HudStyle.GAP_LIST_ROW)
	more_row.visible = paging()
	if paging():
		var percent: Variant = chars.get("percent")
		more_label.text = "MUME's list goes on: %d characters so far%s. More asks MUME for the rest." % [listed.size(),
			" (%d %%)" % int(percent) if percent is float or percent is int else ""]
		# The newest rows are the ones just come.
		# Once the rows are laid out and the bar knows how far it goes.
		var bar: VScrollBar = rows_scroll.get_v_scroll_bar()
		bar.changed.connect(func() -> void: rows_scroll.scroll_vertical = int(bar.max_value), CONNECT_ONE_SHOT)
	else:
		rows_scroll.scroll_vertical = 0

## MUME's rows in the order shown: as MUME listed them (its sort). "retired" in MUME's Delete column is a rent state
## of a character that still plays, so it neither sorts last nor dims (2026-12-03, the live account list).
func shown_entries() -> Array[Dictionary]:
	var listed: Array = chars.get("chars", []) if chars.get("chars") is Array else []
	var shown: Array[Dictionary] = []
	for entry: Variant in listed:
		if entry is Dictionary:
			shown.append(entry)
	return shown

## A row's cells' words, in column order.
func cells_of(entry: Dictionary) -> Array[String]:
	return [str(entry.get("name", "")), class_word(entry), race_word(str(entry.get("race", ""))),
		short_age(str(entry.get("logon", ""))), status_of(entry)]

## Each column's width but the name's: its widest value or its title, at the window's sizes (guide 9.2).
func column_widths() -> Array[float]:
	var font: Font = get_theme_font(&"font", &"Label")
	var widths: Array[float] = [0.0]
	for at: int in range(1, COLUMN_TITLES.size()):
		var widest: float = text_width(font, COLUMN_TITLES[at] + " ▾", HudStyle.WINDOW_META_SIZE)
		for entry: Dictionary in shown_entries():
			widest = maxf(widest, text_width(font, cells_of(entry)[at], HudStyle.WINDOW_CONTROL_SIZE))
		widths.append(ceilf(widest))
	return widths

static func text_width(font: Font, words: String, size: int) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if font != null else words.length() * size * 0.6

## Whether MUME's pager waits in the middle of the list (Chars' `more`).
func paging() -> bool:
	return bool(chars.get("more", false))

## The player's answer to MUME's pager: "" is the Return that continues, "q" leaves the list. The line
## goes while the pager waits and at no other time. Whether it went. `by_itself`: the window's own answer, not More's
## or Stop's, said in the Log.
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
		# `q` ends the list where it stands: MUME sends no more of it, so the rows shown are all there is.
		chars = chars.duplicate()
		chars.erase("more")
		more_row.visible = false
	return true

## A page of the list MUME's pager holds, answered by itself with the Return that continues (FIX.25): the
## list pages through without a click. Once a page: a page MUME shows again (the same percent and rows) is
## left to More, so that nothing goes back and forth with MUME. Only where this client may speak.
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
	if not send.is_valid() or not bool(may_send.call()):
		return
	if answer_pager("", true):
		_answered_percent = at
		_answered_rows = listed

# -- Choosing a row (FIX.24) ----------------------------------------------------------------

## The row to begin with (FIX.772 A1): the character played last where it is listed and not in the game, else the only
## one that can be played, else none.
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

## Up and Down move the selection along the rows.
func select_step(step: int) -> void:
	var order: Array[String] = []
	order.assign(row_panels.keys())
	if order.is_empty():
		return
	var at: int = order.find(selected)
	select(order[clampi(at + step, 0, order.size() - 1)] if at >= 0 else order[0 if step > 0 else order.size() - 1])

func select(character: String) -> void:
	selected = character if row_panels.has(character) else ""
	show_selection()

## The selected row picked, and Play in the foot naming it; off with nothing selected or the selected character already
## in the game.
func show_selection() -> void:
	for character: String in row_panels:
		row_panels[character].set_picked(character == selected)
	paint_play()
	info_selected.disabled = selected.is_empty()
	info_selected.tooltip_text = "Choose a character" if selected.is_empty() else ""
	show_details()

## The details pane (A1): the selected character's name, race and class, its facts, and a rent wait MUME gave for it.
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
		return
	pane_name.text = selected
	pane_name.tooltip_text = selected
	var kind: String = race_word(str(entry.get("race", "")), str(entry.get("sub", "")))
	var job: String = str(CLASSES.get(str(entry.get("class", "")), ""))
	pane_sub.text = " · ".join(PackedStringArray([kind, job].filter(func(word: String) -> bool: return not word.is_empty())))
	var stored: String = str(profile_of.call(selected)) if profile_of.is_valid() else ""
	var rows: Array = [
		["Level", known(level_word(entry))],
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

## The details pane's words, a line each: the name, race and class, then "Key: value" (the tests read it).
func details_text() -> String:
	var lines: PackedStringArray = [pane_name.text, pane_sub.text]
	var cells: Array[Node] = facts.get_children()
	for at: int in range(0, cells.size() - 1, 2):
		lines.append("%s: %s" % [(cells[at] as Label).text, (cells[at + 1] as Label).text])
	if restriction_line.visible:
		lines.append(restriction_line.text)
	return "\n".join(lines)

## An unknown value is "—" (guide 2.5).
static func known(value: String) -> String:
	return value.strip_edges() if not value.strip_edges().is_empty() else "—"

## Whether MUME's Delete column says "retired" (Q5), shown as MUME's word in the Status column. The word is a rent
## state: in the user's live list of 2026-12-03 every character, active ones too, read "retired" (and "free" or
## "forever" in the Rent column before it), so it never dims a row or sorts it last. The column's other words are
## "never" and how long until MUME deletes an idle character ("13 days", "11 mths"; the protocol spec's
## `MMapper.Account.Chars`): deletion(). A character in the game shows "● in the game" instead.
static func retired(entry: Dictionary) -> bool:
	return not bool(entry.get("playing", false)) and str(entry.get("delete", "")).strip_edges().to_lower() == "retired"

## How long until MUME deletes the idle character, as its Delete column says ("13 days"), else "" (never, retired).
static func deletion(entry: Dictionary) -> String:
	var word: String = str(entry.get("delete", "")).strip_edges()
	return "" if word.to_lower() in ["", "never", "retired"] else word

## MUME's Delete column for the details pane, as MUME says it: "never", "retired", "in 13 days", or "—" unknown.
static func delete_words(entry: Dictionary) -> String:
	if not deletion(entry).is_empty():
		return "in %s" % deletion(entry)
	var word: String = str(entry.get("delete", "")).strip_edges()
	return word if not word.is_empty() else "—"

## The Status column (A2, guide 9.4): empty for ready; "● in the game", "wait 4 min", "retired".
func status_of(entry: Dictionary) -> String:
	var character: String = str(entry.get("name", ""))
	if bool(entry.get("playing", false)):
		return "● in the game"
	if waits.has(character):
		return "wait %s" % wait_words(wait_left(character))
	if retired(entry):
		return "retired"
	return ""

## The Status column's colour (guide 3.2): in the game `good`, a wait `warning`, retired `text_dim`.
func status_token(entry: Dictionary) -> StringName:
	if bool(entry.get("playing", false)):
		return PLAYING
	if waits.has(str(entry.get("name", ""))):
		return &"warning"
	return &"text_dim"

## MUME's Logon words, short: "2 days" -> "2 d", "7 mths" -> "7 mo"; words it does not know stay.
static func short_age(words: String) -> String:
	var parts: PackedStringArray = words.strip_edges().split(" ", false)
	if parts.size() != 2 or not parts[0].is_valid_int():
		return words.strip_edges()
	for unit: String in AGE_UNITS:
		if parts[1].to_lower().begins_with(unit):
			return "%s %s" % [parts[0], AGE_UNITS[unit]]
	return words.strip_edges()

## While playing: the character in the game, and why the list only shows.
func viewing_words() -> String:
	var listed: Array = chars.get("chars", []) if chars.get("chars") is Array else []
	for entry: Variant in listed:
		if entry is Dictionary and bool((entry as Dictionary).get("playing", false)):
			return "%s is in the game: this list only shows. Rent or quit to play another character." % str((entry as Dictionary).get("name", ""))
	return "A character is in the game: this list only shows. Rent or quit to play another character."

## Play in the foot: the character selected.
func play_selection() -> void:
	if not selected.is_empty() and not play_selected.disabled:
		play_character(selected)

## A character's row (ListRow, guide 9.3): its name in `title`, class and level, race, last on, status (MUME's
## "retired" as its word, the row not dimmed). A click selects it; a double click plays it (FIX.24).
func build_row(entry: Dictionary, index: int) -> ListRow:
	var character: String = str(entry.get("name", ""))
	var playing: bool = bool(entry.get("playing", false))
	var words: Array[String] = cells_of(entry)
	var cells: Array = []
	var name_cell := HudStyle.text(words[0], HudStyle.SMALL_SIZE, &"title")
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
	# Clicks are the row's (select, play); the wheel passes on to the rows' scroll.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.tint(row.cells()[4], status_token(entry))
	row.picked.connect(func(_row: ListRow) -> void: select(character))
	row.activated.connect(func(_row: ListRow) -> void:
		select(character)
		# The character already in the game is not played again.
		if not playing:
			play_character(character))
	row_panels[character] = row
	row.paint()
	return row

## The race in words, with the subrace after it where the list gives one: "Man · Dúnadan", "Half-elf".
static func race_word(race: String, subrace: String = "") -> String:
	var word: String = str(RACES.get(race, race.capitalize()))
	if subrace.is_empty():
		return word
	return "%s · %s" % [word, SUBRACES.get(subrace, subrace)]

## The class and level from the Lvl column: "Warrior 40", "Level 100" where MUME gives no class (never a bare number
## under "Class and level", the picture verdict of 2026-12-03, FIX.857), or MUME's own letters where they are not a class
## and a level (a Maia's "Mc").
static func class_word(entry: Dictionary) -> String:
	var letter: String = str(entry.get("class", ""))
	var level: Variant = entry.get("level")
	var numbered: bool = level is float or level is int
	if not letter.is_empty() and numbered:
		return "%s %d" % [CLASSES.get(letter, letter), int(level)]
	if numbered:
		return "Level %d" % int(level)
	return str(entry.get("lvl", ""))

## The level alone, for the pane's Level row (its class stands under the name): "40", or MUME's own letters ("Mc").
static func level_word(entry: Dictionary) -> String:
	var level: Variant = entry.get("level")
	return str(int(level)) if level is float or level is int else str(entry.get("lvl", ""))

# -- Acting --------------------------------------------------------------------------------

## A line of the menu's: `list`, `play`, `create`. While MUME's pager waits, which would read it as its own
## answer, the pager is left with `q` first and the menu reads the line after it (FIX.25). While the Return
## that continues is on its way the line waits for the next page (send_waiting()): a `q` sent then could
## reach the menu after the list's end, where it is `quit`. Whether the line went or waits.
func send_line(text: String, through: Callable = Callable()) -> bool:
	var sender: Callable = through if through.is_valid() else send
	if not sender.is_valid():
		return false
	if paging():
		if more_button.disabled:
			_waiting_line = text
			_waiting_through = sender
			return true
		if not answer_pager("q", true):
			return false
	return bool(sender.call(text))

## The line that waited for MUME's next page, once it has come (Chars): the pager left first if it still
## waits.
func send_waiting() -> void:
	if _waiting_line.is_empty():
		return
	var line: String = _waiting_line
	var sender: Callable = _waiting_through if _waiting_through.is_valid() else send
	_waiting_line = ""
	_waiting_through = Callable()
	if paging() and not answer_pager("q", true):
		return
	sender.call(line)

## Play, a double click, a row's Play: `before_play` is asked first (TODO 11.10), and may hold the play until the
## character's profile is made (play_now() then sends it).
func play_character(character: String) -> void:
	if not ready_to_play():
		show_notice("The world is still being prepared; Play opens once the game can run.", &"warning")
		return
	notice.visible = false
	_played = character
	hide_info()
	if before_play.is_valid() and not bool(before_play.call(character, row_entry(character))):
		return
	play_now(character)

## `play <name>` to MUME's menu, now.
func play_now(character: String) -> void:
	if send_line("play " + character, enter):
		play_requested.emit(character)

## The row MUME listed for `character`, or {}.
func row_entry(character: String) -> Dictionary:
	var listed: Array = chars.get("chars", []) if chars.get("chars") is Array else []
	for entry: Variant in listed:
		if entry is Dictionary and str((entry as Dictionary).get("name", "")) == character:
			return entry
	return {}

## Builds the rows again: the profiles stored for them may have changed (one was made).
func refresh_profiles() -> void:
	if visible:
		build_rows()

# -- Info (FIX.61) ---------------------------------------------------------------------------

## "More from MUME" at the pane's foot: MUME's `info <name>` for the selected character; its reply, up to MUME's next
## prompt, fills the pane's lower part (A1).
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

## A click on the panel puts it away.
func on_info_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		hide_info()
		info_panel.accept_event()

## MUME's text while an `info` is awaited: gathered up to MMapper's prompt event (show_reply).
func on_terminal_output(text: String, source: String, _go_ahead: bool) -> void:
	if not _info_capturing or source != "mud":
		return
	_info_text += AnsiText.strip(text)

## The prompt line to cut from the end of a reply: the one MMapper named (Account.Reply `prompt`), "" before it has.
func prompt_word() -> String:
	return _prompt_text

## The reply as MUME printed it, without the prompt it ended on and the empty lines around it.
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
	creating = true
	create_title.visible = true
	create_row.visible = true
	update_visible()
	create_field.text = ""
	create_problem.visible = false
	create_field.grab_focus()

func hide_create() -> void:
	creating = false
	create_title.visible = false
	create_row.visible = false
	update_visible()
	create_problem.visible = false
	create_field.release_focus()

## Why the name typed cannot be a MUME character's, or "".
func check_name() -> String:
	var typed: String = create_field.text.strip_edges()
	var problem: String = "" if typed.is_empty() else ProfileStoreScript.character_problem(typed)
	create_problem.text = problem
	create_problem.visible = not problem.is_empty()
	return problem

func create_character() -> void:
	var typed: String = create_field.text.strip_edges()
	if typed.is_empty() or not check_name().is_empty():
		return
	if send_line("create " + typed):
		hide_create()
		show_notice("MUME asks about the new character in the terminal: answer on the command line.", &"text_dim")

func show_reply(fields: Dictionary) -> void:
	match str(fields.get("kind", "")):
		"prompt":
			# MUME waits for an account command: the reply to an `info` is whole (ARCH.8 slice 7). Not a notice.
			_prompt_text = str(fields.get("text", "")).strip_edges()
			if _info_capturing and not _info_text.strip_edges().is_empty():
				show_info_text(_info_text)
		"wait":
			var seconds: int = int(fields.get("seconds", 0)) if fields.get("seconds") is float or fields.get("seconds") is int else 0
			# Beside the selection, for the character it is about (FEAT.436); the notice where none was asked.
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

## The seconds left of `character`'s rent wait, 0 for none.
func wait_left(character: String) -> int:
	return maxi(0, ceili((waits.get(character, 0) - int(clock_ms.call())) / 1000.0)) if waits.has(character) else 0

## The waits counting down: a passed one goes, and the rows and the selection are shown again when their words change.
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

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.account_screen")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.account_screen")

func process_frame_work(_delta: float) -> void:
	if visible:
		tick_waits()
		if play_wait_words() != _wait_shown:
			paint_play()

## Play in the foot: naming the selected character; off with none selected, the selected one already in the game, or
## while the world is being prepared (its words then say how far).
func paint_play() -> void:
	var playing: bool = not selected.is_empty() and row_panels.has(selected) and bool(row_panels[selected].get_meta("playing", false))
	_wait_shown = play_wait_words()
	play_selected.text = "Play %s" % selected if not selected.is_empty() else "Play"
	play_selected.disabled = selected.is_empty() or playing
	play_selected.tooltip_text = ("Choose a character" if selected.is_empty() else "%s is in the game" % selected) \
		if play_selected.disabled else ""
	if not _wait_shown.is_empty() and not playing:
		play_selected.text = _wait_shown
		play_selected.disabled = true
		play_selected.tooltip_text = "Waiting for the world and its shaders"

## Whether a character may be put in the game now, true where nothing says.
func ready_to_play() -> bool:
	return play_wait_words().is_empty()

## Play's words while it waits for the world ("Preparing the world · 62 %"), "" once it may play.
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
	# FIX.772 A1: Enter plays the selected character, Up and Down choose, as in the offline and profile lists.
	if (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER) and not create_row.visible:
		if not play_selected.disabled:
			play_character(selected)
		get_viewport().set_input_as_handled()
		return
	if (key.keycode == KEY_UP or key.keycode == KEY_DOWN) and not create_row.visible:
		select_step(-1 if key.keycode == KEY_UP else 1)
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE:
		if create_row.visible:
			hide_create()
		else:
			dismiss()
		get_viewport().set_input_as_handled()
