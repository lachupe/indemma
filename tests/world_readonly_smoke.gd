# tier: fast
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const FixtureSmoke = preload("res://tests/ground_model_fixture_smoke.gd")

var map_path: String = ProjectSettings.globalize_path(FixtureSmoke.FIXTURE_MAP)
var layers: Array[String] = [FixtureSmoke.FIXTURE_LAYER]

func expect_script_error(mutation: Callable, what: String) -> void:
	var before: int = _script_errors.count
	mutation.call()
	check(_script_errors.count == before + 1, "%s is a SCRIPT ERROR at once" % what)
	_script_errors.count = before

func run() -> void:
	check(world_readonly and ReadonlyWorld.shared(), "the header `# world: readonly` turns the held world on")
	ReadonlyWorld.release()
	var first: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path, layers)
	check(first.error.is_empty(), "the fixture is laid out: %s" % first.error)
	if not first.error.is_empty():
		end_test(1)
		return
	check(is_same(ReadonlyWorld.held(), first), "the world a read-only test loads is the one the process holds")
	var second: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path, layers)
	check(is_same(second, first) and is_same(second.layout, first.layout) and is_same(second.catalogue, first.catalogue),
		"the next read-only load of the same map and layers is the first's world, not laid out again")
	var copy: String = OS.get_user_data_dir().path_join("world_readonly_other_layer.json")
	var written := FileAccess.open(copy, FileAccess.WRITE)
	written.store_string(FileAccess.get_file_as_string(FixtureSmoke.FIXTURE_LAYER))
	written.close()
	var other_layers: Array[String] = [copy]
	var other: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path, other_layers)
	check(other.error.is_empty() and not is_same(other, first), "another layer stack lays a world of its own out")
	DirAccess.remove_absolute(copy)
	first = ReadonlyWorld.laid(map_path, layers)
	var room: String = str(first.catalogue.room_table.ids()[0])
	var entry: Dictionary = first.overlay.room_entry(room)
	expect_script_error(func() -> void: first.overlay.set_room_entry(room, {"note": "moved"}), "an edit of the held world's overlay")
	check(first.overlay.room_entry(room) == entry, "and the entry stays as it was")
	expect_script_error(func() -> void: first.catalogue.open_skies["0"] = true, "a write to the held catalogue's facts")
	var name_before: String = first.catalogue.room_table.name_of(room)
	first.catalogue.room_table.set_name_of(room, "renamed")
	check(first.catalogue.room_table.is_sealed() and first.catalogue.room_table.name_of(room) == name_before, "a write to a room of the held catalogue is refused")
	check(ReadonlyWorld.held_change().is_empty() and is_same(ReadonlyWorld.held(), first),
		"a world nobody changed stays held after a test")
	var space: StringName = SpaceRead.space_ids(first.layout)[0]
	var record: Dictionary = first.layout.space(space)
	var display: Variant = record.get("display", "")
	record["display"] = "changed behind the guards"
	check(not ReadonlyWorld.held_change().is_empty(), "a change of the layout is found at the end of the test that made it")
	check(ReadonlyWorld.held() == null, "and the changed world is held no more")
	record["display"] = display
	var fresh: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path, layers)
	check(not is_same(fresh, first), "the test after it lays its own world out")
	fresh.catalogue.layout = MapLayout.new(fresh.catalogue)
	check(not ReadonlyWorld.held_change().is_empty() and ReadonlyWorld.held() == null,
		"laying the held world out again is found at the end of the test that did it")
	OS.set_environment(ReadonlyWorld.SHARE_ENV, "0")
	var alone: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path, layers)
	check(ReadonlyWorld.held() == null and not is_same(ReadonlyWorld.laid(map_path, layers), alone),
		"a test without the header gets a world of its own at every load")
	OS.set_environment(ReadonlyWorld.SHARE_ENV, "1")
	end_test(0)
