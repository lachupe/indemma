# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	var key: String = BakeFolder.WORLD_FINE_ENV
	var kept: String = OS.get_environment(key)
	var was_set: bool = OS.has_environment(key)
	OS.unset_environment(key)
	var seen: Variant = await BakedFixture.within("user://fixture-a", func() -> String: return OS.get_environment(key))
	check_eq(seen, "user://fixture-a", "the body reads the fixture's folder")
	check(not OS.has_environment(key), "an unset folder is unset again after the body")
	await BakedFixture.within("user://fixture-b", failing_body.bind(key))
	check(not OS.has_environment(key), "a body that fails part way after a frame leaves it unset")
	OS.set_environment(key, "user://outer")
	await BakedFixture.within("user://fixture-c", failing_body.bind(key))
	check_eq(OS.get_environment(key), "user://outer", "a body that fails leaves the folder it found")
	var inner: Variant = await BakedFixture.within("user://fixture-d", func() -> String:
		return await BakedFixture.within("user://fixture-e", func() -> String: return OS.get_environment(key)))
	check_eq(inner, "user://fixture-e", "a nested call reads its own folder")
	check_eq(OS.get_environment(key), "user://outer", "and both restore in turn")
	if was_set:
		OS.set_environment(key, kept)
	else:
		OS.unset_environment(key)
	end_test(1 if failed else 0)

func failing_body(key: String) -> bool:
	await process_frame
	OS.set_environment(key, "user://elsewhere")
	for step: int in range(3):
		if step == 1:
			return false
	return true
