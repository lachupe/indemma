class_name PlacePeople
extends RefCounted

# Which people built a room (docs/contracts/facts.json `place.people`, ADR 0231): the game's and the Godot bake steps' one reader of the
# people step's record. The owner is bake/folk.py (build_people(), the release's step "people", before every Godot step); its record is
# data/world/people.json: {"people": {overlay key: row word of data/folk_sizes.json}, "by": {overlay key: the chain's level that named it}}.
# Nothing in GDScript decides a room's builders: MapOverlay.resolve() lays kit_culture() as the resolved `culture`, and every builder
# reader (the wall kit, the door's arch, the indoor look, the settlements' huts, the elven roofs) asks here or reads that resolved value.
# tests/test_fact_owners.py forbids a culture decided elsewhere (MapOverlay.place_culture/area_culture, WallKitRule.culture_of: deleted).
#
# The record read: `--people=FILE` on a Godot command line (the release's bake facts and edge steps: bake/recipe.py inputs()), else
# PATH. A missing or unreadable record is LOUD (push_error, once): never read as "nobody built anything" (the five Shire houses that
# turned to Men's timber, 2026-12-03). A test that lays its own rooms gives its own record (use_record()); reset() returns to the file.
#
# Threads: the index is built once per catalogue under a lock and then only read; any thread may ask.

const PATH: String = "res://data/world/people.json"
const ARGUMENT: String = "--people="
## The one map from the record's people (data/folk_sizes.json `folks`) to the culture words the kits, looks and masonry know
## (WallKitRule.CULTURE_KITS, INDOOR_LOOKS, MaterialRule.CULTURE_MASONRY; OverlaySchema.MATERIAL_CULTURES). The Rohirrim and the
## Beornings build as Men; the Ents build nothing with walls.
const KIT_CULTURES: Dictionary = {"mannish": "mannish", "dunland": "dunlending", "hobbit": "hobbit", "dwarven": "dwarven", "orc": "orcish",
	"elven": "elven", "dunedain": "numenorean", "troll": "trollish", "silvan": "silvan", "rohan": "mannish", "beorning": "mannish", "ent": ""}
## The chain's levels that are the room's PLACE's (its area, its region, the Shire's own rule), not a word read of the room or its site:
## read_culture() leaves them out (ComplexRule asks whether anyone is read as a room's builder).
const PLACE_LEVELS: Array[String] = ["area", "region", "shire"]
## The chain's levels that are the room's OWN words (a hand's line on the room, its own reading): said_culture() keeps only them.
const SAID_LEVELS: Array[String] = ["hand", "room reading"]

static var _lock: Mutex = Mutex.new()
static var _record: Dictionary = {}
static var _read: bool = false
## {map id: [people, level]} of one catalogue (_index_of: its instance id and room count).
static var _index: Dictionary = {}
static var _index_of: Array = []

## The file read: the command line's --people=FILE, else PATH.
static func path() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ARGUMENT):
			return argument.trim_prefix(ARGUMENT)
	return PATH

## A test's own record, in place of the file until reset(): the file's form ({"people": {key: people}, "by": {key: level}}), or a made-up
## map's rooms by their map ids ({"rooms": {map id: [people, level]}}: no keys to resolve).
static func use_record(record: Dictionary) -> void:
	_lock.lock()
	_record = record.duplicate(true)
	_read = true
	_index_of = []
	_lock.unlock()

## Back to the file (a test that gave its own record).
static func reset() -> void:
	_lock.lock()
	_record = {}
	_read = false
	_index_of = []
	_lock.unlock()

## The record, read once; {} (and an error) where the file is missing or does not read.
static func record() -> Dictionary:
	_lock.lock()
	if not _read:
		_read = true
		var file: String = path()
		var parsed: Variant = JsonFile.read(file) if FileAccess.file_exists(file) else null
		if parsed is Dictionary and (parsed as Dictionary).get("people") is Dictionary and (parsed as Dictionary).get("by") is Dictionary:
			_record = parsed
		else:
			_record = {}
			push_error("PlacePeople: no people record at %s (run `python3 -m bake.folk write`, the release's people step): no room has builders" % file)
	var found: Dictionary = _record
	_lock.unlock()
	return found

## {map id: [people, level]} of `catalogue`'s rooms the record names.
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

## The people who built room `id` (a row word of data/folk_sizes.json), "" for none.
static func of(catalogue: MapCatalogue, id: String) -> String:
	var found: Variant = _rooms(catalogue).get(id)
	return str((found as Array)[0]) if found is Array else ""

## The chain's level that named room `id`'s people (bake/folk.py decide(): "hand", "room reading", "site hand", "site", "spread", "area",
## "region", "shire"), "" for none.
static func by(catalogue: MapCatalogue, id: String) -> String:
	var found: Variant = _rooms(catalogue).get(id)
	return str((found as Array)[1]) if found is Array else ""

## The culture word of a people (KIT_CULTURES), "" for none.
static func kit_of(people: String) -> String:
	return str(KIT_CULTURES.get(people, ""))

## Who built room `id` as the kits know them (kit_of(of())): what MapOverlay.resolve() lays as the room's `culture`.
static func kit_culture(catalogue: MapCatalogue, id: String) -> String:
	return kit_of(of(catalogue, id))

## kit_culture() where a word of the room or its site named its people, "" where only its place did (PLACE_LEVELS).
static func read_culture(catalogue: MapCatalogue, id: String) -> String:
	return "" if by(catalogue, id) in PLACE_LEVELS else kit_culture(catalogue, id)

## kit_culture() where the room's own words named its people (SAID_LEVELS: a hand's line, its reading), "" otherwise: the builders a room's
## masonry, wall tint and earth streets and an orc camp's count read (MaterialRule.masonry_of/wall_tint/street_floor, Settlements), as the
## reading's own `materials.culture` once gave them (O1 slice 3); a site's, a spread's or a place's people leave those as they were.
static func said_culture(catalogue: MapCatalogue, id: String) -> String:
	return kit_culture(catalogue, id) if by(catalogue, id) in SAID_LEVELS else ""
