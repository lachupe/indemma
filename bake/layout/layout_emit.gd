class_name LayoutEmit
extends RefCounted


static func write(catalogue: MapCatalogue, path: String) -> String:
	var refused: Array[String] = []
	var state: Dictionary = BakedLayout.state_of(catalogue, refused)
	if not refused.is_empty():
		return BakedLayout.refused_state(refused)
	var file := FileAccess.open_compressed(path + ".part", FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	if file == null:
		return "Could not write %s (%s)" % [path, error_string(FileAccess.get_open_error())]
	file.store_var(state, false)
	file.close()
	if DirAccess.rename_absolute(path + ".part", path) != OK:
		return "Could not move %s.part to %s" % [path, path]
	return ""
