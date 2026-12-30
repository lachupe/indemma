class_name DelayField
extends StatField

const CAP: float = 999.0
const NONE: String = "—"
const PATHS: Dictionary[String, String] = {DelayMeter.SEND: "Key press → sent", DelayMeter.TEXT: "MUME's text → drawn"}

var _delays: DelayMeter = null
var _now_usec: int = 0

func _init() -> void:
	super()
	name = "DelayField"
	show_delays(null, 0)

func show_delays(delays: DelayMeter, now_usec: int) -> void:
	_delays = delays
	_now_usec = now_usec
	show_reading("↑%s ms" % rolling(DelayMeter.SEND), "↓%s ms" % rolling(DelayMeter.TEXT), &"text", &"text")

func rolling(path: String) -> String:
	if _delays == null:
		return NONE
	var recent: DelayMeter.Figures = _delays.recent(path, _now_usec)
	return NONE if recent.count == 0 else "%d" % roundi(minf(recent.mean, CAP))

func widest_texts() -> PackedStringArray:
	return PackedStringArray(["↑999 ms", "↓999 ms", "↑— ms", "↓— ms"])

func words() -> String:
	return section(_delays, _now_usec)

static func section(delays: DelayMeter, now_usec: int) -> String:
	if delays == null:
		return "Delays: not measured yet"
	@warning_ignore("integer_division")
	var said: PackedStringArray = ["Delays in ms · the panel shows the mean of the last %d s" % (DelayMeter.ROLLING_USEC / 1000000)]
	for path: String in PATHS:
		said.append("%s" % PATHS[path])
		@warning_ignore("integer_division")
		said.append("  last %d s: %s" % [DelayMeter.ROLLING_USEC / 1000000, figures_line(delays.recent(path, now_usec))])
		said.append("  last %d: %s" % [DelayMeter.WINDOW, figures_line(delays.kept(path))])
	return "\n".join(said)

static func figures_line(figures: DelayMeter.Figures) -> String:
	if figures.count == 0:
		return "none yet"
	return "mean %.0f · P50 %.0f · P95 %.0f · P99 %.0f (%d)" % [figures.mean, figures.p50, figures.p95, figures.p99, figures.count]
