extends SceneTree

class ScriptErrors extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1

var script_errors := ScriptErrors.new()

func _init() -> void:
	OS.add_logger(script_errors)

## The value of `--NAME=` among the command line's user arguments, "" where it is not given.
static func argument(name: String) -> String:
	var prefix: String = "--%s=" % name
	var value: String = ""
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with(prefix):
			value = given.trim_prefix(prefix)
	return value

func done(code: int) -> void:
	if code == 0 and script_errors.count > 0:
		printerr("bake step: %d SCRIPT ERROR(s): its output is not written whole" % script_errors.count)
		code = 1
	quit(code)
