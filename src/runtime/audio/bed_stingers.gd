class_name BedStingers
extends RefCounted

const FIELD: String = "stingers"
const DAY: String = "day"
const NIGHT: String = "night"
const DUSK: float = 0.5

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
		return gap + (every - gap) * -log(1.0 - rng.randf())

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

static func heard_at(when: String, daylight: float) -> bool:
	match when:
		DAY:
			return daylight >= DUSK
		NIGHT:
			return daylight < DUSK
	return true
