class_name LauncherNotes
extends RefCounted

const TITLE_SIZE: int = 22
const HEADING_SIZE: int = 18
const BULLET: String = "  •  "


static func to_bbcode(text: String) -> String:
	var lines: PackedStringArray = []
	for raw: String in text.replace("\r\n", "\n").split("\n"):
		lines.append(_line(raw.rstrip(" \t")))
	return "\n".join(lines).strip_edges()


static func _line(line: String) -> String:
	if line.begins_with("# "):
		return "[font_size=%d][b]%s[/b][/font_size]" % [TITLE_SIZE, _inline(line.substr(2))]
	if line.begins_with("## "):
		return "\n[font_size=%d][b]%s[/b][/font_size]" % [HEADING_SIZE, _inline(line.substr(3))]
	if line.begins_with("### "):
		return "[b]%s[/b]" % _inline(line.substr(4))
	if line.begins_with("- ") or line.begins_with("* "):
		return BULLET + _inline(line.substr(2))
	return _inline(line)


static func _inline(text: String) -> String:
	var escaped: String = ""
	for character: String in text:
		escaped += "[lb]" if character == "[" else "[rb]" if character == "]" else character
	var parts: PackedStringArray = escaped.split("**")
	if parts.size() < 3 or parts.size() % 2 == 0:
		return escaped
	var out: String = parts[0]
	for index: int in range(1, parts.size()):
		out += ("[b]" if index % 2 == 1 else "[/b]") + parts[index]
	return out
