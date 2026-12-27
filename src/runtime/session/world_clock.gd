class_name WorldClock
extends Node

# The game's time of day, as well as this client can know it.
#
# MUME runs sixty times faster than real time: an hour is one tick, about a real minute, and a
# day is 24 real minutes. Two things say what time it is:
#
#   MMapper.Time.State  MMapper's clock: hour and minute, the month's dawn and dusk hours, the
#                       season and the moon. Trusted to move a sun once its `precision` is
#                       "hour" or better.
#   Event.Sun           MUME's own word as the sun changes: `rise` at the dawn hour, `light`
#                       an hour later, `set` at the dusk hour and `dark` an hour after that.
#
# Between messages the clock runs on by itself. With only the sun to go by, dawn and dusk are
# taken to be 6am and 6pm; every sun event puts the hour right again, so a guessed day is
# never more than half a day wrong and is corrected at the next change of light. Event.Moon
# says the moon rose or set, and nothing about how full it is.
#
# The moon is MMapper's model of it (MumeMoment): highest at `zenithMinute`, above the horizon
# for six hours either side of that, and as full as it is far from the sun -- full when it is
# highest at midnight, new when it is highest at noon, waxing while it is highest after noon.
# Its zenith comes four fifths of an hour later every day, a little at a time, so between
# messages it is moved on here too; Event.Moon's rise and set put it right, as the sun's
# events do the hour.
#
# Preview drives the same clock by hand, for looking at a time of day without a session.

signal changed

const DAWN_DEFAULT: int = 6
const DUSK_DEFAULT: int = 18
const SECONDS_PER_HOUR_DEFAULT: float = 60.0
const TWILIGHT_HOURS: float = 1.5
const TWILIGHT_SHARE: float = 0.25
const MINUTES_PER_DAY: float = 1440.0
## MMapper's synodic month, in MUME minutes: 29 days, 12 hours and 44 minutes.
const MINUTES_PER_MOON_CYCLE: float = 42524.0
## How far the moon's zenith moves per MUME minute.
const MOON_DRIFT: float = MINUTES_PER_DAY / MINUTES_PER_MOON_CYCLE
## The moon is up from six hours before its zenith to six hours after.
const MOON_HALF_DAY: float = 360.0

## Where the hour comes from: "none" until anything is known, "sun" while only Event.Sun
## anchors it, "clock" once MMapper.Time.State does, "preview" while driven by hand.
var source: String = "none"
## The hour of the day, 0 up to 24, with the minutes as its fraction.
var hour: float = 12.0
var dawn_hour: int = DAWN_DEFAULT
var dusk_hour: int = DUSK_DEFAULT
var seconds_per_hour: float = SECONDS_PER_HOUR_DEFAULT
## "winter", "spring", "summer", "autumn", or empty while unknown.
var season: String = ""
var month_name: String = ""
var day: int = 0
var year: int = 0
## MMapper's confidence in its clock, as MMapper.Time.State words it.
var precision: String = ""
## Whether the moon is above the horizon, and how much light it gives, 0 to 1. Only
## MMapper.Time.State knows how full it is; Event.Moon only says it rose or set.
var moon_up: bool = false
var moon_light: float = 0.0
## "east" … "west", or empty: which way the moonlight comes from.
var moon_position: String = ""
var moon_phase: String = ""
## When in the day the moon is highest, in minutes from midnight, or -1 while unknown.
var moon_zenith: float = -1.0
## MMapper's moon level: 0 new to 12 full, or -1 while unknown.
var moon_level: float = -1.0
var moon_waxing: bool = true
## The game's hour while a preview is showing something else, so that leaving the preview
## returns to what the game said.
var _game: Dictionary = {}
## Hours per real second added on top of the clock's own pace, for the time-lapse preview.
var lapse: float = 0.0
var preview_choice: StringName = &""
var held: bool = false

func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on_each([Protocol.EVENT_SUN, Protocol.EVENT_MOON, Protocol.MMAPPER_TIME_STATE], receive)

func receive(package: String, payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	match package:
		Protocol.EVENT_SUN:
			on_sun(str(fields.get("what", "")))
		Protocol.EVENT_MOON:
			on_moon(str(fields.get("what", "")))
		Protocol.MMAPPER_TIME_STATE:
			on_time(fields)

## MUME's own statement about the sun. It fixes the hour exactly, whatever was assumed.
func on_sun(what: String) -> void:
	var anchored: float = -1.0
	match what:
		"rise": anchored = dawn_hour
		"light": anchored = dawn_hour + 1
		"set": anchored = dusk_hour
		"dark": anchored = dusk_hour + 1
	if anchored < 0.0:
		return
	if previewing():
		_game["hour"] = anchored
		if str(_game.get("source", "none")) == "none": _game["source"] = "sun"
		return
	hour = anchored
	if source == "none": source = "sun"
	changed.emit()

func on_moon(what: String) -> void:
	if what != "rise" and what != "set":
		return
	var up: bool = what == "rise"
	# MUME's word fixes where the moon is: it rose six hours before its zenith, and it sets six
	# hours after. Only a clock that knows the hour can place the zenith from that.
	var zenith: float = -1.0
	if known() and not previewing():
		zenith = fposmod(hour * 60.0 + (MOON_HALF_DAY if up else -MOON_HALF_DAY), MINUTES_PER_DAY)
	if previewing():
		_game["moon_up"] = up
		return
	moon_up = up
	if zenith >= 0.0 and moon_zenith >= 0.0:
		moon_zenith = zenith
	# Without MMapper's model there is no telling how full it is: a middling moon.
	if moon_phase.is_empty(): moon_light = 0.5 if up else 0.0
	changed.emit()

func on_time(fields: Dictionary) -> void:
	var trusted: bool = str(fields.get("precision", "")) in ["hour", "minute"]
	var state: Dictionary = {
		"dawn_hour": int(fields.get("dawnHour", DAWN_DEFAULT)),
		"dusk_hour": int(fields.get("duskHour", DUSK_DEFAULT)),
		"seconds_per_hour": maxf(float(fields.get("secondsPerHour", SECONDS_PER_HOUR_DEFAULT)), 1.0),
		"season": str(fields.get("season", "")),
		"month_name": str(fields.get("monthName", "")),
		"day": TypedRead.int_of(fields, "day"),
		"year": TypedRead.int_of(fields, "year"),
		"precision": str(fields.get("precision", "")),
	}
	var moon: Dictionary = fields.get("moon", {}) if fields.get("moon") is Dictionary else {}
	if not moon.is_empty():
		var visibility: String = str(moon.get("visibility", "unknown"))
		state["moon_up"] = str(moon.get("position", "below")) != "below"
		# MMapper's moon runs 0 (new) to 12 (full); a dim moon still shows in the sky but
		# lights little, and one the model calls invisible lights nothing.
		var level: float = clampf(float(moon.get("level", 0)) / 12.0, 0.0, 1.0)
		state["moon_light"] = 0.0 if visibility == "invisible" else level
		state["moon_position"] = str(moon.get("position", ""))
		state["moon_phase"] = str(moon.get("phase", ""))
		state["moon_level"] = clampf(float(moon.get("level", 0)), 0.0, 12.0)
		state["moon_waxing"] = bool(moon.get("waxing", true))
		if moon.has("zenithMinute"):
			state["moon_zenith"] = fposmod(float(moon["zenithMinute"]), MINUTES_PER_DAY)
	if trusted:
		state["hour"] = float(int(fields.get("hour", 12))) + float(int(fields.get("minute", 0))) / 60.0
		state["source"] = "clock"
	if previewing():
		_game.merge(state, true)
		return
	for key: String in state:
		set(key, state[key])
	changed.emit()

## Moves the clock on by `delta` real seconds.
func advance(delta: float) -> void:
	if source == "none" or held:
		return
	var hours: float = maxf(delta, 0.0) * (1.0 / seconds_per_hour + lapse)
	hour = fposmod(hour + hours, 24.0)
	# A time-lapse only turns the sky; it does not run through the month.
	if moon_zenith >= 0.0 and lapse == 0.0:
		moon_zenith = fposmod(moon_zenith + hours * 60.0 * MOON_DRIFT, MINUTES_PER_DAY)
	if moon_zenith >= 0.0:
		moon_up = moon_arc() < 1.0

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"session.world_clock")
	process_frame_work(delta)
	FrameBudget.end(&"session.world_clock")

func process_frame_work(delta: float) -> void:
	advance(delta)

## Whether anything says what time it is. Without it the world keeps the overcast afternoon
## it has always had.
func known() -> bool:
	return source != "none"

func date_known() -> bool:
	return precision in ["day", "hour", "minute"] and not month_name.is_empty() and day > 0

func moon_known() -> bool:
	return date_known() and not previewing() and not moon_phase.is_empty() and moon_level >= 0.0

func next_moonrise() -> float:
	return _moon_passes(-MOON_HALF_DAY)

func next_moonset() -> float:
	return _moon_passes(MOON_HALF_DAY)

func _moon_passes(from_zenith: float) -> float:
	if not moon_known() or not known() or moon_zenith < 0.0:
		return -1.0
	var ahead: float = fposmod(moon_zenith + from_zenith - hour * 60.0, MINUTES_PER_DAY)
	return fposmod(hour + ahead / (1.0 - MOON_DRIFT) / 60.0, 24.0)

func previewing() -> bool:
	return source == "preview"

## "dawn", "day", "dusk" or "night", from the hour and this month's dawn and dusk.
## Whole game hours (MUME's ticks) until dusk while the sun is up, -1 at night or while the time is unknown (G.9).
func ticks_to_night() -> int:
	if not known() or hour < dawn_hour or hour >= dusk_hour:
		return -1
	return int(ceil(float(dusk_hour) - hour))

func phase() -> String:
	if hour >= dawn_hour and hour < dawn_hour + 1: return "dawn"
	if hour >= dawn_hour + 1 and hour < dusk_hour: return "day"
	if hour >= dusk_hour and hour < dusk_hour + 1: return "dusk"
	return "night"

## How much of the sun's light is in the sky: nothing at night, all of it by day, and a
## smooth hour-long change at each end -- the hour MUME itself calls dawn or dusk.
func daylight() -> float:
	if hour < dawn_hour or hour >= dusk_hour + 1: return 0.0
	if hour < dawn_hour + 1: return smoothstep(float(dawn_hour), float(dawn_hour + 1), hour)
	if hour < dusk_hour: return 1.0
	return 1.0 - smoothstep(float(dusk_hour), float(dusk_hour + 1), hour)

func twilight() -> float:
	var since_dark: float = fposmod(hour - float(dusk_hour + 1), 24.0)
	var night_length: float = fposmod(float(dawn_hour - dusk_hour - 1), 24.0)
	if since_dark >= night_length: return TWILIGHT_SHARE
	var from_the_sun: float = minf(since_dark, night_length - since_dark)
	return TWILIGHT_SHARE * (1.0 - smoothstep(0.0, TWILIGHT_HOURS, from_the_sun))

## How much the light is coloured by a sunrise or a sunset: most in the middle of the dawn
## and dusk hours, fading within an hour either side.
func warmth() -> float:
	var near_dawn: float = 1.0 - clampf(absf(hour - (dawn_hour + 0.5)) / 1.25, 0.0, 1.0)
	var near_dusk: float = 1.0 - clampf(absf(hour - (dusk_hour + 0.5)) / 1.25, 0.0, 1.0)
	return smoothstep(0.0, 1.0, maxf(near_dawn, near_dusk))

## How far along its path the sun is: 0 as it rises in the east at the start of the dawn hour,
## 1 as it sets in the west at the end of the dusk hour.
func sun_arc() -> float:
	return clampf((hour - dawn_hour) / float(dusk_hour + 1 - dawn_hour), 0.0, 1.0)

## The sun's path through the whole day, 0 to 2: as sun_arc() while it is up, then on under
## the northern horizon from 1 at the end of dusk to 2 at the next dawn.
func sun_arc_full() -> float:
	var day: float = float(dusk_hour + 1 - dawn_hour)
	var since_dawn: float = fposmod(hour - dawn_hour, 24.0)
	if since_dawn <= day:
		return since_dawn / day
	return 1.0 + (since_dawn - day) / maxf(24.0 - day, 1.0)

## The moon's path the same way, 0 to 2: rising in the east at 0, highest at 0.5, setting in
## the west at 1, and under the horizon from there to 2. From the zenith when MMapper gave
## one, else from its five bearings, else under the horizon.
func moon_arc() -> float:
	if moon_zenith >= 0.0:
		return fposmod(hour * 60.0 - (moon_zenith - MOON_HALF_DAY), MINUTES_PER_DAY) / (2.0 * MOON_HALF_DAY)
	if not moon_up:
		return 1.5
	return float({"east": 0.05, "southeast": 0.25, "south": 0.5, "southwest": 0.75, "west": 0.95}.get(moon_position, 0.5))

## How high the moon stands, 0 on the horizon to 1 at its highest, and 0 while it is down.
func moon_height() -> float:
	var arc: float = moon_arc()
	return sin(PI * arc) if arc < 1.0 else 0.0

## How much of the moon's face is lit, 0 new to 1 full: MMapper's level, or the light the
## moon gives when that is all that is known.
func moon_fullness() -> float:
	if moon_level >= 0.0:
		return moon_level / 12.0
	return moon_light

## The light the moon gives now: none while it is down, and less near the horizon.
func moon_glow() -> float:
	if not moon_up:
		return 0.0
	return moon_light * clampf(moon_height() * 3.0 + 0.2, 0.0, 1.0)

## MMapper's moon for a zenith: its level and whether it is waxing (MumeMoment::moonLevel).
static func moon_for_zenith(zenith: float) -> Dictionary:
	var z: float = fposmod(zenith, MINUTES_PER_DAY)
	return {"level": absf(12.0 - z / 60.0), "waxing": z >= MINUTES_PER_DAY / 2.0}

## The zenith that gives a moon `fullness` from 0 to 1, waxing or waning.
static func zenith_for(fullness: float, waxing: bool) -> float:
	var offset: float = (1.0 - clampf(fullness, 0.0, 1.0)) * 720.0
	return 0.0 + offset if not waxing else fposmod(-offset, MINUTES_PER_DAY)

func set_preview(preview_hour: float, moon: float = 0.5, choice: StringName = &"") -> void:
	if not previewing():
		_game = snapshot()
	preview_choice = choice
	source = "preview"
	hour = fposmod(preview_hour, 24.0)
	lapse = 0.0
	moon_up = moon > 0.0
	moon_light = clampf(moon, 0.0, 1.0)
	moon_position = "south" if moon_up else ""
	# A zenith an hour and a half ago: high, and a little past south.
	moon_zenith = fposmod(hour * 60.0 - 90.0, MINUTES_PER_DAY) if moon_up else fposmod(hour * 60.0 + 720.0, MINUTES_PER_DAY)
	var model: Dictionary = moon_for_zenith(moon_zenith)
	moon_level = clampf(moon * 12.0, 0.0, 12.0) if moon_up else float(model["level"])
	moon_waxing = bool(model["waxing"])
	moon_phase = ""
	changed.emit()

func set_moon_preview(fullness: float, waxing: bool, choice: StringName = &"") -> void:
	if not previewing():
		_game = snapshot()
	preview_choice = choice
	source = "preview"
	lapse = 0.0
	moon_zenith = zenith_for(fullness, waxing)
	var model: Dictionary = moon_for_zenith(moon_zenith)
	moon_level = float(model["level"])
	moon_waxing = bool(model["waxing"])
	moon_light = moon_level / 12.0
	moon_phase = ""
	# The darkest hour that has the moon well up: a crescent is only up in the evening or
	# before dawn, a full moon all night. A new moon is never up at night; its night is moonless.
	var best: float = 1.0
	var best_score: float = -INF
	for step: int in range(96 if fullness >= 0.08 else 0):
		var candidate: float = step * 0.25
		hour = candidate
		var height: float = moon_height()
		var score: float = height - 2.0 * daylight() - 0.6 * warmth()
		if height > 0.25 and score > best_score:
			best_score = score
			best = candidate
	hour = best
	moon_up = moon_arc() < 1.0
	moon_position = "south" if moon_up else ""
	changed.emit()

func hold(wanted: bool) -> void:
	held = wanted and previewing()

func set_time_lapse(seconds: float = 120.0, choice: StringName = &"") -> void:
	preview_choice = choice
	held = false
	if not previewing():
		_game = snapshot()
		source = "preview"
		if not bool(_game.get("known", false)): hour = dawn_hour - 1.0
	lapse = 24.0 / maxf(seconds, 1.0)
	if moon_light <= 0.0:
		moon_up = true
		moon_light = 0.6
		moon_position = "south"
	if moon_zenith < 0.0:
		# A gibbous moon, highest after midnight: up for most of the night the lapse shows.
		moon_zenith = 90.0
		moon_level = float(moon_for_zenith(moon_zenith)["level"])
		moon_waxing = false
	changed.emit()

## Back to the game's own time, as it stands now.
func stop_preview() -> void:
	if not previewing():
		return
	var elapsed: float = (Time.get_ticks_msec() - int(_game.get("taken_msec", Time.get_ticks_msec()))) / 1000.0
	restore(_game)
	preview_choice = &""
	held = false
	if known(): advance(elapsed)
	lapse = 0.0
	_game = {}
	changed.emit()

## Nothing is observed any more once the link is gone, so nothing is claimed either.
func clear() -> void:
	var empty := {"source": "none", "hour": 12.0, "dawn_hour": DAWN_DEFAULT,
		"dusk_hour": DUSK_DEFAULT, "seconds_per_hour": SECONDS_PER_HOUR_DEFAULT, "season": "",
		"month_name": "", "day": 0, "year": 0, "precision": "", "moon_up": false, "moon_light": 0.0,
		"moon_position": "", "moon_phase": "", "moon_zenith": -1.0, "moon_level": -1.0,
		"moon_waxing": true}
	if previewing():
		_game = empty
		_game["taken_msec"] = Time.get_ticks_msec()
		return
	restore(empty)
	changed.emit()

## A short account for tooltips: "3pm, day · waxing-gibbous moon", or "" while unknown.
func describe() -> String:
	if not known():
		return ""
	var whole: int = int(floor(hour))
	var twelve: int = 12 if whole % 12 == 0 else whole % 12
	var text: String = "%d%s, %s" % [twelve, "am" if whole < 12 else "pm", phase()]
	if source == "sun": text += " (from the sun)"
	if not season.is_empty(): text += " · " + season
	if moon_up and moon_light > 0.0:
		text += " · %s moon" % (moon_phase if not moon_phase.is_empty() else "a")
	return text

func snapshot() -> Dictionary:
	return {"source": source, "hour": hour, "dawn_hour": dawn_hour, "dusk_hour": dusk_hour,
		"seconds_per_hour": seconds_per_hour, "season": season, "month_name": month_name, "day": day, "year": year,
		"precision": precision, "moon_up": moon_up, "moon_light": moon_light,
		"moon_position": moon_position, "moon_phase": moon_phase, "moon_zenith": moon_zenith,
		"moon_level": moon_level, "moon_waxing": moon_waxing, "known": known(),
		"taken_msec": Time.get_ticks_msec()}

func restore(state: Dictionary) -> void:
	for key: String in state:
		if key in ["known", "taken_msec"]: continue
		set(key, state[key])
