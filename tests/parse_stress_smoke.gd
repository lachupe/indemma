# tier: nightly
extends "res://tests/test_support.gd"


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
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		skip("no --map= given")
		return
	var path: String = "user://parse-stress-%d" % OS.get_process_id()
	var files: PackedStringArray = MapSeed.room_files(map_path)
	check(files.size() >= 4, "The map has rooms/ files enough to read in parallel")
	if files.size() < 4:
		end_test(1)
		return
	DirAccess.make_dir_recursive_absolute(path.path_join(MapSeed.ROOMS_FOLDER))
	DirAccess.copy_absolute(map_path.path_join(MapSeed.MAP_FILE), path.path_join(MapSeed.MAP_FILE))
	for file: String in files.slice(0, 4):
		DirAccess.copy_absolute(file, path.path_join(MapSeed.ROOMS_FOLDER).path_join(file.get_file()))
	var serial := MapCatalogue.new()
	check(serial.load_map(path, Callable(), false), "The prefix reads serially: " + serial.error)
	var expected: int = serial.room_table.size()
	var started: int = Time.get_ticks_msec()
	var good: int = 0
	for round_index: int in range(rounds):
		# The class compiled again in place (the same GDScript object, fresh bytecode): every operator cache empty.
		ResourceLoader.load("res://src/shared/map/map_seed.gd", "", ResourceLoader.CACHE_MODE_IGNORE)
		ResourceLoader.load("res://src/shared/map/map_catalogue.gd", "", ResourceLoader.CACHE_MODE_IGNORE)
		var catalogue := MapCatalogue.new()
		if catalogue.load_map(path, Callable(), true) and catalogue.room_table.size() == expected:
			good += 1
	check(good == rounds, "Every round read the part in parallel, %d rooms as serially: %d of %d" % [expected, good, rounds])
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
		ResourceLoader.load("res://src/shared/map/map_seed.gd", "", ResourceLoader.CACHE_MODE_IGNORE)
		ResourceLoader.load("res://src/shared/map/map_catalogue.gd", "", ResourceLoader.CACHE_MODE_IGNORE)
		var key: String = "parse_stress_smoke beside %d" % round_index
		var counts: Array[int] = []
		counts.resize(beside)
		var tasks: Array[int] = []
		for k: int in range(beside):
			var work: Callable = func() -> void:
				var catalogue := MapCatalogue.new()
				counts[k] = catalogue.room_table.size() if catalogue.load_map(path, Callable(), false) else -1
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
	for file: String in DirAccess.get_files_at(path.path_join(MapSeed.ROOMS_FOLDER)):
		DirAccess.remove_absolute(path.path_join(MapSeed.ROOMS_FOLDER).path_join(file))
	DirAccess.remove_absolute(path.path_join(MapSeed.ROOMS_FOLDER))
	DirAccess.remove_absolute(path.path_join(MapSeed.MAP_FILE))
	DirAccess.remove_absolute(path)
	print("PASS: the parallel parse" if not failed else "FAIL: the parallel parse")
	end_test(1 if failed else 0)
