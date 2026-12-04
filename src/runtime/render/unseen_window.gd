class_name UnseenWindow
extends Node

# Whether the game draws its frames while its window is not seen (FIX.898). Fact window.unseen_draw
# (docs/contracts/facts.json); this file is its one owner and the one writer of RenderingServer.render_loop_enabled and
# OS.low_processor_usage_mode in src/. Only the player's window has one: MapExplorer adds it when it is the game's main
# scene, never in a tool, probe or test that builds an explorer of its own (off-screen captures wait on drawn frames).
#
# Why. On arch (2026-12-04, 11:08-11:32) the window stood on another workspace and the compositor held each present
# for its one-second timeout: 1445 frames of 1002 ms, all in the drawing, waiting on the GPU fence
# (drm_syncobj_array_wait_timeout). The link, the telnet answers and the lines sent are served once a frame, so the
# game answered MUME once a second for 24 minutes.
#
# What the engine tells (Godot 4.7.2, Linux). Minimised, DisplayServer.window_can_draw() is false and the engine skips
# the drawing by itself. Covered, or on another workspace, nothing says so on X11 (XWayland included, the game's driver
# on Hyprland): only the keyboard leaving (NOTIFICATION_APPLICATION_FOCUS_OUT), and a window without the keyboard may
# still be in sight (beside MMapper or a browser). So the sign is the presents themselves: a frame's drawing
# (frame_pre_draw to frame_post_draw: the renderer, the present and the wait on the GPU's fence) of STALL_USEC or more
# is held; HELD_FRAMES held frames in a row that together took HELD_SPAN_USEC (POINTER_SPAN_USEC while the pointer is in
# the window) tell a window that is not seen, from a window that had the keyboard once and has it no more. A few
# shader-compile hitches in a visible window are shorter than that.
#
# The rule. Then the game stops drawing (render_loop_enabled off: nothing is presented, so nothing waits on the
# display) and the loop goes on in low-processor mode: every frame's process, the link's among them, at the frame cap
# (Engine.max_fps) or, with none, one low-processor sleep a frame (~145 a second), never a second a frame. It draws
# again at once on the keyboard coming back, the pointer entering the window, a key or a click, or a probe:
# PROBE_FIRST_USEC after stopping it draws PROBE_FRAMES frames and goes back to drawing if none was held; each probe
# held again doubles the wait, up to PROBE_MAX_USEC, so a window hidden for long pays one held present a minute. A
# window with the keyboard is never stopped; vsync, the swapchain and the window's size are never touched, so drawing
# again needs no new swapchain and shows no resize. What was set before stopping is put back.

## A frame's drawing this long is a present held by the display, not a slow frame.
const STALL_USEC: int = 500_000
## Held frames in a row, and the time they must take together, before a window without the keyboard counts as not seen.
const HELD_FRAMES: int = 3
const HELD_SPAN_USEC: int = 3_000_000
## The time they must take with the pointer in the window (it is likelier in sight).
const POINTER_SPAN_USEC: int = 10_000_000
## A probe's frames: the first after a pause often goes through at once and the hold shows on the next.
const PROBE_FRAMES: int = 3
const PROBE_FIRST_USEC: int = 1_000_000
const PROBE_MAX_USEC: int = 60_000_000

enum State { DRAWING, STOPPED, PROBING }

var state: State = State.DRAWING
## Whether the game's window has the keyboard, and whether it ever had it (before, it is never stopped).
var focused: bool = false
var ever_focused: bool = false
## Whether the pointer is in the window.
var pointer_inside: bool = false
## The wait before the next probe while stopped.
var probe_wait_usec: int = PROBE_FIRST_USEC
## Held frames in a row and their time.
var held_frames: int = 0
var held_usec: int = 0

var _pre_draw_at: int = -1
var _stopped_at: int = 0
var _probe_left: int = 0
var _low_processor_before: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var window: Window = get_window()
	focused = window.has_focus()
	ever_focused = focused
	pointer_inside = Rect2(Vector2.ZERO, Vector2(window.size)).has_point(window.get_mouse_position())
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	get_tree().process_frame.connect(_on_frame)
	window.mouse_entered.connect(_on_pointer.bind(true))
	window.mouse_exited.connect(_on_pointer.bind(false))


func _exit_tree() -> void:
	seen("the window left the tree")
	if RenderingServer.frame_pre_draw.is_connected(_on_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_on_pre_draw)
	if RenderingServer.frame_post_draw.is_connected(_on_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_post_draw)
	if get_tree().process_frame.is_connected(_on_frame):
		get_tree().process_frame.disconnect(_on_frame)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		ever_focused = true
		seen("the keyboard came back")
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		_reset_held()


func _input(event: InputEvent) -> void:
	if state != State.DRAWING and (event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion):
		seen("a key or the pointer")


func _on_pointer(inside: bool) -> void:
	pointer_inside = inside
	if inside:
		seen("the pointer entered")


func _on_pre_draw() -> void:
	_pre_draw_at = Time.get_ticks_usec()


func _on_post_draw() -> void:
	if _pre_draw_at >= 0:
		var now: int = Time.get_ticks_usec()
		var drawing_usec: int = now - _pre_draw_at
		_pre_draw_at = -1
		note_drawing(drawing_usec, now)


## Each frame's start: a stopped window's probe when due (also on a frame the engine drew anyway).
func _on_frame() -> void:
	if state == State.STOPPED and Time.get_ticks_usec() - _stopped_at >= probe_wait_usec:
		_probe()


## Whether the drawing is on (a probe's frames included).
func drawing() -> bool:
	return state != State.STOPPED


## One frame's drawing took `usec` (frame_pre_draw to frame_post_draw); `now` is the clock then.
func note_drawing(usec: int, now: int = Time.get_ticks_usec()) -> void:
	if usec >= STALL_USEC:
		held_frames += 1
		held_usec += usec
	else:
		_reset_held()
	if state == State.DRAWING:
		var span: int = POINTER_SPAN_USEC if pointer_inside else HELD_SPAN_USEC
		if ever_focused and not focused and held_frames >= HELD_FRAMES and held_usec >= span:
			_low_processor_before = OS.low_processor_usage_mode
			print("The game window is not seen (%d frames in a row waited on the display, %.1f s): drawing stops, the game goes on at %s."
				% [held_frames, held_usec / 1_000_000.0, "%d frames a second" % Engine.max_fps if Engine.max_fps > 0 else "its full rate"])
			probe_wait_usec = PROBE_FIRST_USEC
			_stop(now)
	elif state == State.PROBING:
		_probe_left -= 1
		if held_frames > 0:
			probe_wait_usec = mini(probe_wait_usec * 2, PROBE_MAX_USEC)
			_stop(now)
		elif _probe_left <= 0:
			seen("a probe drew %d frames without waiting" % PROBE_FRAMES)


## The window is seen again (`why`): drawing again from this frame, what stopping set put back.
func seen(why: String) -> void:
	if state == State.DRAWING:
		return
	RenderingServer.render_loop_enabled = true
	OS.low_processor_usage_mode = _low_processor_before
	state = State.DRAWING
	probe_wait_usec = PROBE_FIRST_USEC
	_reset_held()
	print("The game window is seen again (%s): drawing again." % why)


func _stop(now: int) -> void:
	RenderingServer.render_loop_enabled = false
	OS.low_processor_usage_mode = true
	state = State.STOPPED
	_stopped_at = now
	_reset_held()


func _probe() -> void:
	state = State.PROBING
	_probe_left = PROBE_FRAMES
	_reset_held()
	# In low-processor mode the engine draws only what changed: a probe has to draw.
	OS.low_processor_usage_mode = _low_processor_before
	RenderingServer.render_loop_enabled = true


func _reset_held() -> void:
	held_frames = 0
	held_usec = 0
