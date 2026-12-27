class_name GameClockLabel
extends Label

# MUME's game time in the top-right corner (docs/specs/hud-v1.md §6, "Minimap and game time"; the mockup's "14:35 · Day"),
# right-aligned to the window's edge. From WorldClock only, never the computer's clock, and no command is sent for
# it. Only the precision the clock has: "14:35" where MMapper's clock is to the minute, "3pm" to the hour, "about 3pm"
# where the hour comes from the sun alone or MMapper's clock is no better than the day, "Time unknown" while nothing says. The phase word
# (Dawn, Day, Dusk, Night) after it. The clock's longer account (season, moon) is the hint.

## MMapper's precision words (MumeClock: unset, day, hour, minute): "minute" is to the minute, "hour" to the hour;
## anything else, and an hour from the sun alone, is approximate.
const UNKNOWN_TEXT: String = "Time unknown"

var clock: WorldClock

func _init() -> void:
	name = "GameClock"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	add_theme_constant_override("outline_size", 4)
	HudStyle.tint(self, &"text")
	text = UNKNOWN_TEXT

func bind(source: WorldClock) -> void:
	if clock != null and clock.changed.is_connected(refresh):
		clock.changed.disconnect(refresh)
	clock = source
	if clock != null:
		clock.changed.connect(refresh)
	refresh()

## What the label says for a clock state: `known`, the `hour` (0-24), where it comes from, MMapper's precision, the
## phase word.
static func words(known: bool, hour: float, source: String, precision: String, phase: String) -> String:
	if not known:
		return UNKNOWN_TEXT
	var minute_of_day: int = floori(snappedf(hour * 60.0, 0.001))
	var whole: int = posmod(floori(minute_of_day / 60.0), 24)
	var said: String
	var about: String = spoken(whole)
	if source != "sun" and precision.to_lower() == "hour":
		said = about
	elif source == "sun" or (source != "preview" and precision.to_lower() != "minute"):
		said = "about " + about
	else:
		said = "%02d:%02d" % [whole, minute_of_day % 60]
	return "%s · %s" % [said, phase.capitalize()] if not phase.is_empty() else said

static func spoken(at: int) -> String:
	var whole: int = posmod(at, 24)
	return "%d%s" % [12 if whole % 12 == 0 else whole % 12, "am" if whole < 12 else "pm"]

static func words_of(told: WorldClock) -> String:
	return words(told.known(), told.hour, told.source, told.precision, told.phase())

func refresh() -> void:
	if clock == null:
		text = UNKNOWN_TEXT
		return
	var shown: String = words_of(clock)
	if shown != text:
		text = shown
	KeyHints.set_hint(self, clock.describe())

var _since: float = 0.0

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.game_clock_label")
	process_frame_work(delta)
	FrameBudget.end(&"hud.game_clock_label")

func process_frame_work(delta: float) -> void:
	_since += delta
	if _since >= 1.0:
		_since = 0.0
		refresh()
