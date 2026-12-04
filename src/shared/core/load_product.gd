class_name LoadProduct
extends RefCounted

# A load product (PERF.51): something every Godot that loads the world would otherwise work out again from the same
# files -- the overlay's 23 layers merged and their room keys translated (OverlayCompiled) is the first -- worked out
# once per change of its inputs and kept in Godot's own binary form (FileAccess.store_var / get_var: types kept, no
# parse). Nothing here knows what a product holds: the layout's spaces, ways, roads and water can be products too
# (storage/coordinator/PERF51-HANDOFF.md, "Later products").
#
# A product names two things. Its stamp: what it was made from, never the map (the user, 2026-12-05: "We should never
# reference the map hash") -- the sha256 of every input file, its own version, and the code key (code_key(): the whole of
# src/; none, and then no file is read or kept). And, in the file's header beside the stamp, what the product holds for:
# for the overlay, the binding of every key its layers name to the map's ids, which a reader checks against its own
# map (`accept`). Files of one stamp may differ by that (a test's map and the real one): each is named
# CACHE_DIR/<product>/<stamp key>-<tag>.bin, the tag the product's (a digest of its binding), and a reader takes the
# first whose header it accepts. A key's collision or a file cut short is a miss, never a wrong answer.
#
# A release ships a product's file instead (shipped_path(): res://data/world/<product>.bin, the world pack's).
#
# Threads: nothing here keeps state; a write goes beside the file and is renamed into place (AtomicFile.write_bytes()),
# so two Godots compiling the same product at once (parallel tests) leave one whole file. The file is what
# FileAccess.store_var() writes twice -- the header, then the payload -- so get_var() reads the header alone first.

## The file's own layout version: raised when what write() stores around the payload changes.
const FORMAT: int = 2
## Where the products are kept between runs: one folder per product.
const CACHE_DIR: String = "user://cache/products"
## How many files a product keeps of one stamp (its tags: the maps it was read against), and in all; the least recently
## read or written goes first (touch()), so the real map's file, read by every load, outlives a test map's.
const KEEP_PER_STAMP: int = 4
const KEEP_TOTAL: int = 12

static func folder(product: String) -> String:
	return CACHE_DIR.path_join(product)

## The stamp's digest: the first part of a file's name. var_to_str keeps the stamp's order, which its product builds the
## same each time. A stamp holds plain values and untyped containers only, so that it reads back as it was written.
static func key_of(stamp: Dictionary) -> String:
	return var_to_str(stamp).sha256_text().left(32)

## The file a product of `stamp` and `tag` is kept in.
static func path_of(product: String, stamp: Dictionary, tag: String) -> String:
	return folder(product).path_join("%s-%s.bin" % [key_of(stamp), tag])

## The sha256 of each file, in order, as [path, sha256] pairs; "" for a file that is not there.
static func file_hashes(paths: Array[String]) -> Array:
	var result: Array = []
	for path: String in paths:
		result.append([path, FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""])
	return result

## The environment's word for the project's code: run.sh's hash of every script and shader under src/ for a test (TODO
## T.15, the space rules cache's bug: a key over a hand list of scripts let one worktree read what another's code made,
## since every worktree's tests share one user://).
const CODE_KEY_ENV: String = "INDEMMA_CODE_KEY"
## The folder whose scripts and shaders are the code of the game (run.sh hashes the same).
const CODE_ROOT: String = "res://src"
const CODE_SUFFIXES: Array[String] = [".gd", ".gdshader", ".gdshaderinc"]

## The code a product is stamped with: the whole of src/, never a hand list of scripts. A test's is run.sh's
## INDEMMA_CODE_KEY; the game's, run from a checkout, the md5 of every script and shader under src/ (source_digest(), about
## 100 ms). "" where no product is kept, and the product is worked out fresh: a tool or a bake step (a script run that
## run.sh gave no key: a bake's inputs are bake/stale.py's and its manifest's, never a cache outside them), and an export
## (its scripts are tokenized: a release reads its shipped file, shipped_path()).
static func code_key() -> String:
	var key: String = OS.get_environment(CODE_KEY_ENV)
	if key.length() == 12 and key.is_valid_hex_number():
		return "run:" + key
	if ScriptRun.active() or OS.has_feature("template"):
		return ""
	return "src:" + source_digest(CODE_ROOT)

## The md5 of every script and shader under `root`, by path in sorted order: each path and its file's md5.
static func source_digest(root: String) -> String:
	var files: PackedStringArray = []
	_code_files(root, files)
	files.sort()
	var parts: PackedStringArray = []
	for path: String in files:
		parts.append("%s %s" % [path, FileAccess.get_md5(path)])
	return "\n".join(parts).md5_text()

static func _code_files(folder: String, into: PackedStringArray) -> void:
	for name: String in DirAccess.get_files_at(folder):
		for suffix: String in CODE_SUFFIXES:
			if name.ends_with(suffix):
				into.append(folder.path_join(name))
				break
	for name: String in DirAccess.get_directories_at(folder):
		_code_files(folder.path_join(name), into)

## The sha256 of every file directly in `folder` whose name ends with `suffix`, by name: a folder of data the product's code
## reads as it works (a product's stamp names it).
static func folder_hashes(folder: String, suffix: String) -> Array:
	var names: PackedStringArray = []
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(suffix):
			names.append(name)
	names.sort()
	var paths: Array[String] = []
	for name: String in names:
		paths.append(folder.path_join(name))
	return file_hashes(paths)

## The payload of the first file kept for `stamp` whose header `accept` (a Callable taking the header, a Dictionary, giving
## a bool) takes; null where there is none. A file read is marked as used (touch()).
static func read(product: String, stamp: Dictionary, accept: Callable) -> Variant:
	var prefix: String = key_of(stamp) + "-"
	for name: String in DirAccess.get_files_at(folder(product)):
		if not name.begins_with(prefix) or not name.ends_with(".bin"):
			continue
		var path: String = folder(product).path_join(name)
		var payload: Variant = read_file(path, product, stamp, [], accept)
		if payload != null:
			AtomicFile.touch(path)
			return payload
	return null

## A file's payload where its header is this FORMAT and `product`, its stamp `stamp` -- whole, or only the fields
## `fields` where given (a release's check) -- and `accept` takes the header; else null.
static func read_file(path: String, product: String, stamp: Dictionary, fields: Array[String], accept: Callable) -> Variant:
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
	var same: bool = var_to_str(kept) == var_to_str(stamp)
	if not fields.is_empty():
		same = true
		for field: String in fields:
			if var_to_str(kept.get(field)) != var_to_str(stamp.get(field)):
				same = false
	if not same or (accept.is_valid() and not bool(accept.call(header))):
		file.close()
		return null
	var payload: Variant = file.get_var()
	var whole: bool = file.get_error() == OK
	file.close()
	return payload if whole else null

## The header a file was written with ({} where it is not a product's file).
static func header_of(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var header: Variant = file.get_var()
	file.close()
	return header if header is Dictionary else {}

## Keeps `payload` for `stamp` under `tag`, its header holding `held` beside the stamp (what the product holds for), then
## drops the least recently used files past KEEP_PER_STAMP of this stamp and KEEP_TOTAL.
static func write(product: String, stamp: Dictionary, tag: String, held: Dictionary, payload: Variant) -> Error:
	DirAccess.make_dir_recursive_absolute(folder(product))
	var path: String = path_of(product, stamp, tag)
	var result: Error = write_file(path, product, stamp, held, payload)
	if result == OK:
		prune(product, key_of(stamp), path.get_file())
	return result

## Writes a product's file at `path` (the cache's, or a release's shipped one), as store_var() would: each value its
## length (32 bits) and var_to_bytes(); the header {"format", "product", "stamp", "held"}, then the payload.
static func write_file(path: String, product: String, stamp: Dictionary, held: Dictionary, payload: Variant) -> Error:
	var bytes := PackedByteArray()
	for value: Variant in [{"format": FORMAT, "product": product, "stamp": stamp, "held": held}, payload]:
		var encoded: PackedByteArray = var_to_bytes(value)
		var length := PackedByteArray()
		length.resize(4)
		length.encode_u32(0, encoded.size())
		bytes.append_array(length)
		bytes.append_array(encoded)
	return AtomicFile.write_bytes(path, bytes)

## Takes a product's file away (a red contract test: the file it found wrong).
static func remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

static func prune(product: String, stamp_key: String, own: String) -> void:
	var dir: String = folder(product)
	var files: Array[String] = []
	var used: Dictionary[String, int] = {}
	for name: String in DirAccess.get_files_at(dir):
		if name.ends_with(".bin"):
			files.append(name)
			used[name] = FileAccess.get_modified_time(dir.path_join(name))
	# Oldest first, this run's own last; ties by name, so every run drops the same one.
	files.sort_custom(func(a: String, b: String) -> bool:
		if (a == own) != (b == own):
			return b == own
		return used[a] < used[b] if used[a] != used[b] else a < b)
	var of_stamp: Array[String] = []
	of_stamp.assign(files.filter(func(name: String) -> bool: return name.begins_with(stamp_key + "-")))
	var gone: Array[String] = []
	gone.append_array(of_stamp.slice(0, maxi(0, of_stamp.size() - KEEP_PER_STAMP)))
	var left: Array[String] = []
	left.assign(files.filter(func(name: String) -> bool: return not gone.has(name)))
	gone.append_array(left.slice(0, maxi(0, left.size() - KEEP_TOTAL)))
	for name: String in gone:
		DirAccess.remove_absolute(dir.path_join(name))

## Where a release carries a product's file (the world pack owns data/world/**): read in place of the cache where the
## product's source files are not shipped.
static func shipped_path(product: String) -> String:
	return "res://data/world/%s.bin" % product
