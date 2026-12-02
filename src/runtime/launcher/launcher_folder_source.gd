class_name LauncherFolderSource
extends LauncherSource

# A release in a local folder (FEAT.424): the files flat in `root`, as on the release page. For tests and offline
# installs. `stop_after` breaks each fetch after so many bytes, as a dropped connection would (tests only); what was
# copied stays in the part, and `resumed_from` records where each fetch started. A folder that does not exist cannot be
# read (FAILED, as an unreachable server); a file missing from a folder that exists is MISSING.

const CHUNK: int = 1 << 20

var root: String = ""
## Bytes after which a fetch breaks; -1 never.
var stop_after: int = -1
## Remote name to the part's length when its fetch started.
var resumed_from: Dictionary[String, int] = {}


func _init(folder: String) -> void:
	root = folder


func read(remote: String, cap: int = CAP) -> Reply:
	if not DirAccess.dir_exists_absolute(root):
		return Reply.of(Found.FAILED, PackedByteArray(), "no folder " + root)
	var path: String = root.path_join(remote)
	if not FileAccess.file_exists(path):
		return Reply.of(Found.MISSING)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return Reply.of(Found.FAILED, PackedByteArray(), error_string(FileAccess.get_open_error()))
	if file.get_length() > cap:
		return Reply.of(Found.FAILED, PackedByteArray(), "%s is over %d bytes" % [remote, cap])
	return Reply.of(Found.THERE, file.get_buffer(file.get_length()))


func fetch(remote: String, part: String) -> Error:
	var source: FileAccess = FileAccess.open(root.path_join(remote), FileAccess.READ)
	if source == null:
		return ERR_FILE_NOT_FOUND
	var into: FileAccess = AtomicFile.open_part(part)
	if into == null:
		return ERR_FILE_CANT_WRITE
	var start: int = into.get_position()
	resumed_from[remote] = start
	if start > source.get_length():
		into.close()
		into = AtomicFile.open_part(part, true)
		start = 0
	source.seek(start)
	var copied: int = 0
	while source.get_position() < source.get_length():
		var want: int = mini(CHUNK, source.get_length() - source.get_position())
		if stop_after >= 0:
			want = mini(want, stop_after - copied)
			if want <= 0:
				into.close()
				return ERR_CONNECTION_ERROR
		if not into.store_buffer(source.get_buffer(want)) or into.get_error() != OK:
			into.close()
			return ERR_FILE_CANT_WRITE
		copied += want
	into.close()
	return OK


func describe() -> String:
	return "folder " + root
