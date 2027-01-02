class_name MainMenu
extends RefCounted

signal settings_visibility_changed(shown: bool)


var ports: Contexts
var session_controller: SessionController
var profiles_controller: ProfilesController
var camera_controller: CameraController
var input_controller: InputController
var commands: CommandRunner
var discovery: DiscoveryController
var navigator: Navigator
var mob_panel: MobPanel
var settings: SettingsWindow = null
var graphics: GraphicsDialog = null
var log_page: LogSettingsDialog = null
var input_page: InputSettingsPage = null
var connection_page: ConnectionPage = null
var client_port: ClientPort = null
var map_requests: MapRequestsPage = null
var keymap: KeymapOverlay = null

func _init(explorer_ports: Contexts) -> void:
	HeldNodes.own(self)
	ports = explorer_ports

func release() -> void:
	session_controller = null
	profiles_controller = null
	camera_controller = null
	input_controller = null
	settings = null
	graphics = null
	log_page = null
	input_page = null
	connection_page = null
	client_port = null
	if commands != null:
		commands.open_keys = Callable()
		commands.open_settings_tab = Callable()
		commands.open_keymap_view = Callable()
	commands = null
	discovery = null
	navigator = null
	mob_panel = null

var exit_entries: Array[Array] = []
var _keys_seen: String = ""
var _keys_said: String = ""

func find_rooms() -> void:
	ports.ui.results.clear()
	if ports.map.catalogue() == null or ports.map.loading(): return
	var query: String = ports.ui.search.text.strip_edges()
	var exact: String = navigator.resolve_reference(query)
	if not exact.is_empty(): add_search_result(exact)
	if query.length() >= 2 and ports.map.catalogue().layout != null:
		var layout: MapLayout = ports.map.catalogue().layout
		for space: StringName in SpaceNames.find(layout, query, true).slice(0, 10):
			var room: String = str(layout.front_way(space).get("to", ""))
			var members: Array[String] = SpaceRead.members_of(layout, space)
			if not room in members:
				room = members[0] if not members.is_empty() else ""
			if not room.is_empty() and ports.map.catalogue().mapped(room):
				ports.ui.results.add_item("%s (place)%s" % [SpaceNames.label(layout, space), zone_words(room)])
				ports.ui.results.set_item_metadata(ports.ui.results.item_count - 1, room)
	if query.length() >= 2:
		var lower: String = query.to_lower()
		var found: Array[Array] = []
		var rooms: RoomTable = ports.map.catalogue().room_table
		for number: int in rooms.size():
			var named: String = rooms.name_at(number).to_lower()
			if lower in named and rooms.id_at(number) != exact:
				found.append([search_rank(named, lower), named, rooms.id_at(number)])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else str(a[1]) < str(b[1]))
		for hit: Array in found:
			add_search_result(str(hit[2]))
			if ports.ui.results.item_count >= 50: break

func add_search_result(id: String) -> void:
	if not ports.map.catalogue().mapped(id):
		return
	var developer: bool = ports.ui.hud != null and ports.ui.hud.menu != null and ports.ui.hud.menu.registry.developer
	ports.ui.results.add_item(ports.map.catalogue().room_table.name_of(id) + zone_words(id) + (" · " + id if developer else ""))
	ports.ui.results.set_item_metadata(ports.ui.results.item_count - 1, id)

static func search_rank(named: String, query: String) -> int:
	return 0 if named == query else 1 if named.begins_with(query) else 2

func zone_words(id: String) -> String:
	var zone: String = str(ports.map.catalogue().field(id, "area")).strip_edges()
	return "" if zone.is_empty() else " · " + zone

func go_to_result() -> void:
	if ports.ui.results.selected >= 0:
		navigator.request_room(str(ports.ui.results.get_item_metadata(ports.ui.results.selected)), true)
		ports.ui.search.release_focus()
		ports.ui.results.release_focus()
		commands.prompt.cancel()

func focus_search() -> void:
	commands.prompt.ask_search()

func build_menu() -> void:
	var menu: EdgeMenu = ports.ui.hud.menu
	var entries: MenuRegistry = menu.registry
	var windows: WindowRegistry = menu.windows
	register_windows(windows)
	entries.add(&"game.settings", "Game", "Settings…", windows.open.bind("settings"), 10)
	entries.add(&"help.keys", "Game", "Client Settings…", windows.open.bind("keys"), 20)
	entries.add(&"help.keymap", "Game", "Keymap…", windows.toggle.bind("keymap"), 21, "#window keymap")
	entries.add_separator("Game", 80)
	entries.add(&"game.quit", "Game", "Exit Indemma", func() -> void: ports.ui.viewport().get_tree().root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST), 90)
	entries.add_check(&"game.link", "HUD", "Play online", session_controller.toggle_link, func() -> bool: return ports.session.link.state != "disconnected" or session_controller.connect_held(), 10)
	entries.add(&"game.characters", "HUD", "Characters…", windows.open.bind("characters"), 20)
	entries.add(&"game.profile", "HUD", "Profile…", windows.open.bind("profile"), 21)
	entries.add(&"project.report", "HUD", "Report a map problem…", commands.ask_ticket, 30)
	entries.add(&"help.map_requests", SettingsWindow.PATH + "/" + SettingsWindow.DATA, MapRequestsPage.MENU_WORDS, windows.open.bind("maprequests"), 26)
	build_settings_entries(entries)
	entries.add(&"view.room", "Minimap/View", "High view", camera_controller.focus_room, 50, "#view high")
	entries.add(&"view.third", "Minimap/View", "Third person", camera_controller.third_person, 50, "#view third")
	entries.add(&"view.first", "Minimap/View", "First person", camera_controller.first_person_view, 50, "#view first")
	entries.add(&"view.reset", "Minimap/View", "Reset view", camera_controller.reset_view, 51, "#view reset")
	entries.add(&"view.nearby", "Minimap/View", "Nearby view", camera_controller.nearby_view, 51)
	entries.add(&"view.whole", "Minimap/View", "Whole map", camera_controller.overview, 52)
	entries.add(&"view.face_north", "Minimap/View", "Face north", camera_controller.face_north, 53)
	entries.add(&"map.recentre", "Minimap/Map", "Recentre", func() -> void: ports.ui.hud.minimap.recentre(), 5)
	entries.add_check(&"map.large", "Minimap/Map", "Large map", windows.toggle.bind("map"), windows.is_open.bind("map"), 7, "#window map")
	entries.add_check(&"map.grid", "Minimap/Map", "Show grid", toggle_grid,
		func() -> bool: return ports.map.window().grid_enabled, 8, "#window grid")
	entries.add(&"map.find", "Minimap/Map", "Find a room…", focus_search, 10)
	entries.add_provider(&"map.exits", "Minimap/Map", "Go through", func() -> Array: return exit_entries, 20)
	entries.add_check(&"DiscoveryPolicy.of(map)", "Minimap/Map", "Discovery mode", discovery.toggle_discovery, discovery.discovery_enabled, 40)
	build_developer_entries(menu)
	if ports.ui.hud != null and ports.ui.ground_cover != null:
		OfflineWorld.build(ports.ui.hud, ports.session.readers.world_clock, ports.session.readers.weather, ports.ui.ground_cover)
	build_places(menu)
	menu.popup_key.connect(input_controller.popup_input)
	ports.ui.console.completion_words = completion_words
	ports.ui.console.argument_words = windows.completion
	ports.ui.hud.bindings.developer = entries.developer
	entries.developer_changed.connect(func(on: bool) -> void:
		ports.ui.hud.bindings.developer = on
		if graphics != null:
			graphics.set_developer(on)
		if not on and not ports.ui.hud.menu.registry.offline:
			SkyPreview.end_choices(ports.session.readers.world_clock, ports.session.readers.weather, ports.ui.ground_cover))
	ports.ui.hud.minimap.take_presses = func() -> bool: return input_controller.flee_held()
	ports.ui.hud.minimap.room_pressed.connect(input_controller.escape_towards)
	ports.ui.hud.orders.door = input_controller.door_word
	ports.ui.hud.doors.read_explicit = func() -> String: return commands.engine.vars.get("door", "")
	ports.ui.hud.doors.write_explicit = func(words: String) -> void: commands.engine.set_var("door", words)

const DEVELOPER_NOTE: String = "Opens the props report, the sky and weather preview and the tools on this page, with their keys and commands. " \
	+ "While it is on, a session on this computer can look into the game and act in it."

func build_developer_entries(menu: EdgeMenu) -> void:
	var entries: MenuRegistry = menu.registry
	var page: String = MenuRegistry.DEVELOPER
	entries.add_check(MenuRegistry.DEVELOPER_SWITCH, page, MenuRegistry.DEVELOPER_OPTIONS, func() -> void: set_developer(not entries.developer),
		func() -> bool: return entries.developer, 0).noted(DEVELOPER_NOTE)
	entries.add_separator(page, 100, "Map overlay")
	entries.add(&"developer.overlay.report", page, "Props in this room…", func() -> void: PropsReport.show(ports), 170)
	SkyPreview.build(menu, ports.session.readers.world_clock, ports.session.readers.weather, ports.ui.lighting, ports.ui.ground_cover)
	entries.add_separator(page, 300, "Tools")
	entries.add_check(&"developer.mobs", page, "Mobs", mob_panel.toggle, func() -> bool: return mob_panel.visible, 310, "#dev mobs")
	entries.add_check(&"developer.room_steps", page, "Shift steps about in the room", func() -> void:
		input_controller.steps.set_on(not input_controller.steps.on)
		ports.ui.remember_settings(),
		func() -> bool: return input_controller.steps.on, 320)

func register_windows(windows: WindowRegistry) -> void:
	windows.add("map", "Large map", camera_controller.set_large_map.bind(true), camera_controller.set_large_map.bind(false),
		func() -> bool: return ports.ui.hud.map_large)
	windows.add("settings", "Settings", open_settings.bind(""), close_settings, settings_open)
	windows.add("keys", "Client Settings", open_settings.bind(SettingsWindow.CLIENT), close_settings,
		func() -> bool: return settings_open() and settings.current() in SettingsWindow.CLIENT_TABS)
	windows.add("keymap", "Keymap", open_keymap, func() -> void: keymap.close(),
		func() -> bool: return keymap != null and keymap.visible)
	windows.add("characters", "Characters", func() -> void: ports.ui.account_screen().reopen(),
		func() -> void: ports.ui.account_screen().dismiss(),
		func() -> bool: return ports.ui.account_screen() != null and ports.ui.account_screen().visible)
	windows.add("profile", "Profile", profiles_controller.open_profiles, func() -> void: ports.ui.profile_screen().cancel(),
		func() -> bool: return ports.ui.profile_screen() != null and ports.ui.profile_screen().visible)
	windows.add("maprequests", MapRequestsPage.TITLE, open_map_requests, func() -> void: map_requests.hide(),
		func() -> bool: return map_requests != null and map_requests.visible)
	windows.add("docs", "Client language documents", commands.open_client_docs, func() -> void: commands.docs_dialog.close(),
		func() -> bool: return commands.docs_dialog != null and commands.docs_dialog.visible)
	windows.add("copyreset", "Copy or reset a character's rules", commands.open_copy_reset, func() -> void: commands.copy_reset.close(),
		func() -> bool: return commands.copy_reset != null and commands.copy_reset.visible)
	windows.add("setup", "Set up keys, aliases and actions", commands.open_setup, func() -> void: commands.setup_dialog.close(),
		func() -> bool: return commands.setup_dialog != null and commands.setup_dialog.visible)
	windows.add_word("line", "takes the caret to the command line", ports.ui.console.focus_input)
	windows.add_word("grid", "the room grid's next mode", toggle_grid)

func settings_open() -> bool:
	return settings != null and settings.visible

func close_settings() -> void:
	if settings != null:
		settings.close()

func toggle_grid() -> void:
	ports.map.window().toggle_grid()
	ports.ui.remember_settings()

func build_discovery_entries(entries: MenuRegistry) -> void:
	var tab: String = SettingsWindow.PATH + "/" + SettingsWindow.GAMEPLAY
	var on: Callable = discovery.discovery_enabled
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
	entries.add_separator(tab, 55, "Signs")
	entries.add_check(&"discovery.portal_signs", tab, DiscoveryOptions.LABELS[DiscoveryOptions.PORTAL_SIGNS],
		func() -> void: discovery.toggle_option(DiscoveryOptions.PORTAL_SIGNS),
		func() -> bool: return TypedRead.flag_of(discovery.options()[DiscoveryOptions.PORTAL_SIGNS]), 60)

const LABELS_HEAD: String = "Labels in third person"
const NEW_CHARACTERS_START_IN: String = "New characters start in"
const APPEARANCE: String = "Appearance"
const PALETTE: String = "Palette"
const ORNAMENTS: String = "Window ornaments"

const SPELL_EFFECTS_MENU: String = "Spell effects"
const COMFORT: String = "Comfort"
const COMFORT_ORDER: int = 70

func build_settings_entries(entries: MenuRegistry) -> void:
	for index: int in SettingsWindow.TABS.size():
		var tab: MenuRegistry.Entry = entries.add_submenu(SettingsWindow.PATH, SettingsWindow.TABS[index], 100 + index)
		tab.order = 100 + index
	entries.add(&"game.graphics", SettingsWindow.PATH, SettingsWindow.GRAPHICS, func() -> void: open_settings(SettingsWindow.GRAPHICS), 10)
	entries.add(&"game.log_settings", SettingsWindow.PATH, LogSettingsDialog.TITLE,
		ports.ui.hud.menu.windows.open.bind("logsettings"), 40)
	build_discovery_entries(entries)
	var gameplay: String = SettingsWindow.PATH + "/" + SettingsWindow.GAMEPLAY
	entries.add_separator(gameplay, COMFORT_ORDER, COMFORT)
	var effects_menu: String = gameplay + "/" + SPELL_EFFECTS_MENU
	entries.add_submenu(gameplay, SPELL_EFFECTS_MENU, COMFORT_ORDER + 10)
	for entry: Array in [["Full", "full"], ["Reduced", "reduced"], ["Off", "off"]]:
		var label: String = entry[0]
		var chosen: String = entry[1]
		entries.add_radio(StringName("game.spell_effects." + chosen), effects_menu, label,
			func() -> void:
				if ports.ui.combat != null:
					ports.ui.combat.fx.set_mode(chosen),
			func() -> bool: return ports.ui.combat != null and ports.ui.combat.fx.mode == chosen)
	entries.add_check(&"game.spiders_as_ladybirds", gameplay, SpiderComfort.LABEL,
		profiles_controller.toggle_spiders_as_ladybirds, func() -> bool: return SpiderComfort.ladybirds, COMFORT_ORDER + 20)
	var offline_only: Callable = func() -> bool: return navigator.free_travel()
	entries.add_separator(gameplay, 95, "Offline mode")
	entries.add_check(&"game.theory_mobs", gameplay, "Mobs where they belong", func() -> void:
		ports.ui.set_theory_mobs(not ports.ui.theory_mobs())
		ports.ui.remember_settings(),
		func() -> bool: return ports.ui.theory_mobs(), 100).when(offline_only, "Available in offline mode only.")
	entries.add_check(&"developer.doors_block", gameplay, "Offline doors stop steps", func() -> void:
		navigator.doors_block = not navigator.doors_block,
		func() -> bool: return navigator.doors_block, 105).when(offline_only, "Available in offline mode only.")
	var interface: String = SettingsWindow.PATH + "/" + SettingsWindow.INTERFACE
	entries.add_separator(interface, -20, APPEARANCE)
	entries.add_submenu(interface, PALETTE, -10)
	entries.add_separator(interface, 0, "Layout")
	var order: int = 0
	for preset: StringName in UiTheme.names():
		var which: StringName = preset
		entries.add_radio(StringName("game.palette." + String(which)), interface + "/" + PALETTE, UiTheme.label(which),
			func() -> void:
				ports.ui.hud.palette.set_preset(which)
				ports.ui.remember_settings(),
			func() -> bool: return ports.ui.hud.palette.preset == which, order) \
			.previewed(func(width: float) -> BaseButton: return PaletteCard.of(which, width))
		order += 1
	entries.add(&"game.palette.reset", interface + "/" + PALETTE, "Reset palette", func() -> void:
		ports.ui.hud.palette.reset()
		ports.ui.remember_settings(), 50)
	entries.add_submenu(interface, ORNAMENTS, -5)
	for mode_index: int in HudPalette.ORNAMENT_MODES.size():
		var mode: StringName = HudPalette.ORNAMENT_MODES[mode_index]
		entries.add_radio(StringName("game.ornaments." + String(mode)), interface + "/" + ORNAMENTS,
			HudPalette.ORNAMENT_LABELS[mode], func() -> void:
				ports.ui.hud.palette.set_ornament_mode(mode)
				ports.ui.remember_settings(),
			func() -> bool: return ports.ui.hud.palette.ornament_mode == mode, mode_index)
	entries.add_check(&"view.console", interface, "Log & command line", func() -> void:
		ports.ui.hud.set_console_shown(not ports.ui.hud.console_shown()),
		func() -> bool: return ports.ui.hud.console_shown(), 19)
	entries.add_check(&"view.hud_panels", interface, "HUD panels", func() -> void:
		ports.ui.hud.set_panels_shown(not ports.ui.hud.panels_shown)
		ports.ui.remember_settings(),
		func() -> bool: return ports.ui.hud.panels_shown, 20)
	entries.add_check(&"view.toolbox", interface, "Toolbox column", func() -> void:
		ports.ui.hud.set_toolbox_shown(ports.ui.hud.toolbox_hidden)
		ports.ui.remember_settings(),
		func() -> bool: return not ports.ui.hud.toolbox_hidden, 20)
	entries.add_check(&"view.quick_actions", interface, "Quick actions", func() -> void:
		ports.ui.hud.set_quick_actions_shown(not ports.ui.hud.quick_actions_shown())
		ports.ui.remember_settings(),
		func() -> bool: return ports.ui.hud.quick_actions_shown(), 21)
	entries.add_check(&"view.group_frames", interface, "Group frames", func() -> void: ports.ui.hud.set_group_shown(not ports.ui.hud.group_shown),
		func() -> bool: return ports.ui.hud.group_shown, 22)
	entries.add(&"view.group_window", interface, GroupWindow.TITLE + "…", ports.ui.hud.menu.windows.open.bind("group"), 22, "#window group")
	entries.add_check(&"view.room_description", interface, "Room description", func() -> void:
		ports.ui.hud.info.set_description_shown(not ports.ui.hud.info.description_shown())
		ports.ui.remember_settings(),
		func() -> bool: return ports.ui.hud.info.description_shown(), 23)
	entries.add_separator(interface, 30, "Readability")
	entries.add_submenu(interface, "Key hints", 31)
	for hold: float in KeyHints.HOLDS:
		entries.add_radio(StringName("game.hints.%s" % KeyHints.hold_name(hold).to_lower().replace(" ", "_")), interface + "/Key hints",
			KeyHints.hold_name(hold), func() -> void:
				ports.ui.hud.hints.hold_seconds = hold
				ports.ui.remember_settings(),
			func() -> bool: return is_equal_approx(ports.ui.hud.hints.hold_seconds, hold))
	entries.add_submenu(interface, "UI scale", 32)
	for setting: StringName in UiScale.SETTINGS:
		entries.add_radio(StringName("view.ui_scale.%s" % setting), interface + "/UI scale", UiScale.setting_name(setting),
			func() -> void:
				UiScale.apply(ports.ui.viewport().get_tree().root, setting)
				ports.ui.remember_settings(),
			func() -> bool: return UiScale.setting_of(ports.ui.viewport().get_tree().root) == setting)
	entries.add_check(&"view.large_map", interface, "Large map", ports.ui.hud.menu.windows.toggle.bind("map"), ports.ui.hud.menu.windows.is_open.bind("map"), 24, "#window map")
	entries.add_check(&"view.fullscreen", interface, "Full screen", toggle_fullscreen,
		func() -> bool: return ports.ui.viewport().get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN], 27)
	var frame_stats: FrameStats = FrameStats.attach(ports.ui.hud)
	entries.add_check(&"view.frame_stats", interface, "Frame times", frame_stats.toggle, func() -> bool: return frame_stats.visible, 37)
	var camera_tab: String = SettingsWindow.PATH + "/" + SettingsWindow.CAMERA
	entries.add_separator(camera_tab, 10, "Camera")
	entries.add_check(&"view.high", camera_tab, "High view", camera_controller.focus_room,
		func() -> bool: return ports.body.view_mode() == CameraController.HIGH_VIEW, 15, "#view high")
	entries.add_check(&"view.third_person", camera_tab, "Third person", camera_controller.third_person,
		func() -> bool: return ports.body.view_mode() == CameraController.THIRD_PERSON, 16, "#view third")
	entries.add_check(&"view.first_person", camera_tab, "First person", camera_controller.first_person_view, func() -> bool: return ports.body.first_person(), 17, "#view first")
	for start_mode: StringName in CameraController.ORDER:
		var starts: StringName = start_mode
		entries.add_radio(StringName("view.new_characters." + String(starts)), camera_tab + "/" + NEW_CHARACTERS_START_IN,
			CameraController.NAMES[starts], func() -> void:
				profiles_controller.new_character_view = starts
				ports.ui.remember_settings(),
			func() -> bool: return profiles_controller.new_character_view == starts, 20)
	for walking: StringName in CameraController.WALK_CAMERA:
		entries.add_radio(StringName("view.walking_camera.%s" % walking), camera_tab + "/Walking camera in third person",
			CameraController.WALK_CAMERA_NAMES[walking], func() -> void:
				camera_controller.walk_camera = walking
				ports.ui.remember_settings(),
			func() -> bool: return camera_controller.walk_camera == walking, 25)
	for moving: StringName in CameraController.HIGH_MOVING:
		var chosen_moving: StringName = moving
		entries.add_radio(StringName("view.high_moving.%s" % chosen_moving), camera_tab + "/Moving camera in the high view",
			CameraController.HIGH_MOVING_NAMES[chosen_moving], func() -> void:
				camera_controller.set_high_moving_camera(chosen_moving),
			func() -> bool: return camera_controller.high_moving_camera == chosen_moving, 26)
	entries.add(&"view.high_moving.reset", camera_tab, "Reset heights", camera_controller.reset_high_heights, 27, "#view moving reset")
	for framing: StringName in CameraController.HIGH_FRAMINGS:
		var chosen_framing: StringName = framing
		entries.add_radio(StringName("view.high_framing.%s" % chosen_framing), camera_tab + "/High view framing",
			CameraController.HIGH_FRAMING_NAMES[chosen_framing], func() -> void:
				camera_controller.set_high_framing(chosen_framing),
			func() -> bool: return camera_controller.high_framing == chosen_framing, 28)
	entries.add_check(&"view.reduce_camera_motion", camera_tab, "Reduce camera movement",
		func() -> void: camera_controller.set_reduce_camera_motion(not camera_controller.reduce_camera_motion),
		func() -> bool: return camera_controller.reduce_camera_motion, 29)
	entries.add_check(&"view.orthographic", camera_tab, "Orthographic view", ports.body.rig.toggle_projection,
		func() -> bool: return ports.body.rig.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, 30)
	entries.add_separator(camera_tab, 40, "World display")
	entries.add_check(&"view.walls", camera_tab, "See-through walls", camera_controller.toggle_walls, func() -> bool: return ports.map.window().transparent_walls, 45)
	entries.add_check(&"view.exit_lines", camera_tab, "Exit lines", func() -> void: ports.map.window().exit_lines.toggle(),
		func() -> bool: return ports.map.window().exit_lines.is_shown(), 50)
	entries.add_check(&"view.grid", camera_tab, "Room grid", toggle_grid,
		func() -> bool: return ports.map.window().grid_enabled, 55, "#window grid")
	ports.ui.hud.menu.grid_soft = func() -> bool: return ports.map.window().grid_mode == "soft"
	entries.add_submenu(camera_tab, "Room grid mode", 60)
	for mode: String in MapWindow.GRID_MODES:
		entries.add_radio(StringName("view.grid.%s" % mode), camera_tab + "/Room grid mode", mode.capitalize(), func() -> void:
			ports.map.window().set_grid_mode(mode)
			ports.ui.remember_settings(),
			func() -> bool: return ports.map.window().grid_mode == mode)
	entries.add_separator(camera_tab, 900, LABELS_HEAD)
	for kind: StringName in LabelKinds.ORDER:
		var group: String = camera_tab + "/" + LABELS_HEAD + ": " + LabelKinds.NAMES[kind]
		entries.add_submenu(camera_tab, LABELS_HEAD + ": " + LabelKinds.NAMES[kind], 901 + LabelKinds.ORDER.find(kind))
		entries.add_check(StringName("view.labels.%s" % kind), group, "Show", func() -> void:
			LabelKinds.set_on(kind, not LabelKinds.is_on(kind))
			ports.ui.remember_settings(),
			func() -> bool: return LabelKinds.is_on(kind), 51)
		for size: StringName in LabelKinds.SIZES:
			entries.add_radio(StringName("view.labels.%s.%s" % [kind, size]), group, LabelKinds.SIZE_NAMES[size], func() -> void:
				LabelKinds.set_size(kind, size)
				ports.ui.remember_settings(),
				func() -> bool: return LabelKinds.size_name(kind) == size, 52)
	var input_tab: String = SettingsWindow.PATH + "/" + SettingsWindow.INPUT
	entries.add_check(&"view.relative_keys", input_tab, "Letters follow the camera", func() -> void:
		camera_controller.third_keys.on = not camera_controller.third_keys.on
		ports.ui.remember_settings(),
		func() -> bool: return camera_controller.third_keys.on, 51)
	entries.add_check(&"view.third_mouse_look", input_tab, "Mouse turns the camera in third person", func() -> void:
		camera_controller.set_third_mouse_look(not camera_controller.third_mouse_look)
		ports.ui.remember_settings(),
		func() -> bool: return camera_controller.third_mouse_look, 52)
	entries.add(&"game.keys", SettingsWindow.PATH, SettingsWindow.CLIENT, ports.ui.hud.menu.windows.open.bind("keys"), 30)
	var log: String = SettingsWindow.PATH + "/" + LogSettingsDialog.TITLE
	entries.add_check(&"view.transcript_full", log, "Full screen transcript",
		func() -> void: ports.ui.hud.set_full_transcript(not ports.ui.hud.full_transcript),
		func() -> bool: return ports.ui.hud.full_transcript, 9)
	entries.add_check(&"view.transcript_descriptions", log, "Room descriptions in the transcript", func() -> void:
		session_controller.transcript.set_descriptions_shown(not session_controller.transcript.shown)
		ports.ui.remember_settings(),
		func() -> bool: return session_controller.transcript.shown, 10)
	entries.add_check(&"view.transcript_boards", log, "Boards and viewed texts in the transcript", func() -> void:
		session_controller.transcript.set_boards_shown(not session_controller.transcript.show_boards)
		ports.ui.remember_settings(),
		func() -> bool: return session_controller.transcript.show_boards, 11)
	entries.add_check(&"view.transcript_stat", log, "Stat in the transcript", func() -> void:
		session_controller.transcript.set_stat_shown(not session_controller.transcript.show_stat)
		ports.ui.remember_settings(),
		func() -> bool: return session_controller.transcript.show_stat, 12)
	entries.add_check(&"view.log_auto", log, "Automatic commands in the Log", func() -> void:
		ports.ui.console.auto_filter.set_shown("", not ports.ui.console.auto_filter.shown()),
		func() -> bool: return ports.ui.console.auto_filter.shown(), 20)
	var data: String = SettingsWindow.PATH + "/" + SettingsWindow.DATA
	entries.add_separator(data, 5, "Local recording")
	entries.add_separator(data, 14, "Shared data")
	entries.add_separator(data, 80, "Scripts")
	entries.add_check(&"game.player_scripts", data, "Player scripts", func() -> void: commands.scripts.switch(not commands.scripts.allowed),
		func() -> bool: return commands.scripts.allowed, 81)

func build_places(menu: EdgeMenu) -> void:
	ports.ui.hud.laid_out.connect(func() -> void:
		if settings != null and settings.visible:
			settings.place())
	ports.ui.lighting.said.connect(ports.ui.flash)
	commands.open_keys = func() -> void: open_settings(SettingsWindow.BINDINGS)
	commands.open_settings_tab = open_settings
	commands.open_keymap_view = open_keymap
	ports.ui.search.placeholder_text = "remote id, local:id or name"
	ports.ui.search.custom_minimum_size.x = 230
	ports.ui.search.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	ports.ui.search.keep_editing_on_text_submit = true
	ports.ui.search.text_submitted.connect(func(_text: String) -> void: find_rooms())
	ports.ui.results.clip_text = true
	ports.ui.results.custom_minimum_size.x = 170
	ports.ui.results.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	ports.ui.results.focus_mode = Control.FOCUS_NONE
	var go := Button.new()
	go.text = "Show"
	go.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(go)
	go.pressed.connect(go_to_result)
	commands.prompt.attach_search(ports.ui.search, ports.ui.results, go)
	menu.search_pressed.connect(func() -> void: ports.ui.hud.menu.registry.run(&"map.find"))
	menu.report_pressed.connect(func() -> void: ports.ui.hud.menu.registry.run(&"project.report"))
	var frame: UnitFrame = ports.ui.hud.frame
	frame.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT \
				and frame.portrait.get_rect().has_point(click.position):
			ports.ui.hud.menu.registry.run(&"game.profile"))
	ports.ui.hud.link.pressed.connect(func() -> void: ports.ui.hud.menu.registry.run(&"game.link"))
	ports.ui.hud.link.waiting = session_controller.connect_held
	ports.ui.hud.sound_strip.settings_requested.connect(open_settings.bind(SettingsWindow.SOUND))

func read_input_state() -> Dictionary:
	return {
		&"sensitivity": camera_controller.mouse_sensitivity,
		&"wheel_zoom": camera_controller.wheel_zoom_speed,
		&"invert_y": camera_controller.mouse_invert_y,
		&"invert_x": camera_controller.mouse_invert_x,
		&"third_mouse_look": camera_controller.third_mouse_look,
		&"touchpad_gestures": camera_controller.touchpad_gestures,
		&"alt_left_orbit": camera_controller.alt_left_orbit,
		&"relative_keys": camera_controller.third_keys.on,
	}

func write_input_state(key: StringName, value: Variant) -> void:
	match key:
		&"sensitivity": camera_controller.set_mouse_sensitivity(TypedRead.num_of(value, 1.0))
		&"wheel_zoom": camera_controller.set_wheel_zoom_speed(TypedRead.num_of(value, 1.0))
		&"invert_y": camera_controller.set_mouse_invert_y(TypedRead.flag_of(value, false))
		&"invert_x": camera_controller.set_mouse_invert_x(TypedRead.flag_of(value, false))
		&"third_mouse_look": camera_controller.set_third_mouse_look(TypedRead.flag_of(value, true))
		&"touchpad_gestures": camera_controller.set_touchpad_gestures(TypedRead.flag_of(value, true))
		&"alt_left_orbit": camera_controller.set_alt_left_orbit(TypedRead.flag_of(value, true))
		&"relative_keys": camera_controller.third_keys.on = TypedRead.flag_of(value, true)

func open_map_requests() -> void:
	if map_requests == null:
		map_requests = MapRequestsPage.new()
		ports.ui.hud.add_child(map_requests)
	map_requests.open()

func ensure_settings() -> SettingsWindow:
	if settings != null:
		return settings
	settings = SettingsWindow.new()
	var menu: EdgeMenu = ports.ui.hud.menu
	settings.registry = menu.registry
	settings.words_of = menu.text_of
	settings.region = ports.ui.hud.settings_region
	if graphics == null:
		graphics = GraphicsDialog.new()
		graphics.said.connect(ports.ui.flash)
		graphics.renderer_chosen.connect(func(choice: String) -> void:
			ports.ui.set_renderer_choice(choice)
			ports.ui.remember_settings())
		graphics.shadows_chosen.connect(ports.ui.lighting.set_sun_shadows)
		graphics.cascades_chosen.connect(ports.ui.lighting.set_sun_cascades)
		graphics.lighting_chosen.connect(ports.ui.lighting.refresh_lighting)
		graphics.house_detail_chosen.connect(ports.ui.lighting.set_house_detail)
		graphics.feature_notes = ports.ui.lighting.feature_notes
	graphics.set_developer(menu.registry.developer)
	graphics.embed(settings.close)
	settings.add_page(SettingsWindow.GRAPHICS, graphics)
	log_page = session_controller.make_embedded_log_page(settings.close, open_settings.bind(SettingsWindow.LINE_RULES))
	settings.add_page(SettingsWindow.LOG, log_page)
	input_page = InputSettingsPage.new()
	input_page.bind(read_input_state, write_input_state, ports.ui.remember_settings)
	settings.add_page(SettingsWindow.INPUT, input_page)
	if ports.ui.sound != null:
		var sound_page := SoundPage.new()
		sound_page.bind(ports.ui.sound.settings, ports.ui.sound.catalogue())
		settings.add_page(SettingsWindow.SOUND, sound_page)
	settings.add_page(SettingsWindow.BINDINGS, commands.ensure_bindings_page())
	settings.add_page(SettingsWindow.SLOTS, commands.ensure_slots_page())
	settings.add_page(SettingsWindow.ALIASES, commands.ensure_aliases_page())
	settings.add_page(SettingsWindow.ACTIONS, commands.ensure_actions_page())
	settings.add_page(SettingsWindow.LINE_RULES, commands.ensure_line_rules_page())
	settings.add_page(SettingsWindow.VARIABLES, commands.ensure_variables_page())
	settings.add_page(SettingsWindow.FILES, commands.ensure_files_page())
	connection_page = ConnectionPage.new()
	connection_page.bind(ports.session)
	connection_page.bind_clients(client_port, commands.engine.mmapper, ports.ui.remember_settings)
	connection_page.bind_shared_layout(ports.ui.hud, ports.ui.remember_settings)
	settings.add_page(SettingsWindow.CONNECTION, connection_page)
	settings.copy_reset_asked.connect(menu.windows.open.bind("copyreset"))
	session_controller.log_settings.line_rules_requested.connect(open_settings.bind(SettingsWindow.LINE_RULES))
	settings.tab_shown.connect(func(tab: String) -> void:
		if commands.bindings_page != null and tab != SettingsWindow.BINDINGS:
			commands.bindings_page.close_capture()
		if commands.slots_page != null and tab != SettingsWindow.SLOTS:
			commands.slots_page.end_capture()
		if tab == SettingsWindow.GRAPHICS:
			graphics.open(ports.ui.renderer_choice())
		elif tab == SettingsWindow.LOG and log_page != null:
			log_page.refresh()
		elif tab == SettingsWindow.INPUT and input_page != null:
			input_page.refresh()
		elif tab == SettingsWindow.CONNECTION and connection_page != null:
			connection_page.refresh()
		elif tab == SettingsWindow.BINDINGS:
			commands.ensure_bindings_page().open()
		elif tab == SettingsWindow.SLOTS:
			commands.ensure_slots_page().refresh()
		elif tab == SettingsWindow.ALIASES:
			commands.ensure_aliases_page().open()
		elif tab == SettingsWindow.ACTIONS:
			commands.ensure_actions_page().open()
		elif tab == SettingsWindow.LINE_RULES:
			commands.ensure_line_rules_page().open()
		elif tab == SettingsWindow.VARIABLES:
			commands.ensure_variables_page().open()
		elif tab == SettingsWindow.FILES:
			commands.ensure_files_page().open())
	settings.visibility_changed.connect(func() -> void:
		if not settings.is_visible_in_tree():
			if commands.bindings_page != null:
				commands.bindings_page.close_capture()
			if commands.slots_page != null:
				commands.slots_page.end_capture()
		settings_visibility_changed.emit(settings != null and settings.is_visible_in_tree()))
	ports.ui.hud.add_overlay(settings)
	DialogStack.join(settings, settings.close)
	return settings

func open_settings(tab: String) -> void:
	ensure_settings().open(tab)

func open_bindings_key(key_text: String) -> void:
	open_settings(SettingsWindow.BINDINGS)
	commands.ensure_bindings_page().open_for_key(key_text)

func open_keymap() -> void:
	if keymap == null:
		keymap = KeymapOverlay.new()
		keymap.bindings = ports.ui.hud.bindings
		keymap.edit_requested.connect(open_settings.bind(SettingsWindow.BINDINGS))
		keymap.edit_requested_key.connect(open_bindings_key)
		ports.ui.hud.add_popup(keymap)
		DialogStack.join(keymap, keymap.close)
	keymap.open()

func load_key_layers() -> void:
	var chosen: Dictionary = key_profile()
	commands.load_rules("" if chosen.is_empty() else plays_of(chosen), "" if chosen.is_empty() else display_name_of(chosen))
	lay_keys(chosen)

func lay_keys(chosen: Dictionary) -> void:
	var refused: PackedStringArray = commands.lay_bindings()
	var lines: PackedStringArray = []
	lines.append_array(refused)
	for entry: Dictionary in ports.ui.hud.bindings.taken():
		if str(entry["layer"]) != "system":
			lines.append("%s: %s, was %s (%s)" % [entry["input"], entry["by"], entry["from"], entry["layer"]])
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

func keys_for_profile() -> void:
	_keys_seen = ""
	load_key_layers()

func keys_follow(name_seen: String) -> void:
	if name_seen.to_lower() == _keys_seen.to_lower():
		return
	_keys_seen = name_seen
	load_key_layers()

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

static func plays_of(profile: Dictionary) -> String:
	return ProfileStore.plays_of(profile).to_lower()

static func display_name_of(profile: Dictionary) -> String:
	var named: String = str(profile.get("name", "")).strip_edges()
	var slug: String = str(profile.get("slug", "")).strip_edges()
	if not named.is_empty() and named != ProfileStore.NAMELESS:
		return named
	if slug.begins_with(ProfileStore.OFFLINE_PREFIX):
		return "Offline"
	return ProfileStore.plays_of(profile)

func completion_words() -> PackedStringArray:
	var words: PackedStringArray = []
	for id: int in ports.session.room_chars.order:
		for word: String in str(TypedRead.dict_of(ports.session.room_chars.occupants.get(id, {})).get("name", "")).split(" ", false):
			var plain: String = word.to_lower().trim_suffix(",").trim_suffix(".")
			if plain.length() > 2 and plain not in ["the", "and"] and plain not in words:
				words.append(plain)
	if ports.map.catalogue() != null and ports.map.catalogue().room_table.has(ports.body_view.current):
		var names: String = discovery.door_names() if discovery != null else DiscoveryOptions.DOOR_NAMES_FOUND
		for direction: String in MapDoorWord.offered_ways(ports.map.catalogue(), ports.body_view.current, names):
			var door: String = MapDoorWord.word(ports.map.catalogue(), ports.body_view.current, direction, names)
			if door != MapDoorWord.ANY_DOOR and door not in words:
				words.append(door)
	for direction: String in CommandRunner.STEPS:
		if direction not in words:
			words.append(direction)
	return words

func set_developer(on: bool) -> void:
	ports.ui.hud.menu.registry.set_developer(on)
	ports.ui.remember_settings()

func toggle_fullscreen() -> void:
	var full: bool = ports.ui.viewport().get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	ports.ui.viewport().get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
