class_name BedPlayer
extends Node

const FADE: float = 5.0
const WEATHER: Dictionary[String, String] = {"rain": "weather.rain", "storm": "weather.storm", "snow": "weather.snow"}

class Mix:
	var bed: String = ""
	var night: String = ""
	var weather: String = ""
	var muffled: String = ""
	var day_gain: float = 1.0
	var night_gain: float = 0.0
	var stingers: Array[BedStingers.Stinger] = []

var engine: SoundEngine
var ports: Contexts
var sounds: SoundCatalogue
var choice: BedChoice
var stinging: BedStingers
var bed: LoopVoices
var night: LoopVoices
var weather: LoopVoices
var muffled: LoopVoices
var places: PlaceBed
var place: LoopVoices
var heard: PlaceBed.Heard = PlaceBed.Heard.new()
var place_share: float = 0.0
var since: float = 0.0
var room: String = ""
var map: MapCatalogue = null
var chosen: String = ""
var stinger_bed: String = ""
var now: Mix = Mix.new()
var _mixed: Array = []

func _init(owner_engine: SoundEngine, contexts: Contexts, catalogue: SoundCatalogue = null, table: BedChoice = null,
		place_table: PlaceBed = null) -> void:
	name = "Beds"
	engine = owner_engine
	ports = contexts
	sounds = catalogue if catalogue != null else owner_engine.catalogue()
	choice = table if table != null else BedChoice.shipped(sounds)
	places = place_table if place_table != null else PlaceBed.shipped(sounds)
	stinging = BedStingers.new(sounds)
	stinging.read_settings(engine.settings)
	engine.settings.changed.connect(on_setting)
	bed = layer(SoundMix.AMBIENCE, "Bed", day_part)
	night = layer(SoundMix.AMBIENCE, "Night")
	weather = layer(SoundMix.AMBIENCE, "Weather")
	muffled = layer(SoundMix.MUFFLED, "WeatherMuffled")
	place = layer(SoundMix.AMBIENCE, "Place")

func layer(bus: StringName, label: String, gains: Callable = Callable()) -> LoopVoices:
	var voices := LoopVoices.new(engine, bus, label, recording_path, gains if gains.is_valid() else sounds.gain_of)
	add_child(voices)
	return voices

func on_setting(key: StringName) -> void:
	if key == SoundSettings.STINGERS_ON or key == SoundSettings.STINGERS_OFF:
		stinging.read_settings(engine.settings)

func renew() -> void:
	for layer_voices: LoopVoices in [bed, night, weather, muffled, place]:
		layer_voices.renew()

func recording_path(id: String) -> String:
	return sounds.resolve(id, engine.available).path

static func mix(catalogue: SoundCatalogue, wanted: String, daylight: float, sky: String, exposed: bool) -> Mix:
	var out := Mix.new()
	out.bed = catalogue.playable(wanted)
	out.night = catalogue.playable(catalogue.night_of(out.bed))
	out.day_gain = sin(clampf(daylight, 0.0, 1.0) * PI * 0.5)
	out.night_gain = sin(clampf(1.0 - daylight, 0.0, 1.0) * PI * 0.5)
	var falling: String = catalogue.playable(str(WEATHER.get(sky, "")))
	if exposed:
		out.weather = falling
	elif catalogue.roofed(wanted):
		out.muffled = falling
	return out

func _process(delta: float) -> void:
	FrameBudget.begin(&"audio.beds")
	tick(delta)
	FrameBudget.end(&"audio.beds")

func tick(delta: float) -> void:
	if engine.silent or ports.map.loading():
		return
	var here: String = RoomHearing.listener_room(ports.body_view)
	var catalogue: MapCatalogue = ports.map.catalogue()
	since += delta
	var moved: bool = here != room or catalogue != map
	if moved:
		room = here
		map = catalogue
		chosen = choice.bed_of(catalogue, here)
		stinger_bed = BedStingers.owner(sounds, chosen)
	if moved or since >= RoomHearing.PICK_EVERY:
		since = 0.0
		var before: String = heard.sound
		var doors := ports.session.readers.doors as RoomHearing.DoorStateScript
		heard = places.heard(catalogue, here, doors, ports.map.window(), engine.listener.global_position)
		if heard.sound != before:
			place_share = heard.share
	var readers: SessionReaders = ports.session.readers
	var clock: WorldClock = readers.world_clock
	var sky: WeatherState = readers.weather
	var daylight: float = clock.daylight() if clock != null else 1.0
	var falling: String = sky.sky if sky != null else ""
	var exposed: bool = sky.exposed if sky != null else true
	var mixed: Array = [sounds, sounds.version, chosen, daylight, falling, exposed]
	if mixed != _mixed:
		_mixed = mixed
		now = mix(sounds, chosen, daylight, falling, exposed)
	now.stingers = stinging.for_sky(stinger_bed, daylight, falling, clock.season if clock != null else "")
	bed.fade.want(now.bed)
	night.fade.want(now.night)
	weather.fade.want(now.weather)
	muffled.fade.want(now.muffled)
	place.fade.want(heard.sound)
	place_share = move_toward(place_share, heard.share, delta / PlaceBed.GLIDE)
	var off: bool = SoundMix.ambience_off(engine.settings)
	bed.tick(delta, fade_of(now.bed), 1.0, off)
	night.tick(delta, fade_of(now.night), now.night_gain, off)
	weather.tick(delta, fade_of(now.weather), 1.0, off)
	muffled.tick(delta, fade_of(now.muffled), 1.0, off)
	place.tick(delta, fade_of(heard.sound), place_share * places.by_night(heard.sound, daylight), off)

func day_part(id: String) -> float:
	var night_falls: bool = not sounds.playable(sounds.night_of(id)).is_empty()
	return sounds.gain_of(id) * (now.day_gain if night_falls else 1.0)

func fade_of(id: String) -> float:
	var seconds: float = sounds.fade_of(id)
	return seconds if seconds > 0.0 else FADE
