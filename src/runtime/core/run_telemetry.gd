class_name RunTelemetry
extends RefCounted

const MOST_BYTES: int = 1024 * 1024
const TAIL_BYTES: int = 8 << 20

static func files(frame_log: String) -> PackedStringArray:
	var base: String = frame_log.get_basename()
	var history: String = base + ".history"
	return PackedStringArray([history + ".1.jsonl", history + ".jsonl", base + ".1.jsonl", base + ".jsonl"])

static func packed(frame_log: String, redactions: PackedStringArray, most: int = MOST_BYTES) -> PackedByteArray:
	var texts: Dictionary[String, String] = {}
	var newest_first: PackedStringArray = files(frame_log)
	newest_first.reverse()
	for path: String in newest_first:
		var lines: String = whole_lines(path, TAIL_BYTES)
		if not lines.is_empty():
			texts[path.get_file()] = without_folders(lines, redactions)
	var share: int = TAIL_BYTES
	while not texts.is_empty() and share > 0:
		var packed_text: PackedByteArray = joined(texts, share).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
		if packed_text.size() <= most:
			return packed_text
		@warning_ignore("integer_division")
		share /= 2
	return PackedByteArray()

static func joined(texts: Dictionary[String, String], share: int) -> String:
	var parts: PackedStringArray = []
	var names := PackedStringArray(texts.keys())
	names.reverse()
	for name: String in names:
		var newest: String = texts[name].right(share)
		if newest.length() < texts[name].length():
			newest = newest.substr(newest.find("\n") + 1)
		parts.append(JSON.stringify({"file": name}) + "\n" + newest)
	return "".join(parts)

static func without_folders(text: String, redactions: PackedStringArray) -> String:
	var lines: PackedStringArray = text.split("\n")
	for at: int in range(lines.size()):
		if lines[at].contains("/") or lines[at].contains("\\\\"):
			lines[at] = ErrorRing.redact(lines[at].replace("\\\\", "/"), redactions)
	return "\n".join(lines)

static func whole_lines(path: String, most: int) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var from: int = maxi(0, file.get_length() - most)
	file.seek(from)
	var bytes: PackedByteArray = file.get_buffer(file.get_length() - from)
	var first: int = bytes.find(10) + 1 if from > 0 else 0
	return bytes.slice(first, bytes.rfind(10) + 1).get_string_from_utf8()
