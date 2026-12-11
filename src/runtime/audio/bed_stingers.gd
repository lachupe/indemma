class_name BedStingers
extends RefCounted

const FIELD: String = "stingers"
const DAY: String = "day"
const NIGHT: String = "night"
const DUSK: float = 0.5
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

var catalogue: SoundCatalogue
var held_bed: String = ""
var held_day: bool = true
var held: Array[Stinger] = []

func _init(sounds: SoundCatalogue) -> void:
	catalogue = sounds

func at(bed: String, daylight: float) -> Array[Stinger]:
	var day: bool = daylight >= DUSK
	if bed != held_bed or day != held_day:
		held_bed = bed
		held_day = day
		held = BedStingers.of(catalogue, bed, daylight)
	return held

static func of(catalogue: SoundCatalogue, bed: String, daylight: float) -> Array[Stinger]:
	var out: Array[Stinger] = []
	if bed.is_empty():
		return out
	var rows: Array = TypedRead.arr(catalogue.entry(bed), FIELD)
	for index: int in rows.size():
		var row: Dictionary = TypedRead.dict_of(rows[index])
		if not heard_at(TypedRead.text(row, "when"), daylight):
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

static func heard_at(when: String, daylight: float) -> bool:
	match when:
		DAY:
			return daylight >= DUSK
		NIGHT:
			return daylight < DUSK
	return true
