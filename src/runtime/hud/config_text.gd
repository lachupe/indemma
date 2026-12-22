class_name ConfigText
extends RefCounted

const HEADING: String = "# --- "

static func heading_of(row: String) -> String:
	var line: String = row.strip_edges()
	if line == InputProfile.ADDED_HEADING:
		return line.trim_prefix("# ")
	return line.trim_prefix(HEADING).strip_edges() if line.begins_with(HEADING) else ""

static func headings(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for chunk: Dictionary in InputProfile.chunks(text):
		var heading: String = heading_of(str(chunk["text"])) if not bool(chunk["statement"]) else ""
		if not heading.is_empty() and heading not in out:
			out.append(heading)
	return out

static func sections(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var explaining: bool = false
	var after_example: bool = false
	for chunk: Dictionary in InputProfile.chunks(text):
		var row: String = str(chunk["text"]).strip_edges()
		var heading: String = heading_of(row) if not bool(chunk["statement"]) else ""
		if not heading.is_empty():
			out.append({"title": heading, "words": ""})
			explaining = true
			after_example = false
		elif bool(chunk["statement"]) or row.is_empty():
			explaining = false
		elif explaining and row.begins_with("# "):
			var example: bool = row.begins_with("# #")
			var joint: String = "\n" if example or after_example else " "
			out[-1]["words"] = (str(out[-1]["words"]) + joint + row.trim_prefix("# ")).strip_edges()
			after_example = example
	return out

static func key_at(chunk: Dictionary) -> String:
	if not bool(chunk["statement"]):
		return ""
	var scratch := InputProfile.new()
	return scratch.taken_key if scratch.read_line(str(chunk["line"])).is_empty() else ""

static func places(text: String, first: int = 0) -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	var heading: String = ""
	var at: int = first
	for chunk: Dictionary in InputProfile.chunks(text):
		if not bool(chunk["statement"]):
			var named: String = heading_of(str(chunk["text"]))
			heading = named if not named.is_empty() else heading
			continue
		var key: String = key_at(chunk)
		if not key.is_empty():
			out[key] = {"order": at, "heading": heading}
			at += 1
	return out

static func renamed(text: String, key: String, line: String) -> String:
	var found: Array[Dictionary] = InputProfile.chunks(text)
	var last: int = -1
	for at: int in range(found.size()):
		if key_at(found[at]) == key:
			last = at
	if last < 0:
		return text
	var out: PackedStringArray = []
	for at: int in range(found.size()):
		out.append(line if at == last else str(found[at]["text"]))
	return "\n".join(out)

static func placed(text: String, heading: String, line: String) -> String:
	var found: Array[Dictionary] = InputProfile.chunks(text)
	var inside: bool = false
	var after: int = -1
	for at: int in range(found.size()):
		var row: String = str(found[at]["text"])
		var named: String = heading_of(row) if not bool(found[at]["statement"]) else ""
		if not named.is_empty():
			if inside:
				break
			inside = named == heading
		if inside and not row.strip_edges().is_empty():
			after = at
	if after < 0:
		return text
	var out: PackedStringArray = []
	for at: int in range(found.size()):
		out.append(str(found[at]["text"]))
		if at == after:
			out.append(line)
	var made: String = "\n".join(out)
	return made if made.ends_with("\n") else made + "\n"

static func moved(text: String, moves: Array[Dictionary]) -> String:
	for move: Dictionary in moves:
		if places(text).has(str(move["key"])):
			continue
		text = renamed(text, str(move["from"]), str(move["line"])) if move.has("from") \
			else placed(text, str(move["heading"]), str(move["line"]))
	return text

static func cleaned(text: String, source: String) -> Dictionary:
	var rows: PackedStringArray = text.replace("\r", "").split("\n")
	var left_out: PackedStringArray = []
	for statement: Dictionary in InputProfile.statements("\n".join(rows)):
		var from: int = int(statement["start"]) - 1
		var first: String = rows[from].strip_edges()
		var line: String = str(statement["line"])
		var why: String = InputProfile.new().read_line(line)
		if bool(statement["open"]):
			why = "a { block that is never closed"
		elif why.is_empty() and InputProfile.calls_script(line):
			left_out.append("%s:%d: %s: a script runs only from what you write yourself" % [source, from + 1, first])
			continue
		if why.is_empty():
			continue
		left_out.append("%s:%d: %s: %s" % [source, from + 1, first, why])
		rows[from] = "# Left out, it could not be read: %s" % first
		for at: int in range(from + 1, mini(int(statement["end"]), rows.size())):
			rows[at] = InputProfile.commented(rows[at])
	return {"text": InputProfile.without_scripts("\n".join(rows)), "left_out": left_out}
