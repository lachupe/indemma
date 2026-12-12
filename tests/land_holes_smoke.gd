# tier: fast
extends "res://tests/test_support.gd"

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")

var failed: bool = false

func near(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) < 0.001 and a.size.distance_to(b.size) < 0.001

func run() -> void:
	var view := MapRoomView.new()
	view.id = "1"
	view.position = Vector3(40.0, 2.0, -24.0)
	root.add_child(view)
	var anchor: Dictionary = {"way": "stairs"}
	var frame := Transform3D(Basis.IDENTITY, Vector3(1.0, 0.0, 2.0))
	LandHoles.mark(view, frame, anchor)
	var hole: Rect2 = WayShape.hole(anchor).grow(WayShape.opening_margin())
	var marked: Rect2 = LandHoles.opening_of(view)
	check(marked.has_area() and near(marked, Rect2(hole.position + Vector2(1.0, 2.0), hole.size)),
		"the opening marked is the way's hole cut the margin past, in the room's frame (%s, hole %s)" % [marked, hole])
	var gathered: Array[Rect2] = LandHoles.of_views({"1": view})
	check(gathered.size() == 1 and near(gathered[0], Rect2(marked.position + Vector2(40.0, -24.0), marked.size)),
		"gathered from the window's rooms, it stands at its place in the world: %s" % [gathered])

	var land: WorldTerrainScript = WorldTerrainScript.new()
	root.add_child(land)
	land.origin = Vector3i(100, 50, 0)
	land.position = Vector3(3.0, 0.0, 5.0)
	var plan: Rect2 = land.plan_of(gathered[0])
	check(near(land.global_of(plan), gathered[0]), "in plan units and back it is the same rectangle (%s)" % plan)
	check(plan.get_center().distance_to(Vector2(100.0, 50.0) + Vector2(37.0, 29.0) / MapRoomView.SIZE) < 1.0,
		"in plan units it stands where the land's origin says, north up (%s)" % plan)
	var plans: Array[Rect2] = [plan]
	land.set_cuts(&"ways", plans, true)
	var plate: Array[Rect2] = [Rect2(242.6, 7.0, 1.0, 1.0)]
	land.set_cuts(&"plates", plate)
	var shaded: LandCutGrid = land.cuts_for_shader()
	check(shaded.count == 2, "the land holds both cuts (%d)" % shaded.count)
	var at_way: Array[Array] = shaded.cuts_at(gathered[0].get_center())
	check(at_way.size() == 1 and near(at_way[0][0], gathered[0]) and float(at_way[0][1]) > 0.0,
		"the way's opening is cut where it stands, its corners rounded: %s" % [at_way])
	var sharp: Rect2 = land.global_of(plate[0])
	var at_plate: Array[Array] = shaded.cuts_at(sharp.get_center())
	check(at_plate.size() == 1 and near(at_plate[0][0], sharp) and float(at_plate[0][1]) == 0.0,
		"a plate's rectangle, off the cells, is cut sharp beside it: %s" % [at_plate])
	check(shaded.cuts_at(sharp.end + Vector2(1.0, 1.0)).is_empty(), "past a cut's edge the land stays whole")
	var many: Array[Rect2] = []
	for i: int in range(200):
		many.append(Rect2(200.0 + (i % 20) * 9.0, 7.0 + (i / 20) * 31.0, 1.0, 1.0))
	land.set_cuts(&"plates", many)
	var full: LandCutGrid = land.cuts_for_shader()
	var missed: Array[Rect2] = []
	for plan_rect: Rect2 in many:
		var world: Rect2 = land.global_of(plan_rect)
		var hits: Array[Array] = full.cuts_at(world.get_center())
		if hits.size() != 1 or not near(hits[0][0], world):
			missed.append(plan_rect)
	check(full.count == 201 and missed.is_empty(),
		"every cut is drawn however many there are, each found where it stands (%d cuts, missed %s)" % [full.count, missed])
	var spanning: Array[Rect2] = [land.plan_of(Rect2(-300.0, -300.0, 600.0, 600.0))]
	land.set_cuts(&"plates", spanning)
	var wide_grid: LandCutGrid = land.cuts_for_shader()
	var across: bool = true
	for corner: Vector2 in [Vector2(-299.0, -299.0), Vector2(299.0, 299.0), Vector2(0.0, 0.0), Vector2(-299.0, 299.0)]:
		across = across and wide_grid.cuts_at(corner).size() >= 1
	check(across, "a cut wider than a bucket is found in every bucket it covers")
	land.set_cuts(&"plates", [] as Array[Rect2])
	check(land.cuts_for_shader().count == 1 and land.cuts_of(&"plates").is_empty(), "an empty set drops that key's cuts alone")
	land.set_cuts(&"ways", [] as Array[Rect2])
	check(land.cuts_for_shader().count == 0 and land.cuts_for_shader().stream.is_empty(), "no cuts: no grid")
	check_window(full)

	var hidden := MapRoomView.new()
	hidden.id = "2"
	root.add_child(hidden)
	var well := Node3D.new()
	well.visible = false
	hidden.add_child(well)
	var pieces := Node3D.new()
	well.add_child(pieces)
	hidden.stair_frames["down"] = pieces
	LandHoles.mark(hidden, Transform3D.IDENTITY, anchor)
	check(LandHoles.of_views({"1": view, "2": hidden}).size() == 1, "a hidden way down not found keeps its land whole")
	var plain := MapRoomView.new()
	plain.id = "3"
	root.add_child(plain)
	var other := MapRoomView.new()
	other.id = "4"
	root.add_child(other)
	var was: PackedStringArray = LandHoles.marked_ids({"1": view, "3": plain})
	var now: PackedStringArray = LandHoles.marked_ids({"3": plain, "4": other})
	check(was != now and LandHoles.of_views({"3": plain}).is_empty(),
		"a marked room leaving the window as an unmarked one joins changes what the land gathers on (%s -> %s), and its hole goes" % [was, now])
	plain.queue_free()
	other.queue_free()
	var before: int = LandHoles.version
	LandHoles.forget(view)
	check(LandHoles.version > before and not LandHoles.opening_of(view).has_area() and LandHoles.of_views({"1": view}).is_empty(),
		"a way down no longer covered drops its mark, and the land is gathered again")
	land.queue_free()
	view.queue_free()
	hidden.queue_free()
	end_test(1 if failed else 0)

func check_window(grid: LandCutGrid) -> void:
	var side: int = LandWindow.SIDE
	var bytes := PackedByteArray()
	bytes.resize(side * side)
	for at: int in range(bytes.size()):
		bytes[at] = (at * 37 + at / side * 11) % 256
	var mask := Image.create_from_data(side, side, false, Image.FORMAT_R8, bytes)
	var window := LandWindow.new()
	window.set_detail(mask)
	window.set_cuts(grid)
	var differ: int = 0
	for y: int in range(side):
		for x: int in range(side):
			differ += 0 if window.image.get_pixel(x, y).r == mask.get_pixel(x, y).r else 1
	check(differ == 0, "the land's window holds the detail mask texel for texel as its own R8 texture had it (%d differ)" % differ)
	var cut_differ: int = 0
	for at: int in range(grid.stream.size()):
		cut_differ += 0 if window.image.get_pixel(at % side, side + at / side).r == grid.stream[at] else 1
	check(window.image.get_height() == side + grid.rows_at(side) and cut_differ == 0,
		"below the mask, its rows hold the cut grid float for float (%d differ)" % cut_differ)
	window.forget_detail()
	check(window.image.get_pixel(0, 0).r == 0.0 and window.image.get_height() == side + grid.rows_at(side), "a forgotten mask leaves the cuts")
