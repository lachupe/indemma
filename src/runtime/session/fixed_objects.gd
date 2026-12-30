class_name FixedObjects
extends RefCounted

# Whether a room object is something nobody can pick up (FIX.349): a fixture (furniture, a well, a bulletin board, a statue, a tree)
# or a feature (snow on the ground, plants growing). Known by the object's line, from data/items/room_objects.json -- the lines of
# MMapper's map sorted by a model (tools/room_objects.py) -- or by its name's words (data/items/fixtures.json, which also says
# what can be done with a kind of fixture). A fixed object is no loot: no heap, no loot row, no Get.

const PATH: String = "res://data/items/room_objects.json"
const KINDS_PATH: String = "res://data/items/fixtures.json"
const ITEMS_PATH: String = "res://data/items/items.json"
const ARTICLES: PackedStringArray = ["a ", "an ", "the ", "some "]
const CARRIED_CONTAINERS: PackedStringArray = ["backpack", "rucksack", "knapsack", "pack", "sack", "bag", "pouch", "satchel",
	"haversack", "purse", "wallet", "basket", "quiver"]
const PERSON_HERE: String = "\\s(?:is|are)\\s+(?:standing|sitting|resting|sleeping)\\s+here\\b"

var _lines: Dictionary = {}
var _read: bool = false
var _kinds: Array = []
## The names of the items players have carried (data/items/items.json): a thing MMapper names so is an item, whatever its line reads like.
var _known: Dictionary = {}

## The parsed files are JsonFile.fixed()'s, shared by every reader and never written into: items.json is 830 KB, and parsing it again
## for each reader made held a step for 35 to 54 ms wherever something lay on the ground.
func _load() -> void:
	if _read:
		return
	_read = true
	var data: Variant = JsonFile.fixed(PATH)
	if data is Dictionary and (data as Dictionary).get("lines") is Dictionary:
		_lines = (data as Dictionary)["lines"]
	# Signs come and go: they are fixed (no loot, readable) wherever the live room contents show one, but are no part of the bake's static list.
	if data is Dictionary and (data as Dictionary).get("live_lines") is Dictionary:
		_lines = _lines.merged((data as Dictionary)["live_lines"])
	var items: Variant = JsonFile.fixed(ITEMS_PATH)
	if items is Dictionary and (items as Dictionary).get("items") is Dictionary:
		_known = (items as Dictionary)["items"]
	var kinds: Variant = JsonFile.fixed(KINDS_PATH)
	if kinds is Dictionary and (kinds as Dictionary).get("kinds") is Array:
		_kinds = (kinds as Dictionary)["kinds"]

## The kind of fixture a name's words say ({kind, verbs, keywords}), or {}: a keyword as a whole word or phrase of the name.
func kind_named(named: String) -> Dictionary:
	_load()
	var padded: String = " " + named.to_lower().replace(",", " ") + " "
	for entry: Variant in _kinds:
		for keyword: Variant in (entry as Dictionary).get("keywords", []):
			if padded.contains(" " + str(keyword) + " "):
				return entry
	return {}

## Whether a name's words say a fixture.
func is_fixed_name(named: String) -> bool:
	return not named.is_empty() and not kind_named(named).is_empty()

## Whether `object` (a Dictionary of MMapper.Room.Contents' objects: line, name, ...) stays where it is.
func is_fixed(object: Dictionary) -> bool:
	_load()
	# A container (a chest, a sarcophagus MMapper knows to open) is drawn as itself, with its own card and verbs: it is not a mere prop.
	if object.get("container") == true:
		return false
	# A line of the curated list (room_objects.json, checked by the user) is fixed whatever its name: items.json, filled from
	# mumedb, files fixtures as carried too ("a stone well", "a street-lamp", "a fireplace"; FIX.465, decided by Fable, 2026-11-12).
	if _lines.has(str(object.get("line", "")).strip_edges()):
		return true
	# A thing MMapper names as an item players carry is an item: on the ground its line may read like scenery ("a mass of tattered fabric lies here").
	var given: Variant = object.get("name")
	if given is String and _known.has(plain_name(given)):
		return false
	return reads_as_person(object) or is_fixed_name(GroundItems.shown_name(object))

func reads_as_person(object: Dictionary) -> bool:
	_load()
	var given: Variant = object.get("name")
	if given is String and not (given as String).is_empty():
		return false
	var line: String = str(object.get("line", "")).strip_edges()
	if object.get("container") == true or _lines.has(line) or is_fixed_name(line.trim_suffix(".")):
		return false
	return WordLists.compiled(PERSON_HERE).search(line) != null

func taken_by_get_all(object: Dictionary) -> bool:
	if object.get("container") != true:
		return not is_fixed(object)
	_load()
	return str(object.get("keyword", "")) in CARRIED_CONTAINERS and not _lines.has(str(object.get("line", "")).strip_edges())

## Whether `object` stays AND does nothing: no verb beyond Examine (a tree, snow, a statue). One with verbs -- a notice board to read, a fountain to
## drink from, a sarcophagus to open -- stays on the room card, where its card offers them; a container is not fixed at all (is_fixed()).
func is_inert(object: Dictionary) -> bool:
	var kind: Dictionary = kind_named(GroundItems.shown_name(object))
	return not reads_as_person(object) and is_fixed(object) and (kind.get("verbs", []) as Array).is_empty() and kind.get("container") != true

## `objects` without the inert ones: what the room card lists. What is only not takable stays there while it can be acted on.
func without_inert(objects: Array) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for object: Variant in objects:
		if object is Dictionary and not is_inert(object):
			kept.append(object)
	return kept

## `objects` without the ones that stay (FIX.349): the ground list and the loot rows show only what can be taken.
func without(objects: Array) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for object: Variant in objects:
		if object is Dictionary and not is_fixed(object):
			kept.append(object)
	return kept

## A name as items.json writes it: lower case, no article.
func plain_name(named: String) -> String:
	var plain: String = named.strip_edges().to_lower()
	for article: String in ARTICLES:
		if plain.begins_with(article):
			return plain.substr(article.length())
	return plain

