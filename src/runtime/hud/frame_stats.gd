class_name FrameStats
extends Label


const SAVED: String = "user://frame_stats.cfg"
const WINDOW_MS: int = 2000
const REFRESH_MS: int = 250
const LONG_MS: float = 100.0

var _hud: Hud
var _frames: Array[Vector2] = []
var _last_usec: int = 0
var _written_ms: int = 0
var _widest: float = 0.0

static func attach(hud: Hud) -> FrameStats:
	var made := FrameStats.new(hud)
	made.visible = made.saved_shown()
	hud.attach_capture_mark(made)
	return made

func _init(hud: Hud = null) -> void:
	_hud = hud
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

func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.frame_stats")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.frame_stats")

func process_frame_work(_delta: float) -> void:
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
	var caption: String = compact_line(_frames)
	var tip: String = line(_frames)
	var longest: float = 0.0
	for frame: Vector2 in _frames:
		longest = maxf(longest, frame.y)
	var budget: FrameBudget = FrameBudget.shared()
	var warning: bool = longest > LONG_MS
	if budget != null and not budget.recent_play.is_empty():
		var sample: Dictionary = budget.recent_play
		tip += "\n" + play_tip(sample)
		var extra: String = play_line(sample)
		if not extra.is_empty() and fits(caption + extra):
			caption += extra
		for path: String in ["send_us", "show_us", "text_us"]:
			if TypedRead.int_of(sample, path) > DelayMeter.LIMIT_USEC:
				warning = true
	text = caption
	var font: Font = get_theme_font("font")
	if font != null:
		var need: float = ceilf(font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x / 16.0) * 16.0
		if need > _widest:
			_widest = need
			custom_minimum_size.x = _widest
	tooltip_text = tip
	HudStyle.tint(self, &"warning" if warning else &"text")

func fits(candidate: String) -> bool:
	if not is_instance_valid(_hud):
		return false
	var font: Font = get_theme_font("font")
	var width: float = font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x
	var rest: float = _hud.top_status.get_combined_minimum_size().x - get_combined_minimum_size().x
	var edge: float = _hud.menu_back.position.x if _hud.menu_back.visible else _hud.screen.x
	return (_hud.screen.x + width + rest) * 0.5 + 12.0 < edge

static func ms(usec: int) -> String:
	return "—" if usec < 0 else "%.1f" % (usec / 1000.0)

static func play_line(sample: Dictionary) -> String:
	if not TypedRead.flag(sample, "online") and TypedRead.int_of(sample, "packages") == 0 and TypedRead.int_of(sample, "send_us") < 0:
		return ""
	return " · send %s · output %s ms" % [ms(TypedRead.int_of(sample, "send_us")), ms(TypedRead.int_of(sample, "show_us"))]

static func play_tip(sample: Dictionary) -> String:
	var lines: PackedStringArray = [
		"Peaks over %.2f s (ms) · — means no sample" % (TypedRead.int_of(sample, "span_us") / 1000000.0),
		"Input to link %s · Output to draw %s · Poll gap %s" % [ms(TypedRead.int_of(sample, "send_us")), ms(TypedRead.int_of(sample, "show_us")), ms(TypedRead.int_of(sample, "poll_gap_us"))],
		"Terminal text to draw %s" % ms(TypedRead.int_of(sample, "text_us")),
		"Main thread %s · Streaming %s / %s budget" % [ms(TypedRead.int_of(sample, "held_us")), ms(TypedRead.int_of(sample, "stream_us")), ms(TypedRead.int_of(sample, "budget_us"))],
		"%d packages · %d text characters · %d backlogs" % [sample["packages"], sample["output_chars"], sample["backlogs"]]
	]
	if sample.has("pacing"):
		lines.append("Scenery · %s · %s ms allowance" % [sample["pacing"], ms(TypedRead.int_of(sample, "allowance_us"))])
	if sample.has("rooms_pending"):
		lines.append("Queues · Rooms %d · Shells %d · Props %d · Models in flight %d" % [
			sample["rooms_pending"], sample["shell_queue"], sample["prop_queue"], sample["models_in_flight"]])
	return "\n".join(lines)

static func compact_line(frames: Array[Vector2]) -> String:
	if frames.is_empty():
		return ""
	var total: float = 0.0
	for frame: Vector2 in frames:
		total += frame.y
	var mean: float = total / frames.size()
	return "%.0f fps · %.1f ms" % [1000.0 / mean if mean > 0.0 else 0.0, mean]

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
