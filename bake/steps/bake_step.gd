extends SceneTree

class ScriptErrors extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1

var script_errors := ScriptErrors.new()
var table_parts: Dictionary[String, bool] = {}
var table_parts_lock := Mutex.new()

const TABLE_PARTS: String = "MUME_TABLE_PARTS"
const DONE_LINE: String = "bake step: done, its output and table parts written"

func _init() -> void:
	OS.add_logger(script_errors)

static func argument(name: String) -> String:
	var prefix: String = "--%s=" % name
	var value: String = ""
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with(prefix):
			value = given.trim_prefix(prefix)
	return value

func table_read(name: String) -> void:
	table_parts_lock.lock()
	table_parts[name] = true
	table_parts_lock.unlock()

func write_table_parts() -> bool:
	table_parts_lock.lock()
	var names: Array[String] = []
	names.assign(table_parts.keys())
	table_parts_lock.unlock()
	var folder: String = OS.get_environment(TABLE_PARTS)
	if folder.is_empty():
		if not names.is_empty():
			printerr("bake step: it read %d keyed table parts and %s names no folder for them: its runner keys none" % [names.size(), TABLE_PARTS])
		return names.is_empty()
	names.sort()
	var named: String = folder.path_join("parts_%d.txt" % OS.get_process_id())
	var file := FileAccess.open(named + ".part", FileAccess.WRITE)
	if file == null:
		printerr("bake step: the table parts it read cannot be written to %s" % folder)
		return false
	file.store_string("\n".join(names))
	file.close()
	return DirAccess.rename_absolute(named + ".part", named) == OK

func done(code: int) -> void:
	if code == 0 and script_errors.count > 0:
		printerr("bake step: %d SCRIPT ERROR(s): its output is not written whole" % script_errors.count)
		code = 1
	if code == 0 and not write_table_parts():
		code = 1
	if code == 0:
		print(DONE_LINE)
	quit(code)
