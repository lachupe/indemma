# tier: map
# world: readonly
extends "res://tests/test_support.gd"

func run() -> void:
	var path: String = real_map_path()
	if path.is_empty():
		return
	var loaded: BakedMapLoad.Loaded = open_baked_map(path)
	var claimed: Dictionary = SpaceRead.footprints(loaded.layout, MapLayout.WORLD)
	for name: String in ["space:a-crude-camp", "space:abandoned-farmhouse", "space:broken-hilltop"]:
		var space := StringName(name)
		var cells: Array = claimed.keys().filter(func(cell: Variant) -> bool: return StringName(str(claimed[cell])) == space)
		print("PROBE ", name, " lays=", FootNumbers.lays(loaded.catalogue, space, "miniature"), " on=", FootRead.stands_on_land(loaded.layout, space),
			" cuts=", FootRead.cuts_land(loaded.layout, space), " claimed=", cells, " ground=", FootRead.ground_cells(loaded.layout, space, cells),
			" foot=", FootRead.record(loaded.layout, space), " own=", cells.map(func(c: Vector3i) -> bool: return loaded.layout.ground.owns(Vector2i(c.x, c.y))))
	end_test(0)
