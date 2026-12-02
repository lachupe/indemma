# tier: fast
extends "res://tests/test_support.gd"

# FindsShare (FEAT.125 stage 2) without a network: the outbox it writes and how it settles the Worker's answers, and
# the data collection program (FEAT.281): offered once, Join and Leave from its dialog, requests held until Join.
# The Worker's own rules are services/requests-worker/test/.

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func request(id: String) -> Dictionary:
	return {"schema_version": 1, "request_id": id, "created_at": "2026-11-07T10:00:00Z", "description": "move this room",
		"map": {"source": "fixture.xml", "name": "fixture.xml", "sha256": "a".repeat(64)}, "rooms": [], "context": {}}

func run() -> void:
	var root: String = OS.get_user_data_dir().path_join("finds_share_smoke_%d" % Time.get_ticks_usec())
	var share := FindsShare.new()
	share.root = root
	share.load_config()
	var first: String = "1".repeat(32)
	var second: String = "2".repeat(32)
	check(share.should_offer() and not share.offer_on_start and FindsShare.scripted(), "a fresh install is offered the program, never in a headless run or under a --script main loop")
	offer_after_login(root + "-offer")
	var waiting: Dictionary = share.queue_request(request(first))
	check(share.outbox().is_empty() and share.held.size() == 1 and str(waiting["message"]).contains("join"),
		"out of the program a request is held, nothing is queued, and the player is asked to join")
	share.dialog.canceled.emit()
	check(share.held.is_empty() and share.outbox().is_empty() and share.asked and not share.should_offer(),
		"Not now: nothing is sent, the held request is dropped, the banner is not offered again")
	var later := FindsShare.new()
	later.root = root
	later.load_config()
	check(later.asked and not later.should_offer(), "the banner's answer is kept over a restart")
	later.free()
	share.queue_request(request(first))
	share.dialog.open(share.enabled)
	check(share.dialog.ok_button_text == "Join" and share.dialog.dialog_text.contains(DataProgramDialog.ASK), "out: the dialog asks to join")
	check(share.dialog.dialog_text.begins_with(DataProgramDialog.OUT) and share.dialog.dialog_text.find("What is sent") < share.dialog.dialog_text.find("When\n")
		and share.dialog.dialog_text.find("When\n") < share.dialog.dialog_text.find("What stays private"),
		"out: the state first, then What is sent, When, What stays private (FEAT.438)")
	share.dialog.confirmed.emit()
	check(share.enabled and share.held.is_empty() and share.outbox().size() == 1, "Join turns sharing on and sends the held request")
	share.dialog.open(share.enabled)
	check(share.dialog.ok_button_text == "Opt out" and share.dialog.dialog_text.begins_with(DataProgramDialog.IN)
		and share.dialog.dialog_text.ends_with(DataProgramDialog.OPT_OUT_LINE), "in: the state first, and the dialog offers Opt out and says what it does")
	share.dialog.confirmed.emit()
	check(not share.enabled, "Leave turns sharing off")
	share.set_joined(true)
	DirAccess.remove_absolute(share.outbox()[0])
	# The picture with a request (FEAT.363) is request_picture_smoke's: here requests go without one, at once.
	share.set_picture_mode(FindsShare.PICTURE_NEVER)
	var queued: Dictionary = share.queue_request(request(first))
	share.queue_request(request(second))
	check(bool(queued["ok"]) and str(queued["message"]).contains("queued"), "in the program a request is queued, and said so")
	var files: Array[String] = share.outbox()
	check_eq(files.size(), 2, "each saved request is one outbox file")
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(files[0]))
	check(record["id"] == first and record["kind"] == "request" and record["map_sha256"] == "a".repeat(64)
		and record["payload"]["request_id"] == first, "the record carries the request, its id and the map hash")
	check_eq(record["character"], "", "no character name before the game names one")

	share.batch = share.outbox()
	share.took_records(429, {"accepted": [], "duplicate": [], "rejected": [{"id": first, "reason": "rate limit", "retry": true}]})
	check(share.outbox().size() == 2 and share.wait == FindsShare.BACKOFF[0], "over the rate limit: kept, and a wait")
	check(share.said[-1].contains("busy") and share.said[-1].contains("2 map request(s)"),
		"FEAT.464: the log says why (busy) and what waits: %s" % share.said[-1])
	var told: int = share.said.size()
	share.batch = share.outbox()
	share.took_records(429, {"accepted": [], "duplicate": [], "rejected": []})
	check_eq(share.said.size(), told, "the same reason again is not said twice")
	share._on_completed(HTTPRequest.RESULT_CANT_RESOLVE, 0, PackedStringArray(), PackedByteArray())
	check(share.said.size() == told + 1 and share.said[-1].contains("address cannot be found"),
		"another reason is said: %s" % share.said[-1])

	share.batch = share.outbox()
	share.took_records(200, {"accepted": [first], "duplicate": [], "rejected": [{"id": second, "reason": "too many links"}]})
	check(share.outbox().is_empty(), "taken and refused records leave the outbox")
	check(share.said[-1] == "the Indemma project answers again.", "after failures a send that goes through is said: %s"
		% share.said[-1])
	var refused: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("rejected").path_join(second + ".json")))
	check(refused["reason"] == "too many links" and refused["record"]["id"] == second, "a refused record is kept with its reason")

	share.install_id = "f".repeat(32)
	share.token = "t"
	share.save_config()
	var again := FindsShare.new()
	again.root = root
	again.load_config()
	check(again.enabled and again.install_id == "f".repeat(32) and again.token == "t", "the switch and the install are kept")
	share.took_records(401, {"error": "unknown install"})
	check(share.install_id.is_empty() and share.token.is_empty(), "a token the Worker no longer knows registers anew")
	again.free()
	share.free()

	for folder: String in ["outbox", "rejected", ""]:
		var path: String = root.path_join(folder)
		for name: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(name))
		DirAccess.remove_absolute(path)
	print("finds_share_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

## FIX.721: the program is offered once the character is in the game and the session is quiet (SessionGate.auto_wait(),
## FIX.714's test), never before: not over the start panel nor the account menu, nor in a fight; FIX.730: nor before the
## start has settled (MapContext.starting()).
func offer_after_login(folder: String) -> void:
	var link := OfflineLink.new()
	root.add_child(link)
	link.set_process(false)
	var vitals := CharVitals.new()
	root.add_child(vitals)
	var t: Array[float] = [100.0]
	var fight: Array[bool] = [false]
	var contexts := Contexts.new()
	var starting: Array[bool] = [true]
	contexts.map.host_starting = func() -> bool: return starting[0]
	var gate: SessionGate = contexts.session.gate
	var sink: CommandSink = CommandSink.over(link)
	gate.sink_source = func() -> CommandSink: return sink
	gate.room_fight_source = func() -> Variant: return fight[0]
	gate.vitals_source = func() -> CharVitals: return vitals
	gate.answered_source = func() -> bool: return true
	gate.clock = func() -> float: return t[0]
	gate.listen(link)
	var offered := FindsShare.new()
	offered.root = folder
	offered.load_config()
	offered.bind_contexts(contexts)
	offered.offer_waiting = offered.should_offer()
	check(offered.offer_waiting and not offered.offer_when_quiet(), "before any login (the start panel): the offer waits")
	var playing: Dictionary = {"game": "playing", "upstream": "connected", "role": "driving", "quiet": 1, "hidden": 1}
	link.feed([[Protocol.MMAPPER_SESSION_STATE, playing.merged({"game": "menu"}, true)]])
	check(not offered.offer_when_quiet(), "at the account menu: still waiting")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, playing]])
	vitals.vitals = {"hp": 100}
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}], [Protocol.ROOM_CHARS_SET, []]])
	check(not offered.offer_when_quiet(), "just logged in: the room has only just come, still waiting")
	fight[0] = true
	t[0] += 30.0
	check(not offered.offer_when_quiet(), "in a fight: still waiting")
	fight[0] = false
	t[0] += 6.0
	check(not offered.offer_when_quiet() and offered.offer_waiting,
		"in the game and quiet, but the start not settled (the loading card, the shader warm-up): still waiting (FIX.730)")
	starting[0] = false
	check(offered.offer_when_quiet() and not offered.offer_waiting, "in the game, the fight over and quiet: offered")
	check(not offered.offer_when_quiet(), "and only once")
	offered.free()
	vitals.queue_free()
	link.queue_free()
