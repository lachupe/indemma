class_name GameLog
extends Logger

const DIR: String = "user://logs"
const PREFIX: String = "indemma-"
const KEEP: int = 5
const CRASH_CUE: String = "Program crashed with signal"

var path: String = ""
var marker_path: String = ""
var _bias_s: int = 0
var _crashed: bool = false


static func made(dir: String = DIR) -> GameLog:
	var log_file := GameLog.new()
	log_file.open(dir)
	return log_file


static func prune(dir: String, keep: int) -> void:
	var logs: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.begins_with(PREFIX) and file_name.ends_with(".log"):
			logs.append(file_name)
	logs.sort()
	for index: int in range(maxi(0, logs.size() - keep)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(logs[index])))


func open(dir: String) -> void:
	_bias_s = TypedRead.int_val(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var stamp_now: String = Time.get_datetime_string_from_system(false).replace(":", "").replace("T", "-")
	path = dir.path_join("%s%s-%d.log" % [PREFIX, stamp_now, OS.get_process_id()])
	IoQueue.in_order(func() -> void:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		GameLog.prune(dir, KEEP - 1), path)


func _log_message(message: String, _error: bool) -> void:
	if message.contains(path):
		return
	if not _crashed and message.contains(CRASH_CUE):
		_crashed = true
		if not marker_path.is_empty():
			UncleanExit.mark(UncleanExit.CRASHED, message.strip_edges().get_slice(": ", 1), marker_path)
	write(message)
	if message.begins_with("SHADER "):
		var queue := IoQueue.shared()
		if queue != null:
			queue.hurry()


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
		error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	var kind: String = "WARNING" if error_type == ERROR_TYPE_WARNING else "ERROR"
	if error_type == ERROR_TYPE_SHADER:
		kind = "SHADER ERROR"
	write("%s: %s\n   at: %s (%s:%d)" % [kind, rationale if not rationale.is_empty() else code, function, file, line])


func write(text: String) -> void:
	IoQueue.append(path, stamp(text))
	if _crashed:
		IoQueue.flush_shared()


func stamp(text: String) -> String:
	var unix: float = Time.get_unix_time_from_system()
	var at: String = "%s.%03d " % [Time.get_datetime_string_from_unix_time(int(unix) + _bias_s),
		int(fmod(unix, 1.0) * 1000.0)]
	var lines: PackedStringArray = text.trim_suffix("\n").split("\n")
	return at + ("\n" + at).join(lines) + "\n"
