# tier: fast
extends "res://tests/test_support.gd"


func _initialize() -> void: call_deferred("run")

func run() -> void:
	var path: String = NatureKit.path_of("reed")
	var released: PackedStringArray = FileAccess.get_file_as_string("res://data/release/props.txt").split("\n")
	check(path.begins_with("res://assets/props/") and path.trim_prefix("res://assets/props/") in released,
		"the reed resolves to a model in the release pack")
	var mesh: Mesh = NatureMeshes.mesh("reed")
	check(mesh != null and mesh.get_surface_count() > 0, "the reed model loads with drawable surfaces")
	var bed_reed: String = NatureKit.ordinary_reed(TerrainPlacing.REED_BED_TALL)
	check(NatureKit.scale_for(bed_reed, TerrainPlacing.REED_BED_TALL) <= 2.5, "a chest-high reed needs at most 2.5 times its native height")
	for piece: String in NatureKit.ORDINARY_REEDS:
		check(NatureMeshes.mesh(piece) != null and NatureKit.path_of(piece).trim_prefix("res://assets/props/") in released,
			"the ordinary reed %s loads and is released" % piece)
	var site: DressingSite = DressingSite.warm()
	var counts: Array[int] = []
	for seed: int in [11, 12]:
		var groups: Dictionary[String, Array] = {}
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		TerrainPlacing.reed_beds(groups, site, rng, 1.0)
		var reeds: Array = groups.get(bed_reed, [])
		check(not groups.has("reed"), "seed %d: a marsh's beds hold no old reed" % seed)
		counts.append(reeds.size())
		var inside: bool = true
		var rooted: bool = true
		for pose: Variant in reeds:
			var stands: Transform3D = pose
			var at: Vector3 = stands.origin
			rooted = rooted and is_equal_approx(at.y, -NatureKit.base_of(bed_reed) * stands.basis.get_scale().y)
			inside = inside and absf(at.x) <= Grid.SIZE * 0.5 and absf(at.z) <= Grid.SIZE * 0.5
		check(reeds.size() >= TerrainPlacing.REED_CLUMP.x and reeds.size() <= TerrainPlacing.REED_MOST,
			"seed %d: a marsh's beds hold %d reeds (a clump %d at the least, at most %d)" % [seed, reeds.size(), TerrainPlacing.REED_CLUMP.x,
			TerrainPlacing.REED_MOST])
		check(inside, "seed %d: every reed stands in the room" % seed)
		check(rooted, "seed %d: every reed's stems go into the ground by its base" % seed)
	var again: Dictionary[String, Array] = {}
	var rng_again := RandomNumberGenerator.new()
	rng_again.seed = 11
	TerrainPlacing.reed_beds(again, site, rng_again, 1.0)
	check((again.get(bed_reed, []) as Array).size() == counts[0], "the same seed lays the same beds")
	check(TerrainPlacing.REED_BED_TALL >= 1.2, "a bed's reeds stand about chest high: %.1f" % TerrainPlacing.REED_BED_TALL)
	var layout := MapLayout.new(MapCatalogue.new())
	var flat: Callable = func(_x: int, _y: int) -> float: return 1.0
	BakedFixture.land(layout, flat, [], {"10": ["", "", "cut", ""], "11": ["cut", "", "", ""], "20": ["", "", "", "bar"]})
	check(MapPresentation.river_bank(layout, "10", Grid.SIDES.find("east")) == "cut", "a land room's own side: its east side a cut bank")
	check(MapPresentation.river_bank(layout, "11", Grid.SIDES.find("west")) == "cut",
		"the room of water east of it reads its own side of the table")
	check(MapPresentation.river_bank(layout, "20", Grid.SIDES.find("north")).is_empty(), "no bank on a side the table leaves empty")
	check(MapPresentation.river_bank(layout, "30", Grid.SIDES.find("north")).is_empty(), "no row, no bank")
	print("reed_beds_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

var failed: bool = false
