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

func only(parts: Array[String]) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = DataProgramDialog.all_of(false)
	for part: String in parts:
		out[part] = true
	return out

func kinds(share: FindsShare) -> PackedStringArray:
	var out: PackedStringArray = []
	for path: String in share.outbox():
		out.append(str(JsonFile.read(path)["kind"]))
	out.sort()
	return out

func part_taken_back(share: FindsShare, one: Dictionary) -> void:
	share.queue_request(one)
	share.queue_update("mobs", "an orc", {"text": "x"}, "")
	check(kinds(share) == PackedStringArray(["request", "update"]), "everything shared: a ticket and a find wait")
	share.shares[FindsShare.MOBS] = false
	check(share.shared_batch().size() == 1, "only the kinds shared go out")
	share.set_shares(only([FindsShare.TICKETS]))
	check(kinds(share) == PackedStringArray(["request"]), "finds taken back: the waiting find is deleted, the ticket still goes")
	share.queue_request(one)
	share.set_shares(DataProgramDialog.all_of(true))
	share.queue_update("mobs", "an orc", {"text": "x"}, "")
	share.set_shares(only([FindsShare.MOBS]))
	check(kinds(share) == PackedStringArray(["update"]) and share.contact.is_empty(), "tickets taken back: the ticket and the contact are deleted, the find still goes")
	share.set_shares(only([FindsShare.LOOK]))
	check(share.outbox().is_empty() and share.enabled, "the avatar alone: nothing waits, the program is still on")
	share.send_next()
	check(share.busy.is_empty() and share.batch.is_empty(), "the avatar alone: a round of the sender sends nothing and is no error")
	share.set_shares(DataProgramDialog.all_of(true))
	share.queue_update("mobs", "an orc", {"sources": {"seen": [{"rooms": ["mume:1"], "flags": ["hidden"]}]}}, "")
	share.queue_update("mobs", "a man", {"sources": {"examined": [{"description": "A man.\nA man is in an excellent condition."}]}}, "")
	share.queue_update("mobs", "a cat", {"sources": {"examined": [{"description": "A cat.", "equipment": []}]}}, "")
	share.queue_update("mobs", "a dog", {"model": {"archetype": "dog", "by": "hand"}, "sources": {"seen": [{"rooms": ["mume:1"]}],
		"examined": [{"description": "A dog.\nA dog is in an excellent condition.", "looked_at": 1}]}}, "")
	share.drop_unshared()
	var sent: Dictionary = {}
	for path: String in share.shared_batch():
		var payload: Dictionary = FindsShare.current(JsonFile.read(path))["payload"]
		sent[payload["key"]] = payload["entry"]
	check(sent.keys().size() == 3 and sent.has("a cat") and not sent.has("an orc") and share.outbox().size() == 3,
		"FIX.2400: a queued old-shape update with nothing lasting is dropped: %s" % [sent.keys()])
	check(sent.get("a man") == {"sources": {"examined": [{"description": "A man.", "equipment": []}]}}
		and sent.get("a dog") == {"sources": {"examined": [{"description": "A dog.", "equipment": []}]}, "model": {"archetype": "dog", "by": "hand"}},
		"one with a good examine or a hand's model goes in the new shape: %s" % [sent])
	share.leave(PackedStringArray(share.outbox()), {})

const STORED: Array[Array] = [["rooms", "mume:1", FindsShare.ROOMS], ["exits", "mume:1/north", FindsShare.EXITS], ["items", "engraved broadsword", FindsShare.ITEMS],
	["mobs", "an orc", FindsShare.MOBS], ["items", "line:a well is here", FindsShare.OBJECTS]]

func each_kind_alone(share: FindsShare) -> void:
	for sent: Array in STORED:
		share.set_shares(DataProgramDialog.all_of(true))
		for row: Array in STORED:
			share.queue_update(str(row[0]), str(row[1]), {"description": "x " + str(sent[2])}, "")
		check(share.outbox().size() == STORED.size(), "every kind sent: one record each")
		var part: String = sent[2]
		share.set_shares(only([part]))
		var left: Array[String] = share.outbox()
		check(left.size() == 1 and str(JsonFile.read(left[0])["payload"]["key"]) == str(sent[1]), "%s alone: only its record stays" % part)
		for row: Array in STORED:
			check(share.queue_update(str(row[0]), str(row[1]), {"description": "y " + part}, "") == (row == sent), "%s alone: %s %s" % [part, row[0], row[1]])
		share.leave(PackedStringArray(share.outbox()), {})
	check(not share.queue_update("maps", "x", {"text": "x"}, ""), "a store no switch names is never sent")
	share.set_shares(DataProgramDialog.all_of(true))

func examine_switches(root_folder: String) -> void:
	var share := FindsShare.new()
	share.root = root_folder
	share.collector = Collector.new(SessionReaders.bare_classifier())
	share.consent_changed.connect(func() -> void: share.collector.set_allowed(share.shares))
	share.collector.set_allowed(share.shares)
	var table: ShareTable = share.dialog.table
	share.open_program()
	check(table.looks.keys() == Array(Collector.KINDS) and table.sends.keys() == FindsShare.FINDS, "Send for five kinds, Examine for three")
	check(not table.looks[FindsShare.MOBS].button_pressed, "Examine starts off while Send starts on")
	table.sends[FindsShare.MOBS].button_pressed = false
	check(table.looks[FindsShare.MOBS].disabled, "no Examine without Send")
	share.dialog.everything_button.pressed.emit()
	check(share.shares == DataProgramDialog.all_of(true) and not share.collector.active(), "Share everything sends every kind and examines none")
	share.open_program()
	table.looks[FindsShare.MOBS].button_pressed = true
	share.dialog.confirmed.emit()
	check(share.collector.kind_on("mobs") and not share.collector.kind_on("items") and not share.collector.kind_on("objects"), "Examine creatures ticked: creatures alone")
	share.switch_part(FindsShare.MOBS)
	check(not share.shares[FindsShare.MOBS] and share.shares[FindsShare.ITEMS] and not share.collector.active(), "a kind no longer sent is no longer examined")
	share.switch_part(FindsShare.MOBS)
	check(not share.collector.active(), "sent again, it waits for its own tick")
	share.switch_examine(FindsShare.MOBS)
	check(table.sends[FindsShare.MOBS].button_pressed and table.looks[FindsShare.MOBS].button_pressed, "the page follows a switch elsewhere")
	share.switch_part(FindsShare.MOBS)
	share.open_program()
	check(not table.looks[FindsShare.MOBS].button_pressed and table.looks[FindsShare.MOBS].disabled, "and the page shows both off")
	share.set_shares(DataProgramDialog.all_of(true))
	share.collector.set_kinds({"items": true, "mobs": true})
	share.collector.set_mode(Collector.DISABLED)
	share.switch_part(FindsShare.MOBS)
	share.collector.set_mode(Collector.CAREFUL)
	share.switch_part(FindsShare.MOBS)
	check(share.collector.kind_on("items") and not share.collector.kind_on("mobs"), "Send taken back while paused clears its Examine too")
	share.open_program()
	share.dialog.nothing_button.pressed.emit()
	check(share.collector.mode == Collector.DISABLED, "Share nothing turns the examining off")
	share.switch_part(FindsShare.MOBS)
	check(not share.enabled, "a first switch goes through the page, never around it")
	share.collector.free()
	share.free()

func run() -> void:
	var root: String = OS.get_user_data_dir().path_join("finds_share_smoke_%d" % Time.get_ticks_usec())
	var share := FindsShare.new()
	share.root = root
	share.load_config()
	# The picture with a request (FEAT.363) is request_picture_smoke's: here requests go without one, at once.
	share.set_picture_mode(FindsShare.PICTURE_NEVER)
	var first: String = "1".repeat(32)
	var second: String = "2".repeat(32)
	check(share.should_offer() and not share.offer_on_start and FindsShare.scripted(), "a fresh install is offered the program, never in a headless run or under a --script main loop")
	offer_after_login(root + "-offer")
	var waiting: Dictionary = share.queue_request(request(first))
	check(share.outbox().is_empty() and share.held.size() == 1 and str(waiting["message"]).contains("tick"),
		"without tickets shared a request is held, nothing is queued, and the player is asked")
	check(share.dialog.chosen() == DataProgramDialog.default_shares() and share.dialog.contact.editable,
		"first offer defaults Send, tickets, and avatar/profile ON")
	check(share.dialog.table.examined() == {"items": false, "mobs": false, "objects": false},
		"first offer defaults auto-examine OFF")
	share.dialog.pane.select_topic(FindsShare.LOOK)
	check(share.dialog.pane.explanation_body.text == DataProgramDialog.LOOK_WORDS,
		"selecting a topic updates the right-hand explanation pane")
	share.dialog.contact.text = "typed, then Not now"
	share.dialog.canceled.emit()
	check(share.contact.is_empty(), "Not now keeps no contact")
	check(share.held.is_empty() and share.outbox().is_empty() and share.asked and not share.should_offer(),
		"Not now: nothing is sent, the held request is dropped, the banner is not offered again")
	var later := FindsShare.new()
	later.root = root
	later.load_config()
	check(later.asked and not later.should_offer(), "the banner's answer is kept over a restart")
	later.free()
	share.queue_request(request(first))
	share.open_program()
	check(share.dialog.chosen() == DataProgramDialog.all_of(false) and not share.dialog.contact.editable, "a new player's choices start off")
	share.dialog.ticks[FindsShare.TICKETS].button_pressed = true
	check(share.dialog.contact.editable, "the contact goes with tickets")
	share.dialog.contact.text = " frodo@shire.example "
	share.dialog.confirmed.emit()
	check(share.shares == only([FindsShare.TICKETS]) and share.held.is_empty() and share.outbox().size() == 1, "tickets alone ticked: only they are shared, and the held request goes")
	check(not share.queue_update("mobs", "an orc", {"text": "x"}, "") and share.outbox().size() == 1, "and what play discovers is not queued")
	var reachable: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(share.outbox()[0]))
	check_eq(str(reachable["payload"]["contact"]), "frodo@shire.example", "the contact given goes with the request that waited for it")
	share.open_program()
	check_eq(share.dialog.contact.text, "frodo@shire.example", "the form shows the contact it keeps")
	share.dialog.contact.text = "Frodo"
	share.dialog.confirmed.emit()
	var kept := FindsShare.new()
	kept.root = root
	kept.load_config()
	check(kept.shares == only([FindsShare.TICKETS]) and kept.contact == "Frodo", "the choices and the changed contact are kept over a restart")
	kept.free()
	share.open_program()
	check(share.dialog.chosen() == only([FindsShare.TICKETS]), "the page shows what is shared now")
	var consents: Array[bool] = []
	share.consent_changed.connect(func() -> void: consents.append(share.enabled))
	share.dialog.nothing_button.pressed.emit()
	check(not share.enabled and share.contact.is_empty(), "Share nothing turns sharing off and forgets the contact")
	check(share.outbox().is_empty(), "Share nothing deletes what waited to be sent: %s" % str(share.outbox()))
	share.set_shares(DataProgramDialog.all_of(true))
	check(consents == ([false, true] as Array[bool]), "each choice says so to the capture and the auto-examine: %s" % str(consents))
	share.queue_update("items", "line:somebody is here (linkless)", {"description": "Tall."}, "")
	share.queue_update("items", "line:a well is here", {"description": "Deep."}, "")
	share.set_shares(DataProgramDialog.all_of(true))
	var left: PackedStringArray = []
	for path: String in share.outbox():
		left.append(FileAccess.get_file_as_string(path))
	check(left.size() == 1 and left[0].contains("a well is here"), "an older client's record of another player is deleted, not sent: %s" % str(left))
	share.leave(PackedStringArray(share.outbox()), {})
	part_taken_back(share, request("3".repeat(32)))
	each_kind_alone(share)
	examine_switches(root + "-examine")
	var agreed := FileAccess.get_file_as_string(root.path_join("install.cfg"))
	var older := FindsShare.new()
	older.root = root + "-older"
	DirAccess.make_dir_recursive_absolute(older.root)
	var written := FileAccess.open(older.root.path_join("install.cfg"), FileAccess.WRITE)
	written.store_string(agreed.replace("terms=%d" % FindsShare.TERMS, "terms=1"))
	written.close()
	older.load_config()
	check(agreed.contains("terms=%d" % FindsShare.TERMS) and not older.enabled and older.should_offer(), "who agreed to older words is out, and is asked again")
	older.free()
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
	check(share.said[-1].contains("limit") and not share.said[-1].contains("busy") and share.said[-1].contains("2 map request(s)"),
		"FEAT.464: the log says why (a limit) and what waits: %s" % share.said[-1])
	var told: int = share.said.size()
	share.batch = share.outbox()
	share.took_records(429, {"accepted": [], "duplicate": [], "rejected": []})
	check_eq(share.said.size(), told, "the same reason again is not said twice")
	share.took_answer(HTTPRequest.RESULT_CANT_RESOLVE, 0, PackedStringArray(), PackedByteArray())
	check(share.said.size() == told + 1 and share.said[-1].contains("address cannot be found"),
		"another reason is said: %s" % share.said[-1])

	share.batch = share.outbox()
	share.batch_requests.assign([first, second])
	share.took_records(200, {"accepted": [first], "duplicate": [], "rejected": [{"id": second, "reason": "too many links"}]})
	check(share.outbox().is_empty(), "taken and refused records leave the outbox")
	check(share.said[-1] == "the Indemma project answers again: 1 map request(s) sent.",
		"after failures a send that goes through says how many went: %s" % share.said[-1])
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
	answers(root + "-answers")
	reports_first(test_path("reports_first"))

	for folder: String in ["outbox", "rejected", ""]:
		var path: String = root.path_join(folder)
		for name: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(name))
		DirAccess.remove_absolute(path)
	print("finds_share_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func send_shared(share: FindsShare, code: int, takes_requests: bool, takes_updates: bool) -> void:
	share.batch = share.shared_batch()
	share.batch_requests.clear()
	var accepted: Array[String] = []
	var rejected: Array[Dictionary] = []
	for path: String in share.batch:
		var id: String = path.get_file().get_basename()
		var is_request: bool = str(JsonFile.read(path)["kind"]) == "request"
		if is_request:
			share.batch_requests.append(id)
		if takes_requests if is_request else takes_updates:
			accepted.append(id)
		else:
			rejected.append({"id": id, "reason": "rate limit", "retry": true})
	share.took_records(code, {"accepted": accepted, "duplicate": [], "rejected": rejected})

func batch_kinds(share: FindsShare) -> PackedStringArray:
	var out: PackedStringArray = []
	for path: String in share.shared_batch():
		out.append(str(JsonFile.read(path)["kind"]))
	return out

func pass_time(share: FindsShare, seconds: float) -> void:
	share.busy = "records"
	share.process_frame_work(seconds)
	share.busy = ""

## FIX.2345: the player's reports go before the learned finds, and a limit on the finds does not hold them back.
func reports_first(folder: String) -> void:
	var share := FindsShare.new()
	share.root = folder
	share.shares = DataProgramDialog.all_of(true)
	share.set_picture_mode(FindsShare.PICTURE_NEVER)
	share.install_id = "e".repeat(32)
	share.token = "t"
	for number: int in FindsShare.BATCH + 5:
		share.queue_update("mobs", "orc %d" % number, {"text": "x"}, "")
	share.queue_request(request("f".repeat(32)))
	share.queue_request(request("e".repeat(32)))
	var first: PackedStringArray = batch_kinds(share)
	check(first.size() == FindsShare.BATCH and first.slice(0, 3) == PackedStringArray(["request", "request", "update"]),
		"reports go first in a batch: %s" % str(first.slice(0, 3)))

	send_shared(share, 429, true, false)
	check(share.waiting_counts() == Vector2i(0, FindsShare.BATCH + 5), "the reports were taken, the finds wait")
	check(share.shared_batch().is_empty() and share.wait >= FindsShare.BACKOFF[0], "the refused finds are held back for a while")
	check(share.said[-1].contains("limit") and share.said[-1].contains("Your reports waiting: 0") and not share.said[-1].contains("busy"),
		"it says a limit was reached and that no report waits: %s" % share.said[-1])
	share.queue_request(request("d".repeat(32)))
	check(share.wait <= FindsShare.SOON and batch_kinds(share) == PackedStringArray(["request"]),
		"a new report is sent soon, without the held finds: %s" % str(batch_kinds(share)))

	send_shared(share, 429, false, false)
	check(share.wait == FindsShare.BACKOFF[0] and share.said[-1].contains("limit") and share.said[-1].contains("1 map request(s)"),
		"a server that refuses the report too: it waits and says so: %s" % share.said[-1])
	send_shared(share, 200, true, true)
	pass_time(share, FindsShare.BACKOFF[-1])
	check(share.wait <= FindsShare.SOON and share.shared_batch().size() == FindsShare.BATCH, "the finds are tried again after their wait")

	send_shared(share, 429, true, false)
	check_eq(share.wait, FindsShare.BACKOFF[1], "finds refused again wait longer")
	pass_time(share, FindsShare.BACKOFF[1])
	send_shared(share, 200, true, true)
	share.queue_update("mobs", "a late orc", {"text": "x"}, "")
	send_shared(share, 429, true, false)
	check_eq(share.wait, FindsShare.BACKOFF[0], "after finds were taken the wait starts short again")
	share.free()

## Engine errors (not script errors, not a failed check) printed while it listens: JSON.parse_string()'s
## "Parse JSON failed" and the like.
class EngineErrors extends Logger:
	var lines: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if not rationale.begins_with("FAIL: ") and not code.begins_with("FAIL: "):
			lines.append("%s %s" % [code, rationale])

## FIX.822 (ADR 0223): every kind of answer the Worker, a proxy or Cloudflare gives goes through took_answer(), the one
## reader: none prints an engine error, each leaves the right state (what leaves the outbox, what waits, what is said).
func answers(folder: String) -> void:
	var share := FindsShare.new()
	share.root = folder
	share.shares = DataProgramDialog.all_of(true)
	share.install_id = "e".repeat(32)
	share.token = "t"
	var json: PackedStringArray = ["Content-Type: application/json"]
	var html: PackedStringArray = ["content-type: text/html; charset=UTF-8"]
	var a: String = "a".repeat(32)
	var b: String = "b".repeat(32)
	for id: String in [a, b]:
		share.queue_update("mobs", "an orc " + id, {"text": id}, "")
	var errors := EngineErrors.new()
	OS.add_logger(errors)
	var ids: Array[String] = []
	for path: String in share.outbox():
		ids.append(path.get_file().get_basename())

	# A proxy's HTML page (Cloudflare's own error page when the Worker threw: the user's "Parse JSON failed").
	records_answer(share, 502, html, "<!DOCTYPE html><html><head><title>Error 1101</title></head></html>")
	check(share.outbox().size() == 2 and share.said[-1].contains("unreadable (HTTP 502, text/html)")
		and share.wait == FindsShare.BACKOFF[0], "an HTML page: the records wait, the log says it plainly: %s" % share.said[-1])
	share.queue_update("mobs", "a troll", {"text": "new"}, "")
	check(share.wait == FindsShare.BACKOFF[0], "a new record does not cut the back-off short (it was 5 s each time)")
	for path: String in share.outbox():
		if path.get_file().get_basename() not in ids:
			DirAccess.remove_absolute(path)
	# The Worker's own error, JSON (a throw is now answered so).
	records_answer(share, 500, json, '{"ok":false,"error":"the server had an error"}')
	check(share.outbox().size() == 2 and share.said[-1].contains("had an error (HTTP 500)"), "an error in JSON: %s" % share.said[-1])
	# JSON words under another type, and a JSON type over words that are not JSON.
	records_answer(share, 200, ["Content-Type: text/plain"], '{"accepted":["%s"]}' % ids[0])
	check(share.outbox().size() == 2 and share.said[-1].contains("unreadable (HTTP 200, text/plain)"), "a wrong content type: %s" % share.said[-1])
	records_answer(share, 200, json, "{\"accepted\": [")
	check(share.outbox().size() == 2 and share.said[-1].contains("unreadable (HTTP 200, application/json)"), "broken JSON: %s" % share.said[-1])
	share.batch = share.outbox()
	share.busy = "records"
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 200, json, PackedByteArray([0xff, 0xfe, 0x7b, 0x80, 0x7d]))
	check(share.outbox().size() == 2, "bytes that are not UTF-8 under a JSON type: nothing taken")
	records_answer(share, 200, json, '["%s"]' % ids[0])
	check(share.outbox().size() == 2, "a JSON list, not an object: nothing taken")
	# AUDIT C1: fields of the wrong type are no script error, and a 200 naming none of the records is no "send at once".
	records_answer(share, 200, json, '{"ok":true,"accepted":{"x":1},"duplicate":"no","rejected":7}')
	check(share.outbox().size() == 2 and share.said[-1].contains("no word on the records sent") and share.wait >= FindsShare.BACKOFF[0],
		"fields of the wrong type: the batch waits with a back-off, never re-sent at once: %s" % share.said[-1])
	records_answer(share, 200, json, '{"accepted":["%s"],"duplicate":["%s"]}' % ids)
	check(share.outbox().size() == 2 and share.said[-1].contains("not ok") and share.wait >= FindsShare.BACKOFF[0],
		"a 2xx answer that does not say ok takes nothing: %s" % share.said[-1])
	# Success, JSON.
	records_answer(share, 200, json, '{"ok":true,"accepted":["%s"],"duplicate":["%s"],"rejected":[]}' % ids)
	check(share.outbox().is_empty() and share.said[-1] == "the Indemma project answers again: 2 find(s) sent.",
		"a JSON success empties the outbox and says how many went: %s" % share.said[-1])

	# A picture's answer: an empty body is no engine error and the picture waits.
	var picture: String = folder.path_join("outbox").path_join(a + FindsShare.PICTURE_SUFFIX)
	AtomicFile.write_text(picture, Marshalls.raw_to_base64("RIFF....WEBP".to_utf8_buffer()))
	share.batch = [picture]
	share.busy = "picture"
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
	check(FileAccess.file_exists(picture) and share.batch.is_empty() and share.wait == FindsShare.BACKOFF[0],
		"an empty answer to a picture: it waits, with a back-off")
	check(FindsShare.read_answer(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray()).get("problem", "") ==
		"the project's server answered with nothing (HTTP 200)", "an empty answer is named")
	share.batch = [picture]
	share.busy = "picture"
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 404, html, "<html>Not Found</html>".to_utf8_buffer())
	check(FileAccess.file_exists(picture), "a proxy's 404 page does not drop the picture (only the Worker's JSON 404 does)")
	share.batch = [picture]
	share.busy = "picture"
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 200, json, '{"ok":true,"bytes":12}'.to_utf8_buffer())
	check(not FileAccess.file_exists(picture), "the Worker's JSON 200: the picture leaves the outbox")

	# Registration: an answer without an install id is not taken.
	share.install_id = ""
	share.token = ""
	share.busy = "register"
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 200, json, '{"ok":true}'.to_utf8_buffer())
	check(share.install_id.is_empty() and share.wait > FindsShare.SOON, "a registration with no id is not taken, and waits")
	share.busy = "register"
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 200, json, ('{"ok":true,"install_id":"%s","token":"%s"}' % [b, "c".repeat(64)]).to_utf8_buffer())
	check(share.install_id == b and share.token == "c".repeat(64), "a registration in JSON is taken")
	check_eq(FindsShare.content_type(PackedStringArray(["X-A: 1", "CONTENT-TYPE:  Application/JSON ; charset=utf-8"])), "application/json",
		"the content type is read whatever its case and parameters")

	OS.remove_logger(errors)
	check(errors.lines.is_empty(), "no answer printed an engine error: %s" % "; ".join(errors.lines))
	check(FindsShare.utf8_valid("Dúnadan ✓ 𝄞".to_utf8_buffer()) and not FindsShare.utf8_valid(PackedByteArray([0xe2, 0x82]))
		and not FindsShare.utf8_valid(PackedByteArray([0xc0, 0xaf])) and not FindsShare.utf8_valid(PackedByteArray([0xed, 0xa0, 0x80])),
		"UTF-8 is checked before it is decoded: whole characters pass, a cut one, an overlong one and a surrogate do not")
	share.free()
	for name: String in ["outbox", "rejected", ""]:
		var path: String = folder.path_join(name)
		if not DirAccess.dir_exists_absolute(path):
			continue
		for file: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(file))
		DirAccess.remove_absolute(path)

## One answer to the outbox's batch of records, through the one reader.
func records_answer(share: FindsShare, code: int, headers: PackedStringArray, body: String) -> void:
	share.batch = share.outbox()
	share.busy = "records"
	share.took_answer(HTTPRequest.RESULT_SUCCESS, code, headers, body.to_utf8_buffer())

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
