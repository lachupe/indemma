class_name LootRows
extends RefCounted

# Prominence, the user's rule of 2026-10-15 ("the first 5 rows of armour and weapons lists, first 5 slashing, 5
# concussion weapons etc."), from data/items: Faine's lists (data/items/faine, in his order in faine_order.json, best
# first in each: a weapon table by relative damage, a body part's armour by absorption, the shields by PB) are the
# order of the gear players know. A thing in the first FIRST_ROWS rows of any of his lists comes first, by its row;
# then the other rows of his lists, by row; then a thing players wrote stats for elsewhere (ItemStats, the wiki and
# MumeDB) or that has its own generated picture; then a thing the item table sorts into a kind; then the rest.
# Things equal by this keep MUME's order. A herb has no list: herbs keep MUME's order.


const ORDER_PATH: String = "res://data/items/faine_order.json"
## The rows of each of Faine's lists that count as its first, most prominent rows.
const FIRST_ROWS: int = 5
## The tiers of prominence(), each RANK_STEP apart; a row of Faine's lists adds its place within the tier.
const RANK_STEP: int = 1000
const TIER_FIRST_ROWS: int = 0
const TIER_LISTED: int = 1
const TIER_KNOWN: int = 2
const TIER_KIND: int = 3
const TIER_OTHER: int = 4
## The most letters under a picture; a longer short name is cut at a word, with an ellipsis.
const SHORT_LETTERS: int = 16

## The item table and the stats store the rows are made with; the explorer's loot feature hands in its own, and a
## LootRows made bare reads them once itself.
var classifier: ItemClassifier = null
var stats: ItemStats = null
## Faine's lists, read once: an item's key -> its best row in any of them (0 for a first row).
var _rows_by_key: Dictionary = {}
var _order_read: bool = false

func _init(sorter: ItemClassifier, known: ItemStats = null) -> void:
	classifier = sorter
	stats = known if known != null else ItemStats.loaded()

## What stays where it is (FIX.349): no loot row.
var fixed: FixedObjects = null

func is_fixed(object: Dictionary) -> bool:
	return fixed_names().is_fixed(object)

func fixed_names() -> FixedObjects:
	if fixed == null:
		fixed = FixedObjects.new()
	return fixed

## The row of Faine's lists an item of this key stands in, the best of them, or -1 where none lists it.
func faine_row(key: String) -> int:
	if not _order_read:
		_order_read = true
		var data: Variant = JsonFile.read_if_exists(ORDER_PATH)
		if data is Dictionary and (data as Dictionary).get("lists") is Dictionary:
			var lists: Dictionary = (data as Dictionary)["lists"]
			for heading: Variant in lists:
				var names: Variant = lists[heading]
				if not names is Array:
					continue
				for row: int in range((names as Array).size()):
					var named: String = str((names as Array)[row])
					if not _rows_by_key.has(named) or int(_rows_by_key[named]) > row:
						_rows_by_key[named] = row
	return int(_rows_by_key.get(key, -1))

func from_objects(objects: Array[Dictionary]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var by_name: Dictionary = {}
	for index: int in range(objects.size()):
		var object: Dictionary = objects[index]
		if fixed_names().taken_by_get_all(object):
			add_lying(rows, by_name, objects, index)
		elif object.get("container") == true:
			add_held(rows, by_name, objects, index)
	return rows

func add_lying(rows: Array[Dictionary], by_name: Dictionary, objects: Array[Dictionary], index: int) -> void:
	var object: Dictionary = objects[index]
	var named: String = GroundItems.shown_name(object)
	if named.is_empty():
		return
	var count: int = maxi(int(object.get("count", 1)), 1)
	if by_name.has(named):
		var same: Dictionary = rows[int(by_name[named])]
		same["count"] = int(same["count"]) + count
		(same["indices"] as Array).append(index)
		return
	var given: Variant = object.get("name")
	var has_name: bool = given is String and not (given as String).strip_edges().is_empty()
	var row: Dictionary = make_row(named, count, has_name)
	row["own_model"] = object.get("container") == true
	row["index"] = index
	row["indices"] = [index]
	row["line"] = str(object.get("line", ""))
	row["target"] = plain_target(objects, index, classifier)
	by_name[named] = rows.size()
	rows.append(row)

func add_held(rows: Array[Dictionary], by_name: Dictionary, objects: Array[Dictionary], index: int) -> void:
	var holds: Variant = objects[index].get("holds", [])
	if not holds is Array:
		return
	var holder: String = plain_target(objects, index, classifier)
	var places: Dictionary = {}
	for held: Variant in holds:
		if not held is Dictionary or str((held as Dictionary).get("name", "")).strip_edges().is_empty():
			continue
		var named: String = str((held as Dictionary)["name"]).strip_edges()
		var count: int = maxi(int((held as Dictionary).get("count", 1)), 1)
		var word: String = classifier.keyword(named, count)
		var place: int = int(places.get(word, 0)) + 1
		places[word] = place + count - 1
		var key: String = "%s|%d" % [named, index]
		if by_name.has(key):
			rows[int(by_name[key])]["count"] = int(rows[int(by_name[key])]["count"]) + count
			continue
		var row: Dictionary = make_row(named, count, true)
		row["own_model"] = true
		row["index"] = -1
		row["indices"] = []
		row["line"] = str((held as Dictionary).get("text", ""))
		row["target"] = "" if word.is_empty() or holder.is_empty() else "%s %s" % [ItemClassifier.target(word, place), holder]
		by_name[key] = rows.size()
		rows.append(row)

## Rows from names alone, as the markup named things before MMapper.Room.Contents (GroundItems.items): no index and
## no target, since nothing says how MUME counts them.
func from_names(names: PackedStringArray) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var by_name: Dictionary = {}
	for named: String in names:
		if named.strip_edges().is_empty():
			continue
		if by_name.has(named):
			rows[int(by_name[named])]["count"] = int(rows[int(by_name[named])]["count"]) + 1
			continue
		var row: Dictionary = make_row(named, 1, true)
		row["index"] = -1
		row["indices"] = []
		row["line"] = ""
		row["target"] = ""
		by_name[named] = rows.size()
		rows.append(row)
	return rows

## One row's own fields: name, short, word, count, herb, rank. `has_name`: `named` is a name rather than a room line.
func make_row(named: String, count: int, has_name: bool) -> Dictionary:
	var kind: Dictionary = classifier.classify(named)
	var word: String = classifier.keyword(named, count) if has_name else classifier.matched_word(named)
	var short: String = shortened(classifier.normalise(named)) if has_name else word
	return {"name": named, "short": short, "word": word, "count": count, "herb": kind.get("category") == "herb",
		"fixture": fixed_names().is_fixed_name(named), "rank": prominence(named, kind)}

## The prominence of a thing of this name (the rule above): lower is more prominent.
func prominence(named: String, kind: Dictionary) -> int:
	var key: String = stats.key_for(named) if stats != null else ""
	var row: int = faine_row(key) if not key.is_empty() else -1
	if row >= 0 and row < FIRST_ROWS:
		return TIER_FIRST_ROWS * RANK_STEP + row
	if row >= 0:
		return TIER_LISTED * RANK_STEP + mini(row, RANK_STEP - 1)
	if not key.is_empty() or classifier.item_texture(named, "", false) != null:
		return TIER_KNOWN * RANK_STEP
	if bool(kind.get("matched", false)):
		return TIER_KIND * RANK_STEP
	return TIER_OTHER * RANK_STEP

## The `most` rows a marker shows pictures of: the herbs (`herbs` true) or the rest, the most prominent first, equal
## ones in MUME's order.
static func shown(rows: Array[Dictionary], herbs: bool, most: int) -> Array[Dictionary]:
	var picked: Array[Dictionary] = []
	for row: Dictionary in rows:
		if bool(row.get("herb", false)) == herbs:
			picked.append(row)
	var order: Dictionary = {}
	for place: int in range(picked.size()):
		order[picked[place]] = place
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if herbs or int(a["rank"]) == int(b["rank"]):
			return int(order[a]) < int(order[b])
		return int(a["rank"]) < int(b["rank"]))
	return picked.slice(0, most)

## `text` cut to SHORT_LETTERS at a word, with an ellipsis where it was cut.
static func shortened(text: String) -> String:
	if text.length() <= SHORT_LETTERS:
		return text
	var words: PackedStringArray = text.split(" ", false)
	var kept: String = ""
	for word: String in words:
		var longer: String = word if kept.is_empty() else kept + " " + word
		if longer.length() > SHORT_LETTERS - 1:
			break
		kept = longer
	return (kept if not kept.is_empty() else text.left(SHORT_LETTERS - 1)) + "…"

## The row as an item the one item card (ItemTooltip.for_item()) and the inventory's pictures know: name and count.
static func as_item(row: Dictionary) -> Dictionary:
	return {"name": str(row.get("name", "")), "count": int(row.get("count", 1)), "text": str(row.get("line", ""))}

## The picture of a row, as the inventory finds it (ItemClassifier.item_texture(): exact art, else its kind's).
func picture(row: Dictionary) -> Texture2D:
	var named: String = str(row.get("name", ""))
	return classifier.item_texture(named, str(classifier.classify(named).get("icon", "")))

## What a command names the thing at `index` of the room's objects by (MMapper.Room.Contents, in MUME's order): MMapper's
## own target where it gave one ("2.chest"); else the keyword of the name MUME marked up (MMapper's keyword for a thing
## it named none for), numbered among the things before it that answer to it, as MUME counts ("2.sword", FIX.29); ""
## where no word is sure (neither a name nor a keyword, or a word no command takes), and then nothing is sent for it.
## The one rule of the room menu, the thing card, the loot icons and dialog and the inventory's Ground drawer
## (Inventory.ground_target(), FIX.819).
static func plain_target(objects: Array[Dictionary], index: int, sorter: ItemClassifier) -> String:
	if index < 0 or index >= objects.size() or sorter == null:
		return ""
	var object: Dictionary = objects[index]
	var said: Variant = object.get("target")
	if said is String and not (said as String).is_empty() and not (said as String).contains(" "):
		return said
	var given: Variant = object.get("name")
	var word: String = ""
	if given is String and not (given as String).strip_edges().is_empty():
		word = sorter.keyword(str(given), maxi(int(object.get("count", 1)), 1))
	elif object.get("keyword") is String:
		word = str(object.get("keyword"))
	if word.is_empty() or not word.is_valid_identifier():
		return ""
	var place: int = 1
	for other: int in range(index):
		var name: Variant = objects[other].get("name")
		var keyword: Variant = objects[other].get("keyword")
		if (name is String and sorter.answers(str(name), word)) or (keyword is String and keyword == word):
			place += maxi(int(objects[other].get("count", 1)), 1)
	return ItemClassifier.target(word, place)
