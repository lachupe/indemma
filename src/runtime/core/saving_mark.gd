class_name SavingMark
extends RefCounted

const DIR: String = "user://still-saving"
const SCHEMA: int = 1
const FRESH_S: float = 6.0
const WAIT_MOST_S: float = 150.0


static func write(at: String, beat: float) -> bool:
	return IoQueue.write_replace(at, JsonFile.text({"schema": SCHEMA, "pid": OS.get_process_id(), "beat": beat}, JsonFile.Style.TAB), false)


static func fresh(marker: Dictionary, now: float) -> bool:
	return absf(now - TypedRead.num(marker, "beat", -INF)) <= FRESH_S


static func saving(dir: String = DIR, now: float = Time.get_unix_time_from_system()) -> int:
	var count: int = 0
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		return count
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.get_extension() != "json":
			continue
		if fresh(TypedRead.dict_of(JsonFile.read_quiet(dir.path_join(file_name))), now):
			count += 1
	return count


static func sweep(dir: String = DIR, now: float = Time.get_unix_time_from_system()) -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		return
	for file_name: String in DirAccess.get_files_at(dir):
		var at: String = dir.path_join(file_name)
		if not fresh(TypedRead.dict_of(JsonFile.read_quiet(at)), now):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(at))
