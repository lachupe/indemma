# tier: fast
extends "res://tests/test_support.gd"

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var failed: bool = false
var scratch: Array[String] = []

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, room_name: String) -> void:
	map.index_room({"room_id": id, "server_id": str(8000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func both(map: MapCatalogue, a: String, direction: String, b: String) -> void:
	var flags: Array = ["EXIT", "DOOR"]
	map.room_table.set_exit(a, direction, {"flags": flags, "door_flags": [], "door_name": "door", "outgoing": [b]})
	map.room_table.set_exit(b, MapPresentation.opposite(direction), {"flags": flags, "door_flags": [], "door_name": "door", "outgoing": [a]})

func make_surface(owned_cell: Vector2i) -> WorldSurfaceScript:
	var surf := WorldSurfaceScript.new()
	surf.west = -4
	surf.east = 4
	surf.south = -4
	surf.north = 4
	surf.width = 9
	surf.height = 9
	surf.owned = PackedByteArray()
	surf.owned.resize(surf.width * surf.height)
	surf.owned.fill(0)
	surf.owned[(surf.north - owned_cell.y) * surf.width + (owned_cell.x - surf.west)] = 1
	surf.owned_cells = 1
	surf.loaded = true
	surf.fine = Image.create(surf.width * WorldSurfaceScript.FINE_PER_CELL,
		surf.height * WorldSurfaceScript.FINE_PER_CELL, false, Image.FORMAT_RF)
	return surf

func run() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "MOUNTAINS", "End of the Path")
	add_room(map, "2", Vector3i(-1, 0, 0), "INDOORS", "Inside the Hut")
	both(map, "1", "west", "2")
	add_room(map, "3", Vector3i(2, 0, 0), "MOUNTAINS", "Rocky Clearing")
	add_room(map, "4", Vector3i(3, 0, 0), "INDOORS", "Unowned Shed")
	both(map, "3", "east", "4")
	var file: String = "user://foot-ground-owned-%d.json" % OS.get_process_id()
	scratch.append(file)
	AtomicFile.write_text(file, JSON.stringify(SpaceFixture.file({
		"space:test-apart-hut": {
			"rooms": ["2"],
			"front": "1 west",
			"origin": "hand",
			"display": "instance",
			"icon": "house",
			"house_model": true,
			"house_apart": true,
			"portals": {"1 west": {"at": [-1.0, 0.0], "size": [0.625, 0.625]}},
		},
		"space:test-unowned-shed": {
			"rooms": ["4"],
			"front": "3 east",
			"origin": "hand",
			"display": "instance",
			"icon": "house",
			"portals": {"3 east": {"at": [3.0, 0.0], "size": [0.625, 0.625]}},
		},
	})))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [file], map), "overlay loads: %s" % overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, BakedFixture.baking(overlay), false),
		OverlayPositions.room_positions(overlay))
	check_eq(BakedFixture.layout(map, overlay), "", "synthetic layout bakes")
	check_eq(BakedFixture.ways(map, overlay), "", "synthetic ways bake")
	var layout: MapLayout = map.layout
	layout.ground.attach(make_surface(Vector2i(0, 0)))
	var apart_id := &"space:test-apart-hut"
	var unowned_id := &"space:test-unowned-shed"
	layout.space_grounds[str(apart_id)] = {"may_own": true, "apart": true}
	layout.space_grounds[str(unowned_id)] = {"may_own": true}
	check(not layout.ground.owns(Vector2i(-1, 0)), "apart hut cell is not in surface mask")
	check(FootRead.land_owns_foot(layout, apart_id, [Vector3i(-1, 0, 0)]), "land owns apart hut footprint")
	check(not FootRead.land_owns_foot(layout, unowned_id, [Vector3i(3, 0, 0)]), "land does not own unowned shed footprint")
	var apart_root := LocalSpaceRoot.new()
	apart_root.configure(map, overlay, apart_id, null, Vector3i.ZERO)
	var apart_ground_count: int = apart_root.ground.get_child_count() if apart_root.ground != null else 0
	check_eq(apart_ground_count, 0, "apart portal whose footprint the land owns must not draw FootprintGround")
	apart_root.free()
	var unowned_root := LocalSpaceRoot.new()
	unowned_root.configure(map, overlay, unowned_id, null, Vector3i.ZERO)
	var unowned_ground_count: int = unowned_root.ground.get_child_count() if unowned_root.ground != null else 0
	check(unowned_ground_count > 0, "portal whose footprint the land does not own still draws FootprintGround: %d" % unowned_ground_count)
	unowned_root.free()
	check_miniature_foot_left_to_land(map, layout)
	check_turf_walled_props_and_serial(map, overlay)
	check_covered_room_follows(map, overlay)
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("Foot ground owned smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_miniature_foot_left_to_land(map: MapCatalogue, layout: MapLayout) -> void:
	var mini_id := &"space:test-mini-cellar"
	layout.frames.spaces[mini_id] = {"display": "miniature", "members": ["10", "11"]}
	layout.doors.set_front_way(mini_id, {"room": "1", "dir": "east", "to": "10"})
	map.index_room({"room_id": "10", "server_id": "9010", "name": "Front Room",
		"map_position_enu": [1, 0, 0], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	map.index_room({"room_id": "11", "server_id": "9011", "name": "Cellar",
		"map_position_enu": [1, 0, -1], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	layout.rects.realised["10"] = MapLayout.WORLD
	layout.rects.realised["11"] = MapLayout.WORLD
	layout.rects.centres["10"] = Vector2(1.0, 0.0)
	layout.rects.centres["11"] = Vector2(1.0, 0.0)
	layout.rects.sizes["10"] = Vector2.ONE
	layout.rects.sizes["11"] = Vector2.ONE
	check(layout.miniature_space(mini_id), "synthetic miniature is recognized as miniature_space")
	var held: Dictionary[String, bool] = {"10": true}
	var hidden_floor := func(_id: String) -> bool: return false
	var shown_floor := func(_id: String) -> bool: return true
	var box := Rect2(-48.0, -48.0, 96.0, 96.0)
	var at := Vector2i(1, 0)
	check(GroundTextures.foot_cells_left_to_land(layout, mini_id, held, hidden_floor, box).get(at, false),
		"miniature cell with held room and hidden floor stays on the land")
	check(not GroundTextures.foot_cells_left_to_land(layout, mini_id, held, shown_floor, box).get(at, false),
		"miniature cell with drawn floor cuts the land")
	check(not GroundTextures.foot_cells_left_to_land(layout, mini_id, held, hidden_floor, box, true).get(at, false),
		"miniature cell under a shell keeps its cutout")
	check(not GroundTextures.foot_cells_left_to_land(layout, mini_id, held, hidden_floor, box).has(Vector2i(2, 0)),
		"empty cell outside miniature rooms is not left to the land by this rule")
	check(GroundTextures.foot_cells_left_to_land(layout, mini_id, held, hidden_floor, Rect2(20.0, 20.0, 4.0, 4.0)).is_empty(),
		"a member outside the detail box is not looked at")
	check_detail_bytes(map, mini_id)

func check_detail_bytes(map: MapCatalogue, mini_id: StringName) -> void:
	var window := MapWindow.new()
	window.catalogue = map
	var land := WorldTerrainScript.new()
	land.configure(make_surface(Vector2i(0, 0)), window, [])
	land.materials.append(ShaderMaterial.new())
	var inputs := LandInputsFile.new()
	var held: Dictionary[String, bool] = {"10": true}
	inputs.held_rooms[str(MapLayout.WORLD)] = held
	land.land_inputs = inputs
	var cells: Array[Vector3i] = [Vector3i(1, 0, 0)]
	land.takeup.base.space_cells[mini_id] = cells
	var horizon := MapHorizon.new()
	horizon.hidden_tiles[mini_id] = true
	var view := MapRoomView.new()
	view.id = "10"
	var ground := Node3D.new()
	var floor_node := Node3D.new()
	floor_node.name = RoomAttach.GROUND_NODE
	floor_node.visible = false
	ground.add_child(floor_node)
	view.add_child(ground)
	view.ground = ground
	root.add_child(view)
	window.views["10"] = view
	var textures: GroundTextures = land.textures
	check(not land.floor_drawn("10"), "the fixture floor starts hidden")
	textures.prepare_detail(horizon, map.layout)
	check_eq(cell_bytes(textures, Vector3i(1, 0, 0)), 0, "floor hidden: the held miniature cell stays on the land")
	floor_node.visible = true
	check(land.floor_drawn("10"), "the fixture floor is drawn")
	horizon.detail_revision += 1
	textures.prepare_detail(horizon, map.layout)
	check_eq(cell_bytes(textures, Vector3i(1, 0, 0)), GroundRaster.MASK_TEXELS * GroundRaster.MASK_TEXELS,
		"floor drawn: the miniature cell cuts the land")
	view.free()
	window.free()
	horizon.free()
	land.free()

func cell_bytes(textures: GroundTextures, cell: Vector3i) -> int:
	var texels: int = GroundRaster.MASK_TEXELS
	var side: int = GroundTextures.DETAIL_CELLS * texels
	var west: int = -GroundTextures.DETAIL_CELLS / 2
	var north: int = GroundTextures.DETAIL_CELLS / 2 - 1
	var cut: int = 0
	for j: int in range(texels):
		for i: int in range(texels):
			cut += int(textures.detail_bytes[((north - cell.y) * texels + j) * side + (cell.x - west) * texels + i] == 255)
	return cut

func check_turf_walled_props_and_serial(map: MapCatalogue, overlay: MapOverlay) -> void:
	var window := MapWindow.new()
	window.catalogue = map
	window.overlay = overlay
	window.current = "1"
	window.grid_enabled = true
	var view := MapRoomView.new()
	view.id = "2"
	var ground_node := Node3D.new()
	ground_node.name = "Ground"
	view.add_child(ground_node)
	var piece_a := Node3D.new()
	var piece_b := Node3D.new()
	view.add_child(piece_a)
	view.add_child(piece_b)
	for i: int in range(4):
		var wall := Node3D.new()
		view.wall_shells.append(wall)
		view.add_child(wall)
	view.long_sides[0] = [[piece_a, piece_b, Vector3i(-2, 0, 0), {}, Vector2(-0.5, 0.5)]]
	window.views["2"] = view
	window.guides.set_side("2", 0, true)
	check(window.guides.shows("2", 0), "WindowGuides starts visible when grid_enabled is true")
	var root_space := LocalSpaceRoot.new()
	root_space.space = &"space:test-apart-hut"
	var roof := MapRoof.new()
	roof.rooms = ["2"]
	roof.keeps_inside = true
	roof.set_meta("turf_model", true)
	root_space.roofs["2"] = roof
	window.local_spaces.space_roots[&"space:test-apart-hut"] = root_space
	var serial_before: int = window.views_serial
	window.update_owners("2")
	check(not ground_node.visible, "turf_walled room hides Ground")
	check(not piece_a.visible and not piece_b.visible, "turf_walled room hides long_sides pieces")
	check(not window.guides.shows("2", 0), "turf_walled room hides WindowGuides on long_sides")
	check(window.views_serial > serial_before, "hiding Ground bumps views_serial")
	var serial_after_first: int = window.views_serial
	window.update_owners("2")
	check_eq(window.views_serial, serial_after_first, "unchanged Ground visibility does not bump views_serial")
	var late_props := Node3D.new()
	late_props.name = "Props"
	view.add_child(late_props)
	window.props_piece(view, &"room.props")
	var props_node: Node3D = view.get_node_or_null("Props") as Node3D
	check(props_node != null and not props_node.visible, "Props built after turf_walled lid hides Ground starts hidden")
	roof.free()
	root_space.free()
	view.free()
	window.free()

func check_covered_room_follows(map: MapCatalogue, overlay: MapOverlay) -> void:
	var window := MapWindow.new()
	window.catalogue = map
	window.overlay = overlay
	window.current = "1"
	var view := MapRoomView.new()
	view.id = "2"
	var ground := Node3D.new()
	ground.name = "Ground"
	view.add_child(ground)
	for i: int in range(4):
		var wall := Node3D.new()
		view.wall_shells.append(wall)
		view.add_child(wall)
	window.views["2"] = view
	var root_space := LocalSpaceRoot.new()
	root_space.space = &"space:test-apart-hut"
	var roof := MapRoof.new()
	roof.capped_by = ["2"]
	roof.rooms = ["4"]
	roof.set_meta("turf_model", true)
	root_space.roofs["4"] = roof
	window.local_spaces.space_roots[&"space:test-apart-hut"] = root_space
	window.update_owners("2")
	check(not ground.visible, "a room held by a lid hides Ground from outside")
	window.current = "2"
	WindowRoofs.follow_turf_walls(window, roof, true)
	check(ground.visible, "a room held by a lid shows Ground when the body goes in")
	roof.free()
	root_space.free()
	view.free()
	window.free()
