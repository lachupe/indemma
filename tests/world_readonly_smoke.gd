# tier: fast
# world: readonly
extends "res://tests/test_support.gd"

const FixtureSmoke = preload("res://tests/ground_model_fixture_smoke.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var surface: WorldSurfaceScript = FixtureSmoke.fixture_surface()
var map_path: String = ProjectSettings.globalize_path(FixtureSmoke.FIXTURE_MAP)

func options() -> LayoutPipeline.Options:
	var opts := LayoutPipeline.Options.new()
	opts.check_edits = false
	opts.use_rules_cache = false
	opts.surface = surface
	return opts

func lay(opts: LayoutPipeline.Options) -> LayoutPipeline.LayoutResult:
	var layers: Array[String] = [FixtureSmoke.FIXTURE_LAYER]
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, layers, opts)
	LayoutPipeline.commit(laid)
	return laid

func expect_script_error(mutation: Callable, what: String) -> void:
	var before: int = _script_errors.count
	mutation.call()
	check(_script_errors.count == before + 1, "%s is a SCRIPT ERROR at once" % what)
	_script_errors.count = before

func run() -> void:
	check(world_readonly and LayoutPipeline.shared_world(), "the header `# world: readonly` turns the held world on")
	LayoutPipeline.release_held()
	var first: LayoutPipeline.LayoutResult = lay(options())
	check(first.error.is_empty(), "the fixture is laid out: %s" % first.error)
	if not first.error.is_empty():
		end_test(1)
		return
	check(first.held and is_same(LayoutPipeline.held_world(), first), "a committed load is the world the process holds")
	var second: LayoutPipeline.LayoutResult = lay(options())
	check(is_same(second, first) and is_same(second.layout, first.layout) and is_same(second.catalogue, first.catalogue),
		"the next read-only load of the same map, layers and options is the first's world, not laid out again")
	var ledged: LayoutPipeline.Options = options()
	ledged.plan_ledges = true
	var other: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, [FixtureSmoke.FIXTURE_LAYER] as Array[String], ledged)
	check(other.error.is_empty() and not is_same(other, first), "other options lay a world of their own out")
	var room: String = str(first.catalogue.rooms.keys()[0])
	var entry: Dictionary = first.overlay.room_entry(room)
	expect_script_error(func() -> void: first.overlay.set_room_entry(room, {"note": "moved"}), "an edit of the held world's overlay")
	check(first.overlay.room_entry(room) == entry, "and the entry stays as it was")
	expect_script_error(func() -> void: LayoutPipeline.relayout(first.catalogue, first.overlay), "laying the held world out again")
	expect_script_error(func() -> void: first.catalogue.open_skies["0"] = true, "a write to the held catalogue's facts")
	check(LayoutPipeline.held_change().is_empty() and is_same(LayoutPipeline.held_world(), first),
		"a world nobody changed stays held after a test")
	var space: StringName = SpaceRead.space_ids(first.layout)[0]
	var record: Dictionary = first.layout.space(space)
	var display: Variant = record.get("display", "")
	record["display"] = "changed behind the guards"
	var changed: String = LayoutPipeline.held_change()
	check(not changed.is_empty(), "a change behind the guards is found at the end of the test that made it")
	check(LayoutPipeline.held_world() == null, "and the changed world is held no more")
	record["display"] = display
	check(not is_same(lay(options()), first), "the test after it lays its own world out")
	LayoutPipeline.release_held()
	OS.set_environment("INDEMMA_SHARE_WORLD", "0")
	var alone: LayoutPipeline.LayoutResult = lay(options())
	check(not alone.held and LayoutPipeline.held_world() == null and not is_same(lay(options()), alone),
		"a test without the header gets a world of its own at every load")
	OS.set_environment("INDEMMA_SHARE_WORLD", "1")
	end_test(0)
