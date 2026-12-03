## The map explorer, the root of scenes/world.tscn. Named so that the controllers in src/app/ it hands its work to
## hold it typed (docs/current/architecture.md, "The composition root").
class_name MapExplorer
extends Node3D

var catalogue: MapCatalogue
## Where each room of the map is drawn and which rooms stand beside it: the catalogue's layout
## (MapLayout, docs/current/map-layout.md, "Frames and local spaces"), or null before a map is loaded.
var layout: MapLayout:
	get:
		return catalogue.layout if catalogue != null else null
var overlay := MapOverlay.new()
## FEAT.137 P5: the landmark registry the place labels are chosen from, read again at each load (read_landmarks()).
var landmarks: LandmarkRegistry = LandmarkRegistry.new()
## FEAT.137 P5: the far map's place names, over the land (read_landmarks() hands the candidates).
var place_labels := PlaceLabelView.new()

## Whether a space's name may be written on the far map: its way in is drawn (DiscoveryPolicy.space_drawn()).
func space_shown(id: StringName) -> bool:
	return catalogue.discovery.space_drawn(catalogue, id)

## Where a place label hangs: the place's icon where the world draws it away from its rooms (its `stand`), else its MMapper cell,
## on the land (the focus plane in the whole-map view, where the land is drawn flat), lifted a little.
func place_of(cand: Dictionary) -> Vector3:
	var stand: Vector2 = cand["stand"]
	var cell: Vector2 = cand["stand"] if stand != Vector2.INF else cand["cell"]
	var origin: Vector3i = window.origin
	var y: float = rig.focus.y
	if world_terrain != null and not world_terrain.overview and layout != null and layout.ground != null:
		y = layout.ground.at(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	return Vector3((cell.x - origin.x) * Grid.SIZE, y + PlaceLabelView.LIFT, -(cell.y - origin.y) * Grid.SIZE)

## Reads the registry once for a load and keeps it, for the minimap and the far map's labels.
func read_landmarks() -> LandmarkRegistry:
	landmarks = LandmarkRegistry.read()
	place_labels.set_places(PlaceLabels.candidates(landmarks, catalogue) if catalogue != null and catalogue.layout != null else [])
	return landmarks

var window := MapWindow.new()
var rig := OrbitRig.new()
var lighting := MapLighting.new()
var actor := EntityView.new()
## The player's ghost, sent ahead with Alt while the body stays where it is.
var ghost := EntityView.new()
var timing := MovementTiming.new()
## How far out the map camera sits while the character is on the move: one room in focus at rest,
## a little further out moving steadily, two or three rooms each way when the moves come fast.
var travel_zoom := TravelZoom.new()
## The zoom the player chose, which the pace only ever takes further out; and the size last shown,
## so that a zoom set by the wheel is recognised as the player's own and becomes the base.
var zoom_base: float = 21.0
## The typed ports the features and the controllers read instead of this node (src/runtime/features/contexts.gd, ARCH.17), made
## with the explorer so that a controller is handed its ports as it is made; filled at the top of _ready().
var contexts := Contexts.new()
var camera_controller: CameraController = CameraController.new(contexts) # src/runtime/app/camera_controller.gd: callers use it directly (FEAT.88)
## Where the body stands and what the eyes look at: the one owner and only writer (BodyView, ARCH.17), the port the
## controllers and the tests read `current`, `body_room`, `body_confirmed` and `peeking` from.
var body_view: BodyView = contexts.body_view
## The way the body came into its room -- the compass side, "up" or "down", or "" when it did not
## walk in -- and which way it faces there. Where the player stands and where the crowd gathers
## follow from both.
var body_came_from: String = ""
var body_facing := Vector3(0.0, 0.0, -1.0)
## The shaders' `focus_point` (the water over a room at its bottom, the distance dial) and the dial's zoom and counts.
var dial := DialFollow.new()
## How far a dark wood's crowns were last told to open (palette_canopy.gdshader's `canopy_open`).
var _canopy_open: float = -1.0
## The view mode (CameraController; V goes round them), and whether it is the eyes, read from it.
var view_mode: StringName = CameraController.HIGH_VIEW
var first_person: bool:
	get: return view_mode == CameraController.FIRST_PERSON
var fps := FirstPersonView.new()
## The horizon beyond the rooms: the distant ranges and the landmarks MUME's words say can be seen
## from where the character stands, drawn in the first-person view. See docs/current/water-sky-weather.md, "The horizon".
const HorizonViewScript = preload("res://src/runtime/world/horizon_view.gd") # horizon
## Raised rooms, solved with the spaces at every load (docs/current/map-layout.md, "The layout of one map").
const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")
var horizon_view: HorizonViewScript = HorizonViewScript.new() # horizon
## The land and the sea between and around the rooms, and the heights the distant map and the
## horizon stand on (docs/current/ground-and-ways.md, "The land on screen"). The surface does not depend on the map: it is read
## once, on the loader's thread, and kept.
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
var world_surface: WorldSurfaceScript
var world_terrain: WorldTerrainScript = WorldTerrainScript.new()
var start_view_mode: StringName = &""
var worker: Thread
## Whether the loader thread is at work (begin_load()): until finish_load() the body cannot move and about twenty
## guards leave the map alone. What is made over frames after it is settling().
var loading: bool = false
## What a load is doing, step by step, and the panel that shows it (the start-up progress monitor): the loader thread
## says when its steps begin and end, and watch_startup() polls the steps made over frames after it.
var startup := StartupMonitor.new(RendererChoice.summary)
var loading_panel := LoadingPanel.new()
## The session's readers, their forget and their clock (ARCH.5); filled in _ready().
var readers := SessionReaders.build()
# -- StartupWatch (src/runtime/app/startup_watch.gd): callers use it directly (FEAT.88).
var startup_watch: StartupWatch = StartupWatch.new(contexts)
var auto_load: bool = true
var persist_settings: bool = true
## Game > Renderer: "auto" or a rendering method (RendererChoice.CHOICES), kept in map-loader.json.
var renderer_choice: String = "auto"
## The map a release ships in its world pack (tools/release/build.sh).
const SHIPPED_MAP: String = "res://data/world/map.xml"
var map_path: String = ""
var overlay_path: String = ""
var initial_reference: String = ""
var search := LineEdit.new()
var results := OptionButton.new()
var map_picker := FileDialog.new()
var overlay_picker := FileDialog.new()
var save_picker := FileDialog.new()
## Everything drawn over the world: the room panel, the menu along the top edge, the minimap,
## the orbs, the experience strip, and the transcript between them. See Hud.
var hud := Hud.new()
var link := MumeLink.new()
## The session's life: the controllers' reactions to the link and the session state in their order, and forget(reason) (ARCH.5).
var lifecycle := SessionLifecycle.new()
var console := ConsolePanel.new()
## Who else is in the room, as MUME reports it over GMCP, and their figures.
var room_chars: RoomChars = readers.room_chars
var occupants := RoomOccupants.new()
## MUME's own markup, which MMapper relays rather than stripping. Speech and blows are copied
## to the transcript's tabs, arrivals and departures tell the figures which way to walk, the
## objects fill the pile on the floor and the weather lines go to the weather. The fight is not
## animated from here: that comes from MMapper.Combat.Event, through combat_feed below.
var xml_stream := XmlStream.new()
## What MUME says is lying in the room, and the pile standing in for it.
var room_objects: GroundItems = readers.room_objects
var objects_view := GroundItemsView.new()
## The character's pools and progress, from Char.Vitals and Char.StatusVars.
var vitals: CharVitals = readers.vitals
## What MUME's `stat`, `score` and `info` said, from MMapper.Char.Stat, .Score and .Burden. Kept
## for the character sheet (TODO 10.4), which does not exist yet: nothing reads it.
var char_sheet: CharSheet = readers.char_sheet
## Whether the character sneaks, swims, climbs, rides and hides, its mood and spellcasting effort, from
## GMCP Char.Vitals' own keys, for the stats bar's buttons (TODO 11.7).
var char_modes: CharModes = readers.char_modes
## Asks MUME quietly for the level, experience and travel points (MMapper.Char.Level) on entering
## the game, on a level-up and, throttled, as experience comes in (FIX.14).
var level_request: CharLevelRequestScript = CharLevelRequestScript.new()
## The hour and the weather where the body is -- Event.Sun, Char.Vitals, MMapper.Time.State --
## which the light follows, and the rain, snow and lightning they bring. See docs/current/water-sky-weather.md, "Weather".
var world_clock: WorldClock = readers.world_clock
var weather: WeatherState = readers.weather
var weather_view := WeatherView.new()
## Snow, frost and ice on the ground, from MMapper.Weather.Ground, and the wet of the rain.
var ground_cover := GroundCover.new(readers.map_match)
## The player's group, from GMCP Group.*, which the transcript's Group tab is written from.
var group: GroupState = readers.group
var session_controller: SessionController = SessionController.new(readers, contexts) # src/runtime/app/session_controller.gd: callers use it directly (FEAT.88)
## What is known about MUME's creatures, and the body a hand gave each one. F7 shows it.
var mob_db: MobDatabase = readers.mob_db
## The fight: MMapper's combat events, the swings, reactions, tether and words they drive, and
## the camera closing in while it lasts. See docs/current/session-and-protocol.md, "The fight on the figures".
var combat_feed: CombatFeed = readers.combat_feed
var combat := CombatDirector.new()
var combat_camera := CombatCamera.new()
## Socials -- "Bob bows before you." -- raised as an icon over whoever used one. See docs/current/session-and-protocol.md, "Socials".
var social_feed := SocialFeed.new()
var socials := SocialDirector.new()
## Examines what the stores have no description of yet -- exits, objects, carried items, mobs --
## while switched on, and holds the one reply capture every look goes through. F8, `collect`.
var collector := Collector.new(readers.classifier())
## Scouting one zone for the room reading (docs/current/map-knowledge.md, "Zone scouting"): `#scouting <zone>` records what MMapper
## sends of each room and of each look along an exit. Off until asked; sends nothing to MUME.
var scout := ZoneScout.new()
var mob_panel := MobPanel.new()
var mmapper_url: String = MumeLink.DEFAULT_URL
## The setting `link` of map-loader.json ("embedded", "websocket" or "" for none): the transport where no `--link=`
## names one (LinkChoice). Kept as read; the flag changes only its run.
var link_setting: String = ""
var auto_connect: bool = false
## Mirrors MMapper.Session.State. False during password entry, when neither this client
## nor the transcript may show what is typed.
var remote_echo: bool = true
## The most recent MMapper.Map.Position. Kept because MMapper replays its position the
## moment a frontend subscribes, which routinely happens while the map is still loading;
## the position is then applied once the catalogue is ready rather than being lost.
var last_remote_position: Dictionary = {}
var input_debug: bool = false
var room_context := PopupMenu.new()
## The card beside a figure or a thing that was clicked, in the scene or on its row of the room card (ThingCard).
var thing_card := ThingCard.new()
## FEAT.24: the ground's loot at hand -- the pictures over the heap and the herb patch, their item card, the loot dialog.
var ground_loot := GroundLoot.new()
## The card MUME's reply to the player's own examine of a figure brings up (FEAT.33).
var examine_popup := ExaminePopup.new()
## Edits the overlay from here: props, where they stand, and the room's places. F6.
var editor := OverlayEditor.new()
var props_report := AcceptDialog.new()

## Hook: the features added with add_feature(), in the order they came. Each wires itself in its
## own _ready(); the explorer calls forget() on those that have it when the link drops, and asks
## typing() of those that have it before the keypad moves the character.
var features: Array[Node] = []
## The shop, guild, inn and trophies windows (src/runtime/hud/trade_windows.gd), which a keeper's card and the room menu open.
var trade_windows: TradeWindows = null
## The notables (src/runtime/features/notable_mobs.gd), which know the keepers of the body's room and what each is offered for.
var keepers: NotableMobsScript = null
## Hook: sources of more words for the room panel's flags line, each
## `func(room_id: String) -> PackedStringArray`, read by room_flags().
var flag_sources: Array[Callable] = []
## Hook: providers of more items for the room menu, each with
## `context_items(point: Vector2, room_id: String) -> Array` giving `[label, id]`,
## `[label, id, disabled]` or `["-"]` entries, and `context_action(id: int) -> bool`, true when it
## took the id. Ids are kept apart by range: the explorer 0-99, the editor 100-199, containers
## 200-299, inventory 300-399, notables, guilds and shops 400-499.
var context_providers: Array[Object] = []

# -- Player profiles: who is playing, the body they are drawn with, and the rooms they have stood
# in. See start_profiles() and the functions after it at the end of this file, src/profile/ and
# src/runtime/hud/profile_screen.gd. Preloaded rather than named, so that nothing depends on the class
# cache having been rebuilt.
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const ProfileKnowledgeScript = preload("res://src/runtime/profile/profile_knowledge.gd")
const CharLevelRequestScript = preload("res://src/runtime/session/char_level_request.gd")
const ProfileRacesScript = preload("res://src/runtime/profile/profile_races.gd")
const ProfileScreenScript = preload("res://src/runtime/hud/profile_screen.gd")
const AccountScreenScript = preload("res://src/runtime/hud/account_screen.gd")
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")
const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")
var navigator: Navigator = Navigator.new(contexts) # src/runtime/app/navigator.gd: callers use it directly (FEAT.88)
# -- ProfilesController (src/runtime/app/profiles_controller.gd): callers use it directly (FEAT.88).
var profiles_controller: ProfilesController = ProfilesController.new(contexts)
# -- StartController (src/runtime/app/start_controller.gd): the start window, Log in or Play offline (TODO 11.10).
var start_controller: StartController = StartController.new(contexts)
## Where the profiles are kept. It writes nothing while persist_settings is false.
var profiles: ProfileStoreScript
## The profile being played: its profile.json, with its `slug`. Empty until one is chosen.
var profile: Dictionary = {}
## The rooms the profile being played has stood in.
var knowledge: ProfileKnowledgeScript
# -- DiscoveryController (src/runtime/app/discovery_controller.gd): callers use it directly (FEAT.88).
var discovery: DiscoveryController = DiscoveryController.new(contexts)
## The Zones on the zoomed-out map, their cards and the Zone found notice (FEAT.6 b-e).
var zones: ZoneController = ZoneController.new(contexts)
## MUME's races and classes, and the bodies each may be drawn with.
var race_table: ProfileRacesScript
## Picks or makes a profile. Made the first time it is opened.
var profile_screen: ProfileScreenScript
## MUME's account menu as a character select (TODO 11.9), shown while `game` is "menu".
var account_screen: AccountScreenScript
## MUME's login as a window (docs/current/hud-and-input.md, "Start screen, login and characters"), shown while MMapper.Session.State carries `login`.
var login_dialog: LoginDialog
## MUME's side of MMapper's session, from MMapper.Session.State: "connected" while MMapper is
## attached to the game itself. Only then is a position MMapper confirms a live visit.
var mume_upstream: String = ""
# -- InputController (src/runtime/app/input_controller.gd): callers use it directly (FEAT.88).
# The engine's input callbacks stay: the engine calls them on this node.
var input_controller: InputController = InputController.new(contexts)
## Commands, Aliases, variables, the player's Bindings and their profiles (TODO 9.7; src/runtime/app/command_runner.gd).
var commands: CommandRunner = CommandRunner.new(contexts)
func _input(event: InputEvent) -> void: input_controller._input(event)
func _unhandled_input(event: InputEvent) -> void: input_controller._unhandled_input(event)
func _unhandled_key_input(event: InputEvent) -> void: input_controller._unhandled_key_input(event)
# -- MainMenu (src/runtime/app/main_menu.gd): callers use it directly (FEAT.88).
var main_menu: MainMenu = MainMenu.new(contexts)
# -- RoomMenu (src/runtime/app/room_menu.gd): callers use it directly (FEAT.88).
var room_menu: RoomMenu = RoomMenu.new(contexts, room_context)
## Why no character is in the game while the session stays up: "rented", "quit" or "menu" from
## MMapper.Session.State's `game` (MUME goes back to its account menu with the connection open), or
## "gone" once MUME itself has disconnected. "" while playing, or while nothing is known. While it is
## set the figure is hidden, the room panel says why, and MMapper's positions wait (on_remote_position()).
var game_away: String = ""

# -- Walker (src/runtime/app/walker.gd): callers use it directly (FEAT.88).
var walker: Walker = Walker.new(contexts)

func _ready() -> void:
	# The game's one writer of files in play (IoQueue, TODO P.18), first, so that nothing below writes on the main
	# thread. Its quiet moments, when the databases may save sooner: resting, sleeping or not connected. Only for the
	# game itself (the main scene): a test that builds this node keeps writing at once, and reads what it wrote.
	if get_tree().current_scene == self:
		# The user folder under the project's old name moved over, once, before anything reads it (FEAT.441).
		var migrated: String = UserDataMigration.at_start(GraphicsSettings.SECTION)
		if not migrated.is_empty():
			print(migrated)
		# The game's own log, a line with its time, and the watchdog that stops a frozen game and says what ran (FEAT.472).
		game_log = GameLog.install()
		watchdog = Watchdog.install(self, game_log)
		var io: IoQueue = IoQueue.install(get_tree().root)
		io.quiet_source = func() -> bool:
			return not link.is_open() or vitals.position() in ["resting", "sleeping"]
	# The typed contexts the features and the controllers read instead of this node's members by name, filled
	# first: every member they hold exists from its initializer, and tests swap `link` before now.
	var session: Contexts.SessionContext = contexts.session
	session.link = link
	session.room_objects = room_objects
	session.room_chars = room_chars
	session.occupants = occupants
	session.group = group
	session.collector = collector
	session.vitals = vitals
	# The sun's warning signs are a troll's (DiscoveryController.follow_race()).
	vitals.status_changed.connect(discovery.follow_race)
	session.char_sheet = char_sheet
	session.char_modes = char_modes
	session.skills = session_controller.skills
	# The session readers in one registry, made with the explorer (ARCH.5): the forget and the clock go through it.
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
	session.host_choose_link = choose_link
	session.host_profiles = func() -> ProfileStore: return profiles
	session.host_knowledge = func() -> ProfileKnowledgeScript: return knowledge
	contexts.host_persist = func() -> bool: return persist_settings
	var body: Contexts.BodyContext = contexts.body
	body.fps = fps
	body.actor = actor
	body.ghost = ghost
	body.rig = rig
	body.look = camera_controller.look
	body._room = func() -> String: return body_view.body_room
	body._facing = func() -> Vector3: return body_facing
	body._came_from = func() -> String: return body_came_from
	body.host_zoom_base = func() -> float: return zoom_base
	body._player_spot = walker.player_spot
	var ui: Contexts.UiContext = contexts.ui
	ui.hud = hud
	ui.features = features
	ui.context_providers = context_providers
	ui.flag_sources = flag_sources
	ui.console = console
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
	ui.host_update_status = update_status
	ui.results = results
	ui.search = search
	ui.map_picker = map_picker
	ui.overlay_picker = overlay_picker
	ui.save_picker = save_picker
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
	contexts.commands._send_auto = session_controller.sink.send_auto
	contexts.commands._press = session_controller.actions.press
	contexts.commands._run = func(command: String) -> void: commands.run(command)
	contexts.map._catalogue = func() -> MapCatalogue: return catalogue
	contexts.map._overlay = func() -> MapOverlay: return overlay
	contexts.map._window = func() -> MapWindow: return window
	contexts.map.host_current = func() -> String: return body_view.current
	contexts.map.host_loading = func() -> bool: return loading
	# Not settled yet also before the run has begun: a start that restarts into another renderer
	# (RendererChoice.check_at_start()) quits before its load, and nothing may ask in that process (FIX.730).
	contexts.map.host_starting = func() -> bool: return loading or not startup.is_settled()
	contexts.map.terrain = world_terrain
	contexts.ui.combat = combat
	contexts.ui.host_flash = flash
	contexts.ui.host_update_room_details = update_room_details
	_fill_editor_context(contexts.editor)
	ExplorerRoot.wire_controllers(self)
	add_child(window)
	add_child(rig)
	add_child(fps)
	add_child(horizon_view) # horizon
	add_child(world_terrain)
	add_child(place_labels)
	rig.max_zoom = 12000
	rig.room_context_enabled = true
	rig.land = camera_controller.land_under
	rig.rock = camera_controller.rock_between
	rig.room_context_requested.connect(room_menu.show_room_context)
	add_child(actor)
	# Nothing floats over the player's own head: the camera already says which figure it is.
	actor.configure(Color(0.24, 0.8, 0.82), "")
	# The trial's lantern in the character's hand (FEAT.373), kept through every rebody().
	if GraphicsSettings.trial_lantern():
		actor.attach_accessory("light", {"style": "lantern"})
	actor.visible = false
	add_child(ghost)
	ghost.configure(Color(0.62, 0.9, 1.0), "")
	ghost.marks.set_spirit(true)
	ghost.visible = false
	add_child(occupants)
	occupants.visible = false
	occupants.database = mob_db
	# FEAT.125: a description learnt takes the creature's mark off its nameplate and its row.
	mob_db.changed.connect(func(_key: String) -> void:
		occupants.mark_all()
		refresh_present())
	# In play a model new to the room is made ready over some frames, and a spare of each kind built ahead
	# (RigPool); a bare RoomOccupants, as the tests make it, builds every body in the call.
	occupants.rigs.spread = true
	occupants.zones.open(occupants, persist_settings, func() -> String: return body_view.body_room, func() -> MapCatalogue: return catalogue, func() -> MapWindow: return window) # each zone's models, recorded from play and made ready ahead (ZonePreload)
	add_child(objects_view)
	objects_view.visible = false
	objects_view.bind(room_objects)
	window.extra_tooltip_targets = [objects_view.pile, objects_view.herbs]
	var mobs_path: String = MobDatabase.DEFAULT_PATH
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--mmapper="):
			mmapper_url = argument.trim_prefix("--mmapper=")
			auto_connect = true
		elif argument.begins_with("--mobs="):
			mobs_path = argument.trim_prefix("--mobs=")
	# The link's transport (LinkChoice, ADR 0170): one start-log line says which and why. A test's link keeps its own.
	if persist_settings and FileAccess.file_exists("user://map-loader.json"):
		var loader: Variant = JsonFile.read("user://map-loader.json")
		var loader_dict: Dictionary = loader if loader is Dictionary else {}
		link_setting = str(loader_dict.get("link", ""))
	if link.transport == null and not link is OfflineLink:
		print(LinkChoice.of(OS.get_cmdline_user_args(), link_setting).apply(link))
	mob_db.persist = persist_settings
	mob_db.load_file(mobs_path)
	add_child(mob_db)
	# What was sent from the command line is kept between runs, tab by tab, by a run that keeps
	# state of its own; a test run keeps it for the run only.
	if persist_settings:
		console.load_history(ConsolePanel.HISTORY_FILE)
	setup_lighting()
	setup_ui()
	session_controller.setup_link()
	# Last, so that it is offered a click on the world before the camera rig and this node are.
	editor.bind_contexts(contexts)
	# Kept against a crash only when this explorer may keep state of its own, which a test run
	# does not: it must never overwrite, or be offered, what a real session left behind.
	editor.recovery_path = OverlayEditor.RECOVERY if persist_settings else ""
	add_child(editor)
	# The features, built in one place and one order (src/runtime/app/explorer_root.gd).
	ExplorerRoot.add_features(self)
	# Closing the window asks first when the overlay has changes that are not saved.
	get_tree().auto_accept_quit = false
	if "--input-debug" in OS.get_cmdline_user_args():
		get_viewport().gui_focus_changed.connect(func(node: Control) -> void:
			print("[focus] -> ", node.get_class(), " ", node.name))
		input_debug = true
	if auto_load:
		var settings: Variant = JsonFile.read("user://map-loader.json") if FileAccess.file_exists("user://map-loader.json") else {}
		var settings_dict: Dictionary = settings if settings is Dictionary else {}
		map_path = str(settings_dict.get("map", ""))
		# A release ships its map inside the world pack (FEAT.418); it is the map unless another one is remembered and there.
		if not FileAccess.file_exists(map_path):
			map_path = SHIPPED_MAP if FileAccess.file_exists(SHIPPED_MAP) else OS.get_environment("HOME") + "/data/arda.xml"
		overlay_path = str(settings_dict.get("overlay", OverlaySchema.GAME_OVERLAY)) if settings is Dictionary else OverlaySchema.GAME_OVERLAY
		start_view_mode = CameraController.mode_in(settings)
		if settings is Dictionary:
			restore_hud(settings_dict)
			# Anything but the three is taken as the default, so a hand-edited file cannot leave the
			# Sky menu with nothing ticked.
			var mode := str(settings_dict.get("flashes", "on"))
			lighting.flashes = mode if mode in ["on", "soft", "off"] else "on"
			# Game > Ground mist (TODO Y.11): on unless the file says faint or off.
			var mist := str(settings_dict.get("ground_mist", "on"))
			lighting.ground_mist = mist if MapLighting.GROUND_MIST.has(mist) else "on"
			socials.set_mode(str(settings_dict.get("socials", "on")))
			collector.restore(settings_dict.get("collect", {}) if persist_settings else false)
			main_menu.load_keys(settings_dict)
			# Game > Developer menu, as it was left, or on where the machine says so (FEAT.77).
			hud.menu.registry.set_developer(TypedRead.flag(settings_dict, "developer", false) or MenuRegistry.machine_developer())
			# Game > Key hints: how long Alt is held before the hints show.
			hud.hints.hold_seconds = TypedRead.num(settings_dict, "hint_hold", KeyHints.DEFAULT_HOLD)
			# Game > Mobs where they belong: off unless the file says on.
			set_theory_mobs(TypedRead.flag(settings_dict, "theory_mobs", false))
			# The room grid as last chosen (FEAT.385); an older true/false reads as full/off.
			window.set_grid_mode(MapWindow.grid_mode_of(settings_dict.get("room_grid", false)))
		for argument: String in OS.get_cmdline_user_args():
			if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
			elif argument == "--developer": hud.menu.registry.set_developer(true)
			elif argument == "--theory-mobs": set_theory_mobs(true)
			elif argument.begins_with("--overlay="): overlay_path = argument.trim_prefix("--overlay=")
			elif argument.begins_with("--room="): initial_reference = argument.trim_prefix("--room=")
		# How many rooms this machine keeps built beyond need (the frame cache, the reach preload): said once, for the log.
		print(MemoryBudget.words(MemoryBudget.read()))
		if RendererChoice.check_at_start(self, settings): # Game > Renderer: starting again on another renderer, no load
			pass
		elif FileAccess.file_exists(map_path):
			startup_watch.begin_load(map_path, overlay_path)
		else:
			contexts.ui.tell("Map not found. Type #loadmap to choose a file.")
	# Who is playing: asked for while the map goes on loading. See start_profiles().
	profiles_controller.start_profiles()
	# Only once what was saved has been taken back, so that taking it back is not saved again; and
	# outside the load above, so that the Sky menu's choice is kept however the explorer started.
	lighting.settings_changed.connect(remember_settings)
	hud.frame.show_vitals(vitals)
	update_status()

## What the editors read and call of this node (Contexts.EditorContext, ARCH.17): each port reads the member of the moment.
func _fill_editor_context(ed: Contexts.EditorContext) -> void:
	ed.host_catalogue = func() -> MapCatalogue: return catalogue
	ed.host_overlay = func() -> MapOverlay: return overlay
	ed.host_window = func() -> MapWindow: return window
	ed.host_current = func() -> String: return body_view.current
	ed.host_body_room = func() -> String: return body_view.body_room
	ed.host_loading = func() -> bool: return loading
	ed.host_overlay_path = func() -> String: return overlay_path
	ed.host_map_path = func() -> String: return map_path
	ed.host_camera = func() -> Camera3D: return rig.camera if rig != null else null
	ed.host_room_at_screen = func(point: Vector2) -> String: return room_menu.room_at_screen(point)
	ed.host_mouse_position = func() -> Vector2: return get_viewport().get_mouse_position()
	ed.host_developer = func() -> bool: return hud == null or hud.menu == null or hud.menu.registry.developer
	ed.host_write_notice = func(text: String, colour: String = "") -> void:
		if console != null:
			if colour.is_empty():
				console.write_notice(text)
			else:
				console.write_notice(text, colour)
	ed.host_echo = func(text: String) -> void:
		if console != null:
			console.echo(text)
	ed.host_notice = func() -> String: return contexts.ui.notice()
	ed.host_set_notice = func(text: String) -> void:
		contexts.ui.tell(text)
		update_status()
	ed.host_disk_changed = func() -> Dictionary: return document.disk_changed if document != null else {}
	ed.host_save_overlay = func(path: String) -> bool: return document.save_overlay(path)
	ed.host_adopt_overlay = func(candidate: MapOverlay, then: Callable) -> void: document.adopt_overlay(candidate, then)
	ed.host_room_changed = func(id: String) -> void: document.room_changed(id)
	ed.host_busy = func() -> bool: return document.busy()
	ed.host_reload_from_disk = func() -> void: document.reload_overlay_from_disk()
	ed.host_keep_unsaved = func() -> void: document.keep_unsaved_overlay()
	ed.host_popup_save_picker = func() -> void: save_picker.popup_centered_ratio(0.7)
	ed.host_can_navigate = func() -> bool: return navigator != null
	ed.host_request_room = func(id: String, relocate: bool) -> bool: return navigator.request_room(id, relocate)
	ed.host_focus_room = func() -> void: camera_controller.reset_view()
	ed.host_take_up_ground = func(ground: GroundModel.GroundInput) -> bool:
		return world_terrain.discovery.take_relayout(catalogue, overlay, window, ground)
	ed.host_follow_ground = func() -> void: world_terrain.follow(catalogue, window, str(body_view.current))
	ed.host_show_minimap = func() -> void:
		hud.minimap.registry = read_landmarks()
		hud.minimap.show_map(catalogue, overlay)
	ed.host_has_session = func() -> bool: return session_controller != null
	ed.host_run_line = func(text: String, echo_it: bool) -> void: session_controller.run_line(text, echo_it)

## Hook: puts a feature in the explorer. It is given the typed contexts when it has
## bind_contexts() and joins the tree, where its _ready() wires it to the link, the menu and the rest.
func add_feature(node: Node) -> void:
	if node.has_method("bind_contexts"):
		node.call("bind_contexts", contexts)
	features.append(node)
	add_child(node)

## What stands in for the figure while game_away is set: nothing where it stood, and the room panel
## saying why. Again after a map loaded meanwhile, which puts the body back in a room.
func show_away() -> void:
	actor.visible = false
	occupants.visible = false
	objects_view.visible = false
	AwayWords.show(hud.info, game_away)
	main_menu.exit_entries = []

## The world's light, which is no longer one thing: MapLighting keeps the sun, the ambient fill and the carried lamp,
## and moves all three towards whatever the current room stands under. Its own values are the overcast light used before.
func setup_lighting() -> void:
	lighting.name = "MapLighting"
	lighting.warm_materials = WarmMaterials.all
	add_child(lighting)

## Keeps what the next run starts from: the map and overlay, the view, how tall the window along
## the bottom was dragged, whether the room's description and the quick actions are shown, whether the transcript
## shows the rooms' descriptions, how lightning flashes, how strong the places' ground mist is, and how socials show.
func remember_settings() -> void:
	# The first-person view is the profile's own choice as well; see note_profile_prefs().
	profiles_controller.note_profile_prefs()
	if not persist_settings: return
	# By the writer (IoQueue), off the main thread: a dragged divider or a ticked box writes it.
	IoQueue.replace("user://map-loader.json", JsonFile.text(saved_settings(), JsonFile.Style.COMPACT, false))

## The start screen's link choice (FEAT.415): this run's transport from now on, and the setting `link` for the next.
## Only while no link is open; a test's link keeps its own.
func choose_link(kind: String) -> void:
	if link.state != "disconnected" or link is OfflineLink:
		return
	link_setting = kind
	print(LinkChoice.picked(OS.get_cmdline_user_args(), kind).apply(link))
	hud.link.use(link.current_transport())
	remember_settings()

## The HUD's part of map-loader.json at the start: how tall the bottom window was dragged, and the View menu's
## ticks that are kept (Room description, Quick actions, Room descriptions in the transcript).
func restore_hud(settings: Dictionary) -> void:
	hud.dock_share = clampf(TypedRead.num(settings, "dock", Hud.DOCK_HEIGHT), 0.05, 0.95)
	hud.room_width_share = clampf(TypedRead.num(settings, "room_width", 0.0), 0.0, 0.45)
	hud.log_width_share = clampf(TypedRead.num(settings, "log_width", 0.0), 0.0, 0.45)
	hud.room_height_share = clampf(TypedRead.num(settings, "room_height", Hud.ROOM_HEIGHT), 0.05, 0.95)
	# The HUD's palette (HudPalette): the preset and the user's overrides; missing, the default.
	hud.palette.from_settings(settings.get("palette", {}))
	hud.info.set_description_shown(TypedRead.flag(settings, "room_description", false))
	# On unless the file says off (the user, 2026-10-02: "On by default").
	# FEAT.60: the quick strip is hidden as shipped "for now, it needs more work" (the user, 2026-10-17); a new key, so
	# the "quick_actions": true every earlier run saved does not bring it back. View › Quick actions still shows it.
	hud.set_quick_actions_shown(TypedRead.flag(settings, "quick_strip", false))
	# View › HUD panels: shown unless this file says otherwise. Its own key, new with HUD v1's second round, so that no
	# value an older HUD saved can hide the log, the cells, the figures or the system strip.
	hud.set_panels_shown(TypedRead.flag(settings, "hud_panels", true))
	# Left out of the transcript unless the file says shown (docs/current/session-and-protocol.md, "Transcript filter and quiet reads"): a missing key is left out.
	session_controller.transcript.set_descriptions_shown(TypedRead.flag(settings, "transcript_descriptions", false))
	# The Log's (auto) lines (FEAT.36): all shown unless the file says otherwise.
	console.restore_auto_filter(settings.get("log_auto", {}))
	# The Log & Transcript settings (FEAT.57): text size, grounds, scrollback, timestamps, the split, echo in the Log.
	console.restore_view_settings(settings.get("log_view", {}))

## What remember_settings() writes to map-loader.json.
func saved_settings() -> Dictionary:
	var kept_mode: StringName = view_mode if profiles_controller.loader_view_mode == null else StringName(TypedRead.text_of(profiles_controller.loader_view_mode))
	return {"map": map_path, "overlay": overlay_path, "view_mode": String(kept_mode),
		"dock": hud.dock_share, "room_width": hud.room_width_share, "log_width": hud.log_width_share,
		"room_height": hud.room_height_share, "palette": hud.palette.to_settings(), "room_description": hud.info.description_shown(),
		"quick_strip": hud.quick_actions_shown(), "hud_panels": hud.panels_shown, "transcript_descriptions": session_controller.transcript.shown,
		"log_auto": console.auto_filter_settings(), "log_view": console.view_settings(),
		"flashes": lighting.flashes, "ground_mist": lighting.ground_mist,
		"socials": socials.mode, "collect": collector.settings(), "renderer": renderer_choice,
		"developer": hud.menu.registry.developer, "hint_hold": hud.hints.hold_seconds, "key_preset": hud.bindings.preset,
		"theory_mobs": theory_mobs(), "room_grid": window.grid_mode, "link": link_setting}.merged(camera_controller.saved_settings())

## Game > Mobs where they belong (RoomMobs; the user, 2026-10-09): the mobs the map and the mob database say belong in
## a room, standing in the rooms drawn, for testing their looks, their places and the engine. Off as shipped. They are
## drawn as the live game draws a mob (RoomOccupants.appearance_for()) and are hidden while MUME itself says who is in
## the room: while a character is in the game (Navigator.free_travel() false).
func set_theory_mobs(on: bool) -> void:
	window.set_theory_mobs(on)
	if window.mobs != null:
		window.mobs.resolver = func(mob: Dictionary) -> Dictionary: return RoomOccupantsBodies.appearance_for(occupants, mob)
		window.mobs.yields = func() -> bool: return not navigator.free_travel()

func theory_mobs() -> bool:
	return window.mobs != null

# -- OverlayDocument (src/runtime/app/overlay_document.gd): callers use it directly (FEAT.88).
var document: OverlayDocument = OverlayDocument.new(contexts)

## A passing message: kept as the notice, and shown under the exits for a moment.
func flash(text: String) -> void:
	contexts.ui.tell(text)
	hud.info.show_notice(text)
	update_status()

func update_room_details() -> void:
	if catalogue == null or body_view.current.is_empty() or not catalogue.rooms.has(body_view.current):
		return
	if not catalogue.mapped(body_view.current):
		hud.info.show_room("Undiscovered", "Not discovered yet.", "", "")
		hud.info.show_flags(PackedStringArray())
		hud.info.show_exits([])
		main_menu.exit_entries = []
		return
	var room: Dictionary = catalogue.rooms[body_view.current]
	var shown_exits: Dictionary = catalogue.exits_of(body_view.current)
	# The profile's choice of the moment, asked here rather than kept in step by everyone who makes a policy
	# (a map loaded configures a fresh one): in Discovery mode, hidden doors named only once found.
	catalogue.discovery.found_doors_only = discovery.found_doors_only()
	# Discovery mode on and that switch off: the hidden doors not found are named all the same, from the map's
	# own exits, since what the character knows (exits_of()) leaves them out.
	var unfound: Dictionary = {}
	if catalogue.discovery.enabled and not catalogue.discovery.found_doors_only:
		shown_exits = shown_exits.duplicate()
		for direction: String in room["exits"]:
			if catalogue.discovery.secret_unknown(catalogue, body_view.current, direction):
				shown_exits[direction] = room["exits"][direction]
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
			# Named, and no more: what lies beyond is not the character's to know yet.
			exits.append({"direction": direction, "door": true, "door_name": str(entry.get("door_name", "")),
				"flags": PackedStringArray(["hidden"]), "open": false})
			var hidden_way: String = direction
			entries.append([direction.capitalize() + " · hidden door", func() -> void:
				if session_controller.sink.driving() and not navigator.free_travel():
					session_controller.sink.send(hidden_way)
				else:
					flash("That door has not been found. Travel through it in MUME to discover what is beyond.")])
			continue
		# In Discovery mode a hidden door the character has not found is not named here or in Map > Go through,
		# where the profile says so (DiscoveryPolicy.exit_said()). With the mode off every exit is.
		if not catalogue.discovery.exit_said(catalogue, body_view.current, direction):
			continue
		var targets: Array[String] = catalogue.targets(body_view.current, direction)
		# What is out of the ordinary about the way, for the panel's flags line: its own flags and its
		# door's, and what the map says of the rooms it leads to (MapPresentation.exit_flag_words()).
		var flags: PackedStringArray = MapPresentation.exit_flag_words(catalogue, body_view.current, direction)
		if targets.is_empty():
			# An exit MUME has that nobody has mapped: MMapper saw it on the exits line and never went
			# through it (UNMAPPED), so no room is known at its end. It is drawn -- an opening, a way up or
			# down -- and so it is listed, with nowhere to go to in the Exits menu.
			if MapPresentation.visible_exit(entry) and direction in order:
				exits.append({"direction": direction, "door": "DOOR" in entry["flags"],
					"door_name": str(entry.get("door_name", "")), "flags": flags, "open": false})
			continue
		# With Discovery mode on a room not discovered is neither named nor counted: the way is listed
		# once, by its direction, where no room it leads to has been discovered.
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
			if MapPresentation.is_deathtrap(catalogue, target):
				suffix = " · DEATHTRAP — blocked"
			elif MapPresentation.says_one_way(catalogue, body_view.current, direction, target):
				suffix = " · one way"
			var road: Dictionary = MapPresentation.road(catalogue, overlay, body_view.current, direction)
			suffix += " · " + str(road["classification"]) if not road.is_empty() else ""
			if MapPresentation.secret_door(entry):
				suffix += " · hidden door"
			var destination: String = target
			var way: String = direction
			entries.append([direction.capitalize() + " → " + str(catalogue.rooms[target]["name"]) + suffix,
				func() -> void: navigator.follow_exit(way, destination)])
		exits.append({"direction": direction, "door": "DOOR" in entry["flags"],
			"door_name": MapPresentation.door_name(catalogue, body_view.current, direction) if "DOOR" in entry["flags"] \
				else str(entry.get("door_name", "")),
			"flags": flags,
			# Whether MUME has said this door is open; every door is shut until it has (door_state.gd).
			"open": get_node_or_null("DoorState") != null and TypedRead.flag_of(get_node("DoorState").call("is_open",
				DoorStateScript.key_of(catalogue, body_view.current), direction))})
	# Room id: the map's own id, and MUME's when the map has it, shown small after the name.
	hud.info.show_room(str(room["name"]), catalogue.field(body_view.current, "description"), body_view.current, str(room.get("server_id", "")))
	# Where it stands: MMapper's cell, and Indemma's where a hand, a rule or its space put it elsewhere.
	var place: Array = DrawnPlace.place_of(catalogue.layout, body_view.current)
	var place_kind: String = place[0]
	var place_mmapper: Vector3i = place[1]
	var place_ours: Vector3i = place[2]
	var place_inside: String = place[3]
	var place_space: String = place[4]
	hud.info.show_place(place_kind, place_mmapper, place_ours, place_inside, place_space)
	hud.info.show_flags(room_flags(body_view.current))
	hud.info.show_exits(exits, RoomNotes.of(OverlayKeys.stable_key(catalogue, body_view.current)), navigator.free_travel())
	main_menu.exit_entries = entries
	refresh_present()
	update_status()

## The bake's story (data/world/heights.json), read once for the room panel's Height section.
var _height_story: HeightStory = null

## What RoomDossier reads of the explorer for the room details window (FEAT.26).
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

## What kind of place a room is, in the words the room panel puts under its name: the terrain,
## dark or lit, whether the sun reaches it, and what else the map knows that is out of the ordinary
## -- an evil or a good place, one no portal reaches, one a horse can be ridden in. Nothing is said
## of what the map does not know.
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
	## Hook: flag_sources add their words after the map's own.
	for source: Callable in flag_sources:
		var extra: PackedStringArray = source.call(id)
		words.append_array(extra)
	return words

## The room card's lists of who is here and what is lying about (InfoBar.show_present_entries()). Only the body's
## room is observed, and in a live game only once MMapper confirms it (Navigator.body_observed()); a ghost or a spirit sees the room, not who is in it.
func refresh_present() -> void:
	if body_view.current.is_empty():
		return
	if body_view.current != body_view.body_room or not (navigator.body_observed() or not game_away.is_empty()): # away: the card says why
		hud.info.show_present(PackedStringArray(), PackedStringArray(), false)
		return
	# One record per figure, in MUME's order, the group's members and the player's own mount among them: Room.Chars'
	# own fields with the figure's id and what its row needs beyond them (InfoBar.person_entry()): what the friend
	# rules say of it and, for a keeper, its role. The objects from MMapper.Room.Contents; names only while the
	# markup is all there is.
	var people: Array[Dictionary] = []
	var opponent: int = combat.targets.opponent_id()
	for id: int in room_chars.order:
		var mob: Dictionary = room_chars.occupants.get(id, {})
		if not mob.is_empty() and not occupants.is_self(mob):
			var entry: Dictionary = InfoBar.person_entry(room_chars, id, combat.friends, group, opponent, keeper_role(id, mob))
			entry["unexamined"] = occupants.unexamined(mob)
			people.append(entry)
	var objects: Array[Dictionary] = []
	var contents: RoomContentsScript = room_contents() as RoomContentsScript
	if room_objects.from_contents and contents != null:
		objects.assign(contents.objects)
	else:
		for name: String in room_objects.items:
			objects.append({"name": name})
	# A room MUME could not show (darkness, fog) has an empty list that does not mean an empty room.
	hud.info.show_present_entries(people, room_objects.fixed.without_inert(objects), true, contents == null or contents.seen)

## The role the room card writes after a keeper's name ("innkeeper"), or "": the first of keeper_roles().
func keeper_role(id: int, mob: Dictionary) -> String:
	var roles: Array[String] = keeper_roles(id, mob)
	return roles[0] if not roles.is_empty() else ""

## The roles a figure of the body's room is shown to keep, on the room card and on his own card (ThingCard.roles):
## the ones NotableMobs offers him for. In Discovery mode only those seen in play (docs/current/hud-and-input.md, "Room card, thing card and examine dialog";
## NotableMobs.roles_seen_in_play()): learnt from MUME's answer to a trade, or said by the room's own line
## for him ("waiting to buy or sell"); not one known from the notables' table, the mob database or the map's flags
## alone.
func keeper_roles(id: int, mob: Dictionary) -> Array[String]:
	if keepers == null:
		return []
	return keepers.roles_seen_in_play(id, mob) if discovery.discovery_enabled() else keepers.offered_roles(id, mob)

## The RoomContents reader, which keeps MMapper.Room.Contents' objects with their lines (the registry's).
func room_contents() -> Node:
	return readers.room_contents

## Hook: whether MMapper is running a trade this client asked for. The quiet requests (the inventory's
## listings, the collector's looks, the level request) wait meanwhile: a command of ours between its
## steps would stop it.
func trade_running() -> bool:
	return trade_windows != null and trade_windows.state.busy()

func update_status() -> void:
	if catalogue == null or body_view.current.is_empty() or not catalogue.rooms.has(body_view.current):
		hud.menu.set_status(contexts.ui.notice())
		return
	# With Discovery mode on, nothing of a room not entered, and the rooms discovered rather than the map's.
	if catalogue.discovery.enabled:
		hud.menu.set_status("%s · %d rooms discovered · %s" % [str(catalogue.rooms[body_view.current]["name"]) if catalogue.mapped(body_view.current)
			else "Undiscovered", catalogue.discovery.visited.size(), contexts.ui.notice()])
		return
	var room: Dictionary = catalogue.rooms[body_view.current]
	hud.menu.set_status("%s · remote %s · local %s · %s · %d rooms · %d detailed, %d pending · %s" % [
		room["name"], room["server_id"] if not str(room["server_id"]).is_empty() else "unknown",
		body_view.current, catalogue.field(body_view.current, "terrain", "unknown"), catalogue.rooms.size(),
		window.views.size(), window.pending.size(), contexts.ui.notice()])

## Whether the room the character is looking from is under rock, and when its people are next put on
## the rock's layer to match (sweep_rock()).
var underfoot_rock: bool = false
var rock_sweep: float = 0.0
const ROCK_SWEEP_SECONDS: float = 0.3

## Keeps the character, the people round them and what lies on the floor on the rock's layer while
## they stand under rock, and off it elsewhere (MapLighting.set_rock()): at a cave's mouth the sun keeps
## its strength for the world outside, and without this the figures in the cave stood in full sun. The
## bodies are made and dressed as people come and go, so it is done again every ROCK_SWEEP_SECONDS.
func sweep_rock(delta: float) -> void:
	rock_sweep -= delta
	if rock_sweep > 0.0:
		return
	rock_sweep = ROCK_SWEEP_SECONDS
	for node: Node in [actor, ghost, occupants, objects_view]:
		RenderLayers.set_rock(node, underfoot_rock)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"explorer")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	sweep_rock(delta)
	document.watch_overlay(delta)
	if loading and worker != null and not worker.is_alive() and startup.may_open_view():
		var result: Dictionary = worker.wait_to_finish()
		worker = null
		startup_watch.finish_load(result)
	startup_watch.watch_startup()
	walker.fit_to_room(delta)
	# The release of Alt can be missed -- the window lost focus, a dialog took it -- and a ghost
	# must never be left out because of it.
	if body_view.peeking and not Input.is_key_pressed(KEY_ALT):
		navigator.end_peek()
	if not first_person:
		camera_controller.pace_zoom(delta)
		camera_controller.frame_view()
	if world_terrain != null:
		var areas: float = camera_controller.area_amount()
		world_terrain.set_area_amount(areas)
		zones.frame(areas)
		if catalogue != null:
			place_labels.frame(camera_controller.far_share(), rig.camera, catalogue.mapped, space_shown, place_of, catalogue.discovery.map_revision)
	if input_controller._right_hold and (not first_person or camera_controller.look.looking or hud.map_large):
		input_controller._right_hold = false
	# The arrow on the minimap points the way the eyes look. While the large map is up the pointer is
	# its own, whatever took it for the eyes: without it the map can be neither dragged nor clicked.
	hud.minimap.look_towards(fps.bearing() if first_person else NAN)
	# The compass needle turns with the camera, looking out of the eyes or not (HUD v1 round 3).
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null:
		var ahead: Vector3 = -eye.global_transform.basis.z
		if Vector2(ahead.x, ahead.z).length_squared() > 0.0001:
			hud.minimap.set_compass(fposmod(atan2(ahead.x, -ahead.z), TAU))
	camera_controller.keep_map_pointer(get_tree())
	if not body_view.current.is_empty():
		var camera: Camera3D = fps.camera if first_person else rig.camera
		var focus: Vector3 = fps.focus() if first_person else rig.focus
		var framing: float = CameraController.FPS_FRAMING if first_person else rig.camera.size
		# How far round the body the rooms are built in detail: the distant map's tiles go out into
		# the rock just past them, not across seven rooms of lit plan (MapLighting.darkness_reach()).
		var drawn: float = window.reach_for(body_view.current) * Grid.SIZE
		var reach: float = MapLighting.darkness_reach(framing, drawn)
		window.fade_walls(camera, focus)
		# The carried light follows the figure, not the camera, so leaving follow behind does
		# not leave the character in the dark. The distant map is darkened from the same
		# point, as far round it at every play zoom (MapLighting.darkness_reach()).
		lighting.carry(actor.global_position if actor.visible else focus)
		lighting.frame(framing, camera.global_position.distance_to(focus), first_person)
		window.horizon.set_darkness(lighting.darkness(), focus, reach)
		window.horizon.set_tint(lighting.tint())
		world_terrain.set_darkness(lighting.darkness(), focus, reach)
		world_terrain.set_tint(lighting.tint())
		# The land and, while it is drawn, the distant map are lit as the rooms' ground is.
		var light: Dictionary = lighting.flat_light()
		world_terrain.set_light(light)
		window.horizon.set_light(light, 1.0 if world_terrain.visible else 0.0)
		var cut_at: Vector3 = actor.global_position if actor.visible else focus
		world_terrain.look(camera_controller.cut_from(cut_at), camera, not first_person, camera_controller.land_cut(cut_at, delta), rig.third)
		# The surface of the water over a room at its bottom clears in front of the character
		# (water_surface.gdshader), a little above the feet, where the body swims.
		var seen: Vector3 = (actor.global_position if actor.visible else focus) + Vector3.UP * 0.8
		# The same point is the distance dial's figure: it, the zoom, the ranks drawn, the words' reach and overlap follow (DialFollow).
		dial.follow(window, seen, rig.seen_size(), first_person, view_mode == CameraController.THIRD_PERSON, camera, delta)
		# A dark wood's crowns open as the camera looks down on them, and close into the roof they are
		# in first person (palette_canopy.gdshader).
		var opening: float = 0.0 if first_person else smoothstep(0.2, 0.6, clampf(camera.global_basis.z.y, 0.0, 1.0))
		if not is_equal_approx(opening, _canopy_open):
			_canopy_open = opening
			RenderingServer.global_shader_parameter_set("canopy_open", opening)
		camera_controller.sight.send(camera, cut_at, camera_controller.view_scale(), first_person, rig.third)
		# horizon: first person only, in phase 1, in both modes: it is what the eyes see, and Discovery mode is
		# about the local map (the user, 2026-09-30; docs/current/water-sky-weather.md, "The horizon").
		horizon_view.set_enabled(first_person)
		horizon_view.update_light(lighting) # horizon
		# The weather falls around the body too, not around wherever the camera wandered.
		weather_view.follow(actor.global_position if actor.visible else focus)
		update_status()

## The quit is under way (the close request was not called off): a second close request, from the window manager
## while the window is minimized, is not answered again.
var _quitting: bool = false
## The game's own log and its watchdog (FEAT.472), made in _ready() for the game itself (the main scene); null in tests.
var game_log: GameLog = null
var watchdog: Watchdog = null

func _exit_tree() -> void:
	QuitClock.mark("the playground leaves the tree (its children have)")
	if worker != null: worker.wait_to_finish()
	if document.overlay_worker != null: document.overlay_worker.wait_to_finish()
	zones.finish()
	QuitClock.mark("the playground's threads joined")
	# The quit goes ahead and every store, the capture and the writer are done: what a node would write as it is
	# freed is written now and the process ends, without the free (31.8 s after a 30-minute session, 2026-10-16;
	# QuitExit's header says when the free still runs).
	if QuitExit.planned():
		QuitExit.now(get_tree().root, watchdog.finish if watchdog != null else Callable())
	# What the library holds for good while the game runs (the see-through twins, a material per shader, the figures'
	# scenes: MaterialLibrary's header) is let go of with the game, so that nothing of it is alive at exit.
	MaterialLibrary.clear()

func setup_ui() -> void:
	room_context.name = "RoomContextMenu"
	add_child(room_context)
	room_context.id_pressed.connect(room_menu.on_context_item)
	room_context.window_input.connect(input_controller.popup_input.bind(room_context))
	add_child(hud)
	hud.minimap.room_menu_requested.connect(room_menu.show_minimap_context)
	# The large map's frame (FEAT.437): Find a room… as the Map menu's entry, Close as M.
	hud.minimap.find_requested.connect(main_menu.focus_search)
	hud.minimap.close_requested.connect(func() -> void: camera_controller.set_large_map(false))
	mob_panel.bind(mob_db, occupants.catalogue, room_chars)
	mob_panel.examine_requested.connect(func(command: String) -> void: console.propose(command))
	mob_panel.assignment_changed.connect(func(key: String) -> void:
		RoomOccupantsBodies.refresh_appearance(occupants, mob_db.primary(key) if not mob_db.primary(key).is_empty() else key))
	hud.mount(mob_panel, Hud.Mount.SIDE, mob_panel.close)
	hud.attach(console, [])
	# The transcript and command line only while a session is attached (Hud.session_open).
	hud.bind_console(func() -> bool: return link.is_open())
	# The start-up progress monitor, beside the profile screen the start opens (LoadingPanel).
	hud.add_overlay(loading_panel)
	loading_panel.bind(startup)
	# The editor stands down the left-hand side, as tall as the window leaves (Hud.add_left_panel()).
	hud.add_left_panel(editor.panel)
	hud.windows_resized.connect(remember_settings)
	hud.dock_resized.connect(func(_share: float) -> void: remember_settings())
	hud.info.description_toggled.connect(func(_shown: bool) -> void: remember_settings())
	hud.info.autoresize_toggled.connect(profiles_controller.note_room_autoresize)
	# The room card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"): a click on a person's row picks the figure as a click on it in the scene
	# does, the picked figure's row is marked wherever the pick was made, the rows follow what the friend rules and
	# the group say of a figure, and the developer's data is on the card only with the Developer menu.
	hud.info.row_pressed.connect(input_controller.row_pressed)
	# The thing card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"): beside the figure or the thing a click picked, with its verbs.
	hud.add_overlay(thing_card)
	thing_card.bind(contexts, occupants, combat.targets, session_controller.friends, console.propose)
	thing_card.pile = objects_view.pile
	thing_card.held = input_controller.flee_held
	# FEAT.24: the ground's loot pictures, their item card and the loot dialog (left click: the dialog; right: get it).
	add_child(ground_loot)
	ground_loot.bind(contexts, hud, objects_view, room_objects, console.propose)
	# The Prompted bindings' field and the windows Close dialog knows (TODO 9.7).
	commands.setup()
	# FEAT.33: the player's own examine of a figure ends with a small card of its condition and gear; takes no keys.
	examine_popup.bind_contexts(contexts)
	hud.add_overlay(examine_popup)
	# FEAT.6: the Zone card, the Zone found notice and the Zone's name by the pointer on the zoomed-out map.
	zones.setup(hud)
	thing_card.examine_popup = examine_popup
	examine_popup.thing_card = thing_card
	# The row of the thing whose card is up stays marked, as the picked figure's does.
	thing_card.changed.connect(func(kind: StringName, key: int) -> void:
		hud.info.things_list.set_picked(key if kind == ThingCard.THING else null))
	hud.info.selection = func() -> int: return combat.targets.shown_id()
	hud.info.set_developer(hud.menu.registry.developer)
	hud.menu.registry.developer_changed.connect(hud.info.set_developer)
	# The room details window (FEAT.26): everything known of the room the card shows (RoomDossier).
	hud.info.dossier_source = func() -> Dictionary: return RoomDossier.build(dossier_sources(), body_view.current)
	session_controller.friends.changed.connect(refresh_present)
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: refresh_present())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: refresh_present())
	group.group_reset.connect(refresh_present)
	camera_controller.look.looking_changed.connect(hud.crosshair.set_active)
	main_menu.build_menu()
	props_report.title = "Props in this room"
	# FEAT.438 slice 4: Copy stands beside OK, so the report reaches a ticket or a note without selecting it by hand.
	props_report.add_button("Copy", false, &"copy")
	props_report.custom_action.connect(func(action: StringName) -> void:
		if action == &"copy":
			DisplayServer.clipboard_set(props_report.dialog_text)
			flash("The props report is copied."))
	add_child(props_report)
	for picker: FileDialog in [map_picker, overlay_picker, save_picker]:
		picker.access = FileDialog.ACCESS_FILESYSTEM
		picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		add_child(picker)
	var popup: PopupMenu = results.get_popup()
	popup.window_input.connect(input_controller.popup_input.bind(popup))
	map_picker.filters = PackedStringArray(["*.xml ; MMapper XML map"])
	overlay_picker.filters = PackedStringArray(["*.json ; Visual overlay"])
	save_picker.filters = overlay_picker.filters
	save_picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	save_picker.current_file = "mume-overlay.json"
	map_picker.file_selected.connect(func(path: String) -> void:
		editor.confirm_discard(func() -> void: startup_watch.begin_load(path, overlay_path), "load another map"))
	overlay_picker.file_selected.connect(func(path: String) -> void:
		editor.confirm_discard(func() -> void: document.load_overlay(path), "load another overlay"))
	save_picker.file_selected.connect(document.save_overlay)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _quitting:
		# FIX.190: each step of leaving is timed in the output (QuitClock), the window's teardown last.
		QuitClock.start()
		QuitClock.mark_freed(self, "the playground's nodes and data are freed")
		QuitClock.mark_freed(window, "the window's nodes are freed (the cached frames' among them)")
		QuitClock.mark_freed(get_tree().root, "the tree is freed")
		var leave := func() -> void:
			QuitClock.mark("quit asked (the close handlers have run)")
			_quitting = true
			if QuitExit.plan():
				QuitClock.mark("the quit ends without the free (--verbose or INDEMMA_FREE_AT_EXIT=1 frees everything)")
			# The window leaves the screen now: the saves that follow (each store's close handler, the tree's exit)
			# need no window, and after them the frees take seconds after a long session (2.5 s, 2026-10-16: the
			# window's nodes, the map's and the overlay's data), with the window frozen on the screen until the
			# engine closes it at the very end. Minimized, the quit's last frame is not drawn either.
			if DisplayServer.get_name() != "headless":
				get_window().mode = Window.MODE_MINIMIZED
				# The request goes out now (no frame is drawn again to send it); a key or click meanwhile is dropped.
				DisplayServer.force_process_and_drop_events()
				QuitClock.mark("the window is minimized (the rest goes on out of sight)")
			get_tree().quit()
		editor.confirm_discard(leave, "quit")
	elif what == NOTIFICATION_PREDELETE:
		# Its nodes are freed after this, the window's among them (~0.4 s in the user's quit of 2026-10-15).
		QuitClock.mark("the playground is freed (its nodes go next)")
		# The command runner and its engine hold each other through lambdas: broken here, or both outlive the game.
		commands.release()
		discovery.release()
		camera_controller.release()
		# The game's own log leaves the engine's loggers before the engine's teardown (GameLog.uninstall()).
		if game_log != null:
			game_log.uninstall()
		document.release()
		startup_watch.release()
		profiles_controller.release()
		navigator.release()
		session_controller.release()
		main_menu.release()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# Alt cannot be let go of in a window that no longer has the keyboard.
		navigator.end_peek()
		# Nor Space: a hold cut off by another window flees nobody.
		input_controller._flee_held = false

# -- Player profiles ------------------------------------------------------------------------
#
# Who is playing. A run that keeps state of its own begins with a profile -- chosen, or made on
# the profile screen -- which says the character's name, race, class and body, and keeps the
# rooms the body has stood in. The body is a Meshy model at the race's height, animated from
# the Universal Animation Library as the crowd's are, in place of the Kenney figure every run
# used to start with. A test run, or one started with --no-profile, starts as before.
