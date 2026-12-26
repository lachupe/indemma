# tier: fast own
extends "res://tests/test_support.gd"

const Guard = preload("res://tests/core_guard_smoke.gd")

var failed: bool = false

func run() -> void:
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		skip(missing)
		return
	var worker := LinkThread.new(SessionClock.frozen_at(50.0))
	var errors := Guard.Errors.new()
	open_stream(worker, 1)
	send_line(worker, "before")
	worker.ask(LinkThread.Ask.CALL, [&"simulate_fault", ["original"], []])
	send_line(worker, "blocked")
	worker.ask(LinkThread.Ask.CALL, [&"simulate_fault", ["secondary"], []])
	OS.add_logger(errors)
	worker.start()
	worker.flush()
	OS.remove_logger(errors)
	var closed: Array[String] = []
	var written: String = collect(worker, 1, closed)
	check_eq(written, "before\r\n", "only the command before the fault reached the stream")
	check(closed.size() == 1 and closed[0].contains("simulate_fault: original"), "closed once with the first reason %s" % [closed])
	check(errors.said.size() == 1 and errors.said[0].contains("original"), "reported only the first fault %s" % [errors.said])
	closed.clear()
	open_stream(worker, 2)
	send_line(worker, "after")
	worker.flush()
	check_eq(collect(worker, 2, closed), "after\r\n", "reconnect accepts fresh commands without replay")
	check(closed.is_empty(), "new stream stays open")
	worker.stop()
	print("core_fault_recovery_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func open_stream(worker: LinkThread, generation: int) -> void:
	worker.ask(LinkThread.Ask.OPEN, [generation, "", 0, false, null, false])
	worker.ask(LinkThread.Ask.SEND, [Protocol.CORE_HELLO, JSON.stringify({"client": "Indemma"})])
	worker.ask(LinkThread.Ask.SEND, [Protocol.CORE_SUPPORTS_SET, JSON.stringify([
		Protocol.SUBSCRIBE_MMAPPER_SESSION, Protocol.SUBSCRIBE_MMAPPER_INPUT, Protocol.SUBSCRIBE_MMAPPER_TERMINAL])])
	worker.ask(LinkThread.Ask.FEED, [PackedByteArray()])

func send_line(worker: LinkThread, line: String) -> void:
	worker.ask(LinkThread.Ask.SEND, [Protocol.MMAPPER_INPUT_COMMAND, JSON.stringify({"text": line})])

func collect(worker: LinkThread, generation: int, closed: Array[String]) -> String:
	var written := PackedByteArray()
	for event: Array in worker.take(generation, false):
		match int(event[0]):
			LinkThread.Told.WRITTEN:
				written.append_array(event[2] as PackedByteArray)
			LinkThread.Told.CLOSED:
				closed.append(str(event[2]))
	return written.get_string_from_utf8()
