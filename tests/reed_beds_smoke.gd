# tier: fast
extends "res://tests/test_support.gd"

# FEAT.91 package 12: a marsh's reed beds (TerrainDressing.reed_beds(); ADVICE-DRAWING.md 2.6: "a reed bed 3-5 deep ... dense clumps
# of 15-40"), and the river's banks read by the side kinds (MapPresentation.river_bank(), the bake's side_banks table).
# No map:
#   - a marsh room's beds: between REED_BEDS.x and .y clumps, never more than REED_MOST reeds, each reed chest high (REED_BED_TALL, its
#     scale for the kit's reed), inside the room, the same from the same seed;
#   - river_bank() reads the room's side of the bake's side_banks table, "" without a row.
#
#   ./run.sh --headless --script tests/reed_beds_smoke.gd

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var room := MapRoomView.new()
	room.set_meta(TerrainDressing.BORDER_OPEN, [])
	var counts: Array[int] = []
	for seed: int in [11, 12]:
		var groups: Dictionary[String, Array] = {}
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		TerrainDressing.reed_beds(groups, room, rng, 1.0)
		var reeds: Array = groups.get("reed", [])
		counts.append(reeds.size())
		var inside: bool = true
		for pose: Variant in reeds:
			var at: Vector3 = (pose as Transform3D).origin
			inside = inside and absf(at.x) <= Grid.SIZE * 0.5 and absf(at.z) <= Grid.SIZE * 0.5
		check(reeds.size() >= TerrainDressing.REED_CLUMP.x and reeds.size() <= TerrainDressing.REED_MOST,
			"seed %d: a marsh's beds hold %d reeds (a clump %d at the least, at most %d)" % [seed, reeds.size(), TerrainDressing.REED_CLUMP.x,
			TerrainDressing.REED_MOST])
		check(inside, "seed %d: every reed stands in the room" % seed)
	var again: Dictionary[String, Array] = {}
	var rng_again := RandomNumberGenerator.new()
	rng_again.seed = 11
	TerrainDressing.reed_beds(again, room, rng_again, 1.0)
	check((again.get("reed", []) as Array).size() == counts[0], "the same seed lays the same beds")
	check(TerrainDressing.REED_BED_TALL >= 1.2, "a bed's reeds stand about chest high: %.1f" % TerrainDressing.REED_BED_TALL)
	room.free()
	var layout := MapLayout.new(MapCatalogue.new())
	BakedFixture.land(layout, func(_x: int, _y: int) -> float: return 1.0)
	layout.land.banks = BakedFixture.rows_of(LandRead.SIDE_BANKS, {"schema": 1, LandRead.BANKS: {"10": ["", "", "cut", ""], "11": ["cut", "", "", ""],
		"20": ["", "", "", "bar"]}})
	check(MapPresentation.river_bank(layout, "10", Grid.SIDES.find("east"), []) == "cut", "a land room's own side: its east side a cut bank")
	check(MapPresentation.river_bank(layout, "11", Grid.SIDES.find("west"), ["10"]) == "cut",
		"the room of water east of it reads its own side of the table")
	check(MapPresentation.river_bank(layout, "20", Grid.SIDES.find("north"), []).is_empty(), "no bank on a side the table leaves empty")
	check(MapPresentation.river_bank(layout, "30", Grid.SIDES.find("north"), []).is_empty(), "no row, no bank")
	print("reed_beds_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

var failed: bool = false
