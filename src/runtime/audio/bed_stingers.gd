class_name BedStingers
extends RefCounted

const FIELD: String = "stingers"
const DAY: String = "day"
const NIGHT: String = "night"
const DUSK: float = 0.5
const WEATHER: String = "weather"
const SEASONS: String = "seasons"
const DRY: String = "dry"
const WET: String = "wet"
const FALLING: Array[String] = ["rain", "storm", "snow"]
const SPAN: float = 4294967296.0

class Stinger:
	var key: String = ""
	var sound: String = ""
	var every: float = 0.0
	var gap: float = 0.0
	var near: float = 0.0
	var far: float = 0.0
	var span: float = 0.0
	var gain: float = 1.0

	func wait(rng: RandomNumberGenerator) -> float:
		return gap + (every - gap) * -log(BedStingers.open_unit(rng))

class Moment:
	var daylight: float = 1.0
	var sky: String = ""
	var season: String = ""
	var off: PackedStringArray = []
	var layer_on: bool = true

var catalogue: SoundCatalogue
var held: Array[Stinger] = []
var held_bed: String = ""
var held_day: bool = true
var held_wet: bool = false
var held_season: String = ""
var held_valid: bool = false
var layer_on: bool = true
var off: PackedStringArray = []

func _init(sounds: SoundCatalogue) -> void:
	catalogue = sounds

func read_settings(settings: SoundSettings) -> void:
	var next_on: bool = settings.on(SoundSettings.STINGERS_ON) if settings != null else true
	var next_off: PackedStringArray = settings.list(SoundSettings.STINGERS_OFF) if settings != null else PackedStringArray()
	if next_on != layer_on or next_off != off:
		layer_on = next_on
		off = next_off
		held_valid = false

func for_sky(bed: String, daylight: float, sky: String = "", season: String = "") -> Array[Stinger]:
	var is_day: bool = daylight >= DUSK
	var is_wet: bool = wet(sky)
	if held_valid and bed == held_bed and is_day == held_day and is_wet == held_wet and season == held_season:
		return held
	held_valid = true
	held_bed = bed
	held_day = is_day
	held_wet = is_wet
	held_season = season
	var moment := Moment.new()
	moment.daylight = daylight
	moment.sky = sky
	moment.season = season
	moment.layer_on = layer_on
	moment.off = off
	held = BedStingers.of(catalogue, bed, moment)
	return held

func at(bed: String, moment: Moment) -> Array[Stinger]:
	if layer_on != moment.layer_on or off != moment.off:
		layer_on = moment.layer_on
		off = moment.off
		held_valid = false
	return for_sky(bed, moment.daylight, moment.sky, moment.season)

static func moment_of(daylight: float, sky: String = "", season: String = "", settings: SoundSettings = null) -> Moment:
	var made := Moment.new()
	made.daylight = daylight
	made.sky = sky
	made.season = season
	if settings != null:
		made.layer_on = settings.on(SoundSettings.STINGERS_ON)
		made.off = settings.list(SoundSettings.STINGERS_OFF)
	return made

static func of(catalogue: SoundCatalogue, bed: String, moment: Moment) -> Array[Stinger]:
	var out: Array[Stinger] = []
	if bed.is_empty() or not moment.layer_on:
		return out
	var rows: Array = TypedRead.arr(catalogue.entry(bed), FIELD)
	for index: int in rows.size():
		var row: Dictionary = TypedRead.dict_of(rows[index])
		if not heard_at(TypedRead.text(row, "when"), moment.daylight) or not heard_in(TypedRead.text(row, WEATHER), moment.sky) \
				or not heard_by(TypedRead.strings(row, SEASONS), moment.season) or moment.off.has(TypedRead.text(row, "sound")):
			continue
		var made := Stinger.new()
		made.key = "%s#%d" % [bed, index]
		made.sound = TypedRead.text(row, "sound")
		made.every = TypedRead.num(row, "every_s")
		made.gap = TypedRead.num(row, "gap_s")
		made.near = TypedRead.num(row, "near")
		made.far = TypedRead.num(row, "far")
		made.span = TypedRead.num(row, "span_s")
		made.gain = db_to_linear(TypedRead.num(row, "gain_db"))
		out.append(made)
	return out

static func owner(catalogue: SoundCatalogue, wanted: String) -> String:
	var at: String = wanted
	var seen: Dictionary[String, bool] = {}
	while not at.is_empty() and catalogue.has(at) and not seen.has(at):
		if catalogue.entry(at).has(FIELD) or not catalogue.files(at).is_empty():
			return at
		seen[at] = true
		at = TypedRead.text(catalogue.entry(at), "fallback")
	return ""

static func open_unit(rng: RandomNumberGenerator) -> float:
	return (float(rng.randi()) + 1.0) / SPAN

static func sounds_of(sounds: SoundCatalogue) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in sounds.sounds:
		for row: Variant in TypedRead.arr(sounds.entry(id), FIELD):
			var sound: String = TypedRead.text(TypedRead.dict_of(row), "sound")
			if not sound.is_empty() and not out.has(sound):
				out.append(sound)
	out.sort()
	return out

static func wet(sky: String) -> bool:
	return sky in FALLING

static func heard_in(weather: String, sky: String) -> bool:
	match weather:
		DRY:
			return not wet(sky)
		WET:
			return wet(sky)
	return true

static func heard_by(seasons: PackedStringArray, season: String) -> bool:
	return seasons.is_empty() or season.is_empty() or seasons.has(season)

static func heard_at(when: String, daylight: float) -> bool:
	match when:
		DAY:
			return daylight >= DUSK
		NIGHT:
			return daylight < DUSK
	return true
