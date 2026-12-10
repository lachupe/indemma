# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func run() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "300", Vector3i(0, 0, 0), "FIELD", {"east": "301"})
	LayoutOrder.add_room(map, "301", Vector3i(1, 0, 0), "FIELD", {"west": "300"})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	var drawn: Callable = func(x: int, y: int) -> float: return 0.25 * x - 0.5 * y
	var sea: Array[Vector2i] = [Vector2i(3, 0), Vector2i(-2, 1)]
	BakedFixture.land(map.layout, drawn, sea)
	var box: Array[int] = BakedFixture.land_box(map.layout)
	var wrong: Array[String] = []
	for y: int in range(box[2], box[3] + 1):
		for x: int in range(box[0], box[1] + 1):
			var cell := Vector3i(x, y, 0)
			if LandRead.cell_land(map.layout, cell) != (float(drawn.call(x, y)) > 0.5):
				wrong.append("land %d,%d" % [x, y])
			if LandRead.cell_sea(map.layout, cell) != (Vector2i(x, y) in sea):
				wrong.append("sea %d,%d" % [x, y])
	check(wrong.is_empty(), "every cell of the box is land where the drawn land is over 0.5 and sea where its water is: %s" % str(wrong.slice(0, 6)))
	var outside := Vector3i(box[1] + 1, 0, 0)
	check(not LandRead.cell_land(map.layout, outside) and not LandRead.cell_sea(map.layout, outside), "a cell outside the box is neither")
	var bare := MapCatalogue.new()
	LayoutOrder.add_room(bare, "310", Vector3i(0, 0, 0), "FIELD", {})
	check(not LandRead.cell_land(bare.layout, Vector3i(0, 0, 0)) and not LandRead.cell_sea(bare.layout, Vector3i(0, 0, 0)),
		"a layout with no land has no land cell and no sea cell")
	print("Land cells smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

