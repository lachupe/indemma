class_name WordLists
extends RefCounted
const LapSpy_word_lists = preload("res://tools/lap_spy.gd")

# The word lists the drawing's rules read (ARCH.25): one file, data/vocab/room_words.json, {"<file>.<NAME>": pattern}, the key
# being the file and the constant the list was a constant of. The patterns are the constants' own text, case flag included
# (a case flag where the constant had it; the rules read lower case, RoomWords.normalize()); the lists the space rules key into their cache digest are RuleSettings' (rule_settings.json)
# and are not here. A list is made once, at class load: a static initializer runs before any thread reads the class, so no
# `if _x == null:` cache, no per-call compile and no thread that makes one while another reads.
#
#   WordLists.rx("room_borders.NATURAL_WALLS")        the compiled RegEx, the same object every time
#   WordLists.pattern("room_borders.NATURAL_WALLS")   its text, for a pattern joined into another
#
# Map layer: it reads one file and nothing else. A key the file lacks is an error (push_error) and the pattern that never
# matches stands in for it, so a missing list cannot make a rule match everything. Not in the cache digests: a changed list
# here is a changed drawing under an unchanged key, the state before this file (the digest keys RuleSettings' lists only).
# tests/word_lists_smoke.gd holds the file to the constants that remain.

const PATH: String = "res://data/vocab/room_words.json"
## What a missing list stands in as: no text matches it.
const NEVER: String = "(?!)"

## The lists compiled at class load (by_key, read-only after) and the patterns compiled() has made (by_text), with the lock
## a pool thread takes to read or add one of those.
class Compiled extends RefCounted:
	var by_key: Dictionary[String, RegEx]
	var lock := Mutex.new()
	var by_text: Dictionary[String, RegEx] = {}

	func _init(lists: Dictionary[String, RegEx]) -> void:
		by_key = lists

static var _made := Compiled.new(_compile(_read()))

static func rx(key: String) -> RegEx:
	LapSpy_word_lists.lap("word_lists:35")
	var found: RegEx = _made.by_key.get(key)
	LapSpy_word_lists.lap("word_lists:36")
	if found == null:
		LapSpy_word_lists.lap("word_lists:37")
		push_error("WordLists: %s has no list %s" % [PATH, key])
		LapSpy_word_lists.lap("word_lists:38")
		return RegEx.create_from_string(NEVER)
	LapSpy_word_lists.lap("word_lists:39")
	return found

## The compiled RegEx of a pattern that is not a word-list key (a data row's words, a direction joined into a list): made on
## first ask, then the same object for the pattern's text. A pattern that does not compile is an error once and the
## NEVER regex. Safe from a pool thread (a RegEx is read-only once made).
static func compiled(text: String) -> RegEx:
	LapSpy_word_lists.lap("word_lists:45")
	_made.lock.lock()
	LapSpy_word_lists.lap("word_lists:46")
	var found: RegEx = _made.by_text.get(text)
	LapSpy_word_lists.lap("word_lists:47")
	if found == null:
		LapSpy_word_lists.lap("word_lists:48")
		found = RegEx.new()
		LapSpy_word_lists.lap("word_lists:49")
		if found.compile(text, false) != OK:
			LapSpy_word_lists.lap("word_lists:50")
			push_error("WordLists: the pattern '%s' does not compile" % text)
			LapSpy_word_lists.lap("word_lists:51")
			found = RegEx.create_from_string(NEVER)
		LapSpy_word_lists.lap("word_lists:52")
		_made.by_text[text] = found
	LapSpy_word_lists.lap("word_lists:53")
	_made.lock.unlock()
	LapSpy_word_lists.lap("word_lists:54")
	return found

static func pattern(key: String) -> String:
	LapSpy_word_lists.lap("word_lists:57")
	return rx(key).get_pattern()

## Every key, sorted.
static func keys() -> Array[String]:
	LapSpy_word_lists.lap("word_lists:61")
	var out: Array[String] = _made.by_key.keys()
	LapSpy_word_lists.lap("word_lists:62")
	out.sort()
	LapSpy_word_lists.lap("word_lists:63")
	return out

static func _read() -> Dictionary[String, String]:
	LapSpy_word_lists.lap("word_lists:66")
	var out: Dictionary[String, String] = {}
	LapSpy_word_lists.lap("word_lists:67")
	var parsed: Variant = JsonFile.fixed(PATH)
	LapSpy_word_lists.lap("word_lists:68")
	if not parsed is Dictionary:
		LapSpy_word_lists.lap("word_lists:69")
		push_error("WordLists: %s is missing or not an object" % PATH)
		LapSpy_word_lists.lap("word_lists:70")
		return out
	LapSpy_word_lists.lap("word_lists:71")
	for key: Variant in parsed:
		LapSpy_word_lists.lap("word_lists:72")
		out[str(key)] = str((parsed as Dictionary)[key])
	LapSpy_word_lists.lap("word_lists:73")
	return out

static func _compile(patterns: Dictionary[String, String]) -> Dictionary[String, RegEx]:
	LapSpy_word_lists.lap("word_lists:76")
	var out: Dictionary[String, RegEx] = {}
	LapSpy_word_lists.lap("word_lists:77")
	for key: String in patterns:
		LapSpy_word_lists.lap("word_lists:78")
		var compiled := RegEx.new()
		LapSpy_word_lists.lap("word_lists:79")
		if compiled.compile(patterns[key], false) != OK:
			LapSpy_word_lists.lap("word_lists:80")
			push_error("WordLists: %s: the pattern of %s does not compile" % [PATH, key])
			LapSpy_word_lists.lap("word_lists:81")
			continue
		LapSpy_word_lists.lap("word_lists:82")
		out[key] = compiled
	LapSpy_word_lists.lap("word_lists:83")
	return out
