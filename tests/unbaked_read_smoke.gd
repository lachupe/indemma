# tier: fast
extends "res://tests/test_support.gd"

func run() -> void:
	var never_baked: MapCatalogue = made_up_catalogue({"1": {}, "2": {"cell": Vector3i(1, 0, 0)}})
	check_eq(unbaked_reads_of(func() -> void: BakedRooms.value(never_baked, "1", "sky")), 1,
		"a made-up map read without its bake fails the test")
	check_eq(unbaked_reads_of(func() -> void: BakedEdges.of(never_baked)), 0,
		"a map that failed once says so once")
	var through_fixture: MapCatalogue = made_up_catalogue({"1": {}})
	check_eq(unbaked_reads_of(func() -> void:
		BakedFixture.room_rows(through_fixture, {"1": {"sky": "open"}})
		BakedRooms.value(through_fixture, "1", "sky")
		BakedEdges.of(through_fixture)), 0, "a made-up map read through the fixture reads its own bake folder")
	end_test(0)
