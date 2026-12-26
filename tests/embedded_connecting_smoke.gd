# tier: fast own
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		skip(missing)
		return

	var link := MumeLink.new()
	var transport := CoreTransport.new()
	transport.connect_to_mume = false
	transport.clock = SessionClock.frozen_at(50.0)
	link.use_transport(transport)
	var sink := CommandSink.over(link)
	link.open()
	transport.flush()
	check(transport.has_core() and sink.driving(), "the frontend drives before MUME opens")
	check(sink.send("cancelled"), "the first attempt takes input")
	transport.flush()
	check(transport.written.is_empty(), "nothing leaves while connecting")

	link.open()
	transport.flush()
	check(sink.send("first"), "the next attempt takes input before MUME opens")
	transport.flush()
	check(sink.send("second"), "another early line follows the first")
	transport.flush()
	check(transport.written.is_empty(), "early lines wait for the stream")

	transport.feed_from_mud(PackedByteArray())
	transport.flush()
	check_eq(transport.written.get_string_from_ascii(), "first\r\nsecond\r\n", "opening writes only this attempt's lines, once and in order")
	check(sink.send("third"), "input still works on the open stream")
	transport.flush()
	check_eq(transport.written.get_string_from_ascii(), "first\r\nsecond\r\nthird\r\n", "later input follows without replay")

	sink.release()
	link.free()
	print("embedded_connecting_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
