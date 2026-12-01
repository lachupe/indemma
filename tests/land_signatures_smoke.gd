# tier: map
extends "res://tests/test_support.gd"

# The land-loaded equivalence check (tools/land_signatures.gd, TODO T.11) on a small box of the real map, so that the
# check itself is not vacuous:
#
# - the world loaded as the tool loads it has its land (MapLayout.has_land()); tools/room_signatures.gd's load has
#   none, which is why a land-aware change cannot cite it;
# - the tool's lines of the box's rooms, every one built, are the same twice over in one process, and a file of them
#   read back compares as equal (compare() says 0 differ);
# - in the box at least one room eases to the land (TerrainFacts.eases(), and a land_edge() to go with it) and at
#   least one stands on a face against the land (an F among its sides): the two things the check is for;
# - TerrainFacts.land_side() and what is built agree: a FACED side with nobody across is a face against the land or
#   a plinth, a MERGED one neither;
# - compare() does see a difference: a line with one field changed, a room left out.
#
# The box (CELLS) lies in Mirkwood by the Old Forest Road, ravines and a ruin in it: 125 rooms on 2026-10-02, 105
# easing. Its counts are printed, not frozen: the land is re-baked from time to time.
#
#   ./run.sh --headless --script tests/land_signatures_smoke.gd -- --map=/path/to/arda.xml

const LandSignatures = preload("res://tools/land_signatures.gd")
const MapSource = preload("res://tests/map_source.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## The cells of level 0 the test signs: x 542 to 553, y -86 to -68.
const CELLS := Rect2i(542, -86, 12, 19)

var failed: bool = false

func run() -> void:
	var map_path: String = MapSource.require()
	check(not map_path.is_empty(), "The test needs --map")
	if map_path.is_empty():
		end_test(1)
		return
	# Kept to the end: the layout's land is a Callable into world["surface"] (LandSignatures.load_world()).
	var world: Dictionary = LandSignatures.load_world(map_path, MapSource.layers())
	check(not world.has("error"), "The real map loads: %s" % world.get("error", ""))
	if world.has("error"):
		end_test(1)
		return
	var catalogue: MapCatalogue = world["catalogue"]
	var overlay: MapOverlay = world["overlay"]
	check(catalogue.layout.has_land(), "The world has its land: %s" % world["land"])
	var levels: Array[int] = [0]
	var ids: Array[String] = LandSignatures.listed(catalogue, levels, CELLS)
	check(ids.size() >= 50, "The box holds rooms: %d" % ids.size())
	check(LandSignatures.listed(catalogue, levels, CELLS, 10).size() == 10, "--rooms=10 lists ten of them")
	var some: Array[String] = LandSignatures.sample(catalogue, ids, 20)
	check(some.size() == 20 and some == LandSignatures.sample(catalogue, ids, 20), "The sample is 20 rooms, the same twice: %d" % some.size())
	var first: PackedStringArray = LandSignatures.collect(catalogue, overlay, ids, ids, self)
	var second: PackedStringArray = LandSignatures.collect(catalogue, overlay, ids, ids, self)
	check(first.size() == ids.size() and first == second, "The lines are the same twice in one process: %d and %d lines" % [first.size(), second.size()])
	var rooms: Dictionary = LandSignatures.parse(first)
	check(rooms.size() == ids.size(), "Every line reads back as a room: %d of %d" % [rooms.size(), ids.size()])
	var easing: int = 0
	var edged: int = 0
	var faced: int = 0
	var built: int = 0
	for id: String in rooms:
		var row: Dictionary = rooms[id]
		easing += 1 if str(row["eases"]) == "1" else 0
		edged += 1 if str(row["land_edge"]) != LandSignatures.NOT_BUILT else 0
		faced += 1 if str(row["sides"]).contains("F") else 0
		built += 1 if str(row["signature"]) != LandSignatures.NOT_BUILT else 0
	print("Land signatures: %d rooms in the box, %d ease, %d with a land edge, %d with a face against the land" % [rooms.size(), easing, edged, faced])
	check(built == ids.size(), "Every room of the box was built and signed: %d of %d" % [built, ids.size()])
	# Cut (step 2b): "at least one room of the box eases to the land" and "at least one stands on a face against the
	# land". Since step 2b the world's storey 0 is the grid's: no eased edge and no face on a cell line is drawn for
	# world rooms (TerrainFacts.eases() false, land_side() NONE). Faces and bands come back with the bake, step 3/4.
	check(edged >= 1, "At least one has a land edge to ease to: %d" % edged)
	# Cut (step 2b): the FACED/MERGED sides of TerrainFacts.land_side() agreeing with the built F/P letters. For rooms
	# of the world's storey 0 land_side() is NONE since step 2b (the grid has no face on a cell line), so there is no
	# side to compare; the faces by the bake's bands and cliffs are re-established in step 3/4.
	var faced_sides: int = 0
	var merged_sides: int = 0
	for id: String in ids:
		for side: int in range(4):
			var meets: int = TerrainFacts.land_side(catalogue, id, side)
			if meets == TerrainFacts.FACED:
				faced_sides += 1
			elif meets != TerrainFacts.NONE:
				merged_sides += 1
	print("Land signatures: %d sides FACED, %d MERGED by TerrainFacts.land_side()" % [faced_sides, merged_sides])
	# A file of the lines read back, as --against reads it.
	var path: String = test_path("land_signatures_smoke.tsv")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(LandSignatures.header(levels, ids.size(), ids.size()) + "\n".join(first) + "\n")
	file.close()
	var stored: Dictionary = LandSignatures.read(path)
	check(not stored.has("error"), "The file reads back: %s" % stored.get("error", ""))
	var same: Dictionary = LandSignatures.compare(stored.get("rooms", {}), LandSignatures.parse(second))
	check(int(same["compared"]) == ids.size() and int(same["differing"]) == 0 and int(same["built_both"]) == ids.size(),
		"Against its own file nothing differs: %d compared, %d differ" % [int(same["compared"]), int(same["differing"])])
	# And it does see a difference: one room's eases turned over, one room left out, one not built on one side.
	var changed: Dictionary = LandSignatures.parse(second)
	var turned: String = ids[0]
	(changed[turned] as Dictionary)["eases"] = "0" if str((changed[turned] as Dictionary)["eases"]) == "1" else "1"
	changed.erase(ids[1])
	(changed[ids[2]] as Dictionary).merge(LandSignatures.not_built(), true)
	var seen: Dictionary = LandSignatures.compare(stored.get("rooms", {}), changed)
	check(int(seen["differing"]) == 2 and int((seen["by_field"] as Dictionary).get("eases", 0)) == 1 and int(seen["built_one"]) == 1,
		"A changed field and a missing room are two rooms that differ, a room built on one side only is not: %s" % seen)
	var told: PackedStringArray = seen["lines"]
	check(told.size() == 2 and (told[0].contains(" %s " % turned) or told[1].contains(" %s " % turned)), "The differing room is named: %s" % [told])
	check(LandSignatures.read(test_path("land_signatures_smoke_none.tsv")).has("error"), "A file that is not there is an error, not an empty set")
	print("Land signatures smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
