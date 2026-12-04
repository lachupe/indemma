class_name UnseenWindow
extends Node

# Whether the game draws its frames while its window is not seen (FIX.898). Fact window.unseen_draw
# (docs/contracts/facts.json); this file is its one owner and the one writer of RenderingServer.render_loop_enabled and
# OS.low_processor_usage_mode in src/.
#
# Why. On arch (2026-12-04, 11:08-11:32) the window stood on another workspace and the compositor held each present
# for its one-second timeout: 1445 frames of 1002 ms, all in the drawing, waiting on the GPU fence
# (drm_syncobj_array_wait_timeout). The link, the telnet answers and the lines sent are served once a frame, so the
# game answered MUME once a second for 24 minutes.
#
# What the engine tells (Godot 4.7.2, Linux). Minimised, DisplayServer.window_can_draw() is false and the engine skips
# the drawing by itself. Covered, or on another workspace, nothing says so on X11 (XWayland included, the game's driver
# on Hyprland): only the keyboard leaving (NOTIFICATION_APPLICATION_FOCUS_OUT), and a window without the keyboard may
# still be in sight on another screen. So the sign is the presents themselves: STALL_FRAMES frames in a row whose
# drawing (frame_pre_draw to the next frame's start: the renderer and the wait for the display) took STALL_USEC or
# more, while the window has no keyboard.
#
# The rule. Then the game stops drawing (render_loop_enabled off: nothing is presented, so nothing waits on the
# display) and the loop goes on in low-processor mode: every frame's process, the link's among them, at the frame cap
# (Engine.max_fps) or, with none, one low-processor sleep a frame (~145 a second), never a second a frame. It draws
# again at once on the keyboard coming back, the pointer entering the window, a key or a click, or a probe: every
# PROBE_EVERY_USEC it draws PROBE_FRAMES frames, and goes back to drawing if none of them stalled. A window with the
# keyboard is never stopped (it is the one the player looks at); vsync, the swapchain and the window's size are never
# touched, so drawing again needs no new swapchain and shows no resize. What was set before stopping is put back.

## A frame's drawing this long is a present held by the display, not a slow frame.
const STALL_USEC: int = 500_000
## This many held presents in a row, without the keyboard, and the window counts as not seen.
const STALL_FRAMES: int = 3
## How long a probe frame may wait before the window counts as still not seen: the first after a pause often goes
## through at once and the hold shows on the next, so the probe draws a few.
const PROBE_FRAMES: int = 3

enum State { DRAWING, STOPPED, PROBING }

var state: State = State.DRAWING
## Whether the game's window has the keyboard.
var focused: bool = true
## How often a stopped window tries drawing again (a test makes it short).
var probe_every_usec: int = 10_000_000
## Held presents in a row.
var stalls: int = 0

var _pre_draw_at: int = -1
var _stopped_at: int = 0
var _probe_left: int = 0
var _low_processor_before: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	focused = get_window().has_focus() or DisplayServer.get_name() == "headless"
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	get_tree().process_frame.connect(_on_frame)
	get_window().mouse_entered.connect(seen.bind("the pointer entered"))


func _exit_tree() -> void:
	seen("the window left the tree")
	if RenderingServer.frame_pre_draw.is_connected(_on_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_on_pre_draw)
	if get_tree().process_frame.is_connected(_on_frame):
		get_tree().process_frame.disconnect(_on_frame)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		seen("the keyboard came back")
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		stalls = 0


func _input(event: InputEvent) -> void:
	if state != State.DRAWING and (event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion):
		seen("a key or the pointer")


func _on_pre_draw() -> void:
	_pre_draw_at = Time.get_ticks_usec()


## Each frame's start: the drawing of the frame before is measured, or a stopped window's probe is due.
func _on_frame() -> void:
	var now: int = Time.get_ticks_usec()
	if _pre_draw_at >= 0:
		var drawing: int = now - _pre_draw_at
		_pre_draw_at = -1
		note_drawing(drawing, now)
	elif state == State.STOPPED and now - _stopped_at >= probe_every_usec:
		_probe()


## One frame's drawing took `usec` (from frame_pre_draw to the next frame's start); `now` is the clock then.
func note_drawing(usec: int, now: int = Time.get_ticks_usec()) -> void:
	stalls = stalls + 1 if usec >= STALL_USEC else 0
	if state == State.DRAWING:
		if not focused and stalls >= STALL_FRAMES:
			_stop(now, "%d frames in a row waited on the display for %d ms or more" % [stalls, STALL_USEC / 1000])
	elif state == State.PROBING:
		_probe_left -= 1
		if stalls > 0:
			_stop(now, "it is still not seen (a probe's frame waited %d ms)" % (usec / 1000))
		elif _probe_left <= 0:
			seen("a probe drew %d frames without waiting" % PROBE_FRAMES)


## The window is seen again (`why`): drawing again from this frame, what stopping set put back.
func seen(why: String) -> void:
	if state == State.DRAWING:
		return
	RenderingServer.render_loop_enabled = true
	OS.low_processor_usage_mode = _low_processor_before
	state = State.DRAWING
	stalls = 0
	print("The game window is seen again (%s): drawing again." % why)


func _stop(now: int, why: String) -> void:
	if state == State.DRAWING:
		_low_processor_before = OS.low_processor_usage_mode
		print("The game window is not seen (%s): drawing stops, the game goes on at %s." % [why,
			"%d frames a second" % Engine.max_fps if Engine.max_fps > 0 else "its full rate"])
	RenderingServer.render_loop_enabled = false
	OS.low_processor_usage_mode = true
	state = State.STOPPED
	_stopped_at = now
	stalls = 0


func _probe() -> void:
	state = State.PROBING
	_probe_left = PROBE_FRAMES
	stalls = 0
	# In low-processor mode the engine draws only what changed: a probe has to draw.
	OS.low_processor_usage_mode = _low_processor_before
	RenderingServer.render_loop_enabled = true
