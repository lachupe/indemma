class_name AtomicFile
extends RefCounted


static func write_text(path: String, text: String) -> Error:
	var pending: String = "%s.%d.%d.tmp" % [path, OS.get_process_id(), Threads.current()]
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored: bool = file.store_string(text)
	file.flush()
	var result: Error = file.get_error()
	file.close()
	if result == OK and not stored:
		result = ERR_FILE_CANT_WRITE
	if result == OK and FileAccess.get_size(pending) != text.to_utf8_buffer().size():
		result = ERR_FILE_CANT_WRITE
	if result == OK:
		result = DirAccess.rename_absolute(pending, path)
	if result != OK:
		DirAccess.remove_absolute(pending)
	return result


static func open_part(part: String, from_start: bool = false) -> FileAccess:
	if from_start or not FileAccess.file_exists(part):
		return FileAccess.open(part, FileAccess.WRITE)
	var file := FileAccess.open(part, FileAccess.READ_WRITE)
	if file != null:
		file.seek_end()
	return file


static func cut_part(part: String, length: int) -> bool:
	var file := FileAccess.open(part, FileAccess.READ_WRITE)
	if file == null:
		return false
	var err: Error = file.resize(maxi(0, length))
	file.close()
	return err == OK
