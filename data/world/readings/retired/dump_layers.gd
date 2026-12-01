extends SceneTree

# One-off: pandora.json, readings_ways.json, pandora_surface.json read as a load reads them (schema 4), each kept
# apart and merged in DEFAULTS order, written as JSON to --out.

func _initialize() -> void:
	var out: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.substr(6)
	var overlay: MapOverlay = MapOverlay.new()
	var merged: Dictionary = OverlaySchema.empty()
	var layers: Dictionary = {}
	for path: String in [OverlaySchema.PANDORA_LAYER, OverlaySchema.READINGS_WAYS_LAYER, OverlaySchema.PANDORA_SURFACE_LAYER]:
		var candidate: Dictionary = OverlayIO.read_file(overlay, path)
		if candidate.is_empty():
			push_error(overlay.error)
			quit(1)
			return
		layers[path.get_file()] = {"rooms": candidate.get("rooms", {}), "spaces": candidate.get("spaces", {})}
		MapOverlay.layer(merged, candidate)
	for warning: String in overlay.warnings:
		print("warning: ", warning)
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"merged": {"rooms": merged["rooms"], "spaces": merged["spaces"]}, "layers": layers}, "\t", true))
	file.close()
	print("dumped ", (merged["rooms"] as Dictionary).size(), " rooms ", (merged["spaces"] as Dictionary).size(), " spaces")
	quit(0)
