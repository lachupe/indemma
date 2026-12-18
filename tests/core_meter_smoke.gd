# tier: fast
extends "res://tests/test_support.gd"

const STAT_LINE: String = "4242 (Main (thread) 1) R 4200 4242 4100 34816 4242 4194304 1500 0 0 0 120 30 0 0 20 0 24 0 99 2147483648 51200 18446744073709551615 1 1 0 0 0 0 0 4096 17663 0 0 0 17 13 0 0 0 0 0 0 0 0 0 0 0 0 0"
const SAMPLES: int = 200
const LIMIT_USEC: float = 50.0

var failed: bool = false
var folder: String = "user://core-meter-smoke-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	stat_lines()
	cpu_lists()
	shares()
	sampled_from_files()
	cost()
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("core_meter_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func stat_lines() -> void:
	check(CoreMeter.core_of_stat(STAT_LINE) == 13, "field 39 of a stat line is the core, counted past a name with spaces and parentheses (%d)" % CoreMeter.core_of_stat(STAT_LINE))
	check(CoreMeter.core_of_stat(STAT_LINE + "\n") == 13, "a trailing newline does not change it")
	check(CoreMeter.core_of_stat("4242 (godot) R 1 2 3") == -1, "a short line gives no core")
	check(CoreMeter.core_of_stat("no name here") == -1, "a line without the name's parentheses gives no core")

func cpu_lists() -> void:
	check(CoreMeter.cpu_list("0-5\n") == PackedInt32Array([0, 1, 2, 3, 4, 5]), "a range lists every core in it")
	check(CoreMeter.cpu_list("0,2-3,8") == PackedInt32Array([0, 2, 3, 8]), "single cores and ranges mix")
	check(CoreMeter.cpu_list("").is_empty() and CoreMeter.cpu_list("x-3").is_empty(), "an empty or broken list gives none")
	if OS.get_name() == "Linux":
		check(not CoreMeter.read_text(CoreMeter.STAT_PATH).is_empty(), "a kernel file reads with its text though it says it is empty")
		check(int(ProcessMemory.read()["rss_mb"]) > 0, "and the process's own status the same way")
	var kinds: Dictionary[int, String] = CoreMeter.kinds_of("0-1", "2-3")
	check(kinds.size() == 4 and kinds[0] == CoreMeter.P and kinds[3] == CoreMeter.E, "cpu_core lists the P cores, cpu_atom the E cores")
	check(CoreMeter.kinds_of("0-7", "").is_empty(), "without both lists the kinds are unknown")

func shares() -> void:
	var kinds: Dictionary[int, String] = CoreMeter.kinds_of("0-1", "2-3")
	var counts: Dictionary[int, int] = {0: 3, 2: 1}
	var line: Dictionary = CoreMeter.summary(counts, kinds)
	check(int(line["core_samples"]) == 4 and float(line["core_p_share"]) == 0.75 and float(line["core_e_share"]) == 0.25,
		"the minute gives the share of samples on P and on E cores (%s)" % [line])
	var none: Dictionary[int, String] = {}
	var plain: Dictionary = CoreMeter.summary(counts, none)
	check(not plain.has("core_p_share") and plain["cores_seen"] == [0, 2], "unknown kinds give the cores seen and no shares (%s)" % [plain])
	var empty: Dictionary[int, int] = {}
	check(CoreMeter.summary(empty, kinds).is_empty(), "a minute without samples gives no core fields")
	var unread := CoreMeter.new()
	unread.start("")
	unread.sample(0)
	check(unread.take().is_empty(), "where the stat file cannot be read the minute line gets no core fields")

func sampled_from_files() -> void:
	var stat: String = folder.path_join("stat")
	var p_path: String = folder.path_join("cpu_core")
	var e_path: String = folder.path_join("cpu_atom")
	write(stat, STAT_LINE + "\n")
	write(p_path, "0-11\n")
	write(e_path, "12-19\n")
	var meter := CoreMeter.new()
	meter.start(ProjectSettings.globalize_path(stat), p_path, e_path)
	var header: Dictionary = meter.header()
	check(int(header["p_count"]) == 12 and int(header["e_count"]) == 8 and header["core_kinds"] == "known",
		"the header names the P and E cores and their count (%s)" % [header])
	if OS.get_name() != "Linux":
		check(meter.sample(0) == -1 and not bool(header["core_sampled"]), "nothing is sampled off Linux")
		return
	check(meter.sample(0) == 13 and meter.kind_of(13) == CoreMeter.E, "a sample reads the core and its kind")
	write(stat, STAT_LINE.replace(" 17 13 ", " 17 4 ") + "\n")
	check(meter.sample(CoreMeter.PERIOD_USEC / 2) == 13, "within a second the last sample stands")
	check(meter.sample(CoreMeter.PERIOD_USEC) == 4, "a second on, the file is read again")
	var minute: Dictionary = meter.take()
	check(int(minute["core_samples"]) == 2 and float(minute["core_p_share"]) == 0.5, "the minute counts both (%s)" % [minute])

func cost() -> void:
	if not FileAccess.file_exists(CoreMeter.STAT_PATH):
		return
	var meter := CoreMeter.new()
	meter.start()
	check(meter.sample(0) >= 0, "the main thread's core is read from its own stat")
	var began: int = Time.get_ticks_usec()
	for index: int in range(SAMPLES):
		meter.sample((index + 1) * CoreMeter.PERIOD_USEC)
	var each: float = (Time.get_ticks_usec() - began) / float(SAMPLES)
	print("core_meter_smoke: one core sample takes %.1f usec (once a second)" % each)
	if each > LIMIT_USEC:
		push_warning("a core sample took %.1f usec" % each)

func write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
