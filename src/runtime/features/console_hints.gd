class_name ConsoleHints
extends RefCounted

const HINT_COMMANDS: PackedStringArray = [
	"pray to the tower hills",
	"look sign",
	"open exit",
	"say yes",
	"look",
	"pray",
	"south",
	"north",
	"east",
	"west",
	"up",
	"down",
]
const DIRECTIONS: PackedStringArray = ["north", "south", "east", "west", "up", "down"]
const SAFE_COMMANDS: PackedStringArray = [
	"",
	"pray to the tower hills",
	"look sign",
	"open exit",
	"say yes",
	"look",
	"pray",
	"south",
	"north",
	"east",
	"west",
	"up",
	"down",
]
const HINT_HEADER: String = "# Hint:"
const HINT_PREFIX: String = "#   "
const SKIP_INTRO_PHRASE: String = "Press enter to skip the introduction"
const SKIP_INTRO_LABEL: String = "Press enter"
const CONFIRM_PRAY_LINE: String = "Are you sure? Please type pray again if you wish to skip the tutorial."
const CONFIRM_PRAY_MARKER: String = "Please type "

static func is_safe_command(command: String) -> bool:
	return command in SAFE_COMMANDS

static func is_comm_or_echo(entry: Dictionary) -> bool:
	if TypedRead.flag(entry, "local"):
		return true
	for tag: String in TypedRead.strings(entry, "tags"):
		if tag == "echo" or tag == "comm" or tag.begins_with("comm."):
			return true
	return false

static func linkify(bbcode: String, entry: Dictionary = {}) -> String:
	if bbcode.is_empty() or is_comm_or_echo(entry):
		return bbcode
	var plain: String = ConsolePanel.strip_bbcode(bbcode)
	var trimmed: String = plain.strip_edges()
	if trimmed == HINT_HEADER:
		return "[b][color=%s]%s[/color][/b]" % [HudStyle.markup_colour(&"title"), HINT_HEADER]
	var wraps: Array[Array] = _find_wraps(plain, trimmed)
	if wraps.is_empty():
		return bbcode
	return _apply_wraps(bbcode, wraps)

static func _find_wraps(plain: String, trimmed: String) -> Array[Array]:
	var wraps: Array[Array] = []
	if trimmed == CONFIRM_PRAY_LINE:
		var at: int = plain.find(CONFIRM_PRAY_MARKER)
		if at >= 0:
			var cmd_start: int = at + CONFIRM_PRAY_MARKER.length()
			if plain.to_lower().substr(cmd_start).begins_with("pray") and _right_boundary(plain, cmd_start + 4):
				wraps.append([cmd_start, cmd_start + 4, "pray"])
		return wraps
	if not trimmed.begins_with(HINT_PREFIX):
		return wraps
	var enter_idx: int = plain.find(SKIP_INTRO_PHRASE)
	if enter_idx >= 0:
		wraps.append([enter_idx, enter_idx + SKIP_INTRO_LABEL.length(), ""])
	var low: String = plain.to_lower()
	var pos: int = 0
	while pos < low.length():
		var idx: int = low.find("type ", pos)
		if idx < 0:
			break
		var cmd_start: int = idx + 5
		if idx == 0 or not _is_word_char(low.substr(idx - 1, 1)):
			var best_cmd: String = ""
			for cmd: String in HINT_COMMANDS:
				if cmd.length() > best_cmd.length() and low.substr(cmd_start).begins_with(cmd) \
						and _right_boundary(low, cmd_start + cmd.length()):
					best_cmd = cmd
			if not best_cmd.is_empty() and not _overlaps(wraps, cmd_start, cmd_start + best_cmd.length()):
				wraps.append([cmd_start, cmd_start + best_cmd.length(), best_cmd])
				pos = cmd_start + best_cmd.length()
				if best_cmd in DIRECTIONS:
					pos = _append_more_directions(low, wraps, pos)
				continue
		pos = cmd_start
	wraps.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return wraps

static func _append_more_directions(low: String, wraps: Array[Array], cursor: int) -> int:
	var pos: int = cursor
	while pos < low.length():
		var tail: String = low.substr(pos)
		var sep_len: int = 0
		if tail.begins_with(", or "):
			sep_len = 5
		elif tail.begins_with(" or "):
			sep_len = 4
		elif tail.begins_with(", "):
			sep_len = 2
		else:
			break
		var next_start: int = pos + sep_len
		var next_dir: String = ""
		for dir: String in DIRECTIONS:
			if low.substr(next_start).begins_with(dir) and _right_boundary(low, next_start + dir.length()):
				next_dir = dir
				break
		if next_dir.is_empty():
			break
		if not _overlaps(wraps, next_start, next_start + next_dir.length()):
			wraps.append([next_start, next_start + next_dir.length(), next_dir])
		pos = next_start + next_dir.length()
	return pos

static func _overlaps(wraps: Array[Array], start_idx: int, end_idx: int) -> bool:
	for wrap: Array in wraps:
		if start_idx < int(wrap[1]) and end_idx > int(wrap[0]):
			return true
	return false

static func _is_word_char(ch: String) -> bool:
	if ch.is_empty():
		return false
	var c: int = ch.unicode_at(0)
	return (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or ch == "'" or ch == "-" or ch == "_"

static func _right_boundary(s: String, end_idx: int) -> bool:
	return end_idx >= s.length() or not _is_word_char(s.substr(end_idx, 1))

static func _apply_wraps(bbcode: String, wraps: Array[Array]) -> String:
	var out: String = ""
	var i: int = 0
	var n: int = bbcode.length()
	var plain_pos: int = 0
	var wrap_idx: int = 0
	var url_depth: int = 0
	while i < n:
		var next_open: int = bbcode.find("[", i)
		var seg_end: int = n if next_open < 0 else next_open
		if seg_end > i:
			var seg_len: int = seg_end - i
			var seg_plain_end: int = plain_pos + seg_len
			while wrap_idx < wraps.size() and int(wraps[wrap_idx][1]) <= plain_pos:
				wrap_idx += 1
			if url_depth > 0 or wrap_idx >= wraps.size() or int(wraps[wrap_idx][0]) >= seg_plain_end:
				out += bbcode.substr(i, seg_len)
			else:
				var cursor: int = plain_pos
				var scan_idx: int = wrap_idx
				while cursor < seg_plain_end and scan_idx < wraps.size():
					var w_start: int = int(wraps[scan_idx][0])
					var w_end: int = int(wraps[scan_idx][1])
					if w_start >= seg_plain_end:
						break
					if w_start > cursor:
						out += bbcode.substr(i + cursor - plain_pos, w_start - cursor)
						cursor = w_start
					var take_end: int = mini(w_end, seg_plain_end)
					if take_end > cursor:
						var cmd: String = str(wraps[scan_idx][2])
						var text: String = bbcode.substr(i + cursor - plain_pos, take_end - cursor)
						out += "[url=cmd:%s]%s[/url]" % [cmd, text]
						cursor = take_end
					if w_end <= seg_plain_end:
						scan_idx += 1
					else:
						break
				if cursor < seg_plain_end:
					out += bbcode.substr(i + cursor - plain_pos, seg_plain_end - cursor)
				wrap_idx = scan_idx
			plain_pos = seg_plain_end
			i = seg_end
			continue
		var close_idx: int = bbcode.find("]", i + 1)
		if close_idx < 0:
			out += bbcode.substr(i)
			break
		var tag_raw: String = bbcode.substr(i, close_idx - i + 1)
		var tag_inner: String = bbcode.substr(i + 1, close_idx - i - 1)
		if tag_inner == "lb" or tag_inner == "rb":
			while wrap_idx < wraps.size() and int(wraps[wrap_idx][1]) <= plain_pos:
				wrap_idx += 1
			if url_depth == 0 and wrap_idx < wraps.size() and int(wraps[wrap_idx][0]) <= plain_pos and plain_pos < int(wraps[wrap_idx][1]):
				out += "[url=cmd:%s]%s[/url]" % [str(wraps[wrap_idx][2]), tag_raw]
			else:
				out += tag_raw
			plain_pos += 1
			i = close_idx + 1
			continue
		var tag_low: String = tag_inner.to_lower()
		if tag_low.begins_with("url=") or tag_low == "url":
			url_depth += 1
		elif tag_low == "/url":
			url_depth = maxi(url_depth - 1, 0)
		out += tag_raw
		i = close_idx + 1
	return out
