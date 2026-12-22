# tier: parked
# world: readonly
extends "res://tests/test_support.gd"

const ArrowCensus = preload("res://tools/arrow_census.gd")

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var world: String = ProjectSettings.globalize_path(BakeFolder.folder())
	check(FileAccess.file_exists(world.path_join("world.json")), "the bake is at hand: %s" % world)
	if failed:
		end_test(1)
		return
	var loaded: Dictionary = open_baked_parts(map_path)
	check(not loaded.has("error"), "the map is laid out: %s" % loaded.get("error", "ok"))
	if failed:
		end_test(1)
		return
	var census: Dictionary = ArrowCensus.make(loaded["catalogue"], loaded["overlay"], map_path)
	var census_path: String = ProjectSettings.globalize_path(test_path("height_census.json"))
	var report_path: String = ProjectSettings.globalize_path(test_path("height_invariants.json"))
	var file := FileAccess.open(census_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(census))
	file.close()
	var arguments: PackedStringArray = [ProjectSettings.globalize_path("res://tools/height_invariants.py"), census_path, "--world=" + world,
		"--map=" + map_path, "--json=" + report_path]
	var printed: Array = []
	var code: int = OS.execute("python3", arguments, printed, true)
	print(str(printed[0]) if not printed.is_empty() else "")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(report_path))
	check(code == 0 and parsed is Dictionary, "tools/height_invariants.py ran (exit %d)" % code)
	if not parsed is Dictionary:
		end_test(1)
		return
	var report: Dictionary = parsed
	var contract: Dictionary = report["contract"]
	check(int(contract["plates"]["off"]) == 0 and int(contract["plates"]["checked"]) > 0,
		"every plate's floor reads exactly at its centre: %d off of %d %s" % [contract["plates"]["off"], contract["plates"]["checked"], (contract["plates"]["rows"] as Array).slice(0, 6)])
	check(int(contract["floors"]["off"]) == 0 and int(contract["floors"]["checked"]) > 0,
		"every room stood on the world's land reads its drawn floor on the grid: %d off of %d %s" % [contract["floors"]["off"], contract["floors"]["checked"], (contract["floors"]["rows"] as Array).slice(0, 6)])
	check(int(contract["steps"]["off"]) == 0,
		"every room of a stepped terrace stands at its plate's floor: %d off of %d %s" % [contract["steps"]["off"], contract["steps"]["checked"], (contract["steps"]["rows"] as Array).slice(0, 6)])
	print("Height invariants smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
