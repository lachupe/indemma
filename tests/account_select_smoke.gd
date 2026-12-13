# tier: fast
extends "res://tests/test_support.gd"

# Choosing a character in the account's list (FIX.24, the user's live test of 2026-10-03), synthetic: the world
# scene with no map and a link that says it is attached and driving and records what would have been sent. A
# left click on a row selects it (its ground lit) and sends nothing; the Play button under the rows then plays the
# character selected; a double click on a row plays it at once; the character already in the game can be selected
# but not played; a new list keeps the selection where its character is still listed; the rows let the wheel pass
# on to their scroll.
#
#   ./run.sh --headless --script tests/account_select_smoke.gd

const CHARS: Dictionary = {"account": "dmitry", "chars": [
	{"name": "Porien", "lvl": "Mc", "logon": "12 days", "playing": false, "area": "Valinor", "rent": "free", "delete": "never"},
	{"name": "Idwar", "race": "man", "sub": "eri", "lvl": "02", "level": 2, "logon": "1 days", "playing": false,
		"area": "Fornost", "rent": "7 mths", "delete": "15 days"},
	{"name": "Woland", "race": "bn", "lvl": "100", "level": 100, "playing": true, "rent": "free", "delete": "retired"},
]}

var failed: bool = false
var app: Node3D
var link: OfflineLink
var screen: Control

func _initialize() -> void:
	call_deferred("run")

## A left press on a row, as the engine hands it to the row (gui_input), a double click when `twice`.
func click_row(character: String, twice: bool = false) -> void:
	var row: Control = (screen.get("row_panels") as Dictionary)[character]
	(row as ListRow).click(twice)
	await settle()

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
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()
	check(screen.visible, "the character select shows at the menu")
	var play: Button = screen.get("play_selected")
	check(play.disabled and play.text == "Enter Middle-earth", "with nothing selected the Play under the rows is off: '%s'" % play.text)

	# -- A click selects --
	var before: int = link.sent.size()
	await click_row("Idwar")
	check(str(screen.get("selected")) == "Idwar", "a click on Idwar's row selects it: '%s'" % screen.get("selected"))
	check(link.sent.size() == before, "and sends nothing: %s" % [link.sent.slice(before)])
	check(not play.disabled and play.text == "Enter Middle-earth" and play.tooltip_text == "Play Idwar", "Play under the rows names it: '%s'" % play.text)
	var lit: StyleBoxFlat = ((screen.get("row_panels") as Dictionary)["Idwar"] as Control).get_theme_stylebox("panel") as StyleBoxFlat
	var plain: StyleBoxFlat = ((screen.get("row_panels") as Dictionary)["Porien"] as Control).get_theme_stylebox("panel") as StyleBoxFlat
	check(lit != null and plain != null and lit.bg_color != plain.bg_color and lit.border_width_left > 0 and plain.border_width_left == 0,
		"the selected row is picked (ground and the bronze bar), the others not")
	play.pressed.emit()
	await settle()
	check(link.sent.slice(before) == ["play Idwar"], "Play under the rows plays the selected character: %s" % [link.sent.slice(before)])

	# -- The one in the game --
	await click_row("Woland")
	check(str(screen.get("selected")) == "Woland" and play.disabled, "the character in the game can be selected, not played")
	before = link.sent.size()
	await click_row("Woland", true)
	check(link.sent.size() == before, "a double click on it sends nothing: %s" % [link.sent.slice(before)])

	# -- A double click plays --
	before = link.sent.size()
	await click_row("Porien")
	await click_row("Porien", true)
	check(link.sent.slice(before) == ["play Porien"], "a double click on Porien's row plays him, once: %s" % [link.sent.slice(before)])

	# -- A new list keeps the selection --
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()
	check(str(screen.get("selected")) == "Porien" and (screen.get("play_selected") as Button).tooltip_text == "Play Porien",
		"a new list keeps the selection while its character is listed")
	var shorter: Dictionary = CHARS.duplicate(true)
	(shorter["chars"] as Array).remove_at(0)
	link.feed([["MMapper.Account.Chars", shorter]])
	await settle()
	check(str(screen.get("selected")).is_empty() and (screen.get("play_selected") as Button).disabled,
		"and drops it when the character is no longer listed")
	# FIX.772 A1: Up and Down choose a row, Enter plays it.
	screen.call("select_step", 1)
	var chosen: String = str(screen.get("selected"))
	check(not chosen.is_empty(), "Down chooses a row: %s" % chosen)

	# -- The wheel is not the row's --
	var row: Control = (screen.get("row_panels") as Dictionary)["Idwar"]
	check(row.mouse_filter == Control.MOUSE_FILTER_PASS, "a row lets what it does not take (the wheel) pass on to the scroll")

	# -- FIX.817: the loading line never covers the window (its rows, the details or Play), at the user's size and the least --
	# Before a character is in (MapGate holds the action bar back), as at MUME's account menu live.
	app.hud.gate.set_in_game(false)
	for size: Vector2i in [Vector2i(1280, 1040), Vector2i(1280, 800)]:
		root.size = size
		await settle(3)
		var line: LoadingPanel = app.loading_panel
		line.visible = true
		line.place()
		app.hud.windows.place(screen)
		await settle()
		var band_top: float = line.get_global_rect().position.y
		check(WindowPlace.bottom_band() > 0.0 and screen.get_global_rect().end.y <= band_top
			and (screen.get("play_selected") as Control).get_global_rect().end.y <= band_top,
			"%s: the window and its Play stand above the loading line: %s, the line at %s" % [size, screen.get_global_rect(), band_top])
		line.visible = false
		line.place()
	end_test(0)
