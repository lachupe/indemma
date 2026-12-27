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
const ART: String = "res://assets/ui/socials/_default/%s.png"

static var _marks: RegEx

static func is_emote(name: String) -> bool:
	return not SocialMatcher.shared().social(name).is_empty()

static func art_of(name: String) -> String:
	var path: String = ART % name
	return path if ResourceLoader.exists(path) else ""

static func pictured(bbcode: String, pixels: int) -> String:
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
	if text.is_empty():
		return text
	if _marks == null:
		var escaped := PackedStringArray()
		for mark: String in SMILEYS:
			escaped.append(_literal(mark))
		_marks = RegEx.create_from_string(
			"\\*[a-z]+\\*|(?<![^\\s'\"])(?:%s)(?![^\\s'\".,!?])" % "|".join(escaped))
	var out: String = ""
	var from: int = 0
	for found: RegExMatch in _marks.search_all(text):
		var mark: String = found.get_string()
		var name: String = SMILEYS.get(mark, mark.trim_prefix("*").trim_suffix("*"))
		var path: String = art_of(name) if is_emote(name) else ""
		if path.is_empty():
			continue
		out += text.substr(from, found.get_start() - from)
		out += "[img=%dx%d]%s[/img][font_size=1][color=#00000000]%s[/color][/font_size]" % [pixels, pixels, path, mark]
		from = found.get_end()
	return out + text.substr(from)

static func _literal(mark: String) -> String:
	var out: String = ""
	for character: String in mark:
		if "\\^$.|?*+()[]{}".contains(character):
			out += "\\"
		out += character
	return out
