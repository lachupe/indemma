class_name ClientDocs
extends RefCounted

const FOLDER: String = "res://data/config/docs"
const MANUAL: String = FOLDER + "/MANUAL.txt"
const CONVERT: String = FOLDER + "/CONVERT.txt"
const NAMES: PackedStringArray = ["MANUAL.md", "CONVERT.md"]

static func source_of(name: String) -> String:
	return FOLDER.path_join(name.get_basename() + ".txt")
const SEPARATOR: String = "\n\n---\n\n"

static func manual() -> String:
	return FileAccess.get_file_as_string(MANUAL)

static func prompt() -> String:
	return FileAccess.get_file_as_string(CONVERT)

static func shipped_files() -> PackedStringArray:
	var out: PackedStringArray = []
	for name: String in ConfigTree.files_under(ConfigTree.SYSTEM):
		out.append(ConfigTree.SYSTEM.path_join(name))
	out.append(ConfigTree.TEMPLATES.path_join(ConfigTree.CORE + ".txt"))
	return out

static func bundle() -> String:
	var out: String = prompt() + SEPARATOR + manual()
	for path: String in shipped_files():
		out += SEPARATOR + "# Shipped file: %s\n\n```text\n%s```\n" % [path.trim_prefix("res://data/config/"), FileAccess.get_file_as_string(path)]
	return out

static func fences(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: PackedStringArray = text.split("\n")
	var at: int = 0
	while at < rows.size():
		if rows[at].begins_with("```") and rows[at].length() > 3:
			var body: PackedStringArray = []
			var start: int = at + 1
			var tag: String = rows[at].substr(3).strip_edges()
			at += 1
			while at < rows.size() and not rows[at].begins_with("```"):
				body.append(rows[at])
				at += 1
			out.append({"tag": tag, "body": "\n".join(body) + "\n", "line": start})
		elif rows[at].begins_with("```"):
			at += 1
			while at < rows.size() and not rows[at].begins_with("```"):
				at += 1
		at += 1
	return out
