class_name WeatherState
extends Node


signal changed
signal weather_line(text: String)
signal weather_event(event: Dictionary)
signal ground_changed(ground: Dictionary)

const SKIES: Dictionary = {" ": "clear", "~": "cloudy", "'": "rain", "\"": "storm", "*": "snow"}
const FOGS: Dictionary = {"-": "light", "=": "dense"}
const LIGHTS: Dictionary = {"*": "sun", ")": "moon", "o": "dark", "!": "artificial"}
const DARKNESS: PackedStringArray = ["start", "grow", "shrink", "end-soon"]

var known: bool = false
var sky: String = "clear"
var exposed: bool = true
var fog: String = "none"
var light: String = ""
var darkness: String = "none"
var sky_since_msec: int = 0
var storm_snow: bool = false
var fog_from: String = ""
var last_event: Dictionary = {}
var ground: Dictionary = {}
var _game: Dictionary = {}
var _previewing: bool = false
var preview_choice: StringName = &""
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

func light_symbol() -> String:
	var symbol: Variant = LIGHTS.find_key(light)
	return "" if symbol == null else str(symbol)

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
	if not sky in ["storm", "snow"]: storm_snow = false
	changed.emit()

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

func on_ground(fields: Dictionary) -> void:
	ground = fields
	ground_changed.emit(fields)

func blizzard() -> bool:
	return storm_snow and sky in ["storm", "snow"]

func on_element(element: Dictionary) -> void:
	if XmlStream.tag(element) != "weather":
		return
	weather_lines += 1
	last_weather_line = AnsiText.plain(XmlStream.text(element)).strip_edges()
	weather_line.emit(last_weather_line)

func darkness_weight() -> float:
	match darkness:
		"start": return 0.85
		"grow": return 1.0
		"shrink": return 0.7
		"end-soon": return 0.4
	return 0.0

func cloud_cover() -> float:
	if blizzard(): return 1.0
	match sky:
		"cloudy": return 0.55
		"rain": return 0.8
		"storm": return 1.0
		"snow": return 0.75
	return 0.0

func fog_weight() -> float:
	match fog:
		"light": return 0.55
		"dense": return 1.0
	return 0.0

func previewing() -> bool:
	return _previewing

func set_preview(preview_sky: String = "", preview_fog: String = "", preview_darkness: String = "",
		choice: StringName = &"") -> void:
	preview_choice = choice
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
	preview_choice = &""
	for key: String in _game:
		set(key, _game[key])
	_game = {}
	changed.emit()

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
