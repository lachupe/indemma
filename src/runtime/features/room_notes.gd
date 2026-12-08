class_name RoomNotes
extends RefCounted

const FILE: String = BakeFolder.ROOM_NOTES
const HELD: StringName = &"room_notes"

static func of(catalogue: MapCatalogue, key: String) -> Dictionary:
	if catalogue == null:
		return {}
	if not catalogue.has_meta(HELD):
		var path: String = BakeFolder.in_map(catalogue, FILE)
		var data: Variant = JsonFile.read_quiet(path) if FileAccess.file_exists(path) else null
		catalogue.set_meta(HELD, (data as Dictionary).get("rooms", {}) if data is Dictionary else {})
	var entry: Variant = (catalogue.get_meta(HELD) as Dictionary).get(key, {})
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
