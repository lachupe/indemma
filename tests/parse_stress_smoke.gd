# tier: nightly
extends "res://tests/test_support.gd"

# The map's parallel parse (MapCatalogue.read_chunks(), package 1.11), many times over on cold bytecode: a guard
# against the crash of 2026-10-01 (CHANGELOG). GDScript caches an untyped operator's evaluator the first time it runs
# without ordering its writes (godot#124010), so pool threads running read_nodes() together for the first time could
# jump to nowhere (signal 11). read_chunks() reads chunk 0 on the calling thread first; this test re-compiles
# map_catalogue.gd in place before every round, so that every round is a first run, and reads a prefix of the map in
# chunks on the pool. Without that fix this test crashed 3 runs of 3 (--rounds=3000), at about 900 rounds on average:
# one run of the default 1,000 catches a regression about half the time, and a crash in any suite run is the signal.
#
#   ./run.sh --headless --script tests/parse_stress_smoke.gd -- --map=/path/to/arda.xml [--rounds=1000]

var failed: bool = false

func run() -> void:
	var map_path: String = ""
	var rounds: int = 1000
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
		elif argument.begins_with("--rounds="):
			rounds = int(argument.trim_prefix("--rounds="))
	if map_path.is_empty() or not FileAccess.file_exists(map_path):
		skip("no --map= given")
		return
	# A prefix of the map just over the size read in chunks, closed after its last whole room: a valid map, quick to read.
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(map_path)
	var cut: int = MapCatalogue.next_room(bytes, MapCatalogue.CHUNKED_FROM + (MapCatalogue.CHUNKED_FROM >> 2))
	check(cut > 0, "The map is large enough to be read in chunks")
	if cut <= 0:
		end_test(1)
		return
	var prefix: PackedByteArray = bytes.slice(0, cut)
	prefix.append_array("</map>\n".to_utf8_buffer())
	var path: String = "user://parse-stress-%d.xml" % OS.get_process_id()
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_buffer(prefix)
	out.close()
	var serial := MapCatalogue.new()
	check(serial.load_xml(path, Callable(), false), "The prefix reads serially: " + serial.error)
	var expected: int = serial.rooms.size()
	var started: int = Time.get_ticks_msec()
	var good: int = 0
	for round_index: int in range(rounds):
		# The class compiled again in place (the same GDScript object, fresh bytecode): every operator cache empty.
		ResourceLoader.load("res://src/shared/map/map_catalogue.gd", "", ResourceLoader.CACHE_MODE_IGNORE)
		var catalogue := MapCatalogue.new()
		if catalogue.read_chunks(path, Callable()) and catalogue.rooms.size() == expected:
			good += 1
	check(good == rounds, "Every round read the prefix in chunks, %d rooms as serially: %d of %d" % [expected, good, rounds])
	DirAccess.remove_absolute(path)
	print("%d parallel parses on cold bytecode in %d ms, no crash" % [rounds, Time.get_ticks_msec() - started])
	print("PASS: the parallel parse" if not failed else "FAIL: the parallel parse")
	end_test(1 if failed else 0)
