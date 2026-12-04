class_name OverlayCompiled
extends RefCounted

# The shipped overlay compiled once (PERF.51; facts.json "overlay.merged"): the layers of MapOverlay.DEFAULTS read,
# checked, their keys bound to a map's ids and merged field by field -- what OverlayIO.load_files() does -- kept as one
# load product (LoadProduct), so the next Godot that loads the same layers reads one binary file instead of 27 MB of
# JSON and 6.7 s of work.
#
# The one merge stays OverlayIO.merge_layer(): the compile runs it over the shipped layers (OverlayIO.merge_fresh()) and
# keeps what it left (pack()); a load takes that (OverlayIO.MergeState.take(), unpack()) and runs merge_layer() over the
# rest (a user's own file, the edited layer). There is no second merge.
#
# Never the map's hash (the user, 2026-12-05: "We should never reference the map hash"). The stamp (stamp()) is what
# the merge was made from: MERGE_VERSION, the code key (LoadProduct.code_key(): all of src/, so MapCatalogue's
# fingerprints and every class the checks call are in it), the sha256 of every layer, of the rekey's table
# (SpaceSchema.IDS) and of the data the checks read (MERGE_DATA). What the merge holds for a map is its binding: every key
# the layers name, each with what the map made of it (OverlayKeys' tables: a room's key to [map id, server id], a room
# key inside a space's entry, a space's id or a frame, a found layer's room). It is kept in the file's header, and a map
# reads the file only where every key binds the same there (holds()): a room moved or an edit elsewhere in the map
# leaves the binding as it was; a key that resolves otherwise is a new compile. A tool or a bake step has no code key
# and merges fresh: a bake's inputs stay bake/stale.py's and its manifest's.
#
# The payload (pack(); storage/coordinator/PERF51-HANDOFF.md, "The compiled overlay's shape", for the per-room store
# that will take it over): groups of entries, a room's under its stable key (the key the layers name it by, mume: before
# fp: before local: before a map id) and a space's under its id as written, each {"entry": the merged entry, "layers":
# the indices into "loaded" of the layers that named it}; the found layer bound; the files, the reading's warnings, the
# keys each layer could not place. The entries hold map ids inside (a space's members, a frame), as a load has them:
# the binding in the header is what makes them true for a map.
#
# A release (release_mode()) does not ship the layers: it reads LoadProduct.shipped_path("overlay"), checked by
# RELEASE_FIELDS; where its binding does not hold on the map it is loaded on, the keys that resolve otherwise are listed
# among the overlay's warnings and the load goes on, each room and space bound again by its stable key.

## The product's name: its cache folder and its shipped file.
const PRODUCT: String = "overlay"
## The payload's shape (pack()), in the header beside the binding: raised when the payload's fields or the entries' form
## change.
const MERGE_VERSION: int = 2
## The data the merge's checks read as they work (OverlaySchema: the prop kinds and pieces, RoomProps.kinds()): every
## .json in it is part of the stamp, as the layers are.
const MERGE_DATA: String = "res://data/props"
## The scripts the merge runs, for tools/pick_tests.py alone: an edit of one makes tests/overlay_compiled_smoke.gd a
## required test, not a suggested one. The stamp does not read this list: its code is the whole of src/ (LoadProduct.code_key()).
const MERGE_CODE: Array[String] = ["res://src/shared/map/overlay_compiled.gd", "res://src/shared/map/overlay_io.gd",
	"res://src/shared/map/map_overlay.gd", "res://src/shared/map/overlay_keys.gd", "res://src/shared/map/overlay_schema.gd",
	"res://src/shared/map/space_schema.gd", "res://src/shared/map/space_ids.gd", "res://src/shared/map/found_layer.gd",
	"res://src/shared/map/overlay_provenance.gd", "res://src/shared/map/room_key.gd", "res://src/shared/map/map_catalogue.gd",
	"res://src/shared/map/room_props.gd", "res://src/shared/core/json_file.gd", "res://src/shared/core/load_product.gd"]
## The stamp's fields a release checks its shipped file by: what it can make without the layers and the scripts.
const RELEASE_FIELDS: Array[String] = ["version", "layers_named"]
## The groups whose entries are keyed by a room or a space (bound again at a load), the others by a name.
const BOUND_GROUPS: Array[String] = ["rooms", "spaces"]

## How many of `paths` (from the first) the compile covers: the leading ones that are shipped layers (MapOverlay.DEFAULTS),
## never the edited file (the last, where `last_is_edited`), and only where the stack is the shipped one whole -- every
## layer of DEFAULTS but one at most (the edited one, OverlayIO.stack()) -- so a test's few layers are merged as they
## are and keep no file. 0 where nothing is compiled: no catalogue or one not read from a file (a test's made-up map), a
## test's own rekey table (MapOverlay.space_ids), or no code key (LoadProduct.code_key(): a tool or a bake step merges
## fresh), unless this is a release that ships the compiled overlay instead of its layers (release_mode()).
static func covered(paths: Array[String], last_is_edited: bool, catalogue: MapCatalogue, overlay: MapOverlay) -> int:
	if catalogue == null or catalogue.source_path.is_empty() or overlay.space_ids != null:
		return 0
	var limit: int = paths.size() - 1 if last_is_edited else paths.size()
	var count: int = 0
	while count < limit and paths[count] in MapOverlay.DEFAULTS:
		count += 1
	if count < MapOverlay.DEFAULTS.size() - 1:
		return 0
	if release_mode(paths.slice(0, count)):
		return count
	return count if not LoadProduct.code_key().is_empty() else 0

## The stamp of `layers` merged: what they were made from, never the map. Hashes the layers (about 27 MB: tens of ms, native).
static func stamp(layers: Array[String]) -> Dictionary:
	var hashed: Array[String] = layers.duplicate()
	hashed.append(SpaceSchema.IDS)
	var made: Dictionary = release_stamp(layers)
	made["code"] = LoadProduct.code_key()
	made["files"] = LoadProduct.file_hashes(hashed)
	made["data"] = LoadProduct.folder_hashes(MERGE_DATA, ".json")
	return made

## The stamp's RELEASE_FIELDS. Untyped values (LoadProduct.key_of()).
static func release_stamp(layers: Array[String]) -> Dictionary:
	var named: Array = []
	named.assign(layers)
	return {"version": MERGE_VERSION, "layers_named": named}

## Whether this is a release that ships the compiled overlay instead of its layers: an export whose first layer is not there.
static func release_mode(layers: Array[String]) -> bool:
	return OS.has_feature("template") and not layers.is_empty() and not FileAccess.file_exists(layers[0])

## The keys of a binding table (OverlayKeys' kinds -> key -> what it was bound to) that `catalogue` binds otherwise, as
## "kind key: was -> now"; empty where the table holds for this map.
static func holds(table: Dictionary, catalogue: MapCatalogue, most: int = 1) -> PackedStringArray:
	var changed: PackedStringArray = []
	for kind: Variant in table:
		var section: Dictionary = table[kind]
		for key: Variant in section:
			var now: Variant = OverlayKeys.resolve(str(kind), str(key), catalogue)
			if var_to_str(now) != var_to_str(section[key]):
				changed.append("%s %s: %s -> %s" % [kind, key, var_to_str(section[key]), var_to_str(now)])
				if changed.size() >= most:
					return changed
	return changed

## A binding table's digest: the tag a file of it is named by (LoadProduct.path_of()).
static func binding_tag(table: Dictionary) -> String:
	return var_to_str(table).md5_text().left(16)

## The compiled `layers` for `catalogue`: read where a file of this stamp whose binding holds here is kept, else merged by
## `fresh` (OverlayIO.merge_fresh(), bound: a Callable of no arguments giving an OverlayIO.MergeState with its binding
## table, or null) and kept. The payload (pack()); {} with overlay.error where the merge failed, or a release has no file
## it can read. Says how in overlay.compiled: "read", "made <n> ms", "shipped" (", rebound <n>" where its binding does
## not hold here).
static func take(overlay: MapOverlay, layers: Array[String], catalogue: MapCatalogue, fresh: Callable) -> Dictionary:
	if release_mode(layers):
		var path: String = LoadProduct.shipped_path(PRODUCT)
		var shipped: Variant = LoadProduct.read_file(path, PRODUCT, release_stamp(layers), RELEASE_FIELDS, Callable())
		if not shipped is Dictionary:
			overlay.error = "This release ships no compiled overlay it can read (%s; PERF.51)" % path
			return {}
		var held: Dictionary = LoadProduct.header_of(path).get("held", {})
		var changed: PackedStringArray = holds(held.get("binding", {}), catalogue, 1 << 30)
		overlay.compiled = "shipped" if changed.is_empty() else "shipped, rebound %d" % changed.size()
		if not changed.is_empty():
			(shipped as Dictionary)["warnings"] = (shipped as Dictionary).get("warnings", []) + ["The release's compiled overlay was made against another map: %d keys bind otherwise here (%s)" % [
				changed.size(), "; ".join(changed.slice(0, 20))]]
		return shipped
	var wanted: Dictionary = stamp(layers)
	var accept: Callable = func(header: Dictionary) -> bool:
		var held: Variant = header.get("held")
		return held is Dictionary and int((held as Dictionary).get("version", -1)) == MERGE_VERSION \
			and (held as Dictionary).get("binding") is Dictionary and holds((held as Dictionary)["binding"], catalogue).is_empty()
	var kept: Variant = LoadProduct.read(PRODUCT, wanted, accept)
	if kept is Dictionary and int((kept as Dictionary).get("version", -1)) == MERGE_VERSION:
		overlay.compiled = "read"
		return kept
	var started: int = Time.get_ticks_msec()
	var state: Variant = fresh.call()
	if state == null:
		return {}
	var table: Dictionary = state.table
	var payload: Dictionary = pack(state, overlay)
	var took: int = Time.get_ticks_msec() - started
	overlay.compiled = "made %d ms" % took
	var written: Error = LoadProduct.write(PRODUCT, wanted, binding_tag(table), {"version": MERGE_VERSION, "binding": table}, payload)
	print("OverlayCompiled: %d layers merged for %s in %d ms%s; %s" % [layers.size(), catalogue.source_path.get_file(),
		took, "" if written == OK else " (not kept: error %d)" % written, unplaced_summary(payload.get("unplaced", {}))])
	return payload

## What a fresh merge (OverlayIO.merge_fresh()'s state, and the overlay it noted its provenance and warnings in) is kept
## as: {"version", "top" (the merged file's other keys: schema, world), "terrain", "regions", "areas", "rooms",
## "spaces" (each {key: {"entry", "layers"}}, a room under its stable key, stable_keys()), "found", "loaded",
## "provenance_paths" (the layer noted at each index; "" for the found layer), "warnings", "unplaced"}.
static func pack(state: Variant, overlay: MapOverlay) -> Dictionary:
	var merged: Dictionary = state.merged
	var table: Dictionary = state.table
	var loaded: Array = []
	loaded.assign(state.loaded)
	var warnings: Array = []
	warnings.assign(overlay.warnings)
	var noted_paths: Array = []
	noted_paths.assign(overlay.provenance_paths)
	var payload: Dictionary = {"version": MERGE_VERSION, "top": {}, "found": state.found, "loaded": loaded,
		"provenance_paths": noted_paths, "warnings": warnings, "unplaced": state.unplaced}
	for key: Variant in merged:
		if not str(key) in OverlaySchema.GROUPS:
			payload["top"][key] = merged[key]
	var named: Dictionary = {"rooms": stable_keys(table.get(OverlayKeys.ROOM, {}), true),
		"spaces": stable_keys(table.get(OverlayKeys.SPACE, {}), false)}
	for group: String in OverlaySchema.GROUPS:
		var section: Dictionary = merged.get(group, {})
		var noted: Dictionary = overlay.provenance_index.get(group, {})
		var keys: Dictionary = named.get(group, {})
		var out: Dictionary = {}
		for id: Variant in section:
			out[keys.get(id, id)] = {"entry": section[id], "layers": noted.get(id, PackedInt32Array())}
		payload[group] = out
	return payload

## The key each bound id is kept under: of the keys the layers name it by, a `mume:` one first, then `fp:`, then
## `local:`, then a map id, the least of them where two are alike. `rooms`: the table is the rooms' ([map id, server id]
## values), else the spaces' (a bound id).
static func stable_keys(section: Dictionary, rooms: bool) -> Dictionary:
	var best: Dictionary = {}
	for key: Variant in section:
		var id: String = str((section[key] as Array)[0]) if rooms else str(section[key])
		var text: String = str(key)
		if not best.has(id) or _ranks_before(text, str(best[id])):
			best[id] = text
	return best

static func _ranks_before(a: String, b: String) -> bool:
	var rank_a: int = _rank(a)
	var rank_b: int = _rank(b)
	return rank_a > rank_b or (rank_a == rank_b and a < b)

static func _rank(key: String) -> int:
	if key.contains(RoomKey.SERVER_PREFIX):
		return 3
	if key.contains(MapCatalogue.FINGERPRINT_PREFIX):
		return 2
	if key.contains(MapCatalogue.LOCAL_PREFIX):
		return 1
	return 0

## The id a kept entry is under in a load on `catalogue`: a room's stable key bound as bind_rooms() binds it, a space's id
## as bind_spaces() does; another group's name as it is.
static func bound_id(group: String, key: String, catalogue: MapCatalogue) -> String:
	if group == "rooms":
		return str(OverlayKeys.room_binding(key, catalogue)[0])
	if group == "spaces":
		return SpaceIds.bound_space_id(key, catalogue)
	return key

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
