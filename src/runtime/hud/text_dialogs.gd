class_name TextDialogs
extends Node

const DIALOGS: StringName = &"one_dialog"
const TELL_PROMPT: String = "#prompt -pick=tellers -value=%s tell: tell $0"
const WHOIS_COMMAND: String = "whois $0"
const WHOIS_PROMPT: String = "#prompt -pick=tellers whois: " + WHOIS_COMMAND
const WEATHER: String = "weather"
const TOOLBOX_PATH: String = "HUD/Toolbox"
const ASKS: Array[Array] = [["who", "who"], ["where", "where"], ["quests", "quests"], ["achievements", "achievements"], ["track", "track"]]
const INTEL_GROUPS: Array[Array] = [
	["People", &"toolbox.people", 0, "who", "who"],
	["Journal", &"toolbox.journal", 1, "quests", "quests"],
	["Field", &"toolbox.field", 2, "track", "track"],
]
const WAITS: PackedStringArray = ["who", "where", "whois", "quests", "achievements", "weather"]
const PEOPLE_SECONDS: float = 30.0
const PEOPLE_BEAT_SECONDS: float = 1.0
const WAIT_SECONDS: float = DialogQueries.DEFAULT_TIMEOUT_S
const WIN_INTEL: String = "skill_intel"
const WIN_GLOBAL: String = "global_reader"
const WIN_ROOM: String = "room_reader"

var ctx: Contexts = null
var global_reader: GlobalReaderWindow = null
var room_reader: RoomReaderWindow = null
var comms_drawer: CommsDrawer = null
var skill_intel: SkillIntelWindow = null
var track_pill := TrackPill.new()
var unread_banner := UnreadBanner.new()
var question_card := QuestionCard.new()
var _hunting_active: bool = false
var _hunting_info: Dictionary = {}
var _pending_unread_sync: String = ""
var _fallback_queries: DialogQueries = null
var inputs := HudInputs.new(&"hud.text_dialogs")

func _init() -> void:
	HeldNodes.own(self)
	name = "TextDialogs"

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _queries() -> DialogQueries:
	if ctx != null and ctx.session.readers != null and ctx.session.readers.dialog_queries != null:
		return ctx.session.readers.dialog_queries
	if _fallback_queries == null:
		_fallback_queries = DialogQueries.new()
		if ctx != null:
			_fallback_queries.gate = ctx.session.gate
			_fallback_queries.terminal_dispatcher = func(query: DialogQuery) -> bool:
				return ctx.commands.send_dialog_query(query, query.echo_line)
	return _fallback_queries

func _waiting_is_weather() -> bool:
	var queued: DialogQuery = _queries().queued_for_window(WIN_GLOBAL)
	return queued != null and queued.command.get_slice(" ", 0) == WEATHER

func _wait_step(delta: float) -> bool:
	var queries: DialogQueries = _queries()
	queries.tick(delta)
	_show_queued()
	return queries.has_pending()

func _weather_wait_step(_delta: float) -> bool:
	if global_reader == null or not global_reader.visible or global_reader.active_section not in ["weather", "viewed"]:
		return false
	if global_reader.pane.doc_title.text != PeoplePage.ASKING or _waiting_is_weather():
		return false
	var reader: TextReaderState = ctx.session.readers.text_reader
	if reader == null or not reader.awaiting_reply():
		_clear_asking_viewed()
		return false
	return true

func _clear_asking_viewed() -> void:
	if global_reader != null and global_reader.pane.doc_title.text == PeoplePage.ASKING and not _waiting_is_weather():
		var sec: String = global_reader.active_section if global_reader.active_section in ["weather", "maps", "war", "viewed"] else "viewed"
		global_reader.select_section(sec, {}, false)

func _forget_waiting(window_id: String = "") -> void:
	var queries: DialogQueries = _queries()
	var was_weather: bool = _waiting_is_weather()
	if window_id.is_empty():
		queries.cancel_deferred_window(WIN_INTEL)
		queries.cancel_deferred_window(WIN_GLOBAL)
		queries.cancel_deferred_window(WIN_ROOM)
	else:
		queries.cancel_deferred_window(window_id)
	_show_queued()
	if was_weather and not _waiting_is_weather() and is_news_open() and global_reader.active_section in ["weather", "viewed"] \
			and global_reader.pane.doc_title.text == PeoplePage.ASKING:
		global_reader.select_section(global_reader.active_section, {}, false)

func _queue_unread_sync(section: String) -> void:
	if section.is_empty() or not section in TextReaderState.GLOBAL_BOARDS:
		return
	_pending_unread_sync = section
	inputs.animate(_unread_sync_step)

func _unread_sync_step(_delta: float) -> bool:
	if _pending_unread_sync.is_empty() or ctx == null or not ctx.session.gate.playing():
		_pending_unread_sync = ""
		return false
	var text_reader: TextReaderState = ctx.session.readers.text_reader if ctx.session.readers != null else null
	if text_reader == null:
		_pending_unread_sync = ""
		return false
	if not ctx.session.gate.auto_wait().is_empty() or _reply_awaited(_pending_unread_sync) or text_reader.pager_active:
		return true
	var section: String = _pending_unread_sync
	_pending_unread_sync = ""
	var query: DialogQuery = _queries().build_query("global_board", section, {
		"context": section,
		"origin": DialogQuery.Origin.DIALOG_MAINTENANCE,
		"priority": DialogQuery.Priority.SPECULATIVE,
		"reader": "text_reader",
		"scope": TextReaderState.SCOPE_GLOBAL,
		"window_id": "unread_sync",
		"page_id": section,
		"echo_line": false,
		"manual": true,
	})
	text_reader.silent_sync = true
	if not ctx.commands.send_dialog_query(query, false):
		text_reader.silent_sync = false
	return false

func refresh_people() -> void:
	var queries: DialogQueries = _queries()
	if skill_intel == null or not skill_intel.is_visible_in_tree() or queries.has_pending():
		return
	var tab: String = skill_intel.active_tab
	var intel: SkillIntelState = ctx.session.readers.skill_intel
	if tab not in [PlayerList.WHO, PlayerList.WHERE] or intel.since_asked(tab) < PEOPLE_SECONDS or _reply_awaited(tab):
		return
	var reader: TextReaderState = ctx.session.readers.text_reader
	if not ctx.session.gate.playing() or not ctx.session.gate.auto_wait().is_empty() or (reader != null and reader.pager_active):
		return
	var query: DialogQuery = queries.build_query(tab, tab, {
		"origin": DialogQuery.Origin.DIALOG_AUTO,
		"reader": "skill_intel",
		"window_id": WIN_INTEL,
		"page_id": tab,
		"echo_line": false,
		"manual": true,
		"source": AutoCommands.SOURCE_PEOPLE,
	})
	queries.request(query)
	inputs.animate(_wait_step)

func _show_queued() -> void:
	if ctx != null and ctx.session.readers != null and ctx.session.readers.skill_intel != null:
		ctx.session.readers.skill_intel.queued_tab = _queries().queued_tab_for(WIN_INTEL)

func _ready() -> void:
	if ctx == null:
		return
	add_child(inputs, false, Node.INTERNAL_MODE_FRONT)
	var beat := Timer.new()
	beat.wait_time = PEOPLE_BEAT_SECONDS
	beat.autostart = true
	beat.timeout.connect(refresh_people)
	add_child(beat)
	var readers: SessionReaders = ctx.session.readers
	var text_reader: TextReaderState = readers.text_reader
	var comms_feed: CommsFeed = readers.comms_feed
	var intel_state: SkillIntelState = readers.skill_intel
	var track_state: TrackState = readers.track

	track_pill.pursue_requested.connect(func() -> void: _send_player_action("pursue"))
	track_pill.tracks_requested.connect(func() -> void: open_intel("track"))
	track_pill.dismissed.connect(func() -> void:
		if track_state != null and track_state.tracking:
			if _send("track") and intel_state != null:
				intel_state.stop_hunting()
		else:
			if track_state != null:
				track_state.dismiss_notice()
			if intel_state != null:
				intel_state.stop_hunting())

	var hud: Hud = ctx.ui.hud
	if hud == null:
		return

	hud.track_pill = track_pill
	hud.comms_pin_changed.connect(_on_comms_pin_changed)
	hud.gate.in_game_changed.connect(_stand_pinned_comms.unbind(1))
	hud.unread_banner = unread_banner
	hud.mount(track_pill, Hud.Mount.OVERLAY)
	hud.mount(unread_banner, Hud.Mount.OVERLAY, unread_banner.dismiss)
	_stand_question_card(hud)

	for overlay: Control in [track_pill, unread_banner]:
		overlay.visibility_changed.connect(hud.queue_layout)

	if text_reader != null:
		text_reader.login_unread_noticed.connect(func(summary: String, _counts: Dictionary, primary_board: String) -> void:
			var answer: Reactions.Answer = hud.reactions.answer(Reactions.UNREAD_BOARDS)
			hud.reactions.ring(answer)
			if answer.zone == Reactions.CARD:
				unread_banner.show_unread(summary, primary_board)
				hud.queue_layout()
			elif answer.zone != Reactions.NONE:
				hud.reaction_places.show(answer.zone, summary, answer.colour))
		text_reader.global_unread_changed.connect(func(_counts: Dictionary) -> void:
			hud.toolbox.set_badge("News", text_reader.total_global_unread())
			if text_reader.total_global_unread() == 0:
				unread_banner.dismiss())
		text_reader.document_opened.connect(func(scope: String, doc: Dictionary) -> void:
			if _read_by_the_sign(scope, doc):
				return
			if text_reader.dismissed or text_reader.silent_sync or not _can_auto_open(room_reader if scope == TextReaderState.SCOPE_ROOM else global_reader):
				return
			var sec: String = str(doc.get("section", "viewed"))
			var is_view: bool = str(doc.get("source", "")) == "view"
			if is_view or scope == TextReaderState.SCOPE_ROOM or sec in ["help", "war", "viewed"] or _boards_hidden_in_transcript():
				if scope == TextReaderState.SCOPE_ROOM:
					var created: bool = room_reader == null
					open_reader()
					if created:
						room_reader.show_document(doc)
				else:
					var created: bool = global_reader == null
					var cur_sec: String = global_reader.active_section if global_reader != null else ""
					var target_sec: String = GlobalReaderWindow.section_for_doc(doc, cur_sec)
					if target_sec == "war":
						if ensure_global_reader().war_page_left(doc):
							return
						global_reader.war_topic = str(doc.get("topic", global_reader.war_topic))
					open_news_section(target_sec)
					if created:
						global_reader.select_section(target_sec, doc))
		text_reader.board_list_updated.connect(func(scope: String, section: String, _posts: Array[Dictionary], _title: String) -> void:
			if text_reader.dismissed or text_reader.silent_sync or not _can_auto_open(room_reader if scope == TextReaderState.SCOPE_ROOM else global_reader):
				return
			if scope == TextReaderState.SCOPE_ROOM or _boards_hidden_in_transcript():
				if scope == TextReaderState.SCOPE_ROOM:
					open_reader()
				else:
					open_news_section(section))
		text_reader.help_subjects_updated.connect(func(subjects: PackedStringArray) -> void:
			if not text_reader.dismissed and not subjects.is_empty() and _can_auto_open(global_reader):
				open_news_section("help"))
		text_reader.unread_sync_needed.connect(_queue_unread_sync)
		text_reader.taken.connect(func(scope: String, lines: PackedStringArray) -> void:
			if _took_in_sight(scope, lines) and _boards_hidden_in_transcript() and ctx.ui.console != null:
				ctx.ui.console.take_from_log(lines))
		text_reader.pager_changed.connect(func(active: bool, _prompt: String, _pct: int, _narrow: bool) -> void:
			if active and text_reader.silent_sync and not ctx.session.gate.question_open():
				ctx.commands.send_dialog("q", false))
		text_reader.reply_expired.connect(func(scope: String, section: String) -> void:
			if scope == TextReaderState.SCOPE_GLOBAL and section == "viewed" and global_reader != null \
					and global_reader.active_section in ["weather", "maps", "war", "viewed"]:
				_clear_asking_viewed())
		hud.toolbox.set_badge("News", text_reader.total_global_unread())
	unread_banner.open_requested.connect(func(sec: String) -> void: open_news_section(sec))

	if comms_feed != null:
		comms_feed.unread_changed.connect(func(total: int, _by_channel: Dictionary) -> void:
			hud.toolbox.set_badge("Comms", total))
		hud.toolbox.set_badge("Comms", comms_feed.total_unread())

	if intel_state != null:
		intel_state.shown = func() -> bool: return skill_intel != null and skill_intel.visible
		intel_state.reply_started.connect(func(tab: String) -> void:
			if (skill_intel != null and skill_intel.wanted) or not _in_fight():
				open_intel(tab))
		intel_state.hunting_changed.connect(func(active: bool, info: Dictionary) -> void:
			if track_state != null and track_state.received_any:
				return
			_hunting_active = active
			_hunting_info = info
			_sync_track_pill(readers.pk_switch, hud))
	if track_state != null:
		track_state.trail_changed.connect(func(_active: bool, info: Dictionary) -> void:
			var shown: Dictionary = info.duplicate()
			var pursue_key: String = hud.bindings.hint("pursue") if hud.bindings != null else ""
			shown["pursue_key"] = pursue_key if not pursue_key.is_empty() else "U"
			_hunting_active = track_state.pill_visible()
			_hunting_info = shown
			_sync_track_pill(readers.pk_switch, hud))
	if readers.pk_switch != null:
		readers.pk_switch.register(&"pursue_helper", _on_pk_changed)

	var queries: DialogQueries = _queries()
	queries.queue_changed.connect(_show_queued)
	queries.query_deferred.connect(func(query: DialogQuery, reason: String) -> void:
		if query.window_id == WIN_INTEL and skill_intel != null:
			skill_intel.set_blocked_status(reason))
	queries.query_completed.connect(func(query: DialogQuery, _ok: bool) -> void:
		if query.window_id == WIN_INTEL and skill_intel != null:
			skill_intel.set_blocked_status(""))
	queries.query_expired.connect(func(query: DialogQuery) -> void:
		if ctx != null:
			ctx.ui.flash("Not sent: %s. %s" % [query.command, query.error_reason])
		if query.window_id == WIN_INTEL and skill_intel != null:
			skill_intel.set_blocked_status(query.error_reason)
		if query.window_id == WIN_GLOBAL and query.command.get_slice(" ", 0) == WEATHER:
			_clear_asking_viewed()
		_show_queued())
	queries.query_dispatched.connect(func(query: DialogQuery) -> void:
		if query.window_id == WIN_INTEL and skill_intel != null:
			skill_intel.set_blocked_status("")
		if query.window_id == WIN_GLOBAL and query.command.get_slice(" ", 0) == WEATHER and is_news_open():
			inputs.animate(_weather_wait_step))

	var windows: WindowRegistry = hud.menu.windows
	windows.add("news", "News & global boards", open_news_section.bind(""), func() -> void: global_reader.close(), is_news_board_open)
	windows.add("war", "War", open_war, func() -> void: global_reader.close(), is_war_open)
	windows.add("reader", "Room board & reader", open_reader, func() -> void: room_reader.close(), is_reader_open)
	windows.add("comms", "Communications", open_comms, close_comms, is_comms_open)
	windows.add("intel", "Who, where, track & scout", open_intel.bind(""), func() -> void: skill_intel.close(), is_intel_open)
	hud.menu.registry.add_check(&"game.news", "HUD", "News & global boards", windows.toggle.bind("news"), windows.is_open.bind("news"), 22, "#window news")
	hud.menu.registry.add_check(&"game.war", "HUD", "War", windows.toggle.bind("war"), windows.is_open.bind("war"), 22, "#window war")
	hud.menu.registry.add_check(&"game.reader", "HUD", "Room board & reader", windows.toggle.bind("reader"), windows.is_open.bind("reader"), 23, "#window reader")
	hud.menu.registry.add_check(&"game.comms", "HUD", "Communications", windows.toggle.bind("comms"), windows.is_open.bind("comms"), 24, "#window comms")
	hud.menu.registry.add_check(&"game.intel", "HUD", "Who, where, track & scout", windows.toggle.bind("intel"), windows.is_open.bind("intel"), 25, "#window intel")

	_register_toolbox(hud.menu.registry, windows)
	if ctx.commands != null:
		ctx.commands.set_prompt_opener(WHOIS_COMMAND, press_whois)
	_stand_pinned_comms.call_deferred()

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--news-reader" in args:
		call_deferred("open_news_section", "news")
	if "--room-reader" in args:
		call_deferred("open_reader")
	if "--comms-drawer" in args:
		call_deferred("open_comms")
	if "--skill-intel" in args:
		call_deferred("open_intel", "track")

func _stand_question_card(hud: Hud) -> void:
	hud.add_child(question_card)
	DialogStack.join(question_card.card, question_card.dismiss)
	question_card.answered.connect(func(choice: String) -> void:
		if not ctx.commands.send_to_mume(choice):
			question_card.stay())
	var router: PackageRouter = ctx.session.router(ctx.session.link_now())
	if router == null:
		return
	router.on(Protocol.MMAPPER_QUESTION_STATE, _on_question)
	router.on_link_state(func(state: String) -> void:
		if state == "disconnected":
			question_card.forget())
	router.on_session_state(func(payload: Dictionary) -> void:
		if SessionState.of(payload).upstream == "disconnected":
			question_card.forget())

func _on_question(_package: String, payload: Variant) -> void:
	var fields: Dictionary = TypedRead.dict_of(payload)
	if not TypedRead.flag(fields, "open"):
		question_card.forget()
		return
	question_card.ask(TypedRead.int_of(fields, "id"), TypedRead.text(fields, "text"), TypedRead.strings(fields, "choices"))
	_drop_for_question()
	var reader: TextReaderState = ctx.session.readers.text_reader if ctx.session.readers != null else null
	if reader != null:
		reader.end_wait()

func _drop_for_question() -> void:
	_queries().drop_deferred("MUME asks a question.")
	if global_reader != null:
		global_reader.pane.stop_auto_load()
	if room_reader != null:
		room_reader.pane.stop_auto_load()

func _register_toolbox(registry: MenuRegistry, windows: WindowRegistry) -> void:
	registry.add_submenu("HUD", "Toolbox", 26)
	var playing: Callable = func() -> bool: return ctx.session.gate.playing()
	var reason: String = "Not connected to MUME"
	var order: int = 1
	for group: Array in INTEL_GROUPS:
		var group_index: int = int(group[2])
		var default_tab: String = str(group[3])
		var command: String = str(group[4])
		registry.add_check(group[1], TOOLBOX_PATH, str(group[0]), press_intel_group.bind(group_index, default_tab, command),
			is_intel_group_on.bind(group_index), order, command).when(playing, reason)
		order += 1
	registry.add_check(&"toolbox.group", TOOLBOX_PATH, "Group", windows.toggle.bind("group"), windows.is_open.bind("group"), order, "#window group")

func is_intel_group_on(group_index: int) -> bool:
	return is_intel_open() and SkillIntelWindow.group_of(skill_intel.active_tab) == PackedStringArray(SkillIntelWindow.TAB_GROUPS[group_index].split(" "))

func press_intel_group(group_index: int, default_tab: String, command: String) -> void:
	if is_intel_group_on(group_index):
		skill_intel.close()
		return
	_forget_waiting(WIN_INTEL)
	open_intel(default_tab, group_index == 0)
	if not command.is_empty():
		_ask(default_tab, command, true)

func is_intel_on(tab: String) -> bool:
	return is_intel_open() and skill_intel.active_tab == tab

func press_intel(tab: String, command: String) -> void:
	if is_intel_on(tab):
		skill_intel.close()
		return
	_forget_waiting(WIN_INTEL)
	open_intel(tab, SkillIntelWindow.module_of(tab) == "people")
	if not command.is_empty():
		_ask(tab, command, true)

func _is_hunting() -> bool:
	if ctx == null or ctx.session.readers == null:
		return false
	var track: TrackState = ctx.session.readers.track
	var intel: SkillIntelState = ctx.session.readers.skill_intel
	return (track != null and track.tracking) or (intel != null and TypedRead.flag(intel.hunting, "active"))

func _ask(tab: String, command: String, automatic: bool = true) -> void:
	if command == "track" and automatic and _is_hunting():
		return
	var intel: SkillIntelState = ctx.session.readers.skill_intel
	if command in WAITS and intel != null and intel.asking(tab):
		intel.dismissed = false
		return
	_submit_query(command, WIN_INTEL, tab, automatic, false)

func press_whois() -> void:
	if is_intel_on("whois"):
		skill_intel.close()
		return
	_forget_waiting(WIN_INTEL)
	open_intel("whois", true)
	if not skill_intel.answered("who") or not _queries().is_fresh("who"):
		_ask("who", "who", true)

func open_whois_command(args: String = "") -> void:
	var clean: String = args.strip_edges()
	if clean.is_empty():
		_forget_waiting(WIN_INTEL)
		open_intel("whois", true)
		if not skill_intel.answered("who") or not _queries().is_fresh("who"):
			_ask("who", "who", true)
		return
	request_whois(clean)

func request_whois(named: String, manual: bool = false) -> bool:
	var clean: String = named.strip_edges()
	if clean.is_empty() or ctx == null:
		return false
	ensure_skill_intel().open_whois_lookup(clean, true)
	if ctx.ui.hud != null:
		ctx.ui.hud.queue_layout()
	var outcome: int = _dispatch_whois(clean, manual)
	return outcome in [DialogQueries.Outcome.DISPATCHED, DialogQueries.Outcome.DEFERRED, DialogQueries.Outcome.ATTACHED, DialogQueries.Outcome.FRESH]

func _dispatch_whois(clean: String, manual: bool) -> int:
	var result: Dictionary = _submit_query_result("whois " + clean, WIN_INTEL, "whois", false, manual)
	var outcome: int = TypedRead.int_of(result, "outcome", DialogQueries.Outcome.REFUSED)
	if outcome == DialogQueries.Outcome.FRESH:
		if skill_intel != null and skill_intel.people_page.show_cached_whois(clean):
			return outcome
		# Marked fresh in DialogQueries but not cached in PeoplePage: fetch once with manual=true.
		result = _submit_query_result("whois " + clean, WIN_INTEL, "whois", false, true)
		outcome = TypedRead.int_of(result, "outcome", DialogQueries.Outcome.REFUSED)
	if outcome in [DialogQueries.Outcome.REFUSED, DialogQueries.Outcome.COOLDOWN]:
		var reason: String = TypedRead.text(result, "reason")
		if skill_intel != null:
			skill_intel.people_page.cancel_pending_whois(clean, reason)
	return outcome

func ensure_global_reader() -> GlobalReaderWindow:
	if global_reader != null:
		return global_reader
	global_reader = GlobalReaderWindow.new()
	if ctx != null and ctx.session.readers != null:
		global_reader.bind(ctx.session.readers.text_reader, _queries())
	global_reader.command_requested.connect(_send_from_global)
	global_reader.closed.connect(func() -> void:
		if global_reader.pane.doc_title.text == PeoplePage.ASKING:
			global_reader.select_section(global_reader.active_section, {}, false)
		_queries().cancel_window(WIN_GLOBAL)
		_show_queued())
	if ctx != null and ctx.ui.hud != null:
		ctx.ui.hud.add_popup(global_reader)
		DialogStack.join(global_reader, global_reader.close)
		global_reader.set_meta(DialogStack.KEEPS_LOOK, true)
	return global_reader

func ensure_room_reader() -> RoomReaderWindow:
	if room_reader != null:
		return room_reader
	room_reader = RoomReaderWindow.new()
	if ctx != null and ctx.session.readers != null:
		room_reader.bind(ctx.session.readers.text_reader, _queries())
	room_reader.command_requested.connect(_send_from_room)
	room_reader.prompt_requested.connect(_prompt)
	room_reader.closed.connect(func() -> void:
		_queries().cancel_window(WIN_ROOM))
	if ctx != null and ctx.ui.hud != null:
		ctx.ui.hud.add_popup(room_reader)
		DialogStack.join(room_reader, room_reader.close)
		room_reader.set_meta(DialogStack.KEEPS_LOOK, true)
	return room_reader

func ensure_comms_drawer() -> CommsDrawer:
	if comms_drawer != null:
		return comms_drawer
	comms_drawer = CommsDrawer.new()
	if ctx != null and ctx.session.readers != null:
		comms_drawer.bind(ctx.session.readers.comms_feed)
	comms_drawer.send_command = _send_player_action
	comms_drawer.send_query = _send_dialog_direct
	if ctx != null:
		comms_drawer.run_command = ctx.commands.run
		comms_drawer.channels_changed.connect(ctx.ui.remember_settings)
	if ctx != null and ctx.ui.hud != null:
		var hud: Hud = ctx.ui.hud
		hud.comms_drawer = comms_drawer
		hud.add_popup(comms_drawer)
		comms_drawer.visibility_changed.connect(hud.queue_layout)
		comms_drawer.resized.connect(hud.queue_layout)
		DialogStack.join(comms_drawer, comms_drawer.close, comms_drawer.is_dialog)
		comms_drawer.wear(hud.comms_look)
		comms_drawer.set_pinned(hud.comms_pinned)
		comms_drawer.pin_changed.connect(func(on: bool) -> void:
			hud.set_comms_pinned(on)
			ctx.ui.remember_settings())
		comms_drawer.set_meta(DialogStack.KEEPS_LOOK, true)
	return comms_drawer

func ensure_skill_intel() -> SkillIntelWindow:
	if skill_intel != null:
		return skill_intel
	skill_intel = SkillIntelWindow.new()
	var readers: SessionReaders = ctx.session.readers if ctx != null else null
	var text_reader: TextReaderState = readers.text_reader if readers != null else null
	var intel_state: SkillIntelState = readers.skill_intel if readers != null else null
	skill_intel.bind(intel_state)
	if readers != null and readers.track != null:
		skill_intel.bind_track(readers.track)
	skill_intel.command_requested.connect(_send_from_intel)
	skill_intel.tell_requested.connect(_tell)
	skill_intel.refresh_requested.connect(_on_intel_refresh)
	skill_intel.whois_lookup_requested.connect(_on_whois_lookup.bind(false))
	skill_intel.whois_refresh_requested.connect(_on_whois_lookup.bind(true))
	skill_intel.closed.connect(func() -> void:
		_queries().cancel_window(WIN_INTEL)
		_show_queued())
	skill_intel.tab_pressed.connect(_on_tab_pressed)
	skill_intel.open_disc_requested.connect(func(title: String, disc: String) -> void:
		if text_reader != null:
			text_reader.add_map_disc(title, disc)
		open_news_section("viewed"))
	if intel_state != null:
		skill_intel.closed.connect(func() -> void:
			if intel_state.awaiting_reply():
				intel_state.dismissed = true)
	if ctx != null and ctx.ui.hud != null:
		var hud: Hud = ctx.ui.hud
		hud.skill_intel = skill_intel
		skill_intel.set_own_name(_own_name)
		hud.mount(skill_intel, Hud.Mount.BACKGROUND, skill_intel.close)
		skill_intel.set_meta(DialogStack.KEEPS_LOOK, true)
		skill_intel.visibility_changed.connect(hud.queue_layout)
		skill_intel.minimum_size_changed.connect(hud.queue_layout)
	return skill_intel

func _on_intel_refresh(tab: String) -> void:
	if tab in ["who", "where", "quests", "achievements"]:
		_submit_query(tab, WIN_INTEL, tab, false, true)

func _on_whois_lookup(named: String, manual: bool = false) -> void:
	var clean: String = named.strip_edges()
	if not clean.is_empty():
		_dispatch_whois(clean, manual)

func _on_tab_pressed(tab: String) -> void:
	_forget_waiting(WIN_INTEL)
	if tab == "whois":
		if not skill_intel.answered("who") or not _queries().is_fresh("who"):
			_ask("who", "who", true)
		return
	if skill_intel.answered(tab) and _queries().is_fresh(tab):
		return
	if skill_intel.answered(tab) and tab == "track":
		return
	for ask: Array in ASKS:
		if ask[0] == tab:
			_ask(tab, str(ask[1]), true)

func is_news_open() -> bool:
	return global_reader != null and global_reader.visible

func is_war_open() -> bool:
	return is_news_open() and global_reader.active_section == "war"

func is_news_board_open() -> bool:
	return is_news_open() and not is_war_open()

func is_reader_open() -> bool:
	return room_reader != null and room_reader.visible

func is_comms_open() -> bool:
	return comms_drawer != null and comms_drawer.visible

func is_intel_open() -> bool:
	return skill_intel != null and skill_intel.wanted

func open_news_section(section: String = "") -> void:
	if room_reader != null and room_reader.visible:
		room_reader.close()
	var reader: GlobalReaderWindow = ensure_global_reader()
	reader.open_section(section)
	if reader.active_section in TextReaderState.GLOBAL_BOARDS:
		unread_banner.dismiss()

func open_war() -> void:
	ensure_global_reader().war_topic = GlobalReaderWindow.WAR_FIRST_TOPIC
	open_news_section("war")

func open_reader_link(target: String) -> void:
	if not target.begins_with("viewed:"):
		open_news_section(target)
		return
	var page_title: String = target.trim_prefix("viewed:").strip_edges()
	for doc: Dictionary in ctx.session.readers.text_reader.docs_for(TextReaderState.SCOPE_GLOBAL, "war"):
		if str(doc.get("title", "")) == page_title:
			var reader: GlobalReaderWindow = ensure_global_reader()
			reader.war_topic = str(doc.get("topic", reader.war_topic))
			open_news_section("war")
			reader.select_section("war", doc)
			return
	open_news_section("viewed")

func open_reader() -> void:
	if global_reader != null and global_reader.visible:
		global_reader.close()
	ensure_room_reader().open()

func open_comms() -> void:
	ensure_comms_drawer().open()

func close_comms() -> void:
	comms_drawer.close()

func _on_comms_pin_changed(on: bool) -> void:
	if comms_drawer != null:
		comms_drawer.set_pinned(on)
	if on:
		_stand_pinned_comms()

func _stand_pinned_comms() -> void:
	if not ctx.ui.hud.comms_pinned:
		return
	var in_game: bool = ctx.ui.hud.gate.in_game
	if in_game and not is_comms_open():
		open_comms()
	elif not in_game and is_comms_open():
		close_comms()

func open_intel(tab: String = "", focus_lookup: bool = false) -> void:
	ensure_skill_intel().open(tab, focus_lookup)
	if ctx != null and ctx.ui.hud != null:
		ctx.ui.hud.queue_layout()

func forget() -> void:
	_pending_unread_sync = ""
	_queries().reset_session()
	_show_queued()
	if global_reader != null:
		global_reader.forget()
	if room_reader != null:
		room_reader.forget()
	if comms_drawer != null and not (comms_drawer.pinned and ctx.ui.hud.gate.in_game):
		comms_drawer.close()
	if skill_intel != null:
		skill_intel.close()
	_hunting_active = false
	_hunting_info = {}
	track_pill.hide()
	unread_banner.dismiss()

func _took_in_sight(scope: String, lines: PackedStringArray) -> bool:
	if scope != TextReaderState.SCOPE_ROOM:
		return is_news_open()
	var card: ThingCard = ctx.ui.hud.thing_card
	return is_reader_open() or (card != null and card.reads(lines))

func _read_by_the_sign(scope: String, doc: Dictionary) -> bool:
	var reader: TextReaderState = ctx.session.readers.text_reader
	var card: ThingCard = ctx.ui.hud.thing_card
	if scope != TextReaderState.SCOPE_ROOM or str(doc.get("section", "")) != "sign" or bool(doc.get("paged", false)) \
			or card == null or is_reader_open() or reader.dismissed or reader.silent_sync:
		return false
	return card.show_reading(str(doc.get("body", "")))

func _can_auto_open(window: Control) -> bool:
	if ctx == null:
		return false
	if ctx.session.gate != null and ctx.session.gate.in_fight_self():
		return false
	var top: Control = DialogStack.top(get_tree())
	return top == null or (window != null and top == window)

func _in_fight() -> bool:
	return ctx != null and ctx.session.gate != null and ctx.session.gate.in_fight_self()

func _boards_hidden_in_transcript() -> bool:
	if ctx == null or ctx.session.readers == null or ctx.session.readers.transcript == null:
		return false
	return not ctx.session.readers.transcript.show_boards

func _own_name() -> String:
	return ctx.session.room_chars.own_name if ctx.session.room_chars != null else ""

func _tell(named: String) -> void:
	if ctx != null:
		ctx.commands.run(TELL_PROMPT % named)

func _send_from_global(cmd: String) -> void:
	var sec: String = global_reader.active_section if global_reader != null else ""
	var result: Dictionary = _submit_query_result(cmd, WIN_GLOBAL, sec, false, true)
	var outcome: int = TypedRead.int_of(result, "outcome", DialogQueries.Outcome.REFUSED)
	var active_or_waiting: bool = outcome in [DialogQueries.Outcome.DISPATCHED, DialogQueries.Outcome.DEFERRED, DialogQueries.Outcome.ATTACHED]
	if cmd.get_slice(" ", 0) in ["map", "weather", "view"] and active_or_waiting and is_news_open():
		global_reader.pane.show_empty(PeoplePage.ASKING)
		if cmd.get_slice(" ", 0) == WEATHER and outcome == DialogQueries.Outcome.DISPATCHED:
			inputs.animate(_weather_wait_step)

func _send_from_room(cmd: String) -> void:
	_submit_query(cmd, WIN_ROOM, "room", false, true)

func _send_from_intel(cmd: String) -> void:
	var clean: String = cmd.strip_edges()
	if clean.begins_with("#"):
		if ctx != null:
			ctx.commands.run(clean)
		return
	var head: String = clean.get_slice(" ", 0).to_lower()
	if head == "pursue":
		_send_player_action(clean)
		return
	var tab: String = skill_intel.active_tab if skill_intel != null else ""
	var is_manual_refresh: bool = head in ["who", "where", "quests", "achievements"]
	_submit_query(clean, WIN_INTEL, tab, false, is_manual_refresh)

func _send_dialog_direct(cmd: String) -> bool:
	if ctx == null:
		return false
	var why: String = ctx.session.gate.why_not(SessionGate.SEND)
	if not why.is_empty():
		ctx.ui.flash("Not sent: " + why)
		return false
	if not ctx.session.gate.playing():
		ctx.ui.flash("Not sent. Enter the game first.")
		return false
	if not ctx.commands.can_send_dialog():
		ctx.ui.flash("Not sent: dialog query sender is unavailable.")
		return false
	return ctx.commands.send_dialog(cmd)

func _send_player_action(cmd: String) -> bool:
	if ctx == null:
		return false
	var why: String = ctx.session.gate.why_not(SessionGate.SEND)
	if not why.is_empty():
		ctx.ui.flash("Not sent: " + why)
		return false
	if not ctx.session.gate.playing():
		ctx.ui.flash("Not sent. Enter the game first.")
		return false
	return ctx.commands.send_to_mume(cmd)

func _send(cmd: String) -> bool:
	return _submit_query(cmd, "", "", false, false)

func _submit_query(cmd: String, window_id: String, page_id: String, automatic: bool, manual: bool) -> bool:
	var result: Dictionary = _submit_query_result(cmd, window_id, page_id, automatic, manual)
	var outcome: int = TypedRead.int_of(result, "outcome", DialogQueries.Outcome.REFUSED)
	return outcome == DialogQueries.Outcome.DISPATCHED

func _submit_query_result(cmd: String, window_id: String, page_id: String, automatic: bool, manual: bool) -> Dictionary:
	var result: Dictionary = _try_submit(cmd, window_id, page_id, automatic, manual)
	var outcome: int = TypedRead.int_of(result, "outcome", DialogQueries.Outcome.REFUSED)
	if outcome != DialogQueries.Outcome.DISPATCHED and cmd.is_empty():
		if global_reader != null:
			global_reader.pane.stop_auto_load()
		if room_reader != null:
			room_reader.pane.stop_auto_load()
	return result

func _try_submit(cmd: String, window_id: String, page_id: String, automatic: bool, manual: bool) -> Dictionary:
	if ctx == null:
		return {"outcome": DialogQueries.Outcome.REFUSED, "reason": "No context."}
	if cmd.strip_edges().begins_with("#"):
		ctx.commands.run(cmd)
		return {"outcome": DialogQueries.Outcome.DISPATCHED, "reason": ""}
	var reader: TextReaderState = ctx.session.readers.text_reader
	if reader != null and reader.pager_active:
		var why_pager: String = ctx.session.gate.why_not(SessionGate.SEND)
		if not why_pager.is_empty():
			ctx.ui.flash("Not sent: " + why_pager)
			return {"outcome": DialogQueries.Outcome.REFUSED, "reason": why_pager}
		if not ctx.session.gate.playing():
			ctx.ui.flash("Not sent. Enter the game first.")
			return {"outcome": DialogQueries.Outcome.REFUSED, "reason": "Not playing."}
		var window: Control = room_reader if reader.pager_scope == TextReaderState.SCOPE_ROOM else global_reader
		var pane: ReaderPane = null
		if window == room_reader and room_reader != null:
			pane = room_reader.pane
		elif window == global_reader and global_reader != null:
			pane = global_reader.pane
		if pane != null and pane.auto_loading and (DialogStack.top(get_tree()) != window or ctx.session.gate.fight_in_room()):
			return {"outcome": DialogQueries.Outcome.REFUSED, "reason": "Auto-loading paused."}
		if cmd not in ["", "b", "q"] or reader.page_requested:
			ctx.ui.flash("Wait for the next page or stop the MUME pager.")
			return {"outcome": DialogQueries.Outcome.REFUSED, "reason": "Pager active."}
		if not ctx.commands.can_send_dialog():
			ctx.ui.flash("Not sent: dialog query sender is unavailable.")
			return {"outcome": DialogQueries.Outcome.REFUSED, "reason": "Dialog sender unavailable."}
		var went: bool = ctx.commands.send_dialog(cmd)
		return {"outcome": DialogQueries.Outcome.DISPATCHED if went else DialogQueries.Outcome.REFUSED, "reason": ""}
	if cmd in ["", "b", "q"]:
		return {"outcome": DialogQueries.Outcome.REFUSED, "reason": "No active pager."}
	if not ctx.commands.can_send_dialog():
		ctx.ui.flash("Not sent: dialog query sender is unavailable.")
		return {"outcome": DialogQueries.Outcome.REFUSED, "reason": "Dialog sender unavailable."}

	var head: String = cmd.strip_edges().get_slice(" ", 0).to_lower()
	if _reply_awaited(cmd) and not (head in WAITS):
		ctx.ui.flash("Wait for the current reply before sending another command.")
		return {"outcome": DialogQueries.Outcome.REFUSED, "reason": "Reply awaited."}

	var queries: DialogQueries = _queries()
	var meta: Dictionary = DialogQueries.classify_command(cmd, "room" if window_id == WIN_ROOM else page_id)
	var query: DialogQuery = queries.build_query(str(meta["kind"]), cmd, {
		"args": str(meta["args"]),
		"context": str(meta["context"]),
		"reader": str(meta["reader"]),
		"scope": "room" if window_id == WIN_ROOM else TextReaderState.SCOPE_GLOBAL,
		"window_id": window_id,
		"page_id": page_id if not page_id.is_empty() else str(meta["page_id"]),
		"origin": DialogQuery.Origin.DIALOG_AUTO if automatic else DialogQuery.Origin.DIALOG_EXPLICIT,
		"priority": DialogQuery.Priority.SPECULATIVE if automatic else DialogQuery.Priority.EXPLICIT,
		"manual": manual,
	})
	var result: Dictionary = queries.request(query)
	var outcome: int = TypedRead.int_of(result, "outcome", DialogQueries.Outcome.REFUSED)
	if outcome in [DialogQueries.Outcome.DISPATCHED, DialogQueries.Outcome.DEFERRED]:
		_show_queued()
		inputs.animate(_wait_step)
	elif outcome == DialogQueries.Outcome.REFUSED or outcome == DialogQueries.Outcome.COOLDOWN:
		var reason: String = str(result.get("reason", ""))
		if not automatic and not reason.is_empty():
			ctx.ui.flash(reason if reason.begins_with("Not sent") else "Not sent: " + reason)
	return result

func _reply_awaited(cmd: String) -> bool:
	var reader: TextReaderState = ctx.session.readers.text_reader
	var intel: SkillIntelState = ctx.session.readers.skill_intel
	var track: TrackState = ctx.session.readers.track
	if reader != null and reader.awaiting_reply():
		return true
	return intel != null and intel.awaiting_reply() and not (cmd == "track" and track != null and track.tracking)

func _prompt(prefix: String) -> void:
	if ctx == null or ctx.ui.console == null:
		return
	var console_panel: ConsolePanel = ctx.ui.console
	console_panel.focus_input()
	console_panel.input.text = prefix
	console_panel.input.caret_column = prefix.length()

func _on_pk_changed(_on: bool) -> void:
	_sync_track_pill(ctx.session.readers.pk_switch, ctx.ui.hud)

func _sync_track_pill(pk_switch: PkSwitch, hud: Hud) -> void:
	var blocked: bool = pk_switch != null and pk_switch.active()
	track_pill.show_hunting(_hunting_active and not blocked, {} if blocked else _hunting_info)
	if hud != null:
		hud.queue_layout()
