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
	var file: CompressedFile = CompressedFile.read(path)
	if not file.error.is_empty() or not file.value is Dictionary:
		push_error("OverlayCompiled: %s %s" % [path, file.error if not file.error.is_empty() else "holds no overlay"])
		return {}
	return file.value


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
	trial_lanterns(overlay.data, catalogue)
	overlay.base = overlay.data.duplicate(true)
	overlay.sources.assign(state.get("sources", []))
	overlay.found = state.get("found", {})
	overlay.unplaced = state.get("unplaced", {})
	overlay.warnings.assign(state.get("warnings", []))
	overlay.provenance_index = state.get("provenance_index", {})
	overlay.provenance_paths.assign(state.get("provenance_paths", []))
	overlay.compiled = "baked"
	overlay.bound_to = catalogue
	overlay.forget_resolved()
	return ""


static func trial_lanterns(data: Dictionary, catalogue: MapCatalogue) -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/readings.json"))["rooms"]
	var moved: int = 0
	for key: String in source:
		var wanted: Array = (source[key].get("hand", []) as Array).filter(func(line: Dictionary) -> bool: return line.get("prop") == "wall_lantern")
		if wanted.is_empty():
			continue
		var rooms: Dictionary = data["rooms"]
		var id: String = key if rooms.has(key) else catalogue.room_table.by_server(key.trim_prefix("mume:"))
		if not rooms.has(id):
			print("TRIAL no room ", key, " ", id)
			continue
		var lines: Array = (rooms[id].get("hand", []) as Array).filter(func(line: Dictionary) -> bool: return line.get("prop") == "wall_lantern")
		for n: int in mini(lines.size(), wanted.size()):
			for part: String in ["along", "off", "up"]:
				lines[n][part] = wanted[n][part]
			moved += 1
	print("TRIAL lanterns moved ", moved)
