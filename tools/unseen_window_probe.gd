# ticket: FIX.898
extends SceneTree

# Whether a game window that is not seen still runs its frames (FIX.898, UnseenWindow): on a real display, never
# headless, through the slots. A turning box is drawn with the game's UnseenWindow beside it; each second prints
#
#   UNSEEN t=S frames=N longest_ms=M state=DRAWING|STOPPED|PROBING focused=true|false hidden=true|false
#
# and the end `UNSEEN done hidden_s=.. hidden_min_fps=.. hidden_longest_ms=.. shown_first_ms=.. verdict=ok|slow`:
# the slowest second and the longest frame while hidden (the first DETECT_S seconds after hiding left out: the held
# presents that tell it), and the longest frame in the second after showing again. A probe: it reports, never fails.
#
#   tools/godot_slot.sh ./run.sh --script tools/unseen_window_probe.gd -- --seconds=40 --hide-at=10 --show-at=30 \
#       [--hide-with=hyprctl|minimize|hand]
#
# --hide-with=hyprctl (the default on Hyprland) moves this window to a special workspace that is not shown and back
# (hyprctl dispatch movetoworkspacesilent, by pid), as a player switching workspace; minimize uses Window.mode;
# hand does nothing: switch workspace yourself between --hide-at and --show-at. Before the fix the hidden seconds ran
# one frame each (the compositor held each present 1 s).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## Seconds after hiding that the window may take to tell it is not seen (UnseenWindow.STALL_FRAMES held presents).
const DETECT_S: int = 5

var unseen: UnseenWindow
var box: MeshInstance3D
var seconds: int = 40
var hide_at: int = 10
var show_at: int = 30
var hide_with: String = ""
var workspace: String = ""

var _started: int = 0
var _second: int = 0
var _frames: int = 0
var _longest: int = 0
var _last: int = 0
var _hidden: bool = false
var _hidden_fps: Array[int] = []
var _hidden_longest: int = 0
var _shown_first: int = -1


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		print("UNSEEN refused: a real display is needed (not --headless)")
		quit(2)
		return
	seconds = int(HeadlessWorld.argument("seconds", "40"))
	hide_at = int(HeadlessWorld.argument("hide-at", "10"))
	show_at = int(HeadlessWorld.argument("show-at", "30"))
	hide_with = HeadlessWorld.argument("hide-with", "hyprctl" if not OS.get_environment("HYPRLAND_INSTANCE_SIGNATURE").is_empty() else "minimize")
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1, 3)
	root.add_child(camera)
	camera.look_at(Vector3.ZERO)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, 30, 0)
	root.add_child(light)
	box = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	root.add_child(box)
	unseen = UnseenWindow.new()
	root.add_child(unseen)
	if hide_with == "hyprctl":
		var out: Array = []
		OS.execute("hyprctl", ["activeworkspace", "-j"], out)
		var parsed: Variant = JSON.parse_string(str(out[0]) if not out.is_empty() else "")
		workspace = str(int((parsed as Dictionary).get("id", 1))) if parsed is Dictionary else "1"
	print("UNSEEN start: %ds, hide at %d, show at %d, with %s; vsync %d, max_fps %d, driver %s" % [seconds, hide_at, show_at,
		hide_with, DisplayServer.window_get_vsync_mode(), Engine.max_fps, DisplayServer.get_name()])
	_started = Time.get_ticks_usec()
	_last = _started


func _process(delta: float) -> bool:
	box.rotate_y(delta)
	var now: int = Time.get_ticks_usec()
	var frame: int = now - _last
	_last = now
	_frames += 1
	_longest = maxi(_longest, frame)
	var t: int = (now - _started) / 1_000_000
	if t == _second:
		return false
	# A second passed.
	var shown_again: bool = not _hidden and _second == show_at
	print("UNSEEN t=%d frames=%d longest_ms=%d state=%s focused=%s hidden=%s" % [_second, _frames, _longest / 1000,
		UnseenWindow.State.keys()[unseen.state], unseen.focused, _hidden])
	if _hidden and _second >= hide_at + DETECT_S:
		_hidden_fps.append(_frames)
		_hidden_longest = maxi(_hidden_longest, _longest)
	if shown_again:
		_shown_first = _longest
	_frames = 0
	_longest = 0
	_second = t
	if t == hide_at:
		_hide(true)
	elif t == show_at:
		_hide(false)
	if t >= seconds:
		var low: int = _hidden_fps.min() if not _hidden_fps.is_empty() else -1
		print("UNSEEN done hidden_s=%d hidden_min_fps=%d hidden_longest_ms=%d shown_first_ms=%d verdict=%s" % [_hidden_fps.size(),
			low, _hidden_longest / 1000, _shown_first / 1000, "ok" if low >= 10 and _hidden_longest < 500_000 else "slow"])
		return true
	return false


func _hide(hidden: bool) -> void:
	_hidden = hidden
	match hide_with:
		"hyprctl":
			var where: String = "special:unseenprobe" if hidden else workspace
			OS.execute("hyprctl", ["dispatch", "movetoworkspacesilent", "%s,pid:%d" % [where, OS.get_process_id()]])
			if not hidden:
				OS.execute("hyprctl", ["dispatch", "focuswindow", "pid:%d" % OS.get_process_id()])
		"minimize":
			root.mode = Window.MODE_MINIMIZED if hidden else Window.MODE_WINDOWED
	print("UNSEEN %s at t=%d (%s)" % ["hidden" if hidden else "shown", _second, hide_with])
