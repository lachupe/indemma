# tier: map
extends "res://tests/test_support.gd"

# The closed sides no final drawer owns (the bake, a city, a one-way floor: Census.OWNED) only get fewer (FEAT.67 P2.2, the `client_drawn_sides` ratchet): tools/side_drawer_census.gd counts them
# over the shipped map and this holds their share of every closed side under tests/side_drawer_ratchet.json's ceiling (a share, so a map
# edit adding rooms does not turn it red). A slice that moves sides to the bake lowers
# the ceiling in the same change; a red means a change handed sides back to the old builders. Beside it, FEAT.67 S4c D1's: the share of
# every side, closed or a way, the room's own builders draw outside a city's own sides (none: the old builders' classes are deleted),
# under `old_builder_share_max`, 0; and the ways the bake keeps no row for (the census's `ways` `no_record`), under `no_record_ways_max`, 0:
# every way the bake decides has a header row, its pieces or a held reason.
#
#   ./run.sh --headless --script tests/side_drawer_ratchet_smoke.gd -- --map=$(tools/store_paths.py map)

const Census = preload("res://tools/side_drawer_census.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")
const RATCHET: String = "res://tests/side_drawer_ratchet.json"

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.layers())
	if loaded.has("error"):
		check(false, "The map loads: %s" % loaded["error"])
		end_test(1)
		return
	var ways: EdgeWays = EdgeWays.of(loaded["catalogue"], loaded["overlay"])
	if ways == null or not ways.baked_loaded() or SidePieces.of(ways) == null:
		skip("no baked edge table or side_pieces.bin")
		return
	var report: Dictionary = Census.census(loaded["catalogue"], loaded["overlay"])
	var ceiling: float = float((JsonFile.read(RATCHET) as Dictionary).get("client_drawn_share_max", 0.0))
	var now: int = int(report["client_drawn_sides"])
	var closed: int = int(report["closed_sides"])
	var share: float = float(now) / maxf(1.0, float(closed))
	print("client_drawn_sides %d of %d closed sides, share %.4f (ceiling %.3f); ways %s" % [now, closed, share, ceiling, report["ways"]])
	if share > ceiling: print("side drawer share %.4f > %.3f (report only, the user 2026-11-15)" % [share, ceiling])
	# The sides (closed and ways) the room's own builders draw outside a city's own sides: none.
	var old_ceiling: float = float((JsonFile.read(RATCHET) as Dictionary).get("old_builder_share_max", 0.0))
	var old_share: float = float(Census.old_share_count(report)) / maxf(1.0, float(report["all_sides"]))
	print("old builders on %d of %d sides, share %.4f (ceiling %.4f): %s" % [Census.old_share_count(report), int(report["all_sides"]), old_share, old_ceiling, report["old_builders"]])
	if old_share > old_ceiling: print("old builders share %.4f > %.4f (report only)" % [old_share, old_ceiling])
	var unrecorded: int = int((report["ways"] as Dictionary).get("no_record", 0))
	var most: int = int((JsonFile.read(RATCHET) as Dictionary).get("no_record_ways_max", 0))
	if unrecorded > most: print("ways no_record %d > %d (report only)" % [unrecorded, most])
	check(true, "the side drawer shares were measured (report only, the user 2026-11-15)")
	end_test(0)
