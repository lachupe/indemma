# tier: fast
extends "res://tests/test_support.gd"

class Wire extends LinkTransport:
	var frames: Array[Array] = []

	func is_open() -> bool:
		return true

	func send(package: String, payload: Variant) -> void:
		frames.append([Engine.get_process_frames(), package, payload])

var failed: bool = false
var budget := FrameBudget.new()
var link := MumeLink.new()
var wire := Wire.new()
var field := LineEdit.new()
var shown := Label.new()
var input_frames: Array[int] = []
var shown_frames: Array[int] = []
var drawn_frames: Array[int] = []

func run() -> void:
	arithmetic()
	budget.log_path = ""
	budget.watch(self)
	var shared_before: FrameBudget = FrameBudget.shared()
	if shared_before != null:
		shared_before.unshare()
	budget.share()
	link.use_transport(wire)
	link.role = "driving"
	root.add_child(link)
	root.add_child(field)
	root.add_child(shown)
	await typed_line_goes_in_its_frame()
	await package_is_shown_by_the_next_drawn_frame()
	budget.unshare()
	budget.unwatch()
	if shared_before != null:
		shared_before.share()
	link.queue_free()
	field.queue_free()
	shown.queue_free()
	await process_frame
	print("input_output_delay_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func arithmetic() -> void:
	var meter := DelayMeter.new()
	check(meter.warning().is_empty() and meter.count(DelayMeter.SEND) == 0 and meter.ms_at(DelayMeter.SEND, 0.95) == 0.0,
		"an empty meter warns of nothing")
	meter.sent(5000, 10)
	check(meter.count(DelayMeter.SEND) == 0, "a send no input made is not a sample")
	for index: int in range(100):
		meter.input(index * 100000, index)
		meter.sent(index * 100000 + (index + 1) * 1000, index)
	check(meter.count(DelayMeter.SEND) == 100 and meter.ms_at(DelayMeter.SEND, 0.5) == 50.0
		and meter.ms_at(DelayMeter.SEND, 0.95) == 95.0 and meter.ms_at(DelayMeter.SEND, 1.0) == 100.0 and meter.late == 0,
		"the median, the 95th and the worst of 1..100 ms: %s" % [meter.summary()])
	check(meter.warning().contains("input to send p95 95.0 ms"), "a 95th over 33 ms is warned of: %s" % meter.warning())
	meter.clear()
	meter.input(1000, 7)
	meter.sent(3000, 7)
	meter.sent(4000, 7)
	check(meter.count(DelayMeter.SEND) == 1 and meter.ms_at(DelayMeter.SEND, 1.0) == 2.0, "one input, one sample: its first send")
	meter.input(1000, 7)
	meter.sent(21000, 8)
	check(meter.count(DelayMeter.SEND) == 2 and meter.late == 1 and meter.warning().contains("1 sends left a frame after their input"),
		"a send in the frame after its input is counted late and warned of: %s" % meter.warning())
	meter.input(1000, 7)
	meter.sent(900000, 40)
	check(meter.count(DelayMeter.SEND) == 2 and meter.skipped == 1,
		"a send many frames after the last input is not that input's, and is counted as skipped")
	meter.input(1000, 50)
	meter.delivering(true)
	meter.sent(2000, 50)
	meter.delivering(false)
	check(meter.count(DelayMeter.SEND) == 2, "a send made while a package is read answers the package, not the input")
	meter.drawn(5000)
	check(meter.count(DelayMeter.SHOW) == 0, "a frame drawn with nothing arrived is no sample")
	meter.arrived(10000)
	meter.arrived(12000)
	meter.drawn(15000)
	meter.drawn(31000)
	check(meter.count(DelayMeter.SHOW) == 1 and meter.ms_at(DelayMeter.SHOW, 1.0) == 5.0,
		"a frame's sample is from its first arrival to its drawing, once")
	meter.arrived(40000)
	meter.waits()
	meter.drawn(45000)
	meter.arrived(60000)
	meter.drawn(62000)
	check(meter.count(DelayMeter.SHOW) == 3 and meter.ms_at(DelayMeter.SHOW, 1.0) == 22.0,
		"packages left waiting for the next frame count from when they arrived")
	meter.arrived(70000)
	meter.unseen()
	meter.drawn(990000)
	check(meter.count(DelayMeter.SHOW) == 3, "nothing is measured while nothing is drawn")
	meter.clear()
	for index: int in range(DelayMeter.WINDOW + 10):
		meter.arrived(index * 1000)
		meter.drawn(index * 1000 + (40000 if index < 10 else 1000))
	check(meter.count(DelayMeter.SHOW) == DelayMeter.WINDOW and meter.ms_at(DelayMeter.SHOW, 1.0) == 1.0,
		"the window rolls: the oldest samples leave")
	var summary: Dictionary = meter.summary()
	check(summary.has("send_p95_ms") and summary.has("show_p95_ms") and summary.has("send_late")
		and summary.has("send_skipped") and int(summary["show_n"]) == DelayMeter.WINDOW,
		"the summary names both paths: %s" % [summary])

func typed_line_goes_in_its_frame() -> void:
	var sink := CommandSink.over(link)
	var engine := CommandEngine.new()
	engine.send = func(text: String) -> void: sink.send(text)
	field.text_submitted.connect(func(text: String) -> void: engine.run_typed(text))
	root.window_input.connect(note_input)
	field.grab_focus()
	field.edit()
	await process_frame
	field.text = "north;look"
	budget.delays.clear()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	Input.parse_input_event(enter)
	check(await await_until(func() -> bool: return not input_frames.is_empty(), 5.0, "the key"), "the key press reached the window")
	await process_frame
	root.window_input.disconnect(note_input)
	var lines: Array[String] = []
	var same_frame: bool = not wire.frames.is_empty()
	for frame: Array in wire.frames:
		lines.append(str((frame[2] as Dictionary).get("text", "")))
		same_frame = same_frame and int(frame[0]) == input_frames[0]
	check_eq(lines, ["north", "look"] as Array[String], "Enter sent the typed line's commands")
	check(same_frame, "each was handed to the transport in the frame of the key press: %s, key in %s" % [wire.frames, input_frames])
	check(budget.delays.count(DelayMeter.SEND) == 1 and budget.delays.late == 0, "and measured once, not late: %s" % [budget.delays.summary()])

func note_input(event: InputEvent) -> void:
	if event is InputEventKey:
		input_frames.append(Engine.get_process_frames())

func package_is_shown_by_the_next_drawn_frame() -> void:
	PackageRouter.of(link).on_terminal(func(text: String, _source: String, _go_ahead: bool) -> void:
		shown.text = text
		shown_frames.append(Engine.get_process_frames()))
	RenderingServer.frame_post_draw.connect(note_drawn)
	await process_frame
	budget.delays.clear()
	drawn_frames.clear()
	var arrived: int = Engine.get_process_frames()
	link.receive("%s %s" % [Protocol.MMAPPER_TERMINAL_OUTPUT, JSON.stringify({"text": "A wolf arrives.", "source": "mud"})])
	check(shown.text == "A wolf arrives." and shown_frames == [arrived], "the text is set in the call that hands the package in")
	if DisplayServer.get_name() == "headless":
		RenderingServer.frame_post_draw.disconnect(note_drawn)
		print("input_output_delay_smoke: headless draws no frame: the drawn frame's checks are skipped")
		return
	check(await await_until(func() -> bool: return not drawn_frames.is_empty(), 5.0, "a drawn frame"), "a frame was drawn")
	RenderingServer.frame_post_draw.disconnect(note_drawn)
	check(drawn_frames[0] == arrived, "the frame the package arrived in is the frame drawn with it: %d, %d" % [arrived, drawn_frames[0]])
	check(budget.delays.count(DelayMeter.SHOW) == 1, "and its delay is measured once: %s" % [budget.delays.summary()])
	await process_frame
	await process_frame
	check(budget.delays.count(DelayMeter.SHOW) == 1, "later frames with no output add nothing")

func note_drawn() -> void:
	drawn_frames.append(Engine.get_process_frames())
