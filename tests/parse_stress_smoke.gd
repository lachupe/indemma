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
#   ./run.sh --headless --script tests/parse_stress_smoke.gd -- --map=/path/to/arda.xml [--rounds=1000] [--beside-rounds=300]

var failed: bool = false

func run() -> void:
	var map_path: String = ""
	var rounds: int = 1000
	var beside_rounds: int = 300
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
		elif argument.begins_with("--rounds="):
			rounds = int(argument.trim_prefix("--rounds="))
		elif argument.begins_with("--beside-rounds="):
			beside_rounds = int(argument.trim_prefix("--beside-rounds="))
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
	print("%d parallel parses on cold bytecode in %d ms, no crash" % [rounds, Time.get_ticks_msec() - started])
	# Loads side by side (FIX.855): whole readings on several pool threads at once, each round on cold bytecode, as
	# found_equivalence_smoke's lay_beside() loads the map twice at once (a pool thread reads whole: it may not fan out).
	# Started as that test starts them, through Workers.start() under one key, fresh each round as the bytecode is: the
	# key's first reading runs alone and the others after it. Started straight on the pool instead, this crashed (signal
	# 11 in read_nodes(), godot#124010) as found_equivalence_smoke did now and then.
	var beside: int = mini(4, maxi(2, OS.get_processor_count() - 1))
	started = Time.get_ticks_msec()
	good = 0
	for round_index: int in range(beside_rounds):
		ResourceLoader.load("res://src/shared/map/map_catalogue.gd", "", ResourceLoader.CACHE_MODE_IGNORE)
		var key: String = "parse_stress_smoke beside %d" % round_index
		var counts: Array[int] = []
		counts.resize(beside)
		var tasks: Array[int] = []
		for k: int in range(beside):
			var work: Callable = func() -> void:
				var catalogue := MapCatalogue.new()
				counts[k] = catalogue.rooms.size() if catalogue.load_xml(path, Callable(), false) else -1
			var task: int = Workers.start(work, key, false, "parse_stress_smoke beside")
			if task == -1:
				Workers.wait_first(key)
				task = Workers.start(work, key, false, "parse_stress_smoke beside")
			tasks.append(task)
		for task: int in tasks:
			Workers.wait(task, key)
			Workers.forget(task)
		if counts.count(expected) == beside:
			good += 1
	check(good == beside_rounds, "Every round read the prefix whole on %d threads at once, %d rooms each: %d of %d" % [beside, expected, good, beside_rounds])
	print("%d rounds of %d whole parses at once on cold bytecode in %d ms, no crash" % [beside_rounds, beside, Time.get_ticks_msec() - started])
	DirAccess.remove_absolute(path)
	print("PASS: the parallel parse" if not failed else "FAIL: the parallel parse")
	end_test(1 if failed else 0)
