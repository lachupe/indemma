extends RefCounted

static func made(box: Rect2, rock: PackedByteArray) -> Dictionary:
	var clear := PackedByteArray()
	clear.resize(roundi(box.size.x) * roundi(box.size.y))
	clear.fill(0)
	return {"format": LandInputsFile.FORMAT, "version": LandInputsFile.VERSION, "box": box, "palette": {}, "plate_cuts": [], "held_rooms": {},
		"country": clear, "rock": rock, "owned": clear.duplicate()}

static func write(folder: String, value: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open_compressed(folder.path_join(LandInputsFile.FILE), FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	file.store_var(value)
	file.close()
