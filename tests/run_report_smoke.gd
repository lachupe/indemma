# tier: fast
extends "res://tests/test_support.gd"

class OfflineShare extends FindsShare:
	var posted: Dictionary = {}

	func _post(_kind: String, _path: String, body: Dictionary, _headers: PackedStringArray) -> void:
		posted = body

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var budget := FrameBudget.new()
	budget.log_path = ""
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
	var files: Array[String] = share.outbox("reports")
	check(files.size() == 1 and not share.enabled and share.outbox().is_empty(), "only a report is queued")
	if files.size() == 1:
		var record: Dictionary = JsonFile.read(files[0])
		var payload: Dictionary = record["payload"]
		check(payload.summary.frames == 21 and payload.summary.elapsed_usec == 3099999, "whole run")
		check(payload.slowest.size() == 12 and payload.slowest[0].frame_usec == 999999 and payload.slowest[11].frame_usec == 100000, "slowest samples")
		check(payload.has("system") and payload.has("settings") and record.character == "", "anonymous diagnostics")
		check(not JSON.stringify(record).contains("private") and not payload.has("picture"), "no arbitrary fields")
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
		share.put(files[0], JSON.stringify(record))
		IoQueue.flush_shared()
		share.process_frame_work(1000.0)
		share.took_records(200, {"rejected": [{"id": record.id, "reason": "too large"}]})
		var named: String = "Performance report %s refused by the project's server: too large." % record.id
		check(share.said.any(func(line: String) -> bool: return named in line) and not "#createticket" in "\n".join(share.said), "a refused report is named, not handed back as a ticket")
		IoQueue.flush_shared()
		share.posted = {}
		share.process_frame_work(1000.0)
		check(share.posted.is_empty(), "ordinary outbox stays paused")
	budget.unshare()
	check(FrameBudget.new().run_report.count == 0, "fresh run")
	share.free()
	print("run_report_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
