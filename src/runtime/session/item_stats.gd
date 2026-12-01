class_name ItemStats
extends RefCounted

# What players have written down about MUME's gear: data/items/item_stats.json, written by
# tools/import_item_stats.py from Faine's files and the MUME wiki, and only read here (TODO 12.7).
#
#   {"about": ..., "sources": [...], "items": {
#     "engraved broadsword": {"name": "Engraved broadsword", "type": "Slashing Weapons", "weight": 265,
#       "ob": 15, "pb": 0, "damage": 12.2, "delay_pct": 125, "rel_damage": 9.8, "flags": ["Magic"],
#       "aliases": ["Sting"], "source": "wiki", "other": {"wiki": {...}}, "variants": [{...}]}
#   }}
#
# An item is filed under its name reduced as ItemDatabase reduces a carried item's (ItemDatabase.item_key():
# lower case, no article). Every field but the name is optional and is left as the file has it; a reader shows
# the fields that are there and nothing for the others. `type` is a weapon's table and `slot` an armour's;
# `weight` is in MUME's own units, `abs` and `delay_pct` are percents. Where the source lists a name twice (a
# sword held in one hand or two) the entry is the first record and `variants` holds the others; `other` holds
# another source's differing values, `extra` and `also_in` what the importer kept raw. Only the entry's own
# fields are shown.
#
# Since Faine's files are in (2026-10-01), `weight` is in his units (10 g, 44 to the pound) and an entry may hold:
# `basis` (a weapon's numbers are those of the weapon "max_enchanted", +10 OB and +2 damage on what is found,
# which is all the lists give for a weapon that is neither Magic nor Non-enchantable; "as_found"; or "enchanted"
# for a staff listed in both states, named by `state`), `missile_damage` (a bow: "dmg*2.0 +2"), `value` (his
# price, "~7g"), `notes` (his sentences about the item) and `reidentified` (the year of his * mark). The card
# shows the numbers as written and says the basis under them: nothing is subtracted to guess a plain weapon.
#
# Since MumeDB's archive is in (2026-10-04, tools/merge_mumedb.py), an entry may also hold `mumedb`: what a player's
# identify and consider of the item showed there (`identify`, `consider`), the catalog rows it is listed in and its
# `picture`; and the entry `picture` (a res:// path to the cut-down copy) and `picture_alt`. An item only MumeDB has
# is an entry with source "mumedb" whose numbers are its identify's (basis "as_identified": one copy as it was
# identified, perhaps enchanted; weight in the same units; value in MUME's coins, "15 celeb"). What examining the
# item showed is in data/items/items.json (ItemDatabase, "with": "mumedb"). picture_of() reads the picture.
#
# find() answers for the name MUME gave an item. It would rather find nothing than the wrong thing: stats shown
# for another item are worse than none. So it goes by the whole name, then by a name players use for it
# (`aliases`), then by the same words in another order or with other punctuation, and takes a result only when
# exactly one item answers.

const DEFAULT_PATH: String = "res://data/items/item_stats.json"
## Words that say nothing of which item it is: "a pair of soft boots" is "soft boots".
const IDLE_WORDS: PackedStringArray = ["a", "an", "the", "some", "of", "pair"]
## How a source is named to the player; one not listed is shown as the file names it.
const SOURCE_NAMES: Dictionary[String, String] = {"faine": "Faine", "wiki": "MUME wiki", "mumedb": "MumeDB"}

## The items, by key.
## The store read from data/items/item_stats.json (2 MB). The one place that makes one: the session's registry asks
## once (SessionReaders.stats()) and hands it to every window and row maker; a window or a test with no registry reads
## its own here.
static func loaded() -> ItemStats:
	var stats := ItemStats.new()
	stats.load_file()
	return stats

var items: Dictionary[String, Dictionary] = {}
## The file's own account of where it came from, as written.
var sources: Array = []
## Why the file was not taken in, or "": a file that is missing is no error.
var error: String = ""
## Another name for an item -> its key; "" where two items share the name, which then answers for neither.
var _aliases: Dictionary[String, String] = {}
## The words of a name or an alias, sorted and joined -> the item's key; "" where two items share them.
var _by_words: Dictionary[String, String] = {}
## Each item's own words, for find()'s last step.
var _words: Dictionary[String, PackedStringArray] = {}

## Reads `file`. A missing file leaves the store empty and is no error; one that cannot be read says why in
## `error` and leaves it empty too. True when there is something to look up.
func load_file(file: String = DEFAULT_PATH) -> bool:
	items.clear()
	sources.clear()
	_aliases.clear()
	_by_words.clear()
	_words.clear()
	error = ""
	if not FileAccess.file_exists(file):
		return false
	var parsed: Variant = JsonFile.read_quiet(file)
	if not parsed is Dictionary or not (parsed as Dictionary).get("items") is Dictionary:
		error = "%s has no 'items' section" % file
		return false
	take_in(parsed)
	return not items.is_empty()

## Takes in a file's content, already parsed.
func take_in(data: Dictionary) -> void:
	if data.get("sources") is Array:
		sources = data["sources"]
	var given: Dictionary = data.get("items", {})
	for key: Variant in given:
		if given[key] is Dictionary:
			items[str(key)] = given[key]
	for key: String in items:
		var entry: Dictionary = items[key]
		_words[key] = words_of(key)
		index_words(key, key)
		var written: String = ItemDatabase.item_key(str(entry.get("name", "")))
		if not written.is_empty() and written != key:
			index_alias(written, key)
		for alias: String in aliases_of(entry):
			index_alias(ItemDatabase.item_key(alias), key)

## An item's other names. The importer writes a list, and an entry of it may hold several names with commas
## between them ("Beater, Glamdring, Foe-hammer").
static func aliases_of(entry: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var given: Variant = entry.get("aliases", [])
	if given is String:
		given = [given]
	if not given is Array:
		return found
	for alias: Variant in given:
		for part: String in str(alias).split(",", false):
			if not part.strip_edges().is_empty():
				found.append(part.strip_edges())
	return found

func index_alias(alias: String, key: String) -> void:
	if alias.is_empty() or items.has(alias):
		return
	_aliases[alias] = key if str(_aliases.get(alias, key)) == key else ""
	index_words(alias, key)

func index_words(text: String, key: String) -> void:
	var signature: String = " ".join(sorted(words_of(text)))
	if not signature.is_empty():
		_by_words[signature] = key if str(_by_words.get(signature, key)) == key else ""

## The words that tell an item from another: lower case, punctuation off, the idle words out. "A black, runed
## dagger" is black, runed and dagger.
static func words_of(text: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var word: String = ""
	for character: String in text.to_lower() + " ":
		if character == "'" or character == "’":
			continue
		var code: int = character.unicode_at(0)
		if (code >= 0x30 and code <= 0x39) or (code >= 0x61 and code <= 0x7a) or code > 0x7f:
			word += character
			continue
		if not word.is_empty() and not word in IDLE_WORDS and not word in found:
			found.append(word)
		word = ""
	return found

static func sorted(words: PackedStringArray) -> PackedStringArray:
	var copy: PackedStringArray = words.duplicate()
	copy.sort()
	return copy

## What is written down about the item MUME calls `item_name`, or an empty Dictionary. `keywords` are words the
## item is known to answer to (what examining it showed, ItemDatabase's `keywords`).
##
## In order: the name as a key; a name players use for it; the same words in another order or with other
## punctuation ("a black, runed dagger" for "black runed dagger"); and last, with keywords given, the one item
## whose words are the name's words and some of the keywords -- "a broadsword" that answers to "engraved" is the
## engraved broadsword, where no other broadsword answers so. A name two items share, by any of these, finds
## nothing.
func find(item_name: String, keywords: PackedStringArray = []) -> Dictionary:
	var key: String = key_for(item_name, keywords)
	return items[key] if not key.is_empty() else {}

## The key find() answers with, or "".
func key_for(item_name: String, keywords: PackedStringArray = []) -> String:
	var key: String = ItemDatabase.item_key(item_name)
	if key.is_empty() or items.is_empty():
		return ""
	if items.has(key):
		return key
	if _aliases.has(key):
		return _aliases[key]
	var named: PackedStringArray = words_of(key)
	if named.is_empty():
		return ""
	var signature: String = " ".join(sorted(named))
	if _by_words.has(signature):
		return _by_words[signature]
	if keywords.is_empty():
		return ""
	var answers: PackedStringArray = []
	for keyword: String in keywords:
		answers.append_array(words_of(keyword))
	var found: String = ""
	for candidate: String in _words:
		if not by_keywords(_words[candidate], named, answers):
			continue
		if not found.is_empty():
			return ""
		found = candidate
	return found

## Whether an item of `theirs` words is the one named with `named` that answers to `answers`: it has every word of
## the name, and each word it has beyond the name is one the item answers to.
static func by_keywords(theirs: PackedStringArray, named: PackedStringArray, answers: PackedStringArray) -> bool:
	for word: String in named:
		if not word in theirs:
			return false
	for word: String in theirs:
		if not word in named and not word in answers:
			return false
	return true

## Who wrote an entry down, in words for the player ("Faine, identified 2022", "MUME wiki"), or "".
static func source_words(entry: Dictionary) -> String:
	var source: String = str(entry.get("source", ""))
	var words: String = str(SOURCE_NAMES.get(source, source))
	if present(entry, "reidentified"):
		words += ", identified %s" % shown(entry["reidentified"])
	elif source == "mumedb" and entry.get("mumedb") is Dictionary and present(entry["mumedb"], "updated"):
		words += ", identified %s" % shown((entry["mumedb"] as Dictionary)["updated"]).left(4)
	return words

## The picture of the item, a res:// path, or "" where there is none or it is not in this build.
static func picture_of(entry: Dictionary) -> String:
	var path: String = str(entry.get("picture", ""))
	return path if not path.is_empty() and ResourceLoader.exists(path) else ""

## A value as the card shows it: a whole number without its ".0", anything else as written.
static func shown(value: Variant) -> String:
	if value is float and is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return str(value).strip_edges()

## A bonus with its sign: 10 as "+10", -3 as "-3", 0 as "0"; text as written.
static func signed(value: Variant) -> String:
	if (value is float or value is int) and float(value) > 0.0:
		return "+" + shown(value)
	return shown(value)

## What kind of line each of lines() is.
const COMBAT: String = "combat"
const BLOW: String = "blow"
const ABSORB: String = "absorb"
const WEIGHT: String = "weight"
const FLAGS: String = "flags"
const PLACE: String = "place"
const BASIS: String = "basis"
const NOTE: String = "note"
## What a card says of a weapon listed at its best, under its numbers.
const MAX_ENCHANTED: String = "As fully enchanted (+10 OB, +2 damage)"
## What a card says of a weapon whose numbers are one identify's (MumeDB), under its numbers.
const AS_IDENTIFIED: String = "As one was identified"
## The numbers a second source's differing value is shown for; the weight differs for nearly every item (Faine
## weighed them again in 2022) and is left out.
const OTHER_FIELDS: PackedStringArray = ["ob", "db", "pb", "damage", "delay_pct", "rel_damage", "abs", "max_abs"]

## The lines of the stats block for `entry`, in the order a card shows them, each {kind, text}; only for the
## fields the entry has. The source is not among them (source_words()).
static func lines(entry: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var combat: PackedStringArray = []
	for field: String in ["ob", "db", "pb"]:
		if present(entry, field):
			combat.append("%s %s" % [field.to_upper(), signed(entry[field])])
	if not combat.is_empty():
		found.append({"kind": COMBAT, "text": " · ".join(combat)})
	var blow: PackedStringArray = []
	if present(entry, "damage"):
		blow.append("damage %s" % shown(entry["damage"]))
	if present(entry, "delay_pct"):
		blow.append("delay %s%%" % shown(entry["delay_pct"]))
	if present(entry, "rel_damage"):
		blow.append("relative %s" % shown(entry["rel_damage"]))
	if present(entry, "missile_damage"):
		blow.append("missile's damage %s" % shown(entry["missile_damage"]).replace("dmg*", "×"))
	if not blow.is_empty():
		found.append({"kind": BLOW, "text": first_up(" · ".join(blow))})
	if str(entry.get("basis", "")) == "max_enchanted":
		found.append({"kind": BASIS, "text": MAX_ENCHANTED})
	elif str(entry.get("basis", "")) == "as_identified":
		found.append({"kind": BASIS, "text": AS_IDENTIFIED})
	elif present(entry, "state"):
		found.append({"kind": BASIS, "text": first_up(shown(entry["state"]))})
	if present(entry, "abs"):
		var absorb: String = "Absorbs %s%%" % shown(entry["abs"])
		if present(entry, "max_abs"):
			absorb += ", at most %s" % shown(entry["max_abs"])
		found.append({"kind": ABSORB, "text": absorb})
	elif present(entry, "max_abs"):
		found.append({"kind": ABSORB, "text": "Absorbs at most %s" % shown(entry["max_abs"])})
	var heft: PackedStringArray = []
	if present(entry, "weight"):
		heft.append("weight %s" % shown(entry["weight"]))
	if present(entry, "value"):
		heft.append("worth %s" % shown(entry["value"]))
	if not heft.is_empty():
		found.append({"kind": WEIGHT, "text": first_up(" · ".join(heft))})
	var flags: Variant = entry.get("flags", [])
	if flags is Array and not (flags as Array).is_empty():
		var said: PackedStringArray = []
		for flag: Variant in flags:
			said.append(str(flag))
		found.append({"kind": FLAGS, "text": " · ".join(said)})
	var place: PackedStringArray = []
	for field: String in ["slot", "type"]:
		if present(entry, field):
			place.append(shown(entry[field]))
	if not place.is_empty():
		found.append({"kind": PLACE, "text": " · ".join(place)})
	var notes: Variant = entry.get("notes", [])
	if notes is Array:
		for note: Variant in notes:
			if not str(note).strip_edges().is_empty():
				found.append({"kind": NOTE, "text": first_up(str(note).strip_edges())})
	return found

## What another source has otherwise, in the card's words ("MUME wiki: PB +30 · damage 9"), or "": the numbers
## of OTHER_FIELDS that `entry`'s `other` holds, source by source.
static func other_words(entry: Dictionary) -> String:
	var others: Variant = entry.get("other")
	if not others is Dictionary:
		return ""
	var said: PackedStringArray = []
	for source: Variant in others:
		var theirs: Variant = (others as Dictionary)[source]
		if not theirs is Dictionary:
			continue
		var values: PackedStringArray = []
		for field: String in OTHER_FIELDS:
			if not present(theirs, field):
				continue
			match field:
				"ob", "db", "pb":
					values.append("%s %s" % [field.to_upper(), signed(theirs[field])])
				"delay_pct":
					values.append("delay %s%%" % shown(theirs[field]))
				"rel_damage":
					values.append("relative %s" % shown(theirs[field]))
				"abs":
					values.append("absorbs %s%%" % shown(theirs[field]))
				"max_abs":
					values.append("at most %s" % shown(theirs[field]))
				_:
					values.append("%s %s" % [field, shown(theirs[field])])
		if not values.is_empty():
			var whose: String = str(SOURCE_NAMES.get(str(source), str(source)))
			if str((theirs as Dictionary).get("basis", "")) == "max_enchanted":
				whose += ", fully enchanted"
			said.append("%s: %s" % [whose, " · ".join(values)])
	return "; ".join(said)

static func present(entry: Dictionary, field: String) -> bool:
	var value: Variant = entry.get(field)
	return value != null and not (value is String and (value as String).strip_edges().is_empty())

## Only the first letter raised.
static func first_up(text: String) -> String:
	return text if text.is_empty() else text.left(1).to_upper() + text.substr(1)
