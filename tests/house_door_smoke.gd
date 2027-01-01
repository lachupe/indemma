# tier: fast
extends "res://tests/test_support.gd"

# FEAT.271: a house model's own door leaves move by the door state, on the one door path (WayLid.set_door_open(), what DoorState calls):
#   - every installed house model has its leaf node(s), kept as pieces of the drawn model and found by the way they stand at;
#   - opened it swings outward (toward the model's -Z, where its door faces), about its hinge; shut again it is back;
#   - a way hidden from the room outside does not move in Discovery mode until it is found, then it does; with the mode off it moves;
#   - another way of the room is not moved.
#
#   ./run.sh --headless --script tests/house_door_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
## The installed house models and how many leaves each door has.
const MODELS: Dictionary = {"Old_Mill": 1, "Small_Cabin": 1, "Cosy_Hut": 1, "Boat_House": 1, "Barn": 2, "Farmhouse": 1, "Hut_Round": 1, "Dunland_Round": 1,
	"Tudor_Cottage": 1, "Village_Timber": 1, "Timbered_House": 1, "House_Ruined": 1, "Dark_Chapel": 1, "Small_Shed": 1}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_folded_shop_doors()
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "2", Vector3i(50, 50, 0), "INDOORS", {"south": "1"})
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"north": "2", "east": "2", "west": "3"})
	LayoutOrder.add_room(map, "3", Vector3i(-1, 0, 0), "INDOORS", {"east": "1"})
	for pair: Array in [["1", "north"], ["2", "south"]]:
		map.room_table.change_exit(pair[0], pair[1], {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"]})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and way rows are baked")
	check(WayRecords.shuts(WayRecords.side_row(map, "1", "north")) and not WayRecords.side_row(map, "1", "west").is_empty() \
		and not WayRecords.shuts(WayRecords.side_row(map, "1", "west")), "the door way shuts and the plain way has a row that does not")
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	for name: String in MODELS:
		check_model(map, view, name, int(MODELS[name]))
		check_doorless(map, view, name)
	check_front_of_a_place(map, view)
	check_one_state_from_both_rooms(map, view)
	check_every_way_of_a_kit_house(map)
	view.queue_free()
	await process_frame
	end_test(1 if failed else 0)

func check_model(map: MapCatalogue, view: MapRoomView, name: String, count: int) -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	var path: String = "res://assets/props/meshy-houses/%s.glb" % name
	check(icon.place_model(path, 12.0, 12.0, INF, 0.0, true, "House"), "%s draws" % name)
	check(HouseDoor.adopt(map, icon, "1", "north", icon.drop_piece) == count, "%s has its %d leaf piece(s)" % [name, count])
	DiscoveryPolicy.of(map).enabled = true
	DiscoveryPolicy.of(map).secrets.clear()
	check(HouseDoor.leaves_of(view, "north").is_empty(), "%s: hidden and not found, the door state moves nothing" % name)
	check(WayLid.door_leaves(view, "north").filter(func(n: Node) -> bool: return n.get_parent() == icon).is_empty(), "%s: nor does the one door path find it" % name)
	DiscoveryPolicy.of(map).learn("1", "north")
	var leaves: Array[Node] = HouseDoor.leaves_of(view, "north")
	check(leaves.size() == count, "%s: found, its %d leaf piece(s) are the door's" % [name, count])
	var shut: Array[Transform3D] = []
	for leaf: Node in leaves:
		shut.append((leaf as MeshInstance3D).transform)
	WayLid.set_door_open(view, "north", true, false, false)
	for i: int in range(leaves.size()):
		var leaf := leaves[i] as MeshInstance3D
		check(Door.of(leaf).open, "%s: opened" % name)
		var was: Vector3 = shut[i] * leaf.mesh.get_aabb().get_center()
		var now: Vector3 = leaf.transform * leaf.mesh.get_aabb().get_center()
		check(now.z < was.z - 0.2, "%s: it swings outward, toward -Z: %.2f to %.2f" % [name, was.z, now.z])
		check(leaf.transform.origin.is_equal_approx(shut[i].origin), "%s: about its hinge" % name)
	WayLid.set_door_open(view, "north", false, false, false)
	for i: int in range(leaves.size()):
		check((leaves[i] as MeshInstance3D).transform.is_equal_approx(shut[i]), "%s: shut again, it is where it was" % name)
	check(HouseDoor.leaves_of(view, "east").is_empty(), "%s: another way of the room has none of its leaves" % name)
	DiscoveryPolicy.of(map).secrets.clear()
	DiscoveryPolicy.of(map).enabled = false
	check(HouseDoor.leaves_of(view, "north").size() == count, "%s: with Discovery mode off the door state moves it" % name)
	root.remove_child(icon)
	icon.free()

func check_doorless(map: MapCatalogue, view: MapRoomView, name: String) -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	check(icon.place_model("res://assets/props/meshy-houses/%s.glb" % name, 12.0, 12.0, INF, 0.0, true, "House"), "%s draws" % name)
	check(HouseDoor.adopt(map, icon, "1", "west", icon.drop_piece) == 0, "%s at a way with no door hangs no leaf" % name)
	var left: Array = icon.get_children().filter(func(n: Node) -> bool: return not str(n.get_meta(HouseDoor.LEAF, "")).is_empty())
	check(left.is_empty(), "%s at a way with no door keeps no leaf piece shut in its doorway: %d left" % [name, left.size()])
	check(HouseDoor.leaves_of(view, "west").is_empty(), "%s: the door state finds nothing to move there" % name)
	check(icon.pieces.all(func(piece: MeshInstance3D) -> bool: return piece.get_parent() == icon),
		"%s lists no piece it no longer holds" % name)
	root.remove_child(icon)
	icon.free()

func check_front_of_a_place(map: MapCatalogue, view: MapRoomView) -> void:
	for case: Array in [["north", 1], ["west", 0]]:
		var direction: String = case[0]
		var place := LocalSpaceRoot.new()
		place.catalogue = map
		place.space = &"space:a-fortress"
		place.entry = {"room": "1", "dir": direction}
		root.add_child(place)
		var icon := PortalIcon.new()
		place.add_child(icon)
		check(icon.place_model("res://assets/props/meshy-houses/Small_Cabin.glb", 12.0, 12.0, INF, 0.0, true, "Model"), "a model at a place's front draws")
		check(not SpaceRead.house_model(map.layout, place.space), "the place is no house space")
		check(BuildingFront.hang_leaves(place, icon) == case[1], "%s: a place's front hangs its model's leaf where the way shuts, and drops it where it does not" % direction)
		check(HouseDoor.leaves_of(view, direction).size() == case[1], "%s: the door state finds that leaf" % direction)
		root.remove_child(place)
		place.free()

func check_one_state_from_both_rooms(map: MapCatalogue, view: MapRoomView) -> void:
	const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
	map.room_table.set_server("1", "101")
	map.room_table.set_server("2", "102")
	DiscoveryPolicy.of(map).enabled = false
	var doors: Node = DoorStateScript.new()
	root.add_child(doors)
	doors.call(&"read_room_info", {"id": "101", "exits": {"n": {"flags": ["door"]}}})
	var icon := PortalIcon.new()
	root.add_child(icon)
	check(icon.place_model("res://assets/props/meshy-houses/Small_Cabin.glb", 12.0, 12.0, INF, 0.0, true, "House"), "Small_Cabin draws")
	check(HouseDoor.adopt(map, icon, "1", "north", icon.drop_piece) == 1, "adopted while open from outside room")
	var leaves: Array[Node] = HouseDoor.leaves_of(view, "north")
	check(leaves.size() == 1 and Door.of(leaves[0]).open, "late-built house model matches already-open door state from outside room")
	root.remove_child(icon)
	icon.free()
	doors.call(&"read_room_info", {"id": "102", "exits": {"s": {"flags": ["door"]}}})
	icon = PortalIcon.new()
	root.add_child(icon)
	check(icon.place_model("res://assets/props/meshy-houses/Small_Cabin.glb", 12.0, 12.0, INF, 0.0, true, "House"), "Small_Cabin draws again")
	check(HouseDoor.adopt(map, icon, "1", "north", icon.drop_piece) == 1, "adopted while open from inside room")
	leaves = HouseDoor.leaves_of(view, "north")
	check(leaves.size() == 1 and Door.of(leaves[0]).open, "late-built house model matches already-open door state from inside room")
	root.remove_child(icon)
	icon.free()
	var roof := MapRoof.new()
	root.add_child(roof)
	var leaf_mesh := MeshInstance3D.new()
	leaf_mesh.mesh = BoxMesh.new()
	leaf_mesh.set_meta(HouseDoor.LEAF, "leaf_door_type")
	roof.add_child(leaf_mesh)
	roof.pieces.append(leaf_mesh)
	roof.labels.append(MapRoof.TURF_MODEL)
	roof.adopt_door(map, [Vector3i.ZERO, 2, "1"])
	check(roof.pieces.is_empty(), "generic turf model roof adopts and drops leaf on doorless way")
	root.remove_child(roof)
	roof.free()
	root.remove_child(doors)
	doors.free()

func check_every_way_of_a_kit_house(map: MapCatalogue) -> void:
	var roof := MapRoof.new()
	root.add_child(roof)
	var cell := Vector3i.ZERO
	roof.roof_facts = {"ways": [[cell, Grid.SIDES.find("south"), "1", true, "2"], [cell, Grid.SIDES.find("east"), "1", false, "3"]]}
	var leaves: Dictionary[String, MeshInstance3D] = {}
	for side: String in ["south", "east"]:
		var out := RectIndex.side_normal(Grid.SIDES.find(side))
		roof.add_mesh(BoxMesh.new(), null, MapRoof.TURF_MODEL)
		var leaf: MeshInstance3D = roof.pieces.back()
		leaf.position = out * 4.0
		leaf.set_meta(HouseDoor.LEAF, side)
		leaf.set_meta(HouseDoor.AXIS, Vector3.UP)
		leaf.set_meta(HouseDoor.OUT, out)
		leaves[side] = leaf
	roof.adopt_ways(map, [cell] as Array[Vector3i], cell)
	check(roof.pieces.has(leaves["south"]) and leaves["south"].has_meta(HouseDoor.WAY), "a kit house keeps the leaf of the way that shuts")
	check(roof.pieces.size() == 1 and leaves["east"].get_parent() == null, "a kit house drops the leaf of the way that has no door")
	root.remove_child(roof)
	roof.free()

func check_folded_shop_doors() -> void:
	var way := EdgeWay.from_dict({"kind": "open", "passage": "level", "exit_a": true, "exit_b": true,
		"doorway": {"piece": "gate_open"}})
	check(eligible_shop(way), "street into house")
	check(SideKitDraw.open_house_entry(way, BakedRooms.ROOFED, BakedRooms.OPEN), "house onto street")
	check(not SideKitDraw.open_house_entry(way, BakedRooms.OPEN, BakedRooms.OPEN), "no leaves on a lane")
	check(not SideKitDraw.open_house_entry(way, BakedRooms.ROOFED, BakedRooms.ROOFED), "no leaves on an inner passage")
	for flag: String in ["secret", "secret_a", "secret_b", "hidden"]:
		way.discovery = {}
		way.discovery[flag] = true
		check(not eligible_shop(way), "do not reveal " + flag)
	way.discovery = {}
	way.door = {"name": "door"}
	check(not eligible_shop(way), "leave working doors alone")
	way.door = {}
	way.arch = {"bars": true}
	check(not eligible_shop(way), "no extra leaf on a barred arch")
	way.arch = {}
	way.exit_b = false
	check(not eligible_shop(way), "no one-way exit")
	var leaf := WallKits.leaf_of("havens_house")
	check(leaf != null and leaf.pair, "the Havens kit has two leaves")
	if leaf != null:
		var box := AABB(Vector3(-leaf.size.x * 0.5, 0, -leaf.size.z * 0.5), leaf.size)
		for normal: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
			var centre := Vector3(3.0, 0.5, -12.0)
			var pair := SideKitDraw.folded_pair(centre, normal, Vector2(1.7, 3.6), 0.7, box)
			check(pair.size() == 2, "two leaves")
			for i: int in pair.size():
				var bounds := pair[i] * box
				var along := Vector3.UP.cross(normal) * (-1.0 if i == 0 else 1.0)
				check(is_equal_approx(bounds.position.y, centre.y), "foot at threshold")
				for k: int in 8:
					var point := bounds.get_endpoint(k) - centre
					check(point.dot(along) >= 0.85, "full 1.7 m clear")
					check(point.dot(normal) >= 0.70 and point.dot(normal) < 1.1, "against the street face, clear of stone")

func eligible_shop(way: EdgeWay) -> bool:
	return SideKitDraw.open_house_entry(way, BakedRooms.OPEN, BakedRooms.ROOFED)
