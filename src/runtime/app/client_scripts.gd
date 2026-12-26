class_name ClientScripts
extends Node

signal said(text: String, bad: bool)

const FOLDER: String = "scripts"
const EXTENSION: String = ".gd"
const EXPRESSION: String = "gd"
const RUN_NAME: String = "#" + EXPRESSION
const WORDS: Array[String] = ["on", "off", "stop", "list"]
const SENDS_A_SECOND: int = SendCap.A_SECOND
const SHORTEST_EVERY_S: float = 0.1
const WARNINGS: String = "debug/gdscript/warnings/"
const STATEMENTS: Array[String] = ["var", "const", "if", "for", "while", "match", "return", "pass"]
const ABOUT: String = "#script: your scripts and which run · #script NAME [ARGS]: run config/scripts/NAME.gd · #script stop [NAME]" \
	+ " · #script on|off (typed by hand; also Settings › Profiles & Data › Player scripts)"
const ABOUT_EXPRESSION: String = "#gd EXPRESSION or #gd {STATEMENTS}: GDScript run at once, its value shown (#gd 2 + 2)"
const STOPPED: String = "#script stop"
const OFF: String = "scripts are off. A script can do anything your account can on this computer: type #script on, or tick" \
	+ " Settings › Profiles & Data › Player scripts, if you trust what is in the scripts folder"

class Faults extends Logger:
	var _folder: String = ""
	var _headed: PackedStringArray = []
	var _mutex := Mutex.new()
	var _found: PackedStringArray = []

	func begin(path: String) -> void:
		_mutex.lock()
		_folder = path.get_base_dir()
		if not _folder.is_empty() and not _folder.ends_with("/"):
			_folder += "/"
		if path not in _headed:
			_headed.append(path)
		_found.clear()
		_mutex.unlock()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			record(file, line, rationale if not rationale.is_empty() else code)

	func record(file: String, line: int, words: String) -> void:
		_mutex.lock()
		if not _folder.is_empty() and file.begins_with(_folder):
			_found.append("#gd: " + words if file.get_file() == RUN_NAME else "%s:%d: %s" % [file.get_file(), maxi(line - 1, 1) if file in _headed else line, words])
		_mutex.unlock()

	func take() -> PackedStringArray:
		_mutex.lock()
		var out: PackedStringArray = _found
		_found = PackedStringArray()
		_mutex.unlock()
		return out

class Wait:
	var handler: Callable
	var due: float = 0.0
	var every: float = 0.0

class Run:
	signal answered

	var body: ClientScript
	var asked: bool = false
	var value: Variant = null
	var faults: PackedStringArray = []
	var lines: Array[Callable] = []
	var packages: Dictionary[String, Array] = {}
	var waits: Array[Wait] = []
	var flows: Array[Callable] = []
	var asking: int = 0
	var busy: bool = false
	var pending: Object = null

	func idle() -> bool:
		return not busy and asking == 0 and lines.is_empty() and packages.is_empty() and waits.is_empty() and flows.is_empty()

	func answer() -> void:
		if asked:
			asked = false
			answered.emit()

	func close() -> void:
		body.host = null
		body.drop_waits()
		pending = null
		lines.clear()
		packages.clear()
		waits.clear()
		flows.clear()

var engine: CommandEngine = null
var config_folder: Callable = Callable()
var send_raw: Callable = Callable()
var package_of: Callable = Callable()
var remember: Callable = Callable()
var visited: Callable
var ask_inspector: Callable = Callable()
var record_flow: Callable = Callable()
var unheard: Callable = Callable()
var allowed: bool = false:
	set(value):
		if allowed == value:
			return
		allowed = value
		if not allowed:
			stop_all("scripts were switched off")
var runs: Array[Run] = []
var _faults: Faults = null
var seconds_run: float = 0.0
var _recording: bool = false
var _telling: bool = false

func _ready() -> void:
	name = "ClientScripts"

func _process(delta: float) -> void:
	FrameBudget.begin(&"session.scripts")
	tick(delta)
	FrameBudget.end(&"session.scripts")

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		release()

func release() -> void:
	for one: Run in runs:
		one.close()
		ClientScript.Pause.let_go(one.answered)
	runs.clear()
	if _faults != null:
		OS.remove_logger(_faults)
		_faults = null

func say(text: String, bad: bool = false) -> void:
	said.emit(text, bad)

func folder() -> String:
	return str(config_folder.call()).path_join(FOLDER) if config_folder.is_valid() else ""

func names() -> PackedStringArray:
	var out: PackedStringArray = []
	if not DirAccess.dir_exists_absolute(folder()):
		return out
	for file: String in DirAccess.get_files_at(folder()):
		if file.ends_with(EXTENSION) and ConfigTree.valid(file.trim_suffix(EXTENSION)) and file.trim_suffix(EXTENSION) not in WORDS:
			out.append(file.trim_suffix(EXTENSION))
	out.sort()
	return out

func running(script_name: String) -> Run:
	for one: Run in runs:
		if one.body.script_name == script_name:
			return one
	return null

func run_command(args: String) -> void:
	var words: PackedStringArray = CommandEngine.arguments(args)
	var first: String = words[0].to_lower() if not words.is_empty() else "list"
	match first:
		"list":
			say(listing())
		"on", "off":
			if engine.by_hand:
				switch(first == "on")
				say("Scripts are %s. Folder: %s" % ["on" if allowed else "off", ProjectSettings.globalize_path(folder())])
			else:
				say("#script %s is typed by hand: no key, alias, action or script may switch scripts." % first, true)
		"stop":
			stop_named(words[1].to_lower() if words.size() > 1 else "")
		_:
			run_file(first, words.slice(1))

func switch(on: bool) -> void:
	if on and visited.is_valid() and visited.call():
		say("Player scripts stay as they are while another client is connected: switch them on before it connects.", true)
		return
	allowed = on
	if remember.is_valid():
		remember.call()

func listing() -> String:
	var lines: PackedStringArray = ["Scripts are %s (#script on, #script off). Folder: %s" % ["on" if allowed else "off", ProjectSettings.globalize_path(folder())]]
	var found: PackedStringArray = names()
	for script_name: String in found:
		lines.append("%s%s" % [script_name, " (running)" if running(script_name) != null else ""])
	for one: Run in runs:
		if one.body.script_name not in found:
			lines.append("%s (running)" % one.body.script_name)
	if found.is_empty():
		lines.append("No script there yet: NAME%s with func run(args), started by #script NAME." % EXTENSION)
	return "\n".join(lines)

func run_file(script_name: String, args: PackedStringArray) -> void:
	if not allowed:
		say("#script: %s." % OFF, true)
		return
	if not ConfigTree.valid(script_name):
		say("#script: %s is no script's name (small letters, digits, - and _)." % script_name, true)
		return
	var path: String = folder().path_join(script_name + EXTENSION)
	if not FileAccess.file_exists(path):
		say("#script: no script %s (%s)." % [script_name, ProjectSettings.globalize_path(path)], true)
		return
	var made: GDScript = compiled(FileAccess.get_file_as_string(path), path)
	if made == null:
		say("\n".join(_compile_faults("#script %s: it does not compile." % script_name)), true)
		return
	var before: Run = running(script_name)
	if before != null:
		_end(before)
	start(made, script_name, args)

func run_expression(args: String) -> void:
	if CommandEngine.unbrace(args.strip_edges()).strip_edges().is_empty():
		say(ABOUT_EXPRESSION)
		return
	var found: Dictionary = await evaluate(args)
	if found["value"] != null:
		say(str(found["value"]))
	for fault: String in found["faults"]:
		say(fault, true)

func evaluate(expression: String) -> Dictionary:
	if not allowed:
		return _found(null, PackedStringArray(["#gd: %s." % OFF]))
	var code: String = CommandEngine.unbrace(expression.strip_edges()).strip_edges()
	if code.is_empty():
		return _found(null, PackedStringArray(["#gd: there is no expression."]))
	var made: GDScript = _expression_compiled(code)
	if made == null:
		return _found(null, _compile_faults("#gd: it does not compile."))
	var one: Run = start(made, RUN_NAME, PackedStringArray(), true)
	if one == null:
		return _found(null, PackedStringArray(["#gd: it cannot be started."]))
	if one.asked:
		await one.answered
	return _found(one.value, one.faults)

static func _found(value: Variant, faults: PackedStringArray) -> Dictionary:
	return {"value": value, "faults": faults}

func _expression_compiled(code: String) -> GDScript:
	var path: String = folder().path_join(RUN_NAME)
	if not "\n" in code and not ";" in code and InputBindings.first_word(code) not in STATEMENTS:
		for form: String in ["return (%s)", "return await (%s)"]:
			var made: GDScript = quietly_compiled("func run():\n\t%s\n" % (form % code), path)
			if made != null:
				return made
	return compiled("func run():\n\t%s\n" % code.replace("\n", "\n\t"), path)

static func source_of(text: String) -> String:
	var strict: PackedStringArray = []
	for property: Dictionary in ProjectSettings.get_property_list():
		var setting: String = property["name"]
		if setting.begins_with(WARNINGS) and typeof(ProjectSettings.get_setting(setting)) == TYPE_INT and ProjectSettings.get_setting(setting) == 2:
			strict.append(setting.trim_prefix(WARNINGS))
	var head: String = "@warning_ignore_start(\"%s\")" % "\", \"".join(strict) if not strict.is_empty() else ""
	for row: String in text.split("\n"):
		if row.begins_with("extends ") or (row.begins_with("class_name ") and " extends " in row):
			return head + "\n" + text
	return "%s\nextends ClientScript; %s" % [head, text]

func quietly_compiled(text: String, path: String) -> GDScript:
	var printing: bool = Engine.print_error_messages
	Engine.print_error_messages = false
	var made: GDScript = compiled(text, path)
	Engine.print_error_messages = printing
	return made

func compiled(text: String, path: String) -> GDScript:
	if _faults == null:
		_faults = Faults.new()
		OS.add_logger(_faults)
	_faults.begin(path)
	var made := GDScript.new()
	made.source_code = source_of(text)
	made.take_over_path(path)
	return made if made.reload() == OK else null

func start(made: GDScript, script_name: String, args: PackedStringArray, asked: bool = false) -> Run:
	var base: Script = made.get_base_script()
	while base != null and base != ClientScript:
		base = base.get_base_script()
	if base == null or not made.can_instantiate():
		say("%s: a script extends ClientScript, or names nothing to extend." % script_name, true)
		return null
	var instance: Variant = made.new()
	if not instance is ClientScript:
		say("%s: the script could not be started." % script_name, true)
		return null
	var script: ClientScript = instance
	if not script.has_method(&"run"):
		say("%s: there is no func run(args) to start." % script_name, true)
		return null
	script.script_name = script_name
	script.host = self
	var one := Run.new()
	one.body = script
	one.busy = true
	one.asked = asked
	runs.append(one)
	var entry := Callable(script, &"run")
	var given: Array = [args] if entry.get_argument_count() > 0 else []
	var answer: Variant = entry.callv(given)
	var pending: Object = null
	if answer is Object:
		pending = answer
	if pending != null and pending.has_signal(&"completed"):
		one.pending = pending
		pending.connect(&"completed", _finished.bind(script.get_instance_id()), CONNECT_ONE_SHOT)
		_report(one)
		if one not in runs:
			script.drop_waits()
	else:
		_finished(answer, script.get_instance_id())
	return one

func _finished(answer: Variant, script_id: int) -> void:
	for one: Run in runs.duplicate():
		if one.body.get_instance_id() == script_id:
			one.busy = false
			if one.asked:
				one.value = answer
			elif answer != null:
				say(str(answer))
			_report(one)
			one.answer()
	_sweep()

func _report(one: Run = null) -> void:
	var found: PackedStringArray = _faults.take() if _faults != null else PackedStringArray()
	for fault: String in found:
		_tell(one, fault)
	if one == null or found.is_empty() or one not in runs:
		return
	var waits: bool = not one.idle() and not one.asked
	_end(one)
	if waits:
		say("Script %s stopped: it failed." % one.body.script_name)

func _tell(one: Run, fault: String) -> void:
	if one != null and one.asked:
		one.faults.append(fault)
	else:
		say(fault, true)

func _compile_faults(otherwise: String) -> PackedStringArray:
	var found: PackedStringArray = _faults.take()
	return found if not found.is_empty() else PackedStringArray([otherwise])

func _sweep() -> void:
	for one: Run in runs.duplicate():
		if one.idle():
			_end(one)

func _end(one: Run, why: String = "") -> void:
	runs.erase(one)
	one.close()
	_record_if_heard()
	if one.asked and not why.is_empty():
		one.faults.append("%s: stopped before it had a value: %s." % [RUN_NAME, why])
	one.answer()

func run_of(script: ClientScript) -> Run:
	for one: Run in runs:
		if one.body == script:
			return one
	return null

func stop_script(script: ClientScript) -> void:
	var one: Run = run_of(script)
	if one != null:
		_end(one)

func stop_named(script_name: String) -> void:
	if script_name.is_empty():
		say("%d scripts stopped." % runs.size() if not runs.is_empty() else "No script is running.")
		stop_all()
		return
	var one: Run = running(script_name)
	if one == null:
		say("#script stop: %s is not running." % script_name, true)
		return
	_end(one, STOPPED)
	say("Script %s stopped." % script_name)

func stop_all(why: String = "") -> void:
	if runs.is_empty():
		return
	var stopped: PackedStringArray = []
	for one: Run in runs.duplicate():
		if not one.asked:
			stopped.append(one.body.script_name)
		_end(one, why if not why.is_empty() else STOPPED)
	if not why.is_empty() and not stopped.is_empty():
		say("Stopped %s: %s." % [", ".join(stopped), why])

func may_send(script: ClientScript) -> bool:
	var one: Run = run_of(script)
	if one == null:
		return false
	var at: float = engine.clock.call()
	if engine.cap.take(at):
		return true
	_tell(one, "Your rules and scripts sent %d lines or commands within a second: script %s stopped." % [SENDS_A_SECOND, script.script_name])
	_end(one)
	return false

func send_from(script: ClientScript, text: String) -> void:
	for row: String in text.split("\n"):
		if not may_send(script):
			return
		if send_raw.is_valid():
			engine.as_rule("script " + script.script_name, send_raw.bind(row))

func command_from(script: ClientScript, line: String) -> void:
	if run_of(script) == null:
		return
	var before: Callable = engine.allowance
	engine.allowance = may_send.bind(script)
	engine.as_rule("script " + script.script_name, engine.run.bind(line))
	engine.allowance = before

func package(package_name: String) -> Variant:
	return copy_of(package_of.call(package_name)) if package_of.is_valid() else null

static func copy_of(held: Variant) -> Variant:
	if held is Dictionary:
		var fields: Dictionary = held
		return fields.duplicate(true)
	if held is Array:
		var items: Array = held
		return items.duplicate(true)
	return held

func listen_line(script: ClientScript, handler: Callable) -> void:
	var one: Run = run_of(script)
	if one != null:
		one.lines.append(handler)

func listen_package(script: ClientScript, package_name: String, handler: Callable) -> void:
	var one: Run = run_of(script)
	if one == null:
		return
	if not one.packages.has(package_name):
		one.packages[package_name] = []
	one.packages[package_name].append(handler)

func set_timer(script: ClientScript, seconds: float, handler: Callable, again: bool) -> void:
	var one: Run = run_of(script)
	if one == null:
		return
	var made := Wait.new()
	made.handler = handler
	made.every = maxf(seconds, SHORTEST_EVERY_S) if again else 0.0
	made.due = seconds_run + (made.every if again else maxf(seconds, 0.0))
	one.waits.append(made)

func inspect_for(script: ClientScript, what: String, args: String) -> Dictionary:
	var one: Run = run_of(script)
	if one == null or not ask_inspector.is_valid():
		return {"ok": false, "error": "there is nothing to ask"}
	one.asking += 1
	var told: Dictionary = await ask_inspector.call(what, args)
	one.asking -= 1
	return told

func listen_flow(script: ClientScript, handler: Callable) -> void:
	var one: Run = run_of(script)
	if one != null:
		one.flows.append(handler)
		_record_if_heard()

func _record_if_heard() -> void:
	var wanted: bool = runs.any(func(one: Run) -> bool: return not one.flows.is_empty())
	if wanted != _recording and record_flow.is_valid():
		_recording = wanted
		record_flow.call(wanted)

func hear_flow(entry: Dictionary) -> void:
	if _telling or not _recording:
		return
	_telling = true
	unheard.call(_tell_flow.bind(entry))
	_telling = false

func _tell_flow(entry: Dictionary) -> void:
	for one: Run in runs.duplicate():
		for handler: Callable in one.flows.duplicate():
			_call(one, handler, [copy_of(entry)])

func hear_line(line: String) -> void:
	for one: Run in runs.duplicate():
		for handler: Callable in one.lines.duplicate():
			_call(one, handler, [line])

func hear_package(package_name: String, payload: Variant) -> void:
	for one: Run in runs.duplicate():
		if one.packages.has(package_name):
			for handler: Callable in one.packages[package_name].duplicate():
				_call(one, handler, [copy_of(payload)])

func tick(delta: float) -> void:
	seconds_run += delta
	if runs.is_empty():
		return
	for one: Run in runs.duplicate():
		for wait: Wait in one.waits.duplicate():
			if wait.due > seconds_run or wait not in one.waits:
				continue
			if wait.every > 0.0:
				wait.due = seconds_run + wait.every
			else:
				one.waits.erase(wait)
			_call(one, wait.handler, [])
	_report()
	_sweep()

func _call(one: Run, handler: Callable, given: Array) -> void:
	if one in runs and handler.is_valid():
		handler.callv(given.slice(0, handler.get_argument_count()))
		_report(one)
		if one not in runs:
			one.body.drop_waits()
