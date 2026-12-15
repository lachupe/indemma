class_name SpellTouches
extends RefCounted

const TABLE: String = "res://data/audio/spell_touches.json"
const OPEN_HZ: float = 20000.0
const EASE: float = 0.2

class Touch:
	var serial: int
	var from: float = 0.0
	var until: float = 0.0
	var db: float = 0.0
	var buses: PackedStringArray = []
	var cutoff: float = OPEN_HZ

	func share(now: float) -> float:
		return clampf((now - from) / EASE, 0.0, 1.0) * clampf((until - now) / EASE, 0.0, 1.0)

var rows: Dictionary = {}
var live: Array[Touch] = []

func _init(table: Dictionary) -> void:
	rows = TypedRead.dict(table, "touches")

static func shipped() -> SpellTouches:
	return SpellTouches.new(TypedRead.dict_of(JsonFile.fixed(TABLE)))

func touch(cue: String, serial: int, now: float) -> bool:
	if serial < 0 or not rows.has(cue):
		return false
	for active: Touch in live:
		if active.serial == serial:
			return false
	var row: Dictionary = TypedRead.dict(rows, cue)
	var made := Touch.new()
	made.serial = serial
	made.from = now + TypedRead.num(row, "after_s")
	made.until = made.from + TypedRead.num(row, "seconds")
	made.db = TypedRead.num(row, "db")
	made.buses = TypedRead.strings(row, "buses")
	made.cutoff = TypedRead.num(row, "cutoff_hz") if row.has("cutoff_hz") else OPEN_HZ
	live.append(made)
	return true

func idle(now: float) -> bool:
	live = live.filter(func(made: Touch) -> bool: return made.until > now)
	return live.is_empty()

func db_of(bus: String, now: float) -> float:
	var lowest: float = 0.0
	for made: Touch in live:
		if made.buses.has(bus):
			lowest = minf(lowest, made.db * made.share(now))
	return lowest

func cutoff(now: float) -> float:
	var closed: float = 0.0
	var lowest: float = OPEN_HZ
	for made: Touch in live:
		if made.cutoff < OPEN_HZ and made.share(now) > 0.0:
			closed = maxf(closed, made.share(now))
			lowest = minf(lowest, made.cutoff)
	return OPEN_HZ * pow(lowest / OPEN_HZ, closed)

func forget() -> void:
	live.clear()
