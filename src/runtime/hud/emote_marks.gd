class_name EmoteMarks
extends RefCounted

const SMILEYS: Dictionary[String, String] = {
	":)": "smile",
	";)": "wink",
	":D": "grin",
	"XD": "laugh",
	":(": "sulk",
	":'(": "cry",
	":P": "tease",
	":o": "gasp",
	":|": "ponder",
	":*": "kiss",
	">:(": "glare",
	"^_^": "giggle",
	"-_-": "sigh",
	"o_O": "boggle",
	"<3": "love",
}
const BEFORE: PackedStringArray = [" ", "\t", "\n", "'", "\""]
const AFTER: PackedStringArray = [" ", "\t", "\n", "'", "\"", ".", ",", "!", "?"]
const ART: String = "res://assets/ui/socials/_default/%s.png"

static func is_emote(name: String) -> bool:
	return not SocialMatcher.shared().social(name).is_empty()

static func art_of(name: String) -> String:
	var path: String = ART % name
	return path if ResourceLoader.exists(path) else ""

static func may_hold_a_mark(text: String) -> bool:
	if "*" in text:
		return true
	for mark: String in SMILEYS:
		if mark in text:
			return true
	return false

static func pictured(bbcode: String, pixels: int) -> String:
	if not may_hold_a_mark(bbcode):
		return bbcode
	var out: String = ""
	var at: int = 0
	while at < bbcode.length():
		var open: int = bbcode.find("[", at)
		var end: int = bbcode.length() if open < 0 else open
		out += _pictured_text(bbcode.substr(at, end - at), pixels)
		if open < 0:
			break
		var close: int = bbcode.find("]", open)
		if close < 0:
			out += bbcode.substr(open)
			break
		out += bbcode.substr(open, close - open + 1)
		at = close + 1
	return out

static func _pictured_text(text: String, pixels: int) -> String:
	if not may_hold_a_mark(text):
		return text
	var out: String = ""
	var from: int = 0
	var at: int = 0
	while at < text.length():
		var mark: String = _mark_at(text, at)
		if mark.is_empty():
			at += 1
			continue
		var name: String = SMILEYS.get(mark, mark.trim_prefix("*").trim_suffix("*"))
		var path: String = art_of(name) if is_emote(name) else ""
		if not path.is_empty():
			out += text.substr(from, at - from)
			out += "[img=%dx%d]%s[/img][font_size=1][color=transparent]%s[/color][/font_size]" % [pixels, pixels, path, mark]
			from = at + mark.length()
		at += mark.length()
	return out + text.substr(from)

static func _mark_at(text: String, at: int) -> String:
	if text[at] == "*":
		var end: int = text.find("*", at + 1)
		return text.substr(at, end - at + 1) if end > at and is_emote(text.substr(at + 1, end - at - 1)) else ""
	if at > 0 and not text[at - 1] in BEFORE:
		return ""
	for mark: String in SMILEYS:
		if text.substr(at, mark.length()) == mark:
			var end: int = at + mark.length()
			if end == text.length() or text[end] in AFTER:
				return mark
	return ""
