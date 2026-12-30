class_name ExplorerRoot
extends RefCounted


const AccountScreenScript = preload("res://src/runtime/hud/account_screen.gd")
const ProfileKnowledgeScript = preload("res://src/runtime/profile/profile_knowledge.gd")
const ProfileRacesScript = preload("res://src/runtime/profile/profile_races.gd")
const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

static func take_consent(explorer: MapExplorer, live_capture: LiveCapture, share: FindsShare) -> void:
	live_capture.set_allowed(share.enabled)
	explorer.collector.set_allowed(share.shares)
	explorer.session_controller.changed_rooms.set_allowed(share.shares[FindsShare.ROOMS])
	share.exchange.consent(share.shares[FindsShare.LOOK])

static func add_features(explorer: MapExplorer) -> void:
	explorer.readers.char_items.listen(explorer.link)
	explorer.readers.room_contents.listen(explorer.link)
	var keepers: NotableMobsScript = NotableMobsScript.new()
	explorer.keepers = keepers
	explorer.add_feature(keepers)
	var sound: SoundEngine = explorer.contexts.ui.sound
	var reactions: Reactions = explorer.commands.engine.reactions
	sound.catalogue().reactions = reactions
	explorer.add_feature(sound)
	sound.notes.bind(explorer.commands.engine.fates)
	reactions.rang.connect(sound.notice)
	explorer.add_feature(preload("res://src/runtime/features/fight_hooks.gd").new())
	explorer.thing_card.containers = preload("res://src/runtime/features/container_view.gd").new()
	explorer.thing_card.containers.card = explorer.thing_card
	explorer.add_feature(explorer.thing_card.containers)
	var inventory: Node = preload("res://src/runtime/hud/inventory.gd").new()
	explorer.add_feature(inventory)
	inventory.set("world_press", explorer.commands.ground_press)
	var char_items: CharItemsScript = inventory.get("char_items")
	explorer.contexts.ui.sound.things.bind_items(char_items.item_event)
	explorer.contexts.ui.sound.things.bind_commands(char_items.command_observed)
	char_items.equipment_changed.connect(func(items: Array) -> void:
		var light: Dictionary = RoomOccupantsBodies.set_player_equipment(explorer.occupants, items, [explorer.ghost], explorer.readers.classifier())
		explorer.lighting.set_carried_light_color(MapExplorer.CarriedLight.light_color(light)))
	explorer.add_feature(preload("res://src/runtime/hud/character_sheet.gd").new())
	explorer.add_feature(preload("res://src/runtime/hud/skills_list.gd").new())
	explorer.add_feature(preload("res://src/runtime/hud/text_dialogs.gd").new())
	var trade_windows: TradeWindows = preload("res://src/runtime/hud/trade_windows.gd").new()
	trade_windows.use_state(explorer.readers.trade)
	explorer.trade_windows = trade_windows
	explorer.add_feature(trade_windows)
	explorer.thing_card.bind_keepers(keepers, trade_windows, explorer.keeper_roles)
	trade_windows.state.keeper_answered.connect(func(_keeper: String, _role: String, _refused: bool, _words: String) -> void:
		explorer.refresh_present.call_deferred())
	var door_state: DoorStateScript = DoorStateScript.new()
	explorer.add_feature(door_state)
	explorer.readers.doors = door_state
	explorer.contexts.ui.sound.things.bind_doors(door_state.swung, door_state.lock_turned,
		func() -> String: return door_state.local_of(explorer.contexts.map.catalogue(), door_state.room))
	explorer.contexts.ui.sound.things.bind_sky(explorer.lighting.thundered)
	explorer.readers.use_clock()
	explorer.add_feature(FarWays.new())
	var live_capture := LiveCapture.new()
	live_capture.save_profile = func(chosen: Dictionary, field: String, value: Variant) -> void:
		if explorer.profiles != null:
			explorer.profiles.set_field_now(chosen, field, value)
		else:
			ProfileStore.put_field(chosen, field, value)
	var share := FindsShare.new()
	live_capture.allowed = false
	live_capture.ask_consent = share.open_program
	share.collector = explorer.collector
	explorer.collector.set_allowed(share.shares)
	explorer.collector.ask_consent = share.open_program
	explorer.session_controller.changed_rooms.allowed = false
	explorer.add_feature(live_capture)
	explorer.session_controller.mapedit_requests.send = share.queue_request
	explorer.session_controller.mapedit_requests.errors = explorer.error_ring
	share.listen_store("items", explorer.collector.items.learned, func() -> String: return explorer.collector.items.base_version)
	share.listen_store("exits", explorer.collector.exits.learned, func() -> String: return explorer.collector.exits.base_version)
	share.listen_store("mobs", explorer.mob_db.learned, func() -> String: return explorer.mob_db.base_version)
	share.listen_store("rooms", explorer.session_controller.changed_rooms.learned, func() -> String: return explorer.session_controller.changed_rooms.base_version)
	var exchange := LookExchange.new()
	exchange.share = share
	exchange.looks = explorer.occupants.looks
	exchange.own_look = explorer.session_controller.own_look
	share.exchange = exchange
	share.consent_changed.connect(take_consent.bind(explorer, live_capture, share))
	share.add_child(exchange)
	explorer.add_feature(share)
	explorer.guide.question_answered = func() -> bool: return not share.should_offer()
	explorer.guide.answer_question = func(shares: Dictionary[String, bool], examined: Dictionary[String, bool]) -> void:
		share.set_shares(shares)
		share.set_examined(examined)
	explorer.guide.restarting = func() -> bool: return explorer.restarting
	explorer.add_feature(explorer.guide)
	explorer.add_feature(GroupAsks.new())

static func register_settings(explorer: MapExplorer) -> void:
	var store: Settings = explorer.settings
	store.profile = func() -> Dictionary: return explorer.profile
	store.profiles = func() -> ProfileStore: return explorer.profiles
	explorer.profiles_controller.settings = store
	store.section(&"map", Settings.USER, func() -> Dictionary: return {"map": explorer.map_path, "overlay": explorer.overlay_path},
		func(kept: Dictionary) -> void:
			explorer.map_path = TypedRead.text(kept, "map", "")
			explorer.overlay_path = TypedRead.text(kept, "overlay", OverlaySchema.GAME_OVERLAY))
	store.section(&"view", Settings.USER, explorer.view_settings,
		func(kept: Dictionary) -> void:
			explorer.start_view_mode = CameraController.mode_in(kept)
			explorer.profiles_controller.new_character_view = CameraController.mode_in({"view_mode": TypedRead.text(kept, "new_characters", "")}),
		PackedStringArray(["first_person"]))
	store.section(&"guide", Settings.USER, explorer.guide.settings, explorer.guide.restore_settings)
	store.section(&"hud", Settings.USER, func() -> Dictionary: return explorer.hud.settings(),
		func(kept: Dictionary) -> void: explorer.hud.restore_settings(kept), PackedStringArray(["quick_actions", "view"]))
	store.section(&"log", Settings.USER, func() -> Dictionary: return explorer.console.settings(),
		func(kept: Dictionary) -> void: explorer.console.restore_settings(kept))
	store.section(&"sky", Settings.USER, func() -> Dictionary: return explorer.lighting.settings(),
		func(kept: Dictionary) -> void: explorer.lighting.restore_settings(kept))
	store.section(&"fx", Settings.USER, func() -> Dictionary: return explorer.combat.fx.settings(),
		func(kept: Dictionary) -> void: explorer.combat.fx.restore_settings(kept))
	store.section(&"socials", Settings.USER, func() -> Dictionary: return {"socials": explorer.socials.mode},
		func(kept: Dictionary) -> void: explorer.socials.set_mode(TypedRead.text(kept, "socials", "on")))
	store.section(&"collect", Settings.USER, func() -> Dictionary: return {"collect": explorer.collector.settings()},
		func(kept: Dictionary) -> void: explorer.collector.restore(kept.get("collect", {}) if explorer.persist_settings else false))
	store.section(&"camera", Settings.USER, func() -> Dictionary: return explorer.camera_controller.saved_settings(),
		func(kept: Dictionary) -> void: explorer.camera_controller.load_settings(kept), PackedStringArray(["third_mouse_look"]))
	store.section(&"room_steps", Settings.USER, func() -> Dictionary: return {"room_steps": explorer.input_controller.steps.on},
		func(kept: Dictionary) -> void: explorer.input_controller.steps.set_on(TypedRead.flag(kept, "room_steps", false)))
	store.section(&"developer", Settings.USER, func() -> Dictionary: return {"developer": explorer.hud.menu.registry.developer},
		func(kept: Dictionary) -> void: explorer.hud.menu.registry.set_developer(TypedRead.flag(kept, "developer", false) or MenuRegistry.machine_developer()))
	store.section(&"player_scripts", Settings.USER, func() -> Dictionary: return {"player_scripts": explorer.commands.scripts.allowed},
		func(kept: Dictionary) -> void: explorer.commands.scripts.allowed = TypedRead.flag(kept, "player_scripts", false))
	store.section(&"client_port", Settings.USER, explorer.client_port.settings, func(kept: Dictionary) -> void: explorer.client_port.restore(kept if explorer.persist_settings else {}))
	store.section(&"mmapper_commands", Settings.USER, explorer.commands.engine.mmapper.settings, explorer.commands.engine.mmapper.restore)
	store.section(&"hints", Settings.USER, func() -> Dictionary: return {"hint_hold": explorer.hud.hints.hold_seconds},
		func(kept: Dictionary) -> void: explorer.hud.hints.hold_seconds = TypedRead.num(kept, "hint_hold", KeyHints.DEFAULT_HOLD))
	store.section(&"theory_mobs", Settings.USER, func() -> Dictionary: return {"theory_mobs": explorer.theory_mobs()},
		func(kept: Dictionary) -> void: explorer.set_theory_mobs(TypedRead.flag(kept, "theory_mobs", false)))
	store.section(&"room_grid", Settings.USER, func() -> Dictionary: return {"room_grid": explorer.window.grid_mode},
		func(kept: Dictionary) -> void: explorer.window.set_grid_mode(MapWindow.grid_mode_of(kept.get("room_grid", false))))
	store.section(&"renderer", Settings.USER, func() -> Dictionary: return {"renderer": explorer.renderer_choice},
		func(kept: Dictionary) -> void: explorer.renderer_choice = RendererChoice.normal(kept.get("renderer", "auto")))
	store.section(&"link", Settings.USER, explorer.connection_settings, explorer.restore_connection_settings)
	store.section(&"roster_pins", Settings.USER,
		func() -> Dictionary: return explorer.account_screen.pin_settings() if explorer.account_screen != null else {},
		func(kept: Dictionary) -> void:
			if explorer.account_screen != null:
				explorer.account_screen.restore_pins(kept))
	store.section(&"room_autoresize", Settings.CHARACTER, func() -> Dictionary: return {"room_autoresize": explorer.hud.info.autoresize},
		func(kept: Dictionary) -> void: explorer.hud.info.set_autoresize(TypedRead.flag(kept, "room_autoresize", true)))
	store.section(&"room_props_info", Settings.CHARACTER, func() -> Dictionary: return {"room_props_info": explorer.hud.info.notes_lines.wanted},
		func(kept: Dictionary) -> void: explorer.hud.info.set_room_props_shown(TypedRead.flag(kept, "room_props_info", false)))
	store.section(&"room_modern_view", Settings.CHARACTER, func() -> Dictionary: return {"room_modern_view": explorer.hud.info.modern_mode},
		func(kept: Dictionary) -> void: explorer.hud.info.set_modern_mode(TypedRead.flag(kept, "room_modern_view", false)))
	store.section(&"minimap", Settings.CHARACTER, explorer.hud.minimap.corner_settings, explorer.hud.minimap.restore_corner_settings)
	store.section(&"spiders", Settings.CHARACTER, func() -> Dictionary: return {SpiderComfort.PREF: SpiderComfort.ladybirds},
		func(kept: Dictionary) -> void: explorer.profiles_controller.set_spiders_as_ladybirds(TypedRead.flag(kept, SpiderComfort.PREF, false)))
	store.section(&"transcript", Settings.CHARACTER,
		func() -> Dictionary: return {"transcript_descriptions": explorer.session_controller.transcript.shown,
			"transcript_boards": explorer.session_controller.transcript.show_boards,
			"transcript_stat": explorer.session_controller.transcript.show_stat},
		func(kept: Dictionary) -> void:
			explorer.session_controller.transcript.set_descriptions_shown(TypedRead.flag(kept, "transcript_descriptions", false))
			explorer.session_controller.transcript.set_boards_shown(TypedRead.flag(kept, "transcript_boards", false))
			explorer.session_controller.transcript.set_stat_shown(TypedRead.flag(kept, "transcript_stat", true)))
	store.section(&"comms_channels", Settings.CHARACTER,
		func() -> Dictionary:
			var feed: CommsFeed = explorer.readers.comms_feed
			return feed.shown_settings() if feed != null else {},
		func(kept: Dictionary) -> void:
			var feed: CommsFeed = explorer.readers.comms_feed
			if feed != null:
				feed.restore_shown(kept))
	store.section(&"profile_view", Settings.CHARACTER, explorer.profiles_controller.view_prefs,
		explorer.profiles_controller.restore_view_prefs, PackedStringArray(["first_person"]))

static func wire_controllers(explorer: MapExplorer) -> void:
	explorer.start_controller.session_controller = explorer.session_controller
	explorer.start_controller.profiles_controller = explorer.profiles_controller
	explorer.start_controller.loading_panel = explorer.loading_panel
	explorer.start_controller.guide = explorer.guide
	explorer.loading_panel.gate = explorer.hud.gate
	explorer.loading_panel.let_in_offered = explorer.startup_watch.warmup.offers_let_in
	explorer.loading_panel.let_in = explorer.startup_watch.warmup.let_in
	explorer.startup_watch.warmup.place = func() -> String:
		return explorer.body_view.body_room if explorer.body_view != null else "-"
	explorer.hud.info.place_art.loader = KitLoad.late
	explorer.zones.places.loader = KitLoad.late
	explorer.zones.camera = explorer.camera_controller
	var cameras: CameraController = explorer.camera_controller
	cameras.walker = explorer.walker
	cameras.discovery = explorer.discovery
	var body: Contexts.BodyContext = explorer.contexts.body
	body.host_set_zoom_base = func(value: float) -> void: explorer.zoom_base = value
	body.host_set_facing = func(value: Vector3) -> void: explorer.body_facing = value
	body.host_set_view_mode = func(mode: StringName) -> void: explorer.view_mode = mode
	body.host_view_mode = func() -> StringName: return explorer.view_mode
	body.travel_zoom = explorer.travel_zoom
	body.combat_camera = explorer.combat_camera
	cameras.bind_rig()
	explorer.contexts.session.host_link_open = func() -> bool: return explorer.link.is_open()
	body.timing = explorer.timing
	body.host_set_came_from = func(side: String) -> void: explorer.body_came_from = side
	body.host_set_underfoot_rock = func(on: bool) -> void:
		explorer.underfoot_rock = on
		explorer.rock_sweep = 0.0
	explorer.contexts.ui.host_refresh_present = explorer.refresh_present
	explorer.contexts.ui.objects_view = explorer.objects_view
	explorer.contexts.map.horizon_view = explorer.horizon_view
	var travel: Navigator = explorer.navigator
	travel.session_controller = explorer.session_controller
	travel.walker = explorer.walker
	travel.discovery = explorer.discovery
	travel.camera_controller = explorer.camera_controller
	listen_to_window(explorer, explorer.window)
	var session: Contexts.SessionContext = explorer.contexts.session
	session.host_link = func() -> MumeLink: return explorer.link
	session.host_auto_connect = func() -> bool: return explorer.auto_connect
	session.host_link_held = explorer.startup_watch.holds_link
	session.host_set_game_away = func(why: String) -> void: explorer.game_away = why
	session.host_set_last_position = func(payload: Dictionary) -> void: explorer.last_remote_position = payload
	session.host_set_remote_echo = func(on: bool) -> void: explorer.remote_echo = on
	explorer.contexts.ui.host_show_away = explorer.show_away
	explorer.contexts.ui.host_set_login_dialog = func(dialog: LoginDialog) -> void: explorer.login_dialog = dialog
	explorer.contexts.ui.host_set_account_screen = func(screen: AccountScreenScript) -> void: explorer.account_screen = screen
	var link_session: SessionController = explorer.session_controller
	link_session.console = explorer.console
	link_session.hud = explorer.hud
	link_session.group = explorer.group
	link_session.vitals = explorer.vitals
	link_session.room_chars = explorer.room_chars
	link_session.occupants = explorer.occupants
	link_session.collector = explorer.collector
	link_session.combat_feed = explorer.combat_feed
	link_session.room_event_feed = explorer.room_event_feed
	link_session.combat = explorer.combat
	link_session.combat_camera = explorer.combat_camera
	link_session.travel_zoom = explorer.travel_zoom
	link_session.rig = explorer.rig
	link_session.actor = explorer.actor
	link_session.objects_view = explorer.objects_view
	link_session.xml_stream = explorer.xml_stream
	link_session.scout = explorer.scout
	link_session.weather = explorer.weather
	link_session.weather_view = explorer.weather_view
	link_session.lighting = explorer.lighting
	link_session.ground_cover = explorer.ground_cover
	link_session.world_clock = explorer.world_clock
	link_session.socials = explorer.socials
	link_session.social_feed = explorer.social_feed
	link_session.lifecycle = explorer.lifecycle
	link_session.mob_db = explorer.mob_db
	link_session.level_request = explorer.level_request
	link_session.char_sheet = explorer.char_sheet
	link_session.char_modes = explorer.char_modes
	link_session.examine_popup = explorer.examine_popup
	link_session.main_menu = explorer.main_menu
	explorer.main_menu.client_port = explorer.client_port
	link_session.commands = explorer.commands
	link_session.navigator = explorer.navigator
	link_session.discovery = explorer.discovery
	link_session.camera_controller = explorer.camera_controller
	link_session.profiles_controller = explorer.profiles_controller
	explorer.inspector.root = explorer
	explorer.inspector.error_ring = explorer.error_ring
	explorer.inspector.rules = explorer.commands.engine
	explorer.game_hands.root = explorer
	explorer.game_hands.session_controller = explorer.session_controller
	explorer.game_hands.commands = explorer.commands
	explorer.commands.scripts.visited = func() -> bool: return explorer.game_hands.visited()
	explorer.commands.hands = explorer.game_hands
	explorer.client_port.submit = explorer.session_controller.submit_typed
	explorer.client_port.echoes = explorer.contexts.session.remote_echo
	explorer.client_port.waits = explorer.session_controller.connect_wait_words
	explorer.client_port.said.connect(func(text: String, bad: bool) -> void: explorer.console.write_notice(text, "#ef2929" if bad else ""))
	explorer.console.shown.connect(explorer.client_port.hear)
	explorer.console.line_shown.connect(explorer.client_port.hear_own)
	explorer.commands.engine.mmapper.remember = func() -> void: explorer.contexts.ui.remember_settings()
	var map: Contexts.MapContext = explorer.contexts.map
	map.host_map_path = func() -> String: return explorer.map_path
	map.host_overlay_path = func() -> String: return explorer.overlay_path
	map.host_set_overlay_path = func(path: String) -> void: explorer.overlay_path = path
	map.host_set_overlay = func(adopted: MapOverlay) -> void: explorer.overlay = adopted
	map.host_set_map_path = func(path: String) -> void: explorer.map_path = path
	map.host_set_loading = func(on: bool) -> void: explorer.loading = on
	map.host_set_catalogue = func(catalogue: MapCatalogue) -> void: explorer.catalogue = catalogue
	map.host_world_surface = func() -> Variant: return explorer.world_surface
	map.host_set_world_surface = func(surface: Variant) -> void: explorer.world_surface = surface
	map.host_take_places = explorer.take_places
	map.host_replace_window = func(fresh: MapWindow) -> void:
		fresh.take_budget(explorer.window.budget)
		explorer.remove_child(explorer.window)
		explorer.window.queue_free()
		explorer.window = fresh
		explorer.add_child(fresh)
		listen_to_window(explorer, fresh)
	var ui: Contexts.UiContext = explorer.contexts.ui
	ui.props_report = explorer.props_report
	ui.host_set_profile_screen = func(screen: ProfileScreen) -> void: explorer.profile_screen = screen
	ui.host_bind_profile_store = func(store: ProfileStore) -> void: store.bind(explorer)
	var start: Contexts.StartContext = explorer.contexts.start
	start.host_worker = func() -> Thread: return explorer.worker
	start.host_set_worker = func(thread: Thread) -> void: explorer.worker = thread
	start.host_start_view_mode = func() -> StringName: return explorer.start_view_mode
	start.host_set_start_view_mode = func(mode: StringName) -> void: explorer.start_view_mode = mode
	start.host_initial_reference = func() -> String: return explorer.initial_reference
	start.host_set_initial_reference = func(reference: String) -> void: explorer.initial_reference = reference
	start.host_auto_load = func() -> bool: return explorer.auto_load
	session.host_set_profile = func(chosen: Dictionary) -> void: explorer.profile = chosen
	session.host_set_profiles = func(store: ProfileStore) -> void: explorer.profiles = store
	session.host_set_knowledge = func(node: ProfileKnowledgeScript) -> void: explorer.knowledge = node
	session.host_set_race_table = func(table: ProfileRacesScript) -> void: explorer.race_table = table
	session.host_set_mume_upstream = func(state: String) -> void: explorer.mume_upstream = state
	var loader: StartupWatch = explorer.startup_watch
	loader.map_match = explorer.readers.map_match
	loader.startup = explorer.startup
	loader.session_controller = explorer.session_controller
	loader.navigator = explorer.navigator
	loader.discovery = explorer.discovery
	loader.camera_controller = explorer.camera_controller
	loader.zones = explorer.zones
	loader.mob_panel = explorer.mob_panel
	loader.room_menu = explorer.room_menu
	var players: ProfilesController = explorer.profiles_controller
	players.start_controller = explorer.start_controller
	players.session_controller = explorer.session_controller
	players.discovery = explorer.discovery
	players.main_menu = explorer.main_menu
	players.navigator = explorer.navigator
	players.camera_controller = explorer.camera_controller
	players.commands = explorer.commands
	players.loading_panel = explorer.loading_panel
	var runner: CommandRunner = explorer.commands
	runner.session_controller = explorer.session_controller
	runner.input_controller = explorer.input_controller
	runner.main_menu = explorer.main_menu
	runner.room_menu = explorer.room_menu
	runner.start_controller = explorer.start_controller
	runner.thing_card = explorer.thing_card
	runner.own_card = explorer.own_card
	runner.ground_loot = explorer.ground_loot
	runner.land_zones = explorer.zones
	runner.examine_popup = explorer.examine_popup
	explorer.walker.camera_controller = explorer.camera_controller
	var input: InputController = explorer.input_controller
	input.commands = explorer.commands
	input.session_controller = explorer.session_controller
	input.camera_controller = explorer.camera_controller
	input.navigator = explorer.navigator
	input.steps.walker = explorer.walker
	input.steps.navigator = explorer.navigator
	input.room_menu = explorer.room_menu
	input.thing_card = explorer.thing_card
	input.profiles_controller = explorer.profiles_controller
	input.search = explorer.search
	input.mob_panel = explorer.mob_panel
	input.collector = explorer.collector
	input.map_picker = explorer.map_picker
	var found: DiscoveryController = explorer.discovery
	found.knowledge_reset.connect(runner.clear_place_context)
	found.knowledge_reset.connect(explorer.room_menu.close)
	found.walker = explorer.walker
	found.zones = explorer.zones
	found.navigator = explorer.navigator
	found.mob_panel = explorer.mob_panel
	found.main_menu = explorer.main_menu
	found.camera_controller = explorer.camera_controller
	var main: MainMenu = explorer.main_menu
	var loading: LoadingPanel = explorer.loading_panel
	main.settings_visibility_changed.connect(func(shown: bool) -> void:
		if shown and loading.details.visible:
			loading.toggle_details())
	main.session_controller = explorer.session_controller
	main.profiles_controller = explorer.profiles_controller
	main.camera_controller = explorer.camera_controller
	main.input_controller = explorer.input_controller
	main.commands = explorer.commands
	main.discovery = explorer.discovery
	main.navigator = explorer.navigator
	main.mob_panel = explorer.mob_panel
	var menu: RoomMenu = explorer.room_menu
	menu.commands = explorer.commands
	menu.walker = explorer.walker
	menu.navigator = explorer.navigator
	menu.camera_controller = explorer.camera_controller
	menu.land_zones = explorer.zones
	menu.search = explorer.search

static func listen_to_window(explorer: MapExplorer, window: MapWindow) -> void:
	window.room_dressed.connect(explorer.navigator.room_dressed)
	window.building_place.connect(func(place: String, rooms: int) -> void:
		explorer.flash("Building %s: %d rooms…" % [place, rooms]))
