# tier: fast
extends "res://tests/test_support.gd"

const RoomFingerprint = preload("res://tools/room_fingerprint.gd")
const RoomAround = preload("res://tools/lib/room_around.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const SIDE: int = 6
const HOME: String = "15"
const FAR: String = "36"
const DRAWN: Dictionary[String, Variant] = {
	"particles": {"kind": "drips", "family": "drips"},
	"ground_cover": {"kind": "mud", "family": "mud", "amount": "deep"},
	"waterfall": {"height": 6.0},
	"mist": {"density": 0.5, "sides": "all"},
	"gloom": 0.8,
}

var failed: bool = false
var map: MapCatalogue
var worlds: Dictionary[String, Array] = {}

func run() -> void:
	map = MapCatalogue.new()
	for y: int in range(SIDE):
		for x: int in range(SIDE):
			map.index_room({"room_id": str(1 + x + y * SIDE), "server_id": "", "name": "Room", "attributes": {},
				"map_position_enu": [x, y, 0], "fields": {"terrain": ["FOREST"]}, "exits": {}})
	BakedFixture.bake_input(map)
	readings()
	land()
	rock()
	print("Room around smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func baked(entry: Dictionary) -> Array:
	var named: String = JSON.stringify(entry)
	if not worlds.has(named):
		var catalogue: MapCatalogue = map.sibling()
		catalogue.bake_folder = map.bake_folder
		var overlay := MapOverlay.new()
		overlay.set_room_entry(HOME, entry)
		check_eq(BakedFixture.layout(catalogue, overlay), "", "The map with %s is laid out and baked" % named)
		check_eq(BakedFixture.ways(catalogue, overlay), "", "The map with %s has its edges baked" % named)
		worlds[named] = [catalogue, overlay]
	return worlds[named]

func printed(entry: Dictionary, room: String, surface: WorldSurfaceScript = null) -> Array[String]:
	var world: Array = baked(entry)
	return RoomFingerprint.around(RoomAround.new(world[0] as MapCatalogue, world[1] as MapOverlay, surface), room)

func readings() -> void:
	var bare: Array[String] = printed({}, HOME)
	check(bare == printed({}, HOME), "The same room prints the same twice")
	for field: String in DRAWN:
		var value: Variant = DRAWN[field]
		check(printed({field: value}, HOME) != bare, "A row of %s changes the room's print" % field)
		check(printed({field: value}, FAR) == bare_far(), "A row of %s leaves another room's print alone" % field)
	check(printed({"particles": {"kind": "drips"}}, HOME) == bare, "A particle kind with no family is not drawn and does not print")
	check(printed({"particles": {"kind": "drips", "family": "spray"}}, HOME) != printed({"particles": {"kind": "drips", "family": "drips"}}, HOME),
		"Another particle family is another print")

func bare_far() -> Array[String]:
	return printed({}, FAR)

func land_with(cell: Vector2i, height: float) -> WorldSurfaceScript:
	var made := WorldSurfaceScript.new()
	made.loaded = true
	made.east = SIDE - 1
	made.north = SIDE - 1
	made.width = SIDE
	made.height = SIDE
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	made.fine = Image.create_empty(SIDE * per, SIDE * per, false, Image.FORMAT_RH)
	made.fine.fill(Color(4.0, 0.0, 0.0))
	made.fine.fill_rect(Rect2i(cell.x * per, (made.north - cell.y) * per, per, per), Color(height, 0.0, 0.0))
	return made

func land() -> void:
	var cell: Vector3i = (baked({})[0] as MapCatalogue).layout.cell_of(HOME)
	var here := Vector2i(cell.x, cell.y)
	var flat: WorldSurfaceScript = land_with(here, 4.0)
	var raised: WorldSurfaceScript = land_with(here, 5.0)
	check(printed({}, HOME, flat) == printed({}, HOME, land_with(here, 4.001)), "Land under a step's height apart is the same land")
	check(printed({}, HOME, flat) != printed({}, HOME, raised), "Raised land changes the print of the room on it")
	check(printed({}, FAR, flat) == printed({}, FAR, raised), "Raised land leaves a far room's print alone")

func batch_of(places: PackedVector3Array) -> Array:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var colours := PackedColorArray()
	colours.resize(places.size())
	colours.fill(Color.GRAY)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_COLOR] = colours
	return [CaveShellMeshes.WALLS, arrays]

func rock() -> void:
	var ground := Rect2(0.0, 0.0, 10.0, 10.0)
	var inside: PackedInt64Array = RoomAround.points_in(batch_of([Vector3(1, 2, 3), Vector3(4, 2, 4)]), ground)
	var with_far: PackedInt64Array = RoomAround.points_in(batch_of([Vector3(1, 2, 3), Vector3(4, 2, 4), Vector3(40, 2, 4)]), ground)
	var moved: PackedInt64Array = RoomAround.points_in(batch_of([Vector3(1, 2, 3), Vector3(4, 3, 4)]), ground)
	check(inside.size() == 2 and inside == with_far, "Rock outside the room's ground does not count")
	check(inside != moved, "Rock that moved inside it does")
