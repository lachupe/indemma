class_name TreeWords
extends RefCounted

const PATH: String = "res://data/props/named_trees.json"
const MEMO: StringName = &"tree_words"
const KIND: String = "tree"
const MIDDLE: String = "tree_middle"
const ROWS: String = "tree_rows"
const FRONT: String = "tree_front"
const FRUIT: String = "fruit"
const MIXED: String = "mixed"
const BIRCH: String = "trees_1119_birch"
const SMALL: String = "small"
const NORMAL: String = "normal"
const TALL: Array[String] = ["large", "massive"]
const NONE: String = "none"
const LIVING: String = "living"
const DEAD: String = "dead"
const LYING: String = "lying"
const STUMP: String = "stump"
const LISTED: String = "listed"
const NEXT_TO: int = 12
const NEAR: String = "(?:%s),?(?: (?!(?:number|stands?|groups?|clusters?|variety|clumps?|groves?|circle|ring|expanse|forests?|woods?|amount|part|fields?|area|and|of)\\b)[\\w-]+,?){0,%d} (?:%s)"

static var _patterns: Dictionary = _made()

static func _made() -> Dictionary:
	var words: Dictionary = JsonFile.fixed(PATH)
	var trees: String = "%s|%s" % [words["plural"], words["single"]]
	var out: Dictionary = {"tree": "\\b(?:%s)\\b" % trees, "stem": "\\b(?:%s|trunks?)\\b" % trees}
	for key: String in words["states"]:
		var value: Variant = words["states"][key]
		if value is Array:
			var many: Array[String] = []
			for one: String in value:
				many.append(one.replace("TREE", trees))
			out[key] = many
		else:
			out[key] = str(value).replace("TREE", trees).replace("ONE", words["single"])
	for reach: int in [1, 2]:
		var rows: Array = []
		for row: Array in words["size_words"]:
			rows.append([str(row[0]), "\\b%s\\b" % (NEAR % [row[1], reach, trees])])
		out["size%d" % reach] = rows
	out[LISTED] = (words["size_words"] as Array).map(func(row: Array) -> Array: return [str(row[0]), "^(?:%s)," % row[1]])
	return out

static func table() -> Dictionary:
	return JsonFile.fixed(PATH)

static func is_one(item: Dictionary) -> bool:
	var name: String = str(item["prop"])
	return str(item.get("origin", "")) != "seeded" and PropNames.kind_of(name) == KIND and PropNames.appearance_of(name).is_empty()

static func found(pattern: String, text: String) -> RegExMatch:
	return WordLists.compiled(pattern).search(text)

static func says(state: String, text: String) -> bool:
	return found(str(_patterns[state]), text) != null

static func said(pattern: String, text: String) -> bool:
	return found("\\b(?:%s)\\b" % pattern, text) != null

static func key_of(id: String, item: Dictionary) -> String:
	return "%s|%s|%s|%s|%s" % [id, item["prop"], item.get("size", ""), item.get("where", ""), item.get("evidence", "")]

static func known(catalogue: MapCatalogue, id: String, item: Dictionary) -> bool:
	return catalogue.derived_get(MEMO, key_of(id, item)) != null

static func of(catalogue: MapCatalogue, id: String, item: Dictionary) -> Dictionary:
	var key: String = key_of(id, item)
	var kept: Variant = catalogue.derived_get(MEMO, key)
	return kept if kept != null else catalogue.derived_keep(MEMO, key, read(item, RoomWords.description_of(catalogue, id), RoomWords.name_of(catalogue, id)))

static func reader(catalogue: MapCatalogue, id: String) -> Callable:
	return func(item: Dictionary) -> Dictionary: return TreeWords.of(catalogue, id, item)

static func read(item: Dictionary, description: String, room_name: String = "") -> Dictionary:
	if not is_one(item):
		return {"between": stands_between(item)}
	var evidence: String = str(item.get("evidence", ""))
	var layers: Array[String] = layers_of(evidence)
	var words: String = words_of(evidence)
	var sentence: String = sentence_of(evidence, description)
	return {"state": state_of(layers, words, sentence), "size": size_of(str(item.get("size", "")), layers, words), "species": species_of(layers, sentence),
		"place": place_of(item, words), "here": stands_here(item, words, sentence) and not says("carries", room_name) and not says("carried", description), "plural": said(str(table()["plural"]), words)}

static func words_of(evidence: String) -> String:
	var text: String = RoomWords.normalize(evidence).trim_prefix("reading: ")
	var tail: int = text.rfind("[rr-7")
	if tail >= 0:
		text = text.left(tail)
	var first: int = text.find(" ")
	return text.substr(first + 1) if first >= 0 else ""

static func quote_of(evidence: String) -> String:
	var parts: PackedStringArray = RoomWords.normalize(evidence).split("\"")
	return parts[1] if parts.size() > 2 else ""

static func layers_of(evidence: String) -> Array[String]:
	var words: String = words_of(evidence)
	var parts: PackedStringArray = words.split("\"")
	if parts.size() < 3:
		return [words]
	var detail: String = parts[-1].get_slice("(", 1).get_slice(";", 0).get_slice(")", 0) if parts[-1].contains("(") else ""
	return [parts[1], detail, parts[0].strip_edges()]

static func sentence_of(evidence: String, description: String) -> String:
	var quote: String = quote_of(evidence)
	var at: int = description.find(quote) if not quote.is_empty() else -1
	if at < 0:
		return ""
	var from: int = description.rfind(".", at) + 1
	var to: int = description.find(".", at + quote.length() - 1)
	return description.substr(from, (to if to >= 0 else description.length()) - from).strip_edges()

static func state_of(layers: Array[String], words: String, sentence: String) -> String:
	if says("none", words) or (says("shrub", words) and not says("tree", words + " . " + sentence) and not says("parts", sentence) and species_of(layers, sentence).is_empty()):
		return NONE
	for text: String in layers:
		if lies(text, ""):
			return LYING
	if lies(sentence, layers[0]):
		return LYING
	if layers.all(func(text: String) -> bool: return text.is_empty() or is_stump(text)) and not layers[0].is_empty():
		return STUMP
	for text: String in layers:
		if says("living", text):
			return LIVING
		if not text.is_empty() and is_dead(text):
			return DEAD
	return LIVING

static func lies(text: String, about: String) -> bool:
	for pattern: String in _patterns["lying"]:
		var hit: RegExMatch = found(pattern, text)
		if hit != null and not says("several", text.left(hit.get_start())) and (about.is_empty() or touches(text, hit, about)):
			return true
	return false

static func touches(text: String, hit: RegExMatch, about: String) -> bool:
	var from: int = text.find(about)
	var to: int = from + about.length()
	if from < 0:
		return false
	var between: String = text.substr(hit.get_end(), from - hit.get_end()) if from > hit.get_end() else text.substr(to, hit.get_start() - to) if hit.get_start() > to else ""
	return between.length() <= NEXT_TO and not said("and|as|or", between) and not between.contains(",")

static func is_stump(text: String) -> bool:
	var hit: RegExMatch = found(str(_patterns["stump"]), text)
	return hit != null and not says("tree", text.left(hit.get_start()) + " . " + text.substr(hit.get_end())) and not says("parts", text)

static func is_dead(text: String) -> bool:
	if says("leafless", text):
		return true
	var first: RegExMatch = found(str(_patterns["stem"]), text)
	if first == null:
		var alone: RegExMatch = found(str(_patterns["dead_alone"]), text)
		return alone != null and not says("parts", text) and not says("ones", text.left(alone.get_start()))
	for pattern: String in _patterns["dead"]:
		var hit: RegExMatch = found(pattern, text)
		if hit != null and hit.get_start() <= first.get_start() and hit.get_end() >= first.get_end():
			return true
	return false

static func size_said(text: String, how: String = "size2") -> String:
	for row: Array in _patterns[how]:
		if found(str(row[1]), text) != null:
			return str(row[0])
	return ""

static func size_of(told: String, layers: Array[String], words: String) -> String:
	var size: String = told if (table()["sizes"] as Dictionary).has(told) else size_said(words)
	for text: String in layers:
		size = size if not size.is_empty() else size_said(text, LISTED)
	if not size in TALL:
		return size if not size.is_empty() else NORMAL
	for text: String in layers:
		var here: String = size_said(text, "size1")
		if here in TALL:
			return size
		if here == SMALL:
			return SMALL
	return NORMAL if says("short", words) else size

static func species_of(layers: Array[String], sentence: String) -> String:
	var rows: Array = [[str((table()["fruit"] as Dictionary)["words"]), FRUIT], [str(table()["mixed"]), MIXED]]
	rows.append_array(NatureKit.tree_trial().get("species", []))
	for text: String in layers + ([sentence] as Array[String]):
		var kind: String = TreeSpecies.read_species("", text, rows) if not text.is_empty() else ""
		if not kind.is_empty():
			return kind
	return ""

static func place_said(text: String, places: Array[String]) -> String:
	for place: String in places:
		if said(str((table()["places"] as Dictionary)[place]), text):
			return place
	return ""

static func place_of(item: Dictionary, words: String) -> String:
	if not PropNames.side_of(str(item["prop"])).is_empty():
		return ""
	var where: String = RoomWords.normalize(str(item.get("where", "")))
	var place: String = place_said(where, [MIDDLE, ROWS, FRONT])
	if not place.is_empty() or not where in (table()["vague"] as Array):
		return place
	if where != "around" and said(str(table()["told_middle"]), words):
		return MIDDLE
	return place_said(words, [ROWS, FRONT])

static func stands_here(item: Dictionary, words: String, sentence: String) -> bool:
	var told: String = "%s . %s" % [words, RoomWords.normalize(str(item.get("where", "")))]
	if PropNames.side_of(str(item["prop"])).is_empty():
		return not says("away", told)
	return says("here", told) and not says("away", told + " . " + sentence)

static func stands_between(item: Dictionary) -> bool:
	return str(item.get("origin", "")) != "seeded" and PropNames.kind_of(str(item["prop"])) != KIND \
		and said(str(table()["between"]), RoomWords.normalize("%s . %s" % [item.get("where", ""), item.get("evidence", "")]))

static func merged_quotes(item: Dictionary) -> Array[String]:
	var quotes: Array[String] = []
	for other: Variant in item.get("also", []):
		if str(other).begins_with("prop "):
			quotes.append(quote_of(str(other)))
	return quotes

static func voiced(quote: String) -> Dictionary:
	return {"size": size_said(quote), "where": "", "evidence": "reading: tree \"%s\"" % quote}

static func number_in(quote: String, most: int) -> int:
	for number: String in table()["numbers"]:
		if said(number, quote):
			return mini(int(table()["numbers"][number]), most)
	return most if said(str(table()["plural"]), quote) else 1
