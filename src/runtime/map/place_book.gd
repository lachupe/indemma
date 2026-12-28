class_name PlaceBook
extends RefCounted

const PATH: String = "res://data/places/places.json"

var places: Dictionary[String, Dictionary] = {}
var credit: String = "Indemma Places"
var loader: Callable = Callable()
var _by_room: Dictionary[String, String] = {}
var _by_space: Dictionary[String, String] = {}
var _approaches: Dictionary[String, String] = {}
var _targets: Dictionary[String, String] = {}
var _textures: Dictionary[String, Texture2D] = {}

static func load_from(path: String = PATH) -> PlaceBook:
	var book := PlaceBook.new()
	var parsed: Variant = JsonFile.read_if_exists(path)
	if parsed is Dictionary:
		var doc: Dictionary = parsed
		book.credit = TypedRead.text(doc, "credit", book.credit)
		for item: Variant in TypedRead.arr(doc, "places"):
			if not book.register(TypedRead.dict_of(item)):
				push_error("Invalid or conflicting place in " + path)
	return book

func register(entry: Dictionary) -> bool:
	var slug: String = TypedRead.text(entry, "slug").strip_edges()
	var rooms: PackedStringArray = TypedRead.strings(entry, "rooms")
	var space: String = TypedRead.text(entry, "space")
	if slug.is_empty() or places.has(slug) or (rooms.is_empty() and space.is_empty()) or _by_space.has(space):
		return false
	var members: Dictionary[String, bool] = {}
	for room: String in rooms:
		if room.is_empty() or _by_room.has(room) or members.has(room):
			return false
		members[room] = true
	var targets: Dictionary[String, String] = {}
	for raw: Variant in TypedRead.arr(entry, "approaches"):
		var approach: Dictionary = TypedRead.dict_of(raw)
		var origin: String = TypedRead.text(approach, "room")
		var direction: String = TypedRead.text(approach, "dir")
		var target: String = TypedRead.text(approach, "to")
		var key: String = _approach_key(origin, direction)
		if origin.is_empty() or direction.is_empty() or not members.has(target) or targets.has(key) or _approaches.has(key):
			return false
		targets[key] = target
	places[slug] = entry
	for room: String in rooms:
		_by_room[room] = slug
	if not space.is_empty():
		_by_space[space] = slug
	for key: String in targets:
		_approaches[key] = slug
		_targets[key] = targets[key]
	return true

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

func for_room(stable_key: String, space_key: String = "") -> String:
	return _by_room.get(stable_key, _by_space.get(space_key, ""))

static func _approach_key(origin: String, direction: String) -> String:
	return origin + " " + direction

func for_approach(origin: String, direction: String) -> String:
	return _approaches.get(_approach_key(origin, direction), "")

func for_entrance(origin: String, direction: String, target: String, to_space_key: String = "") -> String:
	var slug: String = for_approach(origin, direction)
	if slug.is_empty() or _targets[_approach_key(origin, direction)] != target:
		return ""
	if not to_space_key.is_empty() and TypedRead.text(entry_of(slug), "space") != to_space_key:
		return ""
	return slug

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
	elif on_ready.is_valid():
		on_ready.call(null)
	return _textures.get(path)
