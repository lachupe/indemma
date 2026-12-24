class_name Contexts
extends RefCounted


const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")
const AccountScreenScript = preload("res://src/runtime/hud/account_screen.gd")
const HorizonViewScript = preload("res://src/runtime/world/horizon_view.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const ProfileRacesScript = preload("res://src/runtime/profile/profile_races.gd")
const ProfileKnowledgeScript = preload("res://src/runtime/profile/profile_knowledge.gd")

var session := SessionContext.new()
var body := BodyContext.new()
var ui := UiContext.new()
var commands := Commands.new()
var map := MapContext.new()
var start := StartContext.new()
var editor := EditorContext.new()
var body_view := BodyView.new()
var host_persist: Callable

func persist() -> bool:
	return not host_persist.is_valid() or bool(host_persist.call())

func _init() -> void:
	var host: WeakRef = weakref(self)
	session.gate.sink_source = func() -> CommandSink:
		var contexts: Contexts = host.get_ref()
		return contexts.sink() if contexts != null else null
	session.gate.trade_source = func() -> bool:
		var contexts: Contexts = host.get_ref()
		return contexts != null and contexts.ui.trade_running()
	session.gate.echo_source = func() -> bool:
		var contexts: Contexts = host.get_ref()
		return contexts == null or contexts.session.remote_echo()
	session.gate.room_fight_source = func() -> Variant:
		var contexts: Contexts = host.get_ref()
		var collector: Collector = contexts.session.collector if contexts != null else null
		return collector.fighting() if collector != null else null
	session.gate.vitals_source = func() -> CharVitals:
		var contexts: Contexts = host.get_ref()
		return contexts.session.vitals if contexts != null else null

func sink() -> CommandSink:
	return commands.sink if commands.sink != null else CommandSink.over(session.link)

class SessionContext extends RefCounted:
	var link: MumeLink = null
	var room_objects: GroundItems = null
	var room_chars: RoomChars = null
	var occupants: RoomOccupants = null
	var group: GroupState = null
	var collector: Collector = null
	var vitals: CharVitals = null
	var char_sheet: CharSheet = null
	var char_modes: CharModes = null
	var skills: KnownSkills = null
	var readers := SessionReaders.new()
	var gate := SessionGate.new()
	var quiet: QuietRead = null
	var mob_db: MobDatabase = null
	var lifecycle: SessionLifecycle = null
	var _profile: Callable
	var host_game_away: Callable
	var host_link_open: Callable
	var host_link: Callable
	var host_auto_connect: Callable
	var host_link_held: Callable
	var host_set_game_away: Callable
	var host_set_last_position: Callable
	var host_set_remote_echo: Callable
	var host_mmapper_url: Callable
	var host_choose_link: Callable
	var host_connection_settings: Callable
	var host_set_connection_settings: Callable
	var host_profiles: Callable
	var host_knowledge: Callable
	var host_race_table: Callable
	var host_set_profile: Callable
	var host_set_profiles: Callable
	var host_set_knowledge: Callable
	var host_set_race_table: Callable
	var host_set_mume_upstream: Callable
	var _remote_echo: Callable
	var _mume_upstream: Callable
	var _last_position: Callable

	func profile() -> Dictionary:
		return _profile.call() if _profile.is_valid() else {}

	func race_table() -> ProfileRacesScript:
		return host_race_table.call() if host_race_table.is_valid() else null

	func remote_echo() -> bool:
		return not _remote_echo.is_valid() or bool(_remote_echo.call())

	func router(of: MumeLink = null) -> PackageRouter:
		return PackageRouter.of(of if of != null else link)

	func link_open() -> bool:
		return bool(host_link_open.call()) if host_link_open.is_valid() else link != null and link.is_open()

	func link_now() -> MumeLink:
		return host_link.call() if host_link.is_valid() else link

	func auto_connect() -> bool:
		return host_auto_connect.is_valid() and bool(host_auto_connect.call())

	func link_held() -> bool:
		return host_link_held.is_valid() and bool(host_link_held.call())

	func set_game_away(why: String) -> void:
		if host_set_game_away.is_valid(): host_set_game_away.call(why)

	func set_last_position(payload: Dictionary) -> void:
		if host_set_last_position.is_valid(): host_set_last_position.call(payload)

	func set_remote_echo(on: bool) -> void:
		if host_set_remote_echo.is_valid(): host_set_remote_echo.call(on)

	func set_profile(chosen: Dictionary) -> void:
		if host_set_profile.is_valid(): host_set_profile.call(chosen)

	func set_profiles(store: ProfileStore) -> void:
		if host_set_profiles.is_valid(): host_set_profiles.call(store)

	func set_knowledge(node: ProfileKnowledgeScript) -> void:
		if host_set_knowledge.is_valid(): host_set_knowledge.call(node)

	func set_race_table(table: ProfileRacesScript) -> void:
		if host_set_race_table.is_valid(): host_set_race_table.call(table)

	func set_mume_upstream(state: String) -> void:
		if host_set_mume_upstream.is_valid(): host_set_mume_upstream.call(state)

	func mume_upstream() -> String:
		return _mume_upstream.call()

	func last_position() -> Dictionary:
		return _last_position.call()

	func game_away() -> String:
		return str(host_game_away.call()) if host_game_away.is_valid() else ""

	func choose_link(kind: String) -> void:
		if host_choose_link.is_valid():
			host_choose_link.call(kind)

	func mmapper_url() -> String:
		return str(host_mmapper_url.call()) if host_mmapper_url.is_valid() else MumeLink.DEFAULT_URL

	func connection_settings() -> Dictionary:
		return host_connection_settings.call() if host_connection_settings.is_valid() else {}

	func update_connection_settings(patch: Dictionary) -> void:
		if host_set_connection_settings.is_valid():
			host_set_connection_settings.call(patch)

	func knowledge() -> ProfileKnowledgeScript:
		return host_knowledge.call() if host_knowledge.is_valid() else null

	func profiles() -> ProfileStore:
		return host_profiles.call() if host_profiles.is_valid() else null

class StartContext extends RefCounted:
	var host_worker: Callable
	var host_set_worker: Callable
	var host_start_view_mode: Callable
	var host_set_start_view_mode: Callable
	var host_initial_reference: Callable
	var host_set_initial_reference: Callable
	var host_auto_load: Callable

	func worker() -> Thread:
		return host_worker.call() if host_worker.is_valid() else null

	func set_worker(thread: Thread) -> void:
		if host_set_worker.is_valid(): host_set_worker.call(thread)

	func start_view_mode() -> StringName:
		return host_start_view_mode.call() if host_start_view_mode.is_valid() else &""

	func set_start_view_mode(mode: StringName) -> void:
		if host_set_start_view_mode.is_valid(): host_set_start_view_mode.call(mode)

	func initial_reference() -> String:
		return str(host_initial_reference.call()) if host_initial_reference.is_valid() else ""

	func set_initial_reference(reference: String) -> void:
		if host_set_initial_reference.is_valid(): host_set_initial_reference.call(reference)

	func auto_load() -> bool:
		return host_auto_load.is_valid() and bool(host_auto_load.call())

class BodyContext extends RefCounted:
	var fps: FirstPersonView = null
	var look: MouseLook = null:
		set(value):
			look = value
			if fps != null: fps.look = value
			if rig != null: rig.look = value
	var actor: EntityView = null
	var ghost: EntityView = null
	var rig: OrbitRig = null
	var _room: Callable
	var _facing: Callable
	var _came_from: Callable
	var _player_spot: Callable
	var host_zoom_base: Callable
	var travel_zoom: TravelZoom = null
	var combat_camera: CombatCamera = null
	var host_set_zoom_base: Callable
	var host_set_facing: Callable
	var host_set_view_mode: Callable
	var host_view_mode: Callable
	var timing: MovementTiming = null
	var host_set_came_from: Callable
	var host_set_underfoot_rock: Callable

	func bind_ports(room_port: Callable, facing_port: Callable, came_from_port: Callable = Callable(), player_spot_port: Callable = Callable()) -> void:
		_room = room_port
		_facing = facing_port
		_came_from = came_from_port
		_player_spot = player_spot_port

	func room() -> String:
		return _room.call()

	func facing() -> Vector3:
		return _facing.call()

	func came_from() -> String:
		return _came_from.call()

	func first_person() -> bool:
		return view_mode() == &"first"

	func zoom_base() -> float:
		return host_zoom_base.call() if host_zoom_base.is_valid() else 21.0

	func set_zoom_base(value: float) -> void:
		if host_set_zoom_base.is_valid(): host_set_zoom_base.call(value)

	func set_facing(value: Vector3) -> void:
		if host_set_facing.is_valid(): host_set_facing.call(value)

	func view_mode() -> StringName:
		return host_view_mode.call() if host_view_mode.is_valid() else &"high"

	func set_view_mode(mode: StringName) -> void:
		if host_set_view_mode.is_valid(): host_set_view_mode.call(mode)

	func set_came_from(side: String) -> void:
		if host_set_came_from.is_valid(): host_set_came_from.call(side)

	func set_underfoot_rock(on: bool) -> void:
		if host_set_underfoot_rock.is_valid(): host_set_underfoot_rock.call(on)

	func has_player_spot() -> bool:
		return _player_spot.is_valid()

	func player_spot(id: String, came_from: String) -> Vector3:
		return _player_spot.call(id, came_from)

class UiContext extends RefCounted:
	var hud: Hud = null
	var features: Array[Node] = []
	var context_providers: Array[Object] = []
	var combat: CombatDirector = null
	var sound: SoundEngine = null
	var flag_sources: Array[Callable] = []
	var console: ConsolePanel = null
	var _add_feature: Callable
	var host_discovery_enabled: Callable
	var host_trade_windows: Callable
	var host_flash: Callable
	var host_update_room_details: Callable
	var status := StatusNotice.new()
	var results: OptionButton = null
	var search: LineEdit = null
	var map_picker: FileDialog = null
	var overlay_picker: FileDialog = null
	var save_picker: FileDialog = null
	var lighting: MapLighting = null
	var ground_cover: GroundCover = null
	var host_remember_settings: Callable
	var host_theory_mobs: Callable
	var host_set_theory_mobs: Callable
	var host_renderer_choice: Callable
	var host_set_renderer_choice: Callable
	var room_context: PopupMenu = null
	var _pickers_open: Callable
	var _profile_open: Callable
	var _end_peek: Callable
	var _trade_running: Callable
	var _collecting_changed: Callable
	var _command_pending: Callable
	var host_keepers: Callable
	var host_profile_screen: Callable
	var host_login_dialog: Callable
	var host_input_debug: Callable
	var host_account_screen: Callable
	var host_viewport: Callable
	var host_add_node: Callable
	var host_refresh_present: Callable
	var host_show_away: Callable
	var host_set_login_dialog: Callable
	var host_set_account_screen: Callable
	var host_set_profile_screen: Callable
	var host_bind_profile_store: Callable
	var objects_view: GroundItemsView = null

	func flash(text: String) -> void:
		if host_flash.is_valid():
			host_flash.call(text)

	func tell(text: String) -> void:
		status.say(text)

	var props_report: AcceptDialog = null

	func notice() -> String:
		return status.text

	func refresh_present() -> void:
		if host_refresh_present.is_valid():
			host_refresh_present.call()

	func show_away() -> void:
		if host_show_away.is_valid():
			host_show_away.call()

	func remember_settings() -> void:
		if host_remember_settings.is_valid():
			host_remember_settings.call()

	func theory_mobs() -> bool:
		return host_theory_mobs.is_valid() and bool(host_theory_mobs.call())

	func set_theory_mobs(on: bool) -> void:
		if host_set_theory_mobs.is_valid():
			host_set_theory_mobs.call(on)

	func renderer_choice() -> String:
		return str(host_renderer_choice.call()) if host_renderer_choice.is_valid() else "auto"

	func set_renderer_choice(choice: String) -> void:
		if host_set_renderer_choice.is_valid():
			host_set_renderer_choice.call(choice)

	func update_room_details() -> void:
		if host_update_room_details.is_valid():
			host_update_room_details.call()

	func discovery_enabled() -> bool:
		return host_discovery_enabled.is_valid() and bool(host_discovery_enabled.call())

	func trade_windows() -> Object:
		return host_trade_windows.call() if host_trade_windows.is_valid() else null

	func keepers() -> NotableMobsScript:
		return host_keepers.call() if host_keepers.is_valid() else null

	func input_debug() -> bool:
		return host_input_debug.is_valid() and bool(host_input_debug.call())

	func login_dialog() -> LoginDialog:
		return host_login_dialog.call() if host_login_dialog.is_valid() else null

	func set_login_dialog(dialog: LoginDialog) -> void:
		if host_set_login_dialog.is_valid(): host_set_login_dialog.call(dialog)

	func set_account_screen(screen: AccountScreenScript) -> void:
		if host_set_account_screen.is_valid(): host_set_account_screen.call(screen)

	func set_profile_screen(screen: ProfileScreen) -> void:
		if host_set_profile_screen.is_valid(): host_set_profile_screen.call(screen)

	func bind_profile_store(store: ProfileStore) -> void:
		if host_bind_profile_store.is_valid(): host_bind_profile_store.call(store)

	func account_screen() -> AccountScreenScript:
		return host_account_screen.call() if host_account_screen.is_valid() else null

	func profile_screen() -> ProfileScreen:
		return host_profile_screen.call() if host_profile_screen.is_valid() else null

	func viewport() -> Viewport:
		return host_viewport.call() if host_viewport.is_valid() else null

	func add_node(node: Node) -> void:
		host_add_node.call(node)

	func can_add_feature() -> bool:
		return _add_feature.is_valid()

	func add_feature(node: Node) -> void:
		_add_feature.call(node)

	func pickers_open() -> bool:
		return _pickers_open.is_valid() and bool(_pickers_open.call())

	func profile_open() -> bool:
		return _profile_open.is_valid() and bool(_profile_open.call())

	func trade_running() -> bool:
		return _trade_running.is_valid() and bool(_trade_running.call())

	func command_pending() -> bool:
		return _command_pending.is_valid() and bool(_command_pending.call())

	func end_peek() -> void:
		if _end_peek.is_valid():
			_end_peek.call()

	func collecting_changed(mode: String) -> void:
		if _collecting_changed.is_valid():
			_collecting_changed.call(mode)

class Commands extends RefCounted:
	var sink: CommandSink
	var _send_to_mume: Callable
	var _press: Callable
	var stop_reason: Callable
	var _send_auto: Callable
	var _run: Callable

	func run_through(runner: Callable) -> void:
		_run = runner

	func run(command: String) -> void:
		if _run.is_valid():
			_run.call(command)

	func press(action: StringName, target: Dictionary = {}) -> bool:
		return not _press.is_valid() or bool(_press.call(action, target))

	func stopped_line() -> String:
		return str(stop_reason.call()) if stop_reason.is_valid() else ""

	func send_to_mume(text: String, echo: bool = true) -> bool:
		return _send_to_mume.is_valid() and bool(_send_to_mume.call(text, echo))

	func send_auto(text: String, source: String, said: String = "", echo: bool = false) -> bool:
		return _send_auto.is_valid() and bool(_send_auto.call(text, source, said, echo))

class MapContext extends RefCounted:
	var _catalogue: Callable
	var _overlay: Callable
	var _window: Callable
	var host_current: Callable
	var host_loading: Callable
	var host_starting: Callable
	var host_world_ready: Callable
	var host_start_progress: Callable
	var terrain: WorldTerrainScript = null
	var horizon_view: HorizonViewScript = null
	var zones: ZoneBook = null

	func bind_ports(catalogue_port: Callable, overlay_port: Callable, window_port: Callable) -> void:
		_catalogue = catalogue_port
		_overlay = overlay_port
		_window = window_port

	var host_map_path: Callable
	var host_overlay_path: Callable
	var host_set_overlay_path: Callable
	var host_set_overlay: Callable
	var host_set_loading: Callable
	var host_set_catalogue: Callable
	var host_set_map_path: Callable
	var host_replace_window: Callable
	var host_world_surface: Callable
	var host_set_world_surface: Callable
	var host_take_places: Callable

	func map_path() -> String:
		return str(host_map_path.call()) if host_map_path.is_valid() else ""

	func overlay_path() -> String:
		return str(host_overlay_path.call()) if host_overlay_path.is_valid() else ""

	func set_overlay_path(path: String) -> void:
		if host_set_overlay_path.is_valid(): host_set_overlay_path.call(path)

	func set_loading(on: bool) -> void:
		if host_set_loading.is_valid(): host_set_loading.call(on)

	func starting() -> bool:
		return host_starting.is_valid() and bool(host_starting.call())

	func world_ready() -> bool:
		return not host_world_ready.is_valid() or bool(host_world_ready.call())

	func start_progress() -> float:
		return float(host_start_progress.call()) if host_start_progress.is_valid() else 1.0

	static func wait_words(ready: Callable, progress: Callable) -> String:
		if not ready.is_valid() or bool(ready.call()):
			return ""
		var done: float = clampf(float(progress.call()) if progress.is_valid() else 0.0, 0.0, 0.99)
		return "Preparing the world · %d %%" % floori(done * 100.0)

	func set_catalogue(catalogue: MapCatalogue) -> void:
		if host_set_catalogue.is_valid(): host_set_catalogue.call(catalogue)

	func set_map_path(path: String) -> void:
		if host_set_map_path.is_valid(): host_set_map_path.call(path)

	func replace_window(fresh: MapWindow) -> void:
		if host_replace_window.is_valid(): host_replace_window.call(fresh)

	func world_surface() -> WorldSurfaceScript:
		return host_world_surface.call() if host_world_surface.is_valid() else null

	func set_world_surface(surface: WorldSurfaceScript) -> void:
		if host_set_world_surface.is_valid(): host_set_world_surface.call(surface)

	func take_places(candidates: Array[Dictionary]) -> void:
		if host_take_places.is_valid(): host_take_places.call(candidates)

	func set_overlay(overlay: MapOverlay) -> void:
		if host_set_overlay.is_valid(): host_set_overlay.call(overlay)

	func current() -> String:
		return str(host_current.call()) if host_current.is_valid() else ""

	func catalogue() -> MapCatalogue:
		return _catalogue.call()

	func overlay() -> MapOverlay:
		return _overlay.call()

	func window() -> MapWindow:
		return _window.call()

	func loading() -> bool:
		return host_loading.is_valid() and bool(host_loading.call())

	func room_key(id: String) -> String:
		return RoomKey.memory(str(catalogue().rooms[id]["server_id"]), id)

class EditorContext extends RefCounted:
	var host_catalogue: Callable
	var host_overlay: Callable
	var host_window: Callable
	var host_current: Callable
	var host_body_room: Callable
	var host_loading: Callable
	var host_overlay_path: Callable
	var host_map_path: Callable
	var host_camera: Callable
	var host_room_at_screen: Callable
	var host_mouse_position: Callable
	var host_developer: Callable
	var host_write_notice: Callable
	var host_echo: Callable
	var host_notice: Callable
	var host_set_notice: Callable
	var host_disk_changed: Callable
	var host_save_overlay: Callable
	var host_room_changed: Callable
	var host_reload_from_disk: Callable
	var host_keep_unsaved: Callable
	var host_popup_save_picker: Callable
	var host_can_navigate: Callable
	var host_request_room: Callable
	var host_focus_room: Callable
	var host_show_minimap: Callable
	var host_has_session: Callable
	var host_run_line: Callable

	func catalogue() -> MapCatalogue:
		return host_catalogue.call()

	func overlay() -> MapOverlay:
		return host_overlay.call()

	func window() -> MapWindow:
		return host_window.call()

	func layout() -> MapLayout:
		var catalogue: MapCatalogue = host_catalogue.call()
		return catalogue.layout if catalogue != null else null

	func current() -> String:
		return host_current.call()

	func body_room() -> String:
		return host_body_room.call()

	func loading() -> bool:
		return host_loading.call()

	func overlay_path() -> String:
		return host_overlay_path.call()

	func map_path() -> String:
		return host_map_path.call()

	func camera() -> Camera3D:
		return host_camera.call()

	func room_at_screen(point: Vector2) -> String:
		return host_room_at_screen.call(point)

	func mouse_position() -> Vector2:
		return host_mouse_position.call()

	func developer() -> bool:
		return host_developer.call()

	func write_notice(text: String, colour: String = "") -> void:
		if colour.is_empty():
			host_write_notice.call(text)
		else:
			host_write_notice.call(text, colour)

	func echo(text: String) -> void:
		host_echo.call(text)

	func notice() -> String:
		return host_notice.call()

	func set_notice(text: String) -> void:
		host_set_notice.call(text)

	func disk_changed() -> Dictionary:
		return host_disk_changed.call()

	func save_overlay(path: String) -> bool:
		return bool(host_save_overlay.call(path))

	func room_changed(id: String) -> void:
		host_room_changed.call(id)

	func reload_overlay_from_disk() -> void:
		host_reload_from_disk.call()

	func keep_unsaved_overlay() -> void:
		host_keep_unsaved.call()

	func popup_save_picker() -> void:
		host_popup_save_picker.call()

	func can_navigate() -> bool:
		return host_can_navigate.is_valid() and bool(host_can_navigate.call())

	func request_room(id: String, relocate: bool = false) -> bool:
		return host_request_room.is_valid() and bool(host_request_room.call(id, relocate))

	func focus_room() -> void:
		if host_focus_room.is_valid():
			host_focus_room.call()


	func show_minimap() -> void:
		if host_show_minimap.is_valid():
			host_show_minimap.call()

	func has_session() -> bool:
		return host_has_session.is_valid() and bool(host_has_session.call())

	func run_line(text: String, echo_it: bool = true) -> void:
		host_run_line.call(text, echo_it)
