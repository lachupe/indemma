class_name SessionController
extends RefCounted


const AccountScreenScript = preload("res://src/runtime/hud/account_screen.gd")
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const CharLevelRequestScript = preload("res://src/runtime/session/char_level_request.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

signal held_connect_cancelled

var ports: Contexts
var step_cautions: StepCautions
var map_match: MapMatch
var changed_rooms: ChangedRooms = null
var readers: SessionReaders
var console: ConsolePanel
var hud: Hud
var group: GroupState
var vitals: CharVitals
var room_chars: RoomChars
var avatar_state: AvatarState
var occupants: RoomOccupants
var collector: Collector
var combat_feed: CombatFeed
var room_event_feed: RoomEventFeed
var combat: CombatDirector
var combat_camera: CombatCamera
var travel_zoom: TravelZoom
var rig: OrbitRig
var actor: EntityView
var objects_view: GroundItemsView
var xml_stream: XmlStream
var scout: ZoneScout
var weather: WeatherState
var weather_view: WeatherView
var lighting: MapLighting
var ground_cover: GroundCover
var world_clock: WorldClock
var socials: SocialDirector
var social_feed: SocialFeed
var lifecycle: SessionLifecycle
var mob_db: MobDatabase
var level_request: CharLevelRequestScript
var char_sheet: CharSheet
var char_modes: CharModes
var examine_popup: ExaminePopup
var main_menu: MainMenu
var commands: CommandRunner
var navigator: Navigator
var discovery: DiscoveryController
var camera_controller: CameraController
var profiles_controller: ProfilesController

func _init(session_readers: SessionReaders, session_ports: Contexts) -> void:
	HeldNodes.own(self)
	ports = session_ports
	step_cautions = StepCautions.new(session_ports)
	readers = session_readers
	changed_rooms = readers.make_changed_rooms()
	auto_commands.clock = func() -> int: return readers.clock.msec()
	skills = readers.skills
	quiet = readers.quiet
	important_log = readers.important_log
	transcript = readers.transcript
	stat_request = readers.stat_request
	teleport_look = readers.teleport_look
	actions = readers.actions
	map_match = readers.map_match
	avatar_state = readers.avatar_state

func release() -> void:
	sink.release()
	events = null
	console = null; hud = null; group = null; vitals = null; room_chars = null; occupants = null; collector = null; verbs = null; offline_doors = null
	combat_feed = null; room_event_feed = null; combat = null; combat_camera = null; travel_zoom = null; rig = null; actor = null
	objects_view = null; xml_stream = null; scout = null; weather = null; weather_view = null; lighting = null
	ground_cover = null; world_clock = null; socials = null; social_feed = null; lifecycle = null; mob_db = null
	level_request = null; char_sheet = null; char_modes = null; examine_popup = null
	main_menu = null; commands = null; navigator = null; discovery = null; camera_controller = null
	profiles_controller = null
	step_cautions = null
	tutorial_offers.release()
	tutorial_offers = null
	ports = null
	readers = null
	HeldNodes.release(self)

var relayed_unread: Dictionary[String, int] = {}

var actions: ActionModel = null
var _facts_due: bool = false
var sides := FightSides.new()
var skills: KnownSkills = null
var flee_marks := FleeMarks.new()
var track_marks := TrackMarks.new()
var stat_request: CharStatRequest = null
var teleport_look: TeleportLook = null
var quiet: QuietRead = null
var transcript: TranscriptFilter = null
var important_log: ImportantLog = null
var tell_receipts := LastTeller.new()
var tutorial_offers := TutorialOffers.new()
var auto_commands := AutoCommands.new()
var sink := CommandSink.new()
var events := ClientEvents.new()
var verbs := ClientVerbs.new()
var mapedit_requests := MapeditRequest.new()
var log_menu := LogMenu.new()
var log_settings := LogSettingsDialog.new()
var group_window := GroupWindow.new()
var fate_dialog := LineFateDialog.new()
var _door_state: DoorStateScript
var offline_doors: OfflineDoors
var _char_items: CharItemsScript
const LINK_WAIT: String = "The connection to MUME waits until the shaders are ready. It is made by itself."
const LINE_WAIT: String = "Not sent: logging in to MUME waits until the shaders are ready."
const DOOR_FLAGS: Dictionary[String, String] = {"NO_PICK": "no_pick", "NO_BASH": "no_bash", "NO_BREAK": "no_break", "NO_BLOCK": "no_block"}
var _sides_profile: Dictionary = {}
const ORDER_LINES: Dictionary[String, String] = {"none-here": "You have no loyal subjects here.",
	"asleep": "In your dreams, or what?"}

const STEP_REFUSALS: PackedStringArray = ["boat", "cannot-ride", "climb", "climb-failed", "deep-water", "door-closed",
	"exhausted", "fighting", "ice", "mount-exhausted", "mount-refuses", "no-exit", "resting", "sitting", "sleeping", "swim",
	"swim-failed", "thrown"]
var _corpse_room: String = ""
var _room_before: String = ""
var _session_upstream: String = ""
var _minimum_said: bool = false
var _login_ended: bool = false
var _connect_held: bool = false
var _hold_said: bool = false
var _placed_looked: bool = false

func setup_link() -> void:
	hud.bind_reactions(commands.engine.reactions if commands != null else hud.reactions, console, readers.comms_feed)
	install_sink()
	setup_verbs()
	ports.ui.add_node(ports.session.link_now())
	PackageRouter.of(ports.session.link_now()).on_delivery(vitals.delivery_began, vitals.delivery_ended)
	PackageRouter.of(ports.session.link_now()).on_delivery(ports.ui.hold_present, ports.ui.release_present)
	lifecycle.link = ports.session.link_now()
	lifecycle.bind_forget(readers, forget_features)
	ports.ui.add_node(room_chars)
	room_chars.listen(ports.session.link_now())
	occupants.bind(room_chars)
	occupants.races.persist = ports.persist()
	occupants.races.load_file()
	occupants.looks.persist = ports.persist()
	occupants.looks.load_file()
	hud.group.looks = occupants.looks
	occupants.looks.own_name = func() -> String: return ports.session.vitals.character if ports.session.vitals != null else ""
	occupants.looks.changed.connect(func(_key: String) -> void: hud.group.refresh())
	occupants.looks.shared_changed.connect(func(_names: Dictionary) -> void: hud.group.refresh())
	mob_db.listen(room_chars)
	mob_db.noted.connect(hud.reaction_places.tell)
	collector.bind_contexts(ports)
	if not ports.persist():
		collector.restore(false)
	collector.load_stores(ports.persist())
	var unknown_rooms := UnknownRooms.new()
	unknown_rooms.persist = ports.persist()
	unknown_rooms.load_file()
	ports.ui.add_node(unknown_rooms)
	map_match.unknown_rooms = unknown_rooms
	changed_rooms.persist = ports.persist()
	changed_rooms.load_file()
	ports.ui.add_node(changed_rooms)
	changed_rooms.listen(ports.session.link_now(), func() -> MapCatalogue: return null if ports.map.loading() else ports.map.catalogue())
	ports.ui.add_node(collector)
	collector.listen(room_chars, mob_db, ports.session.link_now())
	collector.status_changed.connect(console.set_side_status)
	collector.mode_changed.connect(func(_mode: String) -> void: ports.ui.remember_settings())
	collector.update_status()
	occupants.races.listen(readers.skill_intel, collector.capture, readers.quiet)
	ports.ui.add_node(scout)
	scout.bind(func() -> MapCatalogue: return ports.map.catalogue())
	scout.listen(ports.session.link_now())
	scout.notice.connect(hud.reaction_places.tell)
	ports.ui.add_node(vitals)
	vitals.listen(ports.session.link_now())
	readers.gmcp.listen(ports.session.link_now())
	ports.ui.add_node(char_sheet)
	char_sheet.listen(ports.session.link_now())
	ports.ui.add_node(group)
	group.listen(ports.session.link_now())
	group.event.connect(hud.reaction_places.tell)
	group.member_joined.connect(func(_id: int, member: Dictionary) -> void:
		on_group_changed()
		note_group_player(member))
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: on_group_changed())
	group.group_reset.connect(func() -> void:
		on_group_changed()
		note_group_players())
	hud.group.watch(group, PackageRouter.of(ports.session.link_now()))
	hud.group.send = sink.send
	group.following.changed.connect(feed_minimap)
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: feed_minimap())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: feed_minimap())
	group.group_reset.connect(feed_minimap)
	hud.group.view.changed.connect(feed_minimap)
	hud.group.view.changed.connect(on_group_changed)
	occupants.party = func() -> Dictionary: return hud.group.party_figures()
	group.member_updated.connect(on_member_updated)
	group.following.changed.connect(on_group_changed)
	group.following.changed.connect(func() -> void:
		if tutorial_offers != null:
			tutorial_offers.note_following(hud, group.following))
	room_chars.occupants_reset.connect(note_room_players)
	room_chars.occupant_added.connect(func(_id: int, mob: Dictionary) -> void: note_room_player(mob))
	room_chars.occupant_updated.connect(func(_id: int, mob: Dictionary, changed: PackedStringArray) -> void:
		if "name" in changed or "type" in changed:
			note_room_player(mob)
		if "labels" in changed or "name" in changed or "type" in changed:
			on_group_changed())
	hud.group.follower_picked.connect(func(_id: int) -> void: on_group_changed())
	group.following.left_behind.connect(on_left_behind)
	occupants.figure_clicked.connect(hud.group.click_figure)
	var show_vitals := func() -> void: hud.frame.show_vitals(vitals)
	vitals.vitals_changed.connect(show_vitals)
	vitals.status_changed.connect(show_vitals)
	ports.ui.add_node(avatar_state)
	avatar_state.listen(ports.session.link_now())
	hud.bind_avatar(avatar_state)
	ports.ui.console.posture.bind(avatar_state)
	hud.notices.follow_moments(readers.char_moments)
	hud.status_corner.follow_moments(readers.char_moments)
	ports.ui.add_node(quiet)
	quiet.may_send = func() -> bool: return sink.driving() and not ports.ui.trade_running()
	quiet.send_package = sink.send_package
	quiet.listen(ports.session.link_now())
	if readers.text_reader != null:
		ports.ui.add_node(readers.text_reader)
	if readers.comms_feed != null:
		ports.ui.add_node(readers.comms_feed)
	if readers.skill_intel != null:
		ports.ui.add_node(readers.skill_intel)
		readers.skill_intel.listen(ports.session.link_now())
		important_log.held_for_info = func(entry: Dictionary) -> bool:
			return (readers.skill_intel != null and readers.skill_intel.holds(entry)) \
				or (readers.text_reader != null and readers.text_reader.holds(entry))
		readers.skill_intel.people_read.connect(func(list: PlayerList, _source: String) -> void:
			commands.note_people(list.names()))
	if readers.dialog_queries != null:
		ports.ui.add_node(readers.dialog_queries)
		readers.dialog_queries.gate = ports.session.gate
		readers.dialog_queries.tracking_source = func() -> bool:
			return (readers.track != null and readers.track.tracking) \
				or (readers.skill_intel != null and TypedRead.flag(readers.skill_intel.hunting, "active"))
		readers.dialog_queries.pager_active_source = func() -> bool:
			return readers.text_reader != null and readers.text_reader.pager_active
		readers.dialog_queries.terminal_busy_source = func() -> bool:
			return (readers.text_reader != null and readers.text_reader.awaiting_reply()) \
				or (readers.skill_intel != null and readers.skill_intel.awaiting_reply())
		readers.dialog_queries.terminal_dispatcher = func(query: DialogQuery) -> bool:
			return sink.send_dialog_query(query, query.echo_line)
		PackageRouter.of(ports.session.link_now()).on(Protocol.ROOM_INFO, func(_pkg: String, _payload: Variant) -> void:
			readers.dialog_queries.invalidate_room())
		if readers.text_reader != null:
			readers.text_reader.pager_changed.connect(func(active: bool, _p: String, _pct: int, _n: bool) -> void:
				readers.dialog_queries.on_pager_changed(active))
			readers.text_reader.reply_completed.connect(func(_s: String, _sec: String, _k: String, owner: DialogQuery) -> void:
				if owner != null:
					readers.dialog_queries.complete_for_reader("text_reader", owner, true))
			readers.text_reader.action_acknowledged.connect(func(_s: String, _sec: String, _text: String) -> void:
				readers.dialog_queries.complete_for_reader("text_reader", null, true))
			readers.text_reader.reply_expired.connect(func(_s: String, _sec: String) -> void:
				readers.dialog_queries.complete_for_reader("text_reader", null, false, "timeout"))
			readers.text_reader.cleared.connect(func() -> void:
				readers.dialog_queries.clear_reader("text_reader")
				for kind: String in ["global_board", "room_board", "help_subjects", "local_map", "local_weather", "world_map", "world_weather"]:
					readers.dialog_queries.invalidate_kind(kind))
			readers.text_reader.global_unread_changed.connect(func(_counts: Dictionary) -> void:
				readers.dialog_queries.invalidate_kind("global_board"))
			readers.text_reader.room_board_changed.connect(func(_a: bool, _l: String, _t: String, _k: String) -> void:
				readers.dialog_queries.invalidate_kind("room_board"))
		if readers.skill_intel != null:
			readers.skill_intel.reply_finished.connect(func(_mode: String, ok: bool, owner: DialogQuery) -> void:
				if owner != null:
					readers.dialog_queries.complete_for_reader("skill_intel", owner, ok, "" if ok else "timeout"))
			readers.skill_intel.cleared.connect(func() -> void:
				readers.dialog_queries.clear_reader("skill_intel")
				for kind: String in ["who", "where", "whois", "quests", "achievements"]:
					readers.dialog_queries.invalidate_kind(kind))
		if readers.skills != null:
			readers.skills.changed.connect(func() -> void:
				if readers.skills.known:
					readers.dialog_queries.mark_fresh_kind("skills")
				else:
					readers.dialog_queries.invalidate_kind("skills"))
	if readers.track != null:
		ports.ui.add_node(readers.track)
		readers.track.listen(ports.session.link_now())
		readers.track.changed.connect(feed_minimap_tracks)
	ports.ui.add_node(transcript)
	transcript.send_package = sink.send_package
	transcript.write = func(text: String, color: String) -> void: console.write_to("info", text, color)
	transcript.level_command = level_request.REQUEST
	transcript.listen(ports.session.link_now(), quiet)
	console.show_boards = transcript.show_boards
	transcript.changed.connect(func() -> void: console.show_boards = transcript.show_boards)
	if not readers.viewed.viewed.is_connected(console.write_viewed):
		readers.viewed.viewed.connect(console.write_viewed)
	if readers.text_reader != null and not readers.viewed.viewed.is_connected(readers.text_reader.on_viewed):
		readers.viewed.viewed.connect(readers.text_reader.on_viewed)
	readers.viewed.listen(ports.session.link_now())
	ports.ui.add_node(important_log)
	important_log.listen(ports.session.link_now())
	ports.ui.add_node(auto_commands)
	auto_commands.write = console.write_auto
	sink.auto_commands = auto_commands
	quiet.note = sink.note_auto
	quiet.answer = console.write_auto_answer.bind(vitals)
	var auto_gate: SessionGate = ports.session.gate
	auto_gate.clock = func() -> float: return readers.clock.seconds()
	auto_gate.answered_source = func() -> bool:
		var collector: Collector = ports.session.collector
		return collector == null or collector.capture.idle()
	auto_gate.listen(ports.session.link_now())
	sink.auto_wait = auto_gate.auto_wait
	sink.player_sent = auto_gate.player_sent
	auto_gate.reading_source = quiet.reading
	quiet.gate = auto_gate
	auto_gate.question_asked.connect(quiet.drop_waiting)
	auto_gate.question_asked.connect(navigator.stop_for_question)
	console.set_source(important_log, &"line_added", "log")
	important_log.availability_changed.connect(console.use_log)
	console.use_log(important_log.available())
	important_log.line_added.connect(on_log_line)
	important_log.incoming.connect(on_reaction)
	if readers.comms_feed != null:
		important_log.watch_line.connect(readers.comms_feed.on_watch_line)
	setup_gags()
	level_request.name = "CharLevelRequest"
	ports.ui.add_node(level_request)
	level_request.bind(vitals, quiet)
	lifecycle.on_session_state(SessionLifecycle.Stage.REQUESTS, level_request.on_session_state)
	lifecycle.on_link_state(SessionLifecycle.Stage.REQUESTS, func(state: String) -> void:
		if state == "disconnected":
			level_request.stop())
	ports.ui.add_node(skills)
	skills.reader = quiet
	skills.listen(ports.session.link_now())
	ports.ui.add_node(flee_marks)
	flee_marks.bind(func() -> bool: return vitals != null and vitals.engaged(),
		func() -> Dictionary:
			if ports.map.catalogue() == null or not ports.body_view.body_confirmed:
				return {}
			return FleeRisk.room(ports.map.catalogue(), ports.body_view.body_room, door_state()),
		occupants.way_point,
		func() -> bool:
			var moves: float = CharVitals.number(vitals.vitals.get("mp"), -1.0)
			var most: float = CharVitals.number(vitals.vitals.get("maxmp"), -1.0)
			return moves >= 0.0 and most > 0.0 and moves < most * FleeMarks.FEW_MOVES)
	ports.ui.add_node(track_marks)
	track_marks.bind(readers.track,
		func() -> String: return ports.body_view.body_room,
		func(id: String) -> MapRoomView: return ports.map.window().view_of(id),
		func(id: String) -> Vector3: return ports.map.window().center(id),
		occupants.way_point)
	ports.ui.add_node(stat_request)
	stat_request.reader = quiet
	stat_request.carried = readers.char_items
	stat_request.listen(ports.session.link_now())
	ports.ui.add_node(teleport_look)
	teleport_look.reader = quiet
	teleport_look.listen(ports.session.link_now())
	hud.skill_buttons.bind_skills(skills)
	hud.spell_buttons.bind_skills(skills)
	hud.extra_buttons.bind_skills(skills)
	ports.ui.add_node(xml_stream)
	xml_stream.listen(ports.session.link_now())
	ports.ui.add_node(world_clock)
	world_clock.listen(ports.session.link_now())
	hud.bind_clock(world_clock)
	ports.ui.add_node(weather)
	weather.listen(ports.session.link_now(), xml_stream)
	lighting.bind(world_clock, weather)
	lighting.door_open = way_door_open
	lighting.closed_behind = MapRoomView.closed_behind
	ports.ui.add_node(WindowLight.Night.new(world_clock))
	ports.ui.add_node(weather_view)
	weather_view.bind(lighting)
	ports.ui.add_node(ground_cover)
	ground_cover.bind(ports.map.window(), weather, lighting)
	ports.ui.add_node(ports.session.room_objects)
	ports.session.room_objects.listen(xml_stream)
	xml_stream.combat_event.connect(on_combat_event)
	xml_stream.entity_seen.connect(on_entity_seen)
	xml_stream.speech_heard.connect(on_speech_heard)
	xml_stream.magic_seen.connect(on_magic_seen)
	PackageRouter.of(ports.session.link_now()).on_channel_text(on_channel_text)
	PackageRouter.of(ports.session.link_now()).on_rooms_known(on_rooms_known)
	xml_stream.movement_seen.connect(func(element: Dictionary) -> void: RoomOccupantsHints.movement_seen(occupants, element))
	xml_stream.achievement_earned.connect(func(element: Dictionary) -> void:
		hud.reaction_places.tell(XmlStream.text(element), Reactions.ACHIEVEMENT_RECORD)
		readers.char_moments.say(CharMoments.ACHIEVEMENT, MessagePlaces.GOT, XmlStream.text(element)))
	ports.ui.add_node(combat_feed)
	combat_feed.listen(ports.session.link_now())
	hud.notices.follow_combat(combat_feed)
	if room_event_feed != null:
		ports.ui.add_node(room_event_feed)
		room_event_feed.listen(ports.session.link_now())
		room_event_feed.stealth.connect(func(phase: String, who: String, detail: String, _event: Dictionary) -> void: combat.acts.on_stealth(phase, who, detail))
	ports.ui.add_node(combat)
	combat.bind(combat_feed, vitals, room_chars, occupants, actor)
	xml_stream.element_received.connect(combat.on_element)
	combat.voices.profile = ports.session.profile
	combat.acts.door_way = door_named
	combat.notice.connect(hud.reaction_places.tell)
	CombatGroup.bind_group(combat, group)
	ports.ui.add_node(social_feed)
	social_feed.listen(ports.session.link_now())
	social_feed.social_seen.connect(take_beckon)
	ports.ui.add_node(socials)
	socials.bind(social_feed, occupants, actor, vitals)
	socials.view_rect = func() -> Rect2: return hud.free_rect
	ports.ui.add_feature(char_modes)
	char_modes.listen(ports.session.link_now())
	var gate: SessionGate = ports.session.gate
	gate.playing_source = func() -> bool:
		return ports.session.link_now().is_open() and ports.session.game_away() in ["", "void"] and not (vitals.vitals.is_empty() and vitals.status.is_empty())
	hud.bind_bars(combat.targets, vitals, char_sheet, char_modes, group, sink.send, gate, quiet)
	hud.group_calls().bind(hud.bindings, group, sink.send, gate, PackageRouter.of(ports.session.link_now()))
	if readers != null and readers.pk_switch != null:
		hud.bind_pk(readers.pk_switch)
		tutorial_offers.bind_pk(readers.pk_switch, hud)
	if readers != null:
		hud.bind_items(char_items(), readers.room_contents, readers.room_objects.fixed)
	PackageRouter.of(ports.session.link_now()).on(Protocol.MMAPPER_COMM_GROUP, on_group_tell)
	setup_actions(gate)
	ports.ui.add_node(combat_camera)
	combat_camera.bind(rig, combat, actor, func() -> bool: return ports.body.first_person(), camera_controller.player_zoom,
		func() -> Rect2: return hud.free_rect)
	travel_zoom.locate = func() -> Vector3:
		return ports.map.window().center(ports.body_view.current) if ports.map.catalogue() != null and ports.map.catalogue().room_table.has(ports.body_view.current) else TravelZoom.NOWHERE
	room_chars.people_changed.connect(ports.ui.refresh_present)
	occupants.drawn_changed.connect(ports.ui.refresh_present)
	ports.ui.objects_view.lying_changed.connect(func() -> void: occupants.set_lying(ports.ui.objects_view.lying()))
	ports.session.room_objects.objects_changed.connect(func(_items: PackedStringArray) -> void:
		ports.ui.refresh_present()
		if readers != null and readers.text_reader != null:
			readers.text_reader.update_room_fixtures(ports.session.room_objects))
	ports.ui.set_login_dialog(LoginDialog.new())
	ports.ui.login_dialog().send = sink.send_login
	ports.ui.login_dialog().may_send = func() -> bool: return sink.refusal() != CommandSink.OBSERVING
	sink.world_wait = func() -> String: return Contexts.MapContext.wait_words(ports.map.world_ready, ports.map.start_progress)
	ports.ui.login_dialog().entry_refusal = sink.entry_refusal
	ports.ui.login_dialog().closed.connect(func() -> void: hud.gate.set_terminal_login(true))
	ports.ui.login_dialog().back_pressed.connect(func() -> void: ports.session.link_now().close())
	hud.gate.login_form_wanted.connect(back_to_login_form)
	hud.add_popup(ports.ui.login_dialog())
	hud.link.quality.silence_changed.connect(on_silence)
	lifecycle.on_session_state(SessionLifecycle.Stage.LOGIN, on_login_state)
	ports.ui.set_account_screen(AccountScreenScript.new())
	ports.ui.account_screen().bind(PackageRouter.of(ports.session.link_now()), sink.send, func() -> bool:
		return sink.driving() and not account_gated())
	ports.ui.account_screen().note = sink.note_auto
	ports.ui.account_screen().asking = ports.session.gate.question_open
	ports.ui.account_screen().tell = func(words: String) -> void: sink.notice.call(words, CommandSink.AMBER)
	ports.ui.account_screen().profile_of = profiles_controller.profile_name_for
	ports.ui.account_screen().last_played = profiles_controller.last_played_character
	ports.ui.account_screen().before_play = profiles_controller.before_account_play
	ports.ui.account_screen().entry_refusal = sink.entry_refusal
	ports.ui.account_screen().enter = sink.send_entry
	ports.ui.account_screen().preview_of = profiles_controller.preview_for
	ports.ui.account_screen().portrait.ring_tint = ProfilesController.PLAYER_RING
	ports.ui.account_screen().pins_changed.connect(ports.ui.remember_settings)
	ports.ui.account_screen().race_table = ports.session.race_table()
	ports.ui.account_screen().character_created.connect(profiles_controller.setup_created_character)
	ports.ui.account_screen().manage_requested.connect(profiles_controller.manage_character)
	ports.ui.account_screen().settings_requested.connect(hud.menu.windows.open.bind("settings"))
	ports.ui.account_screen().restore_available.connect(hud.characters_button.set_visible)
	hud.characters_button.pressed.connect(hud.menu.windows.open.bind("characters"))
	hud.add_popup(ports.ui.account_screen())
	lifecycle.on_link_state(SessionLifecycle.Stage.CONTROL, on_link_state)
	lifecycle.on_session_state(SessionLifecycle.Stage.CONTROL, on_session_state)
	PackageRouter.of(ports.session.link_now()).on_each([Protocol.MMAPPER_CHAR_REFUSED, Protocol.MMAPPER_COMBAT_EVENT, Protocol.MMAPPER_ACCOUNT_MENU,
		Protocol.MMAPPER_ACCOUNT_CHARS, Protocol.CHAR_NAME, Protocol.ROOM_INFO], on_game_package)
	PackageRouter.of(ports.session.link_now()).on(Protocol.MMAPPER_INPUT_ECHO, on_input_echo)
	PackageRouter.of(ports.session.link_now()).on_position(on_remote_position)
	PackageRouter.of(ports.session.link_now()).on_terminal(func(text: String, source: String, go_ahead: bool) -> void:
		FrameBudget.begin(&"session.terminal")
		var readable: String = AnsiText.folded(text)
		var hiding: bool = source in ["mud", "simulated-output"] and readers != null \
			and ((readers.skill_intel != null and readers.skill_intel.hides_transcript()) \
				or (readers.text_reader != null and readers.text_reader.hides_transcript())) \
			and not (go_ahead and TextReaderState.is_lone_line(text))
		if hiding:
			for part: Dictionary in DialogQueries.split_mixed_terminal_chunk(text, go_ahead):
				var answers_itself: bool = TypedRead.flag(part, "prompt") and console.ends_at_prompt()
				console.write(TypedRead.text(part, "text"), TypedRead.flag(part, "go_ahead"), AutoCommands.TAG if answers_itself else TypedRead.text(part, "kind"))
		else:
			console.write(text, go_ahead)
		if source in ["mmapper", "simulated-output"]:
			console.write_to("info", text)
		collector.capture.output_received(text, source, go_ahead)
		hear_text(readable)
		if source in ["mud", "simulated-output"]:
			if readers != null:
				if readers.dialog_queries != null:
					readers.dialog_queries.note_activity()
				readers.feed_terminal(readable, go_ahead)
			if commands != null:
				commands.engine.hear_output(readable, go_ahead, ports.session.link_now().terminal_places)
		FrameBudget.end(&"session.terminal")
	)
	if commands != null:
		commands.engine.listening = func() -> bool: return gate.playing() and gate.driving()
		var engine: CommandEngine = commands.engine
		sink.rule_source = func() -> String: return engine.rule
	PackageRouter.of(ports.session.link_now()).on_every(func(package: String, payload: Variant) -> void:
		if commands != null and not commands.scripts.runs.is_empty() and gate.playing():
			commands.scripts.hear_package(package, payload))
	if commands != null:
		sink.withheld = commands.withheld
		events.engine = commands.engine
		events.playing = gate.playing
		events.targets = combat.targets
		events.raised.connect(commands.engine.hear_event)
		events.listen(PackageRouter.of(ports.session.link_now()), lifecycle, important_log)
	PackageRouter.of(ports.session.link_now()).on_error(func(code: String, message: String) -> void:
		console.write_notice("MMapper refused that (%s): %s" % [code, message], "#ef2929")
	)
	console.command_submitted.connect(submit_typed)
	if ports.session.auto_connect():
		open_link()

func setup_gags() -> void:
	important_log.fate = func(entry: Dictionary) -> Dictionary:
		return commands.engine.fate_of_entry(entry) if commands != null else {}
	important_log.noticed = func(line: String, style: Dictionary) -> void:
		hud.highlight_notice.add(line, str(style.get("colour", "")))
	important_log.moved = func(verdict: Dictionary) -> bool:
		return is_moved(verdict) and hud.reactions.home_of(TypedRead.text(verdict, "kind_id")) == Reactions.LOG
	fate_dialog.fates_source = func() -> LineFates: return commands.engine.rule_fates() if commands != null else null
	fate_dialog.rule_source = func(key: String) -> Dictionary: return commands.engine.rule_now(key) if commands != null else {}
	fate_dialog.save_rules = func(lines: Array[Array], old: Dictionary, answer: Callable) -> void:
		if commands == null:
			answer.call("no rules are loaded")
			return
		commands.engine.change_rules(lines, old, answer)
	fate_dialog.failed.connect(func(text: String) -> void:
		if commands != null:
			commands.engine.said.emit("Edit Line Fate: " + text, true))
	hud.add_popup(fate_dialog)
	log_menu.edit_fate = func(entry: Variant) -> void: fate_dialog.open_for(entry)
	log_menu.copy_line = func(text: String) -> void:
		if not text.is_empty():
			DisplayServer.clipboard_set(text)
			console.write_notice("Copied line to clipboard.")
	log_menu.open_link = _on_console_link
	log_menu.quick_gag = _quick_gag_line
	log_menu.quick_highlight = _quick_mark_line
	log_menu.set_level = _set_line_level
	fate_dialog.saved.connect(func(lines: PackedStringArray) -> void:
		console.write_notice("Saved: %s" % ", ".join(lines))
		log_settings.refresh_rules())
	console.auto_filter.chosen.connect(ports.ui.remember_settings)
	console.settings_changed.connect(ports.ui.remember_settings)
	console.link_clicked.connect(_on_console_link)
	hud.mount(log_menu, Hud.Mount.ROOT)
	console.log_menu.connect(log_menu.open_at)
	setup_log_settings()
	setup_group_window()

func _on_console_link(kind: String, payload: String) -> void:
	match kind:
		"reader":
			for feature: Node in ports.ui.features:
				var script: Script = feature.get_script()
				if script != null and script.resource_path.get_file() == "text_dialogs.gd" and feature.has_method("open_reader_link"):
					feature.call("open_reader_link", payload)
					return
		"tell":
			if not payload.is_empty():
				console.propose("tell %s " % payload.to_lower())
		"cmd":
			if ConsoleHints.is_safe_command(payload):
				sink.send(payload)

func _quick_gag_line(entry: Dictionary) -> void:
	var plain: String = str(entry.get("plain", entry.get("text", ""))).strip_edges()
	if plain.is_empty() or commands == null:
		return
	commands.engine.run_client("gag", plain)
	if commands.engine.stopped():
		fate_dialog.open_for(entry)
	else:
		console.write_notice("Gagged: " + plain.left(60))

func _set_line_level(entry: Dictionary, level: int) -> void:
	if commands == null:
		return
	var plain: String = commands.engine.fates.clean(AnsiText.strip(TypedRead.text(entry, "plain", TypedRead.text(entry, "text"))))
	if plain.is_empty():
		return
	commands.engine.run_client("level", "^%s=%d" % [LineFates.literal_text(plain).replace("=", "\\="), level])
	if commands.engine.stopped():
		fate_dialog.open_for(entry)
	else:
		console.write_notice("Level %d: %s" % [level, plain.left(60)])

func _quick_mark_line(entry: Dictionary) -> void:
	var plain: String = str(entry.get("plain", entry.get("text", ""))).strip_edges()
	if plain.is_empty() or commands == null:
		return
	commands.engine.run_client("mark", "%s=yellow bold" % plain.replace("=", "\\="))
	if commands.engine.stopped():
		fate_dialog.open_for(entry)
	else:
		console.write_notice("Highlighted: " + plain.left(60))

func setup_log_settings() -> void:
	console.bind_prompt_light(weather)
	log_settings.console = console
	log_settings.descriptions = transcript
	log_settings.engine = func() -> CommandEngine: return commands.engine if commands != null else null
	log_settings.reload_rules = func() -> void:
		if commands != null:
			commands.reload()
	log_settings.edit_rule = func(action: Dictionary) -> void: fate_dialog.open_rule(action)
	log_settings.new_rule = func() -> void: fate_dialog.open_for("")
	log_settings.region = hud.full_dialog_region
	log_settings.full_screen = func() -> bool: return hud.full_transcript
	log_settings.set_full_screen = hud.set_full_transcript
	log_settings.auto_sized = hud.auto_sized
	log_settings.set_auto_sized = hud.set_auto_sized
	log_settings.reported.connect(func(text: String) -> void: console.write_notice(text))
	log_settings.changed.connect(ports.ui.remember_settings)
	hud.mount(log_settings, Hud.Mount.OVERLAY, log_settings.close)
	hud.laid_out.connect(func() -> void:
		if log_settings.visible:
			log_settings.place())
	hud.menu.windows.add("logsettings", LogSettingsDialog.TITLE, log_settings.open, log_settings.close,
		func() -> bool: return log_settings.visible)
	log_settings.bind_gear()

func make_embedded_log_page(closing: Callable, on_line_rules: Callable) -> LogSettingsDialog:
	var embedded := LogSettingsDialog.new()
	embedded.console = console
	embedded.descriptions = transcript
	embedded.engine = func() -> CommandEngine: return commands.engine if commands != null else null
	embedded.reload_rules = func() -> void:
		if commands != null:
			commands.reload()
	embedded.edit_rule = func(action: Dictionary) -> void: fate_dialog.open_rule(action)
	embedded.new_rule = func() -> void: fate_dialog.open_for("")
	embedded.full_screen = func() -> bool: return hud.full_transcript
	embedded.set_full_screen = hud.set_full_transcript
	embedded.auto_sized = hud.auto_sized
	embedded.set_auto_sized = hud.set_auto_sized
	embedded.reported.connect(func(text: String) -> void: console.write_notice(text))
	embedded.changed.connect(ports.ui.remember_settings)
	embedded.line_rules_requested.connect(on_line_rules)
	embedded.embed(closing)
	return embedded

func setup_group_window() -> void:
	group_window.bind(hud.group.view)
	group_window.region = hud.dialog_region
	group_window.frames_shown = func() -> bool: return hud.group_shown
	group_window.set_frames_shown = hud.set_group_shown
	group_window.put_cards_back = hud.group.put_back
	group_window.greeting = own_greeting
	group_window.introduce = introduce_myself
	hud.mount(group_window, Hud.Mount.OVERLAY, group_window.close)
	hud.laid_out.connect(func() -> void:
		if group_window.visible:
			group_window.place())
	hud.menu.windows.add("group", GroupWindow.TITLE, group_window.open, group_window.close,
		func() -> bool: return group_window.visible)
	hud.group.manage_requested.connect(group_window.open)

func setup_actions(gate: SessionGate) -> void:
	actions.load_rules()
	actions.load_ranking()
	setup_sides()
	hud.bind_actions(actions, gate)
	hud.stats.badges.bind_actions(actions)
	hud.modes.bind_actions(actions)
	actions.reported.connect(write_report)
	for source: Signal in [vitals.vitals_changed, vitals.status_changed, room_chars.people_changed,
			group.group_reset, group.following.changed, char_sheet.affects.changed]:
		source.connect(queue_facts)
	char_modes.changed.connect(func(_key: String) -> void: queue_facts())
	char_modes.changed.connect(func(_key: String) -> void: SkillActs.wear(actor, char_modes))
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: queue_facts())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: queue_facts())
	group.member_updated.connect(func(_id: int, _member: Dictionary, _changed: PackedStringArray) -> void: queue_facts())
	combat_feed.you_died.connect(func(_event: Dictionary) -> void: queue_facts())
	combat_feed.you_died.connect(func(_event: Dictionary) -> void: on_you_died())
	combat_feed.blow.connect(func(event: Dictionary) -> void:
		if str(event.get("target", "")).to_lower() == "you" and str(event.get("outcome", "")) == "hit" \
				and str(event.get("phase", "")) != "attempt" and hud != null:
			ports.ui.settle_present()
			hud.info.note_hit(str(event.get("actor", ""))))
	group.following.reply.connect(on_order_reply)
	PackageRouter.of(ports.session.link_now()).on_position(func(_payload: Dictionary) -> void: queue_facts())
	skills.changed.connect(queue_facts)
	update_facts()

func setup_sides() -> void:
	sides.load_rules()
	sides.database = mob_db
	combat.sides = sides
	sides.changed.connect(queue_facts)
	vitals.status_changed.connect(update_side)
	profiles_controller.follow_profiles()
	open_sides(ports.session.profiles(), ports.session.profile())

func open_sides(_store: ProfileStore, profile: Dictionary) -> void:
	_sides_profile = profile
	update_side()
	queue_facts()

func update_side() -> void:
	var table: ProfileRaces = ports.session.race_table() as ProfileRaces
	var race: String = ""
	if table != null:
		for word: String in [str(vitals.status.get("race", "")), str(vitals.status.get("subrace", ""))]:
			if race.is_empty() and not word.is_empty():
				race = table.race_for_mume(word)
	if race.is_empty():
		race = str(_sides_profile.get("race", ""))
	var side: String = str(table.race(race).get("side", "")) if table != null and not race.is_empty() else ""
	if side.is_empty():
		side = str(_sides_profile.get("side", ""))
	sides.set_side(side)

func take_beckon(event: Dictionary) -> void:
	if str(event.get("social", "")) == "beckon" and str(event.get("target", "")) == "you":
		group.following.beckon(str(event.get("actor", "")))

func queue_facts() -> void:
	if _facts_due:
		return
	_facts_due = true
	flush_facts.call_deferred()

func flush_facts() -> void:
	if _facts_due:
		FrameBudget.begin(&"session.facts")
		update_facts()
		FrameBudget.end(&"session.facts")

func engaged() -> bool:
	flush_facts()
	return actions != null and actions.current_facts().engaged()

func write_report(line: String) -> void:
	console.write_notice(line, "#c4a000")

func update_facts() -> void:
	_facts_due = false
	var items: CharItemsScript = char_items()
	var extra: Dictionary = {"dead": combat.own_dead(), "room": ports.body_view.body_room, "skills": skills,
		"doors": room_doors(), "room_keys": room_keys(), "class": str(ports.session.profile().get("class", ""))}
	if ports.body_view.body_confirmed and ports.session.game_away().is_empty():
		extra["riding"] = riding_here()
	if items != null:
		extra["items"] = {"inventory": items.inventory, "equipment": items.equipment, "containers": items.containers,
			"known": items.inventory_known}
	if room_indoors():
		extra["place"] = {"flags": ["indoors"]}
	actions.update(ActionFacts.gather(vitals, char_modes, room_chars, group,
		char_sheet.affects, extra))
	if actions.current_facts().engaged():
		navigator.stop_route(Navigator.FIGHT)

func door_named(object: String) -> String:
	var only: String = ""
	var doors: Array[Dictionary] = actions.current_facts().doors
	for door: Dictionary in doors:
		if not object.is_empty() and str(door.get("name", "")).to_lower() == object.to_lower():
			return str(door.get("dir", ""))
		only = str(door.get("dir", ""))
	return only if doors.size() == 1 else ""

func way_door_open(id: String, direction: String) -> bool:
	var doors: DoorStateScript = door_state()
	return doors != null and doors.is_open(DoorStateScript.key_of(ports.map.catalogue(), id), direction)

func door_state() -> DoorStateScript:
	if _door_state == null:
		for feature: Node in ports.ui.features:
			if feature is DoorStateScript:
				_door_state = feature
				_door_state.changed.connect(queue_facts)
				_door_state.far_side.connect(on_far_side)
	return _door_state

func on_left_behind(name: String) -> void:
	var place: String = ""
	if ports.map.catalogue() != null and ports.map.catalogue().room_table.has(_room_before):
		place = ports.map.catalogue().room_table.name_of(_room_before)
	var who: String = name.left(1).to_upper() + name.substr(1)
	ports.ui.flash("%s was left behind%s." % [who, (" in " + place) if not place.is_empty() else ""])

func on_far_side(direction: String, name: String, state: String) -> void:
	var what: String = name if not name.is_empty() else "door"
	var done: String = {"open": "opened", "closed": "closed", "locked": "locked"}.get(state, state)
	ports.ui.flash("The %s %s was %s from the other side." % [what, direction, done])
	if hud != null and hud.variables.is_visible_in_tree() and not hud.variables.door_value.disabled:
		ActionNotice.flash(hud.variables.door_value)

func char_items() -> CharItemsScript:
	if _char_items == null:
		_char_items = readers.char_items
		_char_items.inventory_changed.connect(func(_items: Array) -> void: queue_facts())
		_char_items.equipment_changed.connect(func(_items: Array) -> void: queue_facts())
		_char_items.container_changed.connect(func(_key: String, _listing: Dictionary) -> void: queue_facts())
	return _char_items

func riding_here() -> Dictionary:
	var here: String = ports.body_view.body_room
	var map: MapCatalogue = ports.map.catalogue()
	if map == null or ports.map.loading() or not map.room_table.has(here):
		return {}
	var ways: Dictionary = {}
	for direction: Variant in map.exits_of(here):
		var into: Array[String] = map.known_targets(here, str(direction))
		ways[str(direction)] = map.field(into[0], "ridable", "") if into.size() == 1 and map.room_table.has(into[0]) else ""
	return {"here": map.field(here, "ridable", ""), "ways": ways}

func room_indoors() -> bool:
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().room_table.has(here):
		return false
	return BakedRooms.indoor(ports.map.catalogue(), here)

func room_keys() -> PackedStringArray:
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().room_table.has(here):
		return PackedStringArray()
	var server: String = ports.map.catalogue().room_table.server_of(here)
	return PackedStringArray([RoomKey.server(server), here]) if not server.is_empty() else PackedStringArray([here])

func room_doors() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().room_table.has(here):
		return found
	var exits: Dictionary = ports.map.catalogue().exits_of(here)
	for direction: String in MapDoorWord.offered_ways(ports.map.catalogue(), here, door_names()):
		var flags: PackedStringArray = []
		for flag: Variant in TypedRead.arr(TypedRead.dict_of(exits[direction]), "door_flags"):
			if DOOR_FLAGS.has(str(flag)):
				flags.append(DOOR_FLAGS[str(flag)])
		var word: String = MapDoorWord.word(ports.map.catalogue(), here, direction, door_names())
		found.append({"dir": direction, "name": "" if word == MapDoorWord.ANY_DOOR else word, "flags": flags})
	var doors: DoorStateScript = door_state()
	return doors.doors_for(found, ports.map.catalogue().room_table.server_of(here)) if doors != null else found

func door_names() -> String:
	return discovery.door_names() if discovery != null else DiscoveryOptions.DOOR_NAMES_FOUND

func door_word(direction: String) -> String:
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().room_table.has(here):
		return ""
	var doors: DoorStateScript = door_state()
	var server: String = ports.map.catalogue().room_table.server_of(here)
	if doors != null and not doors.room.is_empty() and doors.room == server and not doors.name_of(direction).is_empty():
		return doors.name_of(direction)
	return MapDoorWord.word(ports.map.catalogue(), here, direction, door_names())

func secret_door_word() -> String:
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().room_table.has(here):
		return MapDoorWord.ANY_DOOR
	var way: String = MapDoorWord.first_secret_way(ports.map.catalogue(), here, door_names())
	return door_word(way) if not way.is_empty() else MapDoorWord.ANY_DOOR

func hear_text(text: String) -> void:
	for line: String in AnsiText.strip(text).split("\n", false):
		if not line.strip_edges().is_empty():
			actions.heard(line)

func on_order_reply(answer: Dictionary) -> void:
	var line: String = ORDER_LINES.get(str(answer.get("result", "")), "")
	if not line.is_empty():
		actions.refused(&"order", line)

func on_combat_event(element: Dictionary) -> void:
	hud.reaction_places.tell(XmlStream.text(element), Reactions.FIGHT_LINE)

func on_group_changed() -> void:
	occupants.later(LateWork.PARTY, RoomOccupantsParty.party_changed.bind(occupants), true)

const MEMBER_FIGURE_FIELDS: PackedStringArray = ["mapid", "label", "name", "type"]

const MEMBER_MAP_FIELDS: PackedStringArray = ["mapid", "label", "name", "type"]

func feed_minimap() -> void:
	hud.minimap.show_group(hud.group.view.map_marks(), group.following.own_room())

func feed_minimap_tracks() -> void:
	if hud == null or hud.minimap == null:
		return
	hud.minimap.show_tracks(readers.track.map_snapshot() if readers != null and readers.track != null else {})

func on_member_updated(id: int, member: Dictionary, changed: PackedStringArray) -> void:
	if "name" in changed or "type" in changed:
		note_group_player(member)
	if "mapid" in changed:
		CombatGroup.member_moved(combat, id, way_to(int(CharVitals.number(member.get("mapid"), 0.0))))
	for field: String in MEMBER_MAP_FIELDS:
		if field in changed:
			feed_minimap()
			break
	for field: String in MEMBER_FIGURE_FIELDS:
		if field in changed:
			on_group_changed()
			return

func way_to(server: int) -> String:
	var here: String = ports.body_view.body_room
	if server <= 0 or ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().room_table.has(here):
		return ""
	for direction: String in CommandRunner.STEPS:
		for target: String in ports.map.catalogue().known_targets(here, direction):
			if ports.map.catalogue().room_table.server_of(target) == str(server):
				return direction
	return ""

func on_entity_seen(_element: Dictionary) -> void:
	pass

func on_speech_heard(element: Dictionary) -> void:
	hud.messages.speech(element)
	if hud.reactions.answer(CommsFeed.kind_of_element(element)).zone == Reactions.COMMS:
		console.write_to("comms", AnsiText.one_line(XmlStream.text(element)))
	for kind: String in [LastTeller.DIRECT, LastTeller.GROUP]:
		hear_tell(kind, LastTeller.from_speech(element, kind), XmlStream.text(element), LastTeller.Source.MARKUP)
	if commands != null:
		commands.note_candidate(LastTeller.sent_from_speech(element), LastTeller.Tier.TELL)
		commands.note_candidate(LastTeller.speaker_from_speech(element), LastTeller.Tier.SEEN)
		commands.input_controller.steps.heard(RoomSteps.spoken_with(element))
	hud.group_calls().speech(element)
	if readers != null and readers.comms_feed != null:
		readers.comms_feed.on_speech(element)

func on_magic_seen(_element: Dictionary) -> void:
	pass

func on_channel_text(payload: Dictionary) -> void:
	note_unread(Protocol.COMM_CHANNEL_TEXT + " " + str(payload.get("channel", "?")))
	for kind: String in [LastTeller.DIRECT, LastTeller.GROUP]:
		hear_tell(kind, LastTeller.from_channel(payload, kind), TypedRead.text(payload, "text"), LastTeller.Source.CHANNEL)
	if commands != null:
		commands.note_candidate(LastTeller.sent_from_channel(payload), LastTeller.Tier.TELL)
		commands.note_candidate(LastTeller.speaker_from_channel(payload), LastTeller.Tier.SEEN)
	hud.group_calls().channel_text(payload)
	if readers != null and readers.comms_feed != null:
		readers.comms_feed.on_channel_text(payload)

func note_room_player(mob: Dictionary) -> void:
	if commands == null:
		return
	var named: String = LastTeller.same_side_room_player(mob)
	if not named.is_empty():
		commands.note_candidate(named, LastTeller.Tier.SEEN)

func note_room_players() -> void:
	for id: int in room_chars.order:
		if room_chars.occupants.has(id):
			note_room_player(room_chars.occupants[id])

func note_group_player(member: Dictionary) -> void:
	if commands == null:
		return
	var named: String = LastTeller.same_side_group_player(member)
	if not named.is_empty():
		commands.note_candidate(named, LastTeller.Tier.SEEN)

func note_group_players() -> void:
	for id: int in group.members:
		note_group_player(group.members[id])

func on_group_tell(_package: String, payload: Variant) -> void:
	var fields: Dictionary = TypedRead.dict_of(payload)
	var speaker: String = TypedRead.text(fields, "speaker")
	if readers != null and readers.comms_feed != null:
		readers.comms_feed.on_group_tell(fields)
	if commands != null:
		commands.note_candidate(LastTeller.teller(speaker), LastTeller.Tier.SEEN)
	notify_tell(LastTeller.GROUP, LastTeller.teller(speaker), TypedRead.text(fields, "text"), LastTeller.Source.GROUP)
	occupants.looks.hear(LastTeller.teller(speaker), TypedRead.text(fields, "text"))

func own_greeting() -> String:
	return occupants.looks.greeting(occupants.looks.avatars.avatar_for(ports.session.profile())) if group.has_players() else ""

func own_look() -> Dictionary:
	var profile: Dictionary = ports.session.profile()
	var named: String = PlayerRaces.key_of(ports.session.vitals.character) if ports.session.vitals != null else ""
	if named.is_empty() or not ports.session.gate.in_game or PlayerRaces.key_of(str(profile.get("name", ""))) != named:
		return {}
	var avatar: String = occupants.looks.avatars.avatar_for(profile)
	return {"name": named, "avatar": avatar} if not avatar.is_empty() else {}

func introduce_myself() -> void:
	var words: String = own_greeting()
	if not words.is_empty():
		sink.send("gtell " + words)

func hear_tell(kind: String, named: String, text: String, source: LastTeller.Source) -> void:
	if named.is_empty():
		return
	if kind == LastTeller.DIRECT:
		commands.told_by(named)
	else:
		commands.note_candidate(named, LastTeller.Tier.SEEN)
	var plain: String = AnsiText.plain(text)
	var parts: Dictionary = GroupCalls.split_line(plain)
	var words: String = TypedRead.text(parts, "said") if LastTeller.teller(TypedRead.text(parts, "who")) == named else plain
	notify_tell(kind, named, words, source)

func notify_tell(kind: String, speaker: String, words: String, source: LastTeller.Source, verdict: Dictionary = {}) -> void:
	if speaker.is_empty() or words.is_empty() or ports.ui.sound == null or ports.ui.sound.notes == null or commands == null:
		return
	if not tell_receipts.first_copy(kind, speaker, words, source, readers.clock.seconds()):
		return
	var choice: Dictionary = commands.engine.rule_fates().for_kind(kind) if verdict.is_empty() else verdict
	ports.ui.sound.notes.message(kind, choice)

func is_moved(verdict: Dictionary) -> bool:
	var zone: String = TypedRead.text(verdict, "zone")
	return not zone.is_empty() and zone != hud.reactions.home_of(TypedRead.text(verdict, "kind_id"))

func place_line(kind: String, verdict: Dictionary) -> void:
	var zone: String = TypedRead.text(verdict, "zone")
	var attention: int = TypedRead.int_of(TypedRead.dict(verdict, "style"), "level")
	if zone in [Reactions.TOAST, Reactions.CARD] and attention >= 3 and TypedRead.int_of(verdict, "level") > 0:
		return
	if zone in [Reactions.LOG, Reactions.TRANSCRIPT] or (zone == Reactions.COMMS and kind in CommsFeed.KINDS) \
			or (zone == Reactions.FLOAT and kind in [LastTeller.DIRECT, LastTeller.GROUP]):
		return
	hud.reaction_places.show(zone, TypedRead.text(verdict, "cleaned"),
		Reactions.hex(TypedRead.text(TypedRead.dict(verdict, "mark"), "colour")))

func on_reaction(verdict: Dictionary) -> void:
	var kind: String = TypedRead.text(verdict, "kind_id")
	place_line(kind, verdict)
	if kind == "comm.narrate" and commands != null:
		commands.note_candidate(LastTeller.speaker_from_line(TypedRead.text(verdict, "cleaned")), LastTeller.Tier.SEEN)
	if kind in [LastTeller.DIRECT, LastTeller.GROUP]:
		var parts: Dictionary = GroupCalls.split_line(TypedRead.text(verdict, "cleaned"))
		var speaker: String = LastTeller.teller(TypedRead.text(parts, "who"))
		if not speaker.is_empty():
			notify_tell(kind, speaker, TypedRead.text(parts, "said"), LastTeller.Source.LOG, verdict)
	elif ports.ui.sound != null and ports.ui.sound.notes != null:
		ports.ui.sound.notes.message(kind, verdict)

func on_rooms_known(package: String, _payload: Variant) -> void:
	note_unread(package)

func note_unread(what: String) -> void:
	relayed_unread[what] = TypedRead.int_of(relayed_unread, what) + 1

func connect_held() -> bool:
	return _connect_held

func connect_wait_words() -> String:
	return LINK_WAIT if ports.session.link_held() and _connect_held and not ports.session.link_now().is_open() else ""

func link_wait_words() -> String:
	if ports.session.link_held() and ports.session.link_now().is_open():
		return LINE_WAIT
	return connect_wait_words()

func drop_held_connect() -> void:
	_connect_held = false
	_hold_said = false

func watch_held_connect() -> void:
	if not _connect_held:
		return
	if not ports.session.link_held():
		open_link()
	elif not _hold_said:
		_hold_said = true
		console.write_notice(LINK_WAIT)

func open_link() -> void:
	if ports.session.link_held():
		_connect_held = true
		return
	drop_held_connect()
	var link: MumeLink = ports.session.link_now()
	link.url = ports.session.mmapper_url()
	hud.reaction_places.tell("Connecting to " + link.target() + "…", Reactions.LINK_CONNECTING)
	link.open(link.url)

func toggle_link() -> void:
	if _connect_held:
		drop_held_connect()
		console.write_notice("The waiting connection is cancelled.")
		held_connect_cancelled.emit()
	elif ports.session.link_now().state == "disconnected":
		open_link()
	else:
		ports.session.link_now().close()

func collecting_changed(mode: String) -> void:
	match mode:
		Collector.DEVELOPER:
			console.write_notice("Collecting (Developer): %s with no " % collector.kinds_text()
				+ "description yet will be examined, one at a time, whenever this client drives the session and nobody is "
				+ "fighting. The eye at the top or `#collect off` stops it.")
		Collector.CAREFUL:
			console.write_notice(("Collecting: %s with no description yet will be examined, one at a time, whenever this client drives the session. It stops at "
				+ "the first sign of a fight and waits %d s after the last. The eye at the top or `#collect off` stops it.")
				% [collector.kinds_text(), Collector.SHUN_SECONDS])
		_:
			console.write_notice("Collecting stopped: %d looks sent." % collector.sent)

func submit_typed(text: String) -> void:
	if not ports.session.remote_echo():
		sink.send_typed_login(text)
		return
	commands.run_typed(text)

func run_line(text: String, echo: bool = true) -> void:
	var verb: ClientVerbs.Verb = verbs.find(text)
	if verb != null:
		if echo and verb.echo:
			console.echo("> " + text)
		verb.run.call(text)
		return
	var word: String = text.strip_edges().to_lower()
	if STEP_WORDS.has(word) and ports.session.game_away().is_empty():
		step_cautions.warn(str(STEP_WORDS[word]), vitals, world_clock)
	if door_state() != null:
		door_state().note_typed(text)
	var examined: int = examine_popup.typed_figure(text) if examine_popup != null else -1
	if examined >= 0:
		examine_popup.send_typed_examine(text, examined, func(line: String) -> bool: return sink.send(line, echo))
		return
	sink.send(text, echo)

func scouting(args: String) -> void:
	var was_active: bool = scout.active()
	var said: String = scout.command("scouting " + args)
	if not said.is_empty():
		console.write_notice(said, "#7f956a")
	if scout.active() and not was_active and collector.mode != Collector.DISABLED:
		collector.set_mode(Collector.DISABLED)
		console.write_notice("The collector is off while scouting: it looks by itself, and MUME's rules forbid scripts that act on what they perceive. `#collect on` turns it on again.", "#c4a000")

const STEP_WORDS: Dictionary = {"n": "north", "north": "north", "e": "east", "east": "east", "s": "south",
	"south": "south", "w": "west", "west": "west", "u": "up", "up": "up", "d": "down", "down": "down"}

func on_login_state(payload: Dictionary) -> void:
	var login: Dictionary = payload.get("login", {}) if payload.get("login") is Dictionary else {}
	var state: SessionState = SessionState.of(payload)
	var away: bool = state.gone() or state.in_game
	var was: bool = ports.ui.login_dialog().active()
	ports.ui.login_dialog().show_prompt({} if away else login, TypedRead.flag(payload, "echo", true))
	if not ports.ui.login_dialog().active():
		hud.gate.set_terminal_login(false)
	if away or ports.ui.login_dialog().active():
		_login_ended = false
	elif was:
		_login_ended = true
	update_account_hold()

func back_to_login_form() -> void:
	hud.gate.set_terminal_login(false)
	ports.ui.login_dialog().reopen()

func account_gated() -> bool:
	return ports.ui.login_dialog().active() or _login_ended

func update_account_hold() -> void:
	var profile: bool = profiles_controller.profile_open()
	if ports.ui.login_dialog() != null:
		ports.ui.login_dialog().set_held(profile)
	if ports.ui.account_screen() != null:
		ports.ui.account_screen().set_held(profile or (ports.ui.login_dialog() != null and ports.ui.login_dialog().active()))

func setup_verbs() -> void:
	verbs = ClientVerbs.new()
	offline_doors = OfflineDoors.install(verbs, ports, door_state, func(text: String) -> void: console.write(text + "\n"), takes_offline_step)
	verbs.add("offline-step", takes_offline_step, run_offline_step, "n")

func run_socials(args: String) -> void:
	console.write_notice(socials.command("socials " + args))
	ports.ui.remember_settings()

func run_collect(args: String) -> void:
	console.write_notice(collector.command("collect " + args))

func create_ticket(description: String) -> void:
	if ports.map.catalogue() == null or ports.map.loading():
		console.write_reply("#createticket: no map is loaded yet.", "#c4a000")
		return
	var chosen := EditSelection.new()
	chosen.looked_at = ports.body_view.current
	chosen.body = ports.body_view.body_room
	var answer: Dictionary = mapedit_requests.submit(description.strip_edges(), ports.map.catalogue(), chosen, ports.map.overlay_path())
	console.write_reply("#createticket: " + str(answer["message"]), "" if TypedRead.flag_of(answer["ok"]) else "#c4a000")

func takes_offline_step(text: String) -> bool:
	return STEP_WORDS.has(text.strip_edges().to_lower()) and navigator.free_travel() \
		and not ports.session.game_away() in ["rented", "quit", "menu"]

func run_offline_step(text: String) -> void:
	navigator.move_key(str(STEP_WORDS[text.strip_edges().to_lower()]), false)

func install_sink() -> void:
	var model: ActionModel = actions
	var session: Contexts.SessionContext = ports.session
	var screen: ConsolePanel = console
	var capture: Collector = collector
	var walking: Navigator = navigator
	var ui: Contexts.UiContext = ports.ui
	sink.link_source = session.link_now
	sink.echo = func(text: String) -> void: screen.echo(text)
	sink.echo_auto = func(text: String) -> void: screen.echo_auto(text)
	sink.notice = func(text: String, color: String) -> void: screen.write_notice(text, color)
	sink.remote_echo = session.remote_echo
	sink.link_wait = link_wait_words
	sink.taps = [
		func(text: String) -> void: capture.capture.command_sent(text),
		func(text: String) -> void: model.line_sent(text),
		func(text: String) -> void: walking.move_sent(text),
		func(text: String) -> void:
			var from_dialog: bool = sink.sending_dialog()
			var query: DialogQuery = sink.sending_query()
			if readers != null and readers.text_reader != null:
				readers.text_reader.note_command(text, from_dialog, query)
			if readers != null and readers.skill_intel != null:
				readers.skill_intel.note_command(text, from_dialog, query),
		func(text: String) -> void:
			note_group_tell_sent(text)
			note_tell_sent(text),
		func(text: String) -> void:
			if ui.hud != null:
				ui.hud.needs.line_sent(text)]
	sink.on_unechoed = func(said: String) -> void: capture.capture.login_noted.emit(said)

func note_tell_sent(text: String) -> void:
	if commands == null:
		return
	var target: String = LastTeller.sent_tell_target(text)
	if not target.is_empty():
		commands.note_candidate(target, LastTeller.Tier.TELL)

func note_group_tell_sent(text: String) -> void:
	var body: String = CommsFeed.group_tell_command_text(text)
	if body.is_empty():
		return
	var line: String = "You tell the group '%s'" % body
	if readers != null and readers.comms_feed != null:
		var shown: String = important_log.in_group_tell_colour(line) if important_log != null else line
		readers.comms_feed.on_group_tell_sent(body, shown)
	if important_log != null:
		important_log.add_local_group_tell(line)
	elif console != null:
		console.write_log_note(line, "", {"plain": line, "text": line, "local": true, "route": "log",
			"source": "group_tell", "tags": ["comm", "comm.gtell"]})

func on_log_line(entry: Dictionary) -> void:
	if not TypedRead.flag(entry, "local"):
		tutorial_offers.hear_log(hud, entry)
	if str(entry.get("route", "log")) != "screen" or is_moved(TypedRead.dict(entry, "fate")):
		return
	var text: String = str(entry.get("text", entry.get("plain", "")))
	if text.strip_edges().is_empty():
		return
	if LastTeller.DIRECT in TypedRead.arr_of(entry.get("tags", [])) or LastTeller.is_group_tell(AnsiText.plain(text)):
		return
	var answer: Reactions.Answer = hud.reactions.answer(Reactions.SCREEN_LINE)
	hud.reactions.ring(answer)
	if answer.zone == Reactions.FLOAT and answer.colour.is_empty():
		hud.messages.add_marked(AnsiText.coloured(AnsiText.trim(text.replace("\r", ""))))
	else:
		hud.reaction_places.show(answer.zone, AnsiText.plain(text).strip_edges(), answer.colour)

func on_link_state(state: String) -> void:
	console.set_link_state(state if ports.session.link_now().last_error.is_empty() else "%s · %s" % [state, ports.session.link_now().last_error])
	hud.link.use(ports.session.link_now().current_transport())
	hud.link.show_state(state, "", "", "", ports.session.link_now().last_error)
	if state == "connected":
		_minimum_said = false
		hud.reaction_places.tell("Connected to " + ports.session.link_now().target() + ".", Reactions.LINK_CONNECTED)
		ports.body_view.confirm_body(false)
		update_body_look()
	elif state == "disconnected":
		var lost: String = ports.session.link_now().last_error
		hud.reaction_places.tell(lost if not lost.is_empty() else "Disconnected.", Reactions.LINK_LOST)
		if _session_upstream == "connected":
			tell_closed(lost, not lost.is_empty())
		set_remote_echo(true)
		ports.ui.login_dialog().end()
		hud.gate.set_terminal_login(false)
		_login_ended = false
		update_account_hold()
		console.set_read_only(true, "Not connected to MMapper")
		hud.set_shared_mode(false)
		if commands != null and commands.input_controller != null:
			commands.input_controller.cancel_holds()
		if commands != null:
			commands.engine.forget_partial()
			commands.scripts.stop_all("the link dropped")
		navigator.end_peek()
		navigator.stop_route(Navigator.LINK_DOWN)
		ports.body_view.confirm_body(false)
		update_body_look()
		lifecycle.forget(SessionReaders.LINK_DOWN)
		_session_upstream = ""
		if not ports.session.game_away().is_empty():
			ports.session.set_game_away("")
			show_body()

func tell_closed(why: String, by_itself: bool) -> void:
	var words: String = "Disconnected. " + AwayWords.closed(why) if by_itself else "Disconnected."
	if by_itself and ports.session.game_away() in ["", "void"]:
		tell_lost(words)
	else:
		ports.ui.tell(words)

func tell_lost(words: String) -> void:
	ports.ui.status.say(words, HudStyle.markup_colour(&"danger"))

func on_silence(silent: bool) -> void:
	if silent:
		tell_lost("%s. The connection may be lost." % hud.link.quality.silence_words())
	else:
		ports.ui.tell("%s answers again." % hud.link.quality.host)

func forget_features() -> void:
	tell_receipts.forget()
	if commands != null:
		commands.timers.forget()
		commands.forget_tellers()
	hud.group_calls().forget()
	tutorial_offers.clear(hud)
	hud.quick.clear()
	hud.gauges.clear()
	ground_cover.forget()
	for feature: Node in ports.ui.features:
		if feature.has_method("forget") and not readers.owns(feature):
			feature.call("forget")

func on_input_echo(_package: String, payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	if str(fields.get("source", "")) != "telnet":
		return
	var text: String = str(fields.get("text", ""))
	if collector != null:
		collector.capture.external_command(text)
	if actions != null:
		actions.external_command(text)
	if hud != null and not text.is_empty():
		hud.needs.line_sent(text)

func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	var role: String = state.role
	var upstream: String = state.upstream if state.has_upstream else "unknown"
	var game: String = state.game
	var pill: String = AwayWords.pill(game) if upstream == "connected" else ""
	console.set_link_state("%s · MUME %s%s · %s" % [ports.session.link_now().state, upstream, "" if pill.is_empty() else " · " + pill, role])
	hud.link.show_state(ports.session.link_now().state, upstream, role, pill, ports.session.link_now().last_error)
	console.set_read_only(not state.driving())
	hud.set_shared_mode(state.shared())
	set_remote_echo(TypedRead.flag(payload, "echo", true))
	var short: PackedStringArray = state.missing()
	if not short.is_empty() and not _minimum_said:
		_minimum_said = true
		hud.reaction_places.tell("This MMapper is older than this client needs (%s): update it, or some features will not work." % ", ".join(short), Reactions.LINK_OLD)
	var was: String = _session_upstream
	_session_upstream = upstream
	if upstream == "disconnected":
		commands.engine.forget_partial()
		if was == "connected":
			tell_closed(ports.session.link_now().last_error, true)
			leave_game("gone")
	elif game in ["rented", "quit", "menu", "void"]:
		leave_game(game)
	elif game == "playing" or (upstream == "connected" and ports.session.game_away() == "gone"):
		return_to_game()

func leave_game(why: String) -> void:
	if ports.session.game_away() == why:
		return
	var was: String = ports.session.game_away()
	ports.session.set_game_away(why)
	navigator.stop_route(Navigator.LEFT_GAME)
	if was.is_empty():
		navigator.end_peek()
		ports.body_view.confirm_body(false)
		update_body_look()
	if why == "void":
		readers.forget(SessionReaders.IN_VOID)
		combat.targets.select(-1, false)
	elif was in ["", "void"]:
		lifecycle.forget(SessionReaders.LEFT_GAME)
		discovery.forget_room_info()
	if why != "void":
		hud.messages.clear()
		hud.gauges.clear()
	ports.ui.show_away()
	var words: Array = AwayWords.of(why)
	hud.reaction_places.tell("%s. %s" % [words[0], words[1]], Reactions.LINK_AWAY)
	if why != "gone":
		ports.ui.tell(str(words[0]) + ".")

func return_to_game() -> void:
	if ports.session.game_away().is_empty():
		return
	var from_void: bool = ports.session.game_away() == "void"
	ports.session.set_game_away("")
	show_body()
	if from_void and not ports.session.last_position().is_empty() and ports.map.catalogue() != null and not ports.map.loading():
		apply_remote_position()
	ports.ui.update_room_details()

func show_body() -> void:
	actor.visible = not ports.body_view.body_room.is_empty()
	navigator.show_observed()

func on_game_package(package: String, payload: Variant) -> void:
	var frame: Dictionary = payload if payload is Dictionary else {}
	if package == Protocol.ROOM_INFO and not ports.body_view.body_placed():
		ports.ui.update_room_details()
	if package == Protocol.ROOM_INFO and payload is Dictionary and (frame.get("id") is int or frame.get("id") is float):
		tutorial_offers.sync_room(hud, TypedRead.int_val(frame.get("id")), ports.session.profile(), ports.session.race_table())
	if package == Protocol.MMAPPER_CHAR_REFUSED and payload is Dictionary:
		actions.refused_event(frame)
		if str(frame.get("reason", "")) != ActionModel.REASON_QUEUED:
			navigator.stop_route(str(frame.get("text", "refused")).strip_edges())
	if package == Protocol.MMAPPER_COMBAT_EVENT and payload is Dictionary:
		var kind: String = str(frame.get("kind", ""))
		var detail: String = str(frame.get("detail", ""))
		if kind == "refused" and detail in STEP_REFUSALS:
			step_cautions.answered()
		elif kind == "ride" and str(frame.get("actor", "")) == "you":
			tutorial_offers.note_ride(hud, detail)
	if _login_ended and package in [Protocol.MMAPPER_ACCOUNT_MENU, Protocol.MMAPPER_ACCOUNT_CHARS]:
		_login_ended = false
		ports.ui.account_screen().reopen()
	if ports.session.game_away() in ["", "void"] or not package in [Protocol.CHAR_NAME, Protocol.ROOM_INFO]:
		return
	return_to_game()
	if package != Protocol.ROOM_INFO or not payload is Dictionary or ports.session.last_position().is_empty():
		return
	var said: Variant = frame.get("id")
	var known: int = MumeLink.server_id(ports.session.last_position())
	if (said is float or said is int) and known >= 0 and TypedRead.int_val(said) == known \
			and ports.map.catalogue() != null and not ports.map.loading():
		apply_remote_position()

func set_remote_echo(echo: bool) -> void:
	ports.session.set_remote_echo(echo)
	console.set_secret(not echo)

func on_remote_position(payload: Dictionary) -> void:
	if _session_upstream == "disconnected":
		return
	if MumeLink.room_token(payload) != MumeLink.room_token(ports.session.last_position()):
		step_cautions.answered()
		if not ports.body_view.body_room.is_empty() and ports.body_view.body_confirmed:
			_room_before = ports.body_view.body_room
	ports.session.set_last_position(payload)
	if ports.session.game_away() in ["rented", "quit", "menu", "void"]:
		return
	tutorial_offers.sync_room(hud, MumeLink.server_id(payload), ports.session.profile(), ports.session.race_table())
	if ports.session.game_away() == "gone":
		return_to_game()
	if ports.map.catalogue() == null or ports.map.loading():
		return
	apply_remote_position()
	say_corpse()

func on_you_died() -> void:
	navigator.stop_route(Navigator.DIED)
	if ports.body_view.body_confirmed and not ports.body_view.body_room.is_empty():
		_corpse_room = ports.body_view.body_room

func say_corpse() -> void:
	if _corpse_room.is_empty() or ports.map.catalogue() == null or not ports.map.catalogue().room_table.has(_corpse_room):
		return
	var at: String = ports.body_view.body_room if ports.body_view.body_confirmed else ""
	if at.is_empty():
		return
	if at == _corpse_room:
		ports.ui.flash("Your corpse is here.")
		_corpse_room = ""
		return
	var place: String = ports.map.catalogue().room_table.name_of(_corpse_room)
	var steps: PackedStringArray = KnownRoute.way(ports.map.catalogue(), at, _corpse_room)
	if steps.is_empty():
		ports.ui.flash("Your corpse: %s (no known way from here)." % place)
	else:
		ports.ui.flash("Your corpse: %s, %d step%s: %s" % [place, steps.size(), "" if steps.size() == 1 else "s",
			KnownRoute.short(steps)])
func apply_remote_position() -> bool:
	ports.ui.hold_present()
	var placed: bool = place_remote_position()
	ports.ui.release_present()
	return placed

func place_remote_position() -> bool:
	var placed: Dictionary = map_match.place(ports.map.catalogue(), ports.session.last_position())
	var how: String = str(placed["how"])
	var id: String = str(placed["room"])
	if how == MapMatch.SEARCHING:
		var searched: bool = ports.body_view.body_how == MapMatch.SEARCHING
		ports.body_view.place_synced(MapMatch.SEARCHING)
		update_body_look()
		ports.ui.update_room_details()
		if not searched:
			ports.ui.tell("Position unknown: MMapper is searching (%s)." % ("%d rooms fit" % TypedRead.int_of(placed, "count") if TypedRead.int_of(placed, "count") > 0 else "no room fits"))
		return false
	if id.is_empty():
		var described: String = str(ports.session.last_position().get("name", "an unknown room"))
		hud.reaction_places.tell(("MUME gave no room id for \"%s\": the body is not placed." if MumeLink.server_id(ports.session.last_position()) < 0
			else "MUME's room \"%s\" is not in the loaded map.") % described, Reactions.MAP_UNPLACED)
		ports.body_view.confirm_body(false)
		update_body_look()
		ports.ui.update_room_details()
		return false
	var was: String = ports.body_view.body_how
	ports.body_view.place_synced(how)
	update_body_look()
	var stood: bool = id == ports.body_view.body_room
	if navigator.confirm_room(id) and was != how and how == MapMatch.GUESS:
		ports.ui.tell("Position guessed: %d rooms fit; the likeliest is shown." % TypedRead.int_of(placed, "count"))
	if readers != null and readers.track != null:
		readers.track.note_room(id)
	if stood and how == MapMatch.CONFIRMED:
		discovery.note_visit(id, id)
	return true

func update_body_look() -> void:
	var placed: bool = ports.body_view.body_placed()
	actor.marks.set_spirit(ports.session.link_now().is_open() and not placed)
	navigator.show_observed()
	if placed != _placed_looked:
		_placed_looked = placed
		ports.ui.update_room_details()

func save_mobs() -> void:
	if mob_db.save_file() == OK:
		ports.ui.flash("Mob database saved to " + mob_db.path)
	else:
		ports.ui.flash(mob_db.error)
