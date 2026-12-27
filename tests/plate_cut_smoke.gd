# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func run() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "shifted", Vector3i(244, -109, 0), "INDOORS")
	LayoutOrder.add_room(map, "whole", Vector3i(246, -109, 0), "INDOORS")
	LayoutOrder.add_room(map, "open", Vector3i(245, -109, 0), "FIELD")
	LayoutOrder.add_room(map, "upstairs", Vector3i(246, -109, 1), "INDOORS")
	LayoutOrder.add_room(map, "branch", Vector3i(248, -109, 0), "FOREST")
	LayoutOrder.add_room(map, "perch", Vector3i(242, -107, 0), "FOREST")
	LayoutOrder.add_room(map, "crown", Vector3i(242, -111, 1), "FOREST")
	LayoutOrder.add_room(map, "bridge", Vector3i(248, -107, 0), "ROAD")
	LayoutOrder.add_room(map, "hut", Vector3i(248, -111, 0), "INDOORS")
	var layout: MapLayout = map.layout
	layout.rects.centres["shifted"] = Vector2(243.1, -109.0)
	var surface := WorldSurfaceScript.new()
	surface.west = 240
	surface.north = -105
	surface.east = 250
	surface.south = -113
	surface.width = 11
	surface.height = 9
	surface.owned = PackedByteArray()
	surface.owned.resize(surface.width * surface.height)
	surface.owned.fill(1)
	var bare: Array[Vector2i] = [Vector2i(248, -109), Vector2i(248, -107), Vector2i(248, -111)]
	for cell: Vector2i in bare:
		surface.owned[(surface.north - cell.y) * surface.width + cell.x - surface.west] = 0
	surface.owned_cells = surface.owned.count(1)
	surface.room_fixed = {"branch": {"floor": 5.0, "kind": "aloft", "rect": [247.5, -109.5, 1, 1]},
		"perch": {"floor": 5.0, "kind": "aloft", "rect": [241.5, -107.5, 1, 1]},
		"crown": {"floor": 9.0, "kind": "aloft", "rect": [241.5, -111.5, 1, 1]},
		"bridge": {"floor": 5.0, "rect": [247.5, -107.5, 1, 1]}}
	surface.fine = Image.create_empty(surface.width * WorldSurfaceScript.FINE_PER_CELL, surface.height * WorldSurfaceScript.FINE_PER_CELL, false, Image.FORMAT_RH)
	BakedFixture.whole_land(surface)
	surface.loaded = true
	var ground := GroundHeight.new(layout)
	ground.attach(surface)
	layout.ground = ground
	check_eq(BakedFixture.layout(map), "", "the made-up map's layout is baked")
	ground = layout.ground
	check(ground.owns_any() and ground.owns(Vector2i(244, -109)), "the made-up land owns the cells")

	var shifted: Rect2 = ground.plate_rect("shifted")
	check(shifted.has_area() and shifted.get_center().is_equal_approx(Vector2(243.1, -109.0)),
		"a built floor moved off its cell lays its plate at its rectangle: %s" % shifted)
	check(shifted.is_equal_approx(layout.rect_of("shifted")), "the plate rectangle is the room's drawn rectangle (rect_of())")
	check(not shifted.has_point(Vector2(244.2, -109.0)),
		"the east strip of its cell is under no plate of it (the land's, not cut): %s" % shifted)
	var whole: Rect2 = ground.plate_rect("whole")
	check(whole.is_equal_approx(Rect2(245.5, -109.5, 1.0, 1.0)), "a built floor of one whole cell lays its plate over its cell: %s" % whole)
	check(not ground.plate_rect("open").has_area(), "an open room the land draws lays no plate")
	check(not ground.plate_rect("upstairs").has_area(), "a room off the world's storey 0 lays no plate on the land")
	check(not ground.plate_rect("nobody").has_area(), "an unknown room lays no plate")

	for cell: Vector2i in bare:
		check(not ground.owns(cell), "the made-up land does not own %s" % cell)
	for id: String in ["branch", "perch"] as Array[String]:
		check(ground.land_draws(id) and not ground.plate_rect(id).has_area(), "the land draws under a room up a tree, whether or not it owns the cell: %s" % id)
	check(not ground.land_under_deck("branch"), "a room up a tree is no bridge's deck over owned land")
	check(not ground.land_draws("crown"), "a room up a tree off the world's storey 0 is not the land's")
	for id: String in ["bridge", "hut"] as Array[String]:
		check(not ground.land_draws(id) and ground.plate_rect(id).is_equal_approx(layout.rect_of(id)),
			"a bridge and a built floor on a cell the land does not own keep their plates: %s" % id)

	var all: Dictionary[String, Rect2] = ground.plate_rects()
	var plated: Array[String] = []
	plated.assign(all.keys())
	plated.sort()
	check(plated == (["bridge", "hut", "shifted", "whole"] as Array[String]), "plate_rects() holds the plated rooms alone: %s" % str(all.keys()))
	for id: String in all:
		check(all[id].is_equal_approx(ground.plate_rect(id)), "plate_rects()[%s] is plate_rect()" % id)
	surround_cut()
	print("plate_cut_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

func surround_cut() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "inn", Vector3i(244, -109, 0), "INDOORS")
	LayoutOrder.add_room(map, "street", Vector3i(244, -108, 0), "ROAD")
	var layout: MapLayout = map.layout
	layout.ground = GroundHeight.new(layout)
	var frame: StringName = &"space:town"
	var inn_space: StringName = &"space:inn"
	layout.frames.frame_of["inn"] = inn_space
	layout.frames.frame_of["street"] = frame
	layout.rects.realised["inn"] = frame
	layout.rects.centres["inn"] = Vector2(243.567, -109.0)
	layout.rects.sizes["inn"] = Vector2(0.667, 1.0)
	var cell := Vector3i(244, -109, 0)
	layout.frames.cells[frame] = {Vector3i(243, -109, 0): ["inn"], cell: ["inn"], Vector3i(244, -108, 0): ["street"]}
	var plate: Rect2 = layout.ground.plate_rect("inn")
	check(plate.is_equal_approx(layout.rect_of("inn")), "a room realised in a frame lays its plate at its rectangle there: %s" % plate)
	var none: Dictionary[String, bool] = {}
	var cuts: Array[Rect2] = InstanceSurround.claimed_cut(layout, frame, cell, inn_space, &"", none)
	check(cuts.size() == 1 and cuts[0].is_equal_approx(plate.intersection(RectIndex.cell_rect(cell))),
		"the footprint's cell is cut by the inn's plate: %s" % str(cuts))
	var street_cut: Array[Rect2] = InstanceSurround.claimed_cut(layout, frame, Vector3i(244, -108, 0), inn_space, &"", none)
	check(street_cut.size() == 1 and street_cut[0].is_equal_approx(RectIndex.cell_rect(Vector3i(244, -108, 0))),
		"a room of the frame itself is no room of the footprint: its cell is cut whole")
	var held: Dictionary[String, bool] = {"inn": true}
	check(InstanceSurround.claimed_cut(layout, frame, cell, inn_space, &"", held).is_empty(),
		"a room the bake holds until its floor draws, its floor not drawn, keeps the frame's land over its whole footprint cell")
	var holes: Array[Dictionary] = [{"rect": plate, "floor": 0.0, "sky": "open", "left_to_land": true}, {"rect": RectIndex.cell_rect(cell), "floor": 1.0, "sky": ""}]
	var floors: Array = FrameLand.floors_of(holes)
	check(floors.size() == 1 and is_equal_approx(float((floors[0] as Dictionary)["floor"]), 1.0),
		"the land keeps under every drawn room's floor and not under a held room's floor that is not drawn: %s" % [floors])
	var square: Rect2 = RectIndex.cell_rect(cell)
	var bare: int = 0
	for j: int in range(8):
		for i: int in range(8):
			var point := Vector2(square.position.x + (i + 0.5) / 8.0, square.position.y + (j + 0.5) / 8.0)
			var cut: bool = cuts.any(func(part: Rect2) -> bool: return part.has_point(point))
			if cut and not plate.has_point(point):
				bare += 1
	check(bare == 0, "no point of the footprint's cell is cut and under no plate: %d" % bare)
	check(not cuts.any(func(part: Rect2) -> bool: return part.has_point(Vector2(244.2, -109.0))),
		"the strip of the cell east of the inn's plate is not cut (the surround draws it)")
	var whole: Array[Rect2] = InstanceSurround.footprint_cut(cell, [] as Array[Rect2])
	check(whole.size() == 1 and whole[0].is_equal_approx(square), "a footprint cell no room of it stands in is cut whole")
