# tier: map
extends "res://tests/test_support.gd"

# One wall dressing per complex (ComplexRule, FIX.537; the user, 2026-11-15: "Blue mountains is one complex, more or less. It shouldn't
# change dressing that easily."), and a cave dressed as a cave (FIX.803; the user, 2026-12-02: "There should be no such strange limits.
# If the rooms are read and peoven to be caves - dress them as caves, though in BM likely hewn, very straight lines, rough but flat
# floor and rough ceiling. Manual overrides may correct that"), over the shipped map (tools/dressing_census.gd). For every walled room
# of every complex, as resolve() dresses it (MasonryRule.of(), the one owner):
#
# - a complex room wears its people's kit (or that kit ruined, defiled or cut) and no wall look of its own;
# - a room its words or type prove a cave wears the cave: the natural rock with no kit, or, where the complex's people cut their
#   stone, their cut rock (hewn: straight walls, the cut ceiling) -- never the people's built kit;
# - a hand's `masonry: natural` keeps a cave the mountain's own rock, not cut;
# - no natural room stands on a built floor.
#
# No share or count limit: how many rooms are caves is the map's, not the test's (the share ratchet was removed, FIX.803).
#
#   ./run.sh --headless --script tests/dressing_rule_smoke.gd -- --map=$(tools/store_paths.py map)

const Census = preload("res://tools/dressing_census.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.layers())
	if loaded.has("error"):
		check(false, "The map loads: %s" % loaded["error"])
		end_test(1)
		return
	var report: Dictionary = Census.census(loaded["catalogue"], loaded["overlay"])
	check(not report.is_empty(), "The shipped overlay names a complex")
	for area: String in report:
		var row: Dictionary = report[area]
		print("%s: %d walled rooms, complex %d %s, natural %d, own %d (share not the complex's %.4f, reported only)" % [area, row["rooms"],
			row["complex"], row["kits"], row["natural"], row["own"], row["other_share"]])
		check((row["mixed"] as Array).is_empty(), "Every room of %s wears what its verdict says (%d do not): %s" % [area,
			(row["mixed"] as Array).size(), (row["mixed"] as Array).slice(0, 6)])
	end_test(0)
