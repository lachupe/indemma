# tier: fast
extends "res://tests/test_support.gd"

# The account menu and MUME's pager (11.9's live test and FIX.25, 2026-10-03), synthetic: the world scene with no
# map and a link that says it is attached and driving and records what would have been sent, fed what MMapper sent
# in the user's session (archive: tasks/live-test-2026-10-03/all-2026-10-03-110500.log (git tag docs-archive-2026-10-21):25-155) by hand.
#
# - After the login the character select waits for MUME's account menu (MMapper.Account.Menu, which MMapper reads
#   off "Available commands:" since that day) and then asks for `list` by itself, once.
# - A list MUME's pager cuts (Chars `more`) is answered by itself with the Return that continues, once a page: the
#   same page shown again is not answered twice, and a page that comes after the whole list is answered again.
# - Play while the pager waits leaves it with `q` first, then sends `play <name>`; Play while the Return is on its
#   way waits for the next page, where it is sent after a `q` (still paged) or alone (the list ended).
# - The window goes when the game starts, on MUME's first Room.Info even before MMapper's `game` says "playing".
#
#   ./run.sh --headless --script tests/account_pager_smoke.gd

## The menu as MMapper reads it off today's "Available commands:" (MMapper's TestAccountLines::menu2026Test).
const MENU: Dictionary = {"commands": [{"name": "create", "usage": "create", "help": "Create a new character"},
	{"name": "play", "usage": "play <name>", "help": "Play the character <name>"},
	{"name": "list", "usage": "list [<sort>] [-- <format>]", "help": "List all your characters"}],
	"sorts": ["side", "race", "level", "alphabetic", "custom"]}

var failed: bool = false
var app: Node3D
var link: OfflineLink
var screen: Control

func _initialize() -> void:
	call_deferred("run")

func state(fields: Dictionary) -> void:
	link.feed([ProtocolFrames.session_state({"role": "driving", "upstream": "connected", "echo": true}.merged(fields, true))])

## The account's characters as `list` gives them: the first `count` of the user's, paged at `percent` (none: whole).
func chars(count: int, percent: int = -1) -> Dictionary:
	var names: Array = ["Porien", "Agronom", "Broga", "Druin", "Duj", "Ennor", "Finadriel", "Idwar", "Lator", "Rumata",
		"Tauriel", "Vasilisa", "Azazello", "Baba", "Bimba", "Burunduk", "Gjurza", "Kochurma", "Kolbasjenish", "Sardar",
		"Shaihulut", "Vsevolod", "Woland", "Abramovich"]
	var listed: Array = []
	for index: int in range(count):
		listed.append({"name": names[index], "race": "man", "lvl": "29", "level": 29, "logon": "2 yrs", "playing": false,
			"area": "Valinor", "rent": "free", "delete": "retired"})
	var payload: Dictionary = {"account": "dmitry", "chars": listed}
	if percent >= 0:
		payload["more"] = true
		payload["percent"] = percent
	return payload

func since(before: int) -> Array[String]:
	return link.sent.slice(before)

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
	screen = app.account_screen
	# Since TODO 11.10 a play first loads the character's profile, or has one made (tests/account_profiles_smoke.gd);
	# this test is about the menu's lines, and plays characters that have none, so the play goes at once.
	screen.set("before_play", Callable())

	# -- The login, then the menu (the capture's lines 25-84) --
	state({"game": "menu", "echo": true, "login": {"kind": "name", "serial": 1.0, "text": "By what name do you wish to be known?"}})
	await settle()
	state({"game": "menu", "echo": false, "login": {"kind": "password", "serial": 2.0, "text": "Account password:"}})
	await settle()
	state({"game": "menu", "echo": true, "login": {"kind": "password", "serial": 2.0, "text": "Account password:"}})
	state({"game": "menu", "echo": true})
	await settle()
	check(not link.sent.has("list"), "between the pass phrase and the menu nothing is asked: %s" % [link.sent])
	link.feed([["MMapper.Account.Menu", MENU]])
	await settle()
	check(link.sent.count("list") == 1, "MUME's menu come, `list` goes by itself, once: %s" % [link.sent])
	check(screen.visible, "and the character select shows")

	# -- The list cut by the pager (lines 112-124) --
	var before: int = link.sent.size()
	link.feed([["MMapper.Account.Chars", chars(20, 84)]])
	await settle()
	check(since(before) == [""], "the page is answered by itself with the Return MUME waits for: %s" % [since(before)])
	link.feed([["MMapper.Account.Chars", chars(20, 84)]])
	await settle()
	check(since(before) == [""], "the same page shown again is not answered twice: %s" % [since(before)])
	link.feed([["MMapper.Account.Chars", chars(24)]])
	await settle()
	var rows: VBoxContainer = screen.get("rows")
	check(rows.get_child_count() == 24 and since(before) == [""] and not (screen.get("more_row") as Control).visible,
		"the whole list after it, with no pager line and nothing more sent: %d rows, %s" % [rows.get_child_count(), since(before)])

	# -- Play while the Return is on its way: it waits for the next page --
	before = link.sent.size()
	link.feed([["MMapper.Account.Chars", chars(20, 84)]])
	await settle()
	check(since(before) == [""], "a new listing's page is answered again: %s" % [since(before)])
	screen.call("select", "Idwar")
	(screen.get("play_selected") as Button).pressed.emit()
	await settle()
	check(since(before) == [""], "Play pressed while the rest is on its way waits for it (a `q` then could be `quit`): %s" % [since(before)])
	link.feed([["MMapper.Account.Chars", chars(22, 95)]])
	await settle()
	check(since(before) == ["", "q", "play Idwar"], "the next page come and still paged: `q`, then the play: %s" % [since(before)])

	# -- The same with the list ending under it: the play alone --
	link.feed([["MMapper.Account.Chars", chars(20, 84)]])
	await settle()
	before = link.sent.size()
	link.feed([["MMapper.Account.Chars", chars(20, 50)]])
	await settle()
	screen.call("select", "Duj")
	(screen.get("play_selected") as Button).pressed.emit()
	link.feed([["MMapper.Account.Chars", chars(24)]])
	await settle()
	check(since(before) == ["", "play Duj"], "the list ended meanwhile: the play goes alone, no `q`: %s" % [since(before)])

	# -- Play while the pager waits unanswered: `q` first --
	link.feed([["MMapper.Account.Chars", chars(20, 84)]])
	await settle()
	link.feed([["MMapper.Account.Chars", chars(20, 84)]])
	await settle()
	before = link.sent.size()
	screen.call("select", "Agronom")
	(screen.get("play_selected") as Button).pressed.emit()
	await settle()
	check(since(before) == ["q", "play Agronom"], "Play at a waiting pager leaves it with `q`, then plays: %s" % [since(before)])
	check(not (screen.get("more_row") as Control).visible, "and the pager line goes")
	# A sort the same way.
	link.feed([["MMapper.Account.Chars", chars(20, 84)]])
	await settle()
	link.feed([["MMapper.Account.Chars", chars(20, 84)]])
	await settle()
	before = link.sent.size()
	var level_sort: Button = (screen.get("sort_row") as Control).get_node_or_null("Sort_level")
	check(level_sort != null and not level_sort.disabled, "the sorts are not greyed while the pager waits")
	if level_sort != null:
		level_sort.pressed.emit()
	check(since(before) == ["q", "list level"], "a sort at a waiting pager: `q`, then `list level`: %s" % [since(before)])

	# -- Into the game: MUME's first room closes the window (lines 152-156) --
	link.feed([["MMapper.Account.Chars", chars(24)]])
	await settle()
	check(screen.visible, "at the menu the window stands")
	link.feed([["Room.Info", {"id": 13131583.0, "name": "The Crown of Arnor Inn", "area": "Fornost"}]])
	await settle()
	check(not screen.visible, "MUME's first room closes it, before MMapper's `game` says playing")
	state({"game": "playing"})
	await settle()
	check(not screen.visible, "and it stays closed in the game")
	state({"game": "menu"})
	await settle()
	check(screen.visible, "back at the menu it shows again")
	end_test(0)
