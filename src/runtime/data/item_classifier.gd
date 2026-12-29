class_name ItemClassifier
extends RefCounted

# What an item is, from nothing but the name MUME gives it: a category, the slot it is usually
# worn in, the icon the inventory window draws it with, and the keyword a command names it by.
#
# MUME sends no item types. MMapper splits each listed line into its name, count, condition and
# flags; sorting the name into a kind of thing is presentation, so it happens here, from the
# table in data/items/categories.json, the way the creature catalogue sorts mobs by their name
# words. The table is tried in four passes, the first match winning:
#
# 1. a keyword of more than one word ("water skin", "lock pick") anywhere in the head phrase;
# 2. the head noun itself, exactly ("keyring", "ring", "boots");
# 3. the head noun ending in a keyword ("shortsword" in "sword", "warhammer" in "hammer");
# 4. any other word of the head phrase ("a flask of orkish draught" by "draught").
#
# The head phrase is the name without its article or count word, cut before " with ", " which "
# and the like, so that "a keyring with several keys" is a keyring. Its head noun is the last
# word, or for "X of Y" the word before "of" ("a flask of orkish draught" is a flask), unless
# that word is a measure ("a pair of metal boots", "an old length of iron chain"), when it is the
# noun of what follows.
#
# The slot is only a hint for the window: for worn things MUME's own label is the truth, and for
# carried ones MUME decides and refuses what does not fit, so nothing is forbidden on a guess.
#
# Keywords follow what players typed in the logs: the head noun ("cloak", "boots", "draught",
# "set" for a set of lock picks), numbered by MUME's N.keyword counting among the items in the
# same listing that answer to it (nth_in()).

const DEFAULT_PATH: String = "res://data/items/categories.json"
const ICON_FOLDER: String = "res://assets/items/icons/"

var articles: PackedStringArray = []
## Count words, longest first, so that "a dozen" is taken before "a".
var count_words: PackedStringArray = []
var measures: PackedStringArray = []
var cut_before: PackedStringArray = []
var keep_plural: PackedStringArray = []
var categories: Dictionary = {}
var slots: Dictionary = {}
## The table's `light_states`: the words that say a light source gives light or is covered (light_of()).
var light_states: Dictionary = {}
var rules: Array[Dictionary] = []
var fallback: Dictionary = {"category": "misc", "kind": "", "glyph": "bundle"}
var error: String = ""
var _icons: Dictionary = {}
var _artwork: Dictionary = {}
var _defaults: Dictionary = {}
var _artwork_loaded: bool = false

func _init(path: String = DEFAULT_PATH) -> void:
	if not path.is_empty():
		load_table(path)

## Reads the table. False, with `error` set, when it cannot be used; every name then falls back
## to the plain bundle.
func load_table(path: String) -> bool:
	if not FileAccess.file_exists(path):
		error = "No item table at " + path
		return false
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		error = path + " is not a JSON object"
		return false
	var table: Dictionary = parsed
	articles = TypedRead.strings(table, "articles")
	var counts: Array = TypedRead.arr(table, "count_words").duplicate()
	counts.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).length() > str(b).length())
	count_words = PackedStringArray(counts)
	measures = TypedRead.strings(table, "measures")
	cut_before = TypedRead.strings(table, "cut_before")
	keep_plural = TypedRead.strings(table, "keep_plural")
	categories = table.get("categories", {})
	slots = table.get("slots", {})
	light_states = TypedRead.dict(table, "light_states")
	var given: Dictionary = TypedRead.dict(table, "fallback")
	if not given.is_empty():
		fallback = given
	rules.clear()
	for entry: Variant in table.get("rules", []):
		if entry is Dictionary:
			rules.append(entry)
	return true

# -- The name ---------------------------------------------------------------------------------

## The name in lower case, without its article, count word or "pair of".
func normalise(name: String) -> String:
	var text: String = name.strip_edges().to_lower()
	var changed: bool = true
	while changed:
		changed = false
		for word: String in count_words:
			if text.begins_with(word + " "):
				text = text.substr(word.length() + 1).strip_edges()
				changed = true
		for word: String in articles:
			if text.begins_with(word + " "):
				text = text.substr(word.length() + 1).strip_edges()
				changed = true
	return text

## The part of the name that says what the thing is: "keyring" for "a keyring with several keys".
func head_phrase(name: String) -> String:
	var text: String = normalise(name)
	var cut: int = text.length()
	for marker: String in cut_before:
		var at: int = text.find(marker)
		if at > 0 and at < cut:
			cut = at
	return text.substr(0, cut).strip_edges()

## The word the head phrase is about: "flask" for "flask of orkish draught", "boots" for "black
## pair of padded boots", "chain" for "old length of iron chain".
func noun(name: String) -> String:
	return _noun_of(head_phrase(name))

func _noun_of(phrase: String) -> String:
	var at: int = phrase.find(" of ")
	if at > 0:
		var before: String = _last_word(phrase.substr(0, at))
		if before in measures or singular(before) in measures:
			var after: String = phrase.substr(at + 4).strip_edges()
			for word: String in articles:
				if after.begins_with(word + " "):
					after = after.substr(word.length() + 1)
			return _noun_of(after)
		return before
	return _last_word(phrase)

static func _last_word(phrase: String) -> String:
	var words: PackedStringArray = phrase.strip_edges().split(" ", false)
	if words.is_empty():
		return ""
	return _trim(words[words.size() - 1])

## A word without the punctuation around it; hyphens inside are kept ("pick-axe").
static func _trim(word: String) -> String:
	var text: String = word
	while not text.is_empty() and not _is_letter(text[0]):
		text = text.substr(1)
	while not text.is_empty() and not _is_letter(text[text.length() - 1]):
		text = text.left(text.length() - 1)
	return text

static func _is_letter(character: String) -> bool:
	var code: int = character.unicode_at(0)
	return (code >= 97 and code <= 122) or (code >= 65 and code <= 90) or code > 127

## A naive singular, enough for item names: "flasks" to "flask", "berries" to "berry". Words
## MUME names in the plural anyway ("boots", "gloves", "leaves") are kept as they are.
func singular(word: String) -> String:
	if word in keep_plural or word.length() <= 3:
		return word
	if word.ends_with("ies"):
		return word.left(word.length() - 3) + "y"
	for ending: String in ["ches", "shes", "sses", "xes", "toes"]:
		if word.ends_with(ending):
			return word.left(word.length() - 2)
	if word.ends_with("s") and not word.ends_with("ss") and not word.ends_with("us"):
		return word.left(word.length() - 1)
	return word

## The head phrase's words, each also in its singular.
func _words(phrase: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for part: String in phrase.replace(",", " ").split(" ", false):
		var word: String = _trim(part)
		if word.is_empty():
			continue
		result.append(word)
		var one: String = singular(word)
		if one != word:
			result.append(one)
	return result

# -- Sorting ------------------------------------------------------------------------------------

## What the item is: category and its label, kind, slot hint ("" when none), icon (a file name
## in assets/items/icons/ without .png, or ""), glyph (a shape item_glyphs.gd draws, or ""),
## whether it holds things, and the head noun.
## Whether `item` (a listed line: name, flags) is a light source and whether it gives light now, the one reader of MUME's
## light words (the table's `light_states`): {"source": a light by its kind (category light) or by its words, "lit": it
## gives light, "covered": its light is covered}. A light with none of the words is carried unlit (snuffed, out of oil).
func light_of(item: Dictionary) -> Dictionary:
	var name: String = str(item.get("name", "")).to_lower()
	var said: PackedStringArray = [name]
	var flags: Variant = item.get("flags", [])
	if flags is Array or flags is PackedStringArray:
		for flag: Variant in flags:
			said.append(str(flag).to_lower())
	var words: PackedStringArray = name.replace(",", " ").split(" ", false)
	var lit: bool = false
	for word: String in TypedRead.strings(light_states, "lit_name_words"):
		lit = lit or word in words
	var covered: bool = false
	for line: String in said:
		for word: String in TypedRead.strings(light_states, "lit"):
			lit = lit or line.contains(word)
		for word: String in TypedRead.strings(light_states, "covered"):
			covered = covered or line.contains(word)
	var source: bool = str(classify(name).get("category", "")) == "light" or lit or covered
	return {"source": source, "lit": lit and not covered, "covered": covered}

func classify(name: String) -> Dictionary:
	var phrase: String = head_phrase(name)
	var head: String = _noun_of(phrase)
	var rule: Dictionary = _match(phrase, head)
	var category: String = str(rule.get("category", "misc"))
	return {
		"category": category,
		"label": str(categories.get(category, category.capitalize())),
		"kind": str(rule.get("kind", "")),
		"slot": str(rule.get("slot", "")),
		"icon": str(rule.get("icon", "")),
		"glyph": str(rule.get("glyph", "" if rule.has("icon") else "bundle")),
		"container": TypedRead.flag(rule, "container", false),
		"noun": head,
		"matched": not rule.is_empty() and rule != fallback,
	}

func _match(phrase: String, head: String) -> Dictionary:
	return _match_word(phrase, head)[0]

## The word of this table a name was sorted by, "" where none: "sword" for "A long sword has been left here.", "athelas"
## for "some athelas". A room line MMapper could give no name for is labelled by it (LootRows, FEAT.24): a word of
## this table, not a reading of MUME's sentence.
func matched_word(name: String) -> String:
	var phrase: String = head_phrase(name)
	return str(_match_word(phrase, _noun_of(phrase))[1])

## [the rule, the keyword it matched by] for _match(); [fallback, ""] where none.
func _match_word(phrase: String, head: String) -> Array:
	var padded: String = " " + phrase.replace(",", " ") + " "
	var single: String = " " + " ".join(_singular_words(phrase)) + " "
	# 1: keywords of more than one word, anywhere in the phrase.
	for rule: Dictionary in rules:
		for keyword: String in rule.get("keywords", []):
			if keyword.contains(" ") and (padded.contains(" " + keyword + " ") or single.contains(" " + keyword + " ")
					or padded.contains(" " + keyword)):
				return [rule, keyword]
	var heads: PackedStringArray = [head, singular(head)]
	# 2: the head noun, exactly.
	for rule: Dictionary in rules:
		for keyword: String in rule.get("keywords", []):
			if keyword in heads:
				return [rule, keyword]
	# 3: the head noun ending in a keyword: "shortsword", "warhammer", "longbow".
	for rule: Dictionary in rules:
		for keyword: String in rule.get("keywords", []):
			if keyword.length() >= 3 and not keyword.contains(" ") and (head.ends_with(keyword) or singular(head).ends_with(keyword)):
				return [rule, keyword]
	# 4: any other word of the phrase.
	var words: PackedStringArray = _words(phrase)
	for rule: Dictionary in rules:
		for keyword: String in rule.get("keywords", []):
			if keyword in words:
				return [rule, keyword]
	return [fallback, ""]

func _singular_words(phrase: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for part: String in phrase.replace(",", " ").split(" ", false):
		result.append(singular(_trim(part)))
	return result

## The words a tooltip uses for a slot id: "the neck", "a finger". An unknown slot is written as
## it came, underscores as spaces.
func slot_words(slot: String) -> String:
	return str(slots.get(slot, slot.replace("_", " ")))

# -- Keywords and targets -----------------------------------------------------------------------

## The word a command names this item by: its head noun, in the singular when the listing
## grouped several ("two azure scrolls" answer to "scroll").
func keyword(name: String, count: int = 1) -> String:
	var word: String = noun(name)
	if word.is_empty():
		var words: PackedStringArray = normalise(name).split(" ", false)
		word = _trim(words[words.size() - 1]) if not words.is_empty() else ""
	if count > 1:
		word = singular(word)
	return word

## Whether an item of this name would answer to `word`, as far as its name tells: one of its
## words, or that word's singular, is it. MUME's own keyword lists are not published, so this is
## the best reading of the name.
func answers(name: String, word: String) -> bool:
	if word.is_empty():
		return false
	return word in answer_words(name)

## Every word an item of this name answers to, as answers() reads it, some more than once: for
## whoever asks about many words at once and would rather read the name once.
func answer_words(name: String) -> PackedStringArray:
	var words: PackedStringArray = _words(normalise(name).replace("-", " "))
	words.append_array(_words(normalise(name)))
	return words

## Where the item at `index` stands among the items of `items` (Dictionaries with name and
## count, in MUME's order) that answer to `word`: 1 for the first. A grouped line ("two azure
## scrolls") takes as many places as it counts.
func nth_in(items: Array, index: int, word: String) -> int:
	var place: int = 1
	for i: int in range(mini(index, items.size())):
		var other: Dictionary = items[i]
		if answers(str(other.get("name", "")), word):
			place += maxi(TypedRead.int_of(other, "count", 1), 1)
	return place

## "ring" for the first, "2.ring" for the second: MUME's way of choosing among namesakes.
static func target(word: String, nth: int) -> String:
	return word if nth <= 1 else "%d.%s" % [nth, word]

## The target for the item at `index` of `items`: its keyword, numbered among its namesakes.
func target_in(items: Array, index: int) -> String:
	if index < 0 or index >= items.size():
		return ""
	var item: Dictionary = items[index]
	var word: String = keyword(str(item.get("name", "")), TypedRead.int_of(item, "count", 1))
	return target(word, nth_in(items, index, word))

func sure_in(items: Array, word: String, unplaced: Array) -> bool:
	for moved: Variant in unplaced:
		var name: String = str(moved)
		if name.is_empty():
			return false
		if not answers(name, word):
			continue
		var rows: PackedStringArray = []
		for other: Dictionary in items:
			if answers(str(other.get("name", "")), word):
				rows.append(str(other.get("name", "")).to_lower())
		if rows != PackedStringArray([name]):
			return false
	return true

static func loss_unsure(items: Array, name: String) -> bool:
	var first: Dictionary = {}
	var last_at: int = -1
	var at: int = -1
	for item: Dictionary in items:
		at += 1
		if str(item.get("name", "")).to_lower() != name.to_lower():
			continue
		if last_at >= 0 and (at != last_at + 1 or item.get("condition") != first.get("condition")):
			return true
		if last_at < 0:
			first = item
		last_at = at
	return false

# -- Icons --------------------------------------------------------------------------------------

## Exact item art wins. Missing art uses kind, category, then miscellaneous defaults.
## Callers may opt out of defaults when checking whether a specific picture is known.
func item_texture(item_name: String, category_icon: String = "", include_defaults: bool = true) -> Texture2D:
	if item_name.strip_edges().is_empty():
		return null
	_load_artwork()
	var picture: Texture2D = _artwork_texture(TypedRead.dict(_artwork, _artwork_key(item_name)), "generated")
	if picture != null:
		return picture
	if include_defaults:
		picture = default_texture(classify(item_name))
		if picture != null:
			return picture
	return icon_texture(category_icon)

func _load_artwork() -> void:
	if not _artwork_loaded:
		_artwork_loaded = true
		var index_path := "res://assets/items/generated/index.json"
		if FileAccess.file_exists(index_path):
			var parsed: Variant = JsonFile.read(index_path)
			if parsed is Dictionary:
				var artwork_index: Dictionary = parsed
				_artwork = artwork_index.get("items", {})
		var defaults_path := "res://assets/items/defaults/index.json"
		if FileAccess.file_exists(defaults_path):
			var parsed: Variant = JsonFile.read(defaults_path)
			if parsed is Dictionary:
				_defaults = parsed

func default_texture(info: Dictionary) -> Texture2D:
	_load_artwork()
	var category: String = str(info.get("category", "misc"))
	var identity: String = category + "/" + str(info.get("kind", ""))
	var kinds: Dictionary = _defaults.get("kinds", {})
	var broad: Dictionary = _defaults.get("categories", {})
	for entry: Dictionary in [kinds.get(identity, {}), broad.get(category, {}), _defaults.get("fallback", {})]:
		var picture: Texture2D = _artwork_texture(entry, "defaults")
		if picture != null:
			return picture
	return null

func _artwork_texture(entry: Dictionary, folder: String) -> Texture2D:
	var path: String = str(entry.get("path", ""))
	if path.begins_with("res://assets/items/" + folder + "/") and not path.contains("..") and path.ends_with(".png"):
		if not _icons.has(path):
			var picture: Texture2D = null
			if ResourceLoader.exists(path):
				picture = load(path) as Texture2D
			elif FileAccess.file_exists(path):
				var image := Image.load_from_file(ProjectSettings.globalize_path(path))
				if image != null and not image.is_empty():
					picture = ImageTexture.create_from_image(image)
			_icons[path] = picture
		if _icons[path] != null:
			return _icons[path]
	return null

static func _artwork_key(item_name: String) -> String:
	var text := " ".join(item_name.strip_edges().replace("*", " ").split(" ", false)).to_lower()
	while text.ends_with(".") or text.ends_with("!"):
		text = text.left(text.length() - 1)
	for article: String in ["a ", "an ", "the ", "some "]:
		if text.begins_with(article):
			text = text.substr(article.length())
			break
	return text.strip_edges()

## The icon texture for an icon name, or null. Imported textures are used where the import has
## run; otherwise the PNG is read directly, so that a fresh checkout still shows its icons.
func icon_texture(icon: String) -> Texture2D:
	if icon.is_empty():
		return null
	if _icons.has(icon):
		return _icons[icon]
	var path: String = ICON_FOLDER + icon + ".png"
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	_icons[icon] = texture
	return texture
