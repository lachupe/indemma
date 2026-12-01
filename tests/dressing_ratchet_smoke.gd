# tier: map
extends "res://tests/test_support.gd"

# One wall dressing per complex (ComplexRule, FIX.537; the user, 2026-11-15: "Blue mountains is one complex, more or less. It shouldn't
# change dressing that easily."), over the shipped map (tools/dressing_census.gd):
#
# - the rule: no walled room of a complex is drawn in a third dressing -- a complex room wears its people's kit (or that kit ruined or
#   defiled) and no wall look of its own, a natural room the cave's rock with no kit (`mixed` is empty in every complex);
# - the ratchet: the share of a complex's walled rooms that are not in the complex's dressing stays under tests/dressing_ratchet.json's
#   ceiling for that complex (a share, so a map edit adding rooms does not move it; it only falls, never raise it), and a complex with
#   no ceiling of its own under `default_max`.
#
#   ./run.sh --headless --script tests/dressing_ratchet_smoke.gd -- --map=$(tools/store_paths.py map)

const Census = preload("res://tools/dressing_census.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")
const RATCHET: String = "res://tests/dressing_ratchet.json"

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
	var ratchet: Dictionary = JsonFile.read(RATCHET)
	var ceilings: Dictionary = ratchet.get("other_share_max", {})
	check(not report.is_empty(), "The shipped overlay names a complex")
	for area: String in report:
		var row: Dictionary = report[area]
		var ceiling: float = float(ceilings.get(area, ratchet.get("default_max", 0.0)))
		print("%s: %d walled rooms, complex %d %s, natural %d, own %d, other share %.4f (ceiling %.3f)" % [area, row["rooms"], row["complex"],
			row["kits"], row["natural"], row["own"], row["other_share"], ceiling])
		check((row["mixed"] as Array).is_empty(), "No room of %s is drawn in a third dressing: %s" % [area, row["mixed"]])
		check(float(row["other_share"]) <= ceiling, "The share of %s not in the complex's dressing stays under the ratchet (%.4f, at most %.3f)" % [
			area, row["other_share"], ceiling])
	end_test(0)
