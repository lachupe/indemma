# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_freshness_and_cooldown()
	check_dedup_priority_and_replacement()
	check_combat_deferral_and_consequential_guard()
	check_timeout_pager_and_session_reset()
	check_missing_dialog_sender()
	check_echo_log_transcript_matrix()
	check_mixed_stream_and_overlapping_typed()
	check_mid_request_close_and_paging_ack()
	check_review_edge_cases()
	end_test(1 if failed else 0)

func _make_queries(fake_time: Array[float], sent: Array[String], busy: Array[bool]) -> DialogQueries:
	var queries := DialogQueries.new()
	queries.clock = func() -> float: return fake_time[0]
	queries.terminal_busy_source = func() -> bool: return busy[0]
	queries.terminal_dispatcher = func(query: DialogQuery) -> bool:
		sent.append(query.command)
		busy[0] = true
		return true
	queries.query_completed.connect(func(_q: DialogQuery, _ok: bool) -> void: busy[0] = false)
	queries.query_expired.connect(func(_q: DialogQuery) -> void: busy[0] = false)
	queries.session_reset.connect(func() -> void: busy[0] = false)
	return queries

func check_freshness_and_cooldown() -> void:
	var t: Array[float] = [100.0]
	var sent: Array[String] = []
	var busy: Array[bool] = [false]
	var queries: DialogQueries = _make_queries(t, sent, busy)
	root.add_child(queries)

	# Verify policy defaults match DESIGN.md §3.1.
	check(DialogQueries.freshness_for("who") == 30.0
		and DialogQueries.freshness_for("where") == 10.0
		and DialogQueries.freshness_for("whois") == 60.0
		and DialogQueries.freshness_for("quests") == 60.0
		and DialogQueries.freshness_for("achievements") == 120.0
		and DialogQueries.freshness_for("global_board") == 30.0
		and DialogQueries.freshness_for("room_board") == 15.0
		and DialogQueries.freshness_for("help_subjects") == 600.0
		and DialogQueries.freshness_for("local_map") == 15.0
		and DialogQueries.freshness_for("local_weather") == 60.0
		and DialogQueries.freshness_for("world_map") == 300.0
		and DialogQueries.freshness_for("world_weather") == 300.0
		and DialogQueries.freshness_for("trophies") == 120.0
		and DialogQueries.freshness_for("skills") == 120.0,
		"freshness policy table holds all expected TTL defaults")

	# First automatic Who dispatches; completing marks fresh.
	var q1: DialogQuery = queries.build_query("who", "who", {"origin": DialogQuery.Origin.DIALOG_AUTO, "window_id": "skill_intel", "page_id": "who"})
	var r1: Dictionary = queries.request(q1)
	check(TypedRead.int_of(r1, \"outcome\", -1) == DialogQueries.Outcome.DISPATCHED and sent == ["who"], "first Who dispatches once")
	queries.complete_active(true)
	check(queries.is_fresh("who"), "completed Who is fresh")

	# Second Who within 30s hits cache without sending.
	t[0] = 110.0
	var q2: DialogQuery = queries.build_query("who", "who", {"origin": DialogQuery.Origin.DIALOG_AUTO, "window_id": "skill_intel", "page_id": "who"})
	var r2: Dictionary = queries.request(q2)
	check(TypedRead.int_of(r2, \"outcome\", -1) == DialogQueries.Outcome.FRESH and sent == ["who"], "fresh Who returns cache hit without sending")

	# Manual refresh bypasses freshness, but respects 2s cooldown on repeat.
	var q3: DialogQuery = queries.build_query("who", "who", {"origin": DialogQuery.Origin.DIALOG_EXPLICIT, "manual": true, "window_id": "skill_intel", "page_id": "who"})
	var r3: Dictionary = queries.request(q3)
	check(TypedRead.int_of(r3, \"outcome\", -1) == DialogQueries.Outcome.DISPATCHED and sent.size() == 2, "manual refresh bypasses freshness")
	queries.complete_active(true)
	t[0] = 111.0
	var q4: DialogQuery = queries.build_query("who", "who", {"origin": DialogQuery.Origin.DIALOG_EXPLICIT, "manual": true, "window_id": "skill_intel", "page_id": "who"})
	var r4: Dictionary = queries.request(q4)
	check(TypedRead.int_of(r4, \"outcome\", -1) == DialogQueries.Outcome.COOLDOWN and sent.size() == 2, "repeat manual refresh within 2s is throttled")
	t[0] = 112.5
	var q5: DialogQuery = queries.build_query("who", "who", {"origin": DialogQuery.Origin.DIALOG_EXPLICIT, "manual": true, "window_id": "skill_intel", "page_id": "who"})
	var r5: Dictionary = queries.request(q5)
	check(TypedRead.int_of(r5, \"outcome\", -1) == DialogQueries.Outcome.DISPATCHED and sent.size() == 3, "manual refresh succeeds after 2s cooldown")
	queries.complete_active(true)

	# Room invalidation clears Where/room_board/local_map/local_weather but preserves Who.
	queries.mark_fresh_kind("where")
	queries.mark_fresh_kind("room_board")
	queries.mark_fresh_kind("local_map")
	queries.mark_fresh_kind("local_weather")
	queries.invalidate_room()
	check(queries.is_fresh("who") and not queries.is_fresh("where") and not queries.is_fresh("room_board")
		and not queries.is_fresh("local_map") and not queries.is_fresh("local_weather"),
		"room invalidation clears room-scoped datasets and preserves Who")

	# After TTL (30s) Who becomes stale and dispatches again.
	t[0] = 143.0
	check(not queries.is_fresh("who"), "Who expires after 30s")
	var q6: DialogQuery = queries.build_query("who", "who", {"origin": DialogQuery.Origin.DIALOG_AUTO, "window_id": "skill_intel", "page_id": "who"})
	var r6: Dictionary = queries.request(q6)
	check(TypedRead.int_of(r6, \"outcome\", -1) == DialogQueries.Outcome.DISPATCHED and sent.size() == 4, "stale Who dispatches again")
	# Failure/timeout never marks fresh.
	queries.complete_active(false, "timeout")
	check(not queries.is_fresh("who"), "failed/timed-out query is never marked fresh")
	queries.free()

func check_dedup_priority_and_replacement() -> void:
	var t: Array[float] = [200.0]
	var sent: Array[String] = []
	var busy: Array[bool] = [false]
	var queries: DialogQueries = _make_queries(t, sent, busy)
	root.add_child(queries)

	# Dedup: second request for same key attaches without dispatching.
	var q1: DialogQuery = queries.build_query("who", "who", {"window_id": "skill_intel", "page_id": "who"})
	var r1: Dictionary = queries.request(q1)
	var q1_dup: DialogQuery = queries.build_query("who", "who", {"window_id": "skill_intel", "page_id": "who"})
	var r1_dup: Dictionary = queries.request(q1_dup)
	check(TypedRead.int_of(r1, \"outcome\", -1) == DialogQueries.Outcome.DISPATCHED and TypedRead.int_of(r1_dup, \"outcome\", -1) == DialogQueries.Outcome.ATTACHED
		and sent == ["who"], "in-flight duplicate attaches to existing query")

	# While Who is in flight, speculative Where queues in global_reader/skill_intel, then explicit Whois takes priority over speculative news.
	var q_news: DialogQuery = queries.build_query("global_board", "news", {
		"context": "news", "origin": DialogQuery.Origin.DIALOG_AUTO, "priority": DialogQuery.Priority.SPECULATIVE,
		"window_id": "global_reader", "page_id": "news"})
	var r_news: Dictionary = queries.request(q_news)
	var q_where: DialogQuery = queries.build_query("where", "where", {
		"origin": DialogQuery.Origin.DIALOG_AUTO, "priority": DialogQuery.Priority.SPECULATIVE,
		"window_id": "skill_intel", "page_id": "where"})
	queries.request(q_where)
	var q_whois: DialogQuery = queries.build_query("whois", "whois Bramur", {
		"args": "bramur", "origin": DialogQuery.Origin.DIALOG_EXPLICIT, "priority": DialogQuery.Priority.EXPLICIT,
		"window_id": "skill_intel", "page_id": "whois"})
	var r_whois: Dictionary = queries.request(q_whois)
	check(TypedRead.int_of(r_news, \"outcome\", -1) == DialogQueries.Outcome.DEFERRED and TypedRead.int_of(r_whois, \"outcome\", -1) == DialogQueries.Outcome.DEFERRED,
		"concurrent terminal queries defer while Who is in flight")
	check(queries.queued_tab_for("skill_intel") == "whois",
		"explicit Whois replaces older unsent Where selection in same window")

	# Completing Who dispatches explicit Whois BEFORE speculative News.
	queries.complete_active(true)
	check(sent == ["who", "whois Bramur"], "explicit player lookup dispatches ahead of speculative list refresh: %s" % [sent])
	queries.complete_active(true)
	check(sent == ["who", "whois Bramur", "news"], "speculative list refresh dispatches next: %s" % [sent])
	queries.complete_active(true)
	queries.free()

func check_combat_deferral_and_consequential_guard() -> void:
	var t: Array[float] = [300.0]
	var sent: Array[String] = []
	var busy: Array[bool] = [false]
	var fighting: Array[bool] = [true]
	var hunting: Array[bool] = [true]

	var gate := SessionGate.new()
	gate.clock = func() -> float: return t[0]
	gate.playing_source = func() -> bool: return true
	var link := OfflineLink.new()
	link.set_state("connected")
	var sink := CommandSink.over(link)
	gate.sink_source = func() -> CommandSink: return sink
	gate.room_fight_source = func() -> Variant: return fighting[0]

	var queries: DialogQueries = _make_queries(t, sent, busy)
	queries.gate = gate
	queries.tracking_source = func() -> bool: return hunting[0]
	root.add_child(link)
	root.add_child(queries)

	# Consequential commands are refused for automatic queries.
	for bad_cmd: String in ["track", "track orc", "pursue", "cast 'locate' ring", "scout north", "tell Bob hi", "news catchup", "change language khuzdul"]:
		var bad: DialogQuery = queries.build_query("track", bad_cmd, {"origin": DialogQuery.Origin.DIALOG_AUTO})
		var res: Dictionary = queries.request(bad)
		check(TypedRead.int_of(res, \"outcome\", -1) == DialogQueries.Outcome.REFUSED, "automatic consequential command refused: %s" % bad_cmd)
	check(not DialogQueries.is_consequential("track", false) and DialogQueries.is_consequential("track", true),
		"track is consequential only while hunting")
	check(not DialogQueries.is_consequential("change language", false) and DialogQueries.is_consequential("change language westron", false),
		"no-arg change language is read-only while setting a language is consequential")

	# Automatic refresh defers during combat and dispatches once combat ends.
	var deferred_reasons: Array[String] = []
	queries.query_deferred.connect(func(_q: DialogQuery, why: String) -> void: deferred_reasons.append(why))
	var q_who: DialogQuery = queries.build_query("who", "who", {"origin": DialogQuery.Origin.DIALOG_AUTO, "window_id": "skill_intel", "page_id": "who"})
	var r_who: Dictionary = queries.request(q_who)
	check(TypedRead.int_of(r_who, \"outcome\", -1) == DialogQueries.Outcome.DEFERRED and deferred_reasons == ["Waiting until combat ends"] and sent.is_empty(),
		"automatic Who defers during combat: %s" % [deferred_reasons])
	# Waiting in combat does not spuriously expire after 8s.
	t[0] = 315.0
	queries.tick(15.0)
	check(sent.is_empty() and queries.queued_tab_for("skill_intel") == "who", "combat-deferred query stays queued while combat continues")
	fighting[0] = false
	queries.tick(0.1)
	check(sent == ["who"], "combat-deferred query dispatches once combat ends")
	queries.complete_active(true)
	queries.free()
	link.free()

func check_timeout_pager_and_session_reset() -> void:
	var t: Array[float] = [400.0]
	var sent: Array[String] = []
	var busy: Array[bool] = [false]
	var queries: DialogQueries = _make_queries(t, sent, busy)
	root.add_child(queries)

	var expired: Array[DialogQuery] = []
	queries.query_expired.connect(func(q: DialogQuery) -> void: expired.append(q))

	# Ordinary query expires after 8s inactivity.
	var q1: DialogQuery = queries.build_query("who", "who", {"window_id": "skill_intel", "page_id": "who"})
	queries.request(q1)
	t[0] = 407.0
	queries.tick(0.0)
	check(expired.is_empty() and queries.active_terminal() == q1, "query does not expire before 8s")
	t[0] = 408.5
	queries.tick(0.0)
	check(expired.size() == 1 and queries.active_terminal() == null and not queries.is_fresh("who"),
		"unanswered query expires after 8s and is not marked fresh")

	# Pager suspends inactivity timeout.
	var q2: DialogQuery = queries.build_query("doc", "news 100", {"window_id": "global_reader", "page_id": "news"})
	queries.request(q2)
	queries.on_pager_changed(true)
	t[0] = 450.0
	queries.tick(0.0)
	check(expired.size() == 1 and queries.active_terminal() == q2 and q2.state == DialogQuery.State.PAGING,
		"inactivity timeout is suspended while pager owns the session")
	queries.on_pager_changed(false)
	t[0] = 459.0
	queries.tick(0.0)
	check(expired.size() == 2 and queries.active_terminal() == null,
		"inactivity timeout resumes after pager finishes")

	# Session reset and character switch invalidate freshness and advance keys.
	queries.mark_fresh_kind("who")
	var key_before: String = queries.key_for("who")
	queries.invalidate_character("Bramur")
	check(not queries.is_fresh("who") and queries.key_for("who") != key_before,
		"character switch invalidates freshness and changes query key")
	queries.mark_fresh_kind("who")
	var sid_before: int = queries.session_id()
	queries.reset_session()
	check(queries.session_id() == sid_before + 1 and not queries.is_fresh("who") and not queries.has_pending(),
		"session reset increments session ID and clears cache and pending state")
	queries.free()

func check_missing_dialog_sender() -> void:
	var cmds := Contexts.Commands.new()
	var fell_back: Array[bool] = [false]
	cmds.send_through(func(_text: String, _echo: bool = true) -> bool:
		fell_back[0] = true
		return true)
	check(not cmds.can_send_dialog() and not cmds.send_dialog("who") and not fell_back[0],
		"missing dialog sender fails visibly and never falls back to send_to_mume")

func check_echo_log_transcript_matrix() -> void:
	var link := OfflineLink.new()
	link.set_state("connected")
	var console := ConsolePanel.new()
	var log_feed := ImportantLog.new()
	var intel := SkillIntelState.new()
	var reader := TextReaderState.new()
	for n: Node in [link, console, log_feed, intel, reader]:
		root.add_child(n)
	console.set_source(log_feed, &"line_added", "log")
	log_feed.held_for_info = func(entry: Dictionary) -> bool:
		return intel.holds(entry) or reader.holds(entry)

	var sink := CommandSink.over(link)
	sink.echo = func(text: String) -> void: console.echo(text)
	sink.echo_auto = func(text: String) -> void: console.echo_auto(text)
	sink.remote_echo = func() -> bool: return true
	sink.taps = [func(text: String) -> void:
		var from_dialog: bool = sink.sending_dialog()
		var query: DialogQuery = sink.sending_query()
		reader.note_command(text, from_dialog, query)
		intel.note_command(text, from_dialog, query)]

	# Full 2x2x2 matrix: echo_in_log x auto_log x auto_transcript.
	for echo_on: bool in [false, true]:
		for auto_log_on: bool in [false, true]:
			for auto_tr_on: bool in [false, true]:
				console.echo_in_log = echo_on
				console.auto_filter.set_shown("", auto_log_on)
				console.auto_filter.set_transcript_shown(auto_tr_on)
				console.refilter_log()
				var log_before: int = console.lines_of("log").size()
				var sent_ok: bool = sink.send_dialog("who", true)
				check(sent_ok, "dialog who sent in matrix (%s,%s,%s)" % [echo_on, auto_log_on, auto_tr_on])
				log_feed.add_line({"plain": "Alder the Wanderer", "text": "Alder the Wanderer", "priority": 2, "route": "log", "tags": ["text"]}, true)
				intel.feed_terminal("Players\n-------\n      Alder the Wanderer\no HP:Fine>", true)
				var log_lines: PackedStringArray = console.lines_of("log")
				var log_text: String = "\n".join(log_lines)
				var tr_text: String = "\n".join(console.lines_of("main"))
				check(log_lines.size() == log_before and not log_text.contains("> who") and not log_text.contains("Alder the Wanderer"),
					"zero visible Log lines from dialog query (%s,%s,%s): %s" % [echo_on, auto_log_on, auto_tr_on, log_text])
				if auto_tr_on:
					check(tr_text.contains("> who"), "dialog echo visible in Transcript when auto_transcript is on")
				else:
					check(not tr_text.contains("> who"), "dialog echo hidden in Transcript when auto_transcript is off")

	for n: Node in [reader, intel, log_feed, console, link]:
		n.free()

func check_mixed_stream_and_overlapping_typed() -> void:
	var intel := SkillIntelState.new()
	var reader := TextReaderState.new()
	var log_feed := ImportantLog.new()
	for n: Node in [intel, reader, log_feed]:
		root.add_child(n)
	log_feed.held_for_info = func(entry: Dictionary) -> bool:
		return intel.holds(entry) or reader.holds(entry)

	# Overlapping unrelated typed command must NOT clear dialog ownership on SkillIntelState.
	intel.note_command("who", true)
	intel.note_command("look", false)
	check(intel.hides_transcript(), "unrelated typed command does not clear SkillIntelState dialog ownership")
	var tell_entry: Dictionary = {"plain": "Elrond tells you 'Hold fast!'", "text": "Elrond tells you 'Hold fast!'",
		"priority": 10, "route": "log", "about": "comm", "tags": ["comm", "comm.tell"]}
	var blow_entry: Dictionary = {"plain": "An orc slashes you hard.", "text": "An orc slashes you hard.",
		"priority": 8, "route": "log", "about": "combat", "tags": ["combat"]}
	var dialog_entry: Dictionary = {"plain": "Alder the Wanderer", "text": "Alder the Wanderer",
		"priority": 2, "route": "log", "about": "other", "tags": ["text"]}
	check(not intel.holds(tell_entry) and not intel.holds(blow_entry) and intel.holds(dialog_entry),
		"SkillIntelState holds dialog lines while keeping tells and combat visible")
	intel.feed_terminal("Players\n-------\n      Alder the Wanderer\no HP:Fine>", true)

	# Overlapping unrelated typed command must NOT clear dialog ownership on TextReaderState.
	reader.note_command("news", true)
	reader.note_command("say hello", false)
	check(reader.hides_transcript() and reader.holds(dialog_entry) and not reader.holds(tell_entry),
		"unrelated typed command does not clear TextReaderState dialog ownership")
	reader.feed_terminal("News of Arda\n10* : Welcome (Manwe)\no HP:Fine>", true)

	# Mixed terminal chunk splits dialog reply from unrelated tell, combat, and prompt.
	var chunk: String = "Alder the Wanderer\nElrond tells you 'Hold fast!'\nAn orc slashes you hard.\no HP:Fine>"
	var parts: Array[Dictionary] = DialogQueries.split_mixed_terminal_chunk(chunk, true)
	var mud_text: String = ""
	var auto_text: String = ""
	for part: Dictionary in parts:
		if str(part["kind"]) == "mud":
			mud_text += str(part["text"])
		else:
			auto_text += str(part["text"])
	check(auto_text.contains("Alder the Wanderer") and not auto_text.contains("Elrond tells you") and not auto_text.contains("orc slashes"),
		"dialog reply lines go to auto transcript stream")
	check(mud_text.contains("Elrond tells you") and mud_text.contains("orc slashes") and mud_text.contains("o HP:Fine>"),
		"unrelated tell, combat, and prompt stay in visible mud transcript stream")

	for n: Node in [log_feed, reader, intel]:
		n.free()

func check_mid_request_close_and_paging_ack() -> void:
	var t: Array[float] = [500.0]
	var sent: Array[String] = []
	var busy: Array[bool] = [false]
	var queries: DialogQueries = _make_queries(t, sent, busy)
	var reader := TextReaderState.new()
	reader.clock = func() -> float: return t[0]
	root.add_child(queries)
	root.add_child(reader)

	# Mid-request close cancels unsent deferred query and marks active query dismissed; late reply updates cache.
	var q_who: DialogQuery = queries.build_query("who", "who", {"window_id": "skill_intel", "page_id": "who"})
	queries.request(q_who)
	var q_where: DialogQuery = queries.build_query("where", "where", {"window_id": "skill_intel", "page_id": "where"})
	queries.request(q_where)
	queries.cancel_window("skill_intel")
	check(q_who.state == DialogQuery.State.DISMISSED and q_where.state == DialogQuery.State.CANCELLED and queries.deferred_queries().is_empty(),
		"closing window cancels unsent work and marks in-flight query dismissed")
	queries.complete_active(true)
	check(queries.is_fresh("who") and sent == ["who"], "late reply after close still finishes quietly and updates freshness cache")

	# Pager continuation and quit retain dialog ownership through final prompt.
	reader.note_command("news 10", true)
	reader.feed_terminal("Page 1 body.\n*** Return: continue, b: back, r: redisplay, q: quit (50%) ***\n", true)
	check(reader.pager_active and reader.hides_transcript(), "dialog pager hides transcript while paging")
	reader.note_command("", true)
	check(reader.pager_active and reader.hides_transcript(), "pager continuation retains dialog ownership")
	reader.note_command("q", true)
	check(not reader.pager_active and reader.hides_transcript(),
		"pager quit ends pager_active while retaining bounded dialog suppression until prompt")
	var quit_line: Dictionary = {"plain": "Aborted.", "text": "Aborted.", "priority": 2, "route": "log", "tags": ["text"]}
	check(reader.holds(quit_line), "pager quit acknowledgement stays out of Log")
	reader.feed_terminal("Aborted.\no HP:Fine>", true)
	check(not reader.hides_transcript() and not reader.holds(quit_line), "suppression ends cleanly on prompt after pager quit")

	# Dialog catchup / mark retains bounded dialog suppression and emits action_acknowledged.
	var acks: Array[String] = []
	reader.action_acknowledged.connect(func(_s: String, _sec: String, text: String) -> void: acks.append(text))
	reader.note_command("news catchup", true)
	var ack_line: Dictionary = {"plain": "All news messages marked read.", "text": "All news messages marked read.", "priority": 2, "route": "log", "tags": ["text"]}
	check(reader.holds(ack_line) and reader.hides_transcript(), "dialog news catchup suppresses its acknowledgement from Log")
	reader.feed_terminal("All news messages marked read.\no HP:Fine>", true)
	check(acks == ["All news messages marked read."] and not reader.holds(ack_line),
		"catchup acknowledgement is captured and suppression clears on prompt")

	reader.free()
	queries.free()

func check_review_edge_cases() -> void:
	var t: Array[float] = [600.0]
	var sent: Array[String] = []
	var armed: Array[bool] = [false]
	var should_arm: Array[bool] = [false]
	var queries := DialogQueries.new()
	queries.clock = func() -> float: return t[0]
	queries.terminal_busy_source = func() -> bool: return armed[0]
	queries.terminal_dispatcher = func(query: DialogQuery) -> bool:
		sent.append(query.command)
		if should_arm[0]:
			armed[0] = true
		return true
	root.add_child(queries)

	# 1. Non-captured command where neither reader arms capture does not hang _active_terminal.
	var q_unarmed: DialogQuery = queries.build_query("doc", "ignore", {"reader": "text_reader", "window_id": "comms"})
	var r_unarmed: Dictionary = queries.request(q_unarmed)
	check(TypedRead.int_of(r_unarmed, \"outcome\", -1) == DialogQueries.Outcome.DISPATCHED and queries.active_terminal() == null
		and q_unarmed.state == DialogQuery.State.COMPLETED,
		"non-captured command completes immediately without hanging _active_terminal")

	# 2. Cross-reader complete_for_reader cannot complete another reader's active query.
	should_arm[0] = true
	var q_news: DialogQuery = queries.build_query("global_board", "news", {"reader": "text_reader", "window_id": "global_reader", "page_id": "news"})
	queries.request(q_news)
	var other_owner: DialogQuery = queries.build_query("who", "who", {"reader": "skill_intel"})
	queries.complete_for_reader("skill_intel", other_owner, true)
	queries.complete_for_reader("skill_intel", null, true)
	check(queries.active_terminal() == q_news, "skill_intel completion cannot prematurely finish text_reader's active query")
	queries.complete_for_reader("text_reader", q_news, true)
	armed[0] = false
	check(queries.active_terminal() == null and queries.is_fresh("global_board"),
		"matching reader + owner completes active query and marks fresh")

	# 3. Empty action_acknowledged on prompt still fires so DialogQueries never hangs on empty ack.
	var reader := TextReaderState.new()
	reader.clock = func() -> float: return t[0]
	root.add_child(reader)
	var ack_count: Array[int] = [0]
	reader.action_acknowledged.connect(func(_s: String, _sec: String, _txt: String) -> void: ack_count[0] += 1)
	reader.note_command("news catchup", true)
	check(reader.awaiting_dialog_ack(), "news catchup arms dialog ack")
	reader.feed_terminal("o HP:Fine>", true)
	check(ack_count[0] == 1 and not reader.awaiting_dialog_ack(),
		"empty prompt after catchup still emits action_acknowledged and clears ack state")

	# 4. clear_reader() clears stale DISMISSED query so next request dispatches cleanly.
	var q_weather: DialogQuery = queries.build_query("local_weather", "weather local", {
		"reader": "text_reader", "window_id": "global_reader", "page_id": "viewed", "manual": true})
	queries.request(q_weather)
	queries.cancel_window("global_reader")
	check(q_weather.state == DialogQuery.State.DISMISSED and queries.active_terminal() == q_weather,
		"closing window marks active weather query DISMISSED")
	armed[0] = false
	queries.clear_reader("text_reader")
	t[0] = 605.0
	var q_weather2: DialogQuery = queries.build_query("local_weather", "weather local", {
		"reader": "text_reader", "window_id": "global_reader", "page_id": "viewed", "manual": true})
	var r_weather2: Dictionary = queries.request(q_weather2)
	check(TypedRead.int_of(r_weather2, \"outcome\", -1) == DialogQueries.Outcome.DISPATCHED and queries.active_terminal() == q_weather2,
		"after clear_reader, next weather request dispatches cleanly instead of attaching to stale DISMISSED query")

	reader.free()
	queries.free()
