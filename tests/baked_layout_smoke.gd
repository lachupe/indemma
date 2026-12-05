# tier: fast
extends "res://tests/test_support.gd"

const FixtureSmoke = preload("res://tests/ground_model_fixture_smoke.gd")


func run() -> void:
	var opts := LayoutPipeline.Options.new()
	opts.check_edits = false
	opts.use_rules_cache = false
	opts.surface = FixtureSmoke.fixture_surface()
	var layers: Array[String] = [FixtureSmoke.FIXTURE_LAYER]
	var map_path: String = ProjectSettings.globalize_path(FixtureSmoke.FIXTURE_MAP)
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, layers, opts)
	check(laid.error.is_empty(), "the fixture is laid out: %s" % laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	LayoutPipeline.commit(laid)
	check(not laid.layout.frames.spaces.is_empty(), "the fixture holds spaces: %d" % laid.layout.frames.spaces.size())
	var text: String = JSON.stringify(BakedLayout.state_of(laid.catalogue), "", true, true)
	var state: Variant = JSON.parse_string(text)
	check(state is Dictionary, "the baked layout is JSON")
	var fresh := LayoutPipeline.LayoutResult.new()
	fresh.catalogue = MapCatalogue.new()
	check(fresh.catalogue.load_map(map_path), "the fixture reads again")
	fresh.layout = fresh.catalogue.layout
	LayoutLand.set_land(fresh.layout, opts.surface.height_at)
	var why: String = BakedLayout.fill(fresh.catalogue, state)
	check(why.is_empty(), "the baked layout fills the holders: %s" % why)
	var before: PackedStringArray = LayoutPipeline.fingerprint_lines(laid)
	var after: PackedStringArray = LayoutPipeline.fingerprint_lines(fresh)
	var differing: Array[String] = []
	for i: int in mini(before.size(), after.size()):
		if before[i] != after[i]:
			differing.append("%s / %s" % [before[i], after[i]])
	check(before.size() == after.size() and differing.is_empty(), "every room and space stands where the bake laid it: %d of %d lines differ %s" % [
		differing.size(), before.size(), differing.slice(0, 5)])
	for id: String in laid.catalogue.rooms:
		if laid.layout.fall_cell(id) != fresh.layout.fall_cell(id) or laid.layout.storey_of(id) != fresh.layout.storey_of(id) \
				or laid.layout.rect_of(id) != fresh.layout.rect_of(id) or laid.layout.beside(id, 0) != fresh.layout.beside(id, 0):
			differing.append(id)
	check(differing.is_empty(), "the game's queries answer as the bake's layout: %s" % [differing.slice(0, 5)])
	check(not BakedLayout.fill(fresh.catalogue, {}).is_empty(), "no baked layout is said, never laid out live")
	end_test(0)
