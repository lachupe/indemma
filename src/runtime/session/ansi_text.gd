class_name AnsiText
extends RefCounted

# Converts the ANSI escape sequences MMapper forwards from MUME into BBCode for a
# RichTextLabel. Only SGR (colour and intensity) is interpreted; every other escape
# sequence is discarded rather than printed, so stray control codes cannot corrupt the
# transcript.
#
# Colour state has to survive across chunks: MMapper delivers terminal output in pieces
# that are not necessarily whole lines, and a colour opened in one chunk is routinely
# closed in the next.

const ESCAPE: String = ""
const BELL: int = 7
const RESET: String = "\u001b[0m"
const ERASE: String = "\u0008"
const TYPOGRAPHY: Dictionary[String, String] = {
	"\u2013": "-", "\u2014": "-",
	"\u2018": "'", "\u2019": "'", "\u201a": "'", "\u201b": "'",
	"\u201c": "\"", "\u201d": "\"", "\u201e": "\"", "\u201f": "\"",
	"\u2022": "*", "\u202f": "\u00a0", "\u2039": "<", "\u203a": ">",
}

const NORMAL: PackedStringArray = [
	"#2e3436", "#cc0000", "#4e9a06", "#c4a000",
	"#3465a4", "#75507b", "#06989a", "#d3d7cf",
]
const BRIGHT: PackedStringArray = [
	"#555753", "#ef2929", "#8ae234", "#fce94f",
	"#729fcf", "#ad7fa8", "#34e2e2", "#eeeeec",
]

var foreground: int = -1
var background: int = -1
var _partial: String = ""
var _ink: String = ""
var _paper: String = ""
var bold: bool = false

func reset() -> void:
	_partial = ""
	_ink = ""
	_paper = ""
	foreground = -1
	background = -1
	bold = false

## Escapes BBCode markup so that game text containing brackets is shown verbatim.
static func escape(text: String) -> String:
	return text.replace("[", "[lb]")

static func strip(text: String) -> String:
	var next: int = text.find(ESCAPE)
	if next < 0:
		return text
	var out: String = ""
	var index: int = 0
	while next >= 0:
		out += text.substr(index, next - index)
		index = escape_end(text, next)
		next = text.find(ESCAPE, index)
	return out + text.substr(index)

## The text as a label outside the terminal shows it: every escape sequence taken out (CSI, OSC, a lone ESC), and
## the colour codes whose ESC byte was already lost on the way ("[32m", "[0;32m", "[0m") with them. Only that
## form goes: "[2] A gateguard" and "[West]" stay as they are.
static func plain(text: String) -> String:
	return scrub(text, false)

## The text as BBCode in the terminal's own colours (NORMAL and BRIGHT, bold picking the bright one as Main does),
## for a RichTextLabel outside the terminal: a tell looks as it does in the transcript. What cannot be shown
## (cursor moves, OSC, a code that lost its ESC) is taken out; brackets in the text are escaped.
static func coloured(text: String) -> String:
	return AnsiText.new().to_bbcode(scrub(text, true))

## The one colour of a line for a widget that shows only one ("#rrggbb"), as the terminal would draw the first
## words that have a colour; "" where MUME gave the line none.
static func dominant(text: String) -> String:
	var state := AnsiText.new()
	var kept: String = scrub(text, true)
	var index: int = 0
	while index < kept.length():
		if kept[index] == ESCAPE:
			index = state.consume_escape(kept, index)
			continue
		if kept.unicode_at(index) > 32 and not state.shade().is_empty():
			return state.shade()
		index += 1
	return ""

static func closing_colour(text: String) -> String:
	var state := AnsiText.new()
	var kept: String = scrub(text, true)
	var found: String = ""
	var index: int = 0
	while index < kept.length():
		if kept[index] == ESCAPE:
			index = state.consume_escape(kept, index)
			continue
		if kept.unicode_at(index) > 32:
			found = "" if state.foreground < 0 else "%s[%s%dm" % [ESCAPE, "1;" if state.bold else "", 30 + state.foreground]
		index += 1
	return found

static func scrub(text: String, keep_sgr: bool) -> String:
	var escape_at: int = text.find(ESCAPE)
	var erase_at: int = text.find(ERASE)
	var bracket_at: int = text.find("[")
	if escape_at < 0 and erase_at < 0 and bracket_at < 0:
		return text
	var out: String = ""
	var index: int = 0
	var size: int = text.length()
	while index < size:
		escape_at = _next_at(text, ESCAPE, index, escape_at)
		erase_at = _next_at(text, ERASE, index, erase_at)
		bracket_at = _next_at(text, "[", index, bracket_at)
		var next: int = size
		if escape_at >= 0:
			next = escape_at
		if erase_at >= 0 and erase_at < next:
			next = erase_at
		if bracket_at >= 0 and bracket_at < next:
			next = bracket_at
		if next > index:
			out += text.substr(index, next - index)
		if next >= size:
			break
		index = next
		if index == escape_at:
			if index + 1 >= size:
				break
			var after: String = text[index + 1]
			if after == "[":
				var end: int = escape_end(text, index)
				if keep_sgr and text[end - 1] == "m":
					out += text.substr(index, end - index)
				index = end
			elif after == "]":
				index = escape_end(text, index)
			elif after == "(" or after == ")":
				index = mini(index + 3, size)
			else:
				index += 1
		elif index == erase_at:
			out = _erase_last_ansi(out, keep_sgr)
			index += 1
		else:
			var end: int = index + 1
			while end < size and (text[end] == ";" or (text.unicode_at(end) >= 0x30 and text.unicode_at(end) <= 0x39)):
				end += 1
			if end > index + 1 and end < size and text[end] == "m":
				index = end + 1
			else:
				out += "["
				index += 1
	return out

static func _next_at(text: String, what: String, from: int, known: int) -> int:
	if known < 0 or known >= from:
		return known
	return text.find(what, from)

static func _erase_last_ansi(out: String, keep_sgr: bool) -> String:
	var pos: int = out.length()
	while pos > 0:
		if keep_sgr and out[pos - 1] == "m":
			var esc: int = out.rfind(ESCAPE, pos - 1)
			if esc >= 0 and esc + 1 < pos and out[esc + 1] == "[" and escape_end(out, esc) == pos:
				pos = esc
				continue
		if out[pos - 1] == "\n":
			return out
		return out.left(pos - 1) + out.substr(pos)
	return out

static func erase_bbcode_char(bbcode: String) -> String:
	var pos: int = bbcode.length()
	while pos > 0:
		if bbcode[pos - 1] == "]":
			var open: int = bbcode.rfind("[", pos - 1)
			if open >= 0 and bbcode.find("]", open + 1) == pos - 1:
				var tag: String = bbcode.substr(open + 1, pos - open - 2)
				if tag == "lb" or tag == "rb":
					return _prune_empty_tags(bbcode.left(open), bbcode.substr(pos))
				pos = open
				continue
		return _prune_empty_tags(bbcode.left(pos - 1), bbcode.substr(pos))
	return bbcode

static func _prune_empty_tags(left: String, right: String) -> String:
	while left.ends_with("]") and right.begins_with("[/"):
		var open: int = left.rfind("[")
		if open < 0 or left.find("]", open + 1) != left.length() - 1:
			break
		var inner: String = left.substr(open + 1, left.length() - open - 2)
		if inner.is_empty() or inner.begins_with("/") or inner == "lb" or inner == "rb":
			break
		var tag_name: String = inner.get_slice("=", 0)
		var closing: String = "[/" + tag_name + "]"
		if not right.begins_with(closing):
			break
		left = left.left(open)
		right = right.substr(closing.length())
	return left + right

static func trim(text: String) -> String:
	if text.find(ESCAPE) < 0:
		return text.strip_edges()
	var size: int = text.length()
	var head: String = ""
	var index: int = 0
	while index < size:
		if text[index] == ESCAPE:
			var end: int = escape_end(text, index)
			head += text.substr(index, end - index)
			index = end
		elif text.unicode_at(index) <= 32:
			index += 1
		else:
			break
	if index >= size:
		return ""
	var first: int = index
	var last: int = index
	var tail: String = ""
	while index < size:
		var next: int = text.find(ESCAPE, index)
		if next < 0:
			next = size
		var shown: int = next - 1
		while shown >= index and text.unicode_at(shown) <= 32:
			shown -= 1
		if shown >= index:
			last = shown
			tail = ""
		if next >= size:
			break
		index = escape_end(text, next)
		tail += text.substr(next, index - next)
	return head + text.substr(first, last - first + 1) + tail

static func one_line(text: String) -> String:
	var out: String = ""
	var codes: String = ""
	for row: String in text.replace("\r", "").split("\n"):
		var kept: String = trim(row)
		if kept.is_empty():
			codes += row.replace(" ", "").replace("\t", "")
		else:
			out += codes + ("" if out.is_empty() else " ") + kept
			codes = ""
	return "" if out.is_empty() else out + codes

static func escape_end(text: String, start: int) -> int:
	if start + 1 < text.length() and text[start + 1] == "]":
		return osc_end(text, start + 2)
	if start + 1 >= text.length() or text[start + 1] != "[":
		return mini(start + 2, text.length())
	var index: int = start + 2
	while index < text.length():
		var code_point: int = text.unicode_at(index)
		index += 1
		if code_point >= 0x40 and code_point <= 0x7E:
			break
	return index

static func folded(text: String) -> String:
	if text.to_utf8_buffer().size() == text.length():
		return text
	var out: String = text
	for mark: String in TYPOGRAPHY:
		out = out.replace(mark, TYPOGRAPHY[mark])
	return out

static func osc_end(text: String, start: int) -> int:
	var index: int = start
	while index < text.length():
		if text.unicode_at(index) == BELL:
			return index + 1
		if text[index] == ESCAPE and index + 1 < text.length() and text[index + 1] == "\\":
			return index + 2
		index += 1
	return index

## Converts one chunk, continuing from the colour state left by the previous chunk.
## The text between escapes is taken a run at a time (find()), not a character at a time: under a flood of MUME's text
## (FEAT.481) the character loop was a large share of each chunk's cost.
func to_bbcode(text: String) -> String:
	text = _partial + text
	_partial = ""
	var out: String = ""
	var index: int = 0
	var size: int = text.length()
	while index < size:
		var next: int = text.find(ESCAPE, index)
		if next < 0:
			next = size
		if next > index:
			out += styled(text.substr(index, next - index))
		if next >= size:
			break
		if next + 1 == size:
			_partial = ESCAPE
			break
		index = consume_escape(text, next)
		if index == size and text[next + 1] == "[":
			var last: int = text.unicode_at(size - 1)
			if size - next <= 128 and (size == next + 2 or last < 0x40 or last > 0x7e):
				_partial = text.substr(next)
	return out

func consume_escape(text: String, start: int) -> int:
	if start + 1 >= text.length() or text[start + 1] != "[":
		return escape_end(text, start)
	var index: int = start + 2
	var parameters: String = ""
	while index < text.length():
		var character: String = text[index]
		index += 1
		var code_point: int = character.unicode_at(0)
		if code_point >= 0x40 and code_point <= 0x7E:
			if character == "m":
				apply_sgr(parameters)
			return index
		parameters += character
	return index

func apply_sgr(parameters: String) -> void:
	# A bare CSI m means the same as CSI 0 m.
	var codes: PackedStringArray = parameters.split(";") if not parameters.is_empty() else PackedStringArray(["0"])
	var cursor: int = 0
	while cursor < codes.size():
		var code: String = codes[cursor]
		cursor += 1
		if code == "38" or code == "48":
			if cursor == codes.size():
				break
			var count: int = 1 if codes[cursor] == "5" else (3 if codes[cursor] == "2" else 0)
			cursor += 1
			if count == 0 or cursor + count > codes.size():
				break
			var colour: String = _extended(codes.slice(cursor, cursor + count))
			cursor += count
			if not colour.is_empty():
				if code == "38":
					_ink = colour
				else:
					_paper = colour
			continue
		var value: int = int(code) if code.is_valid_int() else 0
		if value == 0:
			reset()
		elif value == 1:
			bold = true
		elif value == 22:
			bold = false
		elif value >= 30 and value <= 37:
			_ink = ""
			foreground = value - 30
		elif value == 39:
			_ink = ""
			foreground = -1
		elif value >= 40 and value <= 47:
			_paper = ""
			background = value - 40
		elif value == 49:
			_paper = ""
			background = -1
		elif value >= 90 and value <= 97:
			_ink = ""
			foreground = value - 90
			bold = true
		elif value >= 100 and value <= 107:
			_paper = ""
			background = value - 100

static func _extended(values: PackedStringArray) -> String:
	var parts: Array[int] = []
	for part: String in values:
		if not part.is_valid_int() or int(part) < 0 or int(part) > 255:
			return ""
		parts.append(int(part))
	if parts.size() == 3:
		return "#%02x%02x%02x" % parts
	var slot: int = parts[0]
	if slot < 16:
		return NORMAL[slot] if slot < 8 else BRIGHT[slot - 8]
	if slot >= 232:
		var grey: int = 8 + 10 * (slot - 232)
		return "#%02x%02x%02x" % [grey, grey, grey]
	var levels: PackedInt32Array = [0, 95, 135, 175, 215, 255]
	slot -= 16
	return "#%02x%02x%02x" % [levels[floori(slot / 36.0)], levels[floori(slot / 6.0) % 6], levels[slot % 6]]

## The colour the text has now, as the terminal draws it: bold picks the bright palette. "" for MUME's default.
func shade() -> String:
	if not _ink.is_empty():
		return _ink
	if foreground < 0:
		return ""
	return (BRIGHT if bold else NORMAL)[foreground]

func styled(run: String) -> String:
	var body: String = escape(run)
	if not shade().is_empty():
		body = "[color=%s]%s[/color]" % [shade(), body]
	elif bold:
		body = "[b]%s[/b]" % body
	if not _paper.is_empty() or background >= 0:
		body = "[bgcolor=%s]%s[/bgcolor]" % [_paper if not _paper.is_empty() else NORMAL[background], body]
	return body
