class_name MapExplorer
extends Node3D

const TextureStream = preload("res://src/runtime/render/texture_stream.gd")
var texture_stream := TextureStream.new()

var catalogue: MapCatalogue
var layout: MapLayout:
	get:
		return catalogue.layout if catalogue != null else null
var overlay := MapOverlay.new()
var place_labels := PlaceLabelView.new()

func _init() -> void:
	HeldNodes.own(self)

func space_shown(id: StringName) -> bool:
	return DiscoveryPolicy.of(catalogue).space_drawn(catalogue, id)

func place_of(cand: Dictionary) -> Vector3:
	var stand: Vector2 = cand["stand"]
	var cell: Vector2 = cand["stand"] if stand != Vector2.INF else cand["cell"]
	var origin: Vector3i = window.origin
	var y: float = rig.focus.y
	if world_terrain != null and not world_terrain.overview and layout != null and layout.ground != null:
		y = layout.ground.at(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	return Vector3((cell.x - origin.x) * Grid.SIZE, y + PlaceLabelView.LIFT, -(cell.y - origin.y) * Grid.SIZE)

func take_places(candidates: Array[Dictionary]) -> void:
	place_labels.set_places(candidates)

const ExitLinesScript = preload("res://src/runtime/world/exit_lines.gd")
var window := MapWindow.new()
var rig := OrbitRig.new()
var lighting := MapLighting.new()
var actor := EntityView.new()
var ghost := EntityView.new()
var timing := MovementTiming.new()
var travel_zoom := TravelZoom.new()
var zoom_base: float = 21.0
var contexts := Contexts.new()
var camera_controller: CameraController = CameraController.new(contexts)
var body_view: BodyView = contexts.body_view
var body_came_from: String = ""
var body_facing := Vector3(0.0, 0.0, -1.0)
var dial := DialFollow.new()
var _canopy_open: float = -1.0
var view_mode: StringName = CameraController.HIGH_VIEW
var first_person: bool:
	get: return view_mode == CameraController.FIRST_PERSON
var fps := FirstPersonView.new()
const CarriedLight = preload("res://src/runtime/bodies/carried_light.gd")
const HorizonViewScript = preload("res://src/runtime/world/horizon_view.gd")
var horizon_view: HorizonViewScript = HorizonViewScript.new()
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
var world_surface: WorldSurfaceScript
var world_terrain: WorldTerrainScript = WorldTerrainScript.new()
var start_view_mode: StringName = &""
var worker: Thread
var loading: bool = false
var startup := StartupMonitor.new(RendererChoice.summary)
var loading_panel := LoadingPanel.new()
var closing_panel := ClosingPanel.new()
var _window_pacing: UnseenWindow
var readers := SessionReaders.build(ReactionRules.shipped())
var startup_watch: StartupWatch = StartupWatch.new(contexts)
var render_scale := RenderScale.new()
var auto_load: bool = true
var persist_settings: bool = true
var renderer_choice: String = "auto"
var settings := Settings.new()
const SHIPPED_MAP: String = "res://data/map"
var map_path: String = ""
var overlay_path: String = ""
var initial_reference: String = ""
var search := LineEdit.new()
var results := OptionButton.new()
var map_picker := FileDialog.new()
var hud := Hud.new()
var link := MumeLink.new()
var early_picture: EarlyPicture
var lifecycle := SessionLifecycle.new()
var console := ConsolePanel.new()
var room_chars: RoomChars = readers.room_chars
var occupants := RoomOccupants.new()
var xml_stream := XmlStream.new()
var room_objects: GroundItems = readers.room_objects
var objects_view := GroundItemsView.new()
var vitals: CharVitals = readers.vitals
var char_sheet: CharSheet = readers.char_sheet
var char_modes: CharModes = readers.char_modes
var level_request: CharLevelRequestScript = CharLevelRequestScript.new()
var world_clock: WorldClock = readers.world_clock
var weather: WeatherState = readers.weather
var weather_view := WeatherView.new()
var ground_cover := GroundCover.new(readers.map_match)
var group: GroupState = readers.group
var session_controller: SessionController = SessionController.new(readers, contexts)
var error_ring: ErrorRing = ErrorRing.new()
var _error_ring_added: bool = false
var inspector := Inspector.new(contexts)
var client_port := ClientPort.new()
var game_hands := GameHands.new(contexts, inspector, client_port)
var world_hover := WorldHover.new()
var mob_db: MobDatabase = readers.mob_db
var combat_feed: CombatFeed = readers.combat_feed
var combat := CombatDirector.new()
var combat_camera := CombatCamera.new()
var social_feed := SocialFeed.new()
var room_event_feed: RoomEventFeed = readers.room_event_feed
var socials := SocialDirector.new()
var collector := Collector.new(readers.classifier())
var scout := ZoneScout.new()
var mob_panel := MobPanel.new()
var mmapper_url: String = MumeLink.DEFAULT_URL
var mmapper_cli_override: bool = false
var link_setting: String = ""
var mume_host_setting: String = CoreTransport.DEFAULT_HOST
var mume_port_setting: int = CoreTransport.DEFAULT_PORT
var mume_tls_setting: bool = true
var mmapper_host_setting: String = LinkChoice.DEFAULT_MMAPPER_HOST
var mmapper_port_setting: int = LinkChoice.DEFAULT_MMAPPER_PORT
var auto_connect: bool = false
var remote_echo: bool = true
var last_remote_position: Dictionary = {}
var input_debug: bool = false
var room_context := PopupMenu.new()
var thing_card := ThingCard.new()
var own_card := OwnCard.new()
var ground_loot := GroundLoot.new()
var examine_popup := ExaminePopup.new()
var props_report := AcceptDialog.new()

var features: Array[Node] = []
var trade_windows: TradeWindows = null
var keepers: NotableMobsScript = null
var flag_sources: Array[Callable] = []
var context_providers: Array[Object] = []

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const ProfileKnowledgeScript = preload("res://src/runtime/profile/profile_knowledge.gd")
const CharLevelRequestScript = preload("res://src/runtime/session/char_level_request.gd")
const ProfileRacesScript = preload("res://src/runtime/profile/profile_races.gd")
const ProfileScreenScript = preload("res://src/runtime/hud/profile_screen.gd")
const AccountScreenScript = preload("res://src/runtime/hud/account_screen.gd")
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")
const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")
var navigator: Navigator = Navigator.new(contexts)
var profiles_controller: ProfilesController = ProfilesController.new(contexts)
var start_controller: StartController = StartController.new(contexts)
var guide := Guide.new()
var restarting: bool = false
var profiles: ProfileStoreScript
var profile: Dictionary = {}
var knowledge: ProfileKnowledgeScript
var discovery: DiscoveryController = DiscoveryController.new(contexts)
var zones: ZoneController = ZoneController.new(contexts)
var race_table: ProfileRacesScript
var profile_screen: ProfileScreenScript
var account_screen: AccountScreenScript
var login_dialog: LoginDialog
var mume_upstream: String = ""
var input_controller: InputController = InputController.new(contexts)
var commands: CommandRunner = CommandRunner.new(contexts)
func _input(event: InputEvent) -> void: input_controller._input(event)
func _unhandled_input(event: InputEvent) -> void: input_controller._unhandled_input(event)
func _unhandled_key_input(event: InputEvent) -> void: input_controller._unhandled_key_input(event)
var main_menu: MainMenu = MainMenu.new(contexts)
var room_menu: RoomMenu = RoomMenu.new(contexts, room_context)
var game_away: String = ""

var walker: Walker = Walker.new(contexts)

func _enter_tree() -> void:
	ShippedFonts.seal()
	if not _error_ring_added and get_tree().current_scene == self:
		OS.add_logger(error_ring)
		_error_ring_added = true

func prioritize_play(budget: FrameBudget) -> void:
	FrameBudget.begin(&"session.present")
	console.flush_render()
	session_controller.flush_facts()
	var facts: ActionFacts = readers.actions.current_facts()
	var fight: bool = facts.engaged() or facts.room_fight == ActionFacts.YES or facts.position == "fighting"
	var known: bool = facts.enemy_here != ActionFacts.UNSAID and facts.room_fight != ActionFacts.UNSAID and facts.fighting != ActionFacts.UNSAID
	budget.pacing.update(Time.get_ticks_usec(), link.is_open(), facts.enemy_here == ActionFacts.YES, fight, known, budget.delays)
	FrameBudget.end(&"session.present")

func render_snapshot() -> Dictionary:
	var context: Dictionary = startup.memory_now()
	if texture_stream.attached:
		context["graphics_memory_bytes"] = texture_stream.memory.snapshot()
	if world_terrain != null and world_terrain.place != null:
		var land := world_terrain.place as LandPlace
		context["terrain"] = {"idle": land.settled(), "layers": land.tiles.pushed_total, "detail": GraphicsSettings.live_land_detail()}
	context.merge(RenderSnapshot.preferences(get_window()))
	context.merge(RenderSnapshot.scene_settings(lighting.environment, lighting.sun))
	context.merge({"room": window.current, "settled": startup.is_settled(),
		"cache": window.cache.counters(), "play": play_snapshot(),
		"props": GraphicsSettings.live_prop_detail(),
		"tree_shadows": GraphicsSettings.live_tree_shadows(), "cascades": GraphicsSettings.live_cascades(),
		"land_detail": GraphicsSettings.live_land_detail(),
		"warming": lighting.feature_warm.groups() if lighting.feature_warm.running() else PackedStringArray()})
	return context

func play_snapshot() -> Dictionary:
	var facts: ActionFacts = readers.actions.current_facts()
	var state: Dictionary = {"online": link.is_open(), "enemy_here": facts.enemy_here,
		"room_fight": facts.room_fight, "fighting": facts.fighting, "pinned": facts.pinned}
	if is_instance_valid(window):
		state.merge(KitLoad.play_stats())
		state.merge(window.ladder.visible_replacements())
		state.merge(window.sides.stream_stats())
		state.merge({"hot_reads": window.warmer.hot_reads, "route_reads": window.warmer.route_reads,
			"rooms_pending": window.pending.size(), "shell_queue": window.ladder.shells_waiting(),
			"prop_queue": window.ladder.props_waiting(), "props_replaced": window.ladder.props_replaced,
			"models_in_flight": KitLoad.in_flight(), "room_rung": window.ladder.rung_of(window.current)})
	return state

func _gpu_usec() -> int:
	var budget: FrameBudget = FrameBudget.shared()
	return budget.gpu_usec() if budget != null else -1


func _ready() -> void:
	if get_tree().current_scene == self:
		var migrated: String = UserDataMigration.at_start(GraphicsSettings.SECTION)
		if not migrated.is_empty():
			print(migrated)
		var io: IoQueue = IoQueue.install(get_tree().root)
		game_log = GameLog.made()
		OS.add_logger(game_log)
		if "--gpu-telemetry" in OS.get_cmdline_user_args():
			add_child(preload("res://src/runtime/core/gpu_telemetry.gd").new())
		watchdog = Watchdog.install(self, game_log)
		if KitLoad.playing():
			KitLoad.history().open(FindsShare.world_key)
		io.quiet_source = func() -> bool:
			return not link.is_open() or vitals.position() in ["resting", "sleeping"]
	texture_stream.memory.shared = MemoryBudget.shares_memory(RenderingServer.get_video_adapter_type())
	texture_stream.memory.physical = TypedRead.int_of(OS.get_memory_info(), "physical", -1)
	texture_stream.memory.low_water = MemoryBudget.low_water(texture_stream.memory.physical)
	texture_stream.memory.host_available = MemoryBudget.available_bytes
	texture_stream.start(get_tree())
	AntiAliasing.lay(get_viewport(), AntiAliasing.for_run(OS.get_cmdline_user_args()))
	render_scale.gpu_source = _gpu_usec
	render_scale.watch(get_tree(), func() -> bool: return not contexts.map.starting())
	render_scale.set_dynamic(RenderScale.dynamic_for_run(OS.get_cmdline_user_args()))
	var session: Contexts.SessionContext = contexts.session
	session.link = link
	session.room_objects = room_objects
	session.room_chars = room_chars
	session.occupants = occupants
	session.group = group
	session.collector = collector
	session.vitals = vitals
	vitals.status_changed.connect(discovery.follow_race)
	vitals.character_named.connect(discovery.count_room_stood_in.bind(false))
	session.char_sheet = char_sheet
	session.char_modes = char_modes
	session.skills = session_controller.skills
	session.readers = readers
	session.quiet = session_controller.quiet
	session.mob_db = mob_db
	session.host_race_table = func() -> ProfileRacesScript: return race_table
	session._profile = func() -> Dictionary: return profile
	session._remote_echo = func() -> bool: return remote_echo
	session._mume_upstream = func() -> String: return mume_upstream
	session._last_position = func() -> Dictionary: return last_remote_position
	session.lifecycle = lifecycle
	session.host_game_away = func() -> String: return game_away
	session.host_mmapper_url = func() -> String: return mmapper_url
	session.host_mmapper_fixed = func() -> bool: return mmapper_cli_override
	session.host_choose_link = choose_link
	session.host_connection_settings = connection_settings
	session.host_set_connection_settings = update_connection_settings
	session.host_profiles = func() -> ProfileStore: return profiles
	session.host_knowledge = func() -> ProfileKnowledgeScript: return knowledge
	contexts.host_persist = func() -> bool: return persist_settings
	var body: Contexts.BodyContext = contexts.body
	body.fps = fps
	body.actor = actor
	body.ghost = ghost
	body.rig = rig
	body.look = camera_controller.look
	body.bind_ports(func() -> String: return body_view.body_room, func() -> Vector3: return body_facing,
		func() -> String: return body_came_from, walker.player_spot)
	body.host_zoom_base = func() -> float: return zoom_base
	var ui: Contexts.UiContext = contexts.ui
	ui.hud = hud
	var paint_exit_lines := func() -> void: window.exit_lines.set_colour(UiTheme.live(ExitLinesScript.COLOUR_TOKEN))
	hud.palette.changed.connect(paint_exit_lines)
	paint_exit_lines.call()
	ui.features = features
	ui.context_providers = context_providers
	ui.flag_sources = flag_sources
	ui.console = console
	ui.status.told.connect(func(words: String, colour: String) -> void: readers.comms_feed.on_system(words, colour, ui.status.text_bold))
	ui.status.told.connect(func(words: String, colour: String) -> void: hud.show_status(words, colour, ui.status.text_bold))
	CommandStates.of(link).ended.connect(func(press: CommandPress) -> void:
		var words: String = CommandButton.words_above(press)
		if not words.is_empty():
			ui.status.say(words, HudStyle.markup_colour(CommandButton.token_of(press))))
	ui.host_discovery_enabled = discovery.discovery_enabled
	ui.host_trade_windows = func() -> Object: return trade_windows
	ui._add_feature = add_feature
	ui._pickers_open = input_controller.pickers_open
	ui._profile_open = profiles_controller.profile_open
	ui._end_peek = navigator.end_peek
	ui._trade_running = trade_running
	ui._collecting_changed = session_controller.collecting_changed
	ui._command_pending = console.has_unsent_text
	ui.host_keepers = func() -> NotableMobsScript: return keepers
	ui.host_profile_screen = func() -> ProfileScreen: return profile_screen
	ui.results = results
	ui.search = search
	ui.map_picker = map_picker
	lighting.window_seen = RoomGlazing.seen
	ui.lighting = lighting
	ui.ground_cover = ground_cover
	ui.host_remember_settings = remember_settings
	ui.host_theory_mobs = theory_mobs
	ui.host_set_theory_mobs = set_theory_mobs
	ui.host_renderer_choice = func() -> String: return renderer_choice
	ui.host_set_renderer_choice = func(choice: String) -> void: renderer_choice = choice
	ui.room_context = room_context
	ui.host_input_debug = func() -> bool: return input_debug
	ui.host_login_dialog = func() -> LoginDialog: return login_dialog
	ui.host_account_screen = func() -> AccountScreenScript: return account_screen
	ui.host_viewport = get_viewport
	ui.host_add_node = add_child
	contexts.commands.sink = session_controller.sink
	contexts.commands._send_to_mume = session_controller.sink.send
	contexts.commands.send_dialog_through(session_controller.sink.send_dialog)
	contexts.commands._send_auto = session_controller.sink.send_auto
	contexts.commands._press = session_controller.actions.press
	contexts.commands.stop_reason = func() -> String: return str(session_controller.actions.last_notice.get("line", ""))
	contexts.commands._run = func(command: String) -> void: commands.run(command)
	contexts.commands.host_pick_name = func(label: String, command: String, taker: Callable) -> void: commands.pick_name(label, command, taker)
	contexts.commands.host_prompt_opener = func(template: String, opener: Callable) -> void: commands.prompt_openers[template] = opener
	contexts.map._catalogue = func() -> MapCatalogue: return catalogue
	contexts.map._overlay = func() -> MapOverlay: return overlay
	contexts.map._window = func() -> MapWindow: return window
	contexts.map.host_current = func() -> String: return body_view.current
	contexts.map.host_loading = func() -> bool: return loading
	contexts.map.host_starting = func() -> bool: return loading or not startup.is_settled()
	contexts.map.host_world_ready = func() -> bool:
		return not loading and not hud.minimap.preparing() and not startup_watch.warmup.holds_play() and not startup.running_besides(StartupMonitor.GRAPHICS)
	contexts.map.host_start_progress = func() -> float: return StartupMonitor.progress_of(startup.snapshot())
	contexts.map.terrain = world_terrain
	contexts.map.zones = zones.book
	contexts.ui.combat = combat
	contexts.ui.sound = SoundEngine.new(SoundSettings.new(GraphicsSettings.CFG, persist_settings))
	contexts.ui.host_flash = flash
	contexts.ui.host_update_room_details = update_room_details
	ExplorerRoot.wire_controllers(self)
	window.budget.play_source = play_snapshot
	window.budget.history.source = render_snapshot
	window.budget.play_turn = prioritize_play
	combat_feed.blow.connect(window.budget.pacing.blow)
	PackageRouter.of(link).on_terminal(window.budget.delays.terminal_output)
	early_picture = EarlyPicture.new(link, window.budget, contexts.map.host_world_ready)
	add_child(early_picture)
	add_child(KeyLook.new())
	add_child(window)
	add_child(rig)
	add_child(fps)
	if get_tree().current_scene == self:
		_ensure_window_pacing()
	add_child(horizon_view)
	add_child(world_terrain)
	add_child(place_labels)
	rig.max_zoom = 12000
	rig.right_click_enabled = true
	rig.land = camera_controller.land_under
	rig.rock = camera_controller.rock_between
	rig.right_clicked.connect(room_menu.click_world)
	rig.middle_clicked.connect(func(_point: Vector2) -> void: camera_controller.reset_view())
	add_child(actor)
	actor.configure(Color(0.24, 0.8, 0.82), "")
	actor.marks.set_bond(EntityView.Bond.SELF)
	if GraphicsSettings.trial_lantern():
		actor.set_carried_light(CarriedLight.TRIAL)
		lighting.set_carried_light_color(CarriedLight.light_color(CarriedLight.TRIAL))
	actor.visible = false
	add_child(ghost)
	ghost.configure(Color(0.62, 0.9, 1.0), "")
	ghost.marks.set_spirit(true)
	ghost.visible = false
	add_child(occupants)
	occupants.visible = false
	occupants.database = mob_db
	contexts.ui.host_refresh_marks = occupants.mark_all
	mob_db.changed.connect(func(_key: String) -> void: contexts.ui.refresh_sightings())
	occupants.rigs.spread = true
	occupants.zones.open(occupants, persist_settings, func() -> String: return body_view.body_room, func() -> MapCatalogue: return catalogue, func() -> MapWindow: return window)
	add_child(objects_view)
	objects_view.visible = false
	objects_view.bind(room_objects)
	window.extra_tooltip_targets = [objects_view.pile, objects_view.herbs]
	var mobs_path: String = MobDatabase.DEFAULT_PATH
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--mmapper="):
			mmapper_url = argument.trim_prefix("--mmapper=")
			mmapper_cli_override = true
			auto_connect = true
		elif argument.begins_with("--mobs="):
			mobs_path = argument.trim_prefix("--mobs=")
	settings.persist = persist_settings
	var kept: Dictionary = settings.load_user() if persist_settings or auto_load else {}
	ExplorerRoot.register_settings(self)
	if persist_settings:
		settings.restore_one(&"link", kept)
	if link.transport == null and not link is OfflineLink:
		print(LinkChoice.of(OS.get_cmdline_user_args(), link_setting, OS.has_feature("web"),
			str(ProjectSettings.get_setting(LinkChoice.DEFAULT_SETTING, "websocket")), connection_defaults()).apply(link))
	mob_db.persist = persist_settings
	mob_db.load_file(mobs_path)
	add_child(mob_db)
	if persist_settings:
		console.load_history(ConsolePanel.HISTORY_FILE)
	FrameBudget.begin(&"boot.lighting")
	setup_lighting()
	FrameBudget.end(&"boot.lighting")
	FrameBudget.begin(&"boot.ui")
	setup_ui()
	FrameBudget.end(&"boot.ui")
	FrameBudget.begin(&"boot.link")
	session_controller.setup_link()
	lifecycle.on_session_state(SessionLifecycle.Stage.CONTROL, startup_watch.note_session)
	FrameBudget.end(&"boot.link")
	FrameBudget.begin(&"boot.features")
	ExplorerRoot.add_features(self)
	FrameBudget.end(&"boot.features")
	get_tree().auto_accept_quit = false
	if "--input-debug" in OS.get_cmdline_user_args():
		get_viewport().gui_focus_changed.connect(func(node: Control) -> void:
			print("[focus] -> ", node.get_class(), " ", node.name))
		input_debug = true
	if auto_load:
		FrameBudget.begin(&"boot.settings")
		settings.restore(Settings.USER, kept)
		FrameBudget.end(&"boot.settings")
		main_menu.load_key_layers()
		if not MapSeed.is_seed(map_path):
			map_path = SHIPPED_MAP
		for argument: String in OS.get_cmdline_user_args():
			if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
			elif argument == "--developer": hud.menu.registry.set_developer(true)
			elif argument == "--theory-mobs": set_theory_mobs(true)
			elif argument.begins_with("--overlay="): overlay_path = argument.trim_prefix("--overlay=")
			elif argument.begins_with("--room="): initial_reference = argument.trim_prefix("--room=")
		print(MemoryBudget.words(MemoryBudget.read()))
		restarting = RendererChoice.check_at_start(self, kept, texture_stream.memory.heap)
		if texture_stream.attached:
			texture_stream.quality = GraphicsSettings.live_model_textures()
		if restarting:
			pass
		elif MapSeed.is_seed(map_path):
			startup_watch.begin_load(map_path, overlay_path)
		else:
			startup_watch.no_load()
			contexts.ui.tell("Map not found. Type #loadmap to choose a map folder.")
	FrameBudget.begin(&"boot.profiles")
	profiles_controller.start_profiles()
	FrameBudget.end(&"boot.profiles")
	lighting.settings_changed.connect(remember_settings)
	combat.fx.settings_changed.connect(remember_settings)
	hud.frame.show_vitals(vitals)

func add_feature(node: Node) -> void:
	if node.has_method("bind_contexts"):
		node.call("bind_contexts", contexts)
	features.append(node)
	add_child(node)

func show_away() -> void:
	actor.visible = false
	occupants.visible = false
	objects_view.visible = false
	update_room_details(true)

func setup_lighting() -> void:
	lighting.name = "MapLighting"
	lighting.warm_materials = WarmMaterials.drawn.bind(startup_watch.warmup)
	add_child(lighting)

func remember_settings() -> void:
	settings.save()

func choose_link(kind: String) -> void:
	if link.state != "disconnected" or link is OfflineLink:
		return
	link_setting = kind
	print(LinkChoice.picked(OS.get_cmdline_user_args(), kind, connection_defaults()).apply(link))
	hud.link.use(link.current_transport())
	remember_settings()

func connection_defaults() -> Dictionary:
	return {
		"mume_host": mume_host_setting,
		"mume_port": mume_port_setting,
		"mume_tls": mume_tls_setting,
	}

func connection_settings() -> Dictionary:
	return {
		"link": link_setting,
		"mume_host": mume_host_setting,
		"mume_port": mume_port_setting,
		"mume_tls": mume_tls_setting,
		"mmapper_host": mmapper_host_setting,
		"mmapper_port": mmapper_port_setting,
	}

func restore_connection_settings(kept: Dictionary) -> void:
	link_setting = TypedRead.text(kept, "link", "")
	var m_host: String = TypedRead.text(kept, "mume_host", CoreTransport.DEFAULT_HOST).strip_edges()
	mume_host_setting = m_host if not m_host.is_empty() else CoreTransport.DEFAULT_HOST
	mume_port_setting = clampi(TypedRead.int_of(kept, "mume_port", CoreTransport.DEFAULT_PORT), 1, 65535)
	mume_tls_setting = TypedRead.flag(kept, "mume_tls", true)
	var ws_host: String = TypedRead.text(kept, "mmapper_host", LinkChoice.DEFAULT_MMAPPER_HOST).strip_edges()
	mmapper_host_setting = ws_host if not ws_host.is_empty() else LinkChoice.DEFAULT_MMAPPER_HOST
	mmapper_port_setting = clampi(TypedRead.int_of(kept, "mmapper_port", LinkChoice.DEFAULT_MMAPPER_PORT), 1, 65535)
	if not mmapper_cli_override:
		mmapper_url = LinkChoice.mmapper_url_of(mmapper_host_setting, mmapper_port_setting)
	if link != null and link.state == "disconnected" and not link is OfflineLink:
		LinkChoice.of(OS.get_cmdline_user_args(), link_setting, OS.has_feature("web"),
			str(ProjectSettings.get_setting(LinkChoice.DEFAULT_SETTING, "websocket")), connection_defaults()).apply(link)
		if hud != null:
			hud.link.use(link.current_transport())

func update_connection_settings(patch: Dictionary) -> void:
	if patch.has("link"):
		link_setting = str(patch["link"])
	if patch.has("mume_host"):
		var h: String = str(patch["mume_host"]).strip_edges()
		mume_host_setting = h if not h.is_empty() else CoreTransport.DEFAULT_HOST
	if patch.has("mume_port"):
		mume_port_setting = clampi(TypedRead.int_of(patch, "mume_port", mume_port_setting), 1, 65535)
	if patch.has("mume_tls"):
		mume_tls_setting = TypedRead.flag(patch, "mume_tls", mume_tls_setting)
	if patch.has("mmapper_host"):
		var mh: String = str(patch["mmapper_host"]).strip_edges()
		mmapper_host_setting = mh if not mh.is_empty() else LinkChoice.DEFAULT_MMAPPER_HOST
	if patch.has("mmapper_port"):
		mmapper_port_setting = clampi(TypedRead.int_of(patch, "mmapper_port", mmapper_port_setting), 1, 65535)
	if not mmapper_cli_override:
		mmapper_url = LinkChoice.mmapper_url_of(mmapper_host_setting, mmapper_port_setting)
	if link != null and link.state == "disconnected" and not link is OfflineLink:
		var chosen: String = link_setting if not link_setting.is_empty() else LinkChoice.kind_of(link.current_transport())
		LinkChoice.picked(OS.get_cmdline_user_args(), chosen, connection_defaults()).apply(link)
		if hud != null:
			hud.link.use(link.current_transport())
	if start_controller != null and start_controller.phase == "choose":
		start_controller.show_link()
		start_controller.look_for_mmapper()
	remember_settings()

func view_settings() -> Dictionary:
	var kept_mode: StringName = view_mode if start_view_mode.is_empty() else start_view_mode
	if profiles_controller.loader_view_mode != null:
		kept_mode = StringName(TypedRead.text_of(profiles_controller.loader_view_mode))
	return {"view_mode": String(kept_mode), "new_characters": String(profiles_controller.new_character_view)}

func set_theory_mobs(on: bool) -> void:
	window.set_theory_mobs(on)
	if window.mobs != null:
		window.mobs.resolver = func(mob: Dictionary) -> Dictionary: return RoomOccupantsBodies.appearance_for(occupants, mob)
		window.mobs.yields = func() -> bool: return not navigator.free_travel()

func theory_mobs() -> bool:
	return window.mobs != null

func flash(text: String) -> void:
	contexts.ui.tell(text)
	hud.info.show_notice(text)

func _art_for_room(id: String) -> Dictionary:
	if catalogue == null or not catalogue.mapped(id):
		return {}
	var area_key: String = ZoneBook.key_of(catalogue.field(id, "area", ""))
	return hud.info.place_art.for_room(id, zones.book, area_key)

func _attach_art(dossier: Dictionary, id: String) -> Dictionary:
	var art: Dictionary = _art_for_room(id)
	if not art.is_empty():
		dossier["art"] = art
	return dossier

func open_room_details_for(id: String) -> void:
	if catalogue == null or not catalogue.room_table.has(id):
		return
	var dossier: Dictionary = _attach_art(RoomDossier.build(dossier_sources(), id), id)
	hud.info.open_details_for(dossier)

func _on_place_button_pressed() -> void:
	commands.run_bound("#place")

func _on_info_exit_clicked(direction: String, _door_name: String, is_door: bool, is_open: bool, button_index: int) -> void:
	if direction.is_empty():
		return
	if button_index == MOUSE_BUTTON_RIGHT and is_door:
		commands.run_bound("#way menu " + direction, {"place_room": hud.info.room_id_copied()})
	elif is_door and not is_open:
		commands.run_bound("#way toggle " + direction)
	elif button_index == MOUSE_BUTTON_LEFT and hud.info.confirm_way(direction):
		commands.run_bound(direction)

func update_room_details(away_first: bool = false) -> void:
	var no_room: bool = catalogue == null or body_view.current.is_empty() or not catalogue.room_table.has(body_view.current)
	if not game_away.is_empty() and (away_first or no_room):
		var words: Array = AwayWords.of(game_away)
		show_card(str(words[0]), str(words[1]))
		return
	var told: Dictionary = mume_room()
	if not told.is_empty():
		show_mume_room(told)
		return
	if no_room:
		show_card("", "")
		return
	if not catalogue.mapped(body_view.current):
		hud.info.show_room("Undiscovered", "Not discovered yet.", "", "")
		hud.info.show_flags(PackedStringArray())
		hud.info.show_exits([])
		hud.show_place_art({})
		main_menu.exit_entries = []
		return
	var room_exits: Dictionary = catalogue.room_table.exits(body_view.current)
	var shown_exits: Dictionary = catalogue.exits_of(body_view.current)
	DiscoveryPolicy.of(catalogue).found_doors_only = discovery.found_doors_only()
	var unfound: Dictionary = {}
	if DiscoveryPolicy.of(catalogue).enabled and not DiscoveryPolicy.of(catalogue).found_doors_only:
		shown_exits = shown_exits.duplicate()
		for direction: String in room_exits:
			if DiscoveryPolicy.of(catalogue).way_unknown(catalogue, body_view.current, direction):
				shown_exits[direction] = room_exits[direction]
				unfound[direction] = true
	var exits: Array[Dictionary] = []
	var entries: Array[Array] = []
	var order: Array = ["north", "east", "south", "west", "up", "down"]
	var directions: Array = shown_exits.keys()
	directions.sort_custom(func(a: Variant, b: Variant) -> bool:
		return (order.find(a) if a in order else 99) < (order.find(b) if b in order else 99))
	for direction: String in directions:
		var entry: Dictionary = shown_exits[direction]
		if unfound.has(direction):
			exits.append({"direction": direction, "door": true, "door_name": str(entry.get("door_name", "")),
				"flags": PackedStringArray(["hidden"]), "open": false})
			var hidden_way: String = direction
			entries.append([direction.capitalize() + " · hidden door", func() -> void:
				if session_controller.sink.driving() and not navigator.free_travel():
					session_controller.sink.send(hidden_way)
				else:
					flash("That door has not been found. Travel through it in MUME to discover what is beyond.")])
			continue
		if not DiscoveryPolicy.of(catalogue).exit_said(catalogue, body_view.current, direction):
			continue
		var targets: Array[String] = catalogue.room_table.leads(body_view.current, direction)
		var flags: PackedStringArray = ExitSigns.flag_words(catalogue, body_view.current, direction)
		if targets.is_empty():
			if BakedRooms.visible(catalogue, body_view.current, direction) and direction in order:
				exits.append({"direction": direction, "door": "DOOR" in entry["flags"],
					"door_name": str(entry.get("door_name", "")), "flags": flags, "open": false})
			continue
		var known: Array[String] = targets.filter(func(target: String) -> bool: return catalogue.mapped(target))
		if known.is_empty():
			var unknown_way: String = direction
			entries.append([direction.capitalize(), func() -> void:
				if session_controller.sink.driving() and not navigator.free_travel():
					session_controller.sink.send(unknown_way)
				else:
					flash("That room has not been discovered. Travel there in MUME to discover it.")])
		for target: String in known:
			var suffix: String = ""
			if BakedRooms.deathtrap(catalogue, target):
				suffix = " · DEATHTRAP — blocked"
			elif ExitSigns.says_one_way(catalogue, body_view.current, direction, target):
				suffix = " · one way"
			var road: Dictionary = KnownExits.road(catalogue, body_view.current, direction)
			suffix += " · " + str(road["classification"]) if not road.is_empty() else ""
			if KnownWays.secret_of(catalogue, body_view.current, direction):
				suffix += " · hidden door"
			var destination: String = target
			var way: String = direction
			entries.append([direction.capitalize() + " → " + catalogue.room_table.name_of(target) + suffix,
				func() -> void: navigator.follow_exit(way, destination)])
		exits.append({"direction": direction, "door": "DOOR" in entry["flags"],
			"door_name": KnownExits.door_name(catalogue, body_view.current, direction) if "DOOR" in entry["flags"] \
				else str(entry.get("door_name", "")),
			"flags": flags,
			"open": get_node_or_null("DoorState") != null and TypedRead.flag_of(get_node("DoorState").call("is_open",
				DoorStateScript.key_of(catalogue, body_view.current), direction))})
	hud.info.show_room(catalogue.room_table.name_of(body_view.current), catalogue.field(body_view.current, "description"), body_view.current,
		catalogue.room_table.server_of(body_view.current))
	var place: Array = DrawnPlace.place_of(catalogue.layout, body_view.current)
	var place_kind: String = place[0]
	var place_mmapper: Vector3i = place[1]
	var place_ours: Vector3i = place[2]
	var place_inside: String = place[3]
	var place_space: String = place[4]
	var shown_room: String = body_view.current
	hud.info.show_place(place_kind, place_mmapper, place_ours, place_inside, place_space, func() -> PackedStringArray:
		var policy := DiscoveryPolicy.of(catalogue)
		return DrawnPlace.about(catalogue.layout, shown_room, policy.visited, policy.enabled))
	hud.info.show_flags(room_flags(body_view.current))
	var place_slug: String = zones.place_for_room(catalogue, body_view.current)
	hud.show_place_art(_art_for_room(body_view.current) if place_slug.is_empty() else {}, place_slug, zones.places)
	hud.info.show_exits(exits, RoomNotes.of(catalogue, OverlayKeys.stable_key(catalogue, body_view.current)))
	main_menu.exit_entries = entries
	contexts.ui.refresh_present()

func mume_room() -> Dictionary:
	if body_view.body_placed() or body_view.peeking or not game_away.is_empty():
		return {}
	if not body_view.body_room.is_empty() and body_view.current != body_view.body_room:
		return {}
	return TypedRead.dict_of(readers.gmcp.last.get(Protocol.ROOM_INFO))

func show_mume_room(told: Dictionary) -> void:
	var order: Array = ["north", "east", "south", "west", "up", "down"]
	var exits: Array[Dictionary] = []
	var listed: Dictionary = TypedRead.dict_of(told.get("exits"))
	for given: Variant in listed:
		var direction: String = str(ExamineCapture.DIRECTIONS.get(str(given).to_lower(), str(given)))
		var exit: Dictionary = TypedRead.dict_of(listed[given])
		var words: PackedStringArray = []
		var flags: Variant = exit.get("flags", [])
		if flags is Array:
			for flag: Variant in flags:
				words.append(str(flag).to_lower())
		var door_name: String = str(exit.get("name", "")) if exit.get("name") is String else ""
		exits.append({"direction": direction, "door": "door" in words or not door_name.is_empty(),
			"door_name": door_name, "flags": words, "open": not "closed" in words and ("door" in words or not door_name.is_empty())})
	exits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (order.find(a["direction"]) if a["direction"] in order else 99) < (order.find(b["direction"]) if b["direction"] in order else 99))
	var server: int = MumeLink.id_number(told.get("id"))
	var server_text: String = str(server) if server >= 0 else ""
	hud.info.show_room(str(told.get("name", "")), str(told.get("desc", "")), "", server_text)
	var mume_place: String = zones.places.for_room(RoomKey.server(server_text)) if not server_text.is_empty() else ""
	hud.show_place_art({}, mume_place, zones.places)
	var kinds: PackedStringArray = []
	for field: String in ["terrain", "area"]:
		var said: String = str(told.get(field, "")) if told.get(field) is String else ""
		if not said.is_empty():
			kinds.append(said.capitalize() if field == "terrain" else said)
	hud.info.show_flags(kinds)
	hud.info.show_exits(exits)
	main_menu.exit_entries = []
	contexts.ui.refresh_present()

func show_card(title: String, line: String) -> void:
	hud.info.show_room(title, "", "", "")
	hud.info.show_flags(PackedStringArray())
	hud.show_place_art({})
	hud.info.show_exits([])
	hud.info.exits.text = "" if line.is_empty() else "[color=#%s]%s[/color]" % [HudStyle.ink(hud.info, &"text_dim").to_html(false), line]
	main_menu.exit_entries = []

var _height_story: HeightStory = null

func dossier_sources() -> RoomDossier.Sources:
	var sources := RoomDossier.Sources.new()
	if _height_story == null:
		_height_story = HeightStory.read()
	sources.story = _height_story
	sources.catalogue = catalogue
	sources.overlay = overlay
	sources.window = window if is_instance_valid(window) else null
	sources.door_state = get_node_or_null("DoorState") as DoorStateScript
	sources.exits = collector.exits
	sources.room_chars = room_chars
	sources.body_room = body_view.body_room
	sources.last_position = last_remote_position
	sources.notables = keepers.notables if keepers != null else {}
	return sources

func room_flags(id: String) -> PackedStringArray:
	var words: PackedStringArray = []
	var terrain: String = catalogue.field(id, "terrain")
	if not terrain.is_empty():
		words.append(terrain.capitalize())
	var said: Dictionary = {
		"light": {"DARK": "dark", "LIT": "lit"},
		"sundeath": {"SUNDEATH": "sunlit", "NO_SUNDEATH": "no sun"},
		"align": {"EVIL": "evil", "GOOD": "good"},
		"portable": {"NOT_PORTABLE": "no portal"},
		"ridable": {"RIDABLE": "ridable"},
	}
	for field: String in said:
		var kinds: Dictionary = said[field]
		var word: String = str(kinds.get(catalogue.field(id, field), ""))
		if not word.is_empty():
			words.append(word)
	for source: Callable in flag_sources:
		var extra: PackedStringArray = source.call(id)
		words.append_array(extra)
	return words

func refresh_present() -> void:
	if body_view.current.is_empty() and mume_room().is_empty():
		return
	if mume_room().is_empty() and (body_view.current != body_view.body_room or not (navigator.body_observed() or not game_away.is_empty())):
		hud.info.show_present(PackedStringArray(), PackedStringArray(), false)
		hud.info.show_undrawn(0)
		return
	var people: Array[Dictionary] = []
	var opponent: int = combat.targets.opponent_id()
	var targets := room_chars.exact_targets()
	for id: int in room_chars.order:
		var mob: Dictionary = room_chars.occupants.get(id, {})
		if not mob.is_empty() and not occupants.is_self(mob):
			var entry: Dictionary = InfoBar.person_entry(room_chars, id, targets[id], combat.sides, group, opponent, keeper_role(id, mob))
			entry["unexamined"] = occupants.unexamined(mob)
			people.append(entry)
	var objects: Array[Dictionary] = []
	var contents: RoomContentsScript = room_contents() as RoomContentsScript
	if room_objects.from_contents and contents != null:
		objects.assign(contents.objects.map(contents.with_looked))
	else:
		for name: String in room_objects.items:
			objects.append({"name": name})
	hud.info.show_present_entries(people, room_objects.fixed.without_inert(objects), true, contents == null or contents.seen)
	hud.info.show_undrawn(RoomOccupantsDrawn.undrawn(occupants))

func keeper_role(id: int, mob: Dictionary) -> String:
	var roles: Array[String] = keeper_roles(id, mob)
	return roles[0] if not roles.is_empty() else ""

func keeper_roles(id: int, mob: Dictionary) -> Array[String]:
	if keepers == null:
		return []
	return keepers.roles_seen_in_play(id, mob) if discovery.discovery_enabled() else keepers.offered_roles(id, mob)

func room_contents() -> Node:
	return readers.room_contents

func trade_running() -> bool:
	return trade_windows != null and trade_windows.state.busy()

var underfoot_rock: bool = false
var rock_sweep: float = 0.0
const ROCK_SWEEP_SECONDS: float = 0.3

func sweep_rock(delta: float) -> void:
	rock_sweep -= delta
	if rock_sweep > 0.0:
		return
	rock_sweep = ROCK_SWEEP_SECONDS
	for node: Node in [actor, ghost, occupants, objects_view]:
		RenderLayers.set_rock(node, underfoot_rock)

func _process(delta: float) -> void:
	FrameBudget.begin(&"explorer")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	sweep_rock(delta)
	if loading and worker != null and not worker.is_alive() and startup.may_open_view():
		var result: Dictionary = worker.wait_to_finish()
		worker = null
		startup_watch.finish_load(result)
	startup_watch.watch_startup()
	session_controller.watch_held_connect()
	walker.fit_to_room(delta)
	FrameBudget.begin(&"explorer.camera")
	input_controller.frame(delta)
	if not first_person:
		camera_controller.pace_zoom(delta)
		camera_controller.frame_view()
	FrameBudget.end(&"explorer.camera")
	FrameBudget.begin(&"explorer.areas")
	if world_terrain != null:
		var areas: float = camera_controller.area_amount()
		world_terrain.set_area_amount(areas)
		world_terrain.set_atlas_amount(CameraController.atlas_amount(window, body_view.current, rig, first_person,
			not loading and world_terrain.absolute and GraphicsSettings.live_atlas()))
		zones.frame(areas)
		if catalogue != null:
			place_labels.frame(camera_controller.far_share(), rig.camera, catalogue.mapped, space_shown, place_of, DiscoveryPolicy.of(catalogue).map_revision)
	FrameBudget.end(&"explorer.areas")
	FrameBudget.begin(&"explorer.pointer")
	if input_controller._context_button != MOUSE_BUTTON_NONE and (not first_person or hud.map_large):
		input_controller._context_button = MOUSE_BUTTON_NONE
	var eye: Camera3D = get_viewport().get_camera_3d()
	texture_stream.tick(eye)
	var heading: float = NAN
	if eye != null:
		var ahead: Vector3 = -eye.global_transform.basis.z
		if Vector2(ahead.x, ahead.z).length_squared() > 0.0001:
			heading = fposmod(atan2(ahead.x, -ahead.z), TAU)
			hud.minimap.set_compass(heading)
	hud.minimap.look_towards(fps.bearing() if first_person else (heading if camera_controller.mode() == CameraController.THIRD_PERSON else NAN))
	camera_controller.keep_map_pointer(get_tree())
	world_hover.update(contexts, commands, thing_card, ground_loot, room_context, camera_controller.look.looking)
	zones.hover(world_hover.zone, get_viewport().get_mouse_position())
	FrameBudget.end(&"explorer.pointer")
	if not body_view.current.is_empty():
		var camera: Camera3D = fps.camera if first_person else rig.camera
		var focus: Vector3 = fps.focus() if first_person else rig.focus
		var framing: float = CameraController.FPS_FRAMING if first_person else rig.camera.size
		var drawn: float = window.reach_for(body_view.current) * Grid.SIZE
		var reach: float = MapLighting.darkness_reach(framing, drawn)
		FrameBudget.begin(&"explorer.fade")
		window.fade_walls(camera, focus)
		FrameBudget.end(&"explorer.fade")
		FrameBudget.begin(&"explorer.light")
		lighting.carry(actor.global_position if actor.visible else focus)
		lighting.frame(framing, camera.global_position.distance_to(focus), first_person, camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
		window.horizon.set_darkness(lighting.darkness(), focus, reach)
		window.horizon.set_tint(lighting.tint())
		world_terrain.set_darkness(lighting.darkness(), focus, reach)
		world_terrain.set_tint(lighting.tint())
		var light: Dictionary = lighting.flat_light()
		world_terrain.set_light(light)
		window.horizon.set_light(light, 1.0 if world_terrain.visible else 0.0)
		FrameBudget.end(&"explorer.light")
		FrameBudget.begin(&"explorer.land")
		var cut_at: Vector3 = actor.global_position if actor.visible else focus
		world_terrain.look(camera_controller.cut_from(cut_at), camera, not first_person, camera_controller.land_cut(cut_at, delta), rig.third)
		var seen: Vector3 = (actor.global_position if actor.visible else focus) + Vector3.UP * 0.8
		FrameBudget.end(&"explorer.land")
		FrameBudget.begin(&"explorer.dial")
		dial.follow(window, seen, rig.seen_size(), first_person, view_mode == CameraController.THIRD_PERSON, camera, delta)
		FrameBudget.end(&"explorer.dial")
		FrameBudget.begin(&"explorer.sight")
		var opening: float = 0.0 if first_person else smoothstep(0.2, 0.6, clampf(camera.global_basis.z.y, 0.0, 1.0))
		if not is_equal_approx(opening, _canopy_open):
			_canopy_open = opening
			RenderingServer.global_shader_parameter_set("canopy_open", opening)
		camera_controller.sight.send(camera, cut_at, camera_controller.view_scale(), first_person, rig.third)
		horizon_view.set_enabled(first_person)
		horizon_view.update_light(lighting)
		weather_view.follow(actor.global_position if actor.visible else focus)
		var open_sides: PackedInt32Array = lighting.open_sides()
		weather_view.fall_beyond(Transform3D.IDENTITY if open_sides.is_empty() else window.placement(lighting.room), open_sides, lighting.covered)
		FrameBudget.end(&"explorer.sight")

var _quitting: bool = false
var game_log: GameLog = null
var watchdog: Watchdog = null

func _exit_tree() -> void:
	QuitClock.mark("the playground leaves the tree (its children have)")
	render_scale.unwatch()
	LabelKinds.end_frame()
	if worker != null: worker.wait_to_finish()
	if not KitLoad.close():
		push_warning("KitLoad: the model reader was still in a read at exit; it is left to end with the process")
	texture_stream.stop(get_tree())
	zones.finish()
	if not QuitExit.planned():
		Workers.end_all()
	if _error_ring_added:
		OS.remove_logger(error_ring)
		_error_ring_added = false
	QuitClock.mark("the playground's threads joined")
	if QuitExit.planned():
		QuitExit.now(get_tree().root, watchdog.finish if watchdog != null else Callable())
	if game_log != null:
		OS.remove_logger(game_log)
		game_log = null
	world_hover.clear()
	hud.info.place_art.clear_cache()
	MaterialLibrary.clear()

func setup_ui() -> void:
	room_context.name = "RoomContextMenu"
	add_child(room_context)
	room_context.id_pressed.connect(room_menu.on_context_item)
	room_context.window_input.connect(input_controller.popup_input.bind(room_context))
	add_child(hud)
	hud.minimap.room_menu_requested.connect(room_menu.show_minimap_context)
	hud.minimap.room_travel_requested.connect(func(id: String) -> void:
		if not id.is_empty():
			commands.run_bound("#travel " + id))
	hud.minimap.compass_clicked.connect(camera_controller.face_north)
	hud.minimap.find_requested.connect(main_menu.focus_search)
	hud.minimap.close_requested.connect(func() -> void: camera_controller.set_large_map(false))
	room_menu.open_details = open_room_details_for
	mob_panel.bind(mob_db, occupants.catalogue, room_chars)
	mob_panel.examine_requested.connect(func(command: String) -> void: console.propose(command))
	mob_panel.assignment_changed.connect(func(key: String) -> void:
		RoomOccupantsBodies.refresh_appearance(occupants, mob_db.primary(key) if not mob_db.primary(key).is_empty() else key))
	hud.mount(mob_panel, Hud.Mount.SIDE, mob_panel.close)
	hud.attach(console, [])
	hud.bind_console(func() -> bool: return link.is_open())
	hud.add_overlay(loading_panel)
	closing_panel.region = hud.dialog_region
	hud.add_overlay(closing_panel)
	loading_panel.bind(startup)
	hud.windows_resized.connect(remember_settings)
	hud.view_kept.connect(remember_settings)
	hud.dock_resized.connect(func(_share: float) -> void: remember_settings())
	hud.info.description_toggled.connect(func(_shown: bool) -> void: remember_settings())
	hud.info.autoresize_toggled.connect(func(_on: bool) -> void: remember_settings())
	hud.info.room_props_toggled.connect(func(_on: bool) -> void: remember_settings())
	hud.info.mode_toggled.connect(func(_on: bool) -> void: remember_settings())
	hud.info.exit_clicked.connect(_on_info_exit_clicked)
	hud.place_button.pressed.connect(_on_place_button_pressed)
	hud.info.place_card_requested.connect(_on_place_button_pressed)
	hud.things_peek_changed.connect(world_hover.outlines.reveal)
	hud.exits_peek_changed.connect(func(on: bool) -> void:
		if on:
			session_controller.run_line("exits"))
	hud.info.row_pressed.connect(input_controller.row_pressed)
	hud.add_overlay(thing_card)
	hud.thing_card = thing_card
	thing_card.bind(contexts, occupants, combat.targets, console.propose)
	hud.add_overlay(own_card)
	own_card.bind(contexts, thing_card, func(command: String) -> void: commands.run(command))
	thing_card.pile = objects_view.pile
	thing_card.held = input_controller.flee_held
	add_child(ground_loot)
	ground_loot.bind(contexts, hud, objects_view, room_objects, console.propose)
	world_hover.outlines.bind(contexts, thing_card, ground_loot)
	commands.setup()
	hud.hover_card.takes = commands.takes_figure
	examine_popup.bind_contexts(contexts)
	hud.add_overlay(examine_popup)
	world_hover.attach(hud)
	zones.setup(hud)
	thing_card.examine_popup = examine_popup
	examine_popup.thing_card = thing_card
	thing_card.changed.connect(func(kind: StringName, key: int) -> void:
		hud.info.things_list.set_picked(key if kind == ThingCard.THING else null))
	hud.info.selection = func() -> int: return combat.targets.shown_id()
	hud.info.target = func() -> int: return combat.targets.selected
	hud.info.set_developer(hud.menu.registry.developer)
	hud.menu.registry.developer_changed.connect(hud.info.set_developer)
	add_child(inspector)
	commands.use_inspector(inspector)
	add_child(client_port)
	add_child(game_hands)
	hud.info.dossier_source = func() -> Dictionary:
		var id: String = hud.info.room_id_copied()
		return _attach_art(RoomDossier.build(dossier_sources(), id), id) if not id.is_empty() else {}
	session_controller.sides.changed.connect(contexts.ui.refresh_present)
	session_controller.sides.changed.connect(func() -> void:
		hud.palette.set_side(session_controller.sides.side))
	hud.palette.set_side(session_controller.sides.side)
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: contexts.ui.refresh_present())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: contexts.ui.refresh_present())
	group.group_reset.connect(contexts.ui.refresh_present)
	camera_controller.look.looking_changed.connect(hud.crosshair.set_active)
	main_menu.build_menu()
	props_report.title = "Props in this room"
	props_report.add_button("Copy", false, &"copy")
	props_report.custom_action.connect(func(action: StringName) -> void:
		if action == &"copy":
			DisplayServer.clipboard_set(props_report.dialog_text)
			flash("The props report is copied."))
	add_child(props_report)
	map_picker.access = FileDialog.ACCESS_FILESYSTEM
	add_child(map_picker)
	var popup: PopupMenu = results.get_popup()
	popup.window_input.connect(input_controller.popup_input.bind(popup))
	map_picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	map_picker.dir_selected.connect(func(path: String) -> void: startup_watch.begin_load(path, overlay_path))

func _ensure_window_pacing() -> void:
	if _window_pacing == null:
		_window_pacing = UnseenWindow.new()
		add_child(_window_pacing)

func _end_without_the_free() -> void:
	if watchdog != null:
		watchdog.hold(&"quit", "the quit", Watchdog.QUIT_MOST_S)
	window.set_process(false)
	ground_cover.set_process(false)
	var displayed: bool = await closing_panel.drawn(ClosingPanel.SHADERS)
	QuitClock.mark("the closing line is on screen" if displayed else "the closing line could not be confirmed")
	var started: int = Time.get_ticks_msec()
	var draws: int = Engine.get_frames_drawn()
	var held: bool = false
	while startup_watch.warmup.keeps_compiled():
		if displayed and not held:
			_ensure_window_pacing()
			_window_pacing.hold_for_save()
			held = true
		await get_tree().process_frame
	if held:
		_window_pacing.resume_after_save()
	print("PIPELINE_CLOSE elapsed_ms=%d draws=%d held=%s" % [
		Time.get_ticks_msec() - started, Engine.get_frames_drawn() - draws, held])
	QuitClock.mark("the shader warm-up's pipelines are kept")
	await closing_panel.drawn(ClosingPanel.ENDING)
	QuitExit.leave(get_tree(), watchdog.finish if watchdog != null else Callable())

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _quitting:
		QuitClock.start()
		QuitClock.mark_freed(self, "the playground's nodes and data are freed")
		QuitClock.mark_freed(window, "the window's nodes are freed (the cached frames' among them)")
		QuitClock.mark_freed(get_tree().root, "the tree is freed")
		QuitClock.mark("quit asked (the close handlers have run)")
		_quitting = true
		if DisplayServer.get_name() != "headless":
			get_viewport().disable_3d = true
		if QuitExit.plan():
			QuitClock.mark("the quit ends without the free (--verbose or INDEMMA_FREE_AT_EXIT=1 frees everything)")
			_end_without_the_free()
			return
		await closing_panel.drawn(ClosingPanel.MODELS)
		QuitClock.mark("the closing line is on screen")
		KitLoad.close()
		while KitLoad.reading():
			await get_tree().process_frame
		QuitClock.mark("the model reader stopped")
		await closing_panel.drawn(ClosingPanel.ENDING)
		get_tree().quit()
	elif what == NOTIFICATION_PREDELETE:
		QuitClock.mark("the playground is freed (its nodes go next)")
		if commands != null: commands.release()
		if discovery != null: discovery.release()
		if camera_controller != null: camera_controller.release()
		if startup_watch != null: startup_watch.release()
		if profiles_controller != null: profiles_controller.release()
		if navigator != null: navigator.release()
		if session_controller != null: session_controller.release()
		if main_menu != null: main_menu.release()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		input_controller.cancel_holds()
		rig.lose_pointer()

