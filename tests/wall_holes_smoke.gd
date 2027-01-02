# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func make_room(id: String, terrain: String, cell: Array, exits: Dictionary) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": cell,
		"fields": {"terrain": [terrain]}, "exits": exits}

func way(to: String) -> Dictionary:
	return {"flags": ["EXIT"], "outgoing": [to], "door_name": "", "door_flags": []}

func run() -> void:
	upper_walls_stand_where_no_lid_draws_them()
	leaves_are_judged_when_something_changed()
	print("wall_holes_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func wall_of(edge_rooms: PackedStringArray, viewers: PackedStringArray) -> Node3D:
	var holder := Node3D.new()
	holder.set_meta("rooms", edge_rooms)
	InsideOnly.tag(holder, viewers)
	SideKitDraw.mark_wall(holder, edge_rooms)
	return holder

func leaves_are_judged_when_something_changed() -> void:
	var asked: Array[int] = [0]
	var ask := func(_rooms: PackedStringArray) -> bool:
		asked[0] += 1
		return false
	var draw := SideDraw.new()
	root.add_child(draw)
	draw.set_process(false)
	var upper := PackedStringArray(["3"])
	var leaf := Node3D.new()
	InsideOnly.tag(leaf, upper)
	InsideOnly.mark_leaf(leaf, upper, upper, upper)
	draw.add_child(leaf)
	draw.follow_inside("4", "4", ask, 1)
	check(not leaf.visible and asked[0] == 1, "a new leaf is judged once")
	for frame: int in 5:
		draw.follow_inside("4", "4", ask, 1)
	check_eq(asked[0], 1, "standing still judges no leaf again")
	draw.follow_inside("4", "4", ask, 2)
	check_eq(asked[0], 2, "a lid taken off or laid back judges the leaves again")
	draw.follow_inside("3", "3", ask, 2)
	check(leaf.visible, "a step into the leaf's room shows it")
	draw.remove_child(leaf)
	draw.follow_inside("4", "4", ask, 2)
	draw.add_child(leaf)
	draw.follow_inside("4", "4", ask, 2)
	check(not leaf.visible, "a leaf brought back after a step is judged for the room stood in now")
	InsideOnly.tag(leaf, PackedStringArray(["4"]))
	draw.follow_inside("4", "4", ask, 2)
	check(leaf.visible, "a leaf given to other rooms is judged without a step")
	InsideOnly.blind(leaf, PackedStringArray(["4"]), false)
	draw.follow_inside("4", "4", ask, 2)
	check(not leaf.visible, "a leaf blinded to this room is judged without a step")
	var view := MapRoomView.new()
	view.set_meta(RoomExits.EXIT_MARKS, [leaf])
	RoomExits.set_exit_marks_visible(view, true)
	draw.follow_inside("4", "4", ask, 2)
	check(not leaf.visible, "marks switched on keep to the rooms that may see them")
	view.free()
	var chunk := Node3D.new()
	var framed := Node3D.new()
	framed.set_meta(InsideOnly.STANDING, true)
	InsideOnly.tag(framed, PackedStringArray(["4"]))
	chunk.add_child(framed)
	draw.add_child(chunk)
	draw.built[Vector4i.ZERO] = chunk
	for frame: int in 2:
		draw.follow_inside("9", "4", ask, 2)
	check(framed.visible, "a way's frame keeps to the place stood in after the walls beside it are judged")
	draw.free()

func upper_walls_stand_where_no_lid_draws_them() -> void:
	var map := MapCatalogue.new()
	map.index_room(make_room("9", "CITY", [-1, 0, 0], {"east": way("1")}))
	map.index_room(make_room("1", "INDOORS", [0, 0, 0], {"west": way("9"), "east": way("2"), "up": way("3")}))
	map.index_room(make_room("2", "INDOORS", [1, 0, 0], {"west": way("1"), "up": way("4")}))
	map.index_room(make_room("3", "INDOORS", [0, 0, 1], {"down": way("1")}))
	map.index_room(make_room("4", "INDOORS", [1, 0, 1], {"down": way("2")}))
	var skies: Dictionary = {"9": {"sky": BakedRooms.OPEN}}
	var grounds: Dictionary = {}
	for id: String in ["9", "1", "2", "3", "4"]:
		if id != "9":
			skies[id] = {"sky": BakedRooms.ROOFED}
		grounds[id] = {"f": 0.0}
	BakedFixture.room_rows(map, skies)
	map.layout.take_grounds(grounds)
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	map.layout.buildings = MapBuildings.records(map, overlay)
	var plan := {"rooms": ["1", "2"], "offsets": [[0.0, 0.0], [1.0, 0.0]], "size": [1.0, 1.0], "wall_top": 4.6,
		"finish": {"lining": "plank", "material": "plank", "colour": "54402f", "framing": []},
		"placements": [{"key": "s1/north/0-4/wall", "part": "vale_log"}, {"key": "roof/lid", "part": "lid"}]}

	var window := MapWindow.new()
	window.catalogue = map
	window.overlay = overlay
	window.buildings.configure(map, {"1": plan})
	var key: String = window.buildings.key_of("3")
	check_eq(key, window.buildings.key_of("1"), "the upper room belongs to the stair's house")
	var lid := MapRoof.new()
	window.roofing.roofs[key] = lid

	var finishes := BuildingIndex.resolved(map, "finishes")
	var edge_rooms := PackedStringArray(["3"])
	var upper_only := SideKitDraw.upper_inside(edge_rooms, finishes)
	check_eq(upper_only, edge_rooms, "an upper room's own edge is inside-only")
	var holder := wall_of(edge_rooms, upper_only)
	var ask: Callable = window.roofing.undrawn

	lid.take_off(false)
	var standing_lid: int = window.roofing.walls_state()
	check(not SideKitDraw.inside_shows(holder, "9", "", ask), "from the street the house front draws the wall, so it is not drawn twice")
	check(SideKitDraw.inside_shows(holder, "3", "", ask), "inside the upper room the wall stands")

	lid.take_off(true)
	check(window.roofing.walls_state() != standing_lid, "taking the lid off is noticed")
	check(SideKitDraw.inside_shows(holder, "4", "", ask), "from the neighbouring upper room nothing else draws the wall, so it stands")
	check(SideKitDraw.inside_shows(holder, "1", "", ask), "from the stair below the wall stands too")
	check(not SideKitDraw.inside_shows(holder, "4"), "with nobody to ask, the mark alone decides")

	var framed := Node3D.new()
	framed.set_meta(SideDraw.FRAME_EDGE_META, "3:north")
	framed.set_meta("rooms", edge_rooms)
	framed.set_meta(InsideOnly.META, upper_only)
	SideKitDraw.mark_wall(framed, edge_rooms)
	check(not SideKitDraw.inside_shows(framed, "4", "", ask), "a framed side keeps its own reading")

	var outdoor := wall_of(PackedStringArray(["9"]), PackedStringArray(["3"]))
	check(not SideKitDraw.inside_shows(outdoor, "4", "", ask), "an edge of no house is left as it was")

	var leaf := Node3D.new()
	InsideOnly.tag(leaf, upper_only)
	InsideOnly.mark_leaf(leaf, upper_only, upper_only, edge_rooms)
	check(InsideOnly.shows(leaf, "4", "", ask), "the door of a raised wall stands with it")
	var modelled := Node3D.new()
	InsideOnly.tag(modelled, PackedStringArray(["1"]))
	InsideOnly.mark_leaf(modelled, PackedStringArray(["1"]), upper_only, edge_rooms)
	check(not InsideOnly.shows(modelled, "4", "", ask), "a door kept to other rooms is left as it was")

	var draw := SideDraw.new()
	root.add_child(draw)
	draw.set_process(false)
	var chunk := Node3D.new()
	var drawn := wall_of(edge_rooms, upper_only)
	chunk.add_child(drawn)
	draw.add_child(chunk)
	draw.built[Vector4i.ZERO] = chunk

	lid.take_off(false)
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	check(not drawn.visible, "the walk leaves the wall to the standing house front")
	lid.take_off(true)
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	check(drawn.visible, "the walk raises the wall when the lid is taken off in the same room")
	lid.take_off(false)
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	check(not drawn.visible, "the walk lowers it again when the lid is laid back")

	lid.take_off(true)
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	lid.stands_walls = true
	lid.take_off(true)
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	check(drawn.visible, "a crown that keeps only posts standing leaves the room its walls")
	lid.walls_room = true
	lid.take_off(true)
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	check(not drawn.visible, "a crown whose walls stand keeps drawing them itself")

	window.roofing.roofs.clear()
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	check(drawn.visible, "a house with no lid built has its walls drawn")

	var tower := LocalSpaceRoot.new()
	tower.space = &"space:tower"
	tower.catalogue = map
	tower.wanted = ["3"]
	tower.shell = PortalIcon.new()
	window.current = "9"
	window.local_spaces.space_roots[tower.space] = tower
	window.local_spaces.apply_shells()
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	check(not drawn.visible, "a model that arrives over the room takes its walls down in the same step")
	check(not SideKitDraw.inside_shows(drawn, "9", "", ask), "from outside a tower's model the walls of its rooms are not drawn again")
	window.local_spaces.space_roots.clear()
	window.local_spaces.apply_shells()
	draw.follow_inside("4", "4", ask, window.roofing.walls_state())
	check(drawn.visible, "with the model gone the walls stand again")

	for node: Node in [holder, framed, outdoor, leaf, modelled, draw, lid, tower.shell, tower]:
		node.free()
	window.free()
