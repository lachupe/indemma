# tier: fast
extends "res://tests/test_support.gd"

# The model files learned by area (KitMisses, FIX.578): what the kits read cold is kept under its area and asked for
# again ahead of a room of that area; the list stays bounded (AREA_MOST an area, ALL_MOST in all), forgets what was not
# met for FORGET_AFTER starts and what no longer exists, and survives a restart. No map, headless.
#
#   ./run.sh --headless --script tests/kit_misses_smoke.gd

var failed: bool = false
const FILE: String = "res://tests/kit_misses_smoke.gd"   # a file that exists, as a learned model's would

func run() -> void:
	var misses := KitMisses.new()
	misses.path = ""
	misses.begin()
	misses.note("Bree", FILE)
	misses.note("Bree", FILE)
	check(misses.files_of("Bree") == PackedStringArray([FILE]), "a cold read learned once under its area")
	check(misses.files_of("Fornost").is_empty(), "another area learns nothing from it")
	for k: int in range(KitMisses.AREA_MOST + 5):
		misses.note("Bree", "res://made/up_%d.glb" % k)
	check(misses.files_of("Bree").size() == KitMisses.AREA_MOST, "an area holds AREA_MOST files at most: %d" % misses.files_of("Bree").size())
	for area: int in range(KitMisses.ALL_MOST / KitMisses.AREA_MOST + 3):
		for k: int in range(KitMisses.AREA_MOST):
			misses.note("area_%d" % area, "res://made/%d_%d.glb" % [area, k])
	check(misses.count() <= KitMisses.ALL_MOST, "the list holds ALL_MOST files at most: %d" % misses.count())
	# A restart: kept, the gone files dropped, a file not met for FORGET_AFTER starts forgotten.
	var kept := KitMisses.new()
	kept.path = test_path("kit_misses_smoke.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept.path))
	kept.begin()
	kept.note("Bree", FILE)
	kept.note("Bree", "res://made/gone.glb")
	kept.save(0, true)
	var again := KitMisses.new()
	again.path = kept.path
	again.begin()
	check(again.files_of("Bree") == PackedStringArray([FILE]), "kept over a restart, the gone file dropped: %s" % str(again.files_of("Bree")))
	for k: int in range(KitMisses.FORGET_AFTER + 1):
		again.save(0, true)
		again.begin()
	check(again.files_of("Bree").is_empty(), "forgotten after %d starts without it" % KitMisses.FORGET_AFTER)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept.path))
	print("kit_misses_smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)
