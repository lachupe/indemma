# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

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
	_check_keys()
	end_test(1 if failed else 0)

func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _check_keys() -> void:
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
	var bank_map := MapCatalogue.new()
	check(bank_map.load_map(map_dir), bank_map.error)
	BakedFixture.land(bank_map.layout, func(_x: int, _y: int) -> float: return 2.0, [], {"1": ["", "", "rock", ""]})
	check_eq(BakedFixture.layout(bank_map), "", "nonempty sampled side banks round-trip through Python layout hydration")

func failing_body(key: String) -> bool:
	await process_frame
	OS.set_environment(key, test_path("elsewhere"))
	for step: int in range(3):
		if step == 1:
			return false
	return true
