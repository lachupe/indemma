class_name Contexts
extends RefCounted

# What a feature or a controller may read of the explorer, typed, in place of `app.get("…")`, `"…" in app` and
# `explorer.x` (docs/current/architecture.md, "Typed contexts" and "Controllers take ports"). The explorer
# (map_explorer.gd) makes one with itself, fills it at the top of _ready(), hands each controller the parts it uses
# as it makes it, and every feature that has `bind_contexts(contexts)` the whole through add_feature(), before the
# feature's _ready().
#
# A member the explorer never reassigns is a plain typed reference. One it reassigns (the map, the
# overlay and the window on a load, the profile, the body's room) or computes is a private Callable
# behind a typed accessor, so a feature always reads the explorer's value of the moment. Never keep
# what an accessor returns in a feature's own var: the window, for one, is freed and replaced on a load.
#
# Only the members a migrated feature reads are here; what a context lacks is added as a typed member
# when its first user migrates (plan §1, rule 3).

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
## What the map load keeps between steps (the explorer's loader thread and the start's wishes).
var start := StartContext.new()
var editor := EditorContext.new()
## Where the body stands and what the eyes look at (ARCH.17): the one owner and writer of the four values; its port.
var body_view := BodyView.new()
## Whether this explorer keeps state of its own between runs (the explorer's `persist_settings`; false in a test run).
var host_persist: Callable

func persist() -> bool:
	return not host_persist.is_valid() or bool(host_persist.call())

func _init() -> void:
	# The session's gate (ARCH.20) asks the sender and the trade of these contexts and the collector, the vitals and the echo
	# of the session's; a weak reference, so that the gate held by the session does not hold the contexts back.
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

## The one sender to MMapper (ARCH.1): the host's, or, in a bare context a test builds, one over its session's link, so
## a feature asks `ctx.sink().driving()` and never the link.
func sink() -> CommandSink:
	return commands.sink if commands.sink != null else CommandSink.over(session.link)

## The link to MMapper and what the session has told about the character and the room.
class SessionContext extends RefCounted:
	var link: MumeLink = null
	var room_objects: GroundItems = null
	var room_chars: RoomChars = null
	## The figures drawn in the body's room (RoomOccupants): this client owns the bodies, RoomChars the
	## facts. Where a figure that died lies is asked of it, since a corpse is MUME's object in the room
	## from the death on and its own body is soon gone.
	var occupants: RoomOccupants = null
	var group: GroupState = null
	var collector: Collector = null
	var vitals: CharVitals = null
	## What MUME's `score`, `info` and `stat` said, and the character's modes (wimpy, brief, …).
	var char_sheet: CharSheet = null
	var char_modes: CharModes = null
	## The skills and spells the character knows (MMapper.Char.Skills, the session controller's).
	var skills: KnownSkills = null
	## The registry of the readers above: one forget(reason), one clock (ARCH.5).
	var readers := SessionReaders.new()
	## The questions a window asks before it speaks to MUME, answered once (ARCH.20): driving, echo, a fight.
	var gate := SessionGate.new()
	## The client's quiet reads (the session controller's): what a window asks of MUME by itself.
	var quiet: QuietRead = null
	## The mob database (data/mobs/mobs.json): the keepers' notes and what MUME answered live.
	var mob_db: MobDatabase = null
	## The session's life (ARCH.5): the reactions to the link and to MMapper.Session.State, in their stages.
	var lifecycle: SessionLifecycle = null
	var _profile: Callable
	var host_game_away: Callable
	var host_link_open: Callable
	var host_link: Callable
	var host_auto_connect: Callable
	var host_set_game_away: Callable
	var host_set_last_position: Callable
	var host_set_remote_echo: Callable
	var host_mmapper_url: Callable
	var host_choose_link: Callable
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

	## Who is playing, as the explorer holds it (race, name, …).
	func profile() -> Dictionary:
		return _profile.call() if _profile.is_valid() else {}

	## The race table (ProfileRaces) once the profiles are set up, else null.
	func race_table() -> ProfileRacesScript:
		return host_race_table.call() if host_race_table.is_valid() else null

	## False while MUME has echo off, when a password is being typed.
	func remote_echo() -> bool:
		return not _remote_echo.is_valid() or bool(_remote_echo.call())

	## The router (PackageRouter) of the session's link, or of `of` where a window listens to another; made on the first
	## ask, null for no link. A window reads the session through this, not through PackageRouter.of() (the `hud_router`
	## count of tests/architecture_smoke.gd).
	func router(of: MumeLink = null) -> PackageRouter:
		return PackageRouter.of(of if of != null else link)

	## Whether the explorer's link to MMapper is open now (the link is replaced in a test, so it is asked, not kept).
	func link_open() -> bool:
		return bool(host_link_open.call()) if host_link_open.is_valid() else link != null and link.is_open()

	## The explorer's link as it is now (a test replaces it after the contexts are filled, so it is asked, not kept).
	func link_now() -> MumeLink:
		return host_link.call() if host_link.is_valid() else link

	func auto_connect() -> bool:
		return host_auto_connect.is_valid() and bool(host_auto_connect.call())

	## The session controller's writes of what the explorer keeps of the session.
	func set_game_away(why: String) -> void:
		if host_set_game_away.is_valid(): host_set_game_away.call(why)

	func set_last_position(payload: Dictionary) -> void:
		if host_set_last_position.is_valid(): host_set_last_position.call(payload)

	func set_remote_echo(on: bool) -> void:
		if host_set_remote_echo.is_valid(): host_set_remote_echo.call(on)

	## The profile controller's writes of who plays and what is kept of them.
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

	## MMapper's word on its own link to MUME ("connected", …).
	func mume_upstream() -> String:
		return _mume_upstream.call()

	## The last MMapper.Map.Position, or empty before one arrived.
	func last_position() -> Dictionary:
		return _last_position.call()

	## Why no character is in the game while the session stays up ("rented", "quit", "menu", "gone"), "" while playing.
	func game_away() -> String:
		return str(host_game_away.call()) if host_game_away.is_valid() else ""

	## The link's transport chosen on the start screen (FEAT.415: "websocket" a separate MMapper, "embedded" the
	## built-in core): used from now on and kept as the setting `link`.
	func choose_link(kind: String) -> void:
		if host_choose_link.is_valid():
			host_choose_link.call(kind)

	## Where MMapper's frontend port is asked for (the explorer's `mmapper_url`).
	func mmapper_url() -> String:
		return str(host_mmapper_url.call()) if host_mmapper_url.is_valid() else MumeLink.DEFAULT_URL

	## Where the profiles are kept, once the explorer has set them up; null before.
	## The rooms the profile being played has stood in, or null (the explorer's `knowledge`).
	func knowledge() -> ProfileKnowledgeScript:
		return host_knowledge.call() if host_knowledge.is_valid() else null

	func profiles() -> ProfileStore:
		return host_profiles.call() if host_profiles.is_valid() else null

## The loader thread and what the start asked of the load, which the explorer keeps (tests set them).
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

	## The view mode the saved settings or the profile asked for (CameraController.mode_in()), applied once a map is
	## loaded; "" once applied or given to a profile.
	func start_view_mode() -> StringName:
		return host_start_view_mode.call() if host_start_view_mode.is_valid() else &""

	func set_start_view_mode(mode: StringName) -> void:
		if host_set_start_view_mode.is_valid(): host_set_start_view_mode.call(mode)

	## The room a run asked to start in (`--room=`), until the first load has used it.
	func initial_reference() -> String:
		return str(host_initial_reference.call()) if host_initial_reference.is_valid() else ""

	func set_initial_reference(reference: String) -> void:
		if host_set_initial_reference.is_valid(): host_set_initial_reference.call(reference)

	## Whether the run loads its map by itself.
	func auto_load() -> bool:
		return host_auto_load.is_valid() and bool(host_auto_load.call())

## The player's body in the world and the views that follow it.
class BodyContext extends RefCounted:
	var fps: FirstPersonView = null
	## The pointer held for looking, in first person and in third person (MouseLook, the camera controller's): set after
	## fps and rig, it is theirs too.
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
	## The camera's pace and the fight's framing (the explorer's; the camera controller reads and drives them).
	var travel_zoom: TravelZoom = null
	var combat_camera: CombatCamera = null
	var host_set_zoom_base: Callable
	var host_set_facing: Callable
	var host_set_view_mode: Callable
	var host_view_mode: Callable
	## The pace of the steps (the explorer's `timing`), read by the navigator as a step is taken.
	var timing: MovementTiming = null
	var host_set_came_from: Callable
	var host_set_underfoot_rock: Callable

	## The room the body stands in, or "".
	func room() -> String:
		return _room.call()

	func facing() -> Vector3:
		return _facing.call()

	func came_from() -> String:
		return _came_from.call()

	func first_person() -> bool:
		return view_mode() == &"first"

	## Whether a host gave player_spot(); features fall back as they did when the explorer lacked it.
	## The map camera's zoom before the view scale (the explorer's `zoom_base`; 21 at rest).
	func zoom_base() -> float:
		return host_zoom_base.call() if host_zoom_base.is_valid() else 21.0

	func set_zoom_base(value: float) -> void:
		if host_set_zoom_base.is_valid(): host_set_zoom_base.call(value)

	func set_facing(value: Vector3) -> void:
		if host_set_facing.is_valid(): host_set_facing.call(value)

	## The view mode (CameraController.HIGH_VIEW, THIRD_PERSON, FIRST_PERSON): the one value first_person() is read from.
	func view_mode() -> StringName:
		return host_view_mode.call() if host_view_mode.is_valid() else &"high"

	## Sets the view mode (CameraController.set_view_mode() and set_first_person() are the callers: the rest of the
	## change is theirs).
	func set_view_mode(mode: StringName) -> void:
		if host_set_view_mode.is_valid(): host_set_view_mode.call(mode)

	func set_came_from(side: String) -> void:
		if host_set_came_from.is_valid(): host_set_came_from.call(side)

	## Whether the room looked from is under rock (the explorer's sweep puts the figures on the rock's layer to match).
	func set_underfoot_rock(on: bool) -> void:
		if host_set_underfoot_rock.is_valid(): host_set_underfoot_rock.call(on)

	func has_player_spot() -> bool:
		return _player_spot.is_valid()

	func player_spot(id: String, came_from: String) -> Vector3:
		return _player_spot.call(id, came_from)

## The HUD, the features and the questions about what holds the keys. The methods a feature asked
## for with has_method() answer as the missing method did: false, or nothing done.
class UiContext extends RefCounted:
	var hud: Hud = null
	## The explorer's own arrays, the same references: what is appended shows there.
	var features: Array[Node] = []
	var context_providers: Array[Object] = []
	## The fight's director (the explorer's `combat`): what FightHooks listens to and clears.
	var combat: CombatDirector = null
	var sound: SoundEngine = null
	## The explorer's own array, the same reference: a feature appends the words it adds to a room's flags.
	var flag_sources: Array[Callable] = []
	## The Log and its notices.
	var console: ConsolePanel = null
	var _add_feature: Callable
	var host_discovery_enabled: Callable
	var host_trade_windows: Callable
	var host_flash: Callable
	var host_update_room_details: Callable
	## The status line's notice, with its one writer.
	var status := StatusNotice.new()
	var host_update_status: Callable
	## The search results list and the room menu's popup, nodes the explorer keeps in the tree.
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
	## What lies on the floor of the room, drawn (the explorer's `objects_view`).
	var objects_view: GroundItemsView = null

	## A passing message under the room panel's exits (MapExplorer.flash()); nothing where no host gave one.
	func flash(text: String) -> void:
		if host_flash.is_valid():
			host_flash.call(text)

	## The status line's notice said (redrawn by update_status() on its next pass).
	func tell(text: String) -> void:
		status.say(text)

	## The props report's dialog (the explorer's, a node in its tree).
	var props_report: AcceptDialog = null

	## The status line's notice as it stands (written only by tell()).
	func notice() -> String:
		return status.text

	## The room panel's present people and things drawn again (the explorer's `refresh_present()`).
	func refresh_present() -> void:
		if host_refresh_present.is_valid():
			host_refresh_present.call()

	## The figure hidden and the room panel saying why, while the character is away (the explorer's `show_away()`).
	func show_away() -> void:
		if host_show_away.is_valid():
			host_show_away.call()

	func update_status() -> void:
		if host_update_status.is_valid():
			host_update_status.call()

	## Keeps the settings for the next run (the explorer's `remember_settings()`).
	func remember_settings() -> void:
		if host_remember_settings.is_valid():
			host_remember_settings.call()

	## Whether the mobs are drawn where they belong (the explorer's `theory_mobs()`), and the switch.
	func theory_mobs() -> bool:
		return host_theory_mobs.is_valid() and bool(host_theory_mobs.call())

	func set_theory_mobs(on: bool) -> void:
		if host_set_theory_mobs.is_valid():
			host_set_theory_mobs.call(on)

	## The renderer the Graphics tab chose (the explorer's `renderer_choice`).
	func renderer_choice() -> String:
		return str(host_renderer_choice.call()) if host_renderer_choice.is_valid() else "auto"

	func set_renderer_choice(choice: String) -> void:
		if host_set_renderer_choice.is_valid():
			host_set_renderer_choice.call(choice)

	func update_room_details() -> void:
		if host_update_room_details.is_valid():
			host_update_room_details.call()

	## Whether Discovery mode (the explorer's own switch) is on.
	func discovery_enabled() -> bool:
		return host_discovery_enabled.is_valid() and bool(host_discovery_enabled.call())

	## The trade windows once the explorer has made them, else null.
	func trade_windows() -> Object:
		return host_trade_windows.call() if host_trade_windows.is_valid() else null

	## The notables (src/runtime/features/notable_mobs.gd) once the explorer has made them, else null.
	func keepers() -> NotableMobsScript:
		return host_keepers.call() if host_keepers.is_valid() else null

	## Whether the keys are logged (the explorer's `input_debug`).
	func input_debug() -> bool:
		return host_input_debug.is_valid() and bool(host_input_debug.call())

	## MUME's login window once it exists, else null.
	func login_dialog() -> LoginDialog:
		return host_login_dialog.call() if host_login_dialog.is_valid() else null

	func set_login_dialog(dialog: LoginDialog) -> void:
		if host_set_login_dialog.is_valid(): host_set_login_dialog.call(dialog)

	func set_account_screen(screen: AccountScreenScript) -> void:
		if host_set_account_screen.is_valid(): host_set_account_screen.call(screen)

	func set_profile_screen(screen: ProfileScreen) -> void:
		if host_set_profile_screen.is_valid(): host_set_profile_screen.call(screen)

	## Gives the profile store's save timer a place in the explorer's tree (ProfileStore.bind()).
	func bind_profile_store(store: ProfileStore) -> void:
		if host_bind_profile_store.is_valid(): host_bind_profile_store.call(store)

	## MUME's account menu once it exists, else null.
	func account_screen() -> AccountScreenScript:
		return host_account_screen.call() if host_account_screen.is_valid() else null

	## The profile screen once it was first opened, else null.
	func profile_screen() -> ProfileScreen:
		return host_profile_screen.call() if host_profile_screen.is_valid() else null

	## The explorer's viewport: the pointer, the focus, what is under the mouse.
	func viewport() -> Viewport:
		return host_viewport.call() if host_viewport.is_valid() else null

	## Puts a node of a controller's (a probe, a timer) in the explorer's tree.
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

	## Whether the command line holds a command the player has not sent yet.
	func command_pending() -> bool:
		return _command_pending.is_valid() and bool(_command_pending.call())

	func end_peek() -> void:
		if _end_peek.is_valid():
			_end_peek.call()

	## The collector's mode was changed (Collector.MODES): the explorer says so in the transcript.
	func collecting_changed(mode: String) -> void:
		if _collecting_changed.is_valid():
			_collecting_changed.call(mode)

## The one way a feature sends a command to MUME.
class Commands extends RefCounted:
	## The one sender to MMapper (ARCH.1): for what needs more than a line, its packages and its driving predicate.
	var sink: CommandSink
	var _send_to_mume: Callable
	var _press: Callable
	var _send_auto: Callable
	var _run: Callable

	## A Command as a button of the player's runs it (CommandRunner.run()): Aliases, variables and Client commands such
	## as #prompt. Nothing where no host gave a runner.
	func run(command: String) -> void:
		if _run.is_valid():
			_run.call(command)

	## The one question a control asks before it sends (ActionModel.press()): whether `action`, about `target`,
	## goes now. A press the model stops says why on the line over the band. Yes where no host gave a model.
	func press(action: StringName, target: Dictionary = {}) -> bool:
		return not _press.is_valid() or bool(_press.call(action, target))

	## Refused by the sink, with a notice, unless connected and driving; `echo` false keeps it out of the transcript.
	## Says whether the command went.
	func send_to_mume(text: String, echo: bool = true) -> bool:
		return _send_to_mume.is_valid() and bool(_send_to_mume.call(text, echo))

	## A command the feature sends by itself, not at the player's keystroke or click for it: sent like send_to_mume()
	## and, when it went, one muted line in the Log, "· inventory (auto: inventory window)" (CommandSink.send_auto();
	## `source` one of the SOURCE_* words, `said` the words for the command or "" for the command itself).
	func send_auto(text: String, source: String, said: String = "", echo: bool = false) -> bool:
		return _send_auto.is_valid() and bool(_send_auto.call(text, source, said, echo))

## The map as loaded now; each is replaced on a load, so read it where it is used.
class MapContext extends RefCounted:
	var _catalogue: Callable
	var _overlay: Callable
	var _window: Callable
	var host_current: Callable
	var host_loading: Callable
	var host_starting: Callable
	var host_world_ready: Callable
	var host_start_progress: Callable
	## The land and the sea between and around the rooms (the explorer's `world_terrain`, made once).
	var terrain: WorldTerrainScript = null
	## The distant ground seen from the room looked at (the explorer's `horizon_view`, made once).
	var horizon_view: HorizonViewScript = null
	var zones: ZoneBook = null

	## Gives the three ports at once, for a host that is not the explorer (a test).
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
	var host_take_landmarks: Callable

	## The map file and the overlay file the explorer has open ("" for none yet); the document sets the overlay's.
	func map_path() -> String:
		return str(host_map_path.call()) if host_map_path.is_valid() else ""

	func overlay_path() -> String:
		return str(host_overlay_path.call()) if host_overlay_path.is_valid() else ""

	func set_overlay_path(path: String) -> void:
		if host_set_overlay_path.is_valid(): host_set_overlay_path.call(path)

	func set_loading(on: bool) -> void:
		if host_set_loading.is_valid(): host_set_loading.call(on)

	## Whether the start is still under way: a map loading, or the run not begun or not settled yet (the shader
	## warm-up and what follows it, StartupMonitor.is_settled()). A window nobody asked for waits for it (FIX.730: the
	## data collection question, opened over the loading card on the Mobile renderer's first start, held the start
	## until it was answered, and was asked again after the restart into Mobile).
	func starting() -> bool:
		return host_starting.is_valid() and bool(host_starting.call())

	## Whether online Play may put a character in the game (ADR 0209 item 3, ADR 0242): the map loaded, the start
	## settled (the world round the body built) and the shader warm-up over, its tail included. The one owner of that
	## answer (docs/contracts/facts.json `start.play_ready`); true where no host gives one (the tests, the launcher).
	func world_ready() -> bool:
		return not host_world_ready.is_valid() or bool(host_world_ready.call())

	## How far the start is, 0..1 (StartupMonitor.progress_of()), for the words of a Play that waits.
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

	## A new map's window in the tree in place of the old one, which is freed (a load, StartupWatch.finish_load()).
	func replace_window(fresh: MapWindow) -> void:
		if host_replace_window.is_valid(): host_replace_window.call(fresh)

	## The land the map was baked for (the explorer's `world_surface`), or null.
	func world_surface() -> WorldSurfaceScript:
		return host_world_surface.call() if host_world_surface.is_valid() else null

	func set_world_surface(surface: WorldSurfaceScript) -> void:
		if host_set_world_surface.is_valid(): host_set_world_surface.call(surface)

	func take_landmarks(registry: LandmarkRegistry) -> Variant:
		return host_take_landmarks.call(registry) if host_take_landmarks.is_valid() else null

	## Makes `overlay` the one in use (the open document's adopt and reload).
	func set_overlay(overlay: MapOverlay) -> void:
		if host_set_overlay.is_valid(): host_set_overlay.call(overlay)

	## The room looked at (the explorer's `current`), "" where no host gave one.
	func current() -> String:
		return str(host_current.call()) if host_current.is_valid() else ""

	func catalogue() -> MapCatalogue:
		return _catalogue.call()

	func overlay() -> MapOverlay:
		return _overlay.call()

	func window() -> MapWindow:
		return _window.call()

	## Whether a map is being loaded (the explorer's `loading`): until it is done the map is left alone.
	func loading() -> bool:
		return host_loading.is_valid() and bool(host_loading.call())

	## The room's key in what the mob database and the notables keep (RoomKey.memory of its server id), of the map now.
	func room_key(id: String) -> String:
		return RoomKey.memory(str(catalogue().rooms[id]["server_id"]), id)

## What the overlay (prop) editor reads and calls of the explorer (ARCH.17): the map as loaded now, the room looked
## at, the camera, the open document and the way to a room, each a typed port, so that an editor never holds the
## explorer. Bound through OverlayEditor.bind_contexts(); null in an editor built without a host (a test), which every
## reader checks as it checked its `app`.
class EditorContext extends RefCounted:
	# The host's ports, set by whoever builds the context (the explorer; a test): each reads the value of the moment.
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
	var host_adopt_overlay: Callable
	var host_room_changed: Callable
	var host_busy: Callable
	var host_reload_from_disk: Callable
	var host_keep_unsaved: Callable
	var host_popup_save_picker: Callable
	var host_can_navigate: Callable
	var host_request_room: Callable
	var host_focus_room: Callable
	var host_take_up_ground: Callable
	var host_follow_ground: Callable
	var host_show_minimap: Callable
	var host_has_session: Callable
	var host_run_line: Callable

	func catalogue() -> MapCatalogue:
		return host_catalogue.call()

	func overlay() -> MapOverlay:
		return host_overlay.call()

	func window() -> MapWindow:
		return host_window.call()

	## The catalogue's layout, or null before a map is loaded.
	func layout() -> MapLayout:
		var catalogue: MapCatalogue = host_catalogue.call()
		return catalogue.layout if catalogue != null else null

	## The room being looked at (the explorer's `current`).
	func current() -> String:
		return host_current.call()

	## The room the player's body stands in.
	func body_room() -> String:
		return host_body_room.call()

	## True while a map is being loaded.
	func loading() -> bool:
		return host_loading.call()

	## The overlay file being edited ("" for none yet) and the map file.
	func overlay_path() -> String:
		return host_overlay_path.call()

	func map_path() -> String:
		return host_map_path.call()

	## The world camera, or null where the host has no rig.
	func camera() -> Camera3D:
		return host_camera.call()

	## The room drawn under a screen point, or "".
	func room_at_screen(point: Vector2) -> String:
		return host_room_at_screen.call(point)

	func mouse_position() -> Vector2:
		return host_mouse_position.call()

	## False while the menu's developer switch is off; true where there is no menu.
	func developer() -> bool:
		return host_developer.call()

	## A notice in the Log, in `colour` ("" for the console's own).
	func write_notice(text: String, colour: String = "") -> void:
		if colour.is_empty():
			host_write_notice.call(text)
		else:
			host_write_notice.call(text, colour)

	## A line echoed into the Log as typed ("> ...").
	func echo(text: String) -> void:
		host_echo.call(text)

	## The status line's notice, read and said (the explorer's `notice` and update_status()).
	func notice() -> String:
		return host_notice.call()

	func set_notice(text: String) -> void:
		host_set_notice.call(text)

	## What changed on disk under the open overlay, empty for nothing.
	func disk_changed() -> Dictionary:
		return host_disk_changed.call()

	## The open overlay document (OverlayDocument): saving, taking another up, telling it a room changed.
	func save_overlay(path: String) -> bool:
		return bool(host_save_overlay.call(path))

	func adopt_overlay(candidate: MapOverlay, then: Callable = Callable()) -> void:
		host_adopt_overlay.call(candidate, then)

	func room_changed(id: String) -> void:
		host_room_changed.call(id)

	func busy() -> bool:
		return bool(host_busy.call())

	func reload_overlay_from_disk() -> void:
		host_reload_from_disk.call()

	func keep_unsaved_overlay() -> void:
		host_keep_unsaved.call()

	## Opens the dialog that asks where to save the overlay.
	func popup_save_picker() -> void:
		host_popup_save_picker.call()

	## Whether a host gave a navigator; request_room() is false without one.
	func can_navigate() -> bool:
		return host_can_navigate.is_valid() and bool(host_can_navigate.call())

	## Takes the body or the view to `id` (Navigator.request_room()); says whether it went.
	func request_room(id: String, relocate: bool = false) -> bool:
		return host_request_room.is_valid() and bool(host_request_room.call(id, relocate))

	func focus_room() -> void:
		if host_focus_room.is_valid():
			host_focus_room.call()

	## After a relayout is taken up: the ground the layout was made with is taken over (true while the distant ground is
	## kept), and the distant ground follows the room looked at. Both pass the map of the moment.
	func take_up_ground(ground: GroundModel.GroundInput) -> bool:
		return bool(host_take_up_ground.call(ground))

	func follow_ground() -> void:
		host_follow_ground.call()

	## The minimap drawn again over the map and overlay of the moment, with the landmarks read again (a relayout taken up).
	func show_minimap() -> void:
		if host_show_minimap.is_valid():
			host_show_minimap.call()

	## Whether the host has a session to send a typed line to.
	func has_session() -> bool:
		return host_has_session.is_valid() and bool(host_has_session.call())

	## A line of the game's own command line, run as a typed line is.
	func run_line(text: String, echo_it: bool = true) -> void:
		host_run_line.call(text, echo_it)
