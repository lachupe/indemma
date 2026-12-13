class_name FrameStats
extends Label

# Frames a second and frame times on screen (the user, 2026-11-20: "fps and frametime and lowest / highest frame time
# debug info, togglable, per default on"; "next to capture and MMapper connected on top of the screen"): a small line in
# the top status row (Hud.attach_capture_mark()), over the last WINDOW_MS of
# frames: the frames a second, the mean frame time, the shortest and the longest. View › Frame times shows or hides it;
# the choice is kept in SAVED (on unless that file says off). The longest frame is what a hitch is: it stays shown for
# the whole window, so a single long frame is seen.

const SAVED: String = "user://frame_stats.cfg"
## The frames looked at (ms), and how often the line is written again (ms).
const WINDOW_MS: int = 2000
const REFRESH_MS: int = 250
## Over this the line takes the palette's warning colour (ms): a hitch the eye sees.
const LONG_MS: float = 100.0

## The frames in the window: [ended at (ms), took (ms)], oldest first.
var _frames: Array[Vector2] = []
var _last_usec: int = 0
var _written_ms: int = 0

## Made, put in `hud`'s top row beside capture and the link, and shown or hidden as last chosen.
static func attach(hud: Hud) -> FrameStats:
	var made := FrameStats.new()
	made.visible = made.saved_shown()
	hud.attach_capture_mark(made)
	return made

func _init() -> void:
	name = "FrameStats"
	mouse_filter = Control.MOUSE_FILTER_PASS
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.shadowed(self)
	HudStyle.tint(self, &"text")

func _ready() -> void:
	_last_usec = Time.get_ticks_usec()

func toggle() -> void:
	visible = not visible
	var config := ConfigFile.new()
	config.set_value("frame_stats", "shown", visible)
	config.save(SAVED)

func saved_shown() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVED) != OK:
		return true
	return bool(config.get_value("frame_stats", "shown", true))

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.frame_stats")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.frame_stats")

func process_frame_work(_delta: float) -> void:
	# The wall clock between frames, not `delta` (which the engine smooths and caps).
	var at_usec: int = Time.get_ticks_usec()
	var took: float = (at_usec - _last_usec) / 1000.0
	_last_usec = at_usec
	var now: int = at_usec / 1000
	_frames.append(Vector2(now, took))
	while not _frames.is_empty() and _frames[0].x < now - WINDOW_MS:
		_frames.pop_front()
	if not visible or now - _written_ms < REFRESH_MS:
		return
	_written_ms = now
	text = compact_line(_frames)
	tooltip_text = line(_frames)
	var longest: float = 0.0
	for frame: Vector2 in _frames:
		longest = maxf(longest, frame.y)
	HudStyle.tint(self, &"warning" if longest > LONG_MS else &"text")

static func compact_line(frames: Array[Vector2]) -> String:
	if frames.is_empty():
		return ""
	var total: float = 0.0
	for frame: Vector2 in frames:
		total += frame.y
	var mean: float = total / frames.size()
	return "%.0f fps · %.1f ms" % [1000.0 / mean if mean > 0.0 else 0.0, mean]

## The line for `frames` ([ended at, took] each): frames a second, mean, shortest and longest frame time.
static func line(frames: Array[Vector2]) -> String:
	if frames.is_empty():
		return ""
	var total: float = 0.0
	var shortest: float = INF
	var longest: float = 0.0
	for frame: Vector2 in frames:
		total += frame.y
		shortest = minf(shortest, frame.y)
		longest = maxf(longest, frame.y)
	var mean: float = total / frames.size()
	return "%.0f fps  %.1f ms  (low %.1f, high %.1f ms, %d s)" % [1000.0 / mean if mean > 0.0 else 0.0, mean, shortest,
		longest, WINDOW_MS / 1000]
