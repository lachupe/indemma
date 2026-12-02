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
# MUME did not know a command, in a line under the rows.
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
# at once (FIX.24). FEAT.436 (the dialogs review page 3): the rows hold the name, the level and whether the character
# can be played now (availability); what else MUME lists -- race, profile, where, logon, rent, delete -- and a rent
# wait MUME gave for it stand on the selection panel under the rows, with Info; Create character… stands at the list's
# head and opens its own step; while playing, the window names the character in the game and why it only shows.
#
# Window 2 of the start (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"): each row names the profile stored for
# its character (one profile per MUME character, ProfileStore.find_character(); `profile_of` says which), or "new".
# Play asks `before_play` first: the profiles controller loads the character's profile and lets the play go, or,
# where the character has none, has one made first and plays it once made (play_now()).
#
# Info beside Play (FIX.61, the user's pick of 2026-10-03) sends the account menu's `info <name>` for the selected
# character and shows MUME's reply, as MUME printed it up to its next prompt, in a small panel under the rows; a
# click on the panel, Play or another Info closes or replaces it. Nothing of the reply is read here: it is shown.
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

const WIDTH: float = 520.0
## The columns under the header: [title, width] (FEAT.436: name, level and availability; the rest on the selection panel).
const COLUMNS: Array = [["Name", 170.0], ["Level", 110.0], ["Availability", 150.0]]
## The most lines of MUME's reply to `info` the panel keeps.
const INFO_LINES: int = 40
## MUME's race columns, as its list prints them (the spec's values seen), in words; `bn` read as Black
## Númenórean and `zau` as Zaugurz (data/races.json), neither checked against a current list. Others stay
## as MUME prints them.
const RACES: Dictionary = {"orc": "Orc", "dwa": "Dwarf", "elf": "Elf", "bn": "Black Númenórean", "man": "Man",
	"zau": "Zaugurz", "tro": "Troll", "hob": "Hobbit", "h-e": "Half-elf"}
## The Sub column's abbreviations in words, as far as they are known (the user's list of 2026-10-02 against
## data/races.json's subraces); another stays as MUME prints it.
const SUBRACES: Dictionary = {"dún": "Dúnadan", "roh": "Rohir", "eri": "Eriadoran", "fir": "Firebeard",
	"nol": "Noldo", "sil": "Sinda", "tar": "Tarkhnarb", "cav": "Cave"}
## How many rows the window shows before its list scrolls, and a row's height.
const ROWS_SHOWN: int = 14
const ROW_HEIGHT: float = 30.0
## The class letters of the Lvl column.
const CLASSES: Dictionary = {"W": "Warrior", "M": "Mage", "C": "Cleric", "T": "Thief", "R": "Ranger"}
## The character in the game: the palette's `good` (FIX.453).
const PLAYING: StringName = &"good"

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
## The column titles.
var header := HBoxContainer.new()
var refresh_account := Button.new()
## While playing (FEAT.436): which character is in the game and why the list only shows (viewing_words()).
var viewing_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## The selection panel under the rows (FEAT.436): the selected character's other columns, a rent wait MUME gave for it,
## and Info.
var details_panel := VBoxContainer.new()
var details_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var restriction_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
## The rent waits MUME gave, by character: when each ends, on clock_ms (FIX.776 A2: it was the words MUME said, which
## never counted down or went). The availability and the selection show the time left; a wait that has passed goes.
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
var account_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var close_button := Button.new()
var sort_row := HBoxContainer.new()
var rows := VBoxContainer.new()
## The rows' window: as tall as they are up to ROWS_SHOWN, scrolling beyond.
var rows_scroll := ScrollContainer.new()
## MUME's pager waits: what it says, and the two answers.
var more_row := HBoxContainer.new()
var more_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var more_button := Button.new()
var stop_button := Button.new()
var empty_label := HudStyle.text("Asking MUME for the account's characters…", HudStyle.SMALL_SIZE, &"text_dim")
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var create_button := Button.new()
var create_row := HBoxContainer.new()
var create_field := LineEdit.new()
var create_go := Button.new()
var create_cancel := Button.new()
var create_problem := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The rows, by character name, and the one a click selected ("" none): Play under the rows plays it.
var row_panels: Dictionary[String, PanelContainer] = {}
var selected: String = ""
## The character played last, () -> String ("" for none): preselected when the list comes (FIX.772 A1).
var last_played: Callable = Callable()
var play_selected := Button.new()
## Info beside Play (FIX.61), and the panel MUME's reply fills; the character asked about ("" none).
var info_selected := Button.new()
var info_panel := PanelContainer.new()
var info_title := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var info_lines := HudStyle.text("", HudStyle.TINY_SIZE, &"text")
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

## FEAT.220: stands MapGate.CHARACTER_LIFT above the middle of the region Hud.add_popup() places it in.
func _ready() -> void:
	WindowPlace.lift(self, MapGate.CHARACTER_LIFT)

func _init() -> void:
	name = "AccountScreen"
	visible = false
	custom_minimum_size.x = WIDTH
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	close_button.name = "Close"
	column.add_child(HudStyle.window_head(title, dismiss, [], close_button))
	column.add_child(account_label)
	sort_row.add_theme_constant_override("separation", 4)
	column.add_child(sort_row)
	viewing_line.name = "ViewingLine"
	viewing_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	viewing_line.visible = false
	column.add_child(viewing_line)
	column.add_child(HSeparator.new())
	header.add_theme_constant_override("separation", 6)
	for entry: Array in COLUMNS:
		var cell := HudStyle.text(str(entry[0]), HudStyle.TINY_SIZE, &"text_dim")
		cell.custom_minimum_size.x = float(entry[1])
		header.add_child(cell)
	# Indented as the rows' text is, inside their grounds.
	var header_margin := MarginContainer.new()
	header_margin.add_theme_constant_override("margin_left", 6)
	header_margin.add_theme_constant_override("margin_right", 6)
	header_margin.add_child(header)
	column.add_child(header_margin)
	rows.add_theme_constant_override("separation", 2)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows_scroll.add_child(rows)
	column.add_child(rows_scroll)
	column.add_child(empty_label)
	# The selection panel: the selected character's other columns, a rent wait, Info (FEAT.436).
	details_panel.name = "Selection"
	details_panel.add_theme_constant_override("separation", 2)
	var details_row := HBoxContainer.new()
	details_row.add_theme_constant_override("separation", 8)
	details_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_row.add_child(details_line)
	info_selected.name = "InfoSelected"
	HudStyle.window_button(info_selected, "Info", &"", info_selection)
	info_selected.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details_row.add_child(info_selected)
	details_panel.add_child(details_row)
	restriction_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	restriction_line.visible = false
	details_panel.add_child(restriction_line)
	column.add_child(details_panel)
	more_row.name = "More"
	more_row.visible = false
	more_row.add_theme_constant_override("separation", 6)
	more_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	more_row.add_child(more_label)
	# The Return MUME's pager waits for, and its `q`: sent on the press, never by themselves.
	HudStyle.window_button(more_button, "More", &"", func() -> void: answer_pager(""))
	more_row.add_child(more_button)
	HudStyle.window_button(stop_button, "Stop", &"", func() -> void: answer_pager("q"))
	more_row.add_child(stop_button)
	column.add_child(more_row)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.visible = false
	column.add_child(notice)
	info_panel.name = "InfoPanel"
	info_panel.visible = false
	info_panel.add_theme_stylebox_override("panel", HudStyle.soft_panel(Color(0.2, 0.22, 0.24, 0.3), 6, 8.0, 4.0))
	info_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	info_panel.gui_input.connect(on_info_input)
	var info_column := VBoxContainer.new()
	info_column.add_theme_constant_override("separation", 2)
	info_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_column.add_child(info_title)
	info_scroll.custom_minimum_size.y = 150.0
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_scroll.add_child(info_lines)
	info_column.add_child(info_scroll)
	info_panel.add_child(info_column)
	column.add_child(info_panel)
	column.add_child(HSeparator.new())
	# Create character's own step (FEAT.436): its title, then [field] [Cancel] [Create], the list's parts hidden.
	create_title.visible = false
	column.add_child(create_title)
	create_row.visible = false
	create_row.add_theme_constant_override("separation", 8)
	create_row.alignment = BoxContainer.ALIGNMENT_END
	create_field.placeholder_text = "The new character's name"
	create_field.custom_minimum_size.x = 200.0
	create_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	create_field.text_submitted.connect(func(_text: String) -> void: create_character())
	create_field.text_changed.connect(func(_text: String) -> void: check_name())
	create_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_row.add_child(create_field)
	HudStyle.window_button(create_cancel, "Cancel", &"", hide_create)
	HudStyle.window_button(create_go, "Create character", &"primary", create_character)
	column.add_child(create_row)
	# One foot action, Play [name] (FEAT.436); Refresh in its place while playing.
	play_selected.name = "PlaySelected"
	HudStyle.window_button(play_selected, "Play", &"primary", play_selection)
	HudStyle.window_button(create_button, "Create character…", &"", show_create)
	HudStyle.window_button(refresh_account, "Refresh", &"", send_account)
	list_foot = HudStyle.window_foot([refresh_account, play_selected] as Array[Button])
	column.add_child(list_foot)
	create_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	create_problem.visible = false
	column.add_child(create_problem)
	column.move_child(create_problem, create_row.get_index() + 1)
	create_foot = HudStyle.window_foot([create_cancel, create_go] as Array[Button])
	create_foot.name = "CreateFoot"
	create_foot.visible = false
	column.add_child(create_foot)
	# The list's page: every part between the head and the Create title, moved into one box shown or hidden whole.
	list_page.name = "ListPage"
	list_page.add_theme_constant_override("separation", column.get_theme_constant("separation"))
	var parts: Array[Node] = []
	for at: int in range(1, create_title.get_index()):
		# MUME's notice stays on both pages: a name MUME refuses is said there while Create shows.
		if column.get_child(at) != notice:
			parts.append(column.get_child(at))
	column.add_child(list_page)
	column.move_child(list_page, 1)
	for part: Node in parts:
		part.reparent(list_page, false)
	build_sorts()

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

## Fits the window to the room beside the room panel (FIX.739, WindowPlace.place()): its list width where the room
## allows it, else the room, never below a compact window's; the three columns fit either way (FEAT.436).
func fit_room(room: Vector2) -> void:
	custom_minimum_size.x = HudStyle.fitted_width(WIDTH, room.x, HudStyle.COMPACT_WIDTH.x) if room.x > 0.0 else WIDTH

## A column's width.
func column_width(index: int) -> float:
	return float((COLUMNS[index] as Array)[1])

func update_visible() -> void:
	var show: bool = (game in MENU_WORDS or viewing) and not dismissed and not held
	for part: Control in [sort_row, info_selected, play_selected, create_button]:
		part.visible = not viewing and not creating
	list_page.visible = not creating
	list_foot.visible = not creating
	create_foot.visible = creating
	refresh_account.visible = viewing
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

func build_sorts() -> void:
	for child: Node in sort_row.get_children():
		sort_row.remove_child(child)
		# Create character… is kept: it is placed again at the end.
		if child != create_button:
			child.queue_free()
	sort_row.add_child(HudStyle.text("List by", HudStyle.SMALL_SIZE, &"text_dim"))
	var refresh := Button.new()
	HudStyle.window_button(refresh, "Refresh", &"", func() -> void: send_line("list"))
	sort_row.add_child(refresh)
	for sort: Variant in menu.get("sorts", []):
		var word: String = str(sort)
		var button := Button.new()
		button.name = "Sort_" + word
		HudStyle.window_button(button, word, &"", func() -> void: send_line("list " + word))
		sort_row.add_child(button)
	# Create character… at the list's head, apart at the right (FEAT.436).
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sort_row.add_child(gap)
	sort_row.add_child(create_button)

func build_rows() -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	row_panels.clear()
	more_button.disabled = false
	stop_button.disabled = false
	viewing_line.text = viewing_words()
	var account: String = str(chars.get("account", ""))
	account_label.text = "Account %s" % account if not account.is_empty() else "MUME's account menu"
	var listed: Array = chars.get("chars", []) if chars.get("chars") is Array else []
	for entry: Variant in listed:
		if entry is Dictionary:
			rows.add_child(build_row(entry))
	# The selection outlives a new list where its character is still in it.
	# A first list preselects (FIX.772 A1); a selection whose character left the list is dropped, not replaced.
	if not row_panels.has(selected):
		selected = preselected() if selected.is_empty() else ""
	show_selection()
	empty_label.visible = listed.is_empty()
	if chars.has("chars") and listed.is_empty():
		empty_label.text = "No characters on this account yet: create one."
	else:
		empty_label.text = "Reading the account…" if viewing else "Asking MUME for the account's characters…"
	rows_scroll.custom_minimum_size.y = minf(listed.size(), ROWS_SHOWN) * (ROW_HEIGHT + 2.0)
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

## A left click on a row selects it; a double click plays it. Other buttons and the wheel pass on (the
## rows' scroll takes the wheel).
func on_row_input(character: String, row: Control, event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	select(character)
	# The character already in the game is not played again.
	if click.double_click and not bool(row.get_meta("playing", false)):
		play_character(character)
	row.accept_event()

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

## The selected row's ground lit, and Play under the rows naming it; off with nothing selected or the
## selected character already in the game.
func show_selection() -> void:
	for character: String in row_panels:
		var row: PanelContainer = row_panels[character]
		row.add_theme_stylebox_override("panel", row_ground(bool(row.get_meta("playing", false)), character == selected))
	var playing: bool = not selected.is_empty() and bool(row_panels[selected].get_meta("playing", false))
	play_selected.text = "Play %s" % selected if not selected.is_empty() else "Play"
	play_selected.disabled = selected.is_empty() or playing
	play_selected.tooltip_text = "" if not selected.is_empty() else "Click a character to choose it; a double click plays it."
	info_selected.disabled = selected.is_empty()
	show_details()

## The selection panel: the selected character's other columns in a line, and a rent wait MUME gave for it.
func show_details() -> void:
	var entry: Dictionary = row_entry(selected) if not selected.is_empty() else {}
	if entry.is_empty():
		details_line.text = "Click a character to see the rest of MUME's list; a double click plays it." if not row_panels.is_empty() else ""
		details_line.add_theme_color_override("font_color", HudStyle.DIM)
		restriction_line.visible = false
		return
	details_line.remove_theme_color_override("font_color")
	var stored: String = str(profile_of.call(selected)) if profile_of.is_valid() else ""
	var parts: PackedStringArray = [race_word(str(entry.get("race", "")), str(entry.get("sub", "")))]
	parts.append("profile %s" % stored if not stored.is_empty() else "no profile yet (made on its first play)")
	for pair: Array in [["area", "in %s"], ["logon", "last on %s ago"], ["rent", "rent %s"], ["delete", "deleted %s"]]:
		var value: String = str(entry.get(pair[0], "")).strip_edges()
		if not value.is_empty() and not (pair[0] == "delete" and value == "never"):
			parts.append(str(pair[1]) % value)
	details_line.text = "%s: %s." % [selected, ", ".join(parts)]
	restriction_line.text = ("MUME says %s must wait %s more before it can log in again (its rent)." % [selected, wait_words(wait_left(selected))]) if waits.has(selected) else ""
	restriction_line.visible = not restriction_line.text.is_empty()

## Whether `entry`'s character can be played now, in a word: in the game, waiting out its rent, or ready.
func availability(entry: Dictionary) -> String:
	var character: String = str(entry.get("name", ""))
	if bool(entry.get("playing", false)):
		return "in the game"
	if waits.has(character):
		return "wait %s" % wait_words(wait_left(character))
	return "ready"

## While playing: the character in the game, and why the list only shows.
func viewing_words() -> String:
	var listed: Array = chars.get("chars", []) if chars.get("chars") is Array else []
	for entry: Variant in listed:
		if entry is Dictionary and bool((entry as Dictionary).get("playing", false)):
			return "%s is in the game: this list only shows. Rent or quit to play another character." % str((entry as Dictionary).get("name", ""))
	return "A character is in the game: this list only shows. Rent or quit to play another character."

static func row_ground(playing: bool, chosen: bool) -> StyleBoxFlat:
	var tint := Color(0.3, 0.45, 0.25, 0.28) if playing else Color(0.2, 0.22, 0.24, 0.3)
	if chosen:
		tint = Color(0.42, 0.38, 0.22, 0.55)
	var ground := HudStyle.soft_panel(tint, 6, 6.0, 3.0)
	if chosen:
		ground.border_color = HudStyle.TITLE
		ground.set_border_width_all(1)
	return ground

## Play under the rows: the character selected.
func play_selection() -> void:
	if not selected.is_empty() and not play_selected.disabled:
		play_character(selected)

func build_row(entry: Dictionary) -> Control:
	var character: String = str(entry.get("name", ""))
	var playing: bool = bool(entry.get("playing", false))
	var row := PanelContainer.new()
	row.name = "Row_" + character
	row.custom_minimum_size.y = ROW_HEIGHT
	row.add_theme_stylebox_override("panel", row_ground(playing, character == selected))
	row.set_meta("playing", playing)
	# Clicks are the row's (select, play); the wheel passes on to the rows' scroll.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.gui_input.connect(func(event: InputEvent) -> void: on_row_input(character, row, event))
	row_panels[character] = row
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	row.add_child(line)
	var free: String = availability(entry)
	var cells: Array = [
		[character + (" ●" if playing else ""), HudStyle.BODY_SIZE, HudStyle.ink(self, PLAYING) if playing else HudStyle.TITLE],
		[class_word(entry), HudStyle.SMALL_SIZE, HudStyle.TEXT],
		[free, HudStyle.SMALL_SIZE, HudStyle.ink(self, PLAYING) if playing else (HudStyle.WARNING if free.begins_with("wait") else HudStyle.DIM)],
	]
	for index: int in range(cells.size()):
		var cell: Array = cells[index]
		var label := HudStyle.label(str(cell[0]), int(cell[1]), cell[2])
		label.custom_minimum_size.x = column_width(index)
		label.clip_text = true
		line.add_child(label)
	return row

## The race in words, with the subrace after it where the list gives one: "Man · Dúnadan", "Half-elf".
static func race_word(race: String, subrace: String = "") -> String:
	var word: String = str(RACES.get(race, race.capitalize()))
	if subrace.is_empty():
		return word
	return "%s · %s" % [word, SUBRACES.get(subrace, subrace)]

## The class and level from the Lvl column: "Warrior 40", "100", or MUME's own letters where they
## are not a class and a level (a Maia's "Mc").
static func class_word(entry: Dictionary) -> String:
	var letter: String = str(entry.get("class", ""))
	var level: Variant = entry.get("level")
	var numbered: bool = level is float or level is int
	if not letter.is_empty() and numbered:
		return "%s %d" % [CLASSES.get(letter, letter), int(level)]
	if numbered:
		return str(int(level))
	return str(entry.get("lvl", ""))

# -- Acting --------------------------------------------------------------------------------

## A line of the menu's: `list`, `play`, `create`. While MUME's pager waits, which would read it as its own
## answer, the pager is left with `q` first and the menu reads the line after it (FIX.25). While the Return
## that continues is on its way the line waits for the next page (send_waiting()): a `q` sent then could
## reach the menu after the list's end, where it is `quit`. Whether the line went or waits.
func send_line(text: String) -> bool:
	if not send.is_valid():
		return false
	if paging():
		if more_button.disabled:
			_waiting_line = text
			return true
		if not answer_pager("q", true):
			return false
	return bool(send.call(text))

## The line that waited for MUME's next page, once it has come (Chars): the pager left first if it still
## waits.
func send_waiting() -> void:
	if _waiting_line.is_empty():
		return
	var line: String = _waiting_line
	_waiting_line = ""
	if paging() and not answer_pager("q", true):
		return
	send.call(line)

## Play, a double click, a row's Play: `before_play` is asked first (TODO 11.10), and may hold the play until the
## character's profile is made (play_now() then sends it).
func play_character(character: String) -> void:
	notice.visible = false
	_played = character
	hide_info()
	if before_play.is_valid() and not bool(before_play.call(character, row_entry(character))):
		return
	play_now(character)

## `play <name>` to MUME's menu, now.
func play_now(character: String) -> void:
	if send_line("play " + character):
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

## Info beside Play: MUME's `info <name>` for the selected character; its reply, up to MUME's next prompt, fills
## the panel under the rows.
func info_selection() -> void:
	if selected.is_empty() or info_selected.disabled:
		return
	var character: String = selected
	if not send_line("info " + character):
		return
	info_asked = character
	info_title.text = "Info: %s" % character
	info_lines.text = "Asking MUME…"
	info_lines.add_theme_color_override("font_color", HudStyle.DIM)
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
	info_lines.add_theme_color_override("font_color", HudStyle.TEXT if not kept.is_empty() else HudStyle.DIM)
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
		show_notice("MUME asks about the new character in the terminal: answer on the command line.", HudStyle.DIM)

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
				show_notice("You must wait %s before that character can log in again (its rent)." % wait_words(seconds), HudStyle.WARNING)
		"unknown":
			var command: String = str(fields.get("command", ""))
			show_notice("MUME's account menu does not know '%s'." % command if not command.is_empty()
				else str(fields.get("text", "MUME did not know that command.")), HudStyle.WARNING)
		_:
			var text: String = str(fields.get("text", ""))
			if not text.is_empty():
				show_notice(text, HudStyle.DIM)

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

func _process(_delta: float) -> void:
	if visible:
		tick_waits()

static func wait_words(seconds: int) -> String:
	if seconds <= 0:
		return "a little"
	if seconds < 60:
		return "%d sec" % seconds
	var minutes: int = ceili(seconds / 60.0)
	return "%d min" % minutes

func show_notice(text: String, colour: Color) -> void:
	notice.text = text
	notice.add_theme_color_override("font_color", colour)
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
