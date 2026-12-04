class_name OverlayCompiled
extends RefCounted

# The shipped overlay compiled once (PERF.51; facts.json "overlay.merged"): the layers of MapOverlay.DEFAULTS read,
# checked, their room keys translated to one map's ids and merged field by field -- what OverlayIO.load_files() does --
# kept as one load product (LoadProduct) per map and per stack of layers, so the next Godot that loads the same layers
# against the same map reads one binary file instead of 27 MB of JSON and 6.7 s of work.
#
# The one merge stays OverlayIO.merge_layer(): the compile runs it over the shipped layers and keeps what it left; a
# load on a hit takes that and runs it over the rest (a user's own file, the edited layer). There is no second merge.
#
# The stamp (stamp()): MERGE_VERSION, the digest of the merge code (MERGE_SCRIPTS), the sha256 of every layer and of
# the rekey's table (SpaceSchema.IDS), the map's sha256 (MapCatalogue.source_hash) and its room count. Any writer of a
# layer -- the editor's save (OverlayIO.save_file()), a bake tool (bake/overlay_layer.py write_layer()), a git checkout
# -- changes a hash, so the next load compiles again: nothing has to invalidate it by hand.
#
# What is cached: the merged layers (one copy; the load takes a second for `base`), the found layer bound, the files
# loaded, the warnings their reading gave, the provenance noted (FEAT.26), and the keys each layer could not place on
# this map (unplaced()). Not cached: the found layer's placement answers (FoundLayer.read_land(): the bake folder's,
# read at each load) and OverlayKeys.revalidate()'s warnings (made at each load from the merged rooms).
#
# A release (release_mode()) does not ship the layers: it reads LoadProduct.shipped_path("overlay"), checked by
# RELEASE_FIELDS only, and refuses to load without it (TODO PERF.51 Slice: the release build writes it and drops
# data/overlays/** from the world pack).

## The product's name: its cache folder and its shipped file.
const PRODUCT: String = "overlay"
## Raised by hand when what the compile keeps changes shape (the payload's fields), or the merge's answer changes in a
## way MERGE_SCRIPTS' digest would not show (a value read from elsewhere).
const MERGE_VERSION: int = 1
## The scripts whose code decides what a merged overlay holds: their bytes' digest is part of the stamp.
const MERGE_SCRIPTS: Array[String] = ["res://src/shared/map/overlay_compiled.gd", "res://src/shared/map/overlay_io.gd",
	"res://src/shared/map/map_overlay.gd", "res://src/shared/map/overlay_keys.gd", "res://src/shared/map/overlay_schema.gd",
	"res://src/shared/map/space_schema.gd", "res://src/shared/map/space_ids.gd", "res://src/shared/map/found_layer.gd",
	"res://src/shared/map/overlay_provenance.gd", "res://src/shared/map/room_key.gd", "res://src/shared/core/json_file.gd",
	"res://src/shared/core/load_product.gd"]
## The stamp's fields a release checks its shipped file by: what it can make without the layers and the scripts.
const RELEASE_FIELDS: Array[String] = ["version", "layers_named", "map", "rooms"]

## How many of `paths` (from the first) the compile covers: the leading ones that are shipped layers (MapOverlay.DEFAULTS),
## never the edited file (the last, where `last_is_edited`), and only where the stack is the shipped one whole -- every
## layer of DEFAULTS but one at most (the edited one, OverlayIO.stack()) -- so a test's few layers are merged as they
## are and keep no file. 0 where nothing is compiled: no catalogue or one not read from a file, or a test's own rekey
## table (MapOverlay.space_ids).
static func covered(paths: Array[String], last_is_edited: bool, catalogue: MapCatalogue, overlay: MapOverlay) -> int:
	if catalogue == null or catalogue.source_hash.is_empty() or overlay.space_ids != null:
		return 0
	var limit: int = paths.size() - 1 if last_is_edited else paths.size()
	var count: int = 0
	while count < limit and paths[count] in MapOverlay.DEFAULTS:
		count += 1
	return count if count >= MapOverlay.DEFAULTS.size() - 1 else 0

## The stamp of `layers` merged against `catalogue`. Hashes the layers (about 27 MB: tens of ms, native).
static func stamp(layers: Array[String], catalogue: MapCatalogue) -> Dictionary:
	var hashed: Array[String] = layers.duplicate()
	hashed.append(SpaceSchema.IDS)
	var made: Dictionary = release_stamp(layers, catalogue)
	made["code"] = LoadProduct.code_digest(MERGE_SCRIPTS)
	made["files"] = LoadProduct.file_hashes(hashed)
	return made

## The stamp's RELEASE_FIELDS: what a release checks its shipped file by. Untyped values (LoadProduct.key_of()).
static func release_stamp(layers: Array[String], catalogue: MapCatalogue) -> Dictionary:
	var named: Array = []
	named.assign(layers)
	return {"version": MERGE_VERSION, "layers_named": named, "map": catalogue.source_hash, "rooms": catalogue.rooms.size()}

## Whether this is a release that ships the compiled overlay instead of its layers: an export whose first layer is not there.
static func release_mode(layers: Array[String]) -> bool:
	return OS.has_feature("template") and not layers.is_empty() and not FileAccess.file_exists(layers[0])

## The compiled `layers` against `catalogue`: read where a file of this stamp is kept, else compiled by `merge` (a
## Callable of no arguments giving the payload: OverlayIO.compile_shipped(), merge_layer() over each layer) and kept.
## The payload {"merged", "found", "loaded", "warnings", "provenance_index", "provenance_paths", "unplaced"}; {} with
## overlay.error where the merge failed, or a release has no file it can read. Says how in overlay.compiled: "read",
## "made <n> ms", "shipped".
static func take(overlay: MapOverlay, layers: Array[String], catalogue: MapCatalogue, merge: Callable) -> Dictionary:
	if release_mode(layers):
		var shipped: Variant = LoadProduct.read_file(LoadProduct.shipped_path(PRODUCT), PRODUCT, release_stamp(layers, catalogue),
			RELEASE_FIELDS)
		if not shipped is Dictionary:
			overlay.error = "This release ships no compiled overlay for this map (%s; PERF.51)" % LoadProduct.shipped_path(PRODUCT)
			return {}
		overlay.compiled = "shipped"
		return shipped
	var wanted: Dictionary = stamp(layers, catalogue)
	var kept: Variant = LoadProduct.read(PRODUCT, wanted)
	if kept is Dictionary and (kept as Dictionary).get("merged") is Dictionary:
		overlay.compiled = "read"
		return kept
	var started: int = Time.get_ticks_msec()
	var payload: Dictionary = merge.call()
	if payload.is_empty():
		return {}
	var took: int = Time.get_ticks_msec() - started
	overlay.compiled = "made %d ms" % took
	var written: Error = LoadProduct.write(PRODUCT, wanted, payload)
	print("OverlayCompiled: %d layers merged against %s in %d ms%s; %s" % [layers.size(), catalogue.source_path.get_file(),
		took, "" if written == OK else " (not kept: error %d)" % written, unplaced_summary(payload.get("unplaced", {}))])
	return payload

## The keys a layer names that this map cannot place, by layer file: {file: {"mume": n, "fp": n, "local": n, "spaces": n,
## "keys": [..]}}. A `mume:` key the map lacks, an `fp:` or `local:` key that names no room here (a `local:<hash>:<id>`
## of another export stops applying after any map edit), and a space whose id still holds an `fp:` or `local:` key.
## Kept, never dropped (a map that has them reads them); counted so that the compile says so.
static func note_unplaced(unplaced: Dictionary, path: String, candidate: Dictionary) -> void:
	var counts: Dictionary = {"mume": 0, "fp": 0, "local": 0, "spaces": 0, "keys": []}
	for key: Variant in candidate.get("rooms", {}):
		var text: String = str(key)
		var kind: String = "mume" if text.begins_with(RoomKey.SERVER_PREFIX) else "fp" if text.begins_with(MapCatalogue.FINGERPRINT_PREFIX) \
			else "local" if text.begins_with(MapCatalogue.LOCAL_PREFIX) else ""
		if kind.is_empty():
			continue
		counts[kind] = int(counts[kind]) + 1
		(counts["keys"] as Array).append(text)
	for key: Variant in candidate.get("spaces", {}):
		var text: String = str(key)
		if text.contains(MapCatalogue.FINGERPRINT_PREFIX) or text.contains(MapCatalogue.LOCAL_PREFIX):
			counts["spaces"] = int(counts["spaces"]) + 1
			(counts["keys"] as Array).append(text)
	if not (counts["keys"] as Array).is_empty():
		unplaced[path.get_file()] = counts

## unplaced() as one line: the total, then each layer's counts.
static func unplaced_summary(unplaced: Dictionary) -> String:
	if unplaced.is_empty():
		return "every key placed"
	var total: int = 0
	var parts: PackedStringArray = []
	var files: Array = unplaced.keys()
	files.sort()
	for file: Variant in files:
		var counts: Dictionary = unplaced[file]
		total += (counts["keys"] as Array).size()
		parts.append("%s: mume %d, fp %d, local %d, spaces %d" % [file, counts["mume"], counts["fp"], counts["local"], counts["spaces"]])
	return "%d keys not placed on this map (%s)" % [total, "; ".join(parts)]
