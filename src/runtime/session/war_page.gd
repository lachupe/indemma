class_name WarPage
extends RefCounted

const WEST_HEADING: String = "Armies of the West"
const DARK_HEADING: String = "Forces of the Dark Lord"

static func armies(body: String) -> Dictionary:
	var lines: PackedStringArray = body.split("\n", true)
	var west_at: int = -1
	var dark_at: int = -1
	for index: int in lines.size():
		var line: String = lines[index].strip_edges()
		if line == WEST_HEADING and west_at < 0:
			west_at = index
		elif line == DARK_HEADING and west_at >= 0 and dark_at < 0:
			dark_at = index
	if dark_at < 0:
		return {}
	return {
		"head": "\n".join(lines.slice(0, west_at)).strip_edges(),
		"west": _entries(lines.slice(west_at + 1, dark_at)),
		"dark": _entries(lines.slice(dark_at + 1)),
	}

static func _entries(lines: PackedStringArray) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for raw: String in lines:
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		var rank: String = line.get_slice(" ", 0)
		if rank.is_valid_int() and rank != line:
			out.append(PackedStringArray([rank, line.substr(rank.length()).strip_edges()]))
		else:
			out.append(PackedStringArray(["", line]))
	return out
