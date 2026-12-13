class_name OverlayBake
extends RefCounted


static func state_of(overlay: MapOverlay, catalogue: MapCatalogue) -> Dictionary:
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	var sources: Array = []
	for path: String in overlay.sources:
		sources.append(stable_path(path))
	var warnings: Array = []
	warnings.assign(overlay.warnings)
	var paths: Array = []
	for path: String in overlay.provenance_paths:
		paths.append(stable_path(path))
	return {"version": OverlayCompiled.VERSION, "room_ids": ids, "data": overlay.data, "sources": sources, "found": overlay.found, "found_land": overlay.found_land,
		"unplaced": overlay.unplaced, "warnings": warnings,
		"provenance_index": overlay.provenance_index, "provenance_paths": paths}


static func stable_path(path: String) -> String:
	var props: String = BakeFolder.props()
	if not props.is_empty() and path == props:
		return "res://data/overlays/" + OverlaySchema.PROPS_FILE
	return path


static func unplaced_lines(unplaced: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	var files: Array = unplaced.keys()
	files.sort()
	for file: Variant in files:
		for key: Variant in (unplaced[file] as Dictionary).get("keys", []):
			lines.append("%s: %s" % [file, key])
	return lines


static func write(overlay: MapOverlay, catalogue: MapCatalogue, folder: String) -> String:
	var path: String = OverlayCompiled.path_in(folder)
	var file := FileAccess.open_compressed(path + ".part", FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	if file == null:
		return "Could not write %s (%s)" % [path, error_string(FileAccess.get_open_error())]
	file.store_var(state_of(overlay, catalogue), false)
	file.close()
	if DirAccess.rename_absolute(path + ".part", path) != OK:
		return "Could not move %s.part to %s" % [path, path]
	print("overlay: %d layers merged into %s; %s" % [overlay.sources.size(), path, unplaced_summary(overlay.unplaced)])
	for line: String in unplaced_lines(overlay.unplaced):
		print("overlay: not placed: " + line)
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
