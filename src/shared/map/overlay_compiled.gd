class_name OverlayCompiled
extends RefCounted


const FILE: String = BakeFolder.OVERLAY
const VERSION: int = 4


static func path_in(folder: String) -> String:
	return folder.path_join(FILE)


static func read(folder: String) -> Dictionary:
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


static func malformed(state: Dictionary) -> String:
	if state.is_empty():
		return "no baked overlay (%s): run the bake" % FILE
	if int(state.get("version", -1)) != VERSION:
		return "the baked overlay (%s) is version %s, the game reads %d: run the bake" % [FILE, state.get("version"), VERSION]
	var ids: Variant = state.get("room_ids")
	if not ids is Array or (ids as Array).is_empty():
		return "the baked overlay (%s) names no rooms: run the bake" % FILE
	return ""


static func made_for(catalogue: MapCatalogue, state: Dictionary) -> bool:
	var ids: Array = state.get("room_ids", [])
	return not ids.is_empty() and _known(catalogue, ids) * 2 > ids.size()


static func _known(catalogue: MapCatalogue, ids: Array) -> int:
	return ids.filter(func(id: Variant) -> bool: return catalogue.room_table.has(str(id))).size()


static func fill(overlay: MapOverlay, catalogue: MapCatalogue, state: Dictionary) -> String:
	var bad: String = malformed(state)
	if not bad.is_empty():
		return bad
	if not made_for(catalogue, state):
		var ids: Array = state.get("room_ids", [])
		return "the baked overlay (%s) was not made for this map (%d of its %d rooms here): run the bake" % [FILE, _known(catalogue, ids), ids.size()]
	overlay.data = state.get("data", OverlaySchema.empty())
	overlay.base = overlay.data.duplicate(true)
	overlay.sources.assign(state.get("sources", []))
	overlay.found = state.get("found", {})
	overlay.found_land = state.get("found_land", {})
	overlay.unplaced = state.get("unplaced", {})
	overlay.warnings.assign(state.get("warnings", []))
	overlay.provenance_index = state.get("provenance_index", {})
	overlay.provenance_paths.assign(state.get("provenance_paths", []))
	overlay.compiled = "baked"
	overlay.bound_to = catalogue
	overlay.forget_resolved()
	return ""
