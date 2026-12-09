# tier: fast
extends "res://tests/test_support.gd"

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
	end_test(1 if failed else 0)

func failing_body(key: String) -> bool:
	await process_frame
	OS.set_environment(key, test_path("elsewhere"))
	for step: int in range(3):
		if step == 1:
			return false
	return true
