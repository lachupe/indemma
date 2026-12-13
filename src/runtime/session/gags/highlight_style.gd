class_name HighlightStyle
extends RefCounted

# How a highlighted Log line is drawn (FEAT.43; LineFates.style_of() gives the style). The line keeps MUME's own
# colours outside the marked part; the part (the whole line where none is marked) takes the Highlight's colour, bold
# where asked. Level 2 and up: the line also stands on a faint ground of that colour, which stays, and glows for a
# moment when it arrives (HighlightPulse, the `hlpulse` effect the Log's label has installed). Level 3's notice is the
# HUD's (HighlightNotice).

## The faint ground of a level-2 line: this alpha of its colour.
const GROUND_ALPHA: float = 0.14

## The BBCode of an ANSI line with `style` (LineFates.style_of()) applied; trimmed of blanks at both ends as the
## Log's lines are (AnsiText.trim()). `now_ms` the pulse's start (Time.get_ticks_msec()).
static func bbcode(ansi: String, style: Dictionary, now_ms: int) -> String:
	var text: String = AnsiText.scrub(ansi.replace("\r", ""), true)
	var shown: String = shown_of(ansi)
	var first: int = 0
	while first < shown.length() and shown[first] in [" ", "\t"]:
		first += 1
	var last: int = shown.length()
	while last > first and shown[last - 1] in [" ", "\t"]:
		last -= 1
	var start: int = int(style.get("start", -1))
	var end: int = int(style.get("end", -1))
	if start < 0 or end <= start:
		start = first
		end = last
	var colour: String = str(style.get("colour", ""))
	var bold: bool = bool(style.get("bold", false))
	var state := AnsiText.new()
	var out: String = ""
	var run: String = ""
	var run_marked: bool = false
	var visible: int = 0
	var index: int = 0
	while index < text.length():
		if text[index] == AnsiText.ESCAPE:
			# The marked part does not take MUME's colours, so it runs on across them.
			if not run_marked:
				out += flushed(state, run, run_marked, colour, bold)
				run = ""
			index = state.consume_escape(text, index)
			continue
		if visible >= first and visible < last:
			var marked: bool = visible >= start and visible < end
			if marked != run_marked:
				out += flushed(state, run, run_marked, colour, bold)
				run = ""
				run_marked = marked
			run += text[index]
		visible += 1
		index += 1
	out += flushed(state, run, run_marked, colour, bold)
	var level: int = int(style.get("level", 1))
	if level >= 2 and not colour.is_empty():
		out = "[bgcolor=%s]%s[/bgcolor]" % [ground_of(colour), out]
		out = "[hlpulse at=%d color=%s]%s[/hlpulse]" % [now_ms, colour, out]
	return out

static func shown_of(ansi: String) -> String:
	var state := AnsiText.new()
	var plain: String = ""
	var text: String = AnsiText.scrub(ansi, true)
	var index: int = 0
	while index < text.length():
		if text[index] == AnsiText.ESCAPE:
			index = state.consume_escape(text, index)
			continue
		if text[index] != "\r":
			plain += text[index]
		index += 1
	return plain

static func flushed(state: AnsiText, run: String, marked: bool, colour: String, bold: bool) -> String:
	if run.is_empty():
		return ""
	if not marked:
		return state.styled(run)
	var body: String = AnsiText.escape(run)
	if bold:
		body = "[b]%s[/b]" % body
	if not colour.is_empty():
		body = "[color=%s]%s[/color]" % [colour, body]
	return body

## The faint ground of a colour, "#rrggbbaa".
static func ground_of(colour: String) -> String:
	var ground := Color.from_string(colour, Color.WHITE)
	ground.a = GROUND_ALPHA
	return "#" + ground.to_html(true)
