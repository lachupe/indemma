# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var failed: bool = false

func run() -> void:
	var key: String = BakeFolder.WORLD_FINE_ENV
	var kept: String = OS.get_environment(key)
	var was_set: bool = OS.has_environment(key)
	OS.unset_environment(key)
	var seen: Variant = await BakedFixture.within(test_path("fixture-a"), func() -> String: return OS.get_environment(key))
	check_eq(seen, test_path("fixture-a"), "the body reads the fixture's folder")
	check(not OS.has_environment(key), "an unset folder is unset again after the body")
	await BakedFixture.within(test_path("fixture-b"), failing_body.bind(key))
	check(not OS.has_environment(key), "a body that fails part way after a frame leaves it unset")
	OS.set_environment(key, test_path("outer"))
	await BakedFixture.within(test_path("fixture-c"), failing_body.bind(key))
	check_eq(OS.get_environment(key), test_path("outer"), "a body that fails leaves the folder it found")
	var inner: Variant = await BakedFixture.within(test_path("fixture-d"), func() -> String:
		return await BakedFixture.within(test_path("fixture-e"), func() -> String: return OS.get_environment(key)))
	check_eq(inner, test_path("fixture-e"), "a nested call reads its own folder")
	check_eq(OS.get_environment(key), test_path("outer"), "and both restore in turn")
	if was_set:
		OS.set_environment(key, kept)
	else:
		OS.unset_environment(key)
	await _check_keys()
	_check_failed_run()
	end_test(1 if failed else 0)

func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _check_failed_run() -> void:
	DirAccess.make_dir_recursive_absolute(test_path("run-cache"))
	var folder: String = test_path("run-cache").path_join("key")
	var done: Callable = func(at: String) -> bool: return FileAccess.file_exists(at.path_join("table.json"))
	var missing: String = test_path("no-such-map.json")
	var failing: Callable = func(making: String) -> String:
		_write_text(making.path_join("table.json"), "half")
		return BakedFixture.python(BakedFixture.ROOMS_STEP, ["--in=" + ProjectSettings.globalize_path(missing),
			"--out=" + ProjectSettings.globalize_path(making.path_join("out.json"))])
	var good: Callable = func(making: String) -> String:
		_write_text(making.path_join("table.json"), "whole")
		return ""
	var why: String = BakedFixture.cached(folder, done, failing)
	check(why.contains("FileNotFoundError") and why.contains(missing.get_file()), "a failed run tells Python's own error: %s" % why)
	check(DirAccess.get_directories_at(test_path("run-cache")).is_empty(), "and nothing of it is kept")
	check_eq(BakedFixture.cached(folder, done, good), "", "a later good run with the same key works")
	check_eq(FileAccess.get_file_as_string(folder.path_join("table.json")), "whole", "and its output is what is kept")
	DirAccess.remove_absolute(folder.path_join("table.json"))
	_write_text(folder.path_join("left.txt"), "broken")
	check_eq(BakedFixture.cached(folder, done, good), "", "a broken folder already in the cache is replaced")
	var replaced: bool = done.call(folder)
	check(replaced and not FileAccess.file_exists(folder.path_join("left.txt")), "by the good run's folder alone")

func _check_keys() -> void:
	var covered: Array[String] = BakedFixture.code_files().filter(func(path: String) -> bool: return path.begins_with("res://data/house_kit/plots/"))
	check(not covered.is_empty(), "the fixture world's key covers the plot house designs, so a world made without a house is not reused once its design exists")
	var dir_a: String = test_path("land-key-a")
	var dir_b: String = test_path("land-key-b")
	DirAccess.make_dir_recursive_absolute(dir_a)
	DirAccess.make_dir_recursive_absolute(dir_b)
	_write_text(dir_a.path_join(BakeFolder.WORLD), "{}")
	_write_text(dir_b.path_join(BakeFolder.WORLD), "{}")
	var key_a: String = BakedFixture.land_key(dir_a)
	var key_b: String = BakedFixture.land_key(dir_b)
	check(key_a != key_b, "land_key distinguishes different folders with identical files")
	_write_text(dir_a.path_join(BakeFolder.HEIGHTS), "{\"rooms\":{}}")
	var key_heights: String = BakedFixture.land_key(dir_a)
	check(key_heights != key_a, "land_key changes when heights.json is added")
	_write_text(dir_a.path_join(BakeFolder.WAYS), "ways-a")
	var key_ways: String = BakedFixture.land_key(dir_a)
	check(key_ways != key_heights, "land_key changes when ways.json.gz is added")
	_write_text(dir_a.path_join(BakeFolder.WORLD), "{\"surface\":{\"mask\":{\"file\":\"surface_mask.bin\"},\"cuts\":{\"file\":\"cuts.bin\"},\"water\":{\"runs\":\"water.bin\"}}}")
	BakedFixture.twin(dir_a.path_join(BakeFolder.WORLD))
	_write_text(dir_a.path_join("surface_mask.bin"), "mask-1")
	_write_text(dir_a.path_join("cuts.bin"), "cuts-1")
	_write_text(dir_a.path_join("water.bin"), "water-1")
	var key_nested: String = BakedFixture.land_key(dir_a)
	_write_text(dir_a.path_join("cuts.bin"), "cuts-2")
	var key_nested_changed: String = BakedFixture.land_key(dir_a)
	check(key_nested_changed != key_nested, "land_key hashes nested surface.cuts.file binaries")
	_write_text(dir_a.path_join("surface_mask.bin"), "mask-2")
	var key_mask_changed: String = BakedFixture.land_key(dir_a)
	check(key_mask_changed != key_nested_changed, "land_key hashes nested surface.mask.file binaries")
	_write_text(dir_a.path_join("water.bin"), "water-2")
	check(BakedFixture.land_key(dir_a) != key_mask_changed, "land_key hashes nested surface.water.runs binaries")
	var dir_implicit: String = test_path("land-key-implicit")
	DirAccess.make_dir_recursive_absolute(dir_implicit)
	_write_text(dir_implicit.path_join(BakeFolder.WORLD), "{\"height_fine\":{},\"land_cells\":{},\"surface\":{\"mask\":{},\"cuts\":{},\"faces\":{},\"cover\":{},\"water\":{\"runs_count\":1},\"water_sheet\":{\"runs_count\":1}}}")
	BakedFixture.twin(dir_implicit.path_join(BakeFolder.WORLD))
	var implicit_files: Array[String] = ["height_fine.bin", "land_cells.bin", "surface_mask.bin", "cuts.bin", "faces.bin", "cover.bin", "water.json", "water.bin", "water_sheet.bin"]
	for name: String in implicit_files:
		_write_text(dir_implicit.path_join(name), name + "-1")
	var key_implicit: String = BakedFixture.land_key(dir_implicit)
	for name: String in implicit_files:
		_write_text(dir_implicit.path_join(name), name + "-2")
		var key_next: String = BakedFixture.land_key(dir_implicit)
		check(key_next != key_implicit, "land_key hashes implicit fallback %s when world.json omits its filename" % name)
		key_implicit = key_next
	var sample: String = dir_a.path_join("sample.txt")
	_write_text(sample, "one")
	var hash_one: String = BakedFixture._key_of([sample])
	_write_text(sample, "two")
	var hash_two: String = BakedFixture._key_of([sample])
	check(hash_one != hash_two, "_key_of hashes file contents directly without an mtime memo")
	var map_dir: String = SeedMaps.write(test_path("broken-land-map"), SeedMaps.room("1", "1", "Square", Vector3i.ZERO, "CITY"))
	var broken_land: String = test_path("broken-land-dir")
	DirAccess.make_dir_recursive_absolute(broken_land)
	_write_text(broken_land.path_join(BakeFolder.WORLD), "{}")
	var out_dir: String = test_path("broken-land-out")
	var err: String = BakedFixture.bake(map_dir, "", out_dir, [], broken_land)
	check(not err.is_empty() and err.contains("exit"), "broken explicit land fails loudly instead of falling back: %s" % err)
	var stale_found: String = test_path("stale-found.json")
	_write_text(stale_found, "{\"schema\":4,\"world\":\"mume\",\"found\":{\"tool\":1,\"rules\":\"stale\"},\"spaces\":{}}")
	var found_out: String = test_path("derived-found-out")
	DirAccess.make_dir_recursive_absolute(found_out)
	var derived: Dictionary = BakedFixture._derive_found(map_dir, "", [stale_found], found_out)
	check(not derived.has("error"), "custom stale found layer derives cleanly: %s" % str(derived.get("error", "")))
	var derived_layers: Array = derived.get("layers", [])
	var temp_found: String = str(derived.get("temp", ""))
	check(not temp_found.is_empty() and derived_layers.has(temp_found), "derived temp found layer is placed in effective stack")
	check(not derived_layers.has(stale_found), "custom stale found layer is replaced by role instead of remaining in stack")
	if not temp_found.is_empty():
		DirAccess.remove_absolute(temp_found)
	var bank_map := MapCatalogue.new()
	check(bank_map.load_map(map_dir), bank_map.error)
	BakedFixture.land(bank_map.layout, func(_x: int, _y: int) -> float: return 2.0, [], {"1": ["", "", "rock", ""]})
	check_eq(BakedFixture.layout(bank_map), "", "nonempty sampled side banks round-trip through Python layout hydration")
	await _check_cuts_and_memory_surface(map_dir, dir_a)

func _flat_surface(level: float) -> WorldSurfaceScript:
	var surface := WorldSurfaceScript.new()
	surface.west = -2
	surface.east = 2
	surface.south = -2
	surface.north = 2
	surface.width = 5
	surface.height = 5
	surface.texels = 2
	var coarse := Image.create_empty(surface.width * 2, surface.height * 2, false, Image.FORMAT_RH)
	coarse.fill(Color(level, 0.0, 0.0))
	surface.heights = coarse
	var fine := Image.create_empty(surface.width * WorldSurfaceScript.FINE_PER_CELL, surface.height * WorldSurfaceScript.FINE_PER_CELL, false, Image.FORMAT_RH)
	fine.fill(Color(level, 0.0, 0.0))
	surface.fine = fine
	BakedFixture.whole_land(surface)
	surface.loaded = true
	return surface

func _check_cuts_and_memory_surface(map_dir: String, dir_a: String) -> void:
	var cuts_kept: String = OS.get_environment(BakeFolder.CUTS_ENV)
	var cuts_was: bool = OS.has_environment(BakeFolder.CUTS_ENV)
	OS.unset_environment(BakeFolder.CUTS_ENV)
	var key_cuts_on: String = BakedFixture.land_key(dir_a)
	OS.set_environment(BakeFolder.CUTS_ENV, "off")
	var key_cuts_off: String = BakedFixture.land_key(dir_a)
	if cuts_was:
		OS.set_environment(BakeFolder.CUTS_ENV, cuts_kept)
	else:
		OS.unset_environment(BakeFolder.CUTS_ENV)
	check(key_cuts_on != key_cuts_off, "land_key changes when MUME_CUTS toggles")
	await BakedFixture.within(test_path("no-such-land-folder"), func() -> void:
		var mem_map := MapCatalogue.new()
		check(mem_map.load_map(map_dir), mem_map.error)
		var low_surface: WorldSurfaceScript = _flat_surface(17.5)
		LandRead.take_land(mem_map.layout, low_surface.height_at)
		check_eq(BakedFixture.layout(mem_map), "", "in-memory fine surface without bake_dir hydrates without touching BakeFolder.folder()")
		var low_floor: float = mem_map.layout.ground.room_floor("1")
		check(is_equal_approx(low_floor, 17.5), "in-memory fine surface height is used (got %s)" % str(low_floor))
		var high_surface: WorldSurfaceScript = _flat_surface(42.5)
		LandRead.take_land(mem_map.layout, high_surface.height_at)
		check_eq(BakedFixture.layout(mem_map), "", "updated in-memory fine surface recomputes layout")
		var high_floor: float = mem_map.layout.ground.room_floor("1")
		check(is_equal_approx(high_floor, 42.5), "updated in-memory fine surface height invalidates cache (got %s)" % str(high_floor))
		high_surface.fine = null
		var broken_err: String = BakedFixture.layout(mem_map)
		check(not broken_err.is_empty(), "fine ground with missing surface fine image is refused instead of falling back to BakeFolder.folder()"))

func failing_body(key: String) -> bool:
	await process_frame
	OS.set_environment(key, test_path("elsewhere"))
	for step: int in range(3):
		if step == 1:
			return false
	return true
