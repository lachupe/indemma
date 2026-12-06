class_name OverlayCompiled
extends RefCounted


const FILE: String = "overlay.var"
const VERSION: int = 3


static func path_in(folder: String = "") -> String:
	return (folder if not folder.is_empty() else BakeFolder.folder()).path_join(FILE)


static func read(folder: String = "") -> Dictionary:
	var path: String = path_in(folder)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE)
	if file == null:
		push_error("OverlayCompiled: %s does not open (%s)" % [path, error_string(FileAccess.get_open_error())])
		return {}
	var value: Variant = file.get_var()
	if file.get_error() != OK or not value is Dictionary:
		push_error("OverlayCompiled: %s does not read" % path)
		return {}
	return value


static func fill(overlay: MapOverlay, catalogue: MapCatalogue, state: Dictionary, folder: String = "") -> String:
	if state.is_empty():
		return "no baked overlay (%s): run the bake" % FILE
	if int(state.get("version", -1)) != VERSION:
		return "the baked overlay (%s) is version %s, the game reads %d: run the bake" % [FILE, state.get("version"), VERSION]
	var ids: Array = state.get("room_ids", [])
	var known: int = ids.filter(func(id: Variant) -> bool: return catalogue.rooms.has(str(id))).size()
	if ids.is_empty() or known * 2 <= ids.size():
		return "the baked overlay (%s) was not made for this map (%d of its %d rooms here): run the bake" % [FILE, known, ids.size()]
	overlay.data = state.get("data", OverlaySchema.empty())
	overlay.base = overlay.data.duplicate(true)
	overlay.sources.assign(state.get("sources", []))
	overlay.found = state.get("found", {})
	overlay.found_land = FoundLayer.read_land(catalogue, folder) if not overlay.found.is_empty() else {}
	overlay.unplaced = state.get("unplaced", {})
	overlay.warnings.assign(state.get("warnings", []))
	overlay.provenance_index = state.get("provenance_index", {})
	overlay.provenance_paths.assign(state.get("provenance_paths", []))
	overlay.compiled = "baked"
	overlay.bound_to = catalogue
	overlay.forget_resolved()
	return ""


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
