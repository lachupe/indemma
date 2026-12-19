class_name KernelText
extends RefCounted

static func read(path: String) -> String:
	if path.is_empty() or not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	var lines: PackedStringArray = []
	while file != null and not file.eof_reached():
		lines.append(file.get_line())
	return "\n".join(lines)
