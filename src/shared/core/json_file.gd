class_name JsonFile
extends RefCounted

# The one JSON file reader (docs/tasks/optimize/PLAN.md, R1): read, parse, report, and a cache of parsed files by path and
# modified time for the bake's large shared files (BakeFolder). Every src/ file that reads a JSON file asks here; the lint
# (tests/architecture_smoke.gd, kind `json_read`) counts a JSON.parse_string(FileAccess...) written anywhere else.
#
#   read(path)            parsed, or null; the engine logs a file that cannot be opened or does not parse (as
#                         JSON.parse_string(FileAccess.get_file_as_string(path)) did, which this replaces); an empty file is
#                         null without a parse error.
#   read_if_exists(path)  as read(), but null without a log where there is no file.
#   text_of(path)         the file's text; a `.gz` file is unpacked first.
#   read_quiet(path)      parsed, or null; a file that does not parse is not logged (JSON.new().parse(): the caller reports
#                         it in its own words). A missing file is logged as read() logs it.
#   write(path, data, style)  the one JSON file writer: the text of `style` (below), written beside the file and renamed
#                         into place (AtomicFile). Returns the Error. text(data, style) is the same
#                         text without the file. whole_numbers(value) is the one conversion of a parsed file's whole floats
#                         to ints, so that a file read and written again is the same bytes.
#   read_bytes_quiet(path)  {bytes, data}: the bytes and what they parse to, as read_quiet().
#   fixed(path)           as cached(), for a shipped file that never changes in a run: no look at the file after the first read.
#   cached(path)          as read_if_exists(), kept by path while the file's modified time and length stay; the value is
#                         SHARED between callers and threads: read it, never write into it (duplicate(true) first).
#
# Any thread may call any of these. The lint's kind `json_write` counts a JSON.stringify written to a file anywhere else.

## How a file is laid out. SORTED: keys sorted, one space of indent, whole floats as ints (the mob database, the tracked
## databases: a write changes only what changed). TAB: a tab of indent, keys sorted, numbers as they are (the profile's
## files, the game's small state). COMPACT: one line, keys sorted, numbers as they are (the knowledge: a layout took up to
## 200 ms for a character who knows the map). TAB_KEPT: a tab of indent, keys in the order the Dictionary keeps them, numbers
## as they are (heights_hand.json: the editor keeps its statements' key order). Each ends with a newline, unless `newline` is
## false (a file written before JsonFile, whose bytes stay: the loader's settings, the capture status, the skills list, the demo's overlay).
enum Style { SORTED, TAB, COMPACT, TAB_KEPT, FULL }

## path -> [modified time, length, the parsed value]. Behind _kept_lock (any thread); emptied by forget().
static var _kept: Dictionary = {}
static var _kept_lock: Mutex = Mutex.new()

## The text of `data` as `style` lays it out (write()).
static func text(data: Variant, style: Style = Style.SORTED, newline: bool = true) -> String:
	var end: String = "\n" if newline else ""
	match style:
		Style.SORTED:
			return JSON.stringify(whole_numbers(data), " ", true) + end
		Style.TAB:
			return JSON.stringify(data, "\t") + end
		Style.TAB_KEPT:
			return JSON.stringify(data, "\t", false) + end
		Style.FULL:
			return JSON.stringify(data, "", true, true) + end
	return JSON.stringify(data) + end

static func strict(words: String) -> String:
	var pieces: PackedStringArray = words.split("\\\\")
	for at: int in pieces.size():
		pieces[at] = pieces[at].replace("\\v", "\\u000b")
	var told: String = "\\\\".join(pieces)
	for code: int in range(1, 32):
		told = told.replace(char(code), "\\u%04x" % code)
	return told

## Writes `data` to `path` as `style` lays it out, beside the file and renamed into place (AtomicFile), so a failed write
## leaves what was there; the folder must exist. Any thread. Returns the Error. A caller that keeps the bytes it wrote
## (the mob database) takes text() and hands it to AtomicFile.write_text() itself.
static func write(path: String, data: Variant, style: Style = Style.SORTED, newline: bool = true) -> Error:
	return AtomicFile.write_text(path, text(data, style, newline))

## A copy of `value` with every whole float an int. JSON has one kind of number and Godot reads every one as a float;
## the times and counts the files keep are whole and are given back as such, so a file read and written again is the same
## bytes: `[3, 4, 0]`, never `[3.0, 4.0, 0.0]`. Only an exactly whole float (a scale of 2/3, or -77.9999923706055 in the
## found layer, keeps every digit).
static func whole_numbers(value: Variant) -> Variant:
	if value is float:
		var number: float = value
		return int(number) if is_finite(number) and number == roundf(number) and absf(number) < 9.0e15 else value
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value:
			result[key] = whole_numbers(value[key])
		return result
	if value is Array:
		var items: Array = []
		for item: Variant in value:
			items.append(whole_numbers(item))
		return items
	return value

## The text of a file; a `.gz` one is unpacked first (the props layer ships gzipped: its text is 12 MB).
static func text_of(path: String) -> String:
	if path.ends_with(".gz"):
		# A missing file reads as no bytes, which decompress_dynamic() reports as an engine error; it is "" like a plain one.
		var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
		return packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8() if not packed.is_empty() else ""
	return FileAccess.get_file_as_string(path)

static func read(path: String) -> Variant:
	var text: String = text_of(path)
	return JSON.parse_string(text) if not text.is_empty() else null

## The file's bytes and what they parse to, as read_quiet() (not logged when it does not parse): {"bytes", "data"}, data null
## when it does not parse. For a store that keeps the bytes it read to tell later that the file has not changed.
static func read_bytes_quiet(path: String) -> Dictionary:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var json := JSON.new()
	return {"bytes": bytes, "data": json.data if json.parse(bytes.get_string_from_utf8()) == OK else null}

static func read_if_exists(path: String) -> Variant:
	return read(path) if FileAccess.file_exists(path) else null

static func read_quiet(path: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(text_of(path)) == OK else null

static func cached(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var stamp: int = FileAccess.get_modified_time(path)
	var length: int = _length_of(path)
	_kept_lock.lock()
	var kept: Variant = _kept.get(path)
	_kept_lock.unlock()
	if kept is Array:
		var row: Array = kept
		var kept_stamp: int = row[0]
		var kept_length: int = row[1]
		if kept_stamp == stamp and kept_length == length:
			return row[2]
	var parsed: Variant = read(path)
	_kept_lock.lock()
	_kept[path] = [stamp, length, parsed]
	_kept_lock.unlock()
	return parsed

## A file that ships with the game and never changes while it runs (data/vocab/*.json): read and parsed once for the process, with
## no look at the file afterwards, so a hot path may ask on every call. SHARED like cached(): read it, never write into it.
static func fixed(path: String) -> Variant:
	var key: String = "fixed:" + path
	_kept_lock.lock()
	var kept: Variant = _kept.get(key)
	_kept_lock.unlock()
	if kept is Array:
		return kept[2]
	var parsed: Variant = read(path)
	_kept_lock.lock()
	_kept[key] = [0, 0, parsed]
	_kept_lock.unlock()
	return parsed

## Drops every cached file (the reset of the static cache; tests that rewrite a file in the same second at the same length).
static func forget() -> void:
	_kept_lock.lock()
	_kept = {}
	_kept_lock.unlock()

static func _length_of(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else -1
