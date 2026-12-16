class_name UncleanExit
extends RefCounted

const PATH: String = "user://unclean-exit.json"
const SCHEMA: int = 1
const RUNNING: String = "running"
const STALLED: String = "stalled"
const CRASHED: String = "crashed"
const STATES: PackedStringArray = [RUNNING, STALLED, CRASHED]
const ENDED: PackedStringArray = [STALLED, CRASHED]
const EARLIER: String = "earlier"


static func begin(log_path: String, path: String = PATH) -> void:
	var now: String = Time.get_datetime_string_from_system(true)
	var marker: Dictionary = {"schema": SCHEMA, "pid": OS.get_process_id(), "exe": OS.get_executable_path().get_file(),
		"started": now, "time": now, "state": RUNNING, "why": "",
		"log": ProjectSettings.globalize_path(log_path) if not log_path.is_empty() else ""}
	var unread: Dictionary = unread_of(read(path))
	if not unread.is_empty():
		marker[EARLIER] = unread
	_write(path, marker)


static func unread_of(marker: Dictionary) -> Dictionary:
	if str(marker.get("state", "")) in ENDED and TypedRead.int_val(marker.get("pid", 0)) != OS.get_process_id():
		var ended: Dictionary = marker.duplicate(true)
		ended.erase(EARLIER)
		return ended
	return TypedRead.dict_of(marker.get(EARLIER, {}))


static func mark(state: String, why: String, path: String = PATH) -> void:
	var marker: Dictionary = read(path)
	if TypedRead.int_val(marker.get("pid", 0)) != OS.get_process_id():
		return
	marker["state"] = state
	marker["why"] = why
	marker["time"] = Time.get_datetime_string_from_system(true)
	_write(path, marker)


static func clear(path: String = PATH) -> void:
	IoQueue.in_order(_remove_own.bind(path), path)


static func state_of(path: String = PATH) -> String:
	var marker: Dictionary = read(path)
	return str(marker.get("state", "")) if TypedRead.int_val(marker.get("pid", 0)) == OS.get_process_id() else ""


static func read(path: String = PATH) -> Dictionary:
	if not IoQueue.has_file(path):
		return {}
	return TypedRead.dict_of(IoQueue.read_json(path))


static func left(alive: Callable, path: String = PATH) -> Dictionary:
	var marker: Dictionary = read(path)
	if marker.is_empty():
		return {}
	var pid: int = TypedRead.int_val(marker.get("pid", 0))
	if pid > 0 and (pid == OS.get_process_id() or alive.call(pid, str(marker.get("exe", "")))):
		return {}
	return marker


static func take(alive: Callable, path: String = PATH) -> Dictionary:
	var marker: Dictionary = left(alive, path)
	if not marker.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return marker


static func words(marker: Dictionary) -> String:
	var why: String = str(marker.get("why", "")).strip_edges().get_slice("\n", 0)
	match str(marker.get("state", "")):
		STALLED:
			return "froze and was stopped" + (": " + why if not why.is_empty() else "")
		CRASHED:
			return "crashed" + (": " + why if not why.is_empty() else "")
	return "ended without closing (stopped by the system, out of memory, or a power cut)"


static func _remove_own(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var marker: Dictionary = TypedRead.dict_of(JsonFile.read_quiet(path))
	if TypedRead.int_val(marker.get("pid", 0)) != OS.get_process_id():
		return
	var earlier: Dictionary = TypedRead.dict_of(marker.get(EARLIER, {}))
	if earlier.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else:
		IoQueue.write_replace(path, JsonFile.text(earlier, JsonFile.Style.TAB))


static func _write(path: String, marker: Dictionary) -> void:
	IoQueue.replace(path, JsonFile.text(marker, JsonFile.Style.TAB))
