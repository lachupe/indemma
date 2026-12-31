# tier: fast
extends "res://tests/test_support.gd"

class OfflineShare extends FindsShare:
	var posted: Dictionary = {}
	var uploaded: PackedByteArray = []
	var uploaded_to: String = ""
	var uploaded_as: String = ""

	func _post(_kind: String, _path: String, body: Dictionary, _headers: PackedStringArray) -> void:
		posted = body

	func _request(url: String, headers: PackedStringArray, _method: HTTPClient.Method, bytes: PackedByteArray, _failure: String) -> void:
		uploaded_to = url
		uploaded_as = headers[1]
		uploaded = bytes

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func text_of(packed: PackedByteArray) -> String:
	return packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()

func keep(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func check_telemetry(folder: String) -> String:
	var frame_log: String = folder.path_join("frames.jsonl")
	check(RunTelemetry.packed(frame_log, []).is_empty(), "no frame records, nothing to attach")
	keep(folder.path_join("frames.history.jsonl"), '{"minute":1}\n{"minute":2}\n')
	keep(folder.path_join("frames.1.jsonl"), '{"frame":1}\n')
	keep(frame_log, '{"frame":2,"path":"/players/hidden/indemma/a.glb"}\n{"frame":3,"path":"C:\\\\Users\\\\Hidden One\\\\b.glb"}\n{"frame":4')
	var text: String = text_of(RunTelemetry.packed(frame_log, PackedStringArray(["/players/hidden/", "~/"])))
	check(text == '{"file":"frames.history.jsonl"}\n{"minute":1}\n{"minute":2}\n{"file":"frames.1.jsonl"}\n{"frame":1}\n'
		+ '{"file":"frames.jsonl"}\n{"frame":2,"path":"~/indemma/a.glb"}\n{"frame":3,"path":"C:/Users/~/b.glb"}\n', "whole lines, oldest first, without the player's folders")
	var many: PackedStringArray = []
	var random := RandomNumberGenerator.new()
	random.seed = 1
	for index: int in range(4000):
		many.append('{"frame":%d,"noise":%d}\n' % [index, random.randi()])
	keep(frame_log, "".join(many))
	var small: PackedByteArray = RunTelemetry.packed(frame_log, [], 8192)
	var lines: PackedStringArray = text_of(small).strip_edges().split("\n")
	check(small.size() <= 8192 and lines.size() > 100, "fits the limit")
	check(lines[-1] == many[-1].strip_edges(), "the newest frames stay")
	var broken: int = 0
	for line: String in lines:
		if JSON.parse_string(line) == null:
			broken += 1
	check(broken == 0, "a shortened log starts at a whole line")
	return frame_log

func check_upload(share: OfflineShare, id: String) -> void:
	var waiting: Array[String] = share.telemetry_files()
	check(waiting.size() == 1 and waiting[0].get_file() == id + ".gz64", "frame records wait for their report's answer")
	share.busy = ""
	share.process_frame_work(1000.0)
	check(share.uploaded_to.ends_with("/v1/pictures/" + id) and share.uploaded_as == "content-type: application/gzip", "sent beside their report")
	check('"file":"frames.jsonl"' in text_of(share.uploaded), "the frame records arrive")
	share.took_picture(503)
	check(share.telemetry_files() == waiting, "temporary failure retains frame records")
	share.batch = [waiting[0]]
	share.took_picture(200)
	IoQueue.flush_shared()
	check(share.telemetry_files().is_empty() and not FileAccess.file_exists(waiting[0]), "sent frame records leave")
	share.put(waiting[0], Marshalls.raw_to_base64(share.uploaded))
	IoQueue.flush_shared()
	share.batch = [waiting[0]]
	share.took_picture(415)
	share.busy = ""
	IoQueue.flush_shared()
	check(share.telemetry_files().is_empty() and FileAccess.file_exists(share.root.path_join("rejected").path_join(id + ".gz64")), "refused frame records are not sent again")

func run() -> void:
	var budget := FrameBudget.new()
	var folder: String = test_path("frames")
	DirAccess.make_dir_recursive_absolute(folder)
	budget.log_path = check_telemetry(folder)
	budget.share()
	var share := OfflineShare.new()
	share.root = test_path("report")
	share.offer_on_start = false
	get_root().add_child(share)
	share.set_process(false)
	share.ask_run_report()
	share.report_dialog.hide()
	share.report_dialog.canceled.emit()
	check(share.outbox("reports").is_empty(), "cancel sends nothing")
	share.queue_run_report()
	check(share.outbox("reports").is_empty(), "empty run sends nothing")
	for index: int in range(20):
		budget.close_frame((20 - index) * 10000, 5000)
	budget.run_report.observe({"frame_usec": 999999, "owners": {"private": 3}, "phases": {"private": 7}})
	share.ask_run_report()
	share.report_dialog.confirmed.emit()
	IoQueue.flush_shared()
	await process_frame
	IoQueue.flush_shared()
	var files: Array[String] = share.outbox("reports")
	check(files.size() == 1 and not share.enabled and share.outbox().is_empty(), "only a report is queued")
	if files.size() == 1:
		var record: Dictionary = JsonFile.read(files[0])
		var payload: Dictionary = record["payload"]
		check(payload.summary.frames == 21 and payload.summary.elapsed_usec == 3099999, "whole run")
		check(payload.slowest.size() == 12 and payload.slowest[0].frame_usec == 999999 and payload.slowest[11].frame_usec == 100000, "slowest samples")
		check(payload.has("system") and payload.has("settings") and record.character == "", "anonymous diagnostics")
		check(not JSON.stringify(record).contains("private") and not payload.has("picture"), "no arbitrary fields")
		check(TypedRead.int_of(payload.telemetry, "bytes") > 0 and payload.telemetry.format == "gzip", "the report names its frame records")
		check(JSON.stringify(payload).to_utf8_buffer().size() <= 16384, "Worker limit")
		share.install_id = "1".repeat(32)
		share.token = "local"
		share.put(share.root.path_join("outbox/held.json"), '{"kind":"request","id":"held"}')
		IoQueue.flush_shared()
		share.process_frame_work(1000.0)
		check(share.posted.get("records", []) == [record], "only confirmed report leaves when opted out")
		share.took_records(503, {})
		check(share.outbox("reports") == files, "temporary failure retains report")
		share.process_frame_work(1000.0)
		share.took_records(200, {"accepted": [record.id]})
		check(share.outbox("reports").is_empty(), "acknowledgement settles report")
		check_upload(share, str(record.id))
		share.put(files[0], JSON.stringify(record))
		IoQueue.flush_shared()
		share.process_frame_work(1000.0)
		share.took_records(200, {"rejected": [{"id": record.id, "reason": "too large"}]})
		var named: String = "Performance report %s refused by the project's server: too large." % record.id
		var told: String = "\n".join(share.said)
		check(named in told and not "#createticket" in told, "a refused report is named, not handed back as a ticket")
		IoQueue.flush_shared()
		share.posted = {}
		share.process_frame_work(1000.0)
		check(share.posted.is_empty(), "ordinary outbox stays paused")
	budget.unshare()
	check(FrameBudget.new().run_report.count == 0, "fresh run")
	share.free()
	print("run_report_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
