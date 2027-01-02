class_name ShownPeople
extends RefCounted

const FIRST_ID: int = 1_000_000_000
const ROOM_TAG: String = "room"
const DESCRIPTION_TAG: String = "description"
const SMALL_WORDS: PackedStringArray = ["a", "an", "the", "of"]

var ids: Array[int] = []
var fresh_room: bool = false
var _known_as: Dictionary[int, int] = {}
var _listed_gone: PackedStringArray = []
var _next: int = FIRST_ID

func clear() -> void:
	ids.clear()
	_known_as.clear()
	_listed_gone.clear()

func new_id() -> int:
	_next += 1
	ids.append(_next)
	return _next

func known_as(id: int) -> int:
	return _known_as.get(id, id)

func adopt(mume_id: int, shown_id: int) -> void:
	_known_as[mume_id] = shown_id
	ids.erase(shown_id)

func forget(id: int) -> void:
	ids.erase(id)
	for mume_id: int in _known_as.keys():
		if _known_as[mume_id] == id:
			_known_as.erase(mume_id)

func listed_left(given: String) -> void:
	_listed_gone.append(given)

func was_listed(given: String) -> bool:
	for index: int in range(_listed_gone.size()):
		if alike(given, _listed_gone[index]):
			_listed_gone.remove_at(index)
			return true
	return false

func looked() -> void:
	_listed_gone.clear()

static func telling_words(given: String) -> PackedStringArray:
	var words: PackedStringArray = CreatureCatalogue.split_words(given)
	for small: String in SMALL_WORDS:
		while words.has(small):
			words.remove_at(words.find(small))
	return words

static func alike(one: String, other: String) -> bool:
	var fewer: PackedStringArray = telling_words(one)
	var more: PackedStringArray = telling_words(other)
	if fewer.size() > more.size():
		var swapped: PackedStringArray = fewer
		fewer = more
		more = swapped
	if fewer.is_empty():
		return false
	for word: String in fewer:
		if not more.has(word):
			return false
	return true

static func in_room(element: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var lines: PackedStringArray = _lines(element)
	var at: int = 0
	for child: Variant in XmlStream.children(element):
		if not child is Dictionary or XmlStream.tag(child) != Protocol.XML_TAG_CHARACTER:
			continue
		var person: Dictionary = child
		var given: String = AnsiText.plain(XmlStream.text(person)).strip_edges()
		var line: String = ""
		for index: int in range(at, lines.size()):
			if lines[index].containsn(given):
				line = lines[index]
				at = index + 1
				break
		if not given.is_empty() and not line.is_empty() and XmlStream.find_tag(person, Protocol.XML_TAG_PLAYER).is_empty():
			found.append({"name": given, "desc": line})
	return found

static func _lines(element: Dictionary) -> PackedStringArray:
	var text: String = AnsiText.plain(XmlStream.text(element)).replace("\r", "")
	var description: Dictionary = XmlStream.find_tag(element, DESCRIPTION_TAG)
	if not description.is_empty():
		text = text.replace(AnsiText.plain(XmlStream.text(description)).replace("\r", ""), "")
	var lines: PackedStringArray = []
	for line: String in text.split("\n", false):
		lines.append(line.strip_edges())
	return lines.slice(1)

static func unlisted(shown: Array[Dictionary], listed: Array[Dictionary]) -> Array[Dictionary]:
	var spare: Array[Dictionary] = listed.duplicate()
	var left: Array[Dictionary] = []
	for person: Dictionary in shown:
		var index: int = spare.find_custom(func(mob: Dictionary) -> bool:
			return AnsiText.plain(TypedRead.text(mob, "desc")).strip_edges() == TypedRead.text(person, "desc"))
		if index >= 0:
			spare.remove_at(index)
		else:
			left.append(person)
	return left.filter(func(person: Dictionary) -> bool:
		var index: int = spare.find_custom(func(mob: Dictionary) -> bool:
			return alike(TypedRead.text(mob, "name"), TypedRead.text(person, "name")))
		if index >= 0:
			spare.remove_at(index)
		return index < 0)
