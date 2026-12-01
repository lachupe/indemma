class_name AtomicFile
extends RefCounted

# Files written so that a failed write never truncates what was there. A leaf with no imports and
# no state: the saves call it from worker threads (JsonStore.save_in_background, ProfileKnowledge's
# background save, MobDatabase), so it keeps no shared state and touches no Node or scene.

## Writes `text` beside `path` first and renames it into place, so that a failed write cannot
## truncate what was there: nothing is moved unless the write went through. The one writer for
## the files kept this way -- the overlay, the editor's recovery copy and the mob database.
static func write_text(path: String, text: String) -> Error:
	var pending: String = path + ".tmp"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	var result: Error = file.get_error()
	file.close()
	if result != OK:
		return result
	return DirAccess.rename_absolute(pending, path)


## Opens a download's `.part` file to add to it: at its end, or emptied first when `from_start` (FEAT.424, the launcher).
## The part is never the file in use: the caller checks it whole and renames it into place, as write_text() does.
## Null when it cannot be opened.
static func open_part(part: String, from_start: bool = false) -> FileAccess:
	if from_start or not FileAccess.file_exists(part):
		return FileAccess.open(part, FileAccess.WRITE)
	var file := FileAccess.open(part, FileAccess.READ_WRITE)
	if file != null:
		file.seek_end()
	return file
