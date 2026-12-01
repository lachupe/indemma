class_name GagIndex
extends RefCounted

# The Gag matcher in GDScript (FEAT.34; docs/adr/0001-gags-in-a-client-engine.md): the reference the C++ engine
# (native/gags/, NativeGagIndex) is tested against, and the fallback where that library does not load (the web
# export). The surface is the engine's and stays narrow: add_rule(id, regex), remove_rule(id), match_line(line) -> the
# smallest id among the rules matching the line, or -1; clear(), rule_count().
#
# Behind it an index, read off each rule's regex (analyse(); the C++ engine reads it the same way, char for char):
#   - an exact line (`^text$`, no regex syntax in between) goes in a hash set;
#   - a rule with a whole literal word (blanks or the anchored ends of the line on both sides) is bucketed under its
#     first such word, and is tried only on a line holding that word (the line's words: split at " ");
#   - every other rule is tried on every line.
# The candidates are tried in id order on Godot's RegEx (PCRE2), and only below the best id found so far.

## What analyse() could read: an exact line, a word, or neither.
const KIND_EXACT: int = 0
const KIND_WORD: int = 1
const KIND_GENERAL: int = 2

## id -> RegEx.
var _regex: Dictionary[int, RegEx] = {}
## id -> [kind, key].
var _where: Dictionary[int, Array] = {}
## exact line -> ids (sorted).
var _exact: Dictionary[String, PackedInt64Array] = {}
## word -> ids (sorted).
var _words: Dictionary[String, PackedInt64Array] = {}
## ids of the rules tried on every line (sorted).
var _general: PackedInt64Array = []

## Adds (or replaces) rule `id`; false, and nothing added, where the regex does not compile or the id is negative.
func add_rule(id: int, regex: String) -> bool:
	if id < 0:
		return false
	var compiled := RegEx.new()
	if compiled.compile(regex, false) != OK:
		return false
	remove_rule(id)
	_regex[id] = compiled
	var found: Array = analyse(regex)
	var kind: int = found[0]
	var key: String = found[1]
	_where[id] = [kind, key]
	match kind:
		KIND_EXACT:
			_exact[key] = inserted(_exact.get(key, PackedInt64Array()), id)
		KIND_WORD:
			_words[key] = inserted(_words.get(key, PackedInt64Array()), id)
		_:
			_general = inserted(_general, id)
	return true

func remove_rule(id: int) -> bool:
	if not _regex.has(id):
		return false
	_regex.erase(id)
	var where: Array = _where[id]
	_where.erase(id)
	var key: String = where[1]
	match int(where[0]):
		KIND_EXACT:
			_exact[key] = removed(_exact[key], id)
			if _exact[key].is_empty():
				_exact.erase(key)
		KIND_WORD:
			_words[key] = removed(_words[key], id)
			if _words[key].is_empty():
				_words.erase(key)
		_:
			_general = removed(_general, id)
	return true

func clear() -> void:
	_regex.clear()
	_where.clear()
	_exact.clear()
	_words.clear()
	_general = PackedInt64Array()

func rule_count() -> int:
	return _regex.size()

## The smallest id among the rules matching `line`, or -1.
func match_line(line: String) -> int:
	var best: int = -1
	var exact: PackedInt64Array = _exact.get(line, PackedInt64Array())
	if not exact.is_empty():
		best = exact[0]
	var candidates: PackedInt64Array = below(_general, best)
	var seen: Dictionary[String, bool] = {}
	for word: String in line.split(" ", false):
		if seen.has(word):
			continue
		seen[word] = true
		var bucket: PackedInt64Array = _words.get(word, PackedInt64Array())
		if not bucket.is_empty():
			candidates.append_array(below(bucket, best))
	if candidates.is_empty():
		return best
	candidates.sort()
	for id: int in candidates:
		if best >= 0 and id >= best:
			break
		if _regex[id].search(line) != null:
			return id
	return best

## The ids of `sorted` below `limit` (all of them where limit < 0).
static func below(sorted: PackedInt64Array, limit: int) -> PackedInt64Array:
	if limit < 0:
		return sorted.duplicate()
	return sorted.slice(0, sorted.bsearch(limit))

static func inserted(sorted: PackedInt64Array, id: int) -> PackedInt64Array:
	sorted.insert(sorted.bsearch(id), id)
	return sorted

static func removed(sorted: PackedInt64Array, id: int) -> PackedInt64Array:
	var at: int = sorted.bsearch(id)
	if at < sorted.size() and sorted[at] == id:
		sorted.remove_at(at)
	return sorted

## What the index can read off a regex: [KIND_EXACT, the line] for `^text$` with nothing but literal characters
## between; [KIND_WORD, the first whole literal word]; [KIND_GENERAL, ""] otherwise. A literal character is a plain
## one or `\` before a character that is not a letter or digit; a quantifier takes the character before it back; a
## class, a group, `.`, `\d` and the like are breaks; an alternation outside a group makes the whole rule general.
## native/gags/src/gag_index.cpp has the same function, line for line.
static func analyse(regex: String) -> Array:
	var size: int = regex.length()
	var index: int = 0
	var anchored_start: bool = false
	var anchored_end: bool = false
	if size > 0 and regex[0] == "^":
		anchored_start = true
		index = 1
	# The items: a literal character, or "" for a break.
	var items: PackedStringArray = []
	while index < size:
		var character: String = regex[index]
		if character == "\\":
			if index + 1 >= size:
				return [KIND_GENERAL, ""]
			var next: String = regex[index + 1]
			items.append("" if is_alnum(next) else next)
			index += 2
		elif character == "[":
			index = class_end(regex, index)
			items.append("")
		elif character == "(":
			index = group_end(regex, index)
			if index < 0:
				return [KIND_GENERAL, ""]
			items.append("")
		elif character in ["*", "+", "?"]:
			if not items.is_empty():
				items[-1] = ""
			items.append("")
			index += 1
		elif character == "{":
			var close: int = regex.find("}", index)
			if not items.is_empty():
				items[-1] = ""
			items.append("")
			index = close + 1 if close > index else index + 1
		elif character == "|" or character == ")":
			return [KIND_GENERAL, ""]
		elif character == "$":
			if index == size - 1:
				anchored_end = true
			else:
				items.append("")
			index += 1
		elif character == "^" or character == ".":
			items.append("")
			index += 1
		else:
			items.append(character)
			index += 1
	if anchored_start and anchored_end and not "" in items:
		return [KIND_EXACT, "".join(items)]
	var count: int = items.size()
	var start: int = 0
	while start < count:
		if items[start].is_empty() or items[start] == " ":
			start += 1
			continue
		var end: int = start
		while end < count and not items[end].is_empty() and items[end] != " ":
			end += 1
		var left: bool = (start == 0 and anchored_start) or (start > 0 and items[start - 1] == " ")
		var right: bool = (end == count and anchored_end) or (end < count and items[end] == " ")
		if left and right:
			return [KIND_WORD, "".join(items.slice(start, end))]
		start = end
	return [KIND_GENERAL, ""]

static func is_alnum(character: String) -> bool:
	var code: int = character.unicode_at(0)
	return (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122)

## Past the `]` closing the class that opens at `start`.
static func class_end(regex: String, start: int) -> int:
	var index: int = start + 1
	if index < regex.length() and regex[index] == "^":
		index += 1
	if index < regex.length() and regex[index] == "]":
		index += 1
	while index < regex.length() and regex[index] != "]":
		index += 2 if regex[index] == "\\" else 1
	return index + 1

## Past the `)` closing the group that opens at `start`, or -1 where it is not closed.
static func group_end(regex: String, start: int) -> int:
	var depth: int = 0
	var index: int = start
	while index < regex.length():
		var character: String = regex[index]
		if character == "\\":
			index += 2
			continue
		if character == "[":
			index = class_end(regex, index)
			continue
		if character == "(":
			depth += 1
		elif character == ")":
			depth -= 1
			if depth == 0:
				return index + 1
		index += 1
	return -1
