# tier: fast
extends "res://tests/test_support.gd"

# The character select (TODO 11.9), synthetic: the world scene with no map and a link that says it is
# attached and driving and records what would have been sent, fed MMapper.Session.State and the
# MMapper.Account packages by hand (docs/specs/mmapper_frontend_protocol_spec.md, section 35). That the
# client subscribes to MMapper.Account; that nothing shows while MUME is not at its menu; that at the
# menu the window appears and sends `list` once, echoed once, and not again when the state repeats;
# that Chars makes a row per character (name, race, class and level, where, logon, rent, delete; the
# playing one marked and its Play button off) and the menu's sorts make buttons that send `list
# <sort>`; that Play sends `play <name>` and plays the profile of that character; that a Reply `wait`
# and `unknown` show a notice; that "Create character" sends `create <name>` and refuses a name with
# digits; that Escape closes it and a letter pressed outside it is not taken; that it hides when
# `game` becomes "playing"; and that a new MUME connection forgets the account, so `list` goes once
# more; that Play waits, off and saying how far, while the world is being prepared (ADR 0209 item 3). It
# also pins FIX.145: that MMapper's `game` staying "rented" or "quit" after a rent or a quit -- MUME is at
# its account menu then, as session_controller.gd knows -- still brings the window up,
# that Escape still puts it away, and that a rent after a dismissal brings it back.
#
#   ./run.sh --headless --script tests/account_screen_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const AccountScreenScript = preload("res://src/runtime/hud/account_screen.gd")

const CHARS: Dictionary = {"account": "dmitry", "chars": [
	{"name": "Porien", "lvl": "Mc", "logon": "8 days", "playing": false, "area": "Valinor", "rent": "free", "delete": "never"},
	{"name": "Azazello", "race": "orc", "lvl": "100", "level": 100, "logon": "7 mths", "playing": false, "area": "DolGldr",
		"rent": "free", "delete": "retired"},
	{"name": "Gjurza", "race": "orc", "lvl": "W40", "class": "W", "level": 40, "playing": true, "rent": "9 mths",
		"delete": "never"},
]}
const MENU: Dictionary = {"commands": [{"name": "play", "usage": "Play <name>", "help": "Log the character <name> into MUME"},
	{"name": "list", "usage": "List [<sort>]", "help": "Lists all your characters"}],
	"sorts": ["side", "race", "level", "alphabetic", "custom"]}

## The user's list of 2026-10-02 as MMapper gives it: `count` rows, with the subrace where the list has one.
func long_list(count: int, more: bool) -> Dictionary:
	var listed: Array = [
		{"name": "Porien", "lvl": "Mc", "logon": "11 days", "playing": false, "area": "Valinor", "rent": "free", "delete": "never"},
		{"name": "Agronom", "race": "man", "sub": "dún", "lvl": "29", "level": 29, "logon": "2 yrs", "playing": false,
			"area": "Valinor", "rent": "free", "delete": "retired"},
		{"name": "Lator", "race": "h-e", "lvl": "43", "level": 43, "logon": "2 yrs", "playing": false, "area": "Valinor",
			"rent": "free", "delete": "retired"},
		{"name": "Kolbasjenish", "race": "bn", "lvl": "57", "level": 57, "logon": "1 yrs", "playing": false, "area": "DolGldr",
			"rent": "free", "delete": "retired"},
		{"name": "Burunduk", "race": "tro", "sub": "cav", "lvl": "W34", "class": "W", "level": 34, "logon": "3 yrs",
			"playing": false, "area": "DolGldr", "rent": "free", "delete": "retired"},
	]
	for index: int in range(listed.size(), count):
		listed.append({"name": "Orc%s" % char(97 + index), "race": "orc", "sub": "tar", "lvl": "50", "level": 50, "logon": "3 yrs",
			"playing": false, "area": "DolGldr", "rent": "free", "delete": "retired"})
	var payload: Dictionary = {"account": "dmitry", "chars": listed}
	if more:
		payload["more"] = true
		payload["percent"] = 84
	return payload

## A list MUME's pager interrupts: the rows so far and a line that says so; the window answers the page by
## itself, once (FIX.25, which tests/account_pager_smoke.gd checks in full); the whole list after it. A page shown
## again is left to More and Stop.
func pager(screen: Control, rows: VBoxContainer) -> void:
	var before: int = link.sent.size()
	link.feed([["MMapper.Account.Chars", long_list(20, true)]])
	await settle(6)
	var more_row: Control = screen.get("more_row")
	var more_button: Button = screen.get("more_button")
	check(rows.get_child_count() == 20 and more_row.visible and str((screen.get("more_label") as Label).text).contains("Asked MUME"),
		"at MUME's pager the rows so far are shown, and a line says the rest is asked for: %s" % (screen.get("more_label") as Label).text)
	check(link.sent.slice(before) == [""], "the page is answered by itself with the Return MUME waits for, once: %s" % [link.sent.slice(before)])
	var texts: PackedStringArray = []
	for label: Node in rows.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	var all: String = " | ".join(texts)
	check(all.contains("Kolbasjenish") and all.contains("Warrior 34"), "a row gives the name and the level: %s" % all.left(400))
	# The race with its subrace is the selection's (FEAT.436).
	var races: PackedStringArray = []
	for character: String in ["Agronom", "Lator", "Burunduk", "Kolbasjenish"]:
		screen.call("select", character)
		races.append(str(screen.call("details_text")))
	var said: String = " | ".join(races)
	check(said.contains("Man · Dúnadan") and said.contains("Half-elf") and said.contains("Troll · Cave") and said.contains("Black Númenórean"),
		"the selection gives the race with its subrace, and the half-elf's race: %s" % said.left(400))
	screen.call("select", "")
	var scroll: ScrollContainer = screen.get("rows_scroll")
	check(scroll.is_in_group(HudStyle.SCROLL_BODY_GROUP) and scroll.custom_minimum_size.y <= 20 * (HudStyle.LIST_ROW + HudStyle.GAP_LIST_ROW)
		and screen.get_global_rect().end.y <= root.get_visible_rect().size.y,
		"the rows scroll in the window's body, the window on the screen: %s" % scroll.custom_minimum_size.y)
	more_button.pressed.emit()
	check(link.sent.size() == before + 1 and more_button.disabled, "More sends nothing more while the rest is on its way")
	link.feed([["MMapper.Account.Chars", long_list(24, false)]])
	await settle(6)
	screen.call("select", "Agronom")
	check(rows.get_child_count() == 24 and not more_row.visible and not (screen.get("play_selected") as Button).disabled,
		"the whole list after it: 24 rows, no pager line, Play on")
	# The same page shown twice: the second is left to the buttons. Stop: `q`, and the rows shown are all there is.
	link.feed([["MMapper.Account.Chars", long_list(20, true)]])
	await settle()
	link.feed([["MMapper.Account.Chars", long_list(20, true)]])
	await settle()
	var answered: int = link.sent.size()
	(screen.get("stop_button") as Button).pressed.emit()
	await settle()
	check(link.sent.size() == answered + 1 and link.sent.back() == "q" and not more_row.visible,
		"Stop sends the pager's `q` and the line goes: %s" % [link.sent.slice(before)])
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func state(game: String, upstream: String = "connected") -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": upstream, "game": game, "echo": true}]])

func sent_count(text: String) -> int:
	return link.sent.count(text)

func press(keycode: Key, unicode: int = 0) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.unicode = unicode
	key.pressed = true
	root.push_input(key)
	return key

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.profiles = ProfileStoreScript.new("user://account_screen_smoke_nowhere", false)
	var made: Dictionary = app.profiles.create({"name": "Azazello", "side": "shadow", "race": "orc",
		"class": "warrior"})
	check(not made.is_empty(), "a profile for Azazello is made (%s)" % app.profiles.error)
	var screen: Control = app.account_screen
	check(MumeLink.MODULES.has("MMapper.Account 1"), "the client subscribes to MMapper.Account")
	check(screen != null and not screen.visible, "no character select while MUME has said nothing")

	# -- At the menu --
	state("playing")
	await settle()
	check(not screen.visible and not link.sent.has("list"), "nothing while a character plays: %s" % [link.sent])
	screen.reopen()
	await settle()
	check(screen.visible and sent_count("account") == 1 and not link.sent.has("list"),
		"the Account button in the game sends MUME's `account`, not `list`, and opens the window: %s" % [link.sent])
	# FIX.470 (decided by Fable, 2026-11-12): in the game the window shows `account`'s list read only.
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()
	check(screen.visible and not (screen.get("row_panels") as Dictionary).is_empty()
		and not (screen.get("play_selected") as Button).visible and not (screen.get("create_button") as Button).visible
		and not (screen.get("order_menu") as Control).visible and (screen.get("refresh_account") as Button).visible
		and (screen.get("viewing_line") as Control).visible, "in the game: the rows read only, Refresh and the rent line, no Play, sorts or Create")
	check(str((screen.get("viewing_line") as Label).text).begins_with("Gjurza is in the game: this list only shows"),
		"it names the character in the game and why it only shows (FEAT.436): %s" % (screen.get("viewing_line") as Label).text)
	(screen.get("refresh_account") as Button).pressed.emit()
	await settle()
	check(sent_count("account") == 2 and not link.sent.has("list"), "Refresh sends `account` again: %s" % [link.sent])
	screen.call("dismiss")
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()
	check(not screen.visible, "an `account` typed by hand opens nothing")
	# A new MUME connection forgets the account (as MMapper does), so the menu below asks for its list itself.
	screen.call("forget")
	state("menu")
	await settle()
	check(screen.visible, "the character select shows at the account menu")
	check(sent_count("list") == 1, "`list` is sent once at the menu: %s" % [link.sent])
	var echoes: int = 0
	for line: Variant in app.console.all_lines():
		if str(line).contains("&gt; list") or str(line).contains("> list"):
			echoes += 1
	check(echoes == 1, "and echoed once in the transcript: %d" % echoes)
	state("menu")
	link.feed([["MMapper.Account.Menu", MENU]])
	await settle()
	check(sent_count("list") == 1, "and not again when the state repeats")

	# -- "retired" is MUME's own word in its Delete column, a rent state of a character that still plays (the live list
	# of 2026-12-03: every character read it); "13 days" is the time until MUME deletes an idle character. A mixed list --
	var mixed: Array[Dictionary] = [{"name": "Never", "delete": "never"}, {"name": "Gone", "delete": "retired"},
		{"name": "Idle", "delete": "13 days"}, {"name": "Months", "delete": "11 mths"}, {"name": "Blank"},
		{"name": "Playing", "delete": "retired", "playing": true}, {"name": "Upper", "delete": " Retired "}]
	var marked: Array = mixed.filter(func(entry: Dictionary) -> bool: return AccountScreenScript.retired(entry)) \
		.map(func(entry: Dictionary) -> String: return str(entry["name"]))
	check(marked == ["Gone", "Upper"], "only MUME's \"retired\" reads retired, never a time or a character in the game: %s" % [marked])
	check(AccountScreenScript.deletion(mixed[2]) == "13 days" and AccountScreenScript.deletion(mixed[0]).is_empty()
		and AccountScreenScript.deletion(mixed[1]).is_empty(), "a time in the Delete column is when MUME deletes the idle character")
	check(AccountScreenScript.delete_words(mixed[2]) == "in 13 days" and AccountScreenScript.delete_words(mixed[1]) == "retired"
		and AccountScreenScript.delete_words(mixed[4]) == "—", "the pane says MUME's Delete column as MUME does")

	# -- The rows --
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()
	var rows: VBoxContainer = screen.get("rows")
	check(rows.get_child_count() == 3, "a row per character: %d" % rows.get_child_count())
	var texts: PackedStringArray = []
	for label: Node in rows.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	var all: String = " | ".join(texts)
	# FIX.817: name, class and level, race, last on and status in the list; where, rent and profile in the pane.
	check(all.contains("Azazello") and all.contains("100") and all.contains("7 mo") and all.contains("free") and all.contains("retired") and not all.contains("DolGldr"),
		"Azazello's row: name, level, last on, rent, retired: %s" % all)
	check(all.contains("Warrior 40") and all.contains("● in the game") and all.contains("Orc") and all.contains("9 mo"),
		"Gjurza's class and level, race and rent, marked in the game")
	var gjurza_row: ListRow = (screen.get("row_panels") as Dictionary)["Gjurza"]
	var status_col: int = AccountScreenScript.COLUMN_TITLES.size() - 1
	check((screen.get("list_head") as ListRow.Head).columns.any(func(col: Dictionary) -> bool: return str(col.get("title", "")) == "Rent")
		and (screen.get("list_head") as ListRow.Head).columns[4].get("align") == HORIZONTAL_ALIGNMENT_RIGHT
		and AccountScreenScript.rent_cell({}) == "—"
		and AccountScreenScript.rent_cell({"rent": null}) == "—"
		and (gjurza_row.cells()[4] as Label).text == "9 mo"
		and (gjurza_row.cells()[status_col] as Label).text == "● in the game"
		and (gjurza_row.cells()[status_col] as Label).get_theme_color("font_color") == HudStyle.ink(gjurza_row, AccountScreenScript.PLAYING)
		and (gjurza_row.cells()[4] as Label).get_theme_color("font_color") != HudStyle.ink(gjurza_row, AccountScreenScript.PLAYING),
		"Rent has its own right-aligned column, handles blank/null rent, and Status keeps the tint on the last column")
	var order: Array = (screen.get("row_panels") as Dictionary).keys()
	check(order == ["Porien", "Azazello", "Gjurza"] and ((screen.get("row_panels") as Dictionary)["Azazello"] as ListRow).state != &"text_dim",
		"MUME's order kept, its \"retired\" neither sorted last nor dimmed (a rent state, 2026-12-03): %s" % [order])
	for row: Node in rows.get_children():
		check(row is ListRow and (row as Control).custom_minimum_size.y == HudStyle.LIST_ROW, "every row is a ListRow at the list's height")
	check(all.contains("Porien") and all.contains("Mc"), "Porien's row keeps MUME's own Lvl letters")
	check(str((screen.get("account_label") as Label).text).contains("dmitry"), "the account's name is shown in the head")
	var play: Button = screen.get("play_selected")
	screen.call("select", "Gjurza")
	check(play.disabled and play.text == "Enter Middle-earth", "the playing character's Play is off")
	screen.call("select", "Azazello")
	var details: String = str(screen.call("details_text"))
	check(not play.disabled and play.text == "Enter Middle-earth" and play.tooltip_text == "Play Azazello" and details.contains("Orc") and details.contains("Where: DolGldr")
		and details.contains("Last on: 7 mths") and details.contains("Delete: retired"),
		"the others' on, one Play naming it, and the details pane has race, where, last on, retired: %s" % details)
	var pane: Control = screen.get("details_pane")
	var listed: Control = rows.get_parent().get_parent()
	check(pane.get_global_rect().position.x >= listed.get_global_rect().end.x,
		"the details pane stands right of the list (A1): %s, the list %s" % [pane.get_global_rect(), listed.get_global_rect()])
	var foot: Node = play.get_parent()
	check(play == foot.get_children().filter(func(child: Node) -> bool: return child is Button and (child as Button).visible).back()
		and (screen.get("create_button") as Button).get_parent() == foot, "the foot: Create character… apart, Play [name] rightmost")
	var head: ListRow.Head = screen.get("list_head")
	check(head.columns.all(func(column: Dictionary) -> bool: return column.get("sort_key", &"") == &""),
		"the column heads do not sort: the Sort choice orders the list here, MUME's own orders are in the MUME order menu")
	screen.call("sort_by", "level")
	check(link.sent.back() == "list level", "the MUME order menu sends `list level`: %s" % [link.sent])

	# -- Play waits for the world (ADR 0209 item 3): wired to MapContext.world_ready(), off while the world is prepared --
	var wired: Callable = screen.get("entry_refusal")
	check(wired.is_valid() and str(wired.call()).is_empty(), "Play is wired to the sink's entry gate, open with no start run in progress")
	check((screen.get("enter") as Callable).is_valid(), "and Play goes through the gated send (CommandSink.send_entry())")
	var ready: Array[bool] = [false]
	screen.set("entry_refusal", func() -> String: return "" if ready[0] else Contexts.MapContext.wait_words(func() -> bool: return false, func() -> float: return 0.62))
	screen.call("paint_play")
	var sent_before: int = link.sent.size()
	check(play.disabled and play.text == "Preparing the world · 62 %", "while the world is prepared Play is off and says how far: %s" % play.text)
	screen.call("play_character", "Azazello")
	check(link.sent.size() == sent_before, "and nothing plays a character meanwhile (a double click, Enter): %s" % [link.sent])
	ready[0] = true
	await process_frame
	check(link.sent.slice(sent_before) == ["play Azazello"], "the play asked for meanwhile goes once ready: %s" % [link.sent])
	check(not play.disabled and play.text == "Enter Middle-earth", "once ready, Play is on again: %s" % play.text)
	screen.set("entry_refusal", wired)

	# -- Play --
	play.pressed.emit()
	await settle()
	check(link.sent.back() == "play Azazello", "Play sends `play Azazello`: %s" % [link.sent])
	check(str(app.profile.get("name", "")) == "Azazello", "and plays Azazello's profile: %s" % app.profile.get("name", ""))

	# -- Replies --
	link.feed([["MMapper.Account.Reply", {"kind": "wait", "seconds": 360,
		"text": "You must wait  6 mins before you can log in this character!"}]])
	await settle()
	var notice: Label = screen.get("notice")
	var restriction: Label = screen.get("restriction_line")
	check(restriction.visible and restriction.text.contains("Azazello") and restriction.text.contains("6 min") and not notice.visible
		and str(screen.get("selected")) == "Azazello",
		"a wait reply stands beside the selection, for the character played: %s" % restriction.text)
	all = " | ".join(PackedStringArray(rows.find_children("*", "Label", true, false).map(func(label: Node) -> String: return (label as Label).text)))
	check(all.contains("wait 6 min"), "and its status says so: %s" % all)
	# FIX.776 A2: the wait counts down and goes when it has passed.
	var start_ms: int = int((screen.get("clock_ms") as Callable).call())
	screen.set("clock_ms", func() -> int: return start_ms + 300 * 1000)
	screen.call("tick_waits")
	check(restriction.text.contains("1 min"), "five minutes on, one is left: %s" % restriction.text)
	screen.set("clock_ms", func() -> int: return start_ms + 400 * 1000)
	screen.call("tick_waits")
	all = " | ".join(PackedStringArray(rows.find_children("*", "Label", true, false).map(func(label: Node) -> String: return (label as Label).text)))
	check(not restriction.visible and not all.contains("wait "), "and once it has passed, it is gone: %s" % all)
	link.feed([["MMapper.Account.Reply", {"kind": "unknown", "command": "look", "text": "Unknown account command 'look'"}]])
	await settle()
	check(notice.visible and notice.text.contains("look"), "an unknown reply too: %s" % notice.text)

	# -- Create --
	(screen.get("create_button") as Button).pressed.emit()
	var wizard: CharCreateWizard = screen.get("create_wizard")
	var page: Control = screen.get("list_page")
	check(not (screen.get("rows_scroll") as Control).is_visible_in_tree() and wizard.visible
		and not (screen.get("play_selected") as Button).is_visible_in_tree(), "Create character is its own step: the list goes while it shows")
	check(not page.visible and wizard.mume_pane.visible and link.sent.back() == "create",
		"the list's page goes whole, the wizard shows the MUME pane, and bare `create` is sent: %s" % [link.sent])
	press(KEY_ESCAPE)
	await settle()
	check(screen.visible and not bool(screen.get("creating")) and not wizard.visible, "Escape closes creation before MUME starts")

	# -- MUME's pager in the middle of a long list --
	await pager(screen, rows)

	# -- Keys --
	var before: int = link.sent.size()
	press(KEY_Q, 113)
	await settle()
	# The world's letter hotkeys still get it (a step goes out); the window neither takes it nor sends anything.
	var after: Array[String] = link.sent.slice(before)
	check(screen.visible and not after.any(func(text: String) -> bool:
		return text.begins_with("list") or text.begins_with("play") or text.begins_with("create")),
		"a letter outside it is left to the world's hotkeys: %s" % [after])
	press(KEY_ESCAPE)
	await settle()
	check(not screen.visible, "Escape closes it")
	screen.call("reopen")
	await settle()
	check(screen.visible, "Game > Characters… brings it back at the menu")
	app.start_controller.set_in_game(false)
	var restore: Button = app.hud.characters_button
	screen.call("select", "Azazello")
	var picked: String = str(screen.get("selected"))
	screen.call("show_create")
	press(KEY_ESCAPE)
	await settle()
	check(screen.visible and not screen.get("creating") and not restore.visible, "Escape leaves creation at character selection")
	sent_before = link.sent.size()
	for step: int in 2:
		press(KEY_ESCAPE)
		await settle()
		check(not screen.visible and restore.is_visible_in_tree() and not app.hud.menu.visible,
			"Before play, Escape %d leaves a way back to character selection" % (step + 1))
	restore.pressed.emit()
	await settle()
	check(screen.is_visible_in_tree() and not restore.visible and screen.get("selected") == picked and not picked.is_empty()
		and link.sent.size() == sent_before, "The same character is selected again without sending a command")
	app.start_controller.set_in_game(true)

	# -- Into the game --
	state("playing")
	await settle()
	check(not screen.visible, "it hides when the character is in the game")
	state("menu")
	await settle()
	var refresh_button: Button = screen.get("refresh_account")
	check(screen.visible and rows.get_child_count() == 3 and sent_count("list") == 2 and refresh_button.disabled,
		"back at the menu it keeps the rows visible, asks MUME for a fresh `list`, and keeps refresh pending: %s" % [link.sent])
	var updated: Dictionary = {"account": "dmitry", "chars": [
		{"name": "Porien", "lvl": "Mc", "logon": "8 days", "playing": false, "area": "Valinor", "rent": "free", "delete": "never"},
		{"name": "Azazello", "race": "orc", "lvl": "100", "level": 100, "logon": "1 days", "playing": false, "area": "DolGldr",
			"rent": "8 mths", "delete": "13 days"},
		{"name": "Gjurza", "race": "orc", "lvl": "W40", "class": "W", "level": 40, "playing": false, "rent": "9 mths",
			"delete": "never"},
	]}
	link.feed([["MMapper.Account.Chars", updated]])
	await settle()
	check(not refresh_button.disabled, "refresh pending clears when Account.Chars arrives")
	var az_row: ListRow = (screen.get("row_panels") as Dictionary)["Azazello"]
	screen.call("select", "Azazello")
	var az_details: String = str(screen.call("details_text"))
	check((az_row.cells()[4] as Label).text == "8 mo" and not (az_row.cells()[status_col] as Label).text.contains("retired")
		and az_details.contains("Rent: 8 mths") and az_details.contains("Delete: in 13 days"),
		"the refreshed list updates rent and clears retired: row='%s'/'%s' details='%s'" % [
			(az_row.cells()[4] as Label).text, (az_row.cells()[status_col] as Label).text, az_details])

	# -- A rent, and a quit: MUME stays at its account menu (FIX.145) --
	state("playing")
	await settle()
	check(not screen.visible, "a character playing again: the window stays away")
	state("rented")
	await settle()
	check(screen.visible, "the character select comes up after a rent (MMapper keeps saying `rented` at the menu: %s)"
		% screen.game)
	check(sent_count("list") == 3 and rows.get_child_count() == 3,
		"with the rows it has, and a fresh `list` asked for after playing: %s" % [link.sent])
	press(KEY_ESCAPE)
	await settle()
	check(not screen.visible, "Escape puts it away at the rented menu too")
	state("playing")
	await settle()
	state("rented")
	await settle()
	check(screen.visible and not bool(screen.get("dismissed")) and sent_count("list") == 4,
		"a rent after a dismissal (playing -> rented) is a menu anew, and asks for a fresh `list`: %s" % [link.sent])
	state("quit")
	await settle()
	check(screen.visible and sent_count("list") == 4,
		"and after a quit while already at the menu it stays up without sending another `list`: %s" % screen.game)
	link.feed([["Char.Name", {"name": "Azazello"}]])
	await settle()
	check(not screen.visible, "Char.Name entering play hides it")
	state("rented")
	await settle()
	check(screen.visible and sent_count("list") == 5,
		"returning to rented after Char.Name play asks for a fresh `list`: %s" % [link.sent])
	var paged: Dictionary = updated.duplicate()
	paged["more"] = true
	paged["percent"] = 50
	link.feed([["MMapper.Account.Chars", paged]])
	await settle()
	check(bool(screen.call("paging")), "paged Account.Chars sets paging state")
	state("void")
	await settle()
	check(not screen.visible and not bool(screen.call("paging")) and not refresh_button.disabled,
		"void state hides the screen, clears paging, and clears pending refresh")
	state("rented")
	await settle()
	check(screen.visible and sent_count("list") == 6 and not (screen.get("more_row") as Control).visible and refresh_button.disabled,
		"returning to rented after void asks for a fresh `list`, keeps more_row hidden, and marks refresh pending: %s" % [link.sent])
	state("playing")
	await settle()
	check(not screen.visible, "a character playing again hides it: %s" % screen.game)

	# -- A new MUME connection --
	state("", "disconnected")
	await settle()
	check(not screen.visible and rows.get_child_count() == 0, "MUME gone: the account is forgotten")
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()
	state("menu")
	await settle()
	check(sent_count("list") == 7,
		"replayed Account.Chars before the menu does not block asking MUME for a fresh `list`: %s" % [link.sent])

	screen.call("forget")
	var orig_may_send: Callable = screen.get("may_send")
	screen.set("may_send", func() -> bool: return false)
	screen.call("set_held", true)
	state("menu")
	await settle()
	check(not screen.visible and sent_count("list") == 7,
		"held menu with may_send false stays hidden and does not send `list`: %s" % [link.sent])
	screen.set("may_send", orig_may_send)
	screen.call("set_held", false)
	await settle()
	check(screen.visible and sent_count("list") == 8 and refresh_button.disabled,
		"releasing hold sends `list` once and marks refresh pending: %s" % [link.sent])
	end_test(0)
