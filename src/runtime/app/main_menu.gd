class_name MainMenu
extends RefCounted

# The explorer's (src/runtime/app/map_explorer.gd) menus and settings and what goes with them: the entries (build_menu(),
# through the menu registry), the Settings window, the key table loaded from the settings (load_keys()), the
# Developer switch and full screen, the command line's completion words, the exits' entries, and the room search
# with its results and Go. Since FEAT.59 there is no menu bar (EdgeMenu is the corner game menu). Moved out of the explorer as it was (docs/current/architecture.md, "Split files"). The menu is built once and
# changes for other reasons than the key routing (src/runtime/app/input_controller.gd); what an item does belongs to whoever
# owns it -- the camera, the overlay, the session -- and is reached through the explorer.

## The collector's submenu of the game menu (build_collector_entries()).
const COLLECTOR_MENU: String = "Examine automatically"

## The explorer's ports (Contexts, ARCH.17): the HUD, the console, the map, the profile and the nodes of the room search.
var ports: Contexts
## The peers it calls, set once by ExplorerRoot.wire_controllers().
var session_controller: SessionController
var profiles_controller: ProfilesController
var camera_controller: CameraController
var input_controller: InputController
var commands: CommandRunner
var discovery: DiscoveryController
var document: OverlayDocument
var editor: OverlayEditor
var navigator: Navigator
var mob_panel: MobPanel
## The Settings window (FEAT.59), made here so that the features can give it their pages before the menu is built.
var settings := SettingsWindow.new()
## Its Graphics tab.
var graphics: GraphicsDialog
## The guide's page on map requests (FEAT.463), made when first opened.
var map_requests: MapRequestsPage = null

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## Lets go of the peers, which hold the ports that hold the lifecycle that holds this (a cycle otherwise).
func release() -> void:
	session_controller = null
	profiles_controller = null
	camera_controller = null
	input_controller = null
	if commands != null:
		commands.open_keys = Callable()
	commands = null
	discovery = null
	document = null
	editor = null
	navigator = null
	mob_panel = null

## The room's exits as the minimap's Go through lists them, [label, Callable] pairs: kept here, and asked for
## each time the menu opens (MenuRegistry.add_provider()).
var exit_entries: Array[Array] = []
## The key preset's name (a shipped bind file, InputBindings.PRESETS), as the user settings gave it (load_keys()).
var key_preset: String = "indemma"
## The character MUME last named (keys_follow()), "" when the played profile's keys stand; and what
## was last said of the layers, so that it is said once.
var _keys_seen: String = ""
var _keys_said: String = ""

func find_rooms() -> void:
	ports.ui.results.clear()
	if ports.map.catalogue() == null or ports.map.loading(): return
	var query: String = ports.ui.search.text.strip_edges()
	var exact: String = navigator.resolve_reference(query)
	if not exact.is_empty(): add_search_result(exact)
	if query.length() >= 2 and ports.map.catalogue().layout != null:
		# The places by name or nickname (FEAT.83, SpaceNames: "vellum"), a hand's naming first: each goes to the room its
		# main way leads into, else its first room.
		var layout: MapLayout = ports.map.catalogue().layout
		for space: StringName in SpaceNames.find(layout, query, true).slice(0, 10):
			var room: String = str(layout.front_way(space).get("to", ""))
			var members: Array[String] = SpaceNesting.members_of(layout, space)
			if not room in members:
				room = members[0] if not members.is_empty() else ""
			if not room.is_empty() and ports.map.catalogue().mapped(room):
				ports.ui.results.add_item("%s (place)%s" % [SpaceNames.label(layout, space), zone_words(room)])
				ports.ui.results.set_item_metadata(ports.ui.results.item_count - 1, room)
	if query.length() >= 2:
		# FEAT.437 ("exact hits first"): a name that is the query, then one that begins with it, then one that holds it.
		var lower: String = query.to_lower()
		var found: Array[Array] = []
		for id: String in ports.map.catalogue().rooms:
			var named: String = str(ports.map.catalogue().rooms[id]["name"]).to_lower()
			if id != exact and lower in named:
				found.append([search_rank(named, lower), named, id])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else str(a[1]) < str(b[1]))
		for hit: Array in found:
			add_search_result(str(hit[2]))
			if ports.ui.results.item_count >= 50: break
	# Show moves the view, never the character (navigator.request_room(): nothing is sent to MUME).
	ports.ui.tell("%d matches (up to 50). Pick one and Show: the view goes there, your character stays." % ports.ui.results.item_count)
	ports.ui.update_status()

func add_search_result(id: String) -> void:
	if not ports.map.catalogue().mapped(id):
		return
	# The room's zone tells rooms of one name apart; the map's number only with the Developer menu on (FIX.454).
	var developer: bool = ports.ui.hud != null and ports.ui.hud.menu != null and ports.ui.hud.menu.registry.developer
	ports.ui.results.add_item(str(ports.map.catalogue().rooms[id]["name"]) + zone_words(id) + (" · " + id if developer else ""))
	ports.ui.results.set_item_metadata(ports.ui.results.item_count - 1, id)

## Where a room named `named` stands among the search's hits for `query` (both lower case): 0 the name is the query, 1 it
## begins with it, 2 it holds it.
static func search_rank(named: String, query: String) -> int:
	return 0 if named == query else 1 if named.begins_with(query) else 2

## " · Bree": the zone of room `id` for a search result, "" where the map names none.
func zone_words(id: String) -> String:
	var zone: String = str(ports.map.catalogue().field(id, "area")).strip_edges()
	return "" if zone.is_empty() else " · " + zone

func go_to_result() -> void:
	if ports.ui.results.selected >= 0:
		navigator.request_room(str(ports.ui.results.get_item_metadata(ports.ui.results.selected)), true)
		ports.ui.search.release_focus()
		ports.ui.results.release_focus()
		commands.prompt.cancel()

## Find a room… (the minimap's magnifier, its right-click menu): the prompt field in its search mode (PromptField).
func focus_search() -> void:
	commands.prompt.ask_search()

## The entries of the game (MenuRegistry; docs/current/hud-and-input.md, "Menus and the menu registry" has the tree), registered where the features
## register theirs. Since FEAT.59 (the user, 2026-10-17) there is no menu bar: the top-level path names where an entry
## is shown -- the corner game menu (Game), the Settings window's tabs (Settings/<tab>), the minimap's right-click menu
## (Minimap/<section>), the system buttons (Character), single controls (HUD) and the Developer submenu.
func build_menu() -> void:
	var menu: EdgeMenu = ports.ui.hud.menu
	var entries: MenuRegistry = menu.registry
	# Game: the corner game menu. Log off… is the log-off controller's (30).
	entries.add(&"game.settings", "Game", "Settings…", func() -> void: open_settings(""), 10)
	# The keys and the mouse are the Settings window's Keys and aliases tab (FIX.469, decided by Fable, 2026-11-12).
	entries.add(&"help.keys", "Game", "Keys and mouse…", func() -> void: open_settings(SettingsWindow.KEYS), 20)
	entries.add_separator("Game", 80)
	entries.add(&"game.quit", "Game", "Exit client", func() -> void: editor.confirm_discard(func() -> void: ports.ui.viewport().get_tree().quit(), "quit"), 90)
	build_collector_entries(entries)
	# HUD: one control each. The link mark toggles the link, the Account button opens the characters, the avatar the
	# profile editor.
	entries.add_check(&"game.link", "HUD", "MMapper link", session_controller.toggle_link, func() -> bool: return ports.session.link.state != "disconnected", 10)
	entries.add(&"game.characters", "HUD", "Characters…", func() -> void: ports.ui.account_screen().reopen(), 20)
	entries.add(&"game.profile", "HUD", "Profile…", profiles_controller.open_profiles, 21)
	# The report flag over the minimap (FEAT.463): what is wrong here, then `#createticket` (CommandRunner.ask_ticket()).
	entries.add(&"project.report", "HUD", "Report a map problem…", commands.ask_ticket, 30)
	# How map requests work (FEAT.463): the guide's page, beside Data collection program… (FindsShare's, 30).
	entries.add(&"help.map_requests", "Game", MapRequestsPage.MENU_WORDS, open_map_requests, 31)
	build_settings_entries(entries)
	# Minimap: its right-click menu's sections. View: the camera presets, which stay bindable actions; Map: finding a
	# room, going through an exit, what of the map is shown.
	entries.add(&"view.room", "Minimap/View", "High view", camera_controller.focus_room, 50, "#view high")
	entries.add(&"view.third", "Minimap/View", "Third person", camera_controller.third_person, 50, "#view third")
	entries.add(&"view.nearby", "Minimap/View", "Nearby view", camera_controller.nearby_view, 51)
	entries.add(&"view.whole", "Minimap/View", "Whole map", camera_controller.overview, 52)
	entries.add(&"view.face_north", "Minimap/View", "Face north", camera_controller.face_north, 53)
	entries.add(&"map.find", "Minimap/Map", "Find a room…", focus_search, 10)
	# The room's exits, asked for each time the menu opens.
	entries.add_provider(&"map.exits", "Minimap/Map", "Go through", func() -> Array: return exit_entries, 20)
	# Discovery mode stays here as well as in Settings > Discovery, whose options (FEAT.9) took the hidden doors' switch.
	entries.add_check(&"map.discovery", "Minimap/Map", "Discovery mode", discovery.toggle_discovery, discovery.discovery_enabled, 40)
	# Developer: the author's and the tester's, a submenu of the game menu while Developer is on.
	entries.add_check(&"developer.editor", "Developer", "Edit the overlay", document.toggle_editor, func() -> bool: return editor.enabled, 10, "#dev editor")
	entries.add_submenu("Developer", "Overlay", 20)
	entries.add(&"developer.overlay.load", "Developer/Overlay", "Load overlay…", func() -> void: ports.ui.overlay_picker.popup_centered_ratio(0.7), 10)
	entries.add(&"developer.overlay.save", "Developer/Overlay", "Save overlay as…", func() -> void: ports.ui.save_picker.popup_centered_ratio(0.7), 20)
	entries.add(&"developer.overlay.default", "Developer/Overlay", "Default overlay", func() -> void:
		editor.confirm_discard(document.reset_overlay, "go back to the default overlay"), 30)
	entries.add_separator("Developer/Overlay", 40)
	entries.add(&"developer.overlay.environment", "Developer/Overlay", "Indoor / outdoor", document.cycle_environment, 50)
	entries.add(&"developer.overlay.keep", "Developer/Overlay", "Keep room props", document.keep_room_props, 70)
	entries.add(&"developer.overlay.report", "Developer/Overlay", "Props in this room…", document.show_props_report, 80)
	SkyPreview.build(menu, ports.session.readers.world_clock, ports.session.readers.weather, ports.ui.lighting, ports.ui.ground_cover)
	entries.add_separator("Developer", 300)
	entries.add_check(&"developer.mobs", "Developer", "Mobs", mob_panel.toggle, func() -> bool: return mob_panel.visible, 320, "#dev mobs")
	# Save the mob database left the menu (FEAT.386, ADR 0165): the database saves itself, the mob panel has "Save database",
	# and #savemobs stays a command.
	entries.add_check(&"developer.doors_block", "Developer", "Offline doors stop steps", func() -> void: navigator.doors_block = not navigator.doors_block,
		func() -> bool: return navigator.doors_block, 350)
	entries.add_separator("Developer", 890)
	build_places(menu)
	# An open drop-down is a window of its own and takes the keys; the movement pad still plays.
	menu.popup_key.connect(input_controller.popup_input)
	ports.ui.console.completion_words = completion_words
	# The developer's keys answer only while Developer is on.
	ports.ui.hud.bindings.developer = entries.developer
	# Developer words (FIX.454): the Graphics notes' technical tails follow the mode (the cards ask the registry).
	graphics.set_developer(entries.developer)
	entries.developer_changed.connect(func(on: bool) -> void:
		ports.ui.hud.bindings.developer = on
		graphics.set_developer(on)
		# The map editor is a developer's (FEAT.77): its panel and pointer go with the mode.
		if not on and editor.enabled:
			editor.toggle())
	# Space held and a room clicked on the minimap: escape towards it, as on the map.
	ports.ui.hud.minimap.take_presses = func() -> bool: return input_controller.flee_held()
	ports.ui.hud.minimap.room_pressed.connect(input_controller.escape_towards)
	# The followers' orders ask here for the room's door: Open and Close stand on the order row only in a room with one
	# (OrderBar.door). `$door` is the player's own variable now (a click on a door, #var), shown on the variables line.
	ports.ui.hud.orders.door = input_controller.door_word
	ports.ui.hud.variables.door_var = func() -> String: return str(commands.engine.vars.get("door", ""))

## Settings > Discovery (FEAT.9; the user, 2026-10-17): the profile's Discovery mode, the master switch (also the
## minimap's Map > Discovery mode), and the options that depend on it, greyed while it is off (DiscoveryOptions).
func build_discovery_entries(entries: MenuRegistry) -> void:
	var tab: String = SettingsWindow.PATH + "/" + SettingsWindow.DISCOVERY
	var on: Callable = discovery.discovery_enabled
	# Laid out as the dialogs review page 6 asks (FEAT.432): the master switch first with its outcome, its options with
	# why they are greyed, and the signs that are not Discovery's in a section of their own.
	const OFF: String = "Needs Discovery mode on."
	entries.add_separator(tab, 5, "Discovery")
	entries.add_check(&"discovery.mode", tab, "Discovery mode", discovery.toggle_discovery, on, 10) \
		.noted("Hides every place, way and sign you have not found yet.")
	entries.add_check(&"discovery.deathtraps", tab, DiscoveryOptions.LABELS[DiscoveryOptions.DEATHTRAPS],
		func() -> void: discovery.toggle_option(DiscoveryOptions.DEATHTRAPS),
		func() -> bool: return TypedRead.flag_of(discovery.options()[DiscoveryOptions.DEATHTRAPS]), 20).when(on, OFF)
	var minimap: MenuRegistry.Entry = entries.add_submenu(tab, DiscoveryOptions.LABELS[DiscoveryOptions.MINIMAP], 30)
	minimap.when(on, OFF)
	for index: int in DiscoveryOptions.MINIMAP_MODES.size():
		var mode: String = DiscoveryOptions.MINIMAP_MODES[index]
		entries.add_radio(StringName("discovery.minimap." + mode), minimap.child_path(), DiscoveryOptions.MINIMAP_NAMES[index],
			func() -> void: discovery.set_option(DiscoveryOptions.MINIMAP, mode),
			func() -> bool: return str(discovery.options()[DiscoveryOptions.MINIMAP]) == mode, index).when(on)
	entries.add_check(&"discovery.secrets_early", tab, DiscoveryOptions.LABELS[DiscoveryOptions.SECRETS_EARLY],
		func() -> void: discovery.toggle_option(DiscoveryOptions.SECRETS_EARLY),
		func() -> bool: return TypedRead.flag_of(discovery.options()[DiscoveryOptions.SECRETS_EARLY]), 40).when(on, OFF)
	var door_names: MenuRegistry.Entry = entries.add_submenu(tab, DiscoveryOptions.LABELS[DiscoveryOptions.DOOR_NAMES], 45)
	door_names.when(on, OFF)
	for index: int in DiscoveryOptions.DOOR_NAMES_MODES.size():
		var choice: String = DiscoveryOptions.DOOR_NAMES_MODES[index]
		entries.add_radio(StringName("discovery.door_names." + choice), door_names.child_path(), DiscoveryOptions.DOOR_NAMES_NAMES[index],
			func() -> void: discovery.set_option(DiscoveryOptions.DOOR_NAMES, choice),
			func() -> bool: return str(discovery.options()[DiscoveryOptions.DOOR_NAMES]) == choice, index).when(on)
	entries.add_check(&"discovery.signs_early", tab, DiscoveryOptions.LABELS[DiscoveryOptions.SIGNS_EARLY],
		func() -> void: discovery.toggle_option(DiscoveryOptions.SIGNS_EARLY),
		func() -> bool: return TypedRead.flag_of(discovery.options()[DiscoveryOptions.SIGNS_EARLY]), 50).when(on, OFF)
	# Not Discovery's: shown with the mode on or off (the user, 2026-10-29: "not needed always", off).
	entries.add_separator(tab, 55, "Signs")
	entries.add_check(&"discovery.portal_signs", tab, DiscoveryOptions.LABELS[DiscoveryOptions.PORTAL_SIGNS],
		func() -> void: discovery.toggle_option(DiscoveryOptions.PORTAL_SIGNS),
		func() -> bool: return TypedRead.flag_of(discovery.options()[DiscoveryOptions.PORTAL_SIGNS]), 60)

## The Interface tab's column of the words over the world in third person (FEAT.316).
const LABELS_HEAD: String = "Labels in third person"

## The collector's mode and switches (FEAT.462; the user, 2026-12-02: "the mode should be selectable: Disabled,
## Developer, Careful" and "Players should be able to turn it on and off each"): a submenu of the game menu, for every
## player (it was Developer › Collect descriptions), and the pill at the top that shows the mode. Both only read and set
## the collector, the mode's one owner.
func build_collector_entries(entries: MenuRegistry) -> void:
	var collector: Collector = ports.session.collector
	var path: String = "Game/" + COLLECTOR_MENU
	entries.add_submenu("Game", COLLECTOR_MENU, 25)
	for index: int in Collector.MODES.size():
		var chosen: String = Collector.MODES[index]
		entries.add_radio(StringName("game.collect." + chosen), path, Collector.MODE_NAMES[chosen],
			func() -> void: collector.set_mode(chosen), func() -> bool: return collector.mode == chosen, 10 + index)
	entries.add_separator(path, 20)
	for index: int in Collector.KINDS.size():
		var kind: String = Collector.KINDS[index]
		entries.add_check(StringName("game.collect." + kind), path, Collector.KIND_NAMES[kind],
			func() -> void: collector.set_kind(kind, not collector.kind_on(kind)), func() -> bool: return collector.kind_on(kind), 30 + index)
	CollectorPill.attach(ports.ui.hud, collector)

const SPELL_EFFECTS_MENU: String = "Spell effects"

## The Settings window's rows (SettingsWindow; FEAT.59 decision 2), and the entries that open its tabs. Lightning
## flashes and Ground mist (Comfort) are SkyPreview's, Spiders as ladybirds (Comfort) is here, Capture and the session logs (Data and logs) LiveCapture's, the
## Log and Transcript tab the Log & Transcript settings (SessionController).
func build_settings_entries(entries: MenuRegistry) -> void:
	# The tabs in the window's order, whoever registered into one first.
	for index: int in SettingsWindow.TABS.size():
		var tab: MenuRegistry.Entry = entries.add_submenu(SettingsWindow.PATH, SettingsWindow.TABS[index], 100 + index)
		tab.order = 100 + index
	entries.add(&"game.graphics", SettingsWindow.PATH, SettingsWindow.GRAPHICS, func() -> void: open_settings(SettingsWindow.GRAPHICS), 10)
	entries.add(&"game.log_settings", SettingsWindow.PATH, SettingsWindow.LOG, func() -> void: open_settings(SettingsWindow.LOG), 40)
	build_discovery_entries(entries)
	# How spell effects are drawn (FxPlayer, FEAT.520), beside the lightning flashes: full, reduced or off.
	var effects_menu: String = SettingsWindow.PATH + "/" + SettingsWindow.COMFORT + "/" + SPELL_EFFECTS_MENU
	entries.add_submenu(SettingsWindow.PATH + "/" + SettingsWindow.COMFORT, SPELL_EFFECTS_MENU, 15)
	for entry: Array in [["Spell effects", "full"], ["Reduced spell effects", "reduced"], ["No spell effects", "off"]]:
		var chosen: String = entry[1]
		entries.add_radio(StringName("game.spell_effects." + chosen), effects_menu, entry[0],
			func() -> void:
				if ports.ui.combat != null:
					ports.ui.combat.fx.set_mode(chosen),
			func() -> bool: return ports.ui.combat != null and ports.ui.combat.fx.mode == chosen)
	# Spiders drawn as ladybirds, their webs as vines and mist (SpiderComfort, FEAT.10): each profile's own, off as shipped.
	entries.add_check(&"game.spiders_as_ladybirds", SettingsWindow.PATH + "/" + SettingsWindow.COMFORT, SpiderComfort.LABEL,
		profiles_controller.toggle_spiders_as_ladybirds, func() -> bool: return SpiderComfort.ladybirds, 30)
	var interface: String = SettingsWindow.PATH + "/" + SettingsWindow.INTERFACE
	# By the player's task (FEAT.432, the dialogs review page 6): Layout (what stands where), Readability (how it reads),
	# View (the camera), then the labels over the world.
	entries.add_separator(interface, 0, "Layout")
	# The HUD's palette (docs/specs/hud-v1.md §3): the presets, the default first, and the reset of the user's own
	# token overrides. The choice is kept in the HUD's section of the user settings (Hud.settings()).
	entries.add_submenu(interface, "HUD palette", 32)
	var order: int = 0
	for preset: StringName in UiTheme.names():
		var which: StringName = preset
		entries.add_radio(StringName("game.palette." + String(which)), interface + "/HUD palette", UiTheme.label(which),
			func() -> void:
				ports.ui.hud.palette.set_preset(which)
				ports.ui.remember_settings(),
			func() -> bool: return ports.ui.hud.palette.preset == which, order)
		order += 1
	entries.add(&"game.palette.reset", interface + "/HUD palette", "Reset palette", func() -> void:
		ports.ui.hud.palette.reset()
		ports.ui.remember_settings(), 50)
	# The HUD's panels (Hud.set_panels_shown()): the log, the twelve cells, the figures, the system strip; ticked as
	# shipped, the one way to hide them all and show them again.
	entries.add_check(&"view.hud_panels", interface, "HUD panels", func() -> void:
		ports.ui.hud.set_panels_shown(not ports.ui.hud.panels_shown)
		ports.ui.remember_settings(),
		func() -> bool: return ports.ui.hud.panels_shown, 20)
	# The quick actions as a strip (QuickStrip): ticked as shipped, and no key.
	entries.add_check(&"view.quick_actions", interface, "Quick actions", func() -> void:
		ports.ui.hud.set_quick_actions_shown(not ports.ui.hud.quick_actions_shown())
		ports.ui.remember_settings(),
		func() -> bool: return ports.ui.hud.quick_actions_shown(), 21)
	entries.add_check(&"view.group_frames", interface, "Group frames", func() -> void: ports.ui.hud.set_group_shown(not ports.ui.hud.group_shown),
		func() -> bool: return ports.ui.hud.group_shown, 22)
	entries.add_check(&"view.room_description", interface, "Room description", func() -> void:
		ports.ui.hud.info.set_description_shown(not ports.ui.hud.info.description_shown())
		ports.ui.remember_settings(),
		func() -> bool: return ports.ui.hud.info.description_shown(), 23)
	# How long Alt is held before the keys and notes of the HUD's controls show (KeyHints).
	entries.add_separator(interface, 30, "Readability")
	entries.add_submenu(interface, "Key hints", 31)
	for hold: float in KeyHints.HOLDS:
		entries.add_radio(StringName("game.hints.%s" % KeyHints.hold_name(hold).to_lower().replace(" ", "_")), interface + "/Key hints",
			KeyHints.hold_name(hold), func() -> void:
				ports.ui.hud.hints.hold_seconds = hold
				ports.ui.remember_settings(),
			func() -> bool: return is_equal_approx(ports.ui.hud.hints.hold_seconds, hold))
	# The interface's one scale (UiScale, ADR 0225): Auto grows half as fast as the window; a step is held to the window.
	entries.add_submenu(interface, "UI scale", 32)
	for setting: StringName in UiScale.SETTINGS:
		entries.add_radio(StringName("view.ui_scale.%s" % setting), interface + "/UI scale", UiScale.setting_name(setting),
			func() -> void:
				UiScale.apply(ports.ui.viewport().get_tree().root, setting)
				ports.ui.remember_settings(),
			func() -> bool: return UiScale.setting_of(ports.ui.viewport().get_tree().root) == setting)
	# The views: what is looked at, and how. The camera presets are the minimap's (Minimap/View).
	entries.add_separator(interface, 40, "View")
	entries.add_check(&"view.large_map", interface, "Large map", camera_controller.toggle_large_map, func() -> bool: return ports.ui.hud.map_large, 24, "#window map")
	# The view modes (FEAT.291): V goes round them; each is ticked while shown.
	entries.add_check(&"view.high", interface, "High view", camera_controller.focus_room,
		func() -> bool: return ports.body.view_mode() == CameraController.HIGH_VIEW, 51, "#view high")
	entries.add_check(&"view.third_person", interface, "Third person", camera_controller.third_person,
		func() -> bool: return ports.body.view_mode() == CameraController.THIRD_PERSON, 51, "#view third")
	entries.add_check(&"view.first_person", interface, "First person", camera_controller.first_person_view, func() -> bool: return ports.body.first_person(), 51, "#view first")
	# The walking letters in third person (FEAT.292): away from the camera, left, towards it, right; unticked, the compass.
	entries.add_check(&"view.relative_keys", interface, "Letters follow the camera", func() -> void:
		camera_controller.third_keys.on = not camera_controller.third_keys.on
		ports.ui.remember_settings(),
		func() -> bool: return camera_controller.third_keys.on, 51)
	# How far the camera pulls out while walking in third person (FEAT.309): off, gentle or normal.
	for walking: StringName in CameraController.WALK_CAMERA:
		entries.add_radio(StringName("view.walking_camera.%s" % walking), interface + "/Walking camera in third person",
			CameraController.WALK_CAMERA_NAMES[walking], func() -> void:
				camera_controller.walk_camera = walking
				ports.ui.remember_settings(),
			func() -> bool: return camera_controller.walk_camera == walking, 51)
	# The mouse turning the camera in third person (FEAT.307): the pointer held as in first person, Escape frees it.
	entries.add_check(&"view.third_mouse_look", interface, "Mouse turns the camera in third person", func() -> void:
		camera_controller.set_third_mouse_look(not camera_controller.third_mouse_look)
		ports.ui.remember_settings(),
		func() -> bool: return camera_controller.third_mouse_look, 51)
	# The words over the world in third person (FEAT.316, LabelKinds): each kind on or off and its size, at once; how far they show
	# follows the dial and the zoom (DistanceDial.label_reach()).
	# Their own column in the Settings window, headed "Labels in third person" (FEAT.367: the long names made the View
	# column scroll sideways); each row there drops the heading from its name (SettingsWindow.group_row()).
	entries.add_separator(interface, 900, LABELS_HEAD)
	for kind: StringName in LabelKinds.ORDER:
		var group: String = interface + "/" + LABELS_HEAD + ": " + LabelKinds.NAMES[kind]
		entries.add_submenu(interface, LABELS_HEAD + ": " + LabelKinds.NAMES[kind], 901 + LabelKinds.ORDER.find(kind))
		entries.add_check(StringName("view.labels.%s" % kind), group, "Show", func() -> void:
			LabelKinds.set_on(kind, not LabelKinds.is_on(kind))
			ports.ui.remember_settings(),
			func() -> bool: return LabelKinds.is_on(kind), 51)
		for size: StringName in LabelKinds.SIZES:
			entries.add_radio(StringName("view.labels.%s.%s" % [kind, size]), group, LabelKinds.SIZE_NAMES[size], func() -> void:
				LabelKinds.set_size(kind, size)
				ports.ui.remember_settings(),
				func() -> bool: return LabelKinds.size_name(kind) == size, 52)
	entries.add_check(&"view.large_transcript", interface, "Large transcript", func() -> void: ports.ui.console.set_expanded(not ports.ui.console.expanded),
		func() -> bool: return ports.ui.console.expanded, 25, "#cycle view")
	entries.add_check(&"view.walls", interface, "See-through walls", camera_controller.toggle_walls, func() -> bool: return ports.map.window().transparent_walls, 33)
	# Exit lines (src/runtime/world/exit_lines.gd): shown until unticked, and no key, which is kept for play.
	entries.add_check(&"view.exit_lines", interface, "Exit lines", func() -> void: ports.map.window().exit_lines.toggle(),
		func() -> bool: return ports.map.window().exit_lines.is_shown(), 34)
	# Room grid (the user, 2026-11-27: out of Developer; also an icon over the minimap, EdgeMenu.grid_button): the
	# icon, this item and the room_grid action all run MapWindow.toggle_grid(); the icon asks this entry for its tick.
	# FEAT.385: three modes, off -> full -> soft (only the rooms' cells, fainter); this entry (and the icon, and the key)
	# steps through them, ticked for full and soft; the submenu below picks one. Kept in the user settings ("room_grid", ExplorerRoot.register_settings()).
	entries.add_check(&"view.grid", interface, "Room grid", func() -> void:
		ports.map.window().toggle_grid()
		ports.ui.remember_settings(),
		func() -> bool: return ports.map.window().grid_enabled, 35, "#window grid")
	ports.ui.hud.menu.grid_soft = func() -> bool: return ports.map.window().grid_mode == "soft"
	entries.add_submenu(interface, "Room grid mode", 36)
	for mode: String in MapWindow.GRID_MODES:
		entries.add_radio(StringName("view.grid.%s" % mode), interface + "/Room grid mode", mode.capitalize(), func() -> void:
			ports.map.window().set_grid_mode(mode)
			ports.ui.remember_settings(),
			func() -> bool: return ports.map.window().grid_mode == mode)
	entries.add_check(&"view.orthographic", interface, "Orthographic view", ports.body.rig.toggle_projection,
		func() -> bool: return ports.body.rig.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, 55)
	entries.add_check(&"view.fullscreen", interface, "Full screen", toggle_fullscreen,
		func() -> bool: return ports.ui.viewport().get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN], 26)
	# Frames a second and frame times in the top row (src/runtime/hud/frame_stats.gd): on unless unticked.
	var frame_stats: FrameStats = FrameStats.attach(ports.ui.hud)
	entries.add_check(&"view.frame_stats", interface, "Frame times", frame_stats.toggle, func() -> bool: return frame_stats.visible, 37)
	# Keys and aliases (TODO 9.7): the Settings tab is the editor (FIX.458), which is also the Locked fallback's (Ctrl+Shift+Esc).
	entries.add(&"game.keys", SettingsWindow.PATH, SettingsWindow.KEYS, commands.open_dialog, 30)
	# Log and Transcript: the tab is the Log & Transcript settings (FEAT.57), which show the same two values; these are
	# their registered entries. The rooms' description paragraphs in Main (TranscriptFilter, docs/current/session-and-protocol.md, "Transcript filter and quiet reads"):
	# off as shipped; the Log's lines of the client's own commands (FEAT.36): on as shipped.
	var log: String = SettingsWindow.PATH + "/" + SettingsWindow.LOG
	entries.add_check(&"view.transcript_descriptions", log, "Room descriptions in the transcript", func() -> void:
		session_controller.transcript.set_descriptions_shown(not session_controller.transcript.shown)
		ports.ui.remember_settings(),
		func() -> bool: return session_controller.transcript.shown, 10)
	entries.add_check(&"view.log_auto", log, "Automatic commands in the Log", func() -> void:
		ports.ui.console.set_auto_shown("", not ports.ui.console.auto_shown()),
		func() -> bool: return ports.ui.console.auto_shown(), 20)
	# Data and logs. Capture and the session logs are LiveCapture's (10, 11).
	var data: String = SettingsWindow.PATH + "/" + SettingsWindow.DATA
	# The rules files (folder, Import, Export, Reload) are the Keys and aliases tab's footer, and Load map XML is the
	# #loadmap command and the --map= launch argument (FEAT.386, ADR 0165: off the menu, no command lost).
	# The mobs the map and the mob database say belong in each room, standing there (RoomMobs): for testing their
	# looks, their places and the engine; off as shipped, and hidden while a character is in the game.
	entries.add_check(&"game.theory_mobs", data, "Mobs where they belong", func() -> void:
		ports.ui.set_theory_mobs(not ports.ui.theory_mobs())
		ports.ui.tell("Mobs where they belong: %s." % ("on" if ports.ui.theory_mobs() else "off"))
		ports.ui.remember_settings(),
		func() -> bool: return ports.ui.theory_mobs(), 40)
	# Three groups, as the dialogs review page 6 asks (FEAT.432): what is recorded here (Capture, the session logs: 10,
	# 11), what is shared (Picture with map requests: 15), the developer tools (Mobs where they belong, the menu).
	entries.add_separator(data, 5, "Local recording")
	entries.add_separator(data, 14, "Shared data")
	entries.add_separator(data, 30, "Developer tools")
	# Through the explorer, not `entries`: a lambda kept in the registry that captured the registry would be a
	# RefCounted cycle, and the whole menu tree would outlive the game.
	entries.add_check(&"game.developer", data, "Developer menu", func() -> void: set_developer(not ports.ui.hud.menu.registry.developer),
		func() -> bool: return ports.ui.hud.menu.registry.developer, 80)

## The places that are not menus (FEAT.59): the Settings window over the free area, the room search in the prompt
## field, the magnifier, the avatar, the link mark.
func build_places(menu: EdgeMenu) -> void:
	settings.registry = menu.registry
	settings.words_of = menu.text_of
	settings.region = ports.ui.hud.settings_region
	ports.ui.hud.laid_out.connect(func() -> void:
		if settings.visible:
			settings.place())
	if graphics == null:
		graphics = GraphicsDialog.new()
		graphics.said.connect(ports.ui.flash)
		graphics.renderer_chosen.connect(func(choice: String) -> void:
			ports.ui.set_renderer_choice(choice)
			ports.ui.remember_settings())
		graphics.shadows_chosen.connect(ports.ui.lighting.set_sun_shadows)
		graphics.cascades_chosen.connect(ports.ui.lighting.set_sun_cascades)
		graphics.lighting_chosen.connect(ports.ui.lighting.refresh_lighting)
	graphics.embed(settings.close)
	settings.add_page(SettingsWindow.GRAPHICS, graphics)
	# The Keys and aliases tab is the editor itself (FIX.458, decided by Fable 2026-11-12, user asleep).
	var keys: KeysDialog = commands.keys_page()
	keys.embed(settings.close)
	settings.add_page(SettingsWindow.KEYS, keys)
	commands.open_keys = func() -> void: open_settings(SettingsWindow.KEYS)
	settings.tab_shown.connect(func(tab: String) -> void:
		if tab == SettingsWindow.GRAPHICS:
			graphics.open(ports.ui.renderer_choice())
		elif tab == SettingsWindow.KEYS:
			commands.keys_page().open())
	ports.ui.hud.add_overlay(settings)
	# Escape is Close dialog (TODO 9.7): joined before it shows, so that its place among the open windows is known.
	DialogStack.join(settings, settings.close)
	# The room search: the explorer's line, results and Go, in the prompt field's search mode.
	ports.ui.search.placeholder_text = "remote id, local:id or name"
	ports.ui.search.custom_minimum_size.x = 230
	ports.ui.search.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	# As for the command line: a search is refined and submitted again, and a field that has
	# left edit mode while keeping focus would hand the refinement to the hotkeys instead.
	ports.ui.search.keep_editing_on_text_submit = true
	ports.ui.search.text_submitted.connect(func(_text: String) -> void: find_rooms())
	ports.ui.results.clip_text = true
	ports.ui.results.custom_minimum_size.x = 170
	ports.ui.results.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	ports.ui.results.focus_mode = Control.FOCUS_NONE
	var go := Button.new()
	# "Show", not "Go": the view goes to the room, the character does not (FEAT.437).
	go.text = "Show"
	go.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(go)
	go.pressed.connect(go_to_result)
	commands.prompt.attach_search(ports.ui.search, ports.ui.results, go)
	# The magnifier in the minimap's upper row.
	menu.search_pressed.connect(func() -> void: ports.ui.hud.menu.registry.run(&"map.find"))
	# The report flag beside it: Report a map problem… (FEAT.463).
	menu.report_pressed.connect(func() -> void: ports.ui.hud.menu.registry.run(&"project.report"))
	# The avatar: a left click on the player's portrait opens the profile editor.
	var frame: UnitFrame = ports.ui.hud.frame
	frame.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT \
				and frame.portrait.get_rect().has_point(click.position):
			ports.ui.hud.menu.registry.run(&"game.profile"))
	# The link mark at the top: a click links to MMapper, or unlinks.
	ports.ui.hud.link.pressed.connect(func() -> void: ports.ui.hud.menu.registry.run(&"game.link"))

## Game › How map requests work…: the guide's page on map requests (FEAT.463), made on first use.
func open_map_requests() -> void:
	if map_requests == null:
		map_requests = MapRequestsPage.new()
		ports.ui.hud.add_child(map_requests)
	map_requests.open()

## Opens the Settings window on `tab` ("" for the one last shown).
func open_settings(tab: String) -> void:
	settings.open(tab)

## The keys' section of the user settings (Settings, section "keys"): the key preset. The keys themselves are the bind
## files (InputBindings: the shipped default and preset files, then the Core and Character profiles' bindings.txt).
func key_settings() -> Dictionary:
	return {"key_preset": ports.ui.hud.bindings.preset}

## Takes the key preset back (missing: the shipped one) and lays the keys.
func load_keys(kept: Dictionary) -> void:
	key_preset = str(kept.get("key_preset", "indemma"))
	load_key_layers()

## Lays every Binding for who is played (InputBindings): the shipped default and preset files, the Core profile's
## bindings and the Character profile's, read from their files now (CommandRunner.lay_bindings()). Says in the Info
## tab what was refused and what a later layer took, when that changed; the help window's text follows.
func load_key_layers() -> void:
	var chosen: Dictionary = key_profile()
	commands.load_rules("" if chosen.is_empty() else plays_of(chosen))
	var refused: PackedStringArray = commands.lay_bindings(key_preset)
	var lines: PackedStringArray = []
	lines.append_array(refused)
	for entry: Dictionary in ports.ui.hud.bindings.taken():
		if not str(entry["layer"]).begins_with("preset") and str(entry["layer"]) != "default":
			lines.append("%s: %s, was %s (%s)" % [entry["input"], entry["by"], entry["from"], entry["layer"]])
	# The keys of a character whose profile is not the one played: only the keys follow it.
	var played: String = str(ports.session.profile().get("name", ""))
	if not chosen.is_empty() and not ports.session.profile().is_empty() and str(chosen.get("slug", "")) != str(ports.session.profile().get("slug", "")):
		lines.append("MUME plays %s: its keys are used; the map and the rest stay %s's until that profile is played" % [
			str(chosen.get("name", "")), played])
	elif chosen.is_empty() and not ports.session.profile().is_empty():
		lines.append("MUME plays %s, which no profile plays: the Core keys alone, without %s's" % [_keys_seen, played])
	var said: String = "\n".join(lines)
	if said != _keys_said:
		_keys_said = said
		for line: String in lines:
			ports.ui.console.write_to("info", "Keys: " + line, HudStyle.markup_colour(&"text_dim"))

## A profile was chosen to play: its keys, whatever MUME last called the character.
func keys_for_profile() -> void:
	_keys_seen = ""
	load_key_layers()

## MUME names the character in the game (ProfilesController.check_observed(), only while MMapper is
## attached to it): the keys follow the character, when the name is another than before.
func keys_follow(name_seen: String) -> void:
	if name_seen.to_lower() == _keys_seen.to_lower():
		return
	_keys_seen = name_seen
	load_key_layers()

## Whose keys to lay: the profile played, unless MUME names a character it does not play. Then the
## one other profile that plays that character; no profile's when none does (the client's keys alone);
## and the played one when several do, which names nobody.
func key_profile() -> Dictionary:
	var played: Dictionary = ports.session.profile()
	if _keys_seen.is_empty() or ports.session.profiles() == null:
		return played
	var wanted: String = _keys_seen.to_lower()
	if plays_of(played) == wanted:
		return played
	var found: Array[Dictionary] = []
	for entry: Dictionary in ports.session.profiles().list():
		var other: Dictionary = ports.session.profiles().load_profile(str(entry.get("slug", "")))
		if not other.is_empty() and plays_of(other) == wanted:
			found.append(other)
	if found.size() == 1:
		return found[0]
	return {} if found.is_empty() else played

## The MUME character a profile plays, in small letters: its "character", else its name.
static func plays_of(profile: Dictionary) -> String:
	var character: String = str(profile.get("character", ""))
	return (character if not character.is_empty() else str(profile.get("name", ""))).to_lower()

## What Tab completes from in the command line, before the history: a word of each name in the room
## (MUME takes any word of a name as its keyword), then the room's door names and its ways out.
func completion_words() -> PackedStringArray:
	var words: PackedStringArray = []
	for id: int in ports.session.room_chars.order:
		for word: String in str(TypedRead.dict_of(ports.session.room_chars.occupants.get(id, {})).get("name", "")).split(" ", false):
			var plain: String = word.to_lower().trim_suffix(",").trim_suffix(".")
			if plain.length() > 2 and plain not in ["the", "and"] and plain not in words:
				words.append(plain)
	if ports.map.catalogue() != null and ports.map.catalogue().rooms.has(ports.body_view.current):
		# The doors as the Discovery setting offers them (MapDoorWord, FEAT.369).
		var names: String = discovery.door_names() if discovery != null else DiscoveryOptions.DOOR_NAMES_FOUND
		for direction: String in MapDoorWord.offered_ways(ports.map.catalogue(), ports.body_view.current, names):
			var door: String = MapDoorWord.word(ports.map.catalogue(), ports.body_view.current, direction, names)
			if door != MapDoorWord.ANY_DOOR and door not in words:
				words.append(door)
	# Every direction, whatever the room's ways out: a list of only the ways that exist would name the hidden ones.
	for direction: String in CommandRunner.STEPS:
		if direction not in words:
			words.append(direction)
	return words

## Settings › Data and logs › Developer menu: puts the Developer submenu in the game menu, with its keys, and keeps
## the choice.
func set_developer(on: bool) -> void:
	ports.ui.hud.menu.registry.set_developer(on)
	ports.ui.remember_settings()

func toggle_fullscreen() -> void:
	var full: bool = ports.ui.viewport().get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	ports.ui.viewport().get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
