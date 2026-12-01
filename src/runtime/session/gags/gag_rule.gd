class_name GagRule
extends RefCounted

# One line of gags.txt turned into its stored form (FEAT.34; docs/adr/0001-gags-in-a-client-engine.md): one regex
# string, matched from the line's start against its plain text (LineStart.clean()), to the line's end unless the rule
# ends in `*`. The rule's own syntax (docs/tasks/play-readiness/spec.md, Gags):
#   `*`        any text, across words and inside a word;
#   `%w`       exactly one word (no blank in it);
#   `%d`       a number;
#   `{a|b|c}`  one of these;
#   `re:...`   a raw regex (anchored at the line's start unless it begins with `^` itself);
#   `\x`       the character x itself (`\*`, `\%`, `\{`, `\\`).
# Everything else is the text itself. A rule with none of these is an exact line, which GagIndex keeps in a hash set.
#
# The colour condition, optional, trails the rule after " @ ": `%w tells you * @ $1=bold`, `You are hungry. @
# hungry=yellow`, several with commas (`$1=bold, $2=red+bold`). `$1`, `$2`... are the placeholders in order (`*`,
# `%w`, `%d`, `{...}`); a plain key is a word of the rule's text (its first whole-word occurrence) or, in a `re:` rule,
# a named group. The part must be shown in every named attribute (ATTRIBUTES), never matched by raw codes. A tail
# after " @ " that does not read as a condition stays part of the rule's text. A conditioned part becomes a named
# group (`(?<c1>...)`) in the regex; nothing else captures.

## The attributes a colour condition may name: bold, and MUME's eight foreground colours.
const ATTRIBUTES: PackedStringArray = ["bold", "black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]
const SEPARATOR: String = " @ "
const META: String = "\\.^$|?*+()[]{}"

## The rule's text as written, without a colour condition.
var pattern: String = ""
## The stored form; "" where the rule is not valid (`error` says why).
var regex: String = ""
var error: String = ""
## The colour condition: [{group: "c1", attributes: PackedStringArray}], empty for none.
var colour: Array[Dictionary] = []
## The condition as written ("$1=bold"), "" for none.
var condition: String = ""
## The named group of the part a Highlight marks (compile()'s `mark`), "" for the whole line.
var mark_group: String = ""

## The group name a marked part gets where no colour condition already names it.
const MARK_GROUP: String = "h"

## A rule line of gags.txt (no comment, no header) compiled; check `error`. `mark` (a Highlight's part, FEAT.43): a
## placeholder `$1`, a word or words of the rule's text (its first whole-word occurrence), or in a `re:` rule a named
## group; that part becomes a named group (mark_group). "" marks nothing (the whole line).
static func compile(text: String, mark: String = "") -> GagRule:
	var rule := GagRule.new()
	var body: String = text.strip_edges()
	var cut: int = body.rfind(SEPARATOR)
	var wanted: Array[Dictionary] = []
	if cut > 0:
		wanted = parse_condition(body.substr(cut + SEPARATOR.length()))
		if not wanted.is_empty():
			rule.condition = body.substr(cut + SEPARATOR.length()).strip_edges()
			body = body.substr(0, cut).strip_edges()
	rule.pattern = body
	if body.is_empty():
		rule.error = "an empty rule"
		return rule
	if body.begins_with("re:"):
		rule.compile_raw(body.substr(3), wanted, mark.strip_edges())
	else:
		rule.compile_pattern(body, wanted, mark.strip_edges())
	if rule.error.is_empty():
		var check := RegEx.new()
		if check.compile(rule.regex, false) != OK:
			rule.error = "not a valid regex: %s" % rule.regex
	if not rule.error.is_empty():
		rule.regex = ""
	return rule

## The condition after " @ ": [{key, attributes}], or empty where it does not read as one.
static func parse_condition(tail: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for part: String in tail.split(",", false):
		var pair: PackedStringArray = part.strip_edges().split("=")
		if pair.size() != 2 or pair[0].strip_edges().is_empty() or " " in pair[0].strip_edges():
			return []
		var attributes: PackedStringArray = []
		for name: String in pair[1].strip_edges().to_lower().split("+"):
			if not name in ATTRIBUTES:
				return []
			attributes.append(name)
		found.append({"key": pair[0].strip_edges(), "attributes": attributes})
	return found

## Escapes `text` for a regex: the stored form's literal characters, which GagIndex.analyse() reads back.
static func quote(text: String) -> String:
	var out: String = ""
	for index: int in text.length():
		var character: String = text[index]
		out += ("\\" + character) if character in META else character
	return out

func compile_raw(raw: String, wanted: Array[Dictionary], mark: String = "") -> void:
	if raw.strip_edges().is_empty():
		error = "an empty regex"
		return
	regex = raw if raw.begins_with("^") else "^(?:%s)" % raw
	for item: Dictionary in wanted:
		var key: String = str(item["key"])
		if key.begins_with("$") or not ("(?<%s>" % key) in raw:
			error = "%s is not a named group of the regex" % key
			return
		colour.append({"group": key, "attributes": item["attributes"]})
	if not mark.is_empty():
		if mark.begins_with("$") or not ("(?<%s>" % mark) in raw:
			error = "%s is not a named group of the regex" % mark
			return
		mark_group = mark

## The pattern's tokens: {kind: "text", text} / "any" / "word" / "number" / {kind: "choice", options}.
static func tokens_of(text: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var literal: String = ""
	var index: int = 0
	while index < text.length():
		var character: String = text[index]
		var next: String = text[index + 1] if index + 1 < text.length() else ""
		var token: Dictionary = {}
		var width: int = 1
		if character == "\\" and not next.is_empty():
			literal += next
			index += 2
			continue
		if character == "*":
			token = {"kind": "any"}
		elif character == "%" and next == "w":
			token = {"kind": "word"}
			width = 2
		elif character == "%" and next == "d":
			token = {"kind": "number"}
			width = 2
		elif character == "{":
			var close: int = text.find("}", index)
			if close > index:
				token = {"kind": "choice", "options": unescaped(text.substr(index + 1, close - index - 1)).split("|")}
				width = close - index + 1
		if token.is_empty():
			literal += character
			index += 1
			continue
		if not literal.is_empty():
			found.append({"kind": "text", "text": literal})
			literal = ""
		found.append(token)
		index += width
	if not literal.is_empty():
		found.append({"kind": "text", "text": literal})
	return found

static func unescaped(text: String) -> String:
	var out: String = ""
	var index: int = 0
	while index < text.length():
		if text[index] == "\\" and index + 1 < text.length():
			index += 1
		out += text[index]
		index += 1
	return out

func compile_pattern(text: String, wanted: Array[Dictionary], mark: String = "") -> void:
	var tokens: Array[Dictionary] = tokens_of(text)
	# A word condition splits the text token holding the word's first whole-word occurrence around it; a conditioned
	# token carries its group's name.
	var next_group: int = 1
	for item: Dictionary in wanted:
		var key: String = str(item["key"])
		var at: int = -1
		if key.begins_with("$") and key.substr(1).is_valid_int():
			at = placeholder_token(tokens, int(key.substr(1)))
		else:
			at = split_word(tokens, key)
		if at < 0 or tokens[at].has("group"):
			error = "%s is not in the rule" % key
			return
		var group: String = "c%d" % next_group
		next_group += 1
		tokens[at]["group"] = group
		colour.append({"group": group, "attributes": item["attributes"]})
	# The marked part: a group of its own, or the colour condition's where both name the same part.
	if not mark.is_empty():
		var at: int = -1
		if mark.begins_with("$") and mark.substr(1).is_valid_int():
			at = placeholder_token(tokens, int(mark.substr(1)))
		else:
			at = split_word(tokens, mark)
		if at < 0:
			error = "%s is not in the rule" % mark
			return
		if not tokens[at].has("group"):
			tokens[at]["group"] = MARK_GROUP
		mark_group = str(tokens[at]["group"])
	var prefix_only: bool = not tokens.is_empty() and str(tokens[-1]["kind"]) == "any" and not tokens[-1].has("group")
	var out: String = "^"
	for index: int in tokens.size():
		if prefix_only and index == tokens.size() - 1:
			break
		var token: Dictionary = tokens[index]
		var piece: String = ""
		match str(token["kind"]):
			"text":
				piece = quote(str(token["text"]))
			"any":
				piece = ".*"
			"word":
				piece = "\\S+"
			"number":
				piece = "-?\\d+"
			"choice":
				var options: PackedStringArray = []
				for option: String in token["options"]:
					options.append(quote(option))
				piece = "(?:%s)" % "|".join(options)
		if token.has("group"):
			piece = "(?<%s>%s)" % [token["group"], piece]
		out += piece
	regex = out if prefix_only else out + "$"

## The index in `tokens` of the `number`-th placeholder (1-based), or -1.
static func placeholder_token(tokens: Array[Dictionary], number: int) -> int:
	var seen: int = 0
	for index: int in tokens.size():
		if str(tokens[index]["kind"]) != "text":
			seen += 1
			if seen == number:
				return index
	return -1

## Splits the first text token holding `word` as a whole word (blanks, punctuation or the token's ends around it, where
## those ends meet a placeholder or the line's ends) into before/word/after; the word's token index, or -1.
static func split_word(tokens: Array[Dictionary], word: String) -> int:
	for index: int in tokens.size():
		if str(tokens[index]["kind"]) != "text":
			continue
		var text: String = tokens[index]["text"]
		var at: int = text.find(word)
		while at >= 0:
			var left_ok: bool = at == 0 or not is_word_character(text[at - 1])
			var right_ok: bool = at + word.length() == text.length() or not is_word_character(text[at + word.length()])
			if left_ok and right_ok:
				var parts: Array[Dictionary] = []
				if at > 0:
					parts.append({"kind": "text", "text": text.substr(0, at)})
				parts.append({"kind": "text", "text": word})
				if at + word.length() < text.length():
					parts.append({"kind": "text", "text": text.substr(at + word.length())})
				tokens.remove_at(index)
				for offset: int in parts.size():
					tokens.insert(index + offset, parts[offset])
				return index + (1 if at > 0 else 0)
			at = text.find(word, at + 1)
	return -1

## Whether a character belongs to a word for split_word(): a letter, a digit, `'` or `-` ("can't", "half-elf").
static func is_word_character(character: String) -> bool:
	return GagIndex.is_alnum(character) or character in ["'", "-"] or character.unicode_at(0) > 127
