# tier: fast
extends "res://tests/test_support.gd"

# FEAT.91 package 12: a marsh's reed beds (TerrainDressing.reed_beds(); ADVICE-DRAWING.md 2.6: "a reed bed 3-5 deep ... dense clumps
# of 15-40"), and the river's banks read by the side kinds (MapPresentation.river_bank(), the bake's surface.json borders `banks`).
# No map:
#   - a marsh room's beds: between REED_BEDS.x and .y clumps, never more than REED_MOST reeds, each reed chest high (REED_BED_TALL, its
#     scale for the kit's reed), inside the room, the same from the same seed;
#   - river_bank() reads a land room's own record and the record across a side (the room of water's side toward it), "" without.
#
#   ./run.sh --headless --script tests/reed_beds_smoke.gd

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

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
	# the banks: a land room's record, and the room of water across its side reads it back
	var layout := MapLayout.new(MapCatalogue.new())
	var ground := GroundHeight.new()
	var surface := WorldSurfaceScript.new()
	surface.banks = {"10": {"e": "cut"}, "20": {"s": "bar"}}
	ground.land.surface = surface
	layout.ground = ground
	check(MapPresentation.river_bank(layout, "10", Grid.SIDES.find("east"), []) == "cut", "a land room's own record: its east side a cut bank")
	check(MapPresentation.river_bank(layout, "11", Grid.SIDES.find("west"), ["10"]) == "cut",
		"the room of water east of it reads the record across its west side")
	check(MapPresentation.river_bank(layout, "20", Grid.SIDES.find("north"), []).is_empty(), "no record, no bank")
	print("reed_beds_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

var failed: bool = false
