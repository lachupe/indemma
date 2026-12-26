class_name PlaceArt
extends RefCounted

const DATA_PATH: String = "res://data/places/room_art.json"

var _loaded: bool = false
var _entries: Array = []
var _rooms: Dictionary = {}
var _textures: Dictionary = {}
var loader: Callable = Callable()

func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(DATA_PATH):
		return
	var parsed: Variant = JsonFile.read(DATA_PATH)
	if not parsed is Dictionary:
		return
	var dict: Dictionary = TypedRead.dict_of(parsed)
	_entries = TypedRead.arr(dict, "entries")
	_rooms = TypedRead.dict(dict, "rooms")

func clear_cache() -> void:
	_textures.clear()

func for_room(room_id: String, server_id: String = "", zone_book: ZoneBook = null, zone_key: String = "") -> Dictionary:
	ensure_loaded()
	for candidate: String in [room_id, server_id]:
		if candidate.is_empty():
			continue
		if _rooms.has(candidate):
			var idx: int = TypedRead.int_val(_rooms.get(candidate), -1)
			if idx >= 0 and idx < _entries.size() and _entries[idx] is Dictionary:
				var out: Dictionary = TypedRead.dict_of(_entries[idx]).duplicate()
				out["source"] = "room"
				var path: String = TypedRead.text(out, "image")
				if not path.is_empty() and _textures.has(path):
					out["texture"] = _textures[path]
				return out
	if zone_book != null and not zone_key.is_empty():
		var tex: Texture2D = zone_book.painting(zone_key)
		if tex != null:
			return {
				"image": zone_book.painting_path(zone_key),
				"texture": tex,
				"title": zone_book.title_of(zone_key),
				"subtitle": "Region artwork",
				"kind": "zone",
				"credit": zone_book.credit,
				"source": "zone",
			}
	return {}

func all_curated_rooms() -> Dictionary:
	ensure_loaded()
	return _rooms.duplicate()

func load_texture(entry: Dictionary, on_ready: Callable = Callable()) -> Texture2D:
	if entry.is_empty():
		if on_ready.is_valid():
			on_ready.call(null)
		return null
	var given: Variant = entry.get("texture")
	if given is Texture2D:
		if on_ready.is_valid():
			on_ready.call(given)
		return given
	var path: String = TypedRead.text(entry, "image")
	if path.is_empty():
		if on_ready.is_valid():
			on_ready.call(null)
		return null
	var cached: Variant = _textures.get(path)
	if cached is Texture2D:
		if on_ready.is_valid():
			on_ready.call(cached)
		return cached
	if loader.is_valid():
		loader.call(path, func(res: Resource) -> void:
			var tex: Texture2D = res if res is Texture2D else null
			if tex != null:
				_textures[path] = tex
			if on_ready.is_valid():
				on_ready.call(tex))
	elif on_ready.is_valid():
		on_ready.call(null)
	var ready_now: Variant = _textures.get(path)
	return ready_now if ready_now is Texture2D else null
