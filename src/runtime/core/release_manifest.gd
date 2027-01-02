class_name ReleaseManifest
extends RefCounted

# A release's packs/manifest.json (FEAT.418, ADR 0177): the one reader of its shape. tools/release writes it; PackLoader
# reads the install's and the update folder's. Each entry is one pack: its name, its opaque version, the file relative
# to the root that holds packs/ (the install folder, or user:// for updates), its format, its size and sha256, and for
# the code pack the formats it accepts per pack and the Godot version it was exported with. An entry of several files
# (the engine: the executable and its libraries) lists each file's size and sha256 in `parts`; an entry of one file is
# its own one part. A delta manifest (ADR 0193) names the base release it is laid over (`base`). Each entry keeps the
# object it was read from (`raw`), so the launcher writes an installed manifest without losing a field (FEAT.424). A
# field of the wrong type is a problem of the manifest (`problems`), never a script error. A file may also be listed as
# its download (FEAT.424 slice 4, tools/release/compress.py): `chunks`, standalone zstd frames of fixed pieces of its
# bytes, each with its own name, size and sha256 and the size it unpacks to (`raw_bytes`); the file's `bytes` and
# `sha256` stay the whole unpacked file's.

const PATH: String = "packs/manifest.json"
const SCHEMA: int = 1


## One zstd chunk of a file: its flat name in the source, its size and sha256, and the bytes it unpacks to.
class Chunk:
	extends RefCounted
	var file: String = ""
	var bytes: int = -1
	var sha256: String = ""
	var raw_bytes: int = -1


## One file of an entry: its path relative to the root, its size and sha256.
class Part:
	extends RefCounted
	var file: String = ""
	var bytes: int = -1
	var sha256: String = ""
	## The file's download as zstd chunks, in order; empty when it is fetched as it is.
	var chunks: Array[Chunk] = []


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
	var patch: Part = null
	## The entry's object as read.
	var raw: Dictionary = {}

	func accepts_format(pack: String, value: int) -> bool:
		return accepts.has(pack) and value in accepts[pack]


var release: String = ""
var platform: String = ""
var platforms: PackedStringArray = []
## A delta's base release; in an installed manifest the base it was installed from.
var base: String = ""
## An installed manifest's: the release the player went back from (the launcher's Go back), not installed again until
## another release is published (FEAT.424 slice 3); "" otherwise.
var held: String = ""
## "base" or "delta" (signed with the manifest: a base never stands in for a delta or the other way); "" in an older
## manifest or an installed one.
var kind: String = ""
## The release's serial: a whole number that only grows from one published release to the next, signed with the
## manifest (tools/release/packer.py, merge.py). 0 when the manifest predates it.
var serial: int = 0
## An installed manifest's: the highest serial this install ever took. The launcher never installs a release below it,
## so an older signed release served again (a replay) is not installed (FEAT.424 rollback protection). Go back keeps it.
var newest: int = 0
## The release's "What's new" text for players (simple markdown, written once by a person: tools/release/notes.py);
## signed with the manifest. "" when the release has none.
var notes: String = ""
var entries: Array[Entry] = []
var problems: PackedStringArray = []


static func read(root: String) -> ReleaseManifest:
	var path: String = root.path_join(PATH)
	if not FileAccess.file_exists(path):
		return null
	return parse_bytes(FileAccess.get_file_as_bytes(path), path)


static func parse_bytes(bytes: PackedByteArray, where: String = "manifest") -> ReleaseManifest:
	if not _utf8_valid(bytes):
		var manifest := ReleaseManifest.new()
		manifest.problems.append("%s: not valid UTF-8" % where)
		return manifest
	return parse(bytes.get_string_from_utf8(), where)


static func _utf8_valid(bytes: PackedByteArray) -> bool:
	var at: int = 0
	var size: int = bytes.size()
	while at < size:
		var lead: int = bytes[at]
		if lead == 0:
			return false
		if lead < 0x80:
			at += 1
			continue
		var more: int = 0
		var low: int = 0x80
		var high: int = 0xBF
		if lead >= 0xC2 and lead <= 0xDF:
			more = 1
		elif lead >= 0xE0 and lead <= 0xEF:
			more = 2
			low = 0xA0 if lead == 0xE0 else 0x80
			high = 0x9F if lead == 0xED else 0xBF
		elif lead >= 0xF0 and lead <= 0xF4:
			more = 3
			low = 0x90 if lead == 0xF0 else 0x80
			high = 0x8F if lead == 0xF4 else 0xBF
		else:
			return false
		if at + more >= size:
			return false
		for step: int in range(1, more + 1):
			var next: int = bytes[at + step]
			if step == 1 and (next < low or next > high):
				return false
			if step > 1 and (next < 0x80 or next > 0xBF):
				return false
		at += more + 1
	return true


static func parse(text: String, where: String = "manifest") -> ReleaseManifest:
	var manifest := ReleaseManifest.new()
	# A JSON instance (ADR 0223): a manifest from the network that does not parse is a problem named here, never an
	# engine error (JSON.parse_string() prints one).
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(text) == OK else null
	if not parsed is Dictionary:
		manifest.problems.append("%s: not a JSON object" % where)
		return manifest
	var data: Dictionary = parsed
	if TypedRead.int_val(data.get("schema", 0)) != SCHEMA:
		manifest.problems.append("%s: schema %s, this game reads %d" % [where, str(data.get("schema")), SCHEMA])
		return manifest
	manifest.release = str(data.get("release", ""))
	manifest.platform = str(data.get("platform", ""))
	var served: Variant = data.get("platforms", [])
	if not served is Array:
		manifest.problems.append("%s: platforms is not a list" % where)
		return manifest
	var served_list: Array = served
	for item: Variant in served_list:
		if not item is String:
			manifest.problems.append("%s: a platform is not a string" % where)
			return manifest
		manifest.platforms.append(str(item))
	manifest.base = str(data.get("base", ""))
	manifest.held = str(data.get("held", ""))
	manifest.kind = str(data.get("kind", ""))
	manifest.serial = _whole(data.get("serial", 0))
	manifest.newest = _whole(data.get("newest", 0))
	manifest.notes = str(data.get("notes", ""))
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
			if raw.has("patch"):
				var patch_raw: Dictionary = raw["patch"] if raw["patch"] is Dictionary else {}
				entry.patch = _part(patch_raw)
		manifest.entries.append(entry)
	return manifest


static func _part(raw: Dictionary) -> Part:
	var part := Part.new()
	part.file = str(raw.get("file", ""))
	part.bytes = TypedRead.int_val(raw.get("bytes", -1)) if raw.get("bytes") is float or raw.get("bytes") is int else -1
	part.sha256 = str(raw.get("sha256", ""))
	var listed: Variant = raw.get("chunks")
	if listed is Array:
		var chunk_list: Array = listed
		for item: Variant in chunk_list:
			var chunk := Chunk.new()
			if item is Dictionary:
				var chunk_raw: Dictionary = item
				chunk.file = str(chunk_raw.get("file", ""))
				chunk.bytes = _count(chunk_raw.get("bytes"))
				chunk.sha256 = str(chunk_raw.get("sha256", ""))
				chunk.raw_bytes = _count(chunk_raw.get("raw_bytes"))
			part.chunks.append(chunk)  # a malformed one stays, without sums: LauncherPlan refuses the entry
	return part


static func _count(value: Variant) -> int:
	return TypedRead.int_val(value) if value is float or value is int else -1


func entry(name: String) -> Entry:
	for each: Entry in entries:
		if each.name == name:
			return each
	return null


static func _whole(value: Variant) -> int:
	return TypedRead.int_val(value) if value is float or value is int else 0
