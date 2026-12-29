class_name ChangedRooms
extends JsonStore

const DEFAULT_PATH: String = "user://play/rooms.json"
const SECTION: String = "rooms"
const ABOUT: String = "Rooms whose name, description, area or terrain MUME gives otherwise than the loaded map, or that the map lacks, by server id. Never an exit of a room the map has."
const TERRAINS: Dictionary[String, String] = {"building": "INDOORS", "shallows": "SHALLOW"}
const KNOWN_TERRAINS: PackedStringArray = ["INDOORS", "CITY", "FIELD", "FOREST", "HILLS", "MOUNTAINS", "SHALLOW", "WATER",
	"RAPIDS", "UNDERWATER", "ROAD", "BRUSH", "TUNNEL", "CAVERN"]
const MARKS: Dictionary[String, String] = {"’": "'", "‘": "'", "`": "'", "“": "\"", "”": "\"", "–": "-", "—": "-", "…": "...",
	"\u00a0": " ", "\u0300": "", "\u0301": "", "\u0302": "", "\u0303": "", "\u0304": "", "\u0308": "", "\u030a": "", "\u0327": "",
	"æ": "ae", "Æ": "Ae", "œ": "oe", "Œ": "Oe", "ß": "ss", "ð": "d", "Ð": "D", "þ": "th", "Þ": "Th", "ø": "o", "Ø": "O",
	"ŷ": "y", "ā": "a", "ē": "e", "ī": "i", "ō": "o", "ū": "u", "Ā": "A", "Ē": "E", "Ī": "I", "Ō": "O", "Ū": "U"}

var allowed: bool = false
var catalogue: Callable = Callable()
var _seen: Dictionary[int, int] = {}
var _seen_in: RoomTable = null

func _init() -> void:
	name = "ChangedRooms"
	path = ""
	local_path = DEFAULT_PATH
	section = SECTION
	about = ABOUT
	store_name = "rooms"

func listen(link: Object, source: Callable) -> void:
	catalogue = source
	PackageRouter.of(link).on(Protocol.ROOM_INFO, receive)

func set_allowed(on: bool) -> void:
	allowed = on
	_seen.clear()

func receive(_package: String, payload: Variant) -> void:
	var map: MapCatalogue = catalogue.call() if catalogue.is_valid() else null
	if allowed and map != null and payload is Dictionary:
		compare(map.room_table, payload)

func compare(table: RoomTable, payload: Dictionary) -> void:
	var server: int = MumeLink.id_number(payload.get("id"))
	var said: Dictionary[String, String] = texts_of(payload)
	if server < 1 or table.size() == 0 or said["name"].is_empty() or said["description"].is_empty():
		return
	if table != _seen_in:
		_seen.clear()
		_seen_in = table
	if _seen.get(server, 0) == said.hash():
		return
	_seen[server] = said.hash()
	var id: String = table.by_server(str(server))
	var found: Dictionary = {}
	var changed_any: bool = false
	for field: String in said:
		var held: String = "" if id.is_empty() else (table.name_of(id) if field == "name" else table.field(id, field))
		var differs: bool = not said[field].is_empty() and not same(said[field], held)
		found[field] = said[field] if differs else ""
		changed_any = changed_any or differs
	var key: String = RoomKey.server(str(server))
	var kept: Dictionary = entries.get(key, {}).duplicate()
	kept.erase("exits")
	if not changed_any or kept == found:
		return
	found["exits"] = ways_of(payload) if id.is_empty() else {}
	entries[key] = found
	touch(key)

static func texts_of(payload: Dictionary) -> Dictionary[String, String]:
	var terrain: String = text_of(payload, "environment").to_lower()
	terrain = str(TERRAINS.get(terrain, terrain.to_upper()))
	return {"name": text_of(payload, "name"), "description": text_of(payload, "desc").left(DESCRIPTION_LIMIT),
		"area": text_of(payload, "area"), "terrain": terrain if terrain in KNOWN_TERRAINS else ""}

static func text_of(payload: Dictionary, key: String) -> String:
	var held: Variant = payload.get(key)
	return AnsiText.plain(held).replace("\r", "").strip_edges() if held is String else ""

static func ways_of(payload: Dictionary) -> Dictionary:
	var ways: Dictionary = {}
	var exits: Dictionary = TypedRead.dict(payload, "exits")
	for direction: String in exits:
		var to: int = MumeLink.id_number(TypedRead.dict_of(exits[direction]).get("id"))
		if to > 0:
			ways[direction] = to
	return ways

static func same(one: String, other: String) -> bool:
	return one == other or folded(one) == folded(other)

static func folded(text: String) -> String:
	var out: String = text.replace("\n", " ").replace("\t", " ")
	for mark: String in MARKS:
		out = out.replace(mark, MARKS[mark])
	out = " ".join(out.split(" ", false))
	for letter: String in TellEcho.PLAIN_LETTERS:
		var plain: String = TellEcho.PLAIN_LETTERS[letter]
		out = out.replace(letter, plain).replace(letter.to_upper(), plain.to_upper())
	return out
