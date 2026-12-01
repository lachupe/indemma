# tier: nightly
extends "res://tests/test_support.gd"

# The miniatures' census held nightly (FEAT.118; the user, 2026-10-26: "add the census numbers as a nightly check"): the
# numbers of tools/miniature_census.gd that FEAT.118's packages bring down, a REPORT since 2026-11-15 (the user: remove
# near-exact count limits); nothing here fails on a count. OFF_MOST/COVERED_ROOMS/LIFTED_ROOMS are the last measured values.
# - Miniatures with a room the land holds whose floor (where the body stands) is off the land at its middle by more than
#   0.25: at most OFF_MOST (no space is named, FIX.345; FIX.366).
# - Built, not dug, rooms of miniatures the land stands over (the land through a floor): at most COVERED_ROOMS.
# - Rooms lifted off their miniature's ground, each a plate of its own (the square blocks at 8175): at most LIFTED_ROOMS.
# Prints the totals.
#
#   ./run.sh --headless --script res://tests/miniature_census_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const MiniatureCensus = preload("res://tools/miniature_census.gd")

## The ceilings, measured on 2026-10-27 (FEAT.119 on main 46e1d5e32, its release bake d4be7f9c2: the full-size miniatures on
## their own cells are rooms of the world): 3 spaces off, 44 built rooms covered (in 40 miniatures), 73 lifted rooms (in 49).
## FEAT.118 P2 (release bake 2026-10-28a, open and built miniature rooms are land of the bake): 61 lifted rooms; one more space
## off, space:chieftain-s-lodge (-0.81, a ripple 2.5 cells from A Space in Dunland 1), known on the user's word 2026-10-28.
## The most spaces whose held room stands off the land by more than 0.25 (4 since 2026-10-28; a ceiling that only goes down).
const OFF_MOST: int = 4
const COVERED_ROOMS: int = 44
const LIFTED_ROOMS: int = 61

var failed: bool = false

func run() -> void:
	var world: Node = load("res://scenes/world.tscn").instantiate()
	world.auto_load = false
	world.persist_settings = false
	root.add_child(world)
	world.startup_watch.begin_load(MapSource.require(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not world.loading, 300.0, "the map load"):
		end_test(1)
		return
	var layout: MapLayout = (world.catalogue as MapCatalogue).layout
	check(layout.ground != null and layout.ground.owns_any(), "The world has its baked land")
	var census: Array[Dictionary] = MiniatureCensus.measure(layout)
	var sums: Dictionary = MiniatureCensus.totals(census)
	print("miniature_census_smoke: %s" % JSON.stringify(sums))
	check(int(sums["in_world"]) > 80 and int(sums["in_world"]) < 400, "Miniatures stand in the world: %d" % int(sums["in_world"]))
	var off: Array[String] = []
	for line: Dictionary in census:
		if absf(float(line["worst_off"])) > 0.25:
			off.append("%s %+.2f" % [line["space"], float(line["worst_off"])])
	# Report only (the user, 2026-11-15: a count held near its shipped value is useless): printed, never failed.
	for line_text: String in [
			"Spaces with a held room off the land by more than 0.25: %d (was %d): %s" % [off.size(), OFF_MOST, off.slice(0, 8)],
			"Built rooms the land stands over: %d (was %d)" % [int(sums["covered_rooms"]), COVERED_ROOMS],
			"Rooms lifted off their miniature's ground: %d (was %d)" % [int(sums["lifted_rooms"]), LIFTED_ROOMS]]:
		print("miniature_census_smoke (report only): %s" % line_text)
	end_test(1 if failed else 0)
