class_name SessionController
extends RefCounted

# The explorer's (src/runtime/app/map_explorer.gd) side of the MMapper session: the link and the stores and feeds that
# listen to it wired up (setup_link()), the command line's lines run or sent to MUME, the link's and the session's
# states followed -- a character leaving the game and coming back --, and MMapper's position taken up as where the
# body stands. Moved out of the explorer as it was (docs/current/architecture.md, "Split files"). The link, the stores and
# what the rest of the game reads of the session (remote_echo, last_remote_position, game_away) stay the explorer's;
# this keeps only what nothing else reads.

const AccountScreenScript = preload("res://src/runtime/hud/account_screen.gd")
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const CharLevelRequestScript = preload("res://src/runtime/session/char_level_request.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

## What it reads of the explorer, typed (ARCH.17, docs/current/architecture.md, "Controllers take ports"): the contexts, and
## its peers as fields set by ExplorerRoot.wire_session(), released on predelete.
var ports: Contexts
## The warning of a step typed ahead (G.6, G.9, G.10).
var step_cautions: StepCautions
var map_match: MapMatch
var readers: SessionReaders
var console: ConsolePanel
var hud: Hud
var group: GroupState
var vitals: CharVitals
var room_chars: RoomChars
## The avatars' states (FEAT.477): the first item of the player's status row and of each member's.
var avatar_state := AvatarState.new()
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
var editor: OverlayEditor
var main_menu: MainMenu
var commands: CommandRunner
var navigator: Navigator
var discovery: DiscoveryController
var camera_controller: CameraController
var profiles_controller: ProfilesController

func _init(session_readers: SessionReaders, session_ports: Contexts) -> void:
	ports = session_ports
	step_cautions = StepCautions.new(session_ports)
	readers = session_readers
	auto_commands.clock = func() -> int: return readers.clock.msec()   # as it is now: use_clock() swaps it (FEAT.355)
	skills = readers.skills
	quiet = readers.quiet
	important_log = readers.important_log
	transcript = readers.transcript
	stat_request = readers.stat_request
	actions = readers.actions
	map_match = readers.map_match

## Lets go of the peers on the explorer's predelete, so that nothing here holds what the explorer frees.
func release() -> void:
	sink.link_source = Callable()
	sink.echo = Callable()
	sink.notice = Callable()
	sink.remote_echo = Callable()
	sink.taps = []
	sink.on_unechoed = Callable()
	console = null; hud = null; group = null; vitals = null; room_chars = null; occupants = null; collector = null; verbs = null; offline_doors = null
	combat_feed = null; room_event_feed = null; combat = null; combat_camera = null; travel_zoom = null; rig = null; actor = null
	objects_view = null; xml_stream = null; scout = null; weather = null; weather_view = null; lighting = null
	ground_cover = null; world_clock = null; socials = null; social_feed = null; lifecycle = null; mob_db = null
	level_request = null; char_sheet = null; char_modes = null; examine_popup = null; editor = null
	main_menu = null; commands = null; navigator = null; discovery = null; camera_controller = null
	profiles_controller = null
	step_cautions = null
	ports = null

## How many have arrived of what MMapper relays and nothing reads yet -- Comm.Channel.Text, by
## channel, and Room.Known.* -- as XmlStream.seen counts the markup. See on_channel_text.
var relayed_unread: Dictionary[String, int] = {}

## What the character can do now (TODO 8.13 step 2, docs/current/session-and-protocol.md, "Action rules"): the one action model. Its facts are put
## together here (update_facts()) whenever one of the stores they come from changes, never per frame; the HUD's
## controls and the explorer's fight keys ask it before they send (ActionModel.press()), and MUME's refusals teach
## it (hear_text(), on_order_reply()). It sends nothing by itself.
var actions: ActionModel = null
var _facts_due: bool = false
## Who is a friend and whom not to anger (TODO 8.13 step 2b): the shipped rules, the player's side from the
## character's race, the mob database's flags and the profile's hand list (setup_friends()). The fight has them
## (CombatDirector.friends) and the action model stops an attack on them (ActionFacts.about()).
var friends := FriendRules.new()
var _friends_store: ProfileStore
## The skills and spells the character knows (TODO 8.13 step 6): MMapper.Char.Skills, and the quiet `prac` once
## each time a character comes into the game (the user, 2026-10-01, answer 11), beside the level request.
var skills: KnownSkills = null
## The flight risks on the exits during a fight (G.4).
var flee_marks := FleeMarks.new()
## The quiet `stat` once a session, after the `prac` (FIX.30).
var stat_request: CharStatRequest = null
## The client's own reads, `prac` and the level request, sent quietly (docs/current/session-and-protocol.md, "Transcript filter and quiet reads"): through MMapper's
## quiet command where it has one, typed and not echoed otherwise.
var quiet: QuietRead = null
## What the transcript leaves out, the room's description; its `shown` is View > "Room descriptions in the
## transcript". It also says in the Info tab when a quiet read was refused or failed.
var transcript: TranscriptFilter = null
## The prioritised Log (TODO 9.7b; the spec's section 37): MMapper's ranked lines, kept, and the rules the user edits
## (LogRuleEditor). Where it is not available() the Log shows the full stream.
var important_log: ImportantLog = null
## The collector's own looks in the Log (FIX.213): one muted line each, and their replies kept out of it.
var auto_commands := AutoCommands.new()
## The one way a line or package goes to MMapper (ARCH.1); made here so it exists before anything binds sink.send.
var sink := CommandSink.new()
## The client's own bare words, asked once by run_line() (ARCH.1): only the offline step and door (FEAT.364).
var verbs := ClientVerbs.new()
## `#createticket TEXT`: a bug or a request for the room viewed, sent to the project's Worker (FEAT.280).
var mapedit_requests := MapeditRequest.new()
## The Log's rule editor (MMapper's ranking), opened from the Log's menu on a line (LogMenu).
var log_rules := LogRuleEditor.new()
## A Log line's short menu: Gag, Highlight, Rank (FEAT.57).
var log_menu := LogMenu.new()
## The Log & Transcript settings (FEAT.57), opened by the gear on the prompt line.
var log_settings := LogSettingsDialog.new()
## The Highlight list (FEAT.43): highlights.txt in the user folder, applied to the lines the Log keeps.
var highlight_list := HighlightList.new()
## The Gag editor (FEAT.35), opened from the Log's menu on a line: it writes a `#gag` action (FEAT.368), and makes
## Highlights too (FEAT.43).
var gag_editor := GagEditor.new()
## The explorer's features the facts read, found once they have joined (after setup_link()): DoorState, CharItems.
var _door_state: DoorStateScript
var offline_doors: OfflineDoors # the game's part of a door offline (FEAT.218)
var _char_items: CharItemsScript
## The door flags of the map that a rule of the door row reads, as the rules' `ahead` has them.
const DOOR_FLAGS: Dictionary[String, String] = {"NO_PICK": "no_pick", "NO_BASH": "no_bash", "NO_BREAK": "no_break", "NO_BLOCK": "no_block"}
var _friends_profile: Dictionary = {}
## MUME's line for the answer to an order that reached nobody (MMapper's followers package, `result`).
const ORDER_LINES: Dictionary[String, String] = {"none-here": "You have no loyal subjects here.",
	"asleep": "In your dreams, or what?"}

## The reasons of a refused move (MMapper.Combat.Event `refused`) that answer a step.
## The move refusals of MMapper's CombatLines (its g_moveRefusals): each answers one step.
const STEP_REFUSALS: PackedStringArray = ["boat", "cannot-ride", "climb", "climb-failed", "deep-water", "door-closed",
	"exhausted", "fighting", "ice", "mount-exhausted", "mount-refuses", "no-exit", "resting", "sitting", "sleeping", "swim",
	"swim-failed", "thrown"]
## Where the character died and the corpse lies, "" for none (G.14).
var _corpse_room: String = ""
## The room the body stood in before the last position MMapper gave: where a lost follower was left (G.11).
var _room_before: String = ""
## The upstream the last MMapper.Session.State named, to tell MUME going from MUME never having been there.
var _session_upstream: String = ""
## Whether this connection was told that MMapper is below the minimum (SessionState.MINIMUM).
var _minimum_said: bool = false
## MUME's login has just gone by in the login window's sight (on_login_state()), and its account menu has not
## been printed yet: the character select does not ask for its `list` until it has (account_gated()).
var _login_ended: bool = false

func setup_link() -> void:
	install_sink()
	setup_verbs()
	ports.ui.add_node(ports.session.link_now())
	lifecycle.link = ports.session.link_now()
	lifecycle.bind_forget(readers, forget_features)
	ports.ui.add_node(room_chars)
	room_chars.listen(ports.session.link_now())
	occupants.bind(room_chars)
	mob_db.listen(room_chars)
	# What the mob database did by itself, in the full stream (the user: "I need a log entry for stuff the automatic examination is doing").
	mob_db.noted.connect(func(text: String) -> void: console.write_notice(text))
	collector.bind_contexts(ports)
	# Careful by default (the explorer's settings restore the player's choice); a test run keeps no state and never
	# speaks to MUME on its own.
	if not ports.persist():
		collector.restore(false)
	collector.load_stores(ports.persist())
	ports.ui.add_node(collector)
	collector.listen(room_chars, mob_db, ports.session.link_now())
	collector.status_changed.connect(console.set_side_status)
	collector.mode_changed.connect(func(_mode: String) -> void: ports.ui.remember_settings())
	collector.update_status()
	# The zone scouting (docs/current/map-knowledge.md, "Zone scouting"): records MMapper's packages, sends nothing.
	ports.ui.add_node(scout)
	scout.bind(func() -> MapCatalogue: return ports.map.catalogue())
	scout.listen(ports.session.link_now())
	scout.notice.connect(func(text: String) -> void: console.write_notice(text, "#7f956a"))
	ports.ui.add_node(vitals)
	vitals.listen(ports.session.link_now())
	# `$gmcp.` (FEAT.369): every package's last payload, read by the commands.
	readers.gmcp.listen(ports.session.link_now())
	ports.ui.add_node(char_sheet)
	char_sheet.listen(ports.session.link_now())
	ports.ui.add_node(group)
	group.listen(ports.session.link_now())
	group.event.connect(func(text: String) -> void: console.write_to("group", text))
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: on_group_changed())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: on_group_changed())
	group.group_reset.connect(on_group_changed)
	hud.group.watch(group, PackageRouter.of(ports.session.link_now()))
	# Follow and protect (TODO 12.9): a frame's menu, the figure's (RoomMenu.add_figure_items()) and the two keys send their one command through here; who leads is fed to the minimap.
	hud.group.send = sink.send
	group.following.changed.connect(feed_minimap)
	# The group on the minimap (TODO 12.4): from the group's own signals, a snapshot's among them; never polled.
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: feed_minimap())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: feed_minimap())
	group.group_reset.connect(feed_minimap)
	# The group's figures in the room (TODO 12.1): the crowd asks who of it is the player's own at every layout
	# (party_figures()), and is told when that changes with nobody coming or going: a member's room, label or name,
	# the followers' list, a label Room.Chars brings, the follower orders go to. A click on a figure is a click on
	# its frame.
	occupants.party = func() -> Dictionary: return hud.group.party_figures()
	group.member_updated.connect(on_member_updated)
	group.following.changed.connect(on_group_changed)
	room_chars.occupant_updated.connect(func(_id: int, _mob: Dictionary, changed: PackedStringArray) -> void:
		if "labels" in changed or "name" in changed or "type" in changed:
			on_group_changed())
	hud.group.follower_picked.connect(func(_id: int) -> void: on_group_changed())
	group.following.left_behind.connect(on_left_behind)
	occupants.figure_clicked.connect(hud.group.click_figure)
	var show_vitals := func() -> void: hud.frame.show_vitals(vitals)
	vitals.vitals_changed.connect(show_vitals)
	vitals.status_changed.connect(show_vitals)
	# The avatar's state (FEAT.477): one owner, AvatarState, from Char.Vitals, the group, Room.Chars and the death line;
	# the player's frame leads its status row with it, the group's frames put it after each name.
	ports.ui.add_node(avatar_state)
	avatar_state.watch(vitals, group, room_chars)
	avatar_state.listen(ports.session.link_now())
	hud.bind_avatar(avatar_state)
	# The client's own reads go through one helper (QuietRead): only while this client drives and no trade runs, as
	# MMapper's quiet command where it has one (the reply hidden, its pager answered), else typed and never echoed.
	# It hears the session's state ahead of those who ask through it.
	ports.ui.add_node(quiet)
	quiet.may_send = func() -> bool: return sink.driving() and not ports.ui.trade_running()
	quiet.send_package = sink.send_package
	quiet.listen(ports.session.link_now())
	# What the transcript leaves out (TranscriptFilter): the filter asked of MMapper at every attach, and nothing
	# said of what was hidden; a quiet read that was refused or failed is one line in the Info tab.
	ports.ui.add_node(transcript)
	transcript.send_package = sink.send_package
	transcript.write = func(text: String, color: String) -> void: console.write_to("info", text, color)
	transcript.level_command = level_request.REQUEST
	transcript.listen(ports.session.link_now(), quiet)
	# MUME's viewer (ViewedTexts, FIX.847): every viewed text goes into the Transcript whole, under its title, until the
	# long-text reader (FEAT.467) opens it too.
	if not readers.viewed.viewed.is_connected(console.write_viewed):
		readers.viewed.viewed.connect(console.write_viewed)
	readers.viewed.listen(ports.session.link_now())
	# The prioritised Log (ImportantLog): MMapper's ranked lines and rules; the rule editor sends through it.
	ports.ui.add_node(important_log)
	important_log.send_package = sink.send_package
	# The user's Log rules are kept here and given again to a fresh MMapper (ADR 0170: MMapper saves nothing); a test keeps none.
	important_log.rules_path = ImportantLog.RULES_FILE if ports.persist() else ""
	important_log.listen(ports.session.link_now())
	# The client's own commands (FIX.213): each says itself in the Log with its source, "· examining the
	# hardened ranger (auto: collector)", "· inventory (auto: inventory window)". A look's reply is shown in the Log
	# like a typed one (FEAT.125: no examine reply is kept out any more).
	ports.ui.add_node(auto_commands)
	auto_commands.write = console.write_log_note
	sink.auto_commands = auto_commands
	quiet.note = sink.note_auto
	# FIX.714: one gate for every command the client sends by itself (CommandSink.send_auto(), QuietRead.ask()): no
	# fight in the room, the character and the room known, the last command answered and a few seconds of quiet after
	# it. The player's own lines start the quiet again; the capture counts what MUME has answered.
	var auto_gate: SessionGate = ports.session.gate
	auto_gate.clock = func() -> float: return readers.clock.seconds()
	auto_gate.answered_source = func() -> bool:
		var collector: Collector = ports.session.collector
		return collector == null or collector.capture.idle()
	auto_gate.listen(ports.session.link_now())
	sink.auto_wait = auto_gate.auto_wait
	sink.player_sent = auto_gate.player_sent
	quiet.gate = auto_gate
	# HUD v1 round 3, point 16: the compact Log shows the ranked lines while MMapper gives them, the full stream
	# otherwise and in the opened-up reader (ConsolePanel.use_log()); a right click on a Log line opens its rule.
	console.set_source(important_log, &"line_added", "log")
	important_log.availability_changed.connect(console.use_log)
	console.use_log(important_log.available())
	important_log.line_added.connect(on_log_line)
	log_rules.bind(important_log)
	hud.add_popup(log_rules)
	setup_gags()
	level_request.name = "CharLevelRequest"
	ports.ui.add_node(level_request)
	level_request.bind(vitals, quiet)
	lifecycle.on_session_state(SessionLifecycle.Stage.REQUESTS, level_request.on_session_state)
	lifecycle.on_link_state(SessionLifecycle.Stage.REQUESTS, func(state: String) -> void:
		if state == "disconnected":
			level_request.stop())
	# The quiet `prac`: once a session, with the character's first room, and when the player asks for it in the
	# slots' menu (KnownSkills): as the level request, only while this client drives and not while a trade runs.
	# MUME's answer, the practice table, is hidden where MMapper has the quiet command, and printed otherwise.
	ports.ui.add_node(skills)
	skills.reader = quiet
	skills.listen(ports.session.link_now())
	# The quiet `stat`, the same once a session with the first room, after the `prac`: the status line's OB, DB and
	# PB from the start (FIX.30).
	# What a flight risks, marked on the exits while the character fights (G.4, FleeMarks).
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
	ports.ui.add_node(stat_request)
	stat_request.reader = quiet
	stat_request.listen(ports.session.link_now())
	# The slots beside the fight line show the character's own skills and spells from it.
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
		console.write_to("info", XmlStream.text(element), "#c4a000"))
	ports.ui.add_node(combat_feed)
	combat_feed.listen(ports.session.link_now())
	if room_event_feed != null:
		ports.ui.add_node(room_event_feed)
		room_event_feed.listen(ports.session.link_now())
	ports.ui.add_node(combat)
	combat.bind(combat_feed, vitals, room_chars, occupants, actor)
	combat.notice.connect(func(text: String) -> void: console.write_notice(text, "#e0876a"))
	# The group in the fight (TODO 12.3): the tints of its blows, the mark on one close to death, where one went.
	CombatGroup.bind_group(combat, group)
	ports.ui.add_node(social_feed)
	social_feed.listen(ports.session.link_now())
	ports.ui.add_node(socials)
	socials.bind(social_feed, occupants, actor, vitals)
	socials.view_rect = func() -> Rect2: return hud.free_rect
	ports.ui.add_feature(char_modes)
	char_modes.listen(ports.session.link_now())
	# The bottom bars (TODO 11.7) show while a character is in the game: attached, not away, MUME has sent its vitals.
	var gate: SessionGate = ports.session.gate
	gate.playing_source = func() -> bool:
		return ports.session.link_now().is_open() and ports.session.game_away() in ["", "void"] and not (vitals.vitals.is_empty() and vitals.status.is_empty())
	hud.bind_bars(combat.targets, vitals, char_sheet, char_modes, group, sink.send, gate, quiet)
	# The group's calls (TODO 12.3): said by a key or from the fight line's list, one command a press; heard from
	# MUME's speech markup, GMCP's Comm.Channel.Text and MMapper.Comm.Group (ARCH.8 slice 6), only shown.
	hud.group_calls().bind(hud.bindings, group, sink.send, gate, PackageRouter.of(ports.session.link_now()))
	PackageRouter.of(ports.session.link_now()).on(Protocol.MMAPPER_COMM_GROUP, on_group_tell)
	setup_actions(gate)
	ports.ui.add_node(combat_camera)
	# The zoom a fight is framed within and eased back to is the player's own, not the pace's.
	combat_camera.bind(rig, combat, actor, func() -> bool: return ports.body.first_person(), camera_controller.player_zoom)
	# The pace frames the rooms the steps went through, where the map draws them.
	travel_zoom.locate = func() -> Vector3:
		return ports.map.window().center(ports.body_view.current) if ports.map.catalogue() != null and ports.map.catalogue().rooms.has(ports.body_view.current) else TravelZoom.NOWHERE
	# The room panel's line of who and what is here follows the room's population.
	room_chars.occupants_reset.connect(ports.ui.refresh_present)
	room_chars.occupant_added.connect(func(_id: int, _mob: Dictionary) -> void: ports.ui.refresh_present())
	room_chars.occupant_removed.connect(func(_id: int, _mob: Dictionary) -> void: ports.ui.refresh_present())
	room_chars.occupant_updated.connect(func(_id: int, _mob: Dictionary, _changed: PackedStringArray) -> void: ports.ui.refresh_present())
	ports.session.room_objects.objects_changed.connect(func(_items: PackedStringArray) -> void: ports.ui.refresh_present())
	# MUME's login as a window (docs/current/hud-and-input.md, "Start screen, login and characters"). Its handler of the session's state is connected ahead of
	# the character select's, which reads the same state after it and must find itself gated (account_gated()):
	# `game` is "menu" at the login prompt too, and a `list` sent there would be taken for the account's name.
	ports.ui.set_login_dialog(LoginDialog.new())
	ports.ui.login_dialog().send = sink.send_login
	ports.ui.login_dialog().may_send = func() -> bool: return sink.driving()
	# "Remember me" (TODO 11.10): the flag only; MMapper keeps what it relays, in memory while it runs (ADR 0170).
	ports.ui.login_dialog().remember = func(on: bool) -> void:
		sink.send_package(Protocol.MMAPPER_SESSION_REMEMBER_LOGIN, {"remember": on})
	ports.ui.login_dialog().built_in = func() -> bool:
		return LinkChoice.kind_of(ports.session.link_now().current_transport()) == "embedded"
	hud.add_popup(ports.ui.login_dialog())
	lifecycle.on_session_state(SessionLifecycle.Stage.LOGIN, on_login_state)
	# The character select (TODO 11.9): before on_session_state, so that the `list` it asks for at the
	# menu goes out ahead of anything the menu's notice prints.
	ports.ui.set_account_screen(AccountScreenScript.new())
	ports.ui.account_screen().bind(PackageRouter.of(ports.session.link_now()), sink.send, func() -> bool:
		return sink.driving() and not account_gated())
	ports.ui.account_screen().note = sink.note_auto
	ports.ui.account_screen().play_requested.connect(profiles_controller.on_account_play)
	# Window 2 of the start (TODO 11.10): each character's profile on its row, and a play that loads it, or makes
	# it first.
	ports.ui.account_screen().profile_of = profiles_controller.profile_name_for
	ports.ui.account_screen().last_played = profiles_controller.last_played_character
	ports.ui.account_screen().before_play = profiles_controller.before_account_play
	# Online Play waits until the world can run (ADR 0209 item 3); the offline list never waits.
	ports.ui.account_screen().world_ready = ports.map.world_ready
	ports.ui.account_screen().world_progress = ports.map.start_progress
	hud.add_popup(ports.ui.account_screen())
	lifecycle.on_link_state(SessionLifecycle.Stage.CONTROL, on_link_state)
	lifecycle.on_session_state(SessionLifecycle.Stage.CONTROL, on_session_state)
	PackageRouter.of(ports.session.link_now()).on_each([Protocol.MMAPPER_CHAR_REFUSED, Protocol.MMAPPER_COMBAT_EVENT, Protocol.MMAPPER_ACCOUNT_MENU,
		Protocol.MMAPPER_ACCOUNT_CHARS, Protocol.CHAR_NAME, Protocol.ROOM_INFO], on_game_package)
	PackageRouter.of(ports.session.link_now()).on_position(on_remote_position)
	PackageRouter.of(ports.session.link_now()).on_terminal(func(text: String, source: String, go_ahead: bool) -> void:
		# Main shows the stream as MMapper sends it (its own filter has left out what the transcript leaves out).
		console.write(text, go_ahead)
		# MMapper's own replies are the client side of the conversation, and are kept with ours.
		if source in ["mmapper", "simulated-output"]:
			console.write_to("info", text)
		collector.capture.output_received(text, source, go_ahead)
		# The action model reads the same text for the timed states: a bash beginning and ending.
		hear_text(text)
		# The player's actions (FEAT.368) hear MUME's lines, and what MMapper shows in MUME's place; never MMapper's own.
		if source in ["mud", "simulated-output"] and commands != null:
			commands.engine.hear_output(text, go_ahead)
	)
	PackageRouter.of(ports.session.link_now()).on_error(func(code: String, message: String) -> void:
		console.write_notice("MMapper refused that (%s): %s" % [code, message], "#ef2929")
	)
	console.command_submitted.connect(submit_typed)
	if ports.session.auto_connect():
		open_link()

## The Gags (FEAT.34, since FEAT.368 the player's `#gag` actions) on top of MMapper's Log; a Log line's menu, which a
## right click on it opens (the Gag editor, the Highlight editor, MMapper's rule editor); the Log & Transcript settings
## (FEAT.57: the Gags on/off, reload, the rules folder, the automatic commands, the console's own settings).
func setup_gags() -> void:
	important_log.gag = func(entry: Dictionary) -> bool: return commands != null and commands.engine.gags_entry(entry)
	log_menu.rank_line = log_rules.open_for
	gag_editor.save_gag = func(pattern: String, label: String) -> String:
		if commands == null:
			return "no rules are loaded"
		commands.engine.run_client("gag", (">%s " % label if not label.is_empty() else "") + pattern)
		return "it is not a pattern" if commands.engine.stopped() else ""
	hud.add_popup(gag_editor)
	log_menu.gag_line = gag_editor.open_for
	gag_editor.saved.connect(func(rule: String) -> void:
		console.write_notice("%s saved: %s" % ["Highlight" if gag_editor.mode == "highlight" else "Gag", rule]))
	setup_highlights()
	# The (auto) lines' filter (FEAT.36) and the console's settings (FEAT.57): kept in the user settings.
	console.auto_filter_changed.connect(ports.ui.remember_settings)
	console.settings_changed.connect(ports.ui.remember_settings)
	hud.mount(log_menu, Hud.Mount.ROOT)
	console.log_menu.connect(log_menu.open_at)
	setup_log_settings()

## The Log & Transcript settings (FEAT.57): since FEAT.59 the Settings window's Log and Transcript tab, which stands
## beside the room info panel and never covers it; the gear on the prompt line opens the window on it (or closes it
## there); Escape (Close dialog) or the window's x closes it.
func setup_log_settings() -> void:
	log_settings.console = console
	log_settings.descriptions = transcript
	log_settings.engine = func() -> CommandEngine: return commands.engine if commands != null else null
	log_settings.reload_rules = func() -> void:
		if commands != null:
			commands.reload()
	log_settings.highlights = highlight_list
	log_settings.region = hud.full_dialog_region
	log_settings.reported.connect(func(text: String) -> void: console.write_notice(text))
	log_settings.changed.connect(ports.ui.remember_settings)
	var settings: SettingsWindow = main_menu.settings
	log_settings.embed(settings.close)
	settings.add_page(SettingsWindow.LOG, log_settings)
	settings.tab_shown.connect(func(tab: String) -> void:
		if tab == SettingsWindow.LOG:
			log_settings.open())
	console.settings_requested.connect(func() -> void: settings.toggle(SettingsWindow.LOG))

## The Highlights (FEAT.43): the client-wide Highlight list on the lines the Log keeps (after the Gags), drawn by the
## console; a level-3 one also said beside the player's frame. Its groups in the Log & Transcript settings, its editor the Gag editor's.
func setup_highlights() -> void:
	ports.ui.add_node(highlight_list)
	important_log.highlight = highlight_list.highlight
	print("highlights: %d rules, %s engine%s" % [highlight_list.rules().size(), highlight_list.engine_kind,
		"" if highlight_list.problems.is_empty() else " (%s)" % "; ".join(highlight_list.problems)])
	highlight_list.highlighted.connect(func(_rule: Dictionary, line: String, style: Dictionary) -> void:
		if TypedRead.int_of(style, "level", 1) >= 3:
			hud.highlight_notice.add(line, str(style.get("colour", ""))))
	gag_editor.highlights = highlight_list
	log_menu.highlight_line = gag_editor.open_highlight_for

## The action model (TODO 8.13 step 2): its rules read, the HUD given it, its facts kept from the stores' own
## signals, and MUME's refusals handed to it. Nothing here sends a command.
func setup_actions(gate: SessionGate) -> void:
	actions.load_rules()
	# The smart panel's ranking (step 4): which action is the right thing now is the model's to say.
	actions.load_ranking()
	setup_friends()
	hud.bind_actions(actions, gate)
	# Step 2c: the mood, the alertness and the wimpy, and the mode letters, ask it too, and a refusal MMapper
	# reports ends their wait.
	hud.stats.badges.bind_actions(actions)
	hud.modes.bind_actions(actions)
	# A report of a wrong block is in the transcript too, where it can be copied.
	# By a method, not a lambda: a lambda made here holds this controller, which holds `actions`, whose signal would
	# hold the lambda -- a ring of counted references that nothing frees (the controller, the model, the friends' rules
	# and the facts, with their four scripts: nine "ObjectDB instances leaked at exit" and four "resources still in
	# use" of every run until 2026-10-09).
	actions.reported.connect(write_report)
	for source: Signal in [vitals.vitals_changed, vitals.status_changed, room_chars.occupants_reset,
			group.group_reset, group.following.changed, char_sheet.affects.changed]:
		source.connect(queue_facts)
	char_modes.changed.connect(func(_key: String) -> void: queue_facts())
	room_chars.occupant_added.connect(func(_id: int, _mob: Dictionary) -> void: queue_facts())
	room_chars.occupant_removed.connect(func(_id: int, _mob: Dictionary) -> void: queue_facts())
	room_chars.occupant_updated.connect(func(_id: int, _mob: Dictionary, _changed: PackedStringArray) -> void: queue_facts())
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: queue_facts())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: queue_facts())
	group.member_updated.connect(func(_id: int, _member: Dictionary, _changed: PackedStringArray) -> void: queue_facts())
	# The fight's own reading of the player's death, which Char.Vitals may not word.
	combat_feed.you_died.connect(func(_event: Dictionary) -> void: queue_facts())
	combat_feed.you_died.connect(func(_event: Dictionary) -> void: on_you_died())
	# A blow that hit the player: the attacker's row in the room info panel pulses (FEAT.25 decision 13).
	combat_feed.blow.connect(func(event: Dictionary) -> void:
		if str(event.get("target", "")).to_lower() == "you" and str(event.get("outcome", "")) == "hit" \
				and str(event.get("phase", "")) != "attempt" and hud != null:
			hud.info.note_hit(str(event.get("actor", ""))))
	group.following.reply.connect(on_order_reply)
	# The room the body stands in is a fact too (step 5): an armed action ends when it changes.
	PackageRouter.of(ports.session.link_now()).on_position(func(_payload: Dictionary) -> void: queue_facts())
	# Step 6: the skills known are a fact, for the door row's skills and a place action's `requires`.
	skills.changed.connect(queue_facts)
	update_facts()

## The friends' rules (FriendRules): read, given the mob database, handed to the fight (which the HUD's
## controls read them from), and kept up: the side from the character's race (Char.StatusVars, else the profile's), the hand list from the profile that is open.
func setup_friends() -> void:
	friends.load_rules()
	friends.database = mob_db
	combat.friends = friends
	# A verdict changed: the controls ask the model again.
	friends.changed.connect(queue_facts)
	friends.marked.connect(save_friends)
	vitals.status_changed.connect(update_side)
	profiles_controller.follow_profiles()
	open_friends(ports.session.profiles(), ports.session.profile())

## The profile that is open: its hand list is the one the rules read and the room menu changes.
func open_friends(store: ProfileStore, profile: Dictionary) -> void:
	_friends_store = store
	_friends_profile = profile
	friends.hand = ProfileFriends.list_of(profile)
	update_side()
	queue_facts()

## A mark was made or taken away: the profile is written.
func save_friends() -> void:
	ProfileFriends.save(_friends_store, _friends_profile, friends.hand)

## The player's side (data/races.json: free or shadow): from MUME's word for the character's race, else from the
## profile's race; "" while neither says.
func update_side() -> void:
	var table: ProfileRaces = ports.session.race_table() as ProfileRaces
	var race: String = ""
	if table != null:
		for word: String in [str(vitals.status.get("race", "")), str(vitals.status.get("subrace", ""))]:
			if race.is_empty() and not word.is_empty():
				race = table.race_for_mume(word)
	if race.is_empty():
		race = str(_friends_profile.get("race", ""))
	var side: String = str(table.race(race).get("side", "")) if table != null and not race.is_empty() else ""
	if side.is_empty():
		side = str(_friends_profile.get("side", ""))
	friends.set_side(side)

## A line the player typed himself that attacks by a keyword whose first match in the room is a friend, or one
## not to be angered: the line over the fight band says so ("Careful: man is Fortress guard (do not anger)"). The
## line is sent all the same: typing is never blocked.
func warn_typed(text: String) -> void:
	var words: String = friends.typed_warning(text, room_chars, group, combat.targets.opponent_id())
	if not words.is_empty():
		hud.notice().say(words, TYPED_WARNING_SECONDS)

const TYPED_WARNING_SECONDS: float = 4.0

## A store the facts come from changed: they are put together again once, after everything this frame has said.
func queue_facts() -> void:
	if _facts_due:
		return
	_facts_due = true
	update_facts.call_deferred()

## A report of a wrong block (ActionModel.reported) into the transcript.
func write_report(line: String) -> void:
	console.write_notice(line, "#c4a000")

## The facts the action rules are decided from, out of the stores as they are now (ActionFacts.gather(), which
## lists what is filled and what is left unsaid). The room's flags are not handed down yet: walking is always sent,
## and the rules that read a place (camp, track) have no control asking them. Since step 6 the room's doors are:
## the ones the client may name, with MUME's word on each (room_doors()), the skills known, what is carried, and
## the names the room goes by in the place actions' data. Since step 3, whether the room and the rooms round it
## take mounts: the loaded map's `ridable` field of the body's room and of the room behind each known exit, while
## the body stands confirmed there (riding_here(), ActionFacts.take_riding()).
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
	# Under a roof: no Ride is offered there (the user's inn, 2026-10-02), and the rules' indoor rows hold.
	if room_indoors():
		extra["place"] = {"flags": ["indoors"]}
	actions.update(ActionFacts.gather(vitals, char_modes, room_chars, group,
		char_sheet.affects, extra))

## The explorer's DoorState, once it has joined; its changes are facts.
func door_state() -> DoorStateScript:
	if _door_state == null:
		for feature: Node in ports.ui.features:
			if feature is DoorStateScript:
				_door_state = feature
				_door_state.changed.connect(queue_facts)
				_door_state.far_side.connect(on_far_side)
	return _door_state

## A follower that did not follow (G.11): said under the room panel's exits with the room it was left in, which the
## transcript's "ACK! ... didn't follow you" does not name.
func on_left_behind(name: String) -> void:
	var place: String = ""
	if ports.map.catalogue() != null and ports.map.catalogue().rooms.has(_room_before):
		place = str(ports.map.catalogue().rooms[_room_before].get("name", ""))
	var who: String = name.left(1).to_upper() + name.substr(1)
	ports.ui.flash("%s was left behind%s." % [who, (" in " + place) if not place.is_empty() else ""])

## A door of the body's room moved from beyond it (G.3): the door row's door pill flashes, and the room panel says it
## for a moment, so that it is not lost in a fight's text.
func on_far_side(direction: String, name: String, state: String) -> void:
	var what: String = name if not name.is_empty() else "door"
	var done: String = {"open": "opened", "closed": "closed", "locked": "locked"}.get(state, state)
	ports.ui.flash("The %s %s was %s from the other side." % [what, direction, done])
	if hud != null and hud.doors != null and hud.doors.visible:
		ActionNotice.flash(hud.doors.which)

## The explorer's CharItems, once it has joined; what is carried is a fact.
func char_items() -> CharItemsScript:
	if _char_items == null:
		_char_items = readers.char_items
		_char_items.inventory_changed.connect(func(_items: Array) -> void: queue_facts())
		_char_items.equipment_changed.connect(func(_items: Array) -> void: queue_facts())
		_char_items.container_changed.connect(func(_key: String, _listing: Dictionary) -> void: queue_facts())
	return _char_items

## The names the body's room goes by in the place actions' data: "mume:<server id>", and the map's own id.
## Whether the body's room is indoors, as the map and the overlay say (MapPresentation.is_indoor()); false while
## the room is not known.
## What the loaded map says of riding in the body's room and in the one room behind each exit the character knows:
## {"here": its `ridable` word, "ways": direction -> the word of the room that way}; {} while there is no map room.
## Indemma's own map, not MMapper's (ADR 0169): an exit into several rooms or none says nothing.
func riding_here() -> Dictionary:
	var here: String = ports.body_view.body_room
	var map: MapCatalogue = ports.map.catalogue()
	if map == null or ports.map.loading() or not map.rooms.has(here):
		return {}
	var ways: Dictionary = {}
	for direction: Variant in map.exits_of(here):
		var into: Array[String] = map.known_targets(here, str(direction))
		ways[str(direction)] = map.field(into[0], "ridable", "") if into.size() == 1 and map.rooms.has(into[0]) else ""
	return {"here": map.field(here, "ridable", ""), "ways": ways}

func room_indoors() -> bool:
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().rooms.has(here):
		return false
	return MapPresentation.is_indoor(ports.map.catalogue(), ports.map.overlay(), here)

func room_keys() -> PackedStringArray:
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().rooms.has(here):
		return PackedStringArray()
	var server: String = str(ports.map.catalogue().rooms[here].get("server_id", ""))
	return PackedStringArray([RoomKey.server(server), here]) if not server.is_empty() else PackedStringArray([here])

## The doors of the body's room the client may name, for the door row and the place actions (ActionFacts.doors):
## the map's doors as the Discovery setting offers them (MapDoorWord: secret doors included with Discovery off, a found
## one with "found"), each with its word, and any way the player named a door on this session or MUME printed one
## for (DoorState). Each with MUME's word on its state.
func room_doors() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().rooms.has(here):
		return found
	var exits: Dictionary = ports.map.catalogue().exits_of(here)
	for direction: String in MapDoorWord.offered_ways(ports.map.catalogue(), here, door_names()):
		var flags: PackedStringArray = []
		for flag: Variant in TypedRead.arr(TypedRead.dict_of(exits[direction]), "door_flags"):
			if DOOR_FLAGS.has(str(flag)):
				flags.append(DOOR_FLAGS[str(flag)])
		var word: String = MapDoorWord.word(ports.map.catalogue(), here, direction, door_names())
		found.append({"dir": direction, "name": "" if word == MapDoorWord.ANY_DOOR else word, "flags": flags})
	# MUME's own word on each, and the names learnt this session, only while it speaks of this room.
	var doors: DoorStateScript = door_state()
	return doors.doors_for(found, str(ports.map.catalogue().rooms[here].get("server_id", ""))) if doors != null else found

## The Discovery setting's door names (DiscoveryOptions.DOOR_NAMES), "found" with no controller.
func door_names() -> String:
	return discovery.door_names() if discovery != null else DiscoveryOptions.DOOR_NAMES_FOUND

## The door's word for the body's room's way `direction` (FEAT.369: `$map.door.<dir>`): the name the
## player typed or MUME printed for it this session, else the map's by the Discovery setting (MapDoorWord), else
## `exit`. "" for no room known.
func door_word(direction: String) -> String:
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().rooms.has(here):
		return ""
	var doors: DoorStateScript = door_state()
	var server: String = str(ports.map.catalogue().rooms[here].get("server_id", ""))
	if doors != null and not doors.room.is_empty() and doors.room == server and not doors.name_of(direction).is_empty():
		return doors.name_of(direction)
	return MapDoorWord.word(ports.map.catalogue(), here, direction, door_names())

## Bare `$map.door` (FEAT.400; the user, 2026-11-28): the word alone of the body's room's first secret door the
## Discovery setting offers (MapDoorWord.first_secret_way()), with the name typed or printed this session first;
## else `exit`, also with no room known: a door line always goes to MUME.
func secret_door_word() -> String:
	var here: String = ports.body_view.body_room
	if ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().rooms.has(here):
		return MapDoorWord.ANY_DOOR
	var way: String = MapDoorWord.first_secret_way(ports.map.catalogue(), here, door_names())
	return door_word(way) if not way.is_empty() else MapDoorWord.ANY_DOOR

## MUME's text, a line at a time: the timed states' begin and end lines (bashed) only (ActionModel.heard()).
## Refusals arrive as MMapper.Char.Refused.
func hear_text(text: String) -> void:
	for line: String in AnsiText.strip(text).split("\n", false):
		if not line.strip_edges().is_empty():
			actions.heard(line)

## MUME's answer to an order that reached nobody: the orders are blocked in its words until a fact changes (a
## follower arrives) or the refusal grows old, whoever gave the order, a button or the command line.
func on_order_reply(answer: Dictionary) -> void:
	var line: String = ORDER_LINES.get(str(answer.get("result", "")), "")
	if not line.is_empty():
		actions.refused(&"order", line)

## One blow, as MUME's markup brackets it, with its participants in the element's children and
## the severity still in the prose. It is copied to the Combat tab, and that is all it does.
## Blows reach this client twice: here, and as MMapper.Combat.Event, which MMapper reads off the
## same lines and which also carries the body part, the severity and the effect. The swings,
## the reactions and the words over a figure are CombatDirector's, driven from that event; a
## second animation from here would play every blow twice. Whether the markup's participants
## could stand in for matching that event's names is still to be checked against a live session.
func on_combat_event(element: Dictionary) -> void:
	console.write_to("combat", XmlStream.text(element))

## Who is in the group changed, or which of the room's figures they are, or the follower orders go to (TODO 12.1):
## the room's crowd asks again who of it is the player's own (party_figures()), marks their figures, and where
## that changed lays the room out again -- the group's players to one side of the player, the followers beside
## them on the other (RoomOccupants.party_places()) --, those concerned walking.
func on_group_changed() -> void:
	RoomOccupantsParty.party_changed(occupants)

## What of a group member decides which figure they are, and whether they are in the room at all.
const MEMBER_FIGURE_FIELDS: PackedStringArray = ["mapid", "label", "name", "type"]

## What of a group member its mark on the minimap is made of.
const MEMBER_MAP_FIELDS: PackedStringArray = ["mapid", "label", "name", "type"]

## The group's members for the minimap (TODO 12.4), as plain data: who, in which colour, and MUME's id of the room
## each is in, which the minimap finds on the loaded map itself (Minimap.place_of()); with the player's own room,
## whose members get no mark. The minimap draws again only where this differs from what it had.
func feed_minimap() -> void:
	hud.minimap.show_group(group.map_marks(), group.following.own_room())

func on_member_updated(id: int, member: Dictionary, changed: PackedStringArray) -> void:
	# The group's word of a member's new room, where no line said which way they went (TODO 12.3).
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

## The way from the room the body stands in to the room MUME calls `server` (a group member's `mapid`), where the
## map has it one step away; "" for any other room, and without a map.
func way_to(server: int) -> String:
	var here: String = ports.body_view.body_room
	if server <= 0 or ports.map.catalogue() == null or ports.map.loading() or not ports.map.catalogue().rooms.has(here):
		return ""
	for direction: String in CommandRunner.STEPS:
		for target: String in ports.map.catalogue().known_targets(here, direction):
			if str(ports.map.catalogue().rooms[target].get("server_id", "")) == str(server):
				return direction
	return ""

## Who of the room's figures is the player's own, for RoomOccupants.party: the group's players and the followers
## as the group's frames match them to their figures (GroupFrames.party_figures(), from GroupState.figures(), the
## one matching), and the follower orders go to. Whether a hand placed the room's group spot is told with the spot
## itself (Navigator.place_people(), RoomOccupants.set_spots()).
## Unused, and kept as the named place for it. Someone or something MUME named outside a blow
## or a speech: an object lying in the room, or a character named on their own. What is lying
## in the room is already read -- GroundItems takes the objects out of these elements and out
## of the room's own markup itself -- and so are the names inside an arrival or a departure,
## which RoomOccupants reads for which way someone went. Nothing else is built on it yet.
func on_entity_seen(_element: Dictionary) -> void:
	pass

## Speech, with the speaker and the channel already separated from the text. Copied to the
## Comms tab. Stub otherwise: intended for bubbles over the right figure.
func on_speech_heard(element: Dictionary) -> void:
	# A tell the player receives also floats on the left for a while (FloatingMessages, TODO 11.7).
	hud.messages.speech(element)
	console.write_to("comms", XmlStream.text(element))
	# A tell received makes its teller $tell, whom `te` and Alt+R answer (FEAT.41, LastTeller).
	remember_teller(LastTeller.from_speech(element))
	# A call of the group's leader, or of a member, is shown where it is noticed (GroupCalls.heard()); never acted on.
	hud.group_calls().speech(element)

## Stub. MUME's <magic> markup, around what a spell does. Nothing reads it yet, and it is
## counted with the rest in XmlStream.seen. Intended for showing a spell land on the figure it
## names, once how MUME nests the tag has been seen in a live session. Which spells the character
## is under is not for this client to work out from the markup: that is MMapper's to track from
## each spell's messages, as it reads the fight's.
func on_magic_seen(_element: Dictionary) -> void:
	pass

## Speech as MUME's GMCP Comm.Channel.Text gives it: the channel, who spoke and what was
## said. Not copied to the Comms tab: MUME marks the same speech up in its XML as well, and
## on_speech_heard already copies that, so a second copy would put every line there twice.
## Counted by channel in `relayed_unread` instead, so that what MUME sends -- and whether any
## channel comes this way alone -- can be seen before anything is built on it. Intended for the
## bubbles over the speaker, whom this names outright. The group's calls read it too (TODO 12.3): whether a
## group tell is in the markup at all has not been seen, and one heard both ways is shown once.
func on_channel_text(payload: Dictionary) -> void:
	note_unread(Protocol.COMM_CHANNEL_TEXT + " " + str(payload.get("channel", "?")))
	remember_teller(LastTeller.from_channel(payload))
	hud.group_calls().channel_text(payload)

func on_group_tell(_package: String, payload: Variant) -> void:
	var speaker: String = TypedRead.text(TypedRead.dict_of(payload), "speaker")
	if not CombatFeed.is_you(speaker) and ports.ui.sound != null and ports.ui.sound.notes != null:
		ports.ui.sound.notes.group_tell()

func remember_teller(named: String) -> void:
	if not named.is_empty():
		commands.engine.set_var(LastTeller.VAR_NAME, named)
		commands.told_by(named)
		if ports.ui.sound != null and ports.ui.sound.notes != null:
			ports.ui.sound.notes.tell()

## Stub. The rooms this character has seen for themselves, from Room.Known.List, .Add and
## .Updated. Counted by package in `relayed_unread`, and read no further. Discovery mode does not
## take them on purpose: MUME's list holds rooms only seen, and only rooms entered are discovered.
func on_rooms_known(package: String, _payload: Variant) -> void:
	note_unread(package)

func note_unread(what: String) -> void:
	relayed_unread[what] = TypedRead.int_of(relayed_unread, what) + 1

func open_link() -> void:
	var link: MumeLink = ports.session.link_now()
	link.url = ports.session.mmapper_url()
	console.write_notice("Connecting to " + link.target() + "…")
	link.open(link.url)

func toggle_link() -> void:
	if ports.session.link_now().state == "disconnected":
		open_link()
	else:
		ports.session.link_now().close()

## Says in the transcript what the collector's mode means, since it speaks to MUME on the player's behalf.
func collecting_changed(mode: String) -> void:
	match mode:
		Collector.DEVELOPER:
			console.write_notice("Collecting (Developer): exits, doors, objects, carried items and creatures with no "
				+ "description yet will be looked at, one at a time, whenever this client drives the session and nobody is "
				+ "fighting. A click on its mark at the top or `#collect off` stops it.")
		Collector.CAREFUL:
			console.write_notice("Collecting (Careful): as Developer, but it stops at the first sign of a fight and waits "
				+ "%d s after the last before it looks again. A click on its mark at the top or `#collect off` stops it."
				% Collector.SHUN_SECONDS)
		_:
			console.write_notice("Collecting stopped: %d looks sent." % collector.sent)

## A line typed on the command line and sent with Enter. While MUME has echo off it is a pass phrase: it goes
## to MUME and nowhere else (CommandSink.send_login()). No command of the explorer's own is looked for in it -- one that
## read `undo` or `#collect on` would be echoed and run here, and never reach MUME -- and it is not held, warned
## of or learnt a door from. A button that runs a command goes through run_line().
func submit_typed(text: String) -> void:
	if not ports.session.remote_echo():
		sink.send_login(text, true)
		return
	# Client commands (#alias, #var ...), Aliases and `;` (TODO 9.7): each resulting line comes back to run_line().
	commands.run_typed(text)

## Runs a line from the command line. With no session attached a direction (n, north, u, ...) is the explorer's own
## step, and a door command the offline door's (the only bare client words, FEAT.364); everything else goes to MUME.
## `echo` false for a line echoed already.
func run_line(text: String, echo: bool = true) -> void:
	# The client's own bare words (setup_verbs()): echoed before they run, so that what they say follows the line that
	# said it, and never sent to MUME. `#` lines are Client commands, taken in before this by the `#` dispatcher of 9.7
	# (CommandRunner: `#goto`, `#createticket`, `#socials`, `#gag` ...).
	var verb: ClientVerbs.Verb = verbs.find(text)
	if verb != null:
		if echo and verb.echo:
			console.echo("> " + text)
		verb.run.call(text)
		return
	# His own typed attack by a keyword that a friend answers to first: warned of, and sent.
	var word: String = text.strip_edges().to_lower()
	warn_typed(text)
	# A step typed ahead that leads nowhere on the map is warned of, and sent (G.6).
	if STEP_WORDS.has(word) and ports.session.game_away().is_empty():
		step_cautions.warn(str(STEP_WORDS[word]), vitals, world_clock)
	# A door he names himself (`open stonedoor d`) is the door row's to name from then on, this session.
	if door_state() != null:
		door_state().note_typed(text)
	# His own `exa <someone here>`: its reply brings up the examine card (FEAT.33).
	var examined: int = examine_popup.typed_figure(text) if examine_popup != null else -1
	if examined >= 0:
		examine_popup.send_examine(text, examined, func(line: String) -> bool: return sink.send(line, echo))
		return
	sink.send(text, echo)

## Runs `#scouting ARGS`. A start switches the collector off, since it sends looks on its own.
func scouting(args: String) -> void:
	var was_active: bool = scout.active()
	var said: String = scout.command("scouting " + args)
	if not said.is_empty():
		console.write_notice(said, "#7f956a")
	if scout.active() and not was_active and collector.active():
		collector.set_mode(Collector.DISABLED)
		console.write_notice("The collector is off while scouting: it looks by itself, and MUME's rules forbid scripts that act on what they perceive. `#collect on` turns it on again.", "#c4a000")

## The directions the command line takes as a step with no session attached, as MUME has them: the
## word or its first letter.
const STEP_WORDS: Dictionary = {"n": "north", "north": "north", "e": "east", "east": "east", "s": "south",
	"south": "south", "w": "west", "west": "west", "u": "up", "up": "up", "d": "down", "down": "down"}

## MMapper.Session.State's `login` (docs/current/hud-and-input.md, "Start screen, login and characters"), ahead of the character select's reading of the same
## state: the login window shows what MUME asks for, or goes. No login while a character plays or MUME is gone,
## whatever the state still carries. When a login that was shown is over, the character select waits for MUME's
## account menu before it asks for its list (on_game_package()).
func on_login_state(payload: Dictionary) -> void:
	var login: Dictionary = payload.get("login", {}) if payload.get("login") is Dictionary else {}
	var state: SessionState = SessionState.of(payload)
	var away: bool = state.gone() or state.in_game
	var was: bool = ports.ui.login_dialog().active()
	ports.ui.login_dialog().note_remember(payload)
	ports.ui.login_dialog().show_prompt({} if away else login, TypedRead.flag(payload, "echo", true))
	if away or ports.ui.login_dialog().active():
		_login_ended = false
	elif was:
		_login_ended = true
	update_account_hold()

## Whether the character select must keep quiet: MUME is at its login, or between it and its account menu.
func account_gated() -> bool:
	return ports.ui.login_dialog().active() or _login_ended

## Which of the windows that stand in the middle of the screen waits behind which: the character select behind
## the profile screen and behind the login, the login behind the profile screen.
func update_account_hold() -> void:
	var profile: bool = profiles_controller.profile_open()
	if ports.ui.login_dialog() != null:
		ports.ui.login_dialog().set_held(profile)
	if ports.ui.account_screen() != null:
		ports.ui.account_screen().set_held(profile or (ports.ui.login_dialog() != null and ports.ui.login_dialog().active()))

## The client's own bare words, in the order run_line() asks them (ClientVerbs): only the offline door and step
## (ClientVerbs.ALLOWED; the rest are `#` commands, CommandRunner). Each `run` is what the verb does with a line it took.
func setup_verbs() -> void:
	verbs = ClientVerbs.new()
	offline_doors = OfflineDoors.install(verbs, ports, door_state, func(text: String) -> void: console.write(text + "\n"), takes_offline_step)
	verbs.add("offline-step", takes_offline_step, run_offline_step, "n")

## `#socials on|quiet|off`: how socials show (quiet: not in a fight). Kept with the settings. A bare `socials` is
## MUME's list and goes to MUME.
func run_socials(args: String) -> void:
	console.write_notice(socials.command("socials " + args))
	ports.ui.remember_settings()

## `#collect [on|off|status]` is the collector's.
func run_collect(args: String) -> void:
	console.write_notice(collector.command("collect " + args))

## `#createticket TEXT` (was mrequest, FEAT.364): a bug or a request for the room viewed, else the body's room, captured
## and queued for the project's Worker (MapeditRequest; FindsShare's outbox). Writes nothing to the overlay.
func create_ticket(description: String) -> void:
	var ed: Contexts.EditorContext = ports.editor
	if ed.catalogue() == null or ed.loading():
		console.write_notice("#createticket: no map is loaded yet.", "#c4a000")
		return
	var chosen := GeometryOps.Selection.new()
	chosen.looked_at = ed.current()
	chosen.body = ed.body_room()
	var answer: Dictionary = mapedit_requests.submit(description.strip_edges(), ed.catalogue(), chosen, str(ed.overlay_path()))
	console.write_notice("#createticket: " + str(answer["message"]), "" if TypedRead.flag_of(answer["ok"]) else "#c4a000")

## With no session attached a direction typed on the command line is a step, as its key is, so the line can stay open
## while the explorer walks: "This helps a lot to NOT switch to and from text input." So too in free travel with MUME
## not there to hear it (FIX.34); at MUME's account menu a typed line is the menu's (a new character's questions are
## answered there), and goes to MUME.
func takes_offline_step(text: String) -> bool:
	return STEP_WORDS.has(text.strip_edges().to_lower()) and navigator.free_travel() \
		and not ports.session.game_away() in ["rented", "quit", "menu"]

func run_offline_step(text: String) -> void:
	navigator.move_key(str(STEP_WORDS[text.strip_edges().to_lower()]), false)

## The sink's hooks, read only when a line is sent (the link, the collector and the navigator may not exist yet).
func install_sink() -> void:
	# The lambdas capture locals, not self: the sink is a RefCounted held by this one, and a lambda that captured self
	# would be a cycle nothing frees.
	var model: ActionModel = actions
	var session: Contexts.SessionContext = ports.session
	var screen: ConsolePanel = console
	var capture: Collector = collector
	var walking: Navigator = navigator
	var ui: Contexts.UiContext = ports.ui
	sink.link_source = session.link_now
	sink.echo = func(text: String) -> void: screen.echo(text)
	sink.notice = func(text: String, color: String) -> void: screen.write_notice(text, color)
	sink.remote_echo = session.remote_echo
	sink.taps = [
		func(text: String) -> void: capture.capture.command_sent(text),
		func(text: String) -> void: model.line_sent(text),
		func(text: String) -> void: walking.move_sent(text),
		func(text: String) -> void:
			if ui.hud != null:
				ui.hud.line_sent(text)]
	sink.on_unechoed = func(said: String) -> void: capture.capture.login_noted.emit(said)

## A ranked line MMapper routes to the screen as well (the spec's 37.2, route `screen`: group tells, "That really
## HURT!", the troll's sunrise): it floats over the world with the important messages, in its terminal colours. A tell
## is left out: the tells the player receives float already (FloatingMessages.speech()).
func on_log_line(entry: Dictionary) -> void:
	if str(entry.get("route", "log")) != "screen":
		return
	var tags: Variant = entry.get("tags", [])
	var tag_list: Array = TypedRead.arr_of(tags)
	if tags is Array and "comm.tell" in tag_list:
		return
	var text: String = str(entry.get("text", entry.get("plain", "")))
	if text.strip_edges().is_empty():
		return
	hud.messages.add_marked(AnsiText.coloured(AnsiText.trim(text.replace("\r", ""))))

func on_link_state(state: String) -> void:
	console.set_link_state(state if ports.session.link_now().last_error.is_empty() else "%s · %s" % [state, ports.session.link_now().last_error])
	# The compact line in the upper right corner (LinkStatus, HUD v1 round 3): MUME's state and the role come with
	# MMapper.Session.State, so until then only the link is known.
	hud.link.use(ports.session.link_now().current_transport())
	hud.link.show_state(state, "", "", "", ports.session.link_now().last_error)
	if state == "connected":
		_minimum_said = false
		console.write_notice("Connected to " + ports.session.link_now().target() + ".")
		# Attached, but until MMapper says where the player is, the body is only a guess.
		ports.body_view.confirm_body(false)
		update_body_look()
	elif state == "disconnected":
		console.write_notice(ports.session.link_now().last_error if not ports.session.link_now().last_error.is_empty() else "Disconnected.", "#ef2929")
		set_remote_echo(true)
		# No login to answer any more: the window goes, with what was typed into it.
		ports.ui.login_dialog().end()
		_login_ended = false
		update_account_hold()
		console.set_read_only(true, "Not connected to MMapper")
		# Every key held ends, cut off (FEAT.478): a held Space flees nobody on a dead link.
		if commands != null and commands.input_controller != null:
			commands.input_controller.cancel_holds()
		navigator.end_peek()
		ports.body_view.confirm_body(false)
		update_body_look()
		lifecycle.forget(SessionReaders.LINK_DOWN)
		# The explorer walks on its own now, and its body is drawn again, solid, as offline.
		_session_upstream = ""
		if not ports.session.game_away().is_empty():
			ports.session.set_game_away("")
			show_body()

## Nothing is observed any more (SessionLifecycle.forget(reason) asks the readers first). Leaving the last known crowd, pile or
## pools standing there would claim knowledge this client no longer has. The features (HUD and world layers) forget what they
## observed, too, as the readers have been asked.
func forget_features() -> void:
	hud.group_calls().forget()
	avatar_state.forget()
	ground_cover.forget()
	for feature: Node in ports.ui.features:
		if feature.has_method("forget") and not readers.owns(feature):
			feature.call("forget")

func on_session_state(payload: Dictionary) -> void:
	var role: String = str(payload.get("role", "observing"))
	var state: SessionState = SessionState.of(payload)
	var upstream: String = state.upstream if state.has_upstream else "unknown"
	# `game` (FIX.4): whether a character is in the game; MMapper before it sent none.
	var game: String = state.game
	var pill: String = AwayWords.pill(game) if upstream == "connected" else ""
	console.set_link_state("%s · MUME %s%s · %s" % [ports.session.link_now().state, upstream, "" if pill.is_empty() else " · " + pill, role])
	hud.link.show_state(ports.session.link_now().state, upstream, role, pill, ports.session.link_now().last_error)
	console.set_read_only(role != "driving")
	set_remote_echo(TypedRead.flag(payload, "echo", true))
	# The minimum MMapper (SessionState.MINIMUM): said once a connection, never repeated by the state that follows.
	var short: PackedStringArray = state.missing()
	if not short.is_empty() and not _minimum_said:
		_minimum_said = true
		console.write_notice("This MMapper is older than this client needs (%s): update it, or some features will not work." % ", ".join(short), "#c4a000")
	var was: String = _session_upstream
	_session_upstream = upstream
	if upstream == "disconnected":
		# MUME went away under MMapper: the character is gone with it. MMapper never having been
		# attached to MUME is not a departure, and changes nothing.
		if was == "connected":
			leave_game("gone")
	elif game in ["rented", "quit", "menu", "void"]:
		leave_game(game)
	elif game == "playing" or (upstream == "connected" and ports.session.game_away() == "gone"):
		return_to_game()

## The character has left the game (`why`, a key of AWAY_WORDS) with the session up, or MUME has
## gone: the figure, the people round it, what lay on the floor and the vitals go, and the room panel
## and the status line say why instead. MUME's next Room.Info, or `game` "playing", brings it back.
func leave_game(why: String) -> void:
	if ports.session.game_away() == why:
		return
	var was: String = ports.session.game_away()
	ports.session.set_game_away(why)
	if was.is_empty():
		navigator.end_peek()
		ports.body_view.confirm_body(false)
		update_body_look()
	if why == "void": # still in the game (FEAT.195): only the room's people, things and the pick go; vitals and tells stay
		readers.forget(SessionReaders.IN_VOID)
		combat.targets.select(-1, false)
	elif was in ["", "void"]:
		lifecycle.forget(SessionReaders.LEFT_GAME)
		discovery.forget_room_info()
	if why != "void":
		hud.messages.clear() # stale out of the game; they stay in the Log
	ports.ui.show_away()
	var words: Array = AwayWords.of(why)
	console.write_notice("%s. %s" % [words[0], words[1]], "#888a85")
	ports.ui.tell(str(words[0]) + ".")
	ports.ui.update_status()

## A character is in the game again: the figure comes back, a spirit until MMapper says where it
## stands, and the room panel shows the room again.
func return_to_game() -> void:
	if ports.session.game_away().is_empty():
		return
	var from_void: bool = ports.session.game_away() == "void"
	ports.session.set_game_away("")
	show_body()
	if from_void and not ports.session.last_position().is_empty() and ports.map.catalogue() != null and not ports.map.loading():
		apply_remote_position() # where MMapper last put the body, until a Room.Info says otherwise (no look is sent)
	if not from_void: ports.ui.tell("In the game.")
	ports.ui.update_room_details()
	ports.ui.update_status()

## The figure, and the people and things round it, drawn again where the body stands, if it stands
## anywhere yet.
func show_body() -> void:
	actor.visible = not ports.body_view.body_room.is_empty()
	navigator.show_observed() # the people and things only where MMapper confirms the body (FIX.464)

## MUME's own word that a character is in the game, whatever MMapper.Session.State says or whether it
## says anything: Char.Name is sent on login and Room.Info only in the game. A Room.Info naming the
## room MMapper last put the body in puts it there again, since MMapper has no reason to repeat it.
func on_game_package(package: String, payload: Variant) -> void:
	# A refusal MMapper reports (MMapper.Char.Refused {action, reason, text, target, dir}): learnt by its action and
	# its reason, whoever sent the command.
	var frame: Dictionary = payload if payload is Dictionary else {}
	if package == Protocol.MMAPPER_CHAR_REFUSED and payload is Dictionary:
		actions.refused_event(frame)
		group.following.refused(frame)
	# A move MUME refused answers the oldest step typed ahead (G.6).
	if package == Protocol.MMAPPER_COMBAT_EVENT and payload is Dictionary and str(frame.get("kind", "")) == "refused" \
			and str(frame.get("detail", "")) in STEP_REFUSALS:
		step_cautions.answered()
	# MUME's account menu after a login the login window saw: now the character select may ask for its list.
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
	# The room is MUME's serverId, resolved in the loaded map (MapMatch.resolve_room()); this client never infers
	# position from text or from what the player typed.
	if _session_upstream == "disconnected":
		# MUME is not connected: MMapper replays the room it last knew, which may be hours old and far away. Building
		# it cost the second live run of 2026-10-03 two minutes at the start (FIX.42); the character's first room
		# comes with the next position once MUME is there.
		return
	# MMapper says each position twice: only a new room answers a step typed ahead (G.6), and the room the body stood
	# in before it is where a follower that did not follow was left (G.11).
	if MumeLink.room_token(payload) != MumeLink.room_token(ports.session.last_position()):
		step_cautions.answered()
		if not ports.body_view.body_room.is_empty() and ports.body_view.body_confirmed:
			_room_before = ports.body_view.body_room
	ports.session.set_last_position(payload)
	if ports.session.game_away() in ["rented", "quit", "menu", "void"]:
		# MMapper still has the room the character left from, and replays it to a frontend that
		# subscribes while MUME waits at its menu: no body stands there now (FIX.4).
		return
	if ports.session.game_away() == "gone":
		return_to_game()
	if ports.map.catalogue() == null or ports.map.loading():
		return  # Applied by finish_load once the map is ready.
	apply_remote_position()
	say_corpse()

## The player died (G.14): the room the body stood in is where the corpse lies, until the body stands there again.
func on_you_died() -> void:
	if ports.body_view.body_confirmed and not ports.body_view.body_room.is_empty():
		_corpse_room = ports.body_view.body_room

## After each position while a corpse is left behind, the room panel says where it lies and the way back over the
## rooms the character knows (CorpseRoute): "Your corpse: Fornost Square, 12 steps: 3e n 2w ...". Standing in the
## room, "Your corpse is here." once, and the corpse is forgotten.
func say_corpse() -> void:
	if _corpse_room.is_empty() or ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(_corpse_room):
		return
	var at: String = ports.body_view.body_room if ports.body_view.body_confirmed else ""
	if at.is_empty():
		return
	if at == _corpse_room:
		ports.ui.flash("Your corpse is here.")
		_corpse_room = ""
		return
	var place: String = str(ports.map.catalogue().rooms[_corpse_room].get("name", "the room you died in"))
	var steps: PackedStringArray = CorpseRoute.way(ports.map.catalogue(), at, _corpse_room)
	if steps.is_empty():
		ports.ui.flash("Your corpse: %s (no known way from here)." % place)
	else:
		ports.ui.flash("Your corpse: %s, %d step%s: %s" % [place, steps.size(), "" if steps.size() == 1 else "s",
			CorpseRoute.short(steps)])
func apply_remote_position() -> bool:
	# MUME's id decides; without one the built-in core's position sync (ADR 0176, MapMatch.place()): a tracked room
	# places the body solid, a guess places it as a spirit (the user, 2026-11-29: jump to the best guess), searching
	# leaves it where it stood, no longer sure. Only a room MUME named makes lasting records (BodyView.body_how).
	var placed: Dictionary = map_match.place(ports.map.catalogue(), ports.session.last_position())
	var how: String = str(placed["how"])
	var id: String = str(placed["room"])
	if how == MapMatch.SEARCHING:
		ports.body_view.place_synced(MapMatch.SEARCHING)
		update_body_look()
		ports.ui.tell("Position unknown: MMapper is searching (%s)." % ("%d rooms fit" % TypedRead.int_of(placed, "count") if TypedRead.int_of(placed, "count") > 0 else "no room fits"))
		return false
	if id.is_empty():
		var described: String = str(ports.session.last_position().get("name", "an unknown room"))
		console.write_notice(("MUME gave no room id for \"%s\": the body is not placed." if MumeLink.server_id(ports.session.last_position()) < 0
			else "MUME's room \"%s\" is not in the loaded map.") % described, "#c4a000")
		ports.body_view.confirm_body(false)
		update_body_look()
		return false
	var was: String = ports.body_view.body_how
	ports.body_view.place_synced(how)
	update_body_look()
	var stood: bool = id == ports.body_view.body_room
	if navigator.confirm_room(id):
		if how == MapMatch.GUESS:
			ports.ui.tell("Position guessed: %d rooms fit; the likeliest is shown." % TypedRead.int_of(placed, "count"))
		elif how == MapMatch.TRACKED:
			if was != how:
				ports.ui.tell("Position tracked by MMapper (no room id).")
		else:
			ports.ui.tell("Live position from MMapper.")
		ports.ui.update_status()
	# Confirmed in the room the body already stood in, which is no step, but may still make that room
	# a live visit (the profile's map progress; see note_visit()).
	if stood and how == MapMatch.CONFIRMED:
		discovery.note_visit(id, id)
	return true

## The body is solid where MMapper says the player stands, and with no session attached, where the
## explorer walks offline as the character it shows. With a session attached it is a spirit wherever it
## is only the explorer's own guess, so that a walk nobody in the game took never looks like one.
func update_body_look() -> void:
	actor.marks.set_spirit(ports.session.link_now().is_open() and not ports.body_view.body_placed())
	navigator.show_observed()

func save_mobs() -> void:
	if mob_db.save_file() == OK:
		ports.ui.flash("Mob database saved to " + mob_db.path)
	else:
		ports.ui.flash(mob_db.error)
