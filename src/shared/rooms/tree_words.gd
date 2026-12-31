class_name TreeWords
extends RefCounted
const LapSpy_tree_words = preload("res://tools/lap_spy.gd")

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
const NEXT_TO: int = 12
const NEAR: String = "(?:%s),?(?: (?!(?:number|stands?|groups?|clusters?|variety|clumps?|groves?|circle|ring|expanse|forests?|woods?|amount|part|fields?|area|and|of)\\b)[\\w-]+,?){0,%d} (?:%s)"

static func table() -> Dictionary:
	LapSpy_tree_words.lap("tree_words:25")
	return JsonFile.fixed(PATH)

static func state_words(state: String) -> Variant:
	LapSpy_tree_words.lap("tree_words:28")
	return (table()["states"] as Dictionary)[state]

static func pattern(text: String) -> String:
	LapSpy_tree_words.lap("tree_words:31")
	var single: String = str(table()["single"])
	LapSpy_tree_words.lap("tree_words:32")
	return text.replace("TREE", "%s|%s" % [table()["plural"], single]).replace("ONE", single)

static func is_one(item: Dictionary) -> bool:
	LapSpy_tree_words.lap("tree_words:35")
	var name: String = str(item["prop"])
	LapSpy_tree_words.lap("tree_words:36")
	return str(item.get("origin", "")) != "seeded" and PropNames.kind_of(name) == KIND and PropNames.appearance_of(name).is_empty()

static func found(words: String, text: String) -> RegExMatch:
	LapSpy_tree_words.lap("tree_words:39")
	return WordLists.compiled(words).search(text)

static func says(state: String, text: String) -> bool:
	LapSpy_tree_words.lap("tree_words:42")
	return found(pattern(str(state_words(state))), text) != null

static func said(words: String, text: String) -> bool:
	LapSpy_tree_words.lap("tree_words:45")
	return found("\\b(?:%s)\\b" % words, text) != null

static func key_of(id: String, item: Dictionary) -> String:
	LapSpy_tree_words.lap("tree_words:48")
	return "%s|%s|%s|%s|%s" % [id, item["prop"], item.get("size", ""), item.get("where", ""), item.get("evidence", "")]

static func known(catalogue: MapCatalogue, id: String, item: Dictionary) -> bool:
	LapSpy_tree_words.lap("tree_words:51")
	return catalogue.derived_get(MEMO, key_of(id, item)) != null

static func of(catalogue: MapCatalogue, id: String, item: Dictionary) -> Dictionary:
	LapSpy_tree_words.lap("tree_words:54")
	var key: String = key_of(id, item)
	LapSpy_tree_words.lap("tree_words:55")
	var kept: Variant = catalogue.derived_get(MEMO, key)
	LapSpy_tree_words.lap("tree_words:56")
	return kept if kept != null else catalogue.derived_keep(MEMO, key, read(item, RoomWords.description_of(catalogue, id)))

static func warm() -> float:
	LapSpy_tree_words.lap("tree_words:59")
	var catalogue := MapCatalogue.new()
	LapSpy_tree_words.lap("tree_words:60")
	catalogue.index_room({"room_id": "warm", "server_id": "", "map_position_enu": [0, 0, 0]})
	LapSpy_tree_words.lap("tree_words:61")
	var sum: float = 0.0
	LapSpy_tree_words.lap("tree_words:62")
	for turn: int in range(2):
		LapSpy_tree_words.lap("tree_words:63")
		for words: String in ["tree \"a tall, old oak\"", "tree \"a dead tree\" (a dead tree; middle)"]:
			LapSpy_tree_words.lap("tree_words:64")
			sum += float(of(catalogue, "warm", {"prop": KIND, "evidence": "reading: %s [rr-7]" % words}).size())
	LapSpy_tree_words.lap("tree_words:65")
	return sum

static func reader(catalogue: MapCatalogue, id: String) -> Callable:
	LapSpy_tree_words.lap("tree_words:68")
	return func(item: Dictionary) -> Dictionary: return TreeWords.of(catalogue, id, item)

static func read(item: Dictionary, description: String) -> Dictionary:
	LapSpy_tree_words.lap("tree_words:71")
	if not is_one(item):
		LapSpy_tree_words.lap("tree_words:72")
		return {"between": stands_between(item)}
	LapSpy_tree_words.lap("tree_words:73")
	var evidence: String = str(item.get("evidence", ""))
	LapSpy_tree_words.lap("tree_words:74")
	var layers: Array[String] = layers_of(evidence)
	LapSpy_tree_words.lap("tree_words:75")
	var words: String = words_of(evidence)
	LapSpy_tree_words.lap("tree_words:76")
	var sentence: String = sentence_of(evidence, description)
	LapSpy_tree_words.lap("tree_words:77")
	return {"state": state_of(layers, words, sentence), "size": size_of(str(item.get("size", "")), layers, words), "species": species_of(layers, sentence),
		"place": place_of(item, words), "here": stands_here(item, words, sentence), "plural": said(str(table()["plural"]), words)}

static func words_of(evidence: String) -> String:
	LapSpy_tree_words.lap("tree_words:81")
	var text: String = RoomWords.normalize(evidence).trim_prefix("reading: ")
	LapSpy_tree_words.lap("tree_words:82")
	var tail: int = text.rfind("[rr-7")
	LapSpy_tree_words.lap("tree_words:83")
	if tail >= 0:
		LapSpy_tree_words.lap("tree_words:84")
		text = text.left(tail)
	LapSpy_tree_words.lap("tree_words:85")
	var first: int = text.find(" ")
	LapSpy_tree_words.lap("tree_words:86")
	return text.substr(first + 1) if first >= 0 else ""

static func quote_of(evidence: String) -> String:
	LapSpy_tree_words.lap("tree_words:89")
	var parts: PackedStringArray = RoomWords.normalize(evidence).split("\"")
	LapSpy_tree_words.lap("tree_words:90")
	return parts[1] if parts.size() > 2 else ""

static func layers_of(evidence: String) -> Array[String]:
	LapSpy_tree_words.lap("tree_words:93")
	var words: String = words_of(evidence)
	LapSpy_tree_words.lap("tree_words:94")
	var parts: PackedStringArray = words.split("\"")
	LapSpy_tree_words.lap("tree_words:95")
	if parts.size() < 3:
		LapSpy_tree_words.lap("tree_words:96")
		return [words]
	LapSpy_tree_words.lap("tree_words:97")
	var detail: String = parts[-1].get_slice("(", 1).get_slice(";", 0).get_slice(")", 0) if parts[-1].contains("(") else ""
	LapSpy_tree_words.lap("tree_words:98")
	return [parts[1], detail, parts[0].strip_edges()]

static func sentence_of(evidence: String, description: String) -> String:
	LapSpy_tree_words.lap("tree_words:101")
	var quote: String = quote_of(evidence)
	LapSpy_tree_words.lap("tree_words:102")
	var at: int = description.find(quote) if not quote.is_empty() else -1
	LapSpy_tree_words.lap("tree_words:103")
	if at < 0:
		LapSpy_tree_words.lap("tree_words:104")
		return ""
	LapSpy_tree_words.lap("tree_words:105")
	var from: int = description.rfind(".", at) + 1
	LapSpy_tree_words.lap("tree_words:106")
	var to: int = description.find(".", at + quote.length() - 1)
	LapSpy_tree_words.lap("tree_words:107")
	return description.substr(from, (to if to >= 0 else description.length()) - from).strip_edges()

static func state_of(layers: Array[String], words: String, sentence: String) -> String:
	LapSpy_tree_words.lap("tree_words:110")
	if says("none", words) or (says("shrub", words) and not says("tree", words + " . " + sentence) and not says("parts", sentence) and species_of(layers, sentence).is_empty()):
		LapSpy_tree_words.lap("tree_words:111")
		return NONE
	LapSpy_tree_words.lap("tree_words:112")
	for text: String in layers:
		LapSpy_tree_words.lap("tree_words:113")
		if lies(text, ""):
			LapSpy_tree_words.lap("tree_words:114")
			return LYING
	LapSpy_tree_words.lap("tree_words:115")
	if lies(sentence, layers[0]):
		LapSpy_tree_words.lap("tree_words:116")
		return LYING
	LapSpy_tree_words.lap("tree_words:117")
	if layers.all(func(text: String) -> bool: return text.is_empty() or is_stump(text)) and not layers[0].is_empty():
		LapSpy_tree_words.lap("tree_words:118")
		return STUMP
	LapSpy_tree_words.lap("tree_words:119")
	for text: String in layers:
		LapSpy_tree_words.lap("tree_words:120")
		if says("living", text):
			LapSpy_tree_words.lap("tree_words:121")
			return LIVING
		LapSpy_tree_words.lap("tree_words:122")
		if not text.is_empty() and is_dead(text):
			LapSpy_tree_words.lap("tree_words:123")
			return DEAD
	LapSpy_tree_words.lap("tree_words:124")
	return LIVING

static func lies(text: String, about: String) -> bool:
	LapSpy_tree_words.lap("tree_words:127")
	for one: String in state_words("lying"):
		LapSpy_tree_words.lap("tree_words:128")
		var hit: RegExMatch = found(pattern(one), text)
		LapSpy_tree_words.lap("tree_words:129")
		if hit != null and not says("several", text.left(hit.get_start())) and (about.is_empty() or touches(text, hit, about)):
			LapSpy_tree_words.lap("tree_words:130")
			return true
	LapSpy_tree_words.lap("tree_words:131")
	return false

static func touches(text: String, hit: RegExMatch, about: String) -> bool:
	LapSpy_tree_words.lap("tree_words:134")
	var from: int = text.find(about)
	LapSpy_tree_words.lap("tree_words:135")
	var to: int = from + about.length()
	LapSpy_tree_words.lap("tree_words:136")
	if from < 0:
		LapSpy_tree_words.lap("tree_words:137")
		return false
	LapSpy_tree_words.lap("tree_words:138")
	var between: String = text.substr(hit.get_end(), from - hit.get_end()) if from > hit.get_end() else text.substr(to, hit.get_start() - to) if hit.get_start() > to else ""
	LapSpy_tree_words.lap("tree_words:139")
	return between.length() <= NEXT_TO and not said("and|as|or", between) and not between.contains(",")

static func is_stump(text: String) -> bool:
	LapSpy_tree_words.lap("tree_words:142")
	var hit: RegExMatch = found(pattern(str(state_words("stump"))), text)
	LapSpy_tree_words.lap("tree_words:143")
	return hit != null and not says("tree", text.left(hit.get_start()) + " . " + text.substr(hit.get_end())) and not says("parts", text)

static func is_dead(text: String) -> bool:
	LapSpy_tree_words.lap("tree_words:146")
	if says("leafless", text):
		LapSpy_tree_words.lap("tree_words:147")
		return true
	LapSpy_tree_words.lap("tree_words:148")
	var first: RegExMatch = found(pattern(str(state_words("stem"))), text)
	LapSpy_tree_words.lap("tree_words:149")
	if first == null:
		LapSpy_tree_words.lap("tree_words:150")
		var alone: RegExMatch = found(pattern(str(state_words("dead_alone"))), text)
		LapSpy_tree_words.lap("tree_words:151")
		return alone != null and not says("parts", text) and not says("ones", text.left(alone.get_start()))
	LapSpy_tree_words.lap("tree_words:152")
	for one: String in state_words("dead"):
		LapSpy_tree_words.lap("tree_words:153")
		var hit: RegExMatch = found(pattern(one), text)
		LapSpy_tree_words.lap("tree_words:154")
		if hit != null and hit.get_start() <= first.get_start() and hit.get_end() >= first.get_end():
			LapSpy_tree_words.lap("tree_words:155")
			return true
	LapSpy_tree_words.lap("tree_words:156")
	return false

static func size_said(text: String, reach: int = 2) -> String:
	LapSpy_tree_words.lap("tree_words:159")
	for row: Array in table()["size_words"]:
		LapSpy_tree_words.lap("tree_words:160")
		if found(pattern("\\b%s\\b" % (NEAR % [row[1], reach, "TREE"])), text) != null:
			LapSpy_tree_words.lap("tree_words:161")
			return str(row[0])
	LapSpy_tree_words.lap("tree_words:162")
	return ""

static func size_listed(text: String) -> String:
	LapSpy_tree_words.lap("tree_words:165")
	for row: Array in table()["size_words"]:
		LapSpy_tree_words.lap("tree_words:166")
		if found("^(?:%s)," % row[1], text) != null:
			LapSpy_tree_words.lap("tree_words:167")
			return str(row[0])
	LapSpy_tree_words.lap("tree_words:168")
	return ""

static func size_of(told: String, layers: Array[String], words: String) -> String:
	LapSpy_tree_words.lap("tree_words:171")
	var size: String = told if (table()["sizes"] as Dictionary).has(told) else size_said(words)
	LapSpy_tree_words.lap("tree_words:172")
	for text: String in layers:
		LapSpy_tree_words.lap("tree_words:173")
		size = size if not size.is_empty() else size_listed(text)
	LapSpy_tree_words.lap("tree_words:174")
	if not size in TALL:
		LapSpy_tree_words.lap("tree_words:175")
		return size if not size.is_empty() else NORMAL
	LapSpy_tree_words.lap("tree_words:176")
	for text: String in layers:
		LapSpy_tree_words.lap("tree_words:177")
		var here: String = size_said(text, 1)
		LapSpy_tree_words.lap("tree_words:178")
		if here in TALL:
			LapSpy_tree_words.lap("tree_words:179")
			return size
		LapSpy_tree_words.lap("tree_words:180")
		if here == SMALL:
			LapSpy_tree_words.lap("tree_words:181")
			return SMALL
	LapSpy_tree_words.lap("tree_words:182")
	return NORMAL if says("short", words) else size

static func species_of(layers: Array[String], sentence: String) -> String:
	LapSpy_tree_words.lap("tree_words:185")
	var rows: Array = [[str((table()["fruit"] as Dictionary)["words"]), FRUIT], [str(table()["mixed"]), MIXED]]
	LapSpy_tree_words.lap("tree_words:186")
	rows.append_array(NatureKit.tree_trial().get("species", []))
	LapSpy_tree_words.lap("tree_words:187")
	for text: String in layers + ([sentence] as Array[String]):
		LapSpy_tree_words.lap("tree_words:188")
		var kind: String = TreeSpecies.read_species("", text, rows) if not text.is_empty() else ""
		LapSpy_tree_words.lap("tree_words:189")
		if not kind.is_empty():
			LapSpy_tree_words.lap("tree_words:190")
			return kind
	LapSpy_tree_words.lap("tree_words:191")
	return ""

static func place_said(text: String, places: Array[String]) -> String:
	LapSpy_tree_words.lap("tree_words:194")
	for place: String in places:
		LapSpy_tree_words.lap("tree_words:195")
		if said(str((table()["places"] as Dictionary)[place]), text):
			LapSpy_tree_words.lap("tree_words:196")
			return place
	LapSpy_tree_words.lap("tree_words:197")
	return ""

static func place_of(item: Dictionary, words: String) -> String:
	LapSpy_tree_words.lap("tree_words:200")
	if not PropNames.side_of(str(item["prop"])).is_empty():
		LapSpy_tree_words.lap("tree_words:201")
		return ""
	LapSpy_tree_words.lap("tree_words:202")
	var where: String = RoomWords.normalize(str(item.get("where", "")))
	LapSpy_tree_words.lap("tree_words:203")
	var place: String = place_said(where, [MIDDLE, ROWS, FRONT])
	LapSpy_tree_words.lap("tree_words:204")
	if not place.is_empty() or not where in (table()["vague"] as Array):
		LapSpy_tree_words.lap("tree_words:205")
		return place
	LapSpy_tree_words.lap("tree_words:206")
	if where != "around" and said(str(table()["told_middle"]), words):
		LapSpy_tree_words.lap("tree_words:207")
		return MIDDLE
	LapSpy_tree_words.lap("tree_words:208")
	return place_said(words, [ROWS, FRONT])

static func stands_here(item: Dictionary, words: String, sentence: String) -> bool:
	LapSpy_tree_words.lap("tree_words:211")
	var told: String = "%s . %s" % [words, RoomWords.normalize(str(item.get("where", "")))]
	LapSpy_tree_words.lap("tree_words:212")
	if PropNames.side_of(str(item["prop"])).is_empty():
		LapSpy_tree_words.lap("tree_words:213")
		return not says("away", told)
	LapSpy_tree_words.lap("tree_words:214")
	var whole: String = told + " . " + sentence
	LapSpy_tree_words.lap("tree_words:215")
	return (says("here", told) or says("beside", whole)) and not says("away", whole)

static func stands_between(item: Dictionary) -> bool:
	LapSpy_tree_words.lap("tree_words:218")
	return str(item.get("origin", "")) != "seeded" and PropNames.kind_of(str(item["prop"])) != KIND \
		and said(str(table()["between"]), RoomWords.normalize("%s . %s" % [item.get("where", ""), item.get("evidence", "")]))

static func merged_quotes(item: Dictionary) -> Array[String]:
	LapSpy_tree_words.lap("tree_words:222")
	var quotes: Array[String] = []
	LapSpy_tree_words.lap("tree_words:223")
	for other: Variant in item.get("also", []):
		LapSpy_tree_words.lap("tree_words:224")
		if str(other).begins_with("prop "):
			LapSpy_tree_words.lap("tree_words:225")
			quotes.append(quote_of(str(other)))
	LapSpy_tree_words.lap("tree_words:226")
	return quotes

static func voiced(quote: String) -> Dictionary:
	LapSpy_tree_words.lap("tree_words:229")
	return {"size": size_said(quote), "where": "", "evidence": "reading: tree \"%s\"" % quote}

static func number_in(quote: String, most: int) -> int:
	LapSpy_tree_words.lap("tree_words:232")
	for number: String in table()["numbers"]:
		LapSpy_tree_words.lap("tree_words:233")
		if said(number, quote):
			LapSpy_tree_words.lap("tree_words:234")
			return mini(int(table()["numbers"][number]), most)
	LapSpy_tree_words.lap("tree_words:235")
	return most if said(str(table()["plural"]), quote) else 1
