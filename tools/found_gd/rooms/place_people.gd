class_name PlacePeople
extends RefCounted


const FILE: String = BakeFolder.PEOPLE
const HELD: StringName = &"place_people"
const KIT_CULTURES: Dictionary = {"mannish": "mannish", "dunland": "dunlending", "hobbit": "hobbit", "dwarven": "dwarven", "orc": "orcish",
	"elven": "elven", "dunedain": "numenorean", "troll": "trollish", "silvan": "silvan", "rohan": "mannish", "beorning": "mannish", "ent": ""}
const PLACE_LEVELS: Array[String] = ["area", "region", "shire"]

static var _lock: Mutex = Mutex.new()
static var _given: Variant = null
static var _index: Dictionary = {}
static var _index_of: Array = []

static func path(catalogue: MapCatalogue) -> String:
	var given: String = BakeLoad.argument("people")
	return BakeFolder.in_map(catalogue, FILE) if given.is_empty() else given

static func use_record(record: Dictionary) -> void:
	_lock.lock()
	_given = record.duplicate(true)
	_index_of = []
	_lock.unlock()

static func reset() -> void:
	_lock.lock()
	_given = null
	_index_of = []
	_lock.unlock()

static func record(catalogue: MapCatalogue) -> Dictionary:
	_lock.lock()
	var found: Dictionary = {}
	if _given is Dictionary:
		found = _given as Dictionary
	elif catalogue.has_meta(HELD):
		found = catalogue.get_meta(HELD) as Dictionary
	else:
		var parsed: Variant = WorldPack.read(path(catalogue))
		if parsed is Dictionary and (parsed as Dictionary).get("people") is Dictionary and (parsed as Dictionary).get("by") is Dictionary:
			found = parsed
		catalogue.set_meta(HELD, found)
	_lock.unlock()
	return found

static func _rooms(catalogue: MapCatalogue) -> Dictionary:
	var stamp: Array = [catalogue.get_instance_id(), catalogue.room_table.size()]
	_lock.lock()
	var kept: bool = _index_of == stamp
	var index: Dictionary = _index
	_lock.unlock()
	if kept:
		return index
	var doc: Dictionary = record(catalogue)
	if doc.get("rooms") is Dictionary:
		return doc["rooms"]
	var people: Dictionary = TypedRead.dict(doc, "people")
	var by: Dictionary = TypedRead.dict(doc, "by")
	var built: Dictionary = {}
	for key: String in people:
		var id: String = RoomKey.resolve(catalogue, key, RoomKey.Purpose.PORTABLE)
		if not id.is_empty():
			built[id] = [str(people[key]), str(by.get(key, ""))]
	_lock.lock()
	_index = built
	_index_of = stamp
	_lock.unlock()
	return built

static func of(catalogue: MapCatalogue, id: String) -> String:
	var found: Variant = _rooms(catalogue).get(id)
	return str((found as Array)[0]) if found is Array else ""

static func by(catalogue: MapCatalogue, id: String) -> String:
	var found: Variant = _rooms(catalogue).get(id)
	return str((found as Array)[1]) if found is Array else ""

static func kit_of(people: String) -> String:
	return str(KIT_CULTURES.get(people, ""))

static func kit_culture(catalogue: MapCatalogue, id: String) -> String:
	return kit_of(of(catalogue, id))

static func read_culture(catalogue: MapCatalogue, id: String) -> String:
	return "" if by(catalogue, id) in PLACE_LEVELS else kit_culture(catalogue, id)
