# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func roof_over(domes: Array, covered: Array) -> MapRoof:
	var roof := MapRoof.new()
	roof.rooms.assign(["1", "2"])
	roof.cells.assign([Vector3i(0, 0, 0), Vector3i(1, 0, 0)])
	roof.roof_facts = {"domes": domes}
	roof.add_domes(covered, Vector3i(0, 0, 0), {})
	return roof

func piece(roof: MapRoof, label: String) -> MeshInstance3D:
	for one: MeshInstance3D in roof.pieces:
		if roof.label_of(one) == label:
			return one
	return null

func run() -> void:
	for words: String in ["Domed Chamber . The chamber is covered with a low ornamented dome.",
			"far above it in the domed roof of the hall there is a louver", "The ceiling is a great dome, decorated with frescoes",
			"The roof is high and shaped like a dome"]:
		check(DomeRule.says_dome(words), "a room whose own words call its roof a dome is domed: %s" % words)
	for words: String in ["You can see the dome of the sky above you", "its dome-like ceiling lost in the dark",
			"The great dome of the tower rises to the north", "A small hill shaped like a dome", ""]:
		check(not DomeRule.says_dome(words), "words that name a dome elsewhere make no dome: %s" % words)
	var both: Array = [Vector3i(0, 0, 0), Vector3i(1, 0, 0)]
	var roof: MapRoof = roof_over(["2"], both)
	var cap: MeshInstance3D = piece(roof, "Dome")
	var drum: MeshInstance3D = piece(roof, "DomeDrum")
	check(cap != null and drum != null, "a domed room's roof carries a drum and a dome")
	if cap != null and drum != null:
		var ridge: float = roof.base + roof.rise
		var whole: AABB = cap.mesh.get_aabb().merge(drum.mesh.get_aabb())
		var half: float = Grid.SIZE * 0.5
		check(whole.position.x >= Grid.SIZE - half - 0.001 and whole.end.x <= Grid.SIZE + half + 0.001
			and whole.position.z >= -half - 0.001 and whole.end.z <= half + 0.001,
			"the dome stands inside its own room's footprint: %s" % whole)
		check(is_equal_approx(drum.mesh.get_aabb().position.y, roof.base), "its drum rises from the eaves: %.2f" % drum.mesh.get_aabb().position.y)
		check(cap.mesh.get_aabb().position.y > ridge and cap.mesh.get_aabb().end.y > cap.mesh.get_aabb().position.y + 1.0,
			"its dome springs over the ridge (%.2f) and rises: %s" % [ridge, cap.mesh.get_aabb()])
	roof.free()
	roof = roof_over([], both)
	check(piece(roof, "Dome") == null and piece(roof, "DomeDrum") == null, "a roof with no domed room has no dome")
	roof.free()
	roof = roof_over(["2"], [Vector3i(0, 0, 0)])
	check(piece(roof, "Dome") == null, "a domed room this roof does not cover gets no dome from it")
	roof.free()
	print("Roof dome smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
