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

static func import_path_of(hint: String) -> String:
	var clean: String = hint.strip_edges().trim_prefix("`").trim_suffix("`").trim_prefix("#").strip_edges().replace("\\", "/")
	for prefix: String in ["config/", "user://config/", "./"]:
		if clean.begins_with(prefix):
			clean = clean.substr(prefix.length())
	if clean.begins_with("text ") or clean.begins_with("client ") or clean.begins_with("md "):
		clean = clean.substr(clean.find(" ") + 1).strip_edges()
	var lower: String = clean.to_lower()
	if lower == "core.txt" or lower == "core":
		return "core.txt"
	for folder: String in ["characters", "include"]:
		if lower.begins_with(folder + "/"):
			var tail: String = lower.substr(folder.length() + 1)
			if tail.ends_with(".txt"):
				tail = tail.trim_suffix(".txt")
			if ConfigTree.valid(tail) and not "/" in tail:
				return "%s/%s.txt" % [folder, tail]
	return ""

static func _line_file_hint(line: String) -> String:
	var clean: String = line.strip_edges()
	for marker: String in ["file:", "filename:", "save as:", "# shipped file:"]:
		if clean.to_lower().begins_with(marker):
			clean = clean.substr(marker.length()).strip_edges()
	clean = clean.trim_prefix("#").strip_edges().trim_suffix(":").strip_edges()
	for part: String in clean.split(" ", false):
		var found: String = import_path_of(part)
		if not found.is_empty():
			return found
	return import_path_of(clean)

static func _has_rules(text: String) -> bool:
	for row: String in text.split("\n"):
		var s: String = row.strip_edges()
		for verb: String in InputProfile.rule_verbs():
			if s.begins_with("#%s " % verb):
				return true
	return false

static func extract_import_files(text: String, fallback_name: String = "core.txt") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary[String, int] = {}
	var rows: PackedStringArray = text.split("\n")
	var at: int = 0
	var last_heading: String = ""
	while at < rows.size():
		var stripped: String = rows[at].strip_edges()
		if stripped.begins_with("```"):
			var tag: String = stripped.substr(3).strip_edges()
			var body_lines: PackedStringArray = []
			at += 1
			while at < rows.size() and not rows[at].strip_edges().begins_with("```"):
				body_lines.append(rows[at])
				at += 1
			var body: String = "\n".join(body_lines)
			if not body.ends_with("\n") and not body.is_empty():
				body += "\n"
			var target: String = _line_file_hint(tag)
			if target.is_empty() and not last_heading.is_empty():
				target = _line_file_hint(last_heading)
			if target.is_empty() and not body_lines.is_empty():
				target = _line_file_hint(body_lines[0])
			if target.is_empty() and _has_rules(body):
				target = import_path_of(fallback_name)
				if target.is_empty():
					target = "core.txt"
			if not target.is_empty() and (not body.strip_edges().is_empty() or _has_rules(body)):
				_append_import_entry(out, seen, target, body)
			last_heading = ""
		elif not stripped.is_empty():
			var hinted: String = _line_file_hint(stripped)
			if not hinted.is_empty():
				last_heading = stripped
		at += 1
	if out.is_empty() and _has_rules(text):
		var target: String = import_path_of(fallback_name)
		if target.is_empty():
			target = "core.txt"
		var body: String = text if text.ends_with("\n") else text + "\n"
		_append_import_entry(out, seen, target, body)
	return out

static func _append_import_entry(out: Array[Dictionary], seen: Dictionary[String, int], target: String, body: String) -> void:
	if not seen.has(target):
		seen[target] = out.size()
		out.append(import_entry(target, body))
		return
	var first: Dictionary = out[seen[target]]
	var before: String = str(first["body"])
	var joined: Dictionary = import_entry(target, before + ("" if before.ends_with("\n") else "\n") + body)
	var errors: PackedStringArray = first["errors"]
	errors = errors.duplicate()
	errors.append_array(joined["errors"])
	joined["errors"] = errors
	out[seen[target]] = joined

static func import_entry(target: String, body: String) -> Dictionary:
	var cleaned: Dictionary = ConfigText.cleaned(body, target)
	var text: String = str(cleaned["text"])
	var profile := InputProfile.new()
	profile.clear()
	profile.read_text(text, target)
	if target.begins_with(ConfigTree.CHARACTERS + "/") and not profile.includes.has(ConfigTree.CORE):
		text = "#include %s\n" % ConfigTree.CORE + text
	return {"path": target, "body": text, "rules": profile.keys().size() - profile.includes.size(), "errors": cleaned["left_out"]}

static func folder_files(folder: String) -> Dictionary:
	var files: Array[Dictionary] = []
	var skipped: PackedStringArray = []
	var seen: Dictionary[String, int] = {}
	for name: String in ConfigTree.files_under(folder):
		var target: String = import_path_of(name)
		if target.is_empty():
			skipped.append(name)
		else:
			_append_import_entry(files, seen, target, ConfigTree.text_at(folder.path_join(name)))
	return {"files": files, "skipped": skipped}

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
