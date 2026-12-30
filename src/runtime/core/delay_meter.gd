class_name DelayMeter
extends RefCounted

const LIMIT_USEC: int = 33333
const WINDOW: int = 512
const ROLLING_USEC: int = 60000000
const SEND: String = "send"
const SHOW: String = "show"
const TEXT: String = "text"
const ROOM: String = "room"
const PATHS: PackedStringArray = [SEND, SHOW, TEXT, ROOM]
const SAID: Dictionary[String, String] = {SEND: "button to wire", SHOW: "MUME's bytes to screen", TEXT: "text to screen",
	ROOM: "room to screen"}

class Figures:
	var count: int = 0
	var mean: float = 0.0
	var p50: float = 0.0
	var p95: float = 0.0
	var p99: float = 0.0

	func _init(samples: PackedInt64Array) -> void:
		count = samples.size()
		if count == 0:
			return
		var sorted: PackedInt64Array = samples.duplicate()
		sorted.sort()
		var total: int = 0
		for usec: int in sorted:
			total += usec
		mean = total / 1000.0 / count
		p50 = HeldMeter.ms_at(sorted, 0.5)
		p95 = HeldMeter.ms_at(sorted, 0.95)
		p99 = HeldMeter.ms_at(sorted, 0.99)

var late: int = 0
var skipped: int = 0
var _samples: Dictionary[String, PackedInt64Array] = {SEND: PackedInt64Array(), SHOW: PackedInt64Array(),
	TEXT: PackedInt64Array(), ROOM: PackedInt64Array()}
var _taken_at: Dictionary[String, PackedInt64Array] = {SEND: PackedInt64Array(), SHOW: PackedInt64Array(),
	TEXT: PackedInt64Array(), ROOM: PackedInt64Array()}
var _next: Dictionary[String, int] = {SEND: 0, SHOW: 0, TEXT: 0, ROOM: 0}
var _peaks: Dictionary[String, int] = {SEND: -1, SHOW: -1, TEXT: -1, ROOM: -1}
var _looked_at: int = -1
var _looked_frame: int = -1
var _pressed_at: int = -1
var _leaving: bool = false
var _package_at: int = -1
var _handle_peak: int = -1
var _input_at: int = -1
var _input_frame: int = -1
var _arrived_at: int = -1
var _backlog: bool = false
var _delivering: int = 0
var _drained_at: int = -1
var gap_worst_usec: int = 0
var activity_at: int = -1000000
var poll_packages: int = 0
var backed_up: bool = false
var _gap_peak: int = -1
var _packages: int = 0
var _output_chars: int = 0
var _text_at: int = -1
var _room_at: int = -1
var _backlogs: int = 0
var _unmatched: int = 0

static func of_frame() -> DelayMeter:
	var budget: FrameBudget = FrameBudget.shared()
	return budget.delays if budget != null else null

static func note_sent() -> void:
	var meter: DelayMeter = of_frame()
	if meter != null:
		meter.sent(Time.get_ticks_usec(), Engine.get_process_frames())

static func note_leaving() -> int:
	var meter: DelayMeter = of_frame()
	return meter.leaving(Engine.get_process_frames()) if meter != null else -1

static func note_left(pressed_usec: int, wrote_usec: int) -> void:
	var meter: DelayMeter = of_frame()
	if meter != null:
		meter.add(SEND, wrote_usec - pressed_usec, wrote_usec)

static func note_looked() -> void:
	var meter: DelayMeter = of_frame()
	if meter != null:
		meter.looked(Time.get_ticks_usec(), Engine.get_process_frames())

static func note_looked_again() -> void:
	var meter: DelayMeter = of_frame()
	if meter != null:
		meter.looked_again(Time.get_ticks_usec())

static func note_drain() -> void:
	var meter: DelayMeter = of_frame()
	if meter != null:
		meter.drained(Time.get_ticks_usec())

static func note_package_begins(read_usec: int, room: bool) -> void:
	var meter: DelayMeter = of_frame()
	if meter != null:
		meter.arrived(read_usec if read_usec >= 0 else Time.get_ticks_usec(), room)
		meter.delivering(true)

static func note_package_ends() -> void:
	var meter: DelayMeter = of_frame()
	if meter != null:
		meter.delivering(false)

static func note_backlog() -> void:
	var meter: DelayMeter = of_frame()
	if meter != null:
		meter.waits()

func looked(now_usec: int, frame: int) -> void:
	if frame != _looked_frame:
		_looked_frame = frame
		_looked_at = now_usec

func looked_again(now_usec: int) -> void:
	_looked_at = now_usec

func input(now_usec: int, frame: int) -> void:
	activity_at = now_usec
	_input_at = now_usec
	_input_frame = frame
	_pressed_at = _looked_at if _looked_at >= 0 else now_usec
	_leaving = false

func leaving(frame: int) -> int:
	if _input_at < 0 or _delivering > 0 or frame - _input_frame > 1:
		return -1
	_leaving = true
	return _pressed_at

func sent(now_usec: int, frame: int) -> void:
	activity_at = now_usec
	if _input_at < 0 or _delivering > 0:
		return
	var frames_apart: int = frame - _input_frame
	if frames_apart == 0 or frames_apart == 1:
		late += frames_apart
		_handle_peak = maxi(_handle_peak, now_usec - _input_at)
		if not _leaving:
			add(SEND, now_usec - _pressed_at, now_usec)
	elif frames_apart > 1:
		skipped += 1
		_unmatched += 1
	_input_at = -1

func arrived(read_usec: int, room: bool = false) -> void:
	_package_at = read_usec
	if _arrived_at < 0:
		_arrived_at = read_usec
	if room and _room_at < 0:
		_room_at = read_usec

func terminal_output(text: String, _source: String, _go_ahead: bool) -> void:
	received_text(text.length(), Time.get_ticks_usec())

func received_text(length: int, now_usec: int) -> void:
	_output_chars += length
	if length > 0:
		activity_at = now_usec
	if length > 0 and _text_at < 0:
		_text_at = _package_at if _delivering > 0 else now_usec

func delivering(on: bool) -> void:
	if on:
		_packages += 1
		poll_packages += 1
	_delivering = _delivering + 1 if on else maxi(0, _delivering - 1)

func drained(now_usec: int) -> void:
	poll_packages = 0
	backed_up = false
	if _drained_at >= 0:
		_gap_peak = maxi(_gap_peak, now_usec - _drained_at)
		gap_worst_usec = maxi(gap_worst_usec, _gap_peak)
	_drained_at = now_usec

func waits() -> void:
	_backlogs += 1
	backed_up = true
	_backlog = true

func drawn(now_usec: int) -> void:
	if _text_at >= 0:
		add(TEXT, now_usec - _text_at, now_usec)
		_text_at = -1
	if _room_at >= 0:
		add(ROOM, now_usec - _room_at, now_usec)
		_room_at = -1
	if _arrived_at < 0:
		return
	if now_usec - _arrived_at > LIMIT_USEC:
		activity_at = now_usec
	add(SHOW, now_usec - _arrived_at, now_usec)
	if not _backlog:
		_arrived_at = -1
	_backlog = false

func unseen() -> void:
	_text_at = -1
	_room_at = -1
	_arrived_at = -1
	_backlog = false

func add(path: String, usec: int, at_usec: int) -> void:
	_peaks[path] = maxi(_peaks[path], usec)
	var samples: PackedInt64Array = _samples[path]
	var taken_at: PackedInt64Array = _taken_at[path]
	if samples.size() < WINDOW:
		samples.append(usec)
		taken_at.append(at_usec)
	else:
		samples[_next[path]] = usec
		taken_at[_next[path]] = at_usec
	_samples[path] = samples
	_taken_at[path] = taken_at
	_next[path] = (_next[path] + 1) % WINDOW

func kept(path: String) -> Figures:
	return Figures.new(_samples[path])

func recent(path: String, now_usec: int) -> Figures:
	var inside := PackedInt64Array()
	for index: int in _samples[path].size():
		if _taken_at[path][index] >= now_usec - ROLLING_USEC:
			inside.append(_samples[path][index])
	return Figures.new(inside)

func count(path: String) -> int:
	return _samples[path].size()

func take_recent() -> Dictionary:
	var sample: Dictionary = {
		"send_us": _peaks[SEND], "show_us": _peaks[SHOW], "text_us": _peaks[TEXT], "room_us": _peaks[ROOM],
		"handle_us": _handle_peak, "poll_gap_us": _gap_peak,
		"packages": _packages, "output_chars": _output_chars, "backlogs": _backlogs, "unmatched": _unmatched
	}
	for path: String in PATHS:
		_peaks[path] = -1
	_handle_peak = -1
	_gap_peak = -1
	_packages = 0
	_output_chars = 0
	_backlogs = 0
	_unmatched = 0
	return sample

func clear() -> void:
	take_recent()
	activity_at = -1000000
	poll_packages = 0
	backed_up = false
	_drained_at = -1
	_looked_at = -1
	_looked_frame = -1
	for path: String in PATHS:
		_samples[path] = PackedInt64Array()
		_taken_at[path] = PackedInt64Array()
		_next[path] = 0
	late = 0
	skipped = 0
	gap_worst_usec = 0
	_input_at = -1
	unseen()

func ms_at(path: String, share: float) -> float:
	var sorted: PackedInt64Array = _samples[path].duplicate()
	sorted.sort()
	return HeldMeter.ms_at(sorted, share)

func ms_of(path: String) -> Array:
	var values: Array = []
	for usec: int in _samples[path]:
		values.append(usec / 1000.0)
	return values

func summary() -> Dictionary:
	var line: Dictionary = {}
	for path: String in PATHS:
		line[path + "_n"] = count(path)
		line[path + "_median_ms"] = ms_at(path, 0.5)
		line[path + "_p95_ms"] = ms_at(path, 0.95)
		line[path + "_worst_ms"] = ms_at(path, 1.0)
	line["send_late"] = late
	line["send_skipped"] = skipped
	line["heartbeat_gap_worst_ms"] = gap_worst_usec / 1000.0
	return line

func warning() -> String:
	var over: PackedStringArray = []
	for path: String in PATHS:
		var p95: float = ms_at(path, 0.95)
		if p95 * 1000.0 > LIMIT_USEC:
			over.append("%s p95 %.1f ms of %d" % [SAID[path], p95, count(path)])
	if late > 0:
		over.append("%d sends left a frame after their input" % late)
	if over.is_empty():
		return ""
	@warning_ignore("integer_division")
	return "WARNING delay over %d ms: %s" % [LIMIT_USEC / 1000, "; ".join(over)]
