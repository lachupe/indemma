# tier: fast
extends "res://tests/test_support.gd"

# UnseenWindow (src/runtime/render/unseen_window.gd, FIX.898): a window that is not seen does not block the game on
# its presents, and a window in sight never freezes on a few slow frames.
#
#   ./run.sh --headless --script tests/unseen_window_smoke.gd
#
# The rules, with the presents' times fed in. Headless nothing is presented: whether a workspace switch on Hyprland
# takes the keyboard away and holds the presents is for tools/unseen_window_probe.gd on a real display. A window that
# never had the keyboard, or has it, is never stopped however its presents wait; without it, held presents must come
# in a row and last long enough together (longer with the pointer in the window) before the drawing stops and the
# loop goes to low-processor mode; while stopped the game's frames go on at the link's rate (a timing, it warns); the
# first probe comes about a second after stopping, also when the engine still draws a frame meanwhile, and each held
# probe doubles the wait up to its ceiling; the keyboard coming back, the pointer, and a probe whose frames go through
# each draw again at once with what stopping set put back; leaving the tree draws again. Out of use (PERF.53 part a):
# without the keyboard and the pointer the window is dimmed, about DIM_FPS of a second's frames drawn and the rest not,
# in low-processor mode, the loop's frames going on at the cap (a timing, it warns); the keyboard or the pointer back
# draws every frame again at once, as before; a probe gone through without them dims.

var failed: bool = false

const HELD: int = 1_002_000
const HITCH: int = 600_000
const QUICK: int = 16_000

func run() -> void:
	var loop_before: bool = RenderingServer.render_loop_enabled
	var low_before: bool = OS.low_processor_usage_mode
	var cap_before: int = Engine.max_fps
	var window := UnseenWindow.new()
	root.add_child(window)
	await process_frame
	window.pointer_inside = false

	# Never had the keyboard (a start-up before focus, an Xvfb job): never stopped.
	if not window.ever_focused:
		window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		feed(window, HELD, 20)
		check(window.drawing() and RenderingServer.render_loop_enabled, "a window that never had the keyboard draws on")

	# With the keyboard: never stopped.
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	feed(window, HELD, 20)
	check(window.drawing() and RenderingServer.render_loop_enabled, "a window with the keyboard draws on, however long its presents wait")

	# Without it: hitches short together, or held presents broken by a quick frame, do not stop it.
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	feed(window, HITCH, UnseenWindow.HELD_FRAMES)
	check(window.drawing(), "%d hitches of %d ms (under %.0f s together) do not stop a window in sight"
		% [UnseenWindow.HELD_FRAMES, HITCH / 1000, UnseenWindow.HELD_SPAN_USEC / 1_000_000.0])
	feed(window, QUICK, 1)
	feed(window, HELD, 2)
	feed(window, QUICK, 1)
	feed(window, HELD, 2)
	check(window.drawing(), "held presents with a quick one between do not stop the drawing")
	feed(window, HELD, 1)
	check(not window.drawing() and not RenderingServer.render_loop_enabled and OS.low_processor_usage_mode,
		"%d held presents in a row over %.0f s without the keyboard: nothing drawn, low-processor mode"
		% [UnseenWindow.HELD_FRAMES, UnseenWindow.HELD_SPAN_USEC / 1_000_000.0])
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)

	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	feed(window, HELD, UnseenWindow.HELD_FRAMES + 1)
	var held_before: int = window.held_frames
	for index: int in range(UnseenWindow.PROBE_FRAMES + 1):
		check(CompileStall.draw_hidden(), "a hidden draw counts as a drawn frame")
	check(not window.drawing() and not RenderingServer.render_loop_enabled and window.held_frames == held_before and held_before > 0,
		"and is never measured as a present: the stopped window stays stopped")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)

	# The pointer in the window asks for longer.
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	window.pointer_inside = true
	feed(window, HELD, 6)
	check(window.drawing(), "the pointer in the window: 6 s of held presents do not stop it")
	feed(window, HELD, 5)
	check(not window.drawing(), "the pointer in the window: over %.0f s of them do" % (UnseenWindow.POINTER_SPAN_USEC / 1_000_000.0))
	window.pointer_inside = false

	# The first probe about a second after stopping, a frame the engine drew meanwhile notwithstanding.
	var started: int = Time.get_ticks_usec()
	await process_frame
	feed(window, QUICK, 1)
	var probed: bool = await await_until(func() -> bool: return window.drawing(), 4.0, "a probe")
	var after: float = (Time.get_ticks_usec() - started) / 1_000_000.0
	check(probed and RenderingServer.render_loop_enabled and after >= UnseenWindow.PROBE_FIRST_USEC / 1_000_000.0 * 0.9,
		"a probe draws %.1f s after stopping (first wait %.0f s)" % [after, UnseenWindow.PROBE_FIRST_USEC / 1_000_000.0])

	# A held probe stops again and doubles the wait; the wait stops at its ceiling.
	var wait_before: int = window.probe_wait_usec
	feed(window, QUICK, 1)
	feed(window, HELD, 1)
	check(not window.drawing() and window.probe_wait_usec == mini(wait_before * 2, UnseenWindow.PROBE_MAX_USEC),
		"a held probe: stopped again, the next wait twice as long (%d ms)" % (window.probe_wait_usec / 1000))

	var waits: Array[int] = []
	for free_frames: int in [0, 3, 5]:
		window.probe_wait_usec = 100_000 << waits.size()
		await await_until(func() -> bool: return window.drawing(), 3.0, "a probe with %d buffers free" % free_frames)
		feed(window, QUICK, free_frames)
		feed(window, HELD, 1)
		check(not window.drawing(), "%d frames go through into free buffers and the next is held: still not seen" % free_frames)
		waits.append(window.probe_wait_usec)
	check(waits == [200_000, 400_000, 800_000], "and each such probe doubles the wait: %s" % str(waits))

	# Stopped, the game's frames (the link's) go on at their rate: with no cap, and at a cap of 30.
	window.probe_wait_usec = UnseenWindow.PROBE_MAX_USEC
	var rate: float = await frames_a_second(1.5)
	timing_check(rate >= 30.0, "stopped, no frame cap: %.0f frames a second (30 or more)" % rate)
	Engine.max_fps = 30
	rate = await frames_a_second(1.5)
	timing_check(rate >= 20.0 and rate <= 40.0, "stopped, a cap of 30: %.0f frames a second (about 30)" % rate)
	Engine.max_fps = cap_before
	check(not window.drawing(), "the frames went on with the drawing still stopped")

	window.probe_wait_usec = 100_000
	await await_until(func() -> bool: return window.drawing(), 3.0, "a second probe")
	window.probe_wait_usec = UnseenWindow.PROBE_MAX_USEC
	feed(window, HELD, 1)
	check(not window.drawing() and window.probe_wait_usec == UnseenWindow.PROBE_MAX_USEC,
		"the wait between probes stops at %d s" % (UnseenWindow.PROBE_MAX_USEC / 1_000_000))
	window.probe_wait_usec = 100_000
	await await_until(func() -> bool: return window.drawing(), 3.0, "a third probe")
	feed(window, QUICK, UnseenWindow.PROBE_FRAMES)
	check(window.drawing() and window.dimmed() and OS.low_processor_usage_mode,
		"a probe whose frames go through, still without the keyboard and the pointer: drawing again, dimmed")
	check(window.probe_wait_usec == UnseenWindow.PROBE_FIRST_USEC, "seen again, the next stop's first probe comes soon again")

	# The keyboard back, and the pointer: drawing again at once.
	stop(window)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(window.drawing() and RenderingServer.render_loop_enabled and OS.low_processor_usage_mode == low_before,
		"the keyboard back: drawing again in the same frame, as before")
	stop(window)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(10, 10)
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await process_frame
	check(window.drawing() and RenderingServer.render_loop_enabled, "the pointer: drawing again")

	window.hold_for_save()
	window.pointer_in(true)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await process_frame
	check(not window.drawing() and not RenderingServer.render_loop_enabled and OS.low_processor_usage_mode,
		"focus and pointer events leave the closing frame in place while the cache saves")
	window.resume_after_save()
	check(window.drawing() and RenderingServer.render_loop_enabled and OS.low_processor_usage_mode == low_before,
		"the final step can draw again after the save")
	window.hold_for_save()
	root.size_changed.emit()
	check(window.drawing() and RenderingServer.render_loop_enabled, "a resize lets the closing panel redraw")
	window.resume_after_save()
	window.pointer_in(false)

	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not window.dimmed() and RenderingServer.render_loop_enabled and OS.low_processor_usage_mode == low_before,
		"with the keyboard: every frame drawn, low-processor mode as before")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	window.pointer_inside = false
	var start: int = Time.get_ticks_usec()
	var drawn: int = 0
	for index: int in range(60):
		window.pace(start + index * 16_667)
		if RenderingServer.render_loop_enabled:
			drawn += 1
	check(window.dimmed() and window.drawing() and OS.low_processor_usage_mode and absi(drawn - UnseenWindow.DIM_FPS) <= 1,
		"without the keyboard and the pointer: dimmed, %d of a second's 60 frames drawn (about %d), low-processor mode"
		% [drawn, UnseenWindow.DIM_FPS])
	Engine.max_fps = 30
	rate = await frames_a_second(1.5)
	timing_check(rate >= 20.0 and rate <= 40.0, "dimmed, a cap of 30: %.0f frames a second (about 30)" % rate)
	Engine.max_fps = cap_before
	window.pointer_in(true)
	check(not window.dimmed() and RenderingServer.render_loop_enabled and OS.low_processor_usage_mode == low_before,
		"the pointer in the window: every frame drawn again at once, as before")
	window.pointer_in(false)
	check(window.dimmed() and OS.low_processor_usage_mode, "the pointer out again: dimmed")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not window.dimmed() and RenderingServer.render_loop_enabled and OS.low_processor_usage_mode == low_before,
		"the keyboard back: every frame drawn again at once, as before")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	window.pointer_inside = false
	window.pace(Time.get_ticks_usec())
	window.queue_free()
	await process_frame
	check(RenderingServer.render_loop_enabled and OS.low_processor_usage_mode == low_before,
		"the owner gone while dimmed: every frame drawn, low-processor mode as before")

	# Leaving the tree while stopped draws again.
	window = UnseenWindow.new()
	root.add_child(window)
	await process_frame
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


## `count` frames whose drawing took `usec` each.
func feed(window: UnseenWindow, usec: int, count: int) -> void:
	for i: int in range(count):
		window.note_drawing(usec)


## Stops the drawing as held presents without the keyboard do (after the keyboard once).
func stop(window: UnseenWindow) -> void:
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	window.pointer_inside = false
	feed(window, HELD, UnseenWindow.HELD_FRAMES + 1)
	check(not window.drawing(), "stopped again")


## Process frames a second over `seconds` of the clock.
func frames_a_second(seconds: float) -> float:
	var started: int = Time.get_ticks_usec()
	var frames: int = 0
	while Time.get_ticks_usec() - started < int(seconds * 1_000_000.0):
		await process_frame
		frames += 1
	return frames / ((Time.get_ticks_usec() - started) / 1_000_000.0)
