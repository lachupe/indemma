# tier: fast
extends "res://tests/test_support.gd"

const MONITOR = preload("res://src/runtime/core/gpu_telemetry.gd")
const LINK_QUALITY: String = "res://src/runtime/session/link_quality.gd"
const CLICK: String = "forks the whole game (Godot's process start is fork()): only on a player's click, until one spawn helper in the GDExtension replaces it"
const RULES: Array[Dictionary] = [
	{"call": "StreamPeerTCP.new(", "only": ["res://src/runtime/session/tcp_dialer.gd", LINK_QUALITY],
		"why": "StreamPeerTCP.connect_to_host looks a host name up on the main thread: TcpDialer looks it up on the resolver's thread (LinkQuality dials on a worker)"},
	{"call": "resolve_hostname(", "only": [LINK_QUALITY], "why": "a lookup that waits: only on a worker (LinkQuality), else IP.resolve_hostname_queue_item (TcpDialer)"},
	{"call": "execute_with_pipe(", "only": ["res://src/runtime/core/gpu_telemetry.gd"], "why": "forks the whole game, every call: the audio underruns and the frame stalls (PERF.63, FIX.1010)"},
	{"call": "OS.execute(", "only": ["res://src/runtime/launcher/launcher_installer.gd"],
		"why": "forks and waits: only the launcher, a small process of its own, never the game"},
	{"call": "OS.create_process(", "only": ["res://src/runtime/features/demo_entry.gd", "res://src/runtime/launcher/launcher_run.gd"], "why": CLICK},
	{"call": "OS.shell_open(", "only": ["res://src/runtime/hud/log_settings_dialog.gd", "res://src/runtime/hud/live_capture.gd",
		"res://src/runtime/app/command_runner.gd", "res://src/runtime/launcher/launcher_window.gd", "res://src/runtime/hud/sound_page.gd"], "why": CLICK},
]

var failed: bool = false

func scripts_under(folder: String, into: Array[String]) -> void:
	for name: String in DirAccess.get_files_at(folder):
		if name.get_extension() == "gd":
			into.append(folder.path_join(name))
	for sub: String in DirAccess.get_directories_at(folder):
		scripts_under(folder.path_join(sub), into)

func run() -> void:
	check(MONITOR.start_monitor("unused", true).is_empty(), "the profiling monitor refuses the main thread")
	var disabled: Thread = Workers.thread(MONITOR.start_monitor.bind("unused", false))
	check((disabled.wait_to_finish() as Dictionary).is_empty(), "the worker requires explicit profiling opt-in")
	var monitor_calls: int = 0
	var scripts: Array[String] = []
	scripts_under("res://src", scripts)
	for path: String in scripts:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for number: int in range(lines.size()):
			var line: String = lines[number].strip_edges()
			if line.begins_with("#"):
				continue
			if path == "res://src/runtime/core/gpu_telemetry.gd" and line.contains("execute_with_pipe("):
				monitor_calls += 1
			for rule: Dictionary in RULES:
				if line.contains(str(rule["call"])) and not path in (rule["only"] as Array):
					check(false, "%s:%d calls %s: %s" % [path, number + 1, rule["call"], rule["why"]])

	check(monitor_calls == 1, "only the opt-in worker starts the monitor")
	var started: int = Time.get_ticks_usec()
	var dialer := TcpDialer.new("localhost", 9)
	check(dialer.error.is_empty() and dialer.looking_up() and dialer.tcp == null,
		"a host name is not looked up while the dialer is made: it is queued")
	check(await await_until(func() -> bool:
		dialer.poll()
		return not dialer.looking_up(), 10.0, "the lookup"), "and answered later, by polling")
	dialer.cancel()
	var direct := TcpDialer.new("127.0.0.1", 9)
	check(not direct.looking_up() and direct.tcp != null, "an address is dialled at once")
	direct.cancel()
	check(Time.get_ticks_usec() - started < 10_000_000, "all of it without waiting")

	var before: int = Time.get_ticks_usec()
	check(not WorkerPause.usec(200_000) and Time.get_ticks_usec() - before < 100_000,
		"the main thread is refused a pause: it comes back at once")
	var slept: Array[int] = [0]
	var worker: Thread = Workers.thread(func() -> void:
		var at: int = Time.get_ticks_usec()
		if WorkerPause.usec(20_000):
			slept[0] = Time.get_ticks_usec() - at)
	worker.wait_to_finish()
	check(slept[0] >= 20_000, "a worker thread pauses: %d usec" % slept[0])

	if not failed:
		print("PASS: main thread waits")
	end_test(1 if failed else 0)
