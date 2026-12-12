# tier: fast
extends "res://tests/test_support.gd"

# Every menu entry and setting of the game in its place (docs/current/hud-and-input.md, "Menus and the menu registry"; TODO 9.12, FEAT.59): the explorer
# started with no map, and the tree its features registered. Since FEAT.59 there is no menu bar: the top-level path of
# an entry names its place -- the corner game menu (Game), the Settings window's tabs (Settings), the minimap's
# right-click menu (Minimap), the system buttons (Character), single controls (HUD) -- and this test holds the tree to
# the document's, checks that each place actually reaches its entries, and that every entry of the bar before FEAT.59
# (and of the older bar, main at 9eba0b6) is at its new place: no entry lost. The Developer submenu is in the game
# menu only while Settings › Profiles & Data › Developer menu is ticked, with the developer's keys dead until then; no
# entry shows a function key; every entry's key is the key bound exactly to its command. No map:
# nothing here needs a room.
#
#   ./run.sh --headless --script tests/menu_smoke.gd

## The player's tree, as MenuRegistry.tree() gives it.
const DISCOVERY: String = "Settings › Gameplay & Discovery › "
static var player_tree: PackedStringArray = [
	"Game › Settings…",
	"Game › Keys and mouse…",
	# FEAT.462: the collector's mode, one of three, and its switches, for every player (was Developer › Collect descriptions).
	"Game › Examine automatically › Disabled",
	"Game › Examine automatically › Developer",
	"Game › Examine automatically › Careful",
	"Game › Examine automatically › Examine exits automatically",
	"Game › Examine automatically › Examine doors automatically",
	"Game › Examine automatically › Examine mobs automatically",
	"Game › Examine automatically › Examine items and objects automatically",
	"Game › Proxy › MMapper",
	"Game › Proxy › Integrated MMapper core",
	# FEAT.281: the data collection program, in place of Settings › Profiles & Data › Share map requests.
	"Game › Data collection program…",
	# FEAT.463: the guide's page on map requests, beside the program.
	"Game › How map requests work…",
	"Game › Guide…",
	"Game › Log off…",
	"Game › Exit client",
	"Settings › Graphics & Camera",
	"Settings › Client Settings",
	"Settings › Log & Transcript",
	"Settings › Interface & HUD › Palette › Westmarch",
	"Settings › Interface & HUD › Palette › Imladris",
	"Settings › Interface & HUD › Palette › Gondor",
	"Settings › Interface & HUD › Palette › Reset palette",
	"Settings › Interface & HUD › Window ornaments › Auto (character side)",
	"Settings › Interface & HUD › Window ornaments › Free Peoples",
	"Settings › Interface & HUD › Window ornaments › Dark Side",
	"Settings › Interface & HUD › Window ornaments › Off",
	"Settings › Interface & HUD › HUD panels",
	"Settings › Interface & HUD › Quick actions",
	"Settings › Interface & HUD › Group frames",
	"Settings › Interface & HUD › Room description",
	"Settings › Interface & HUD › Large map",
	"Settings › Interface & HUD › Large transcript",
	"Settings › Interface & HUD › Transcript mode",
	"Settings › Interface & HUD › Full screen",
	"Settings › Interface & HUD › Key hints › Hold Alt for 1 s",
	"Settings › Interface & HUD › Key hints › Hold Alt for 3 s",
	"Settings › Interface & HUD › Key hints › Hold Alt for 5 s",
	"Settings › Interface & HUD › Key hints › Always shown",
	"Settings › Interface & HUD › Key hints › Never",
	"Settings › Interface & HUD › UI scale › Auto",
	"Settings › Interface & HUD › UI scale › 85 %",
	"Settings › Interface & HUD › UI scale › 100 %",
	"Settings › Interface & HUD › UI scale › 115 %",
	"Settings › Interface & HUD › UI scale › 130 %",
	"Settings › Interface & HUD › UI scale › 150 %",
	"Settings › Interface & HUD › See-through walls",
	"Settings › Interface & HUD › Exit lines",
	"Settings › Interface & HUD › Room grid",
	"Settings › Interface & HUD › Room grid mode › Off",
	"Settings › Interface & HUD › Room grid mode › Full",
	"Settings › Interface & HUD › Room grid mode › Soft",
	"Settings › Interface & HUD › Frame times",
	"Settings › Interface & HUD › High view",
	"Settings › Interface & HUD › Third person",
	"Settings › Interface & HUD › First person",
	"Settings › Interface & HUD › Letters follow the camera",
	"Settings › Interface & HUD › Mouse turns the camera in third person",
	"Settings › Interface & HUD › Orthographic view",
	"Settings › Interface & HUD › New characters start in › High view",
	"Settings › Interface & HUD › New characters start in › Third person",
	"Settings › Interface & HUD › New characters start in › First person",
	"Settings › Interface & HUD › Walking camera in third person › Off",
	"Settings › Interface & HUD › Walking camera in third person › Gentle",
	"Settings › Interface & HUD › Walking camera in third person › Normal",
	"Settings › Interface & HUD › Labels in third person: Place names › Show",
	"Settings › Interface & HUD › Labels in third person: Place names › Small",
	"Settings › Interface & HUD › Labels in third person: Place names › Normal",
	"Settings › Interface & HUD › Labels in third person: Place names › Large",
	"Settings › Interface & HUD › Labels in third person: Names of mobs, people and corpses › Show",
	"Settings › Interface & HUD › Labels in third person: Names of mobs, people and corpses › Small",
	"Settings › Interface & HUD › Labels in third person: Names of mobs, people and corpses › Normal",
	"Settings › Interface & HUD › Labels in third person: Names of mobs, people and corpses › Large",
	"Settings › Interface & HUD › Labels in third person: Names of things on the ground › Show",
	"Settings › Interface & HUD › Labels in third person: Names of things on the ground › Small",
	"Settings › Interface & HUD › Labels in third person: Names of things on the ground › Normal",
	"Settings › Interface & HUD › Labels in third person: Names of things on the ground › Large",
	"Settings › Interface & HUD › Labels in third person: Words at exits, doors and ways › Show",
	"Settings › Interface & HUD › Labels in third person: Words at exits, doors and ways › Small",
	"Settings › Interface & HUD › Labels in third person: Words at exits, doors and ways › Normal",
	"Settings › Interface & HUD › Labels in third person: Words at exits, doors and ways › Large",
	"Settings › Interface & HUD › Labels in third person: Walking letters at the exits › Show",
	"Settings › Interface & HUD › Labels in third person: Walking letters at the exits › Small",
	"Settings › Interface & HUD › Labels in third person: Walking letters at the exits › Normal",
	"Settings › Interface & HUD › Labels in third person: Walking letters at the exits › Large",
	"Settings › Log & Transcript › Room descriptions in the transcript",
	"Settings › Log & Transcript › Automatic commands in the Log",
	DISCOVERY + "Discovery mode",
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.DEATHTRAPS],
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.MINIMAP] + " › " + DiscoveryOptions.MINIMAP_NAMES[0],
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.MINIMAP] + " › " + DiscoveryOptions.MINIMAP_NAMES[1],
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.MINIMAP] + " › " + DiscoveryOptions.MINIMAP_NAMES[2],
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.SECRETS_EARLY],
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.DOOR_NAMES] + " › " + DiscoveryOptions.DOOR_NAMES_NAMES[0],
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.DOOR_NAMES] + " › " + DiscoveryOptions.DOOR_NAMES_NAMES[1],
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.SIGNS_EARLY],
	DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.PORTAL_SIGNS],
	"Settings › Gameplay & Discovery › Lightning flashes › Flashes",
	"Settings › Gameplay & Discovery › Lightning flashes › Soft flashes",
	"Settings › Gameplay & Discovery › Lightning flashes › No flashes",
	"Settings › Gameplay & Discovery › Ground mist › Ground mist",
	"Settings › Gameplay & Discovery › Ground mist › Faint ground mist",
	"Settings › Gameplay & Discovery › Ground mist › No ground mist",
	"Settings › Gameplay & Discovery › Spell effects › Spell effects",
	"Settings › Gameplay & Discovery › Spell effects › Reduced spell effects",
	"Settings › Gameplay & Discovery › Spell effects › No spell effects",
	"Settings › Gameplay & Discovery › Spiders as ladybirds",
	"Settings › Profiles & Data › Capture everything MUME sends",
	"Settings › Profiles & Data › Open session logs",
	"Settings › Profiles & Data › Picture with map requests › Ask each time",
	"Settings › Profiles & Data › Picture with map requests › Always add a picture of the view",
	"Settings › Profiles & Data › Picture with map requests › Never add a picture",
	"Settings › Profiles & Data › Mobs where they belong",
	"Settings › Profiles & Data › Developer menu",
	"Minimap › View › High view",
	"Minimap › View › Third person",
	"Minimap › View › Nearby view",
	"Minimap › View › Whole map",
	"Minimap › View › Face north",
	"Minimap › Map › Find a room…",
	"Minimap › Map › Go through",
	"Minimap › Map › Discovery mode",
	"Minimap › Map › Exit lines inside places",
	"Character › Character sheet",
	"Character › Skills and spells",
	"Character › Inventory",
	"Character › Trophies",
	"Character › Shop",
	"Character › Guild",
	"Character › Inn",
	"HUD › Play online",
	"HUD › Characters…",
	"HUD › Profile…",
	# FEAT.463: the report flag left of the grid icon.
	"HUD › Report a map problem…",
]

## The developer's, under it.
const DEVELOPER_TREE: PackedStringArray = [
	"Developer › Edit the overlay",
	"Developer › Overlay › Load overlay…",
	"Developer › Overlay › Save overlay as…",
	"Developer › Overlay › Default overlay",
	"Developer › Overlay › Indoor / outdoor",
	"Developer › Overlay › Keep room props",
	"Developer › Overlay › Props in this room…",
	"Developer › Sky › Follow the game",
	"Developer › Sky › Time of day › Dawn",
	"Developer › Sky › Time of day › Morning",
	"Developer › Sky › Time of day › Noon",
	"Developer › Sky › Time of day › Dusk",
	"Developer › Sky › Time of day › Night",
	"Developer › Sky › Time of day › Night, full moon",
	"Developer › Sky › Time of day › A day in two minutes",
	"Developer › Sky › Moon › Full moon",
	"Developer › Sky › Moon › Half moon, waxing",
	"Developer › Sky › Moon › Crescent, evening",
	"Developer › Sky › Moon › Crescent, before dawn",
	"Developer › Sky › Moon › New moon",
	"Developer › Sky › Weather › Clear",
	"Developer › Sky › Weather › Cloudy",
	"Developer › Sky › Weather › Rain",
	"Developer › Sky › Weather › Storm",
	"Developer › Sky › Weather › Snow",
	"Developer › Sky › Weather › Blizzard",
	"Developer › Sky › Weather › No fog",
	"Developer › Sky › Weather › Light fog",
	"Developer › Sky › Weather › Dense fog",
	"Developer › Sky › Weather › The Darkness",
	"Developer › Sky › Ground › As MUME says",
	"Developer › Sky › Ground › Some snow",
	"Developer › Sky › Ground › Deep snow",
	"Developer › Sky › Ground › Frost",
	"Developer › Sky › Ground › Frozen water",
	"Developer › Sky › Ground › Wet ground",
	"Developer › Mobs",
	"Developer › Offline doors stop steps",
	"Developer › Demo studio…",
]

## The bar before FEAT.59 (main at a7293a132), every entry of it; moved() says where each is now.
const BAR_TREE: PackedStringArray = [
	"Game › Play online",
	"Game › Characters…",
	"Game › Profile…",
	# TODO P.17 (2026-10-09): the Renderer, Frame rate cap and Render scale submenus are rows of Graphics….
	"Game › Graphics…",
	# HUD v1 (docs/specs/hud-v1.md §3): the palette's presets and its reset.
	"Game › HUD palette › Claude",
	"Game › HUD palette › Classic (cool grey)",
	"Game › HUD palette › Reset palette",
	"Game › Keys and aliases…",
	"Game › Rules › Open the rules files' folder",
	"Game › Rules › Import",
	"Game › Rules › Export",
	"Game › Rules › Reload",
	"Game › Lightning flashes › Flashes",
	"Game › Lightning flashes › Soft flashes",
	"Game › Lightning flashes › No flashes",
	"Game › Ground mist › Ground mist",
	"Game › Ground mist › Faint ground mist",
	"Game › Ground mist › No ground mist",
	"Game › Key hints › Hold Alt for 1 s",
	"Game › Key hints › Hold Alt for 3 s",
	"Game › Key hints › Hold Alt for 5 s",
	"Game › Key hints › Always shown",
	"Game › Key hints › Never",
	"Game › Capture everything MUME sends",
	# Game › Mobs where they belong (RoomMobs, 2026-10-09): it was missing here.
	"Game › Mobs where they belong",
	# FEAT.39: the session logs' folder; it was missing here.
	"Game › Open session logs",
	"Game › Developer menu",
	"Game › Quit",
	"Character › Character sheet",
	"Character › Skills and spells",
	"Character › Inventory",
	"Character › Trophies",
	"Character › Shop",
	"Character › Guild",
	"Character › Inn",
	# TODO 11.10 (2026-10-04): Log off, a clickable control, last in the Character menu.
	"Character › Log off…",
	"View › Large transcript",
	"View › Large map",
	"View › First-person view",
	"View › Room view",
	"View › Nearby view",
	"View › Whole map",
	"View › Face north",
	"View › See-through walls",
	"View › Exit lines",
	"View › Orthographic view",
	"View › Room description",
	"View › Group frames",
	"View › HUD panels",
	"View › Quick actions",
	"View › Room descriptions in the transcript",
	"View › Automatic commands in the Log",
	"View › Full screen",
	"Map › Find a room…",
	"Map › Go through",
	"Map › Discovery mode",
	"Map › In Discovery mode: hidden doors only once found",
	"Map › Exit lines inside places",
	"Map › Load map XML…",
	"Help › Keys and mouse…",
]


## Where an entry of the bar before FEAT.59 is now: the first rule whose old prefix the line begins with, the rest of
## the line kept.
static var moves: Array = [
	# FEAT.436: the Game menu's Quit is Exit client.
	["Game › Quit", "Game › Exit client"],
	["Game › Play online", "HUD › Play online"],
	["Game › Characters…", "HUD › Characters…"],
	["Game › Profile…", "HUD › Profile…"],
	["Game › Graphics…", "Settings › Graphics & Camera"],
	["Game › HUD palette › Claude", "Settings › Interface & HUD › Palette › Westmarch"],
	["Game › HUD palette › Classic (cool grey)", "Settings › Interface & HUD › Palette › Westmarch"],
	["Game › HUD palette › ", "Settings › Interface & HUD › Palette › "],
	["Game › Keys and aliases…", "Settings › Client Settings"],
	# FEAT.386 (ADR 0165): the rules files are the Keys and aliases tab's footer, and these commands.
	["Game › Rules › Open the rules files' folder", "#rules"],
	["Game › Rules › Import", "#import"],
	["Game › Rules › Export", "#export"],
	["Game › Rules › Reload", "#reload"],
	["Game › Lightning flashes › ", "Settings › Gameplay & Discovery › Lightning flashes › "],
	["Game › Ground mist › ", "Settings › Gameplay & Discovery › Ground mist › "],
	["Game › Key hints › ", "Settings › Interface & HUD › Key hints › "],
	# FEAT.462: the collector's switch is its mode, in the game menu.
	["Developer › Collect descriptions", "Game › Examine automatically › Careful"],
	["Game › Capture everything MUME sends", "Settings › Profiles & Data › Capture everything MUME sends"],
	["Game › Mobs where they belong", "Settings › Profiles & Data › Mobs where they belong"],
	["Game › Open session logs", "Settings › Profiles & Data › Open session logs"],
	["Game › Developer menu", "Settings › Profiles & Data › Developer menu"],
	["Character › Log off…", "Game › Log off…"],
	# FEAT.291: Room view is the high view; the first-person view one of the three view modes.
	["View › Room view", "Minimap › View › High view"],
	["View › First-person view", "Settings › Interface & HUD › First person"],
	["View › Nearby view", "Minimap › View › Nearby view"],
	["View › Whole map", "Minimap › View › Whole map"],
	["View › Face north", "Minimap › View › Face north"],
	["View › Room descriptions in the transcript", "Settings › Log & Transcript › Room descriptions in the transcript"],
	["View › Automatic commands in the Log", "Settings › Log & Transcript › Automatic commands in the Log"],
	["View › ", "Settings › Interface & HUD › "],
	# FEAT.386 (ADR 0165): off the menu, a command (and the --map= launch argument).
	["Map › Load map XML…", "#loadmap"],
	# FEAT.9: the hidden doors' switch, inverted, is Discovery's option now.
	["Map › In Discovery mode: hidden doors only once found", DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.SECRETS_EARLY]],
	["Map › ", "Minimap › Map › "],
	["Help › Keys and mouse…", "Game › Keys and mouse…"],
]

static func moved(line: String) -> String:
	for rule: Array in moves:
		if line.begins_with(str(rule[0])):
			return str(rule[1]) + line.substr(str(rule[0]).length())
	return line

## Every entry of the older bar (main at 9eba0b6), and where it was on the bar before FEAT.59 (moved() goes on from
## there). The old Exits menu is Map › Go through, a list that
## follows the room; nothing of the old bar was removed, only keys were (docs/current/hud-and-input.md,
## "The key table").
const OLD_TO_NEW: Dictionary[String, String] = {
	"Map › Load map XML…": "Map › Load map XML…",
	"Map › Find a room…": "Map › Find a room…",
	"Map › Room view": "View › Room view",
	"Map › Nearby view": "View › Nearby view",
	"Map › Whole map": "View › Whole map",
	"Map › Face north": "View › Face north",
	"Map › Room grid": "Settings › Interface & HUD › Room grid",
	"Map › See-through walls": "View › See-through walls",
	"Map › Exit lines": "View › Exit lines",
	"Map › Orthographic view": "View › Orthographic view",
	"Map › First-person view": "View › First-person view",
	"Map › Large map": "View › Large map",
	"Map › Discovery mode": "Map › Discovery mode",
	"Exits": "Map › Go through",
	"Overlay › Edit the overlay": "Developer › Edit the overlay",
	"Overlay › Load overlay…": "Developer › Overlay › Load overlay…",
	"Overlay › Save overlay as…": "Developer › Overlay › Save overlay as…",
	"Overlay › Default overlay": "Developer › Overlay › Default overlay",
	"Overlay › Indoor / outdoor": "Developer › Overlay › Indoor / outdoor",
	"Overlay › Keep room props": "Developer › Overlay › Keep room props",
	"Overlay › Props in this room…": "Developer › Overlay › Props in this room…",
	"Game › Play online": "Game › Play online",
	"Game › Large transcript": "View › Large transcript",
	"Game › Mobs": "Developer › Mobs",
	"Game › Collect descriptions": "Developer › Collect descriptions",
	# FEAT.386 (ADR 0165): off the menu; the database saves itself, the mob panel has Save database.
	"Game › Save the mob database": "#savemobs",
	"Game › Profile…": "Game › Profile…",
	"Game › Characters…": "Game › Characters…",
	"Game › Auto": "Game › Graphics…",
	"Game › Forward+": "Game › Graphics…",
	"Game › Mobile": "Game › Graphics…",
	"Game › Compatibility": "Game › Graphics…",
	"Game › Off": "Game › Graphics…",
	"Game › 30 fps": "Game › Graphics…",
	"Game › 60 fps": "Game › Graphics…",
	"Game › 120 fps": "Game › Graphics…",
	"Game › Inventory": "Character › Inventory",
	"Game › Trophies": "Character › Trophies",
	"Game › Character sheet": "Character › Character sheet",
	"Game › Demo studio…": "Developer › Demo studio…",
	"Sky › Follow the game": "Developer › Sky › Follow the game",
	"Sky › Dawn": "Developer › Sky › Time of day › Dawn",
	"Sky › Morning": "Developer › Sky › Time of day › Morning",
	"Sky › Noon": "Developer › Sky › Time of day › Noon",
	"Sky › Dusk": "Developer › Sky › Time of day › Dusk",
	"Sky › Night": "Developer › Sky › Time of day › Night",
	"Sky › Night, full moon": "Developer › Sky › Time of day › Night, full moon",
	"Sky › A day in two minutes": "Developer › Sky › Time of day › A day in two minutes",
	"Sky › Full moon": "Developer › Sky › Moon › Full moon",
	"Sky › Half moon, waxing": "Developer › Sky › Moon › Half moon, waxing",
	"Sky › Crescent, evening": "Developer › Sky › Moon › Crescent, evening",
	"Sky › Crescent, before dawn": "Developer › Sky › Moon › Crescent, before dawn",
	"Sky › New moon": "Developer › Sky › Moon › New moon",
	"Sky › Clear": "Developer › Sky › Weather › Clear",
	"Sky › Cloudy": "Developer › Sky › Weather › Cloudy",
	"Sky › Rain": "Developer › Sky › Weather › Rain",
	"Sky › Storm": "Developer › Sky › Weather › Storm",
	"Sky › Snow": "Developer › Sky › Weather › Snow",
	"Sky › Blizzard": "Developer › Sky › Weather › Blizzard",
	"Sky › No fog": "Developer › Sky › Weather › No fog",
	"Sky › Light fog": "Developer › Sky › Weather › Light fog",
	"Sky › Dense fog": "Developer › Sky › Weather › Dense fog",
	"Sky › The Darkness": "Developer › Sky › Weather › The Darkness",
	"Sky › As MUME says": "Developer › Sky › Ground › As MUME says",
	"Sky › Some snow": "Developer › Sky › Ground › Some snow",
	"Sky › Deep snow": "Developer › Sky › Ground › Deep snow",
	"Sky › Frost": "Developer › Sky › Ground › Frost",
	"Sky › Frozen water": "Developer › Sky › Ground › Frozen water",
	"Sky › Wet ground": "Developer › Sky › Ground › Wet ground",
	"Sky › Flashes": "Game › Lightning flashes › Flashes",
	"Sky › Soft flashes": "Game › Lightning flashes › Soft flashes",
	"Sky › No flashes": "Game › Lightning flashes › No flashes",
	"Help › Keys and mouse…": "Help › Keys and mouse…",
}

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func press(code: Key, ctrl: bool = false, shift: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.ctrl_pressed = ctrl
	down.shift_pressed = shift
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle(4)
	var menu: EdgeMenu = app.hud.menu
	var registry: MenuRegistry = menu.registry
	var keys: InputBindings = app.hud.bindings
	tree_checks(registry)
	await game_menu_checks(menu, registry)
	await settings_checks(menu, registry)
	minimap_checks(menu, registry)
	await control_checks(registry)
	key_checks(menu, registry, keys)
	transcript_checks(registry)
	await developer_checks(menu, registry, keys)
	await help_checks(registry, keys)
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: no menu bar; the game menu, the Settings tabs, the minimap's menu, the system buttons and the HUD's controls hold the entries of docs/current/hud-and-input.md (Menus and the menu registry) and reach them; every entry of the old bars is at its new place; the Developer submenu and its keys only once Developer is ticked; no entry shows a function key; Keys and mouse… is the Keys and aliases tab")
	end_test(1 if failed else 0)

func tree_checks(registry: MenuRegistry) -> void:
	var player: PackedStringArray = registry.tree(false)
	check(player == player_tree, "the player's entries are what the document lists, in its order: %s" % [player])
	for line: String in player:
		check(line in player_tree, "not in the document: %s" % line)
	for line: String in player_tree:
		check(line in player, "missing: %s" % line)
	var all: PackedStringArray = registry.tree()
	var developer: PackedStringArray = all.slice(player.size())
	check(developer == DEVELOPER_TREE, "the Developer submenu holds what the document lists, in its order")
	for line: String in developer:
		check(line in DEVELOPER_TREE, "not in the document: %s" % line)
	for line: String in DEVELOPER_TREE:
		check(line in developer, "missing from the Developer submenu: %s" % line)
	check(str(registry.menus()) == str(["Game", "Settings", "Minimap", "Character", "HUD", "Developer"]), "the places: %s" % [registry.menus()])
	# Nothing of the bar before FEAT.59 is lost, nor of the older bar.
	check(BAR_TREE.size() == 60, "the bar before FEAT.59 is all accounted for: %d" % BAR_TREE.size())
	for old: String in BAR_TREE:
		check(still_there(registry, all, moved(old)), "%s is now %s" % [old, moved(old)])
	check(OLD_TO_NEW.size() == 73, "the older bar's entries are all accounted for: %d" % OLD_TO_NEW.size())
	for old: String in OLD_TO_NEW:
		check(still_there(registry, all, moved(OLD_TO_NEW[old])), "%s is now %s" % [old, moved(OLD_TO_NEW[old])])
	# Every entry does something.
	for line: String in all:
		var entry: MenuRegistry.Entry = registry.find(registry.id_at(line))
		check(entry != null and (entry.action.is_valid() or entry.provider.is_valid()), "%s does something" % line)

## Whether an old entry is still reachable at `now`: a menu line that runs something, or a Client command ("#rules")
## of the CommandRunner's registry (FEAT.386: nothing taken off the menu is lost).
func still_there(registry: MenuRegistry, all: PackedStringArray, now: String) -> bool:
	if now.begins_with("#"):
		return app.commands.engine.handlers.has(now.trim_prefix("#"))
	return now in all and registry.id_at(now) != &""

## The corner button opens the Game menu: its five entries, short, and no Developer submenu while Developer is off.
func game_menu_checks(menu: EdgeMenu, registry: MenuRegistry) -> void:
	check(not registry.developer, "Developer is off to begin with")
	menu.menu_button.pressed.emit()
	await settle(2)
	var game: PopupMenu = menu.popup_of("Game")
	check(game != null and game.visible, "the corner button opens the Game menu")
	if game == null:
		return
	var texts: PackedStringArray = []
	for index: int in game.item_count:
		if not game.is_item_separator(index):
			texts.append(game.get_item_text(index))
	var wanted: PackedStringArray = []
	for entry: MenuRegistry.Entry in registry.entries("Game"):
		if entry.kind != MenuRegistry.Kind.SEPARATOR:
			wanted.append(entry.label)
	check(texts == wanted and texts.size() == 9, ("it holds Settings…, Keys and mouse…, Examine automatically (FEAT.462), Proxy, "
		+ "Data collection program… (FEAT.281), How map requests work… (FEAT.463), Guide… (FEAT.442), Log off… and Exit client: %s") % [texts])
	check(menu.popup_of("Developer") == null and not "Developer" in texts, "and no Developer submenu while Developer is off")
	menu.menu_button.pressed.emit()
	await settle(2)
	check(not game.visible, "the button again closes it")
	# Settings… opens the window.
	check(registry.run(&"game.settings") and app.main_menu.settings.visible, "Game › Settings… opens the Settings window")
	app.main_menu.settings.close()

func settings_checks(menu: EdgeMenu, registry: MenuRegistry) -> void:
	var settings: SettingsWindow = app.main_menu.settings
	var named: Dictionary = {}
	for tab: String in SettingsWindow.TABS:
		check(not tab.strip_edges().is_empty() and not named.has(tab), "the tab %s has its own name" % tab)
		named[tab] = true
		check(settings.tabs.has_node(NodePath(tab)), "the tab %s has its page" % tab)
	for line: String in registry.tree(false):
		if not line.begins_with("Settings › "):
			continue
		var entry: MenuRegistry.Entry = registry.find(registry.id_at(line))
		var parts: PackedStringArray = line.split(" › ")
		if parts.size() == 2:
			settings.close()
			check(registry.run(entry.id) and settings.visible and settings.current() == parts[1], "%s opens its tab" % line)
			continue
		var tab: String = parts[1]
		settings.open(tab)
		await settle(1)
		check(settings.current() == tab, "the window opens on %s" % tab)
		if settings.pages.has(tab):
			continue
		var control: Control = settings.controls.get(entry.id)
		check(control != null and control.is_visible_in_tree(), "%s has its row in the %s tab" % [line, tab])
	settings.open(SettingsWindow.GRAPHICS)
	await settle(1)
	check(app.main_menu.graphics.is_visible_in_tree() and app.main_menu.graphics.pickers.has("renderer"), "the Graphics tab is the Graphics dialog")
	settings.open(SettingsWindow.CLIENT)
	await settle(1)
	check(app.commands.dialog != null and app.commands.dialog.is_visible_in_tree() and settings.pages.get(SettingsWindow.CLIENT) == app.commands.dialog,
		"the Client Settings tab is the keys editor")
	for tab: String in SettingsWindow.TABS:
		settings.open(tab)
		await settle(1)
		var page: Node = settings.tabs.get_node(NodePath(tab))
		var shown: Array[Node] = page.find_children("*", "BaseButton", true, false).filter(
			func(node: Node) -> bool: return (node as Control).is_visible_in_tree())
		var others: Array[Node] = page.find_children("*", "Range", true, false) + page.find_children("*", "LineEdit", true, false) \
			+ page.find_children("*", "ItemList", true, false)
		check(settings.pages.has(tab) or shown.size() + others.size() > 1, "the %s tab holds more than one button: %d" % [tab, shown.size()])
	settings.open(SettingsWindow.LOG)
	await settle(1)
	var log: LogSettingsDialog = app.session_controller.log_settings
	check(log.is_visible_in_tree() and log.controls.has("descriptions") and log.controls.has("auto"),
		"the Log and Transcript tab is the Log & Transcript settings, with the descriptions and the automatic commands")
	check(log.size.y > 100.0 and log.rows.size.y > 100.0, "the Log and Transcript tab's rows have room: page %s, rows %s" % [log.size, log.rows.size])
	settings.open(SettingsWindow.INTERFACE)
	await settle(1)
	var walls: CheckBox = settings.controls.get(&"view.walls") as CheckBox
	var before: bool = app.window.transparent_walls if app.window != null else false
	if walls != null and app.window != null:
		walls.toggled.emit(not before)
		await settle(1)
		check(app.window.transparent_walls != before and walls.button_pressed == app.window.transparent_walls, "the See-through walls row switches them")
		walls.toggled.emit(before)
		await settle(1)
	var hints: OptionButton = settings.controls.get(&"game.hints.never") as OptionButton
	check(hints != null and hints.get_item_text(hints.selected) == KeyHints.hold_name(app.hud.hints.hold_seconds),
		"the Key hints drop-down shows the hold in use")
	# In the window area (ADR 0235): right of the player's frame, never over its HP bars.
	var area: Rect2 = app.hud.settings_region()
	# In the free region from its top, at the Workspace width (the UX review's ST1).
	var shown: Rect2 = settings.get_rect()
	check(shown.position.is_equal_approx(area.position) and shown.size.x <= area.size.x + 0.5 and shown.size.y <= area.size.y + 0.5,
		"the window stands in the free region, from its top: %s" % shown)
	check(area.size.y >= app.hud.full_dialog_region().size.y and is_equal_approx(area.end.y, app.hud.screen.y - WindowPlace.bottom_band() - Hud.MARGIN),
		"down over the lower panels almost to the screen bottom: %s" % area)
	check(not app.hud.frame.visible or not settings.get_rect().intersects(app.hud.frame.get_rect()), "never over the player's frame (ADR 0235)")
	settings.close()
	await settle(1)

## The minimap's right-click menu: off any room, its View and Map sections; each entry with its words.
func minimap_checks(_menu: EdgeMenu, registry: MenuRegistry) -> void:
	app.room_menu.show_minimap_context("", Vector2(900, 120))
	var popup: PopupMenu = app.room_context
	var texts: PackedStringArray = []
	for index: int in popup.item_count:
		texts.append(popup.get_item_text(index))
	check("View" in texts and "Map" in texts, "the minimap's menu has a View and a Map section: %s" % [texts])
	for line: String in registry.tree(false):
		if not line.begins_with("Minimap › "):
			continue
		var entry: MenuRegistry.Entry = registry.find(registry.id_at(line))
		if entry.kind == MenuRegistry.Kind.PROVIDER:
			continue # the room's exits: none without a room (hud_smoke lists them).
		check(entry.label in texts, "%s is in the minimap's menu" % line)
	# Room view chosen from it runs the preset.
	var at: int = texts.find("Face north")
	var turned: Array[int] = [0]
	var entry: MenuRegistry.Entry = registry.find(&"view.face_north")
	var was: Callable = entry.action
	entry.action = func() -> void: turned[0] += 1
	if at >= 0:
		popup.id_pressed.emit(popup.get_item_id(at))
	entry.action = was
	check(turned[0] == 1, "Face north chosen there turns the view")
	popup.hide()

## The single controls: the link mark, the avatar, the magnifier and the system buttons each run their entry; every
## Character entry has its system button or a place under "…".
func control_checks(registry: MenuRegistry) -> void:
	var hud: Hud = app.hud
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(runs(registry, &"game.link", func() -> void: hud.link._gui_input(click)), "a click on the link mark is Play online")
	var avatar := click.duplicate() as InputEventMouseButton
	avatar.position = hud.frame.portrait.get_rect().get_center()
	check(runs(registry, &"game.profile", func() -> void: hud.frame.gui_input.emit(avatar)), "a click on the avatar opens the profile editor")
	var bars := click.duplicate() as InputEventMouseButton
	bars.position = hud.frame.hp.get_rect().get_center()
	check(not runs(registry, &"game.profile", func() -> void: hud.frame.gui_input.emit(bars)), "a click on the bars does not")
	check(runs(registry, &"map.find", func() -> void: hud.menu.search_button.pressed.emit()), "the magnifier is Find a room…")
	# FEAT.463: the report flag is Report a map problem…, with its tooltip; Game › How map requests work… opens the guide's page.
	check(runs(registry, &"project.report", func() -> void: hud.menu.report_button.pressed.emit()), "the report flag is Report a map problem…")
	check(hud.menu.report_button.tooltip_text.contains("#createticket"), "and its tooltip names #createticket: %s" % hud.menu.report_button.tooltip_text)
	app.commands.prompt.cancel()
	var page_entry: MenuRegistry.Entry = registry.find(&"help.map_requests")
	check(page_entry != null and page_entry.path == "Game" and page_entry.label == MapRequestsPage.MENU_WORDS, "How map requests work… is in the Game menu")
	registry.run(&"help.map_requests")
	var page: MapRequestsPage = app.main_menu.map_requests if app.main_menu != null else null
	check(page != null and page.is_inside_tree() and page.dialog_text.contains("#createticket") and page.dialog_text.contains("Data collection program")
		and page.dialog_text.contains("outbox") and page.dialog_text.contains("picture"), "and opens the map requests page, which explains them")
	if page != null:
		page.hide()
	# The room grid (FEAT: icon over the minimap): the icon, the Settings > Interface item and the room_grid action are
	# one toggle on one state, in the player's menu with the Developer switch off, and the icon shows the tick.
	check(registry.find(&"view.grid") != null and registry.find(&"developer.grid") == null and not registry.developer,
		"the room grid is in the player's menu, not the Developer's")
	check(registry.find(&"view.grid").key == "#window grid", "its command is `#window grid`")
	check(runs(registry, &"view.grid", func() -> void: hud.menu.grid_button.pressed.emit()), "the grid icon is Room grid")
	# FEAT.385: three modes, off -> full -> soft -> off, one step from the icon, the item or the key, each.
	check(MapWindow.grid_mode_of(true) == "full" and MapWindow.grid_mode_of(false) == "off" and MapWindow.grid_mode_of("soft") == "soft"
		and MapWindow.grid_mode_of("nonsense") == "off", "an older on/off grid reads as full/off, a mode's word as itself")
	if app.window != null:
		app.window.set_grid_mode("off")
		hud.menu.grid_button.pressed.emit()
		check(app.window.grid_mode == "full" and registry.find(&"view.grid").is_ticked(), "the icon steps off -> full, and the item is ticked")
		registry.run(&"view.grid")
		check(app.window.grid_mode == "soft" and registry.find(&"view.grid").is_ticked(), "the menu item steps full -> soft, still ticked")
		await settle(2)
		check(hud.menu.grid_button.on and hud.menu.grid_button.soft, "the icon shows soft: on, half lit")
		app.commands.run_bound("#window grid")
		check(app.window.grid_mode == "off" and not registry.find(&"view.grid").is_ticked(), "and the command steps soft -> off")
		await settle(2)
		check(not hud.menu.grid_button.on and not hud.menu.grid_button.soft, "the icon shows the state")
		registry.run(&"view.grid.soft")
		check(app.window.grid_mode == "soft" and registry.find(&"view.grid.soft").is_ticked() and not registry.find(&"view.grid.full").is_ticked(),
			"Room grid mode picks one mode, ticked alone")
		check(str(app.settings.saved().get("room_grid", "")) == "soft", "the mode is kept in the user settings")
		app.window.set_grid_mode("off")
	check(runs(registry, &"game.characters", func() -> void: (hud.system.get_node("Account") as Button).pressed.emit()), "Account is Characters…")
	check(runs(registry, &"character.skills", func() -> void: (hud.system.get_node("Skills") as Button).pressed.emit()),
		"Skills and spells has its system button")
	var reached: Array[StringName] = []
	for pair: Array in SystemButtons.ENTRIES:
		reached.append(pair[1])
	reached.append_array(SystemButtons.MORE)
	for entry: MenuRegistry.Entry in registry.entries("Character"):
		if entry.kind != MenuRegistry.Kind.SEPARATOR:
			check(entry.id in reached, "Character › %s is on a system button or under …" % entry.label)
	# Find a room… puts the prompt field in its search mode: the search's line, its results and Go.
	registry.run(&"map.find")
	await settle(1)
	var prompt: PromptField = app.commands.prompt
	check(prompt.visible and prompt.searching and prompt.caption.text == "find:" and app.search.get_parent() == prompt.search_row
		and app.results.get_parent() == prompt.search_row, "Find a room… opens the prompt field's search mode, with the results and Go")
	var show: Button = app.results.get_parent().get_child(app.results.get_index() + 1) as Button
	check(prompt.cancel_button.is_visible_in_tree() and show != null and show.text == "Show",
		"a visible Cancel, and Show (the view goes, not the character) in place of Go (FEAT.437)")
	check(MainMenu.search_rank("bree", "bree") < MainMenu.search_rank("bree gate", "bree")
		and MainMenu.search_rank("bree gate", "bree") < MainMenu.search_rank("south of bree", "bree"),
		"exact names first, then those that begin with the words, then those that hold them")
	prompt.cancel_button.pressed.emit()
	check(not prompt.visible and not prompt.searching, "and Cancel, as Escape, closes it")
	# FIX.828: a prompt opened after a window stands over it, on the windows' own layer, and Escape closes it first.
	registry.run(&"game.settings")
	await settle(1)
	prompt.ask("tell", "tell $0")
	await settle(1)
	var layer: CanvasLayer = app.hud.popup_layer
	check(prompt.get_parent() == layer and prompt.get_index() == layer.get_child_count() - 1,
		"a prompt opened after a window is last on the windows' layer (over it)")
	check(DialogStack.top(app.get_tree()) == prompt, "and it is the newest dialog: Close dialog closes it first")
	prompt.cancel()
	app.main_menu.settings.close()

## Whether doing `trigger` runs entry `id`'s action once (the action swapped for a count meanwhile).
func runs(registry: MenuRegistry, id: StringName, trigger: Callable) -> bool:
	var entry: MenuRegistry.Entry = registry.find(id)
	if entry == null:
		return false
	var count: Array[int] = [0]
	var was: Callable = entry.action
	entry.action = func() -> void: count[0] += 1
	trigger.call()
	entry.action = was
	return count[0] == 1

func key_checks(menu: EdgeMenu, registry: MenuRegistry, keys: InputBindings) -> void:
	var function_key := RegEx.create_from_string("\\bF\\d+\\b")
	for line: String in registry.tree():
		var entry: MenuRegistry.Entry = registry.find(registry.id_at(line))
		var text: String = menu.text_of(entry)
		check(function_key.search(text) == null, "%s shows no function key: %s" % [line, text])
		var hint: String = text.get_slice("   [", 1).trim_suffix("]") if text.contains("   [") else ""
		check(hint == (keys.hint(entry.key) if not entry.key.is_empty() else ""), "%s shows the key bound exactly to its command, or none: '%s' for '%s'" % [line, hint, entry.key])
		# FEAT.437 slice 9: the drop-down's item holds the label alone, its key in the key column, switched off.
		var popup: PopupMenu = menu.popup_of(entry.path) if entry.kind != MenuRegistry.Kind.SEPARATOR else null
		if popup != null:
			for index: int in popup.item_count:
				if popup.get_item_text(index) != entry.label:
					continue
				check(EdgeMenu.key_shown(popup, index).is_empty() == hint.is_empty()
					and (hint.is_empty() or popup.is_item_shortcut_disabled(index)),
					"%s: the key in the key column, never acted on by the menu: '%s'" % [line, EdgeMenu.key_shown(popup, index)])
		if not entry.key.is_empty() and MenuRegistry.is_developer_path(entry.path):
			check(entry.key.begins_with("#dev "), "a Developer entry's command is a developer's: %s" % entry.key)

## Settings › Log & Transcript › Room descriptions in the transcript (docs/current/session-and-protocol.md, "Transcript filter and quiet reads"): unticked as
## shipped, kept with the settings as Quick actions is, and a settings file without the key leaves the descriptions out.
func transcript_checks(registry: MenuRegistry) -> void:
	var filter: TranscriptFilter = app.session_controller.transcript
	var entry: MenuRegistry.Entry = registry.find(&"view.transcript_descriptions")
	check(entry != null and entry.kind == MenuRegistry.Kind.CHECK and not entry.is_ticked() and not filter.shown,
		"Room descriptions in the transcript is a check, unticked as shipped")
	check(app.settings.saved().get("transcript_descriptions") == false, "and the settings say so")
	check(entry.key.is_empty(), "it has no command")
	check(registry.run(&"view.transcript_descriptions") and filter.shown, "choosing it shows the descriptions")
	check(entry.is_ticked() and app.settings.saved().get("transcript_descriptions") == true, "ticked, and kept in the settings")
	app.settings.restore_one(&"transcript", {})
	check(not filter.shown, "a settings file without the key leaves them out")
	app.settings.restore_one(&"transcript", {"transcript_descriptions": true})
	check(filter.shown, "one that says shown shows them")
	app.settings.restore_one(&"transcript", {})

func index_of(popup: PopupMenu, label: String) -> int:
	for index: int in range(popup.item_count):
		if popup.get_item_text(index).split("   [")[0] == label:
			return index
	return -1

func developer_checks(menu: EdgeMenu, registry: MenuRegistry, keys: InputBindings) -> void:
	check(not keys.developer, "the developer's keys are dead while the menu is off")
	await press(KEY_E, true, true)
	check(not app.editor.enabled, "Ctrl+Shift+E opens no editor then")
	check(registry.run(&"game.developer"), "Settings › Profiles & Data › Developer menu is chosen")
	await settle(3)
	var game: PopupMenu = menu.popup_of("Game")
	check(registry.developer and keys.developer and index_of(game, "Developer") >= 0,
		"and the Developer submenu is in the game menu, with its keys")
	check(registry.find(&"game.developer").is_ticked(), "ticked")
	check(bool(app.settings.saved().get("developer", false)), "and kept in the settings")
	for path: String in ["Developer", "Developer/Overlay", "Developer/Sky", "Developer/Sky/Time of day", "Developer/Sky/Moon",
			"Developer/Sky/Weather", "Developer/Sky/Ground"]:
		check(menu.popup_of(path) != null, "%s has a drop-down" % path)
	await press(KEY_B, true, true)
	check(app.mob_panel.visible, "Ctrl+Shift+B opens the mob panel")
	await press(KEY_B, true, true)
	check(not app.mob_panel.visible, "and closes it")
	registry.run(&"game.developer")
	await settle(3)
	check(not registry.developer and not keys.developer and index_of(menu.popup_of("Game"), "Developer") < 0 and menu.popup_of("Developer") == null,
		"unticked, the submenu and its keys are gone again")
	await press(KEY_B, true, true)
	check(not app.mob_panel.visible, "Ctrl+Shift+B does nothing then")

## Game › Keys and mouse… is the Settings window's Keys and aliases tab (FIX.469: no old unframed text dialog); its
## Bindings tab has the fixed inputs and the mouse's help at its foot (FEAT.367), and the rules files in its footer
## (FEAT.386).
func help_checks(registry: MenuRegistry, _keys: InputBindings) -> void:
	var settings: SettingsWindow = app.main_menu.settings
	settings.close()
	await settle(1)
	check(registry.run(&"help.keys") and settings.visible and settings.current() == SettingsWindow.CLIENT,
		"Game › Keys and mouse… opens Settings on the Keys and aliases tab")
	var page: KeysDialog = app.commands.keys_page()
	page.tabs.current_tab = KeysDialog.TABS.find("bindings")
	await settle(1)
	check(page.list.is_visible_in_tree() and page.foot.is_visible_in_tree() and page.foot.help.text.contains("Space")
		and page.foot.help.text.contains("right drag orbits") and page.foot.help.text.contains("ghost"),
		"its Bindings tab shows the list, and at its foot the mouse, Escape and ghost help")
	check(page.foot.grid.get_child_count() == InputBindings.NATIVE.size() * 2, "and the fixed inputs, each with what it does")
	for what: String in ["Export", "Reload"]:
		var button: Button = page.find_child("Rules" + what, true, false) as Button
		check(button != null and button.is_visible_in_tree(), "the footer's rules files: %s" % what)
	var copy_reset: Button = settings.find_child("CopyReset", true, false) as Button
	check(copy_reset != null and copy_reset.is_visible_in_tree(), "the Settings head opens Copy / Reset Char…")
	page.tabs.current_tab = KeysDialog.TABS.find("aliases")
	await settle(1)
	check(page.list.is_visible_in_tree() and not page.foot.visible, "Aliases shows its list, no foot")
	page.tabs.current_tab = KeysDialog.TABS.find("bindings")
	await settle(1)
	settings.close()
