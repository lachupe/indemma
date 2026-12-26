class_name PlaceBook
extends RefCounted

const PATH: String = "res://data/places/places.json"

var places: Dictionary[String, Dictionary] = {}
var credit: String = "Indemma Places"
var loader: Callable = Callable()
var _by_room: Dictionary[String, String] = {}
var _by_space: Dictionary[String, String] = {}
var _by_portal: Dictionary[String, String] = {}
var _textures: Dictionary[String, Texture2D] = {}

static func load_from(path: String = PATH) -> PlaceBook:
	var book := PlaceBook.new()
	var parsed: Variant = JsonFile.read_if_exists(path)
	if parsed is Dictionary:
		var doc: Dictionary = parsed
		book.credit = TypedRead.text(doc, "credit", book.credit)
		var raw_places: Variant = doc.get("places")
		if raw_places is Array:
			for item: Variant in raw_places:
				if item is Dictionary:
					book.register(TypedRead.dict_of(item))
		elif raw_places is Dictionary:
			var table: Dictionary = raw_places
			for key: Variant in table:
				if table[key] is Dictionary:
					var entry: Dictionary = TypedRead.dict_of(table[key]).duplicate()
					if TypedRead.text(entry, "slug").is_empty():
						entry["slug"] = str(key)
					book.register(entry)
	return book

func register(entry: Dictionary) -> void:
	var slug: String = TypedRead.text(entry, "slug").strip_edges()
	if slug.is_empty():
		return
	places[slug] = entry
	for room_var: Variant in TypedRead.arr(entry, "rooms"):
		var room_id: String = str(room_var).strip_edges()
		if not room_id.is_empty():
			_by_room[room_id] = slug
	var space_key: String = TypedRead.text(entry, "space").strip_edges()
	if not space_key.is_empty():
		_by_space[space_key] = slug
	for space_var: Variant in TypedRead.arr(entry, "spaces"):
		var extra_space: String = str(space_var).strip_edges()
		if not extra_space.is_empty():
			_by_space[extra_space] = slug
	var portal_id: String = TypedRead.text(entry, "portal_room").strip_edges()
	if not portal_id.is_empty():
		_by_portal[portal_id] = slug

func clear_cache() -> void:
	_textures.clear()

func has_place(slug: String) -> bool:
	return not slug.is_empty() and places.has(slug)

func entry_of(slug: String) -> Dictionary:
	return places.get(slug, {})

func title_of(slug: String) -> String:
	var entry: Dictionary = entry_of(slug)
	var named: String = TypedRead.text(entry, "name").strip_edges()
	if not named.is_empty():
		return named
	var fallback: String = slug.replace("-", " ")
	return fallback.left(1).to_upper() + fallback.substr(1)

func text_of(slug: String) -> PackedStringArray:
	return PackedStringArray(TypedRead.arr(entry_of(slug), "text"))

func credit_of(slug: String) -> String:
	var own: String = TypedRead.text(entry_of(slug), "credit").strip_edges()
	return own if not own.is_empty() else credit

func image_path(slug: String) -> String:
	return TypedRead.text(entry_of(slug), "image").strip_edges()

func portal_room_of(slug: String) -> String:
	return TypedRead.text(entry_of(slug), "portal_room").strip_edges()

func for_room(room_id: String, server_id: String = "", space_key: String = "") -> String:
	for candidate: String in [room_id, server_id]:
		if not candidate.is_empty() and _by_room.has(candidate):
			return _by_room[candidate]
	if not space_key.is_empty() and _by_space.has(space_key):
		return _by_space[space_key]
	return ""

func for_portal_room(portal_room_id: String) -> String:
	if portal_room_id.is_empty():
		return ""
	return _by_portal.get(portal_room_id, "")

func for_entrance(from_room_id: String, to_room_id: String, to_space_key: String = "") -> String:
	if not to_room_id.is_empty() or not to_space_key.is_empty():
		var direct: String = for_room(to_room_id, "", to_space_key)
		if not direct.is_empty():
			return direct
	if not from_room_id.is_empty() and _by_portal.has(from_room_id):
		var slug: String = _by_portal[from_room_id]
		var own_space: String = TypedRead.text(entry_of(slug), "space").strip_edges()
		if not to_space_key.is_empty():
			if own_space.is_empty() or own_space == to_space_key:
				return slug
			return ""
		if to_room_id.is_empty():
			return slug
	return ""

func load_image(slug: String, on_ready: Callable = Callable()) -> Texture2D:
	var path: String = image_path(slug)
	if path.is_empty():
		if on_ready.is_valid():
			on_ready.call(null)
		return null
	var cached: Texture2D = _textures.get(path)
	if cached != null:
		if on_ready.is_valid():
			on_ready.call(cached)
		return cached
	if loader.is_valid():
		loader.call(path, func(res: Resource) -> void:
			var tex: Texture2D = res as Texture2D
			if tex != null:
				_textures[path] = tex
			if on_ready.is_valid():
				on_ready.call(tex))
	elif not path.begins_with("res://") and FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			var tex: Texture2D = ImageTexture.create_from_image(image)
			_textures[path] = tex
			if on_ready.is_valid():
				on_ready.call(tex)
			return tex
	elif on_ready.is_valid():
		on_ready.call(null)
	return _textures.get(path)
