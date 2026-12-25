# tier: fast
extends "res://tests/test_support.gd"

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
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("Foot ground owned smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
