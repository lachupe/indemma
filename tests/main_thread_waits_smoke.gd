# tier: fast
extends "res://tests/test_support.gd"

const RULES: Array[Dictionary] = [
	{"call": "StreamPeerTCP.new(", "only": ["res://src/runtime/session/tcp_dialer.gd"],
		"why": "StreamPeerTCP.connect_to_host looks a host name up on the main thread: TcpDialer looks it up on the resolver's thread"},
	{"call": "resolve_hostname(", "only": [], "why": "a lookup that waits on the main thread: IP.resolve_hostname_queue_item (TcpDialer)"},
	{"call": "execute_with_pipe(", "only": ["res://src/runtime/session/link_quality.gd"],
		"why": "every process start forks the whole game: LinkQuality starts one ping per connection"},
	{"call": "OS.execute(", "only": ["res://src/runtime/launcher/launcher_installer.gd"],
		"why": "waits for a child process on the main thread; the launcher is a small process of its own"},
	{"call": "OS.create_process(", "only": ["res://src/runtime/features/demo_entry.gd", "res://src/runtime/launcher/launcher_run.gd"],
		"why": "forks the whole game; only on a player's click, never in a frame's work"},
]

var failed: bool = false

func scripts_under(folder: String, into: Array[String]) -> void:
	for name: String in DirAccess.get_files_at(folder):
		if name.get_extension() == "gd":
			into.append(folder.path_join(name))
	for sub: String in DirAccess.get_directories_at(folder):
		scripts_under(folder.path_join(sub), into)

func run() -> void:
	var scripts: Array[String] = []
	scripts_under("res://src", scripts)
	for path: String in scripts:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for number: int in range(lines.size()):
			var line: String = lines[number].strip_edges()
			if line.begins_with("#"):
				continue
			for rule: Dictionary in RULES:
				if line.contains(str(rule["call"])) and not path in (rule["only"] as Array):
					check(false, "%s:%d calls %s: %s" % [path, number + 1, rule["call"], rule["why"]])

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

	if not failed:
		print("PASS: main thread waits")
	end_test(1 if failed else 0)
