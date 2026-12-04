class_name LoadProduct
extends RefCounted

# A load product (PERF.51): something every Godot that loads the world would otherwise work out again from the same
# files -- the overlay's 23 layers merged and their room keys translated (OverlayCompiled) is the first -- worked out
# once per change of its inputs and kept in Godot's own binary form (FileAccess.store_var / get_var: types kept, no
# parse). Each product names its inputs in a stamp, a Dictionary the product builds (stamp()): the sha256 of every
# input file, the map's hash, its code's version and digest. A reader asks read() with the stamp it would make now and
# gets the payload back only where a file of that stamp is there; on a miss the product works it out as before and
# write()s it. Nothing here knows what a product holds: the layout's spaces, ways, roads and water can be products too
# (docs/tasks/backlog/perf/PERF.51.md, handoff note).
#
# Where: CACHE_DIR/<product>/<key>.bin, the key a digest of the stamp, the file holding the stamp whole beside the
# payload (a key's collision or a file cut short is a miss, never a wrong answer). A release ships a product's file
# instead (shipped_path(): res://data/world/<product>.bin, the world pack's), checked only by the stamp's fields a
# release can make without the source files (release_fields).
#
# Threads: nothing here keeps state; a write goes beside the file and is renamed into place (AtomicFile.write_bytes()),
# so two Godots compiling the same product at once (parallel tests) leave one whole file. The file is what
# FileAccess.store_var() writes twice -- the header, then the payload -- so get_var() reads the header alone first.

## The file's own layout version: raised when what write() stores around the payload changes.
const FORMAT: int = 1
## Where the products are kept between runs: one folder per product.
const CACHE_DIR: String = "user://cache/products"
## How many files a product keeps per map (the stamp's "map"), and in all, the least lately written going first: a test's
## made-up map keeps its own, so the real map's file is not pushed out by a hundred tests on small maps.
const KEEP_PER_MAP: int = 4
const KEEP_TOTAL: int = 8

static func folder(product: String) -> String:
	return CACHE_DIR.path_join(product)

## The file a product of `stamp` is kept in.
static func path_of(product: String, stamp: Dictionary) -> String:
	return folder(product).path_join("%s.bin" % key_of(stamp))

## The stamp's digest: the file name. var_to_str keeps the stamp's order, which its product builds the same each time. A
## stamp holds plain values and untyped containers only, so that it reads back from the file as it was written.
static func key_of(stamp: Dictionary) -> String:
	return var_to_str(stamp).sha256_text().left(32)

## The sha256 of each file, in order, as [path, sha256] pairs; "" for a file that is not there.
static func file_hashes(paths: Array[String]) -> Array:
	var result: Array = []
	for path: String in paths:
		result.append([path, FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""])
	return result

## The digest of a product's code: the md5 of each script's bytes, in order ("missing" for one not readable, as in an
## export, where scripts are tokenized: a release reads the shipped file and does not ask this). A code edit is a new
## stamp, so a cache made by other code is never read; a comment's edit costs one compile.
static func code_digest(scripts: Array[String]) -> String:
	var parts: PackedStringArray = []
	for path: String in scripts:
		parts.append(FileAccess.get_md5(path) if FileAccess.file_exists(path) else "missing")
	return "|".join(parts).md5_text()

## The payload kept for `stamp`, or null where there is none, it cannot be read, or it was made for another stamp.
static func read(product: String, stamp: Dictionary) -> Variant:
	return read_file(path_of(product, stamp), product, stamp, [])

## A file's payload where its header is this FORMAT, `product`, and its stamp `stamp` -- whole, or only the fields
## `fields` where given (a release's check) -- else null.
static func read_file(path: String, product: String, stamp: Dictionary, fields: Array[String]) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var header: Variant = file.get_var()
	if not header is Dictionary or int((header as Dictionary).get("format", -1)) != FORMAT \
			or str((header as Dictionary).get("product", "")) != product or not (header as Dictionary).get("stamp") is Dictionary:
		file.close()
		return null
	var kept: Dictionary = header["stamp"]
	if fields.is_empty():
		if var_to_str(kept) != var_to_str(stamp):
			file.close()
			return null
	else:
		for field: String in fields:
			if var_to_str(kept.get(field)) != var_to_str(stamp.get(field)):
				file.close()
				return null
	var payload: Variant = file.get_var()
	var whole: bool = file.get_error() == OK
	file.close()
	return payload if whole else null

## The stamp a file was made with ({} where it is not a product's file): what a release's check and the tools report.
static func stamp_of(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var header: Variant = file.get_var()
	file.close()
	return (header as Dictionary).get("stamp", {}) if header is Dictionary and (header as Dictionary).get("stamp") is Dictionary else {}

## Keeps `payload` for `stamp`, then drops the least lately written files past KEEP_PER_MAP of its map and KEEP_TOTAL.
static func write(product: String, stamp: Dictionary, payload: Variant) -> Error:
	DirAccess.make_dir_recursive_absolute(folder(product))
	var result: Error = write_file(path_of(product, stamp), product, stamp, payload)
	if result == OK:
		prune(product, stamp)
	return result

## Writes a product's file at `path` (the cache's, or a release's shipped one), as store_var() would: each value its
## length (32 bits) and var_to_bytes(); beside it first, renamed into place.
static func write_file(path: String, product: String, stamp: Dictionary, payload: Variant) -> Error:
	var bytes := PackedByteArray()
	for value: Variant in [{"format": FORMAT, "product": product, "stamp": stamp}, payload]:
		var encoded: PackedByteArray = var_to_bytes(value)
		var length := PackedByteArray()
		length.resize(4)
		length.encode_u32(0, encoded.size())
		bytes.append_array(length)
		bytes.append_array(encoded)
	return AtomicFile.write_bytes(path, bytes)

static func prune(product: String, stamp: Dictionary) -> void:
	var dir: String = folder(product)
	var own: String = path_of(product, stamp).get_file()
	var map: String = str(stamp.get("map", ""))
	var files: Array[String] = []
	var used: Dictionary[String, int] = {}
	var maps: Dictionary[String, String] = {}
	for name: String in DirAccess.get_files_at(dir):
		if not name.ends_with(".bin"):
			continue
		files.append(name)
		used[name] = FileAccess.get_modified_time(dir.path_join(name))
		maps[name] = str(stamp_of(dir.path_join(name)).get("map", "")) if name != own else map
	# Oldest first, this run's own last; ties by name, so every run drops the same one.
	files.sort_custom(func(a: String, b: String) -> bool:
		if (a == own) != (b == own):
			return b == own
		return used[a] < used[b] if used[a] != used[b] else a < b)
	var of_map: Array[String] = []
	of_map.assign(files.filter(func(name: String) -> bool: return maps[name] == map))
	var gone: Array[String] = []
	gone.append_array(of_map.slice(0, maxi(0, of_map.size() - KEEP_PER_MAP)))
	var left: Array[String] = []
	left.assign(files.filter(func(name: String) -> bool: return not gone.has(name)))
	gone.append_array(left.slice(0, maxi(0, left.size() - KEEP_TOTAL)))
	for name: String in gone:
		DirAccess.remove_absolute(dir.path_join(name))

## Where a release carries a product's file (the world pack owns data/world/**): read in place of the cache where the
## product's source files are not shipped.
static func shipped_path(product: String) -> String:
	return "res://data/world/%s.bin" % product
