class_name FrameStats
extends StatField


const SAVED: String = "user://frame_stats.cfg"
const WINDOW_MS: int = 10000
const REFRESH_MS: int = 1000
const LONG_MS: float = 100.0
const SLOW_SHARE: float = 0.99
const CAP: float = 999.0
const KEPT: int = 4096

var _at_ms := PackedInt64Array()
var _took_ms := PackedFloat32Array()
var _first: int = 0
var _count: int = 0
var _shown := PackedFloat32Array()
var _last_usec: int = 0
var _written_ms: int = 0
var _play: Dictionary
var delay_field := DelayField.new()

static func attach(hud: Hud) -> FrameStats:
	var made := FrameStats.new()
	made.visible = made.saved_shown()
	hud.attach_capture_mark(made, TopStrip.Mark.FPS)
	hud.attach_capture_mark(made.delay_field, TopStrip.Mark.DELAY)
	made.visibility_changed.connect(made.sync_shown)
	made.sync_shown()
	return made

func sync_shown() -> void:
	delay_field.visible = visible
	set_process(visible)
	_last_usec = Time.get_ticks_usec()
	_count = 0
	show_frames(PackedFloat32Array(), {})

func _init() -> void:
	super()
	name = "FrameStats"
	_at_ms.resize(KEPT)
	_took_ms.resize(KEPT)
	show_frames(PackedFloat32Array(), {})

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
	keep(now, took)
	if not visible or now - _written_ms < REFRESH_MS:
		return
	_written_ms = now
	var budget: FrameBudget = FrameBudget.shared()
	delay_field.show_delays(DelayMeter.of_frame(), at_usec)
	show_frames(kept_times(), budget.recent_play if budget != null else {})

func keep(now_ms: int, took: float) -> void:
	if _count == KEPT:
		_first = (_first + 1) % KEPT
		_count -= 1
	var at: int = (_first + _count) % KEPT
	_at_ms[at] = now_ms
	_took_ms[at] = took
	_count += 1
	while _count > 0 and _at_ms[_first] < now_ms - WINDOW_MS:
		_first = (_first + 1) % KEPT
		_count -= 1

func kept_times() -> PackedFloat32Array:
	var times := PackedFloat32Array()
	times.resize(_count)
	for index: int in range(_count):
		times[index] = _took_ms[(_first + index) % KEPT]
	return times

func show_frames(frames: PackedFloat32Array, play: Dictionary) -> void:
	var times: PackedFloat32Array = frames.duplicate()
	times.sort()
	_shown = times
	_play = play
	if times.is_empty():
		show_reading("— fps", "— ms", &"text", &"text")
		return
	var mean: float = mean_of(times)
	var fps: float = 1000.0 / mean if mean > 0.0 else 0.0
	show_reading("%d fps" % roundi(minf(fps, CAP)), "%d ms" % roundi(minf(percentile(times, SLOW_SHARE), CAP)), &"text",
		&"warning" if warns(times, play) else &"text")

func widest_texts() -> PackedStringArray:
	return PackedStringArray(["999 fps", "999 ms", "— fps", "— ms"])

func words() -> String:
	return explanation(_shown, _play, delay_field.tooltip_text)

static func mean_of(times: PackedFloat32Array) -> float:
	var total: float = 0.0
	for took: float in times:
		total += took
	return total / times.size() if not times.is_empty() else 0.0

static func percentile(times: PackedFloat32Array, share: float) -> float:
	if times.is_empty():
		return 0.0
	return times[clampi(ceili(times.size() * share) - 1, 0, times.size() - 1)]

static func warns(times: PackedFloat32Array, play: Dictionary) -> bool:
	if not times.is_empty() and times[times.size() - 1] > LONG_MS:
		return true
	for path: String in ["send_us", "show_us", "text_us", "room_us"]:
		if not play.is_empty() and TypedRead.int_of(play, path) > DelayMeter.LIMIT_USEC:
			return true
	return false

static func explanation(times: PackedFloat32Array, play: Dictionary, delays: String) -> String:
	var said: PackedStringArray = []
	if times.is_empty():
		said.append("No frames yet")
	else:
		var mean: float = mean_of(times)
		said.append("%.0f fps · %d frames, %d s" % [1000.0 / mean if mean > 0.0 else 0.0, times.size(), WINDOW_MS / 1000])
		said.append("Frame ms: avg %.1f · median %.1f · 99%% %.1f · max %.1f" % [
			mean, percentile(times, 0.5), percentile(times, SLOW_SHARE), times[times.size() - 1]])
	said.append(delays)
	if not play.is_empty():
		said.append(play_tip(play))
	return "\n".join(said)

static func ms(usec: int) -> String:
	return "—" if usec < 0 else "%.1f" % (usec / 1000.0)

static func play_tip(sample: Dictionary) -> String:
	var lines: PackedStringArray = [
		"Peak ms over %.2f s" % (TypedRead.int_of(sample, "span_us") / 1000000.0),
		"Key→sent %s · bytes→drawn %s" % [ms(TypedRead.int_of(sample, "send_us")), ms(TypedRead.int_of(sample, "show_us"))],
		"Text→drawn %s · room→drawn %s" % [ms(TypedRead.int_of(sample, "text_us")), ms(TypedRead.int_of(sample, "room_us", -1))],
		"Poll gap %s · main %s · stream %s / %s" % [ms(TypedRead.int_of(sample, "poll_gap_us")), ms(TypedRead.int_of(sample, "held_us")), ms(TypedRead.int_of(sample, "stream_us")), ms(TypedRead.int_of(sample, "budget_us"))],
		"Packages %d · chars %d · backlogs %d" % [sample["packages"], sample["output_chars"], sample["backlogs"]]
	]
	if sample.has("pacing"):
		lines.append("Scenery %s · %s ms" % [sample["pacing"], ms(TypedRead.int_of(sample, "allowance_us"))])
	if sample.has("rooms_pending"):
		lines.append("Queued: rooms %d · shells %d · props %d · models %d" % [
			sample["rooms_pending"], sample["shell_queue"], sample["prop_queue"], sample["models_in_flight"]])
	return "\n".join(lines)
