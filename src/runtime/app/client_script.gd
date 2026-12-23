class_name ClientScript
extends RefCounted

class Pause extends RefCounted:
	signal over

	func end() -> void:
		over.emit()

	func drop() -> void:
		let_go(over)

	static func let_go(awaited: Signal) -> void:
		for heard: Dictionary in awaited.get_connections():
			var waiting: Callable = heard["callable"]
			var waiter: Object = waiting.get_object()
			awaited.disconnect(waiting)
			if waiter != null and waiter.has_signal(&"completed"):
				let_go(Signal(waiter, &"completed"))

var script_name: String = ""
var host: ClientScripts = null
var _pauses: Array[Pause] = []

func send(text: String) -> void:
	if host != null:
		host.send_from(self, text)

func command(line: String) -> void:
	if host != null:
		host.command_from(self, line)

func show(what: Variant) -> void:
	if host != null:
		host.say(str(what))

func value(variable: String) -> String:
	var held: Variant = host.engine.value_of(variable.trim_prefix("$"), {}) if host != null else null
	return "" if held == null else str(held)

func set_value(variable: String, to: Variant) -> void:
	if host != null:
		host.engine.set_var(variable.trim_prefix("$"), str(to))

func gmcp(package: String) -> Variant:
	return host.package(package) if host != null else null

func on_line(handler: Callable) -> void:
	if host != null:
		host.listen_line(self, handler)

func on_gmcp(package: String, handler: Callable) -> void:
	if host != null:
		host.listen_package(self, package, handler)

func on_flow(handler: Callable) -> void:
	if host != null:
		host.listen_flow(self, handler)

func inspect(what: String, args: String = "") -> Dictionary:
	if host == null:
		return {"ok": false, "error": "the script is stopped"}
	return await host.inspect_for(self, what, args)

func after(seconds: float, handler: Callable) -> void:
	if host != null:
		host.set_timer(self, seconds, handler, false)

func every(seconds: float, handler: Callable) -> void:
	if host != null:
		host.set_timer(self, seconds, handler, true)

func wait(seconds: float) -> void:
	var pause := Pause.new()
	_pauses.append(pause)
	after(seconds, pause.end)
	await pause.over
	_pauses.erase(pause)

func drop_waits() -> void:
	var held: Array[Pause] = _pauses.duplicate()
	_pauses.clear()
	for pause: Pause in held:
		pause.drop()

func tree() -> SceneTree:
	return host.get_tree() if host != null and host.is_inside_tree() else null

func stop() -> void:
	if host != null:
		host.stop_script(self)
