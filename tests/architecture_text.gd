extends RefCounted

# Split from architecture_smoke.gd (file size): the text helpers its counts use.

## Whether the call of `name` in `body` is the whole of it: its closing bracket is the last character, so `a.f(x) + "|" + g()` is
## a function that does its own work with a call in it, not a forwarder.
static func is_one_call(body: String, name: String) -> bool:
	var at: int = body.find(name + "(")
	if at < 0:
		return false
	var depth := 0
	var quote := ""
	var index: int = at + name.length()
	while index < body.length():
		var letter: String = body[index]
		if not quote.is_empty():
			if letter == "\\":
				index += 1
			elif letter == quote:
				quote = ""
		elif letter == "\"" or letter == "'":
			quote = letter
		elif letter in "([{":
			depth += 1
		elif letter in ")]}":
			depth -= 1
			if depth == 0:
				return index == body.length() - 1
		index += 1
	return false

## `text` with the characters a RegEx reads as its own escaped.
static func regex_escape(text: String) -> String:
	var out: String = ""
	for character: String in text:
		out += ("\\" + character) if character in ".^$*+?()[]{}|\\/" else character
	return out
