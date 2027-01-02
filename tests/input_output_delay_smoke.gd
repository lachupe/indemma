# tier: fast
extends "res://tests/test_support.gd"

class Wire extends LinkTransport:
	var frames: Array[Array] = []

	func is_open() -> bool:
		return true

	func send(package: String, payload: Variant) -> bool:
		frames.append([Engine.get_process_frames(), package, payload])
		return true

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
	play_windows()
	budget.log_path = ""
	budget.watch(self)
	var shared_before: FrameBudget = FrameBudget.shared()
	if shared_before != null:
		shared_before.unshare()
	budget.share()
	a_look_that_could_hold_the_frame_is_left_out(budget.delays)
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
	check(meter.warning().contains("button to wire p95 95.0 ms"), "a 95th over 33 ms is warned of: %s" % meter.warning())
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

	both_ends()

func both_ends() -> void:
	var meter := DelayMeter.new()
	meter.looked(1000, 0)
	meter.input(41000, 5)
	check(meter.leaving(5) == 1000, "a press counts from the last time the game looked, so the wait for the look is in it")
	meter.sent(43000, 5)
	check(meter.count(DelayMeter.SEND) == 0 and meter.take_recent()["handle_us"] == 2000,
		"a transport that tells when the bytes left is waited for, and the handling is told apart")
	check(meter.leaving(5) == -1, "one press, one sample: the line's second command opens none")
	meter.input(50000, 6)
	meter.delivering(true)
	check(meter.leaving(6) == -1, "an answer to a package is no press")
	meter.delivering(false)
	check(meter.leaving(9) == -1, "nor is a send many frames later")
	meter.clear()
	meter.looked(1000, 0)
	meter.input(41000, 5)
	meter.sent(43000, 5)
	check(meter.ms_at(DelayMeter.SEND, 1.0) == 42.0, "a transport that sends in the call is timed from the last look to the call's end")
	meter.clear()
	meter.looked(1000, 0)
	meter.looked_again(40000)
	meter.input(41000, 5)
	meter.sent(43000, 5)
	check(meter.ms_at(DelayMeter.SEND, 1.0) == 3.0, "a later look in the same frame shortens the wait counted")
	meter.clear()
	meter.arrived(100000)
	meter.arrived(130000, true)
	meter.delivering(true)
	meter.received_text(5, 170000)
	meter.delivering(false)
	meter.drawn(200000)
	check(meter.ms_at(DelayMeter.SHOW, 1.0) == 100.0 and meter.ms_at(DelayMeter.ROOM, 1.0) == 70.0
		and meter.ms_at(DelayMeter.TEXT, 1.0) == 70.0, "each is timed from the read that brought it: %s" % [meter.summary()])

func play_windows() -> void:
	var probe := FrameBudget.new()
	probe.log_path = "user://play-delay-%d.jsonl" % OS.get_process_id()
	probe.play_source = func() -> Dictionary: return {"online": true, "enemy_here": ActionFacts.UNSAID}
	probe.sample_play(0, -1, 2000, 9000)
	var measured := probe.delays
	measured.drained(500)
	measured.input(1000, 10)
	measured.sent(2300, 10)
	measured.arrived(3000)
	measured.delivering(true)
	measured.received_text(12, 3400)
	measured.delivering(false)
	measured.waits()
	measured.drawn(4000)
	measured.drained(45000)
	measured.drawn(50000)
	probe.sample_play(500000, 44000, 17500, 7500)
	probe.sample_play(1000000, 1000, 3000, 12000)
	var sample: Dictionary = probe.recent_play
	check(sample["send_us"] == 1300 and sample["show_us"] == 47000 and sample["poll_gap_us"] == 44500,
		"a backed up read spans both draws and a long poll gap survives the following short frame")
	check(sample["stream_us"] == 17500 and sample["budget_us"] == 7500 and sample["held_us"] == 44000,
		"the heaviest streaming frame keeps its own allowance")
	check(sample["packages"] == 1 and sample["output_chars"] == 12 and sample["text_us"] == 1000 and sample["backlogs"] == 1
		and sample["enemy_here"] == ActionFacts.UNSAID,
		"the release sample keeps text timing separate and leaves unknown threats unknown")
	check(FrameStats.play_tip(sample).contains("47.0") and FrameStats.play_tip(sample).contains("44.5"),
		"the explanation converts microseconds to milliseconds")
	var told: String = FrameStats.explanation(PackedFloat32Array(), sample, "the delays")
	check(told.contains("the delays") and told.find("the delays") < told.find("Peak ms"), "the delays stand before the last second's peaks: %s" % told)
	measured.received_text(1, 1950000)
	probe.sample_play(2000000, -1, 0, 12000)
	probe.flush()
	var lines: PackedStringArray = FileAccess.get_file_as_string(probe.log_path).split("\n", false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(probe.log_path))
	check(lines.size() == 2 and TypedRead.flag(TypedRead.dict_of(JSON.parse_string(lines[0])), "play"),
		"online intervals reach the frame log with a distinct record type")
	var idle: Dictionary = probe.recent_play
	check(idle["send_us"] == -1 and idle["show_us"] == -1 and idle["packages"] == 0 and idle["backlogs"] == 0
		and FrameStats.play_tip(idle).contains("—") and measured.count(DelayMeter.SHOW) == 2,
		"a quiet second has no invented latency and taking it preserves the longer series")

	rolling_figures()
	check(KeyLook.may_look("X11") and not KeyLook.may_look("Wayland") and not KeyLook.may_look("Windows") and not KeyLook.may_look("macOS"),
		"keys are looked for again only where a look can never hold the frame")

	measured.drawn(2040000)
	check(measured.take_recent()["text_us"] == 90000, "sampling preserves undrawn text across the interval boundary")
	measured.terminal_output("private text", "mud", true)
	measured.unseen()
	measured.drawn(3000000)
	var hidden: Dictionary = measured.take_recent()
	check(hidden["text_us"] == -1 and hidden["output_chars"] == 12 and not str(hidden).contains("private text"),
		"an unseen frame has no text timing and the sample contains only counts and timings")

func a_look_that_could_hold_the_frame_is_left_out(meter: DelayMeter) -> void:
	var drawn_by: String = DisplayServer.get_name()
	if KeyLook.may_look(drawn_by):
		return
	meter.looked_again(1)
	KeyLook.look()
	meter.input(5, 0)
	check(DelayMeter.of_frame() == meter and meter.leaving(0) == 1, "on %s a look does nothing" % drawn_by)
	meter.clear()

func rolling_figures() -> void:
	var meter := DelayMeter.new()
	check(DelayField.section(meter, 0).count("none yet") == 4, "the section says when nothing was measured: %s" % DelayField.section(meter, 0))
	meter.add(DelayMeter.SEND, 1000000, 0)
	var began: int = DelayMeter.ROLLING_USEC
	for ms: int in range(1, 101):
		meter.add(DelayMeter.SEND, ms * 1000, began + ms)
	meter.take_recent()
	var now: int = began + 200
	var recent: DelayMeter.Figures = meter.recent(DelayMeter.SEND, now)
	check(recent.count == 100 and is_equal_approx(recent.mean, 50.5) and recent.p50 == 50.0 and recent.p95 == 95.0 and recent.p99 == 99.0,
		"the rolling window holds the last minute alone: %s" % DelayField.figures_line(recent))
	check(meter.kept(DelayMeter.SEND).count == 101, "the kept samples hold the older one too")
	check(meter.recent(DelayMeter.SEND, now + DelayMeter.ROLLING_USEC).count == 0, "a quiet minute empties the rolling window")
	for extra: int in range(DelayMeter.WINDOW):
		meter.add(DelayMeter.SEND, 7000, now)
	check(meter.kept(DelayMeter.SEND).count == DelayMeter.WINDOW and meter.recent(DelayMeter.SEND, now).count == DelayMeter.WINDOW
		and meter.recent(DelayMeter.SEND, now).p99 == 7.0,
		"a new sample takes the oldest one's place and time")
	meter.clear()
	check(meter.recent(DelayMeter.SEND, now).count == 0, "clearing forgets both")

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
