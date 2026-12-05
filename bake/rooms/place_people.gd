class_name PlacePeople
extends RefCounted


const PATH: String = "res://data/world/people.json"
const ARGUMENT: String = "--people="
const KIT_CULTURES: Dictionary = {"mannish": "mannish", "dunland": "dunlending", "hobbit": "hobbit", "dwarven": "dwarven", "orc": "orcish",
	"elven": "elven", "dunedain": "numenorean", "troll": "trollish", "silvan": "silvan", "rohan": "mannish", "beorning": "mannish", "ent": ""}
const PLACE_LEVELS: Array[String] = ["area", "region", "shire"]

static var _lock: Mutex = Mutex.new()
static var _record: Dictionary = {}
static var _read: bool = false
static var _index: Dictionary = {}
static var _index_of: Array = []

static func path() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ARGUMENT):
			return argument.trim_prefix(ARGUMENT)
	return PATH

static func use_record(record: Dictionary) -> void:
	_lock.lock()
	_record = record.duplicate(true)
	_read = true
	_index_of = []
	_lock.unlock()

static func reset() -> void:
	_lock.lock()
	_record = {}
	_read = false
	_index_of = []
	_lock.unlock()

static func record() -> Dictionary:
	_lock.lock()
	if not _read:
		_read = true
		var file: String = path()
		var parsed: Variant = WorldPack.read(file)
		if parsed is Dictionary and (parsed as Dictionary).get("people") is Dictionary and (parsed as Dictionary).get("by") is Dictionary:
			_record = parsed
		else:
			_record = {}
			push_error("PlacePeople: no people record at %s (run `python3 -m bake.folk write`, the release's people step): no room has builders" % file)
	var found: Dictionary = _record
	_lock.unlock()
	return found

static func _rooms(catalogue: MapCatalogue) -> Dictionary:
	var stamp: Array = [catalogue.get_instance_id(), catalogue.rooms.size()]
	_lock.lock()
	var kept: bool = _index_of == stamp
	var index: Dictionary = _index
	_lock.unlock()
	if kept:
		return index
	var doc: Dictionary = record()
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
