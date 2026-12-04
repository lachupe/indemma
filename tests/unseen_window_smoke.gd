# tier: fast
extends "res://tests/test_support.gd"

# UnseenWindow (src/runtime/render/unseen_window.gd, FIX.898): a window that is not seen does not block the game on
# its presents.
#
#   ./run.sh --headless --script tests/unseen_window_smoke.gd
#
# The rules, with the presents' times fed in (headless nothing is presented): a window with the keyboard is never
# stopped however its presents wait; without it, held presents in a row (not two, a quick one between) stop the
# drawing and put the loop in low-processor mode; while stopped the game's frames go on at the link's rate (counted
# over two seconds, with the frame cap off and at 30: a timing, it warns); the keyboard coming back, a key or the
# pointer, and a probe whose frames went through each draw again at once with what stopping set put back; a probe
# whose frame waits stops again; leaving the tree draws again.

var failed: bool = false

const HELD: int = 1_002_000
const QUICK: int = 16_000

func run() -> void:
	var loop_before: bool = RenderingServer.render_loop_enabled
	var low_before: bool = OS.low_processor_usage_mode
	var cap_before: int = Engine.max_fps
	var window := UnseenWindow.new()
	root.add_child(window)
	await process_frame

	# With the keyboard: never stopped.
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for i: int in range(UnseenWindow.STALL_FRAMES * 4):
		window.note_drawing(HELD)
	check(window.state == UnseenWindow.State.DRAWING and RenderingServer.render_loop_enabled,
		"a window with the keyboard draws on, however long its presents wait")

	# Without it: held presents must come in a row.
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	for i: int in range(UnseenWindow.STALL_FRAMES - 1):
		window.note_drawing(HELD)
	window.note_drawing(QUICK)
	for i: int in range(UnseenWindow.STALL_FRAMES - 1):
		window.note_drawing(HELD)
	check(window.state == UnseenWindow.State.DRAWING, "held presents with a quick one between do not stop the drawing")
	window.note_drawing(HELD)
	check(window.state == UnseenWindow.State.STOPPED and not RenderingServer.render_loop_enabled
		and OS.low_processor_usage_mode, "%d held presents in a row without the keyboard: nothing is drawn, low-processor mode"
		% UnseenWindow.STALL_FRAMES)

	# Stopped, the game's frames (the link's) go on at their rate: with no cap, and at a cap of 30.
	var rate: float = await frames_a_second(2.0)
	timing_check(rate >= 30.0, "stopped, no frame cap: %.0f frames a second (30 or more)" % rate)
	Engine.max_fps = 30
	rate = await frames_a_second(2.0)
	timing_check(rate >= 20.0 and rate <= 40.0, "stopped, a cap of 30: %.0f frames a second (about 30)" % rate)
	Engine.max_fps = cap_before
	check(window.state == UnseenWindow.State.STOPPED, "the frames went on with the drawing still stopped")

	# The keyboard back: drawing again at once, low-processor mode put back.
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(window.state == UnseenWindow.State.DRAWING and RenderingServer.render_loop_enabled
		and OS.low_processor_usage_mode == low_before, "the keyboard back: drawing again in the same frame, as before")

	# A key or the pointer over the window draws again.
	stop(window)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(10, 10)
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await process_frame
	check(window.state == UnseenWindow.State.DRAWING and RenderingServer.render_loop_enabled, "the pointer moving: drawing again")

	# A probe: it draws; a frame of it waiting stops again, frames going through draw on.
	stop(window)
	window.probe_every_usec = 100_000
	await await_until(func() -> bool: return window.state == UnseenWindow.State.PROBING, 3.0, "a probe")
	check(window.state == UnseenWindow.State.PROBING and RenderingServer.render_loop_enabled, "stopped a while: a probe draws")
	window.note_drawing(QUICK)
	window.note_drawing(HELD)
	check(window.state == UnseenWindow.State.STOPPED and not RenderingServer.render_loop_enabled,
		"a probe frame that waits on the display: stopped again")
	await await_until(func() -> bool: return window.state == UnseenWindow.State.PROBING, 3.0, "a second probe")
	for i: int in range(UnseenWindow.PROBE_FRAMES):
		window.note_drawing(QUICK)
	check(window.state == UnseenWindow.State.DRAWING and RenderingServer.render_loop_enabled
		and OS.low_processor_usage_mode == low_before, "a probe whose frames go through: drawing again, as before")
	window.probe_every_usec = 10_000_000

	# Leaving the tree while stopped draws again.
	stop(window)
	window.queue_free()
	await process_frame
	check(RenderingServer.render_loop_enabled and OS.low_processor_usage_mode == low_before,
		"the owner gone while stopped: drawing again, low-processor mode as before")

	RenderingServer.render_loop_enabled = loop_before
	OS.low_processor_usage_mode = low_before
	Engine.max_fps = cap_before
	print("unseen_window_smoke: %s (%d checks)" % ["FAIL" if failed else "ok", checks_run])
	end_test(1 if failed else 0)


## Stops the drawing as held presents without the keyboard do.
func stop(window: UnseenWindow) -> void:
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	for i: int in range(UnseenWindow.STALL_FRAMES):
		window.note_drawing(HELD)
	check(window.state == UnseenWindow.State.STOPPED, "stopped again")


## Process frames a second over `seconds` of the clock.
func frames_a_second(seconds: float) -> float:
	var started: int = Time.get_ticks_usec()
	var frames: int = 0
	while Time.get_ticks_usec() - started < int(seconds * 1_000_000.0):
		await process_frame
		frames += 1
	return frames / ((Time.get_ticks_usec() - started) / 1_000_000.0)
