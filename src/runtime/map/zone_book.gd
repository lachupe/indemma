class_name ZoneBook
extends RefCounted

# The Zones (CONTEXT.md, "Map"; FEAT.6): MMapper's areas, 43 today, each with a description written for its Zone card
# (data/zones/zones.json) and Freyja's painting. A Zone is keyed by its normalised name, the painting's file name
# without its extension (A.11, MMapper's DescriptionWidget.cpp): lowercase, a leading "the " dropped, spaces to "-".
# Each Zone the book holds also has a small number, 1 up in the order of its key, which the land's Zone map writes
# into its cells (ZoneMap; 0 is no Zone); an area the book does not hold gets the next number free when first asked.
#
# The paintings come from the store pack `zones` (FEAT.439): res://assets/zones/areas/<key>.jpg, as MMapper's assets
# lay them out, beside the area music (<key>.mp3); a release ships the pack. Not in git (FEAT.6, decision 6). The env
# var MUME_AREA_IMAGES names another folder instead (MMapper's assets, holding areas/, or areas/ itself). No painting
# there: the card shows the text alone.

const PATH: String = "res://data/zones/zones.json"
const IMAGES_ENV: String = "MUME_AREA_IMAGES"
## The store pack `zones`, the folder used where the env var names none.
const PACK_FOLDER: String = "res://assets/zones"

## The book's own words: key -> {name, painting, text: [paragraphs], sources}.
var zones: Dictionary = {}
## The credit the card shows under a painting.
var credit: String = "Painting: Freyja"
## Zone key -> its number (1 up), and the number's key, index 0 "".
var _numbers: Dictionary[String, int] = {}
var _keys: PackedStringArray = [""]
## The folder the paintings are read from, "" for none; and the paintings read, by key (null: none there).
var images_folder: String = "":
	set(value):
		images_folder = value
		_paintings.clear()
var _paintings: Dictionary = {}

## The book read from `path`; an empty book where there is none.
static func load_from(path: String = PATH) -> ZoneBook:
	var book := ZoneBook.new()
	var parsed: Variant = JsonFile.read_if_exists(path)
	if parsed is Dictionary:
		var doc: Dictionary = parsed
		book.zones = TypedRead.dict_of(doc.get("zones", {}))
		book.credit = str(doc.get("credit", book.credit))
	book.number_zones()
	var named: String = OS.get_environment(IMAGES_ENV)
	book.images_folder = named if not named.is_empty() else PACK_FOLDER
	return book

## An area's key: lowercase, a leading "the " dropped, spaces to "-" (A.11; MMapper's DescriptionWidget.cpp).
static func key_of(area: String) -> String:
	var words: String = area.strip_edges().to_lower()
	if words.begins_with("the "):
		words = words.substr(4)
	return words.replace(" ", "-")

func number_zones() -> void:
	_numbers.clear()
	_keys = PackedStringArray([""])
	var keys: Array = zones.keys()
	keys.sort()
	for key: Variant in keys:
		var named: String = str(key)
		if named.is_empty() or _numbers.has(named) or _keys.size() > 255:
			continue
		_numbers[named] = _keys.size()
		_keys.append(named)

func number_of(key: String) -> int:
	return _numbers[key] if _numbers.has(key) else 0

## The Zone a number stands for, "" for none.
func key_at(number: int) -> String:
	return _keys[number] if number > 0 and number < _keys.size() else ""

## The Zone's name as the map has it ("the Shire"), or the key's words where the book has no entry.
func name_of(key: String) -> String:
	var entry: Dictionary = zones.get(key, {})
	return str(entry.get("name", key.replace("-", " ")))

## The name to head a card or start a line with: its first letter raised ("The Shire").
func title_of(key: String) -> String:
	var named: String = name_of(key)
	return named.left(1).to_upper() + named.substr(1)

## The description's paragraphs, none where the book has no entry.
func text_of(key: String) -> PackedStringArray:
	var entry: Dictionary = zones.get(key, {})
	return PackedStringArray(TypedRead.arr(entry, "text"))

## The painting's file, where the folder has it; "" otherwise.
func painting_path(key: String) -> String:
	if images_folder.is_empty() or key.is_empty():
		return ""
	var entry: Dictionary = zones.get(key, {})
	var named: String = str(entry.get("painting", key + ".jpg"))
	for file: String in [images_folder.path_join("areas").path_join(named), images_folder.path_join(named)]:
		# A painting in the game's files is an imported resource (an exported game has no .jpg, only its import).
		if (ResourceLoader.exists(file) if file.begins_with("res://") else FileAccess.file_exists(file)):
			return file
	return ""

func music_path(key: String) -> String:
	if images_folder.is_empty() or key.is_empty():
		return ""
	for file: String in [images_folder.path_join("areas").path_join(key + ".mp3"), images_folder.path_join(key + ".mp3")]:
		if (ResourceLoader.exists(file) if file.begins_with("res://") else FileAccess.file_exists(file)):
			return file
	return ""

## The painting, read once; null where there is none.
func painting(key: String) -> Texture2D:
	if _paintings.has(key):
		return _paintings[key]
	var texture: Texture2D = null
	var file: String = painting_path(key)
	if file.begins_with("res://"):
		texture = load(file) as Texture2D
	elif not file.is_empty():
		var image := Image.load_from_file(file)
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	_paintings[key] = texture
	return texture
