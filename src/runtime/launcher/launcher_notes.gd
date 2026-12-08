class_name LauncherNotes
extends RefCounted

const TITLE_SIZE: int = 22
const HEADING_SIZE: int = 18
const BULLET: String = "  •  "


static func to_bbcode(text: String) -> String:
	var blocks: PackedStringArray = []
	var open: bool = false
	for raw: String in text.replace("\r\n", "\n").split("\n"):
		var line: String = raw.strip_edges()
		if open and not line.is_empty() and not _starts_block(line):
			blocks[blocks.size() - 1] += " " + line
			continue
		blocks.append(line)
		open = not line.is_empty() and not line.begins_with("#")
	var lines: PackedStringArray = []
	for block: String in blocks:
		lines.append(_line(block))
	return "\n".join(lines).strip_edges()


static func _starts_block(line: String) -> bool:
	return line.begins_with("#") or line.begins_with("- ") or line.begins_with("* ")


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
