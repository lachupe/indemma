extends RefCounted

# The undo journal of tools/geo_tool.gd (ARCH.17): one file an apply, user://geo-journal/<unix time>-<n>.json, each a
# GeoJournal.Entry. It knows nothing of the overlay or the map; the tool writes entries and reads them back to undo.

## One apply as the journal keeps it.
class Entry extends RefCounted:
	## The journal file this entry was read from or written to; "" before it is kept.
	var path: String = ""
	## The overlay file written, as the tool names it and as a path on disk.
	var overlay: String = ""
	var file: String = ""
	## The script lines applied.
	var lines: Array[String] = []
	## The EditStep sides (EditStep.to_json): rooms, spaces and heights, before and after.
	var before: Dictionary = {}
	var after: Dictionary = {}
	var written: String = ""
	## The overlay's text before the apply; null where the file was not there.
	var text_before: Variant = null
	var md5_after: String = ""
	## The files besides the overlay the step wrote: {path, text_before, md5_after}. An entry from before heights has none.
	var files: Array[Dictionary] = []

	func to_dict() -> Dictionary:
		return {"overlay": overlay, "file": file, "script": lines, "before": before, "after": after, "written": written,
			"text_before": text_before, "md5_after": md5_after, "files": files}

	static func from_dict(data: Dictionary, from_path: String = "") -> Entry:
		var entry := Entry.new()
		entry.path = from_path
		entry.overlay = str(data.get("overlay", ""))
		entry.file = str(data.get("file", ""))
		for line: Variant in data.get("script", []):
			entry.lines.append(str(line))
		entry.before = data.get("before", {})
		entry.after = data.get("after", {})
		entry.written = str(data.get("written", ""))
		entry.text_before = data.get("text_before")
		entry.md5_after = str(data.get("md5_after", ""))
		for held: Variant in data.get("files", []):
			entry.files.append(held)
		return entry

## Where the journal is kept.
var dir: String = "user://geo-journal"

## Keeps an entry: <dir>/<unix time>-<n>.json, n the first free. Its path.
func write(entry: Entry) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var stamp: int = int(Time.get_unix_time_from_system())
	var number: int = 0
	var path: String = "%s/%d-%d.json" % [dir, stamp, number]
	while FileAccess.file_exists(path):
		number += 1
		path = "%s/%d-%d.json" % [dir, stamp, number]
	entry.path = path
	AtomicFile.write_text(path, JSON.stringify(entry.to_dict(), "\t", true) + "\n")
	return path

## The entries for the file written (a path on disk), newest first.
func entries_for(file: String) -> Array[Entry]:
	var found: Array[Entry] = []
	var folder := DirAccess.open(dir)
	if folder == null:
		return found
	var names: Array[String] = []
	for name: String in folder.get_files():
		if name.ends_with(".json"):
			names.append(name)
	names.sort_custom(func(a: String, b: String) -> bool:
		var left: PackedStringArray = a.get_basename().split("-")
		var right: PackedStringArray = b.get_basename().split("-")
		return int(left[0]) > int(right[0]) if left[0] != right[0] else int(left[left.size() - 1]) > int(right[right.size() - 1]))
	for name: String in names:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + name))
		if data is Dictionary and str((data as Dictionary).get("file", "")) == file:
			found.append(Entry.from_dict(data, dir + "/" + name))
	return found
