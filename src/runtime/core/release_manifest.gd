class_name ReleaseManifest
extends RefCounted

# A release's packs/manifest.json (FEAT.418, ADR 0177): the one reader of its shape. tools/release writes it; PackLoader
# reads the install's and the update folder's. Each entry is one pack: its name, its opaque version, the file relative
# to the root that holds packs/ (the install folder, or user:// for updates), its format, its size and sha256, and for
# the code pack the formats it accepts per pack and the Godot version it was exported with. An entry of several files
# (the engine: the executable and its libraries) lists each file's size and sha256 in `parts`; an entry of one file is
# its own one part. A delta manifest (ADR 0193) names the base release it is laid over (`base`). Each entry keeps the
# object it was read from (`raw`), so the launcher writes an installed manifest without losing a field (FEAT.424). A
# field of the wrong type is a problem of the manifest (`problems`), never a script error.

const PATH: String = "packs/manifest.json"
const SCHEMA: int = 1


## One file of an entry: its path relative to the root, its size and sha256.
class Part:
	extends RefCounted
	var file: String = ""
	var bytes: int = -1
	var sha256: String = ""


class Entry:
	extends RefCounted
	var name: String = ""
	var version: String = ""
	var file: String = ""
	var format: int = 0
	var bytes: int = -1
	var sha256: String = ""
	## The code pack's: pack name to the formats this code reads.
	var accepts: Dictionary[String, PackedInt32Array] = {}
	var godot: String = ""
	## Every file of the entry: `parts` as listed, or the entry's one file.
	var parts: Array[Part] = []
	## The entry's object as read.
	var raw: Dictionary = {}

	func accepts_format(pack: String, value: int) -> bool:
		return accepts.has(pack) and value in accepts[pack]


var release: String = ""
var platform: String = ""
## A delta's base release; in an installed manifest the base it was installed from.
var base: String = ""
## An installed manifest's: the release the player went back from (the launcher's Go back), not installed again until
## another release is published (FEAT.424 slice 3); "" otherwise.
var held: String = ""
var entries: Array[Entry] = []
var problems: PackedStringArray = []


## The manifest under `root` (a folder holding packs/), or null when there is none.
static func read(root: String) -> ReleaseManifest:
	var path: String = root.path_join(PATH)
	if not FileAccess.file_exists(path):
		return null
	return parse(FileAccess.get_file_as_string(path), path)


static func parse(text: String, where: String = "manifest") -> ReleaseManifest:
	var manifest := ReleaseManifest.new()
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		manifest.problems.append("%s: not a JSON object" % where)
		return manifest
	var data: Dictionary = parsed
	if TypedRead.int_val(data.get("schema", 0)) != SCHEMA:
		manifest.problems.append("%s: schema %s, this game reads %d" % [where, str(data.get("schema")), SCHEMA])
		return manifest
	manifest.release = str(data.get("release", ""))
	manifest.platform = str(data.get("platform", ""))
	manifest.base = str(data.get("base", ""))
	manifest.held = str(data.get("held", ""))
	var packs: Variant = data.get("packs", [])
	if not packs is Array:
		manifest.problems.append("%s: packs is not a list" % where)
		return manifest
	var pack_list: Array = packs
	for item: Variant in pack_list:
		if not item is Dictionary:
			manifest.problems.append("%s: a pack entry is not an object" % where)
			continue
		var raw: Dictionary = item
		var entry := Entry.new()
		entry.name = str(raw.get("name", ""))
		entry.version = str(raw.get("version", ""))
		entry.file = str(raw.get("file", ""))
		entry.format = TypedRead.int_val(raw.get("format", 0)) if raw.get("format") is float or raw.get("format") is int else 0
		entry.bytes = TypedRead.int_val(raw.get("bytes", -1)) if raw.get("bytes") is float or raw.get("bytes") is int else -1
		entry.sha256 = str(raw.get("sha256", ""))
		entry.godot = str(raw.get("godot", ""))
		var accepts: Variant = raw.get("accepts", {})
		if accepts is Dictionary:
			var accept_map: Dictionary = accepts
			for pack: Variant in accept_map.keys():
				var formats := PackedInt32Array()
				var listed: Variant = accept_map[pack]
				if listed is Array:
					var listed_values: Array = listed
					for value: Variant in listed_values:
						if value is float or value is int:
							formats.append(TypedRead.int_val(value))
				entry.accepts[str(pack)] = formats
		if entry.name.is_empty():
			manifest.problems.append("%s: a pack without a name" % where)
			continue
		entry.raw = raw
		var listed_parts: Variant = raw.get("parts")
		if listed_parts is Array:
			var part_list: Array = listed_parts
			for listed_part: Variant in part_list:
				if not listed_part is Dictionary:
					manifest.problems.append("%s: a part of %s is not an object" % [where, entry.name])
					continue
				var part_raw: Dictionary = listed_part
				entry.parts.append(_part(part_raw))
		elif not entry.file.is_empty():
			entry.parts.append(_part(raw))
		manifest.entries.append(entry)
	return manifest


static func _part(raw: Dictionary) -> Part:
	var part := Part.new()
	part.file = str(raw.get("file", ""))
	part.bytes = TypedRead.int_val(raw.get("bytes", -1)) if raw.get("bytes") is float or raw.get("bytes") is int else -1
	part.sha256 = str(raw.get("sha256", ""))
	return part


func entry(name: String) -> Entry:
	for each: Entry in entries:
		if each.name == name:
			return each
	return null
