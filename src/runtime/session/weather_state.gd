class_name WeatherState
extends Node

# The weather where the body is, as MUME reports it.
#
# MUME's weather belongs to a place -- a zone, not the world -- and MUME only ever says what it
# is where the character stands (docs/current/water-sky-weather.md, "Weather"). It says so in GMCP Char.Vitals, with the
# symbols its prompt uses, and only when one of them changes:
#
#     weather  " " clear   "~" cloudy   "'" rain   "\"" heavy rain   "*" snow   null: no sky
#     fog      null none   "-" light    "=" dense
#     light    "*" sunlight   ")" moonlight   "o" darkness   "!" a carried light
#
# Event.Darkness tracks the Necromancer's clouds over the body's zone: start, grow, shrink,
# end-soon, end. Everything else MUME says about the weather is prose -- lightning seen,
# thunder heard, fog drifting in from a side, a storm that brings snow, frost and ice -- which
# MMapper reads (WeatherLines) and publishes as MMapper.Weather.Event, and the ground where the
# body stands as MMapper.Weather.Ground: snow, frost and ice, complete at each room display.
# The <weather> elements themselves still arrive as MMapper.Xml.Element too, and are only
# counted here.
#
# A storm with snow in it is a blizzard. MUME's symbols cannot say so -- a storm is heavy
# rain, `*` is snow -- but its lines do ("The sky cracks and booms, and snow falls on you."),
# and lightning seen while it snows means the same.
#
# Preview replaces all of it by hand, to look at a sky without a session.

signal changed
## A <weather> line from MUME, as MMapper.Xml.Element carried it.
signal weather_line(text: String)
## One of MMapper.Weather.Event's: `kind` lightning, thunder, fog, storm, snow, frost, ice,
## darkness or unknown, with the fields that kind has (see the protocol spec).
signal weather_event(event: Dictionary)
## MMapper.Weather.Ground: `snow`, `frost`, `ice`, `entered` and the `room` it was seen in.
signal ground_changed(ground: Dictionary)

const SKIES: Dictionary = {" ": "clear", "~": "cloudy", "'": "rain", "\"": "storm", "*": "snow"}
const FOGS: Dictionary = {"-": "light", "=": "dense"}
const LIGHTS: Dictionary = {"*": "sun", ")": "moon", "o": "dark", "!": "artificial"}
const DARKNESS: PackedStringArray = ["start", "grow", "shrink", "end-soon"]

## Whether MUME has said anything about the weather at all.
var known: bool = false
## "clear", "cloudy", "rain", "storm" or "snow": the sky where the body is, or, while it
## cannot see the sky, the last one it could.
var sky: String = "clear"
## Whether the body can see the sky. MUME's weather is null where it cannot.
var exposed: bool = true
## "none", "light" or "dense".
var fog: String = "none"
## "sun", "moon", "dark", "artificial", or empty until MUME says.
var light: String = ""
## The Necromancer's Darkness over the body's zone: "none", or the last of start, grow,
## shrink and end-soon.
var darkness: String = "none"
## When the sky last changed, as Time.get_ticks_msec(), for "raining for three minutes".
var sky_since_msec: int = 0
## Whether the storm, or the snow, is a snowstorm: MUME's lines said snow falls in it.
var storm_snow: bool = false
## The side fog was last seen drifting in from, while it is light; MUME picks it at random.
var fog_from: String = ""
## The last MMapper.Weather.Event and MMapper.Weather.Ground.
var last_event: Dictionary = {}
var ground: Dictionary = {}
## The game's weather while a preview shows something else.
var _game: Dictionary = {}
var _previewing: bool = false
## MUME's <weather> lines seen, and the latest, for the stub.
var weather_lines: int = 0
var last_weather_line: String = ""

func listen(link: MumeLink, xml: XmlStream = null) -> void:
	PackageRouter.of(link).on_each([Protocol.CHAR_VITALS, Protocol.EVENT_DARKNESS, Protocol.MMAPPER_WEATHER_EVENT,
		Protocol.MMAPPER_WEATHER_GROUND], receive)
	if xml != null:
		xml.element_received.connect(on_element)

func receive(package: String, payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	match package:
		Protocol.CHAR_VITALS:
			on_vitals(fields)
		Protocol.EVENT_DARKNESS:
			on_darkness(str(fields.get("what", "")))
		Protocol.MMAPPER_WEATHER_EVENT:
			on_event(fields)
		Protocol.MMAPPER_WEATHER_GROUND:
			on_ground(fields)

## Char.Vitals carries only what changed, so a key that is absent says nothing, while a key
## that is present and null does: no fog, or no sky.
func on_vitals(fields: Dictionary) -> void:
	var state: Dictionary = {}
	if fields.has("weather"):
		var symbol: Variant = fields["weather"]
		if symbol == null:
			state["exposed"] = false
		else:
			state["exposed"] = true
			state["sky"] = str(SKIES.get(str(symbol), "clear"))
	if fields.has("fog"):
		var symbol: Variant = fields["fog"]
		state["fog"] = "none" if symbol == null else str(FOGS.get(str(symbol), "none"))
	if fields.has("light") and fields["light"] != null:
		state["light"] = str(LIGHTS.get(str(fields["light"]), ""))
	if state.is_empty():
		return
	apply(state)

func on_darkness(what: String) -> void:
	if what == "end":
		apply({"darkness": "none"})
	elif what in DARKNESS:
		apply({"darkness": what})

func apply(state: Dictionary) -> void:
	if _previewing:
		_game.merge(state, true)
		_game["known"] = true
		if state.has("sky") and not str(state["sky"]) in ["storm", "snow"]: _game["storm_snow"] = false
		return
	var before: String = sky
	for key: String in state:
		set(key, state[key])
	known = true
	if sky != before: sky_since_msec = Time.get_ticks_msec()
	# A clear sky, cloud or rain ends a snowstorm; a storm or snow may go on being one.
	if not sky in ["storm", "snow"]: storm_snow = false
	changed.emit()

## One of MMapper's readings of MUME's weather lines. A storm says what falls in it, and
## lightning seen while it snows is a snowstorm too; the rest is passed on, for the light
## (lightning) and whatever else wants it.
func on_event(fields: Dictionary) -> void:
	if fields.is_empty():
		return
	last_event = fields
	var kind: String = str(fields.get("kind", ""))
	var falling: String = str(fields.get("precipitation", ""))
	var state: Dictionary = {}
	match kind:
		"storm":
			if falling == "snow": state["storm_snow"] = true
			elif falling == "rain": state["storm_snow"] = false
		"lightning":
			var current_sky: String = str(_game.get("sky", sky)) if _previewing else sky
			if str(fields.get("level", "")) != "none" and current_sky == "snow":
				state["storm_snow"] = true
		"fog":
			var level: String = str(fields.get("level", ""))
			if level == "light": state["fog_from"] = str(fields.get("direction", ""))
			elif level == "none": state["fog_from"] = ""
	if not state.is_empty():
		if _previewing:
			_game.merge(state, true)
		else:
			for key: String in state:
				set(key, state[key])
			changed.emit()
	weather_event.emit(fields)

## The ground where the body stands. Not previewed here: GroundCover previews the ground.
func on_ground(fields: Dictionary) -> void:
	ground = fields
	ground_changed.emit(fields)

## Whether snow is being driven by a storm where the body is.
func blizzard() -> bool:
	return storm_snow and sky in ["storm", "snow"]

## MUME's <weather> lines as elements. MMapper reads them into MMapper.Weather.Event, which is
## what anything should act on; these are only counted, so the feed's shape stays visible.
func on_element(element: Dictionary) -> void:
	if XmlStream.tag(element) != "weather":
		return
	weather_lines += 1
	last_weather_line = AnsiText.plain(XmlStream.text(element)).strip_edges()
	weather_line.emit(last_weather_line)

## How far the Necromancer's clouds cover the sky, 0 to 1.
func darkness_weight() -> float:
	match darkness:
		"start": return 0.85
		"grow": return 1.0
		"shrink": return 0.7
		"end-soon": return 0.4
	return 0.0

## How much the cloud takes from the sun, 0 to 1. A blizzard is all cloud.
func cloud_cover() -> float:
	if blizzard(): return 1.0
	match sky:
		"cloudy": return 0.55
		"rain": return 0.8
		"storm": return 1.0
		"snow": return 0.75
	return 0.0

## How thick the fog is, 0 to 1.
func fog_weight() -> float:
	match fog:
		"light": return 0.55
		"dense": return 1.0
	return 0.0

func previewing() -> bool:
	return _previewing

## Shows chosen weather instead of the game's, until stop_preview(). An empty value keeps
## whatever is shown now, so the sky, the fog and the darkness can be tried one at a time.
## "blizzard" is snow in a storm.
func set_preview(preview_sky: String = "", preview_fog: String = "", preview_darkness: String = "") -> void:
	if not _previewing:
		_game = snapshot()
		_previewing = true
	if not preview_sky.is_empty():
		var wanted: String = "snow" if preview_sky == "blizzard" else preview_sky
		if sky != wanted: sky_since_msec = Time.get_ticks_msec()
		sky = wanted
		storm_snow = preview_sky == "blizzard"
	if not preview_fog.is_empty(): fog = preview_fog
	if not preview_darkness.is_empty(): darkness = preview_darkness
	exposed = true
	known = true
	changed.emit()

func stop_preview() -> void:
	if not _previewing:
		return
	_previewing = false
	for key: String in _game:
		set(key, _game[key])
	_game = {}
	changed.emit()

## Nothing is observed any more once the link is gone, so nothing is claimed either.
func clear() -> void:
	var empty := {"known": false, "sky": "clear", "exposed": true, "fog": "none", "light": "",
		"darkness": "none", "sky_since_msec": 0, "storm_snow": false, "fog_from": "",
		"last_event": {}, "ground": {}}
	if _previewing:
		_game = empty
		return
	for key: String in empty:
		set(key, empty[key])
	changed.emit()

## A short account for tooltips: "rain, light fog", or "" while MUME has said nothing.
func describe() -> String:
	if not known:
		return ""
	var parts: PackedStringArray = []
	var shown_sky: String = "blizzard" if blizzard() else sky
	parts.append(shown_sky if exposed else "no sky here (last: %s)" % shown_sky)
	if fog != "none": parts.append(fog + " fog")
	if darkness != "none": parts.append("the Darkness")
	return ", ".join(parts)

func snapshot() -> Dictionary:
	return {"known": known, "sky": sky, "exposed": exposed, "fog": fog, "light": light,
		"darkness": darkness, "sky_since_msec": sky_since_msec, "storm_snow": storm_snow,
		"fog_from": fog_from}
