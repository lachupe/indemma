class_name OverlayCompiled
extends RefCounted


const PRODUCT: String = "overlay"
const MERGE_VERSION: int = 2
const MERGE_DATA: String = "res://data/props"
const MERGE_CODE: Array[String] = ["res://src/shared/map/overlay_compiled.gd", "res://src/shared/map/overlay_io.gd",
	"res://src/shared/map/map_overlay.gd", "res://src/shared/map/overlay_keys.gd", "res://src/shared/map/overlay_schema.gd",
	"res://src/shared/map/space_schema.gd", "res://src/shared/map/space_ids.gd", "res://src/shared/map/found_layer.gd",
	"res://src/shared/map/overlay_provenance.gd", "res://src/shared/map/room_key.gd", "res://src/shared/map/map_catalogue.gd",
	"res://src/shared/map/prop_names.gd", "res://src/shared/core/json_file.gd", "res://src/shared/core/load_product.gd"]
const RELEASE_FIELDS: Array[String] = ["version", "layers_named"]
const BOUND_GROUPS: Array[String] = ["rooms", "spaces"]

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

static func stamp(layers: Array[String]) -> Dictionary:
	var hashed: Array[String] = layers.duplicate()
	hashed.append(SpaceSchema.IDS)
	var made: Dictionary = release_stamp(layers)
	made["code"] = LoadProduct.code_key()
	made["files"] = LoadProduct.file_hashes(hashed)
	made["data"] = LoadProduct.folder_hashes(MERGE_DATA, ".json")
	return made

static func release_stamp(layers: Array[String]) -> Dictionary:
	var named: Array = []
	named.assign(layers)
	return {"version": MERGE_VERSION, "layers_named": named}

static func release_mode(layers: Array[String]) -> bool:
	return OS.has_feature("template") and not layers.is_empty() and not FileAccess.file_exists(layers[0])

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

static func binding_tag(table: Dictionary) -> String:
	return var_to_str(table).md5_text().left(16)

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
	if key.contains(RoomKey.LINEAGE_PREFIX):
		return 2
	return 1 if SpaceIds.stored_key(key) else 0

static func bound_id(group: String, key: String, catalogue: MapCatalogue) -> String:
	if group == "rooms":
		return str(OverlayKeys.room_binding(key, catalogue)[0])
	if group == "spaces":
		return SpaceIds.bound_space_id(key, catalogue)
	return key

static func note_unplaced(unplaced: Dictionary, path: String, candidate: Dictionary) -> void:
	var counts: Dictionary = {"mume": 0, "mm": 0, "old": 0, "spaces": 0, "keys": []}
	for key: Variant in candidate.get("rooms", {}):
		var text: String = str(key)
		var kind: String = "mume" if text.begins_with(RoomKey.SERVER_PREFIX) else "mm" if text.begins_with(RoomKey.LINEAGE_PREFIX) \
			else "old" if SpaceIds.stored_key(text) else ""
		if kind.is_empty():
			continue
		counts[kind] = int(counts[kind]) + 1
		(counts["keys"] as Array).append(text)
	for key: Variant in candidate.get("spaces", {}):
		var text: String = str(key)
		if text.contains(RoomKey.LINEAGE_PREFIX):
			counts["spaces"] = int(counts["spaces"]) + 1
			(counts["keys"] as Array).append(text)
	if not (counts["keys"] as Array).is_empty():
		unplaced[path.get_file()] = counts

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
		parts.append("%s: mume %d, mm %d, old %d, spaces %d" % [file, counts.get("mume", 0), counts.get("mm", 0), counts.get("old", 0), counts.get("spaces", 0)])
	return "%d keys not placed on this map (%s)" % [total, "; ".join(parts)]
