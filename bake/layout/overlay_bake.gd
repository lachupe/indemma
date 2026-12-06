class_name OverlayBake
extends RefCounted


static func state_of(overlay: MapOverlay, catalogue: MapCatalogue) -> Dictionary:
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	var sources: Array = []
	sources.assign(overlay.sources)
	var warnings: Array = []
	warnings.assign(overlay.warnings)
	var paths: Array = []
	paths.assign(overlay.provenance_paths)
	return {"version": OverlayCompiled.VERSION, "room_ids": ids, "data": overlay.data, "sources": sources, "found": overlay.found,
		"unplaced": overlay.unplaced, "warnings": warnings,
		"provenance_index": overlay.provenance_index, "provenance_paths": paths}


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
	print("overlay: %d layers merged into %s; %s" % [overlay.sources.size(), path, OverlayCompiled.unplaced_summary(overlay.unplaced)])
	for line: String in unplaced_lines(overlay.unplaced):
		print("overlay: not placed: " + line)
	return ""
