class_name RoomNotes
extends RefCounted

# The room card's "Drawn" and "Missing" lines (PATH, tools/room_record.py notes): what the bake
# drew of a room's words and what it left out or drew wrong. Loaded once, on the first ask, like the props layer; the
# client only shows these lines and never decides them. A room the file does not hold has none.

## Per room key `d` (what the bake drew) and `m` (what the words say and the bake left out or drew wrong) and `r` (read things no bake stage draws); never edited by hand.
const PATH: String = "res://data/world/room_notes.json.gz"

static var _rooms: Dictionary = {}
static var _loaded: bool = false

## The room's {"d": Array, "m": Array} by its stable key (OverlayKeys.stable_key()); {} where it has none or the file is absent.
static func of(key: String) -> Dictionary:
	if not _loaded:
		_loaded = true
		var data: Variant = JsonFile.read_quiet(PATH)
		_rooms = (data as Dictionary).get("rooms", {}) if data is Dictionary else {}
	var entry: Variant = _rooms.get(key, {})
	return entry as Dictionary if entry is Dictionary else {}

## The first `limit` items of a line as one row of text: "a · b · c · +4 more"; every item where `limit` is below 1;
## "" where there are none. The file holds every item; the card shows a few, the dossier section all.
static func line(entry: Dictionary, which: String, limit: int = 0) -> String:
	var items: Variant = entry.get(which, [])
	if not items is Array:
		return ""
	var all: Array = items
	if limit < 1 or all.size() <= limit:
		return " · ".join(PackedStringArray(all))
	return " · ".join(PackedStringArray(all.slice(0, limit))) + " · +%d more" % (all.size() - limit)
