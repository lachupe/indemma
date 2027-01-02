# tier: fast
extends "res://tests/test_support.gd"


const DISCOVERY: String = "Settings › Gameplay & Discovery › "
static var player_tree: PackedStringArray = [
	"Game › Settings…",
	"Game › Client Settings…",
	"Game › Keymap…",
	"Game › Guide…",
	"Game › Log off…",
	"Game › Exit Indemma",
	"Settings › Graphics",
	"Settings › Keymap & Bindings",
	"Settings › Log & Transcript",
	"Settings › Interface & HUD › Palette › Westmarch",
	"Settings › Interface & HUD › Palette › Imladris",
	"Settings › Interface & HUD › Palette › Gondor",
	"Settings › Interface & HUD › Palette › Reset palette",
	"Settings › Interface & HUD › Window ornaments › Auto (character side)",
	"Settings › Interface & HUD › Window ornaments › Free Peoples",
	"Settings › Interface & HUD › Window ornaments › Dark Side",
	"Settings › Interface & HUD › Window ornaments › Off",
	"Settings › Interface & HUD › Log & command line",
	"Settings › Interface & HUD › HUD panels",
	"Settings › Interface & HUD › Toolbox column",
	"Settings › Interface & HUD › Quick actions",
	"Settings › Interface & HUD › Group frames",
	"Settings › Interface & HUD › Group…",
	"Settings › Interface & HUD › Room description",
	"Settings › Interface & HUD › Large map",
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
	"Settings › Interface & HUD › Frame times",
	"Settings › Camera & View › High view",
	"Settings › Camera & View › Third person",
	"Settings › Camera & View › First person",
	"Settings › Camera & View › Reset heights",
	"Settings › Camera & View › Reduce camera movement",
	"Settings › Camera & View › Orthographic view",
	"Settings › Camera & View › See-through walls",
	"Settings › Camera & View › Exit lines",
	"Settings › Camera & View › Room grid",
	"Settings › Camera & View › Room grid mode › Off",
	"Settings › Camera & View › Room grid mode › Full",
	"Settings › Camera & View › Room grid mode › Soft",
	"Settings › Camera & View › New characters start in › High view",
	"Settings › Camera & View › New characters start in › Third person",
	"Settings › Camera & View › New characters start in › First person",
	"Settings › Camera & View › Walking camera in third person › Off",
	"Settings › Camera & View › Walking camera in third person › Gentle",
	"Settings › Camera & View › Walking camera in third person › Normal",
	"Settings › Camera & View › Moving camera in the high view › Two heights",
	"Settings › Camera & View › Moving camera in the high view › One height",
	"Settings › Camera & View › Moving camera in the high view › Out a little",
	"Settings › Camera & View › Moving camera in the high view › Frame the route",
	"Settings › Camera & View › High view framing › Classic north",
	"Settings › Camera & View › High view framing › Oblique 3/4",
	"Settings › Camera & View › Labels in third person: Place names › Show",
	"Settings › Camera & View › Labels in third person: Place names › Small",
	"Settings › Camera & View › Labels in third person: Place names › Normal",
	"Settings › Camera & View › Labels in third person: Place names › Large",
	"Settings › Camera & View › Labels in third person: Names of mobs, people and corpses › Show",
	"Settings › Camera & View › Labels in third person: Names of mobs, people and corpses › Small",
	"Settings › Camera & View › Labels in third person: Names of mobs, people and corpses › Normal",
	"Settings › Camera & View › Labels in third person: Names of mobs, people and corpses › Large",
	"Settings › Camera & View › Labels in third person: Names of things on the ground › Show",
	"Settings › Camera & View › Labels in third person: Names of things on the ground › Small",
	"Settings › Camera & View › Labels in third person: Names of things on the ground › Normal",
	"Settings › Camera & View › Labels in third person: Names of things on the ground › Large",
	"Settings › Camera & View › Labels in third person: Words at exits, doors and ways › Show",
	"Settings › Camera & View › Labels in third person: Words at exits, doors and ways › Small",
	"Settings › Camera & View › Labels in third person: Words at exits, doors and ways › Normal",
	"Settings › Camera & View › Labels in third person: Words at exits, doors and ways › Large",
	"Settings › Camera & View › Labels in third person: Walking letters at the exits › Show",
	"Settings › Camera & View › Labels in third person: Walking letters at the exits › Small",
	"Settings › Camera & View › Labels in third person: Walking letters at the exits › Normal",
	"Settings › Camera & View › Labels in third person: Walking letters at the exits › Large",
	"Settings › Log & Transcript › Full screen transcript",
	"Settings › Log & Transcript › Room descriptions in the transcript",
	"Settings › Log & Transcript › Boards and viewed texts in the transcript",
	"Settings › Log & Transcript › Stat in the transcript",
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
	"Settings › Gameplay & Discovery › Lightning flashes › Full",
	"Settings › Gameplay & Discovery › Lightning flashes › Soft",
	"Settings › Gameplay & Discovery › Lightning flashes › Off",
	"Settings › Gameplay & Discovery › Ground mist › On",
	"Settings › Gameplay & Discovery › Ground mist › Faint",
	"Settings › Gameplay & Discovery › Ground mist › Off",
	"Settings › Gameplay & Discovery › Spell effects › Full",
	"Settings › Gameplay & Discovery › Spell effects › Reduced",
	"Settings › Gameplay & Discovery › Spell effects › Off",
	"Settings › Gameplay & Discovery › Spiders as ladybirds",
	"Settings › Gameplay & Discovery › Mobs where they belong",
	"Settings › Gameplay & Discovery › Offline doors stop steps",
	"Settings › Mouse & Controls › Letters follow the camera",
	"Settings › Mouse & Controls › Mouse turns the camera in third person",
	"Settings › Connection & Proxy › Proxy › Separate MMapper",
	"Settings › Connection & Proxy › Proxy › Built-in core",
	"Settings › Profiles & Data › Capture everything MUME sends",
	"Settings › Profiles & Data › Copy session logs path",
	"Settings › Profiles & Data › Picture with map requests › Ask each time",
	"Settings › Profiles & Data › Picture with map requests › Always add a picture of the screen",
	"Settings › Profiles & Data › Picture with map requests › Never add a picture",
	"Settings › Profiles & Data › Data collection program…",
	"Settings › Profiles & Data › Send performance report…",
	"Settings › Profiles & Data › How map requests work…",
	"Settings › Profiles & Data › Send rooms",
	"Settings › Profiles & Data › Send exits",
	"Settings › Profiles & Data › Send items",
	"Settings › Profiles & Data › Send creatures",
	"Settings › Profiles & Data › Send objects",
	"Settings › Profiles & Data › Send my tickets and bug reports",
	"Settings › Profiles & Data › Send my avatar",
	"Settings › Profiles & Data › Examine items",
	"Settings › Profiles & Data › Examine creatures, never players",
	"Settings › Profiles & Data › Examine objects",
	"Settings › Profiles & Data › Do not wait after a fight (developer)",
	"Settings › Profiles & Data › Player scripts",
	"Settings › Developer › Developer options",
	"Minimap › View › High view",
	"Minimap › View › Third person",
	"Minimap › View › First person",
	"Minimap › View › Reset view",
	"Minimap › View › Nearby view",
	"Minimap › View › Whole map",
	"Minimap › View › Face north",
	"Minimap › Map › Recentre",
	"Minimap › Map › Large map",
	"Minimap › Map › Show grid",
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
	"HUD › News & global boards",
	"HUD › War",
	"HUD › Room board & reader",
	"HUD › Communications",
	"HUD › Who, where, track & scout",
	"HUD › Toolbox › People",
	"HUD › Toolbox › Journal",
	"HUD › Toolbox › Field",
	"HUD › Toolbox › Group",
	"HUD › Report a map problem…",
	"World › Time of day › Dawn",
	"World › Time of day › Morning",
	"World › Time of day › Noon",
	"World › Time of day › Dusk",
	"World › Time of day › Night",
	"World › Day length › 2 minutes",
	"World › Day length › 10 minutes",
	"World › Day length › As in MUME",
	"World › Weather › Clear",
	"World › Weather › Cloudy",
	"World › Weather › Rain",
	"World › Weather › Storm",
	"World › Weather › Snow",
	"World › Weather › Blizzard",
	"World › Fog › No fog",
	"World › Fog › Light fog",
	"World › Fog › Dense fog",
	"World › Ground › Dry",
	"World › Ground › Wet",
	"World › Ground › Some snow",
	"World › Ground › Deep snow",
	"World › Ground › Frost",
	"World › Ground › Frozen water",
	"World › The Darkness",
	"World › Changing weather",
]

const DEVELOPER_TREE: PackedStringArray = [
	"Settings › Developer › Props in this room…",
	"Settings › Developer › Follow the game",
	"Settings › Developer › Time of day › As MUME says",
	"Settings › Developer › Time of day › Dawn",
	"Settings › Developer › Time of day › Morning",
	"Settings › Developer › Time of day › Noon",
	"Settings › Developer › Time of day › Dusk",
	"Settings › Developer › Time of day › Night",
	"Settings › Developer › Time of day › Night, full moon",
	"Settings › Developer › Time of day › A day in two minutes",
	"Settings › Developer › Moon › As MUME says",
	"Settings › Developer › Moon › Full moon",
	"Settings › Developer › Moon › Half moon, waxing",
	"Settings › Developer › Moon › Crescent, evening",
	"Settings › Developer › Moon › Crescent, before dawn",
	"Settings › Developer › Moon › New moon",
	"Settings › Developer › Weather › As MUME says",
	"Settings › Developer › Weather › Clear",
	"Settings › Developer › Weather › Cloudy",
	"Settings › Developer › Weather › Rain",
	"Settings › Developer › Weather › Storm",
	"Settings › Developer › Weather › Snow",
	"Settings › Developer › Weather › Blizzard",
	"Settings › Developer › Weather › The Darkness",
	"Settings › Developer › Fog › As MUME says",
	"Settings › Developer › Fog › No fog",
	"Settings › Developer › Fog › Light fog",
	"Settings › Developer › Fog › Dense fog",
	"Settings › Developer › Ground › As MUME says",
	"Settings › Developer › Ground › Some snow",
	"Settings › Developer › Ground › Deep snow",
	"Settings › Developer › Ground › Frost",
	"Settings › Developer › Ground › Frozen water",
	"Settings › Developer › Ground › Wet ground",
	"Settings › Developer › Mobs",
	"Settings › Developer › Shift steps about in the room",
]

const BAR_TREE: PackedStringArray = [
	"Game › Play online",
	"Game › Characters…",
	"Game › Profile…",
	"Game › Graphics…",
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
	"Game › Mobs where they belong",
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


static var moves: Array = [
	["Game › Quit", "Game › Exit Indemma"],
	["Game › Play online", "HUD › Play online"],
	["Game › Characters…", "HUD › Characters…"],
	["Game › Profile…", "HUD › Profile…"],
	["Game › Graphics…", "Settings › Graphics"],
	["Game › HUD palette › Claude", "Settings › Interface & HUD › Palette › Westmarch"],
	["Game › HUD palette › Classic (cool grey)", "Settings › Interface & HUD › Palette › Westmarch"],
	["Game › HUD palette › ", "Settings › Interface & HUD › Palette › "],
	["Game › Keys and aliases…", "Settings › Keymap & Bindings"],
	["Game › Rules › Open the rules files' folder", "#rules"],
	["Game › Rules › Import", "#import"],
	["Game › Rules › Export", "#export"],
	["Game › Rules › Reload", "#reload"],
	["Game › Lightning flashes › Flashes", "Settings › Gameplay & Discovery › Lightning flashes › Full"],
	["Game › Lightning flashes › Soft flashes", "Settings › Gameplay & Discovery › Lightning flashes › Soft"],
	["Game › Lightning flashes › No flashes", "Settings › Gameplay & Discovery › Lightning flashes › Off"],
	["Game › Ground mist › Ground mist", "Settings › Gameplay & Discovery › Ground mist › On"],
	["Game › Ground mist › Faint ground mist", "Settings › Gameplay & Discovery › Ground mist › Faint"],
	["Game › Ground mist › No ground mist", "Settings › Gameplay & Discovery › Ground mist › Off"],
	["Game › Key hints › ", "Settings › Interface & HUD › Key hints › "],
	["Developer › Collect descriptions", "Settings › Profiles & Data › Examine creatures, never players"],
	["Game › Capture everything MUME sends", "Settings › Profiles & Data › Capture everything MUME sends"],
	["Game › Mobs where they belong", "Settings › Gameplay & Discovery › Mobs where they belong"],
	["Game › Open session logs", "Settings › Profiles & Data › Copy session logs path"],
	["Game › Developer menu", "Settings › Developer › Developer options"],
	["Developer › Overlay › ", "Settings › Developer › "],
	["Developer › Sky › Weather › No fog", "Settings › Developer › Fog › No fog"],
	["Developer › Sky › Weather › Light fog", "Settings › Developer › Fog › Light fog"],
	["Developer › Sky › Weather › Dense fog", "Settings › Developer › Fog › Dense fog"],
	["Developer › Sky › ", "Settings › Developer › "],
	["Developer › ", "Settings › Developer › "],
	["Character › Log off…", "Game › Log off…"],
	["View › Room view", "Minimap › View › High view"],
	["View › First-person view", "Settings › Camera & View › First person"],
	["View › See-through walls", "Settings › Camera & View › See-through walls"],
	["View › Exit lines", "Settings › Camera & View › Exit lines"],
	["View › Orthographic view", "Settings › Camera & View › Orthographic view"],
	["View › Nearby view", "Minimap › View › Nearby view"],
	["View › Whole map", "Minimap › View › Whole map"],
	["View › Face north", "Minimap › View › Face north"],
	["View › Room descriptions in the transcript", "Settings › Log & Transcript › Room descriptions in the transcript"],
	["View › Automatic commands in the Log", "Settings › Log & Transcript › Automatic commands in the Log"],
	["View › Large transcript", "#mode"],
	["View › ", "Settings › Interface & HUD › "],
	["Map › Load map XML…", "#loadmap"],
	["Map › In Discovery mode: hidden doors only once found", DISCOVERY + DiscoveryOptions.LABELS[DiscoveryOptions.SECRETS_EARLY]],
	["Map › ", "Minimap › Map › "],
	["Help › Keys and mouse…", "Game › Client Settings…"],
]

static func moved(line: String) -> String:
	for rule: Array in moves:
		if line.begins_with(str(rule[0])):
			return str(rule[1]) + line.substr(str(rule[0]).length())
	return line

const OLD_TO_NEW: Dictionary[String, String] = {
	"Map › Load map XML…": "Map › Load map XML…",
	"Map › Find a room…": "Map › Find a room…",
	"Map › Room view": "View › Room view",
	"Map › Nearby view": "View › Nearby view",
	"Map › Whole map": "View › Whole map",
	"Map › Face north": "View › Face north",
	"Map › Room grid": "Settings › Camera & View › Room grid",
	"Map › See-through walls": "View › See-through walls",
	"Map › Exit lines": "View › Exit lines",
	"Map › Orthographic view": "View › Orthographic view",
	"Map › First-person view": "View › First-person view",
	"Map › Large map": "View › Large map",
	"Map › Discovery mode": "Map › Discovery mode",
	"Exits": "Map › Go through",
	"Overlay › Props in this room…": "Developer › Overlay › Props in this room…",
	"Game › Play online": "Game › Play online",
	"Game › Large transcript": "View › Large transcript",
	"Game › Mobs": "Developer › Mobs",
	"Game › Collect descriptions": "Developer › Collect descriptions",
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
	await developer_page_checks(registry)
	await help_checks(registry, keys)
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: no menu bar; the game menu, the Settings tabs, the minimap's menu, the system buttons and the HUD's controls hold the entries of docs/current/hud-and-input.md (Menus and the menu registry) and reach them; every entry of the old bars is at its new place; the Developer page shows its rows, and its keys answer, only once Developer options is ticked; no entry shows a function key; Keys and mouse… is the Keys and aliases tab")
	end_test(1 if failed else 0)

func tree_checks(registry: MenuRegistry) -> void:
	var player: PackedStringArray = registry.tree(false)
	check(player == player_tree, "the player's entries are what the document lists, in its order: %s" % [player])
	for line: String in player:
		check(line in player_tree, "not in the document: %s" % line)
	for line: String in player_tree:
		check(line in player, "missing: %s" % line)
	var all: PackedStringArray = registry.tree()
	var developer: PackedStringArray = []
	for line: String in all:
		if not line in player:
			developer.append(line)
	check(developer == DEVELOPER_TREE, "the Developer page holds what the document lists, in its order: %s" % [developer])
	for line: String in developer:
		check(line in DEVELOPER_TREE, "not in the document: %s" % line)
	for line: String in DEVELOPER_TREE:
		check(line in developer, "missing from the Developer page: %s" % line)
	check(str(registry.menus()) == str(["Game", "Settings", "Minimap", "Character", "HUD", "World"]), "the places: %s" % [registry.menus()])
	check(BAR_TREE.size() == 60, "the bar before FEAT.59 is all accounted for: %d" % BAR_TREE.size())
	for old: String in BAR_TREE:
		check(still_there(registry, all, moved(old)), "%s is now %s" % [old, moved(old)])
	check(OLD_TO_NEW.size() == 66, "the older bar's entries are all accounted for: %d" % OLD_TO_NEW.size())
	for old: String in OLD_TO_NEW:
		check(still_there(registry, all, moved(OLD_TO_NEW[old])), "%s is now %s" % [old, moved(OLD_TO_NEW[old])])
	for line: String in all:
		var entry: MenuRegistry.Entry = registry.find(registry.id_at(line))
		check(entry != null and (entry.action.is_valid() or entry.provider.is_valid()), "%s does something" % line)

func still_there(registry: MenuRegistry, all: PackedStringArray, now: String) -> bool:
	if now.begins_with("#"):
		return app.commands.engine.handlers.has(now.trim_prefix("#"))
	return now in all and registry.id_at(now) != &""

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
	check(texts == wanted and texts.size() == 6, ("it holds Settings…, Client Settings…, Keymap…, Guide…, Log off… and Exit Indemma: %s") % [texts])
	check(not "Developer" in texts, "and no Developer submenu")
	menu.menu_button.pressed.emit()
	await settle(2)
	check(not game.visible, "the button again closes it")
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
		if parts[1] == LogSettingsDialog.TITLE:
			continue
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
	settings.open(SettingsWindow.INPUT)
	await settle(1)
	check(app.main_menu.input_page.is_visible_in_tree() and app.main_menu.input_page.sliders.has(&"sensitivity"),
		"the Mouse & Controls tab is the InputSettingsPage")
	settings.open(SettingsWindow.CONNECTION)
	await settle(1)
	check(app.main_menu.connection_page.is_visible_in_tree(), "the Connection & Proxy tab is the ConnectionPage")
	settings.open(SettingsWindow.CLIENT)
	await settle(1)
	check(app.commands.bindings_page != null and app.commands.bindings_page.is_visible_in_tree() and settings.pages.get(SettingsWindow.BINDINGS) == app.commands.bindings_page,
		"the Keymap & Bindings tab is the bindings editor")
	registry.set_developer(true)
	for tab: String in SettingsWindow.TABS:
		settings.open(tab)
		await settle(1)
		var page: Node = settings.tabs.get_node(NodePath(tab))
		var shown: Array[Node] = page.find_children("*", "BaseButton", true, false).filter(
			func(node: Node) -> bool: return (node as Control).is_visible_in_tree())
		var others: Array[Node] = page.find_children("*", "Range", true, false) + page.find_children("*", "LineEdit", true, false) \
			+ page.find_children("*", "ItemList", true, false)
		check(settings.pages.has(tab) or shown.size() + others.size() > 1, "the %s tab holds more than one button: %d" % [tab, shown.size()])
	settings.close()
	registry.set_developer(false)
	check(registry.run(&"game.log_settings"), "the menu opens the Log & Transcript dialog")
	await settle(1)
	var log: LogSettingsDialog = app.session_controller.log_settings
	check(log.is_visible_in_tree() and not settings.visible and log.controls.has("descriptions") and log.controls.has("auto"),
		"Log & Transcript offers descriptions and automatic commands")
	check(log.size.y > 100.0 and log.rows.size.y > 100.0, "the Log & Transcript rows have room: page %s, rows %s" % [log.size, log.rows.size])
	log.close()
	settings.open(SettingsWindow.CAMERA)
	await settle(1)
	var walls: CheckBox = settings.controls.get(&"view.walls") as CheckBox
	var before: bool = app.window.transparent_walls if app.window != null else false
	if walls != null and app.window != null:
		walls.toggled.emit(not before)
		await settle(1)
		check(app.window.transparent_walls != before and walls.button_pressed == app.window.transparent_walls, "the See-through walls row switches them")
		walls.toggled.emit(before)
		await settle(1)
	settings.open(SettingsWindow.INTERFACE)
	await settle(1)
	var hints: OptionButton = settings.controls.get(&"game.hints.never") as OptionButton
	check(hints != null and hints.get_item_text(hints.selected) == KeyHints.hold_name(app.hud.hints.hold_seconds),
		"the Key hints drop-down shows the hold in use")
	var area: Rect2 = app.hud.settings_region()
	var shown: Rect2 = settings.get_rect()
	check(shown.position.is_equal_approx(area.position) and shown.size.x <= area.size.x + 0.5 and shown.size.y <= area.size.y + 0.5,
		"the window stands in the free region, from its top: %s" % shown)
	var dialog_area: Rect2 = app.hud.full_dialog_region()
	var bars_top: float = app.hud.screen.y - maxf(Hud.MARGIN, WindowPlace.bottom_band())
	if app.hud.bars.is_visible_in_tree():
		bars_top = minf(bars_top, app.hud.bars.position.y)
	if app.hud.strip.is_visible_in_tree():
		bars_top = minf(bars_top, app.hud.strip.position.y)
	check(dialog_area.end.y <= app.hud.window_floor() and area.end.y <= bars_top and area.position.x <= dialog_area.position.x,
		"dialog and wide settings regions end above the bottom HUD (ADR 0491, 0622): %s" % area)
	check(not app.hud.frame.visible or not settings.get_rect().intersects(app.hud.frame.get_rect()), "never over the player's frame (ADR 0344)")
	settings.close()
	await settle(1)

func minimap_checks(menu: EdgeMenu, registry: MenuRegistry) -> void:
	app.room_menu.show_minimap_context("", Vector2(900, 120))
	var popup: PopupMenu = app.room_context
	var texts: PackedStringArray = []
	var all_texts: PackedStringArray = []
	var face_menu: PopupMenu = popup
	var face_at: int = -1
	for index: int in popup.item_count:
		var item_text: String = popup.get_item_text(index)
		texts.append(item_text)
		all_texts.append(item_text)
		var sub: PopupMenu = popup.get_item_submenu_node(index)
		if sub != null:
			for sub_index: int in sub.item_count:
				var sub_text: String = sub.get_item_text(sub_index)
				all_texts.append(sub_text)
				if sub_text == "Face north" or sub_text.begins_with("Face north"):
					face_menu = sub
					face_at = sub_index
	if face_at < 0:
		face_at = texts.find("Face north")
	check("View" in texts and "Map" in texts, "the minimap's menu has a View and a Map section: %s" % [texts])
	for line: String in registry.tree(false):
		if not line.begins_with("Minimap › "):
			continue
		var entry: MenuRegistry.Entry = registry.find(registry.id_at(line))
		if entry.kind == MenuRegistry.Kind.PROVIDER:
			continue
		check(entry.label in all_texts or menu.text_of(entry) in all_texts, "%s is in the minimap's menu" % line)
	var turned: Array[int] = [0]
	var entry: MenuRegistry.Entry = registry.find(&"view.face_north")
	var was: Callable = entry.action
	entry.action = func() -> void: turned[0] += 1
	if face_at >= 0:
		face_menu.id_pressed.emit(face_menu.get_item_id(face_at))
	entry.action = was
	check(turned[0] == 1, "Face north chosen there turns the view")
	popup.hide()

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
	check(runs(registry, &"project.report", func() -> void: hud.menu.report_button.pressed.emit()), "the report flag is Report a map problem…")
	check(hud.menu.report_button.tooltip_text.contains("#createticket"), "and its tooltip names #createticket: %s" % hud.menu.report_button.tooltip_text)
	app.commands.prompt.cancel()
	app.commands.run_typed("#createticket the door is missing")
	check("\n".join(app.console.lines_of("log")).contains("#createticket: "), "the answer to #createticket is in the Log")
	app.contexts.ui.tell("Could not save overlay.")
	var system_told := func(words: String) -> int:
		return app.readers.comms_feed.messages_for("system").filter(func(row: Dictionary) -> bool: return row["plain"] == words).size()
	check(system_told.call("Could not save overlay.") == 1 and not "\n".join(app.console.lines_of("log")).contains("Could not save overlay."),
		"a told failure is in Communications under System and not in the Log")
	check(hud.notice().shown_text() == "Could not save overlay." and hud.notice().is_visible_in_tree(),
		"and on the line above the bars, with no game connected: '%s'" % hud.notice().shown_text())
	app.contexts.ui.tell("Overlay saved.")
	app.contexts.ui.tell("Could not save overlay.")
	check(system_told.call("Could not save overlay.") == 2, "a failure told again is in System again")
	app.contexts.ui.tell("The overlay file changed on disk. ".repeat(10))
	await process_frame
	await process_frame
	var line: ActionNotice = hud.notice()
	check(line.position.x >= 0.0 and line.position.x + line.size.x <= line.get_viewport_rect().size.x,
		"long words wrap inside the screen: %s" % line.get_rect())
	texts_name_entries_that_exist(registry, "res://src")
	var page_entry: MenuRegistry.Entry = registry.find(&"help.map_requests")
	check(page_entry != null and page_entry.path == SettingsWindow.PATH + "/" + SettingsWindow.DATA and page_entry.label == MapRequestsPage.MENU_WORDS,
		"How map requests work… is in Settings › Profiles & Data")
	registry.run(&"help.map_requests")
	var page: MapRequestsPage = app.main_menu.map_requests if app.main_menu != null else null
	check(page != null and page.is_inside_tree() and page.dialog_text.contains("#createticket") and page.dialog_text.contains("Data collection program")
		and page.dialog_text.contains("outbox") and page.dialog_text.contains("picture"), "and opens the map requests page, which explains them")
	if page != null:
		page.hide()
	check(registry.find(&"view.grid") != null and registry.find(&"developer.grid") == null and not registry.developer,
		"the room grid is in the player's menu, not the Developer's")
	check(registry.find(&"view.grid").key == "#window grid", "its command is `#window grid`")
	check(runs(registry, &"view.grid", func() -> void: hud.menu.grid_button.pressed.emit()), "the grid icon is Room grid")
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
	hud.system.refresh()
	for group: Array in SideColumn.GROUPS:
		for pair: Array in group:
			var tool: Button = hud.toolbox.button_of(pair[1])
			check(registry.find(pair[1]) != null and tool != null and tool.icon != null and tool.tooltip_text.begins_with(str(pair[0])),
				"Toolbox %s has its menu entry, icon and name even when disabled" % pair[0])
	var war: Button = hud.toolbox.button_of(&"game.war")
	check(war != null and war.tooltip_text == "War (War of the Ring, Warlords, Conquerors, Explorers)", "War has its button in the column of tools")
	var group_opener: Button = hud.toolbox.button_of(&"toolbox.group")
	check(group_opener != null, "Group has its button in the column of tools")
	if group_opener != null:
		var comms: Button = hud.toolbox.button_of(&"game.comms")
		check(group_opener.get_parent() == comms.get_parent() and group_opener.get_index() == comms.get_index() + 1
			and hud.group.find_children("*", "Button", false, false).is_empty(),
			"right after Comms, and no button by the player's cards")
		var group_open: bool = hud.menu.windows.is_open("group")
		group_opener.pressed.emit()
		check(hud.menu.windows.is_open("group") != group_open, "the Group button opens or closes the Group window")
		group_opener.pressed.emit()
		check(hud.menu.windows.is_open("group") == group_open, "and a second press puts it back")
	var column: MenuRegistry.Entry = registry.find(&"view.toolbox")
	check(hud.toolbox.visible and column.is_ticked(), "the toolbox column starts shown and ticked")
	registry.run(&"view.toolbox")
	check(not hud.toolbox.visible and not column.is_ticked() and hud.strip_reserve() == 0.0
		and not bool(app.settings.saved().get("toolbox", true)), "Toolbox column hides it, unticked, and that is kept")
	registry.run(&"view.toolbox")
	check(hud.toolbox.visible and column.is_ticked() and hud.strip_reserve() > 0.0
		and bool(app.settings.saved().get("toolbox", false)), "a second time shows it, ticked, and that is kept")
	registry.run(&"view.toolbox")
	var hidden_settings: Dictionary = hud.settings()
	hud.set_toolbox_shown(true)
	hud.restore_settings(hidden_settings)
	check(not hud.toolbox.visible and hud.toolbox_hidden, "restoring the saved settings hides the toolbox")
	hud.set_toolbox_shown(true)
	check(hud.toolbox.visible and hud.strip_reserve() > 0.0, "and shows again")
	var reached: Array[StringName] = []
	for pair: Array in SystemButtons.ENTRIES:
		reached.append(pair[1])
	reached.append_array(SystemButtons.MORE)
	for entry: MenuRegistry.Entry in registry.entries("Character"):
		if entry.kind != MenuRegistry.Kind.SEPARATOR:
			check(entry.id in reached, "Character › %s is on a system button or under …" % entry.label)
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

func texts_name_entries_that_exist(registry: MenuRegistry, folder: String) -> void:
	for inner: String in DirAccess.get_directories_at(folder):
		texts_name_entries_that_exist(registry, folder.path_join(inner))
	var quoted := RegEx.create_from_string("\"[^\"]*Game [›>] [^\"]*\"")
	var named := RegEx.create_from_string("Game [›>] ")
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() != "gd":
			continue
		for line: String in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for found: RegExMatch in quoted.search_all(line):
				for part: RegExMatch in named.search_all(found.get_string()):
					var rest: String = found.get_string().substr(part.get_end())
					check(registry.entries("Game").any(func(entry: MenuRegistry.Entry) -> bool:
						return not entry.label.is_empty() and rest.begins_with(entry.label.trim_suffix("…"))),
						"%s names a Game menu entry that exists: %s" % [file, found.get_string()])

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

func transcript_checks(registry: MenuRegistry) -> void:
	var filter: TranscriptFilter = app.session_controller.transcript
	var entry: MenuRegistry.Entry = registry.find(&"view.transcript_descriptions")
	check(entry != null and entry.kind == MenuRegistry.Kind.CHECK and not entry.is_ticked() and not filter.shown,
		"Room descriptions in the transcript is a check, unticked as shipped")
	check(app.settings.saved(Settings.CHARACTER).get("transcript_descriptions") == false, "and the settings say so")
	check(entry.key.is_empty(), "it has no command")
	check(registry.run(&"view.transcript_descriptions") and filter.shown, "choosing it shows the descriptions")
	check(entry.is_ticked() and app.settings.saved(Settings.CHARACTER).get("transcript_descriptions") == true, "ticked, and kept in the settings")
	app.settings.restore_one(&"transcript", {})
	check(not filter.shown, "a settings file without the key leaves them out")
	app.settings.restore_one(&"transcript", {"transcript_descriptions": true})
	check(filter.shown, "one that says shown shows them")
	app.settings.restore_one(&"transcript", {})
	var boards: MenuRegistry.Entry = registry.find(&"view.transcript_boards")
	check(boards != null and boards.kind == MenuRegistry.Kind.CHECK and not boards.is_ticked() and not filter.show_boards
		and app.console.show_boards == false, "Boards and viewed texts in the transcript is a check, unticked as shipped (FEAT.491)")
	check(registry.run(&"view.transcript_boards") and filter.show_boards and app.console.show_boards
		and app.settings.saved(Settings.CHARACTER).get("transcript_boards") == true, "choosing it shows them, kept with the profile")
	app.settings.restore_one(&"transcript", {})
	check(not filter.show_boards and not app.console.show_boards, "a profile without the key leaves them out")
	var stat: MenuRegistry.Entry = registry.find(&"view.transcript_stat")
	check(stat != null and stat.kind == MenuRegistry.Kind.CHECK and stat.is_ticked() and filter.show_stat,
		"Stat in the transcript is a check, ticked as shipped (FEAT.679)")
	check(registry.run(&"view.transcript_stat") and not filter.show_stat
		and app.settings.saved(Settings.CHARACTER).get("transcript_stat") == false, "choosing it leaves stat out, kept with the profile")
	app.settings.restore_one(&"transcript", {})
	check(filter.show_stat, "a profile without the key shows stat")

func index_of(popup: PopupMenu, label: String) -> int:
	for index: int in range(popup.item_count):
		if popup.get_item_text(index).split("   [")[0] == label:
			return index
	return -1

func developer_checks(menu: EdgeMenu, registry: MenuRegistry, keys: InputBindings) -> void:
	check(not keys.developer, "the developer's keys are dead while the developer options are off")
	check(registry.run(MenuRegistry.DEVELOPER_SWITCH), "%s is chosen" % MenuRegistry.DEVELOPER_PLACE)
	await settle(3)
	check(registry.developer and keys.developer, "and the developer's keys answer")
	check(index_of(menu.popup_of("Game"), "Developer") < 0, "the game menu has no Developer submenu with the options on")
	check(registry.find(MenuRegistry.DEVELOPER_SWITCH).is_ticked(), "ticked")
	check(bool(app.settings.saved().get("developer", false)), "and kept in the settings")
	await press(KEY_B, true, true)
	check(app.mob_panel.visible, "Ctrl+Shift+B opens the mob panel")
	await press(KEY_B, true, true)
	check(not app.mob_panel.visible, "and closes it")
	registry.run(MenuRegistry.DEVELOPER_SWITCH)
	check(not registry.find(&"game.player_scripts").is_ticked(), "Player scripts are off as shipped")
	registry.run(&"game.player_scripts")
	check(app.commands.scripts.allowed and bool(app.settings.saved().get("player_scripts", false)), "chosen, they are on and kept in the settings")
	registry.run(&"game.player_scripts")
	check(not bool(app.settings.saved().get("player_scripts", true)), "and off again")
	await settle(3)
	check(not registry.developer and not keys.developer, "unticked, the keys are dead again")
	await press(KEY_B, true, true)
	check(not app.mob_panel.visible, "Ctrl+Shift+B does nothing then")

func rows_shown(settings: SettingsWindow) -> Array[StringName]:
	var shown: Array[StringName] = []
	for id: StringName in settings.controls:
		if settings.controls[id].is_visible_in_tree():
			shown.append(id)
	return shown

func headings_shown(settings: SettingsWindow) -> PackedStringArray:
	var shown: PackedStringArray = []
	for label: Node in settings.tabs.get_current_tab_control().find_children("Words", "Label", true, false):
		if label.get_parent().name.begins_with("GroupHeading"):
			shown.append((label as Label).text)
	return shown

func developer_page_checks(registry: MenuRegistry) -> void:
	var settings: SettingsWindow = app.main_menu.settings
	check(SettingsWindow.TABS[-1] == SettingsWindow.DEVELOPER and settings.rail.get_child(-1) == settings.rail_buttons[SettingsWindow.DEVELOPER],
		"Developer is the last entry in the list on the left")
	check(settings.rail.get_child(-2).name == "DeveloperApart", "a line keeps it apart from the group above")
	settings.open(SettingsWindow.DEVELOPER)
	settings.close()
	settings.open()
	await settle(1)
	check(settings.current() == SettingsWindow.INTERFACE, "with the options off, Settings without a page named does not open on Developer")
	var page: String = SettingsWindow.PATH + "/" + SettingsWindow.DEVELOPER
	var ticked: Array[bool] = [false]
	var heading: MenuRegistry.Entry = registry.add_separator(page, 800, "A feature's group")
	registry.add_check(&"test.feature_row", page, "A feature's row", func() -> void: ticked[0] = not ticked[0], func() -> bool: return ticked[0], 810)
	settings.open(SettingsWindow.DEVELOPER)
	await settle(1)
	check(rows_shown(settings) == [MenuRegistry.DEVELOPER_SWITCH] and headings_shown(settings).is_empty(),
		"with the options off the page holds the switch alone: %s" % [rows_shown(settings)])
	check(settings.row_notes[MenuRegistry.DEVELOPER_SWITCH].is_visible_in_tree(), "and the line that says what it opens")
	(settings.controls[MenuRegistry.DEVELOPER_SWITCH] as CheckBox).button_pressed = true
	await settle(3)
	var shown: Array[StringName] = rows_shown(settings)
	check(registry.developer and shown[0] == MenuRegistry.DEVELOPER_SWITCH, "ticked on the page, the switch stays its first row")
	for line: String in DEVELOPER_TREE:
		check(registry.id_at(line) in shown, "%s has its row on the page" % line)
	check(&"test.feature_row" in shown and "A FEATURE'S GROUP" in headings_shown(settings),
		"a feature's group and row registered under the page's path show there: %s" % [headings_shown(settings)])
	var row: CheckBox = settings.controls[&"test.feature_row"] as CheckBox
	row.button_pressed = true
	check(ticked[0] and row.button_pressed, "and the row does what the feature says")
	settings.run(&"sky.time.noon")
	var hours: OptionButton = settings.controls[&"sky.time.noon"] as OptionButton
	var moons: OptionButton = settings.controls[&"sky.moon.full_moon"] as OptionButton
	check(hours.text == "Noon" and moons.selected == -1, "a chosen hour is shown, and no moon is claimed: %s, %d" % [hours.text, moons.selected])
	settings.run(&"sky.follow")
	check(hours.text == SkyPreview.AS_MUME and moons.text == SkyPreview.AS_MUME, "following the game, both lists say so")
	settings.close()
	settings.open()
	check(settings.current() == SettingsWindow.DEVELOPER, "with the options on, Settings opens again on the page left")
	var clock: WorldClock = app.world_clock
	var weather: WeatherState = app.weather
	var ground: GroundCover = app.ground_cover
	settings.run(&"sky.time.noon")
	settings.run(&"sky.weather.storm")
	settings.run(&"sky.ground.frost")
	check(clock.previewing() and weather.previewing() and ground.previewing(), "an hour, a sky and a ground chosen on the page are previewed")
	(settings.controls[MenuRegistry.DEVELOPER_SWITCH] as CheckBox).button_pressed = false
	await settle(3)
	check(rows_shown(settings) == [MenuRegistry.DEVELOPER_SWITCH] and headings_shown(settings).is_empty(),
		"unticked, everything but the switch is gone again: %s" % [rows_shown(settings)])
	check(not clock.previewing() and not weather.previewing() and not ground.previewing(), "and the previews chosen there end with it")
	registry.remove(&"test.feature_row")
	registry.remove(heading.id)
	settings.open(SettingsWindow.INTERFACE)
	settings.close()

func help_checks(registry: MenuRegistry, _keys: InputBindings) -> void:
	var settings: SettingsWindow = app.main_menu.settings
	settings.close()
	await settle(1)
	check(registry.run(&"help.keys") and settings.visible and settings.current() == SettingsWindow.BINDINGS,
		"Game › Keys and mouse… opens Settings on the Keymap & Bindings tab")
	var page: BindingsPage = app.commands.bindings_page
	await settle(1)
	check(page.shell.list.is_visible_in_tree() and page.keyboard_button.is_visible_in_tree(),
		"Keymap & Bindings shows the bindings list and Visual keymap button")
	for action: String in ["#edit clear", "#camera orbit", "#camera zoom-in"]:
		check(page.shown.any(func(row: Array) -> bool: return row[2] == action), "the editor lists " + action)
	settings.open(SettingsWindow.FILES)
	await settle(1)
	var files_page: RulesFilesPage = app.commands.files_page
	var reload_btn: Button = files_page.find_child("RulesReload", true, false) as Button
	check(reload_btn != null and reload_btn.is_visible_in_tree(), "Files & Setup offers Reload")
	var ai_setup: Button = files_page.find_child("AiSetup", true, false) as Button
	check(ai_setup != null and ai_setup.is_visible_in_tree(), "Files & Setup opens AI Setup & Convert…")
	settings.open(SettingsWindow.ALIASES)
	await settle(1)
	check(app.commands.aliases_page.shell.list.is_visible_in_tree(), "Aliases shows its list")
	settings.open(SettingsWindow.BINDINGS)
	await settle(1)
	settings.close()
