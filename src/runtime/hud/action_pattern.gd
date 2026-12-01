class_name ActionPattern
extends RefCounted

# The pattern of an Action (FEAT.368; docs/tasks/client-language/spec.md, "Actions, gags and output zones"), in
# powwow's syntax (powwow 1.2 manual, #action; the user's own files, keep/powwow/pow/doors.pow):
#
#   $1..$9   one word of the line (no blank in it), kept as $1..$9 for the action's commands
#   &1..&9   the shortest text that lets the rest match (several words, or none), kept as $1..$9 too; at the very end
#            of a pattern it is the rest of the line
#   ^        first: the line must start with the pattern; otherwise it may stand anywhere in the line
#   \x       the character x itself (`\$1`, `\&`, `\^`, `\\`)
#
# Everything else is the text itself, case and all. `^&3 unlocks the $1.` matches "The dwarf unlocks the door." with
# $3 = "The dwarf" and $1 = "door". A pattern compiles to one regex string (RegEx, through WordLists.compiled(): one
# object per pattern text) and the longest piece of plain text in it, which a line must contain before the regex is
# tried at all (cheap: most actions do not match most lines).

## {regex, literal (the longest plain piece, "" for none), slots (the $n each regex group fills, in order), error}.
static func compile(pattern: String) -> Dictionary:
	var text: String = pattern
	var out: String = ""
	var slots: Array[int] = []
	var piece: String = ""
	var longest: String = ""
	var at: int = 0
	if text.begins_with("^"):
		out = "^"
		at = 1
	if text.substr(at).strip_edges().is_empty():
		return {"regex": "", "literal": "", "slots": slots, "error": "an empty pattern"}
	while at < text.length():
		var c: String = text[at]
		if c == "\\" and at + 1 < text.length():
			piece += text[at + 1]
			out += escape(text[at + 1])
			at += 2
			continue
		if (c == "$" or c == "&") and at + 1 < text.length() and text[at + 1] >= "1" and text[at + 1] <= "9":
			var slot: int = int(text[at + 1])
			if slot in slots:
				return {"regex": "", "literal": "", "slots": slots, "error": "%s%d stands twice" % [c, slot]}
			slots.append(slot)
			if piece.length() > longest.length():
				longest = piece
			piece = ""
			var last: bool = at + 2 >= text.length()
			out += "(\\S+)" if c == "$" else ("(.*)" if last else "(.*?)")
			at += 2
			continue
		piece += c
		out += escape(c)
		at += 1
	if piece.length() > longest.length():
		longest = piece
	return {"regex": out, "literal": longest, "slots": slots, "error": ""}

## A character as a regex writes it.
static func escape(c: String) -> String:
	return "\\" + c if c in ["\\", ".", "^", "$", "|", "?", "*", "+", "(", ")", "[", "]", "{", "}"] else c

## The captures of `compiled` (compile()'s) in `line`: {"0": the whole line, "1".."9": what each $n/&n took, "" for
## one the pattern has not}; {} where it does not match.
static func captures(compiled: Dictionary, line: String) -> Dictionary:
	if not str(compiled.get("error", "")).is_empty() or str(compiled.get("regex", "")).is_empty():
		return {}
	var literal: String = str(compiled.get("literal", ""))
	if not literal.is_empty() and line.find(literal) < 0:
		return {}
	var found: RegExMatch = WordLists.compiled(str(compiled["regex"])).search(line)
	if found == null:
		return {}
	var out: Dictionary = {"0": line}
	for n: int in range(1, 10):
		out[str(n)] = ""
	var slots: Array = compiled["slots"]
	for index: int in slots.size():
		out[str(slots[index])] = found.get_string(index + 1)
	return out

## A text written so that a pattern reads it as itself: `\`, and `$`/`&` before a digit, escaped; a `^` at the front.
static func literal(text: String) -> String:
	var out: String = ""
	for index: int in text.length():
		var c: String = text[index]
		var next: String = text[index + 1] if index + 1 < text.length() else ""
		if c == "\\" or ((c == "$" or c == "&") and next >= "1" and next <= "9") or (index == 0 and c == "^"):
			out += "\\"
		out += c
	return out

## The patterns a rule of the old Gag list (FEAT.34's gags.txt syntax, the GagRule of before FEAT.368) becomes, each
## anchored at the line's start: `*` is &N, `%w` and `%d` are $N (a number is a word), `{a|b}` one pattern per
## choice (at most MOST_CHOICES); [] where it cannot be said in powwow's syntax (a `re:` regex, a colour condition).
## The old rule matched to the line's end unless it ended in `*`; a pattern has no end mark, so it may match a longer
## line too.
const MOST_CHOICES: int = 16
static func from_gag_rule(rule: String) -> PackedStringArray:
	var body: String = rule.strip_edges()
	if body.is_empty() or body.begins_with("re:") or body.contains(" @ "):
		return PackedStringArray()
	var made: PackedStringArray = ["^"]
	var slot: int = 0
	var at: int = 0
	while at < body.length():
		var c: String = body[at]
		var add: PackedStringArray = []
		if c == "\\" and at + 1 < body.length():
			add.append(literal_piece(body[at + 1]))
			at += 2
		elif c == "*" or (c == "%" and at + 1 < body.length() and body[at + 1] in ["w", "d"]):
			slot += 1
			if slot > 9:
				return PackedStringArray()
			add.append(("&%d" if c == "*" else "$%d") % slot)
			at += 1 if c == "*" else 2
		elif c == "{":
			var close: int = body.find("}", at)
			if close < 0:
				return PackedStringArray()
			for option: String in body.substr(at + 1, close - at - 1).split("|"):
				var written: String = ""
				for character: String in option:
					written += literal_piece(character)
				add.append(written)
			at = close + 1
		else:
			add.append(literal_piece(c))
			at += 1
		var grown: PackedStringArray = []
		for start: String in made:
			for piece: String in add:
				grown.append(start + piece)
		if grown.size() > MOST_CHOICES:
			return PackedStringArray()
		made = grown
	return made

## One character of literal text inside a pattern being built (never the pattern's first: that is the `^`).
static func literal_piece(c: String) -> String:
	return "\\" + c if c in ["\\", "$", "&"] else c
