# tier: fast
extends "res://tests/test_support.gd"

# A way down in a room whose ground the land draws is seen through a hole the land cuts at its opening (ADR 0247, FIX.879; fact
# way.land_hole): the way's opening marked on its view (LandHoles.mark(), by WayBuilder.build_room()) is gathered from the window's
# rooms (LandHoles.of_views()) and handed to the land as one of its cuts (WorldTerrain.set_cuts(), the one owner), whose shader
# discards inside it. Made-up rooms, no map:
#   - the marked opening is the way's hole cut WayShape.OPENING_MARGIN past, carried by the way's frame into the room's;
#   - gathered, it stands at its place in the world; in plan units and back it is the same rectangle;
#   - handed to the land, the land's materials hold it, rounded; a plate's cut (any rectangle, another key) sharp, beside it;
#   - a hidden way down not found (its well hidden) keeps its land whole; a way no longer covered drops its mark;
#   - a marked room swapped out of the window for an unmarked one (same count) has the land gather again, its hole gone.
# The real map's room (12926's stairs, its well, no painting on the land): door_ways_down_smoke.
#
#   ./run.sh --headless --script tests/land_holes_smoke.gd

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
	var hole: Rect2 = WayShape.hole(anchor).grow(WayShape.OPENING_MARGIN)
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
	var shaded: Array = land.cuts_for_shader()
	check(int(shaded[2]) == 2, "the land holds both cuts (%d)" % int(shaded[2]))
	var found_way: bool = false
	var found_plate: bool = false
	for at: int in range(int(shaded[2])):
		var r: Vector4 = (shaded[0] as PackedVector4Array)[at]
		var world := Rect2(r.x, r.y, r.z - r.x, r.w - r.y)
		var rounded: float = (shaded[1] as PackedFloat32Array)[at]
		found_way = found_way or (near(world, gathered[0]) and rounded > 0.0)
		found_plate = found_plate or (near(world, land.global_of(plate[0])) and rounded == 0.0)
	check(found_way, "the way's opening is cut where it stands, its corners rounded")
	check(found_plate, "a plate's rectangle, off the cells, is cut sharp beside it")
	var many: Array[Rect2] = []
	for i: int in range(WorldTerrainScript.MOST_CUTS + 3):
		many.append(Rect2(200.0 + i * 2.0, 7.0, 1.0, 1.0))
	land.set_cuts(&"plates", many)
	var full: Array = land.cuts_for_shader()
	check(int(full[2]) == WorldTerrainScript.MOST_CUTS and land.cuts_dropped() == 4,
		"more cuts than the shader holds (%d with the way's): the nearest %d drawn, the %d left out said" % [WorldTerrainScript.MOST_CUTS + 4, int(full[2]), land.cuts_dropped()])
	land.set_cuts(&"plates", plate)
	land.cuts_for_shader()
	check(land.cuts_dropped() == 0, "back under the limit, none left out")
	land.set_cuts(&"plates", [] as Array[Rect2])
	check(int(land.cuts_for_shader()[2]) == 1 and land.cuts_of(&"plates").is_empty(), "an empty set drops that key's cuts alone")

	# A hidden way down not found: its well hidden (MapRoomView.build_vertical_exit()), the land whole over it.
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
	# A marked room leaves the window as an unmarked one joins, the window's size unchanged: the land gathers again (the key the
	# land re-gathers on changes) and the old hole goes with its room.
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
