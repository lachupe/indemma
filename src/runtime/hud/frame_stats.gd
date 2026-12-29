class_name FrameStats
extends StatField


const SAVED: String = "user://frame_stats.cfg"
const WINDOW_MS: int = 10000
const REFRESH_MS: int = 1000
const LONG_MS: float = 100.0
const SLOW_SHARE: float = 0.99
const CAP: float = 999.0

var _frames: Array[Vector2] = []
var _last_usec: int = 0
var _written_ms: int = 0
var _play: Dictionary

static func attach(hud: Hud) -> FrameStats:
	var made := FrameStats.new()
	made.visible = made.saved_shown()
	hud.attach_capture_mark(made, TopStrip.Mark.FPS)
	return made

func _init() -> void:
	super()
	name = "FrameStats"
	show_frames([] as Array[Vector2], {})

func _ready() -> void:
	super()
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
	var budget: FrameBudget = FrameBudget.shared()
	show_frames(_frames, budget.recent_play if budget != null else {})

func show_frames(frames: Array[Vector2], play: Dictionary) -> void:
	_frames = frames
	_play = play
	if frames.is_empty():
		show_reading("— fps", "— ms", &"text", &"text")
		return
	var times: Array[float] = sorted_times(frames)
	var mean: float = mean_of(times)
	var fps: float = 1000.0 / mean if mean > 0.0 else 0.0
	show_reading("%d fps" % roundi(minf(fps, CAP)), "%d ms" % roundi(minf(percentile(times, SLOW_SHARE), CAP)), &"text",
		&"warning" if warns(times, play) else &"text")

func widest_texts() -> PackedStringArray:
	return PackedStringArray(["999 fps", "999 ms", "— fps", "— ms"])

func words() -> String:
	return explanation(_frames, _play)

static func sorted_times(frames: Array[Vector2]) -> Array[float]:
	var times: Array[float] = []
	for frame: Vector2 in frames:
		times.append(frame.y)
	times.sort()
	return times

static func mean_of(times: Array[float]) -> float:
	var total: float = 0.0
	for took: float in times:
		total += took
	return total / times.size() if not times.is_empty() else 0.0

static func percentile(times: Array[float], share: float) -> float:
	if times.is_empty():
		return 0.0
	return times[clampi(ceili(times.size() * share) - 1, 0, times.size() - 1)]

static func warns(times: Array[float], play: Dictionary) -> bool:
	if not times.is_empty() and times[times.size() - 1] > LONG_MS:
		return true
	for path: String in ["send_us", "show_us", "text_us", "room_us"]:
		if not play.is_empty() and TypedRead.int_of(play, path) > DelayMeter.LIMIT_USEC:
			return true
	return false

static func explanation(frames: Array[Vector2], play: Dictionary) -> String:
	var said: PackedStringArray = [
		"Frames per second: how many pictures are drawn each second, averaged over the last %d s." % (WINDOW_MS / 1000),
		"The number in ms is the slow frame: 99 of every 100 frames were ready sooner than this. It says more than FPS, "
		+ "because an average hides the short stutters you feel."
	]
	if not frames.is_empty():
		var times: Array[float] = sorted_times(frames)
		var mean: float = mean_of(times)
		said.append("Average %.0f fps · frame time: average %.1f ms, median %.1f ms, 99th percentile %.1f ms, slowest %.1f ms (%d frames)" % [
			1000.0 / mean if mean > 0.0 else 0.0, mean, percentile(times, 0.5), percentile(times, SLOW_SHARE), times[times.size() - 1],
			times.size()])
	if not play.is_empty():
		said.append(play_tip(play))
	return "\n".join(said)

static func ms(usec: int) -> String:
	return "—" if usec < 0 else "%.1f" % (usec / 1000.0)

static func play_tip(sample: Dictionary) -> String:
	var lines: PackedStringArray = [
		"Peaks over %.2f s (ms) · — means no sample" % (TypedRead.int_of(sample, "span_us") / 1000000.0),
		"Button to wire, at most %s · handled in %s" % [ms(TypedRead.int_of(sample, "send_us")), ms(TypedRead.int_of(sample, "handle_us", -1))],
		"MUME's bytes to screen %s · Poll gap %s" % [ms(TypedRead.int_of(sample, "show_us")), ms(TypedRead.int_of(sample, "poll_gap_us"))],
		"Text %s · Room %s" % [ms(TypedRead.int_of(sample, "text_us")), ms(TypedRead.int_of(sample, "room_us", -1))],
		"Main thread %s · Streaming %s / %s budget" % [ms(TypedRead.int_of(sample, "held_us")), ms(TypedRead.int_of(sample, "stream_us")), ms(TypedRead.int_of(sample, "budget_us"))],
		"%d packages · %d text characters · %d backlogs" % [sample["packages"], sample["output_chars"], sample["backlogs"]]
	]
	if sample.has("pacing"):
		lines.append("Scenery · %s · %s ms allowance" % [sample["pacing"], ms(TypedRead.int_of(sample, "allowance_us"))])
	if sample.has("rooms_pending"):
		lines.append("Queues · Rooms %d · Shells %d · Props %d · Models in flight %d" % [
			sample["rooms_pending"], sample["shell_queue"], sample["prop_queue"], sample["models_in_flight"]])
	return "\n".join(lines)
