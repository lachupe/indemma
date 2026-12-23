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
	"envelope": {"place": "Cavern", "preset": OverlaySchema.ENVELOPE_PRESETS[0], "edge": OverlaySchema.ENVELOPE_EDGES[0],
		"origin": OverlaySchema.ENVELOPE_ORIGINS[0], "evidence": "words", "reach": OverlaySchema.ENVELOPE_REACH.x},
}

class WetSurface extends WorldSurfaceScript:
	var wet: Rect2i

	func reach_at(i: int, j: int) -> int:
		return 1 if wet.has_point(Vector2i(i, j)) else 0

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
	water()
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
	return land_on(WorldSurfaceScript.new(), cell, height)

func land_on(made: WorldSurfaceScript, cell: Vector2i, height: float) -> WorldSurfaceScript:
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
	check(printed({}, HOME, flat) == printed({}, HOME, land_with(here, 4.001)), "Land that rounds to the same step is the same land")
	check(printed({}, HOME, flat) != printed({}, HOME, raised), "Raised land changes the print of the room on it")
	check(printed({}, FAR, flat) == printed({}, FAR, raised), "Raised land leaves a far room's print alone")

func water_with(cell: Vector2i, flow: Vector2, marsh: int = 0) -> WorldSurfaceScript:
	var made := WetSurface.new()
	land_on(made, cell, 4.0)
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	made.water_levels = PackedFloat32Array([0.0, 5.0])
	made.water_flows = PackedVector2Array([Vector2.ZERO, flow])
	made.water_marsh = PackedByteArray([0, marsh])
	made.water_sea = PackedByteArray([0, 0])
	made.wet = Rect2i(cell.x * per + 1, (made.north - cell.y) * per + 1, 3, 1)
	return made

func water() -> void:
	var cell: Vector3i = (baked({})[0] as MapCatalogue).layout.cell_of(HOME)
	var here := Vector2i(cell.x, cell.y)
	var still: Array[String] = printed({}, HOME, water_with(here, Vector2.ZERO))
	check(still != printed({}, HOME, land_with(here, 4.0)), "Water on a room's ground changes its print")
	check(still != printed({}, HOME, water_with(here, Vector2(1.0, 0.0))), "Water that flows another way is another print")
	check(still != printed({}, HOME, water_with(here, Vector2.ZERO, 1)), "Water that became a marsh is another print")
	check(printed({}, FAR, water_with(here, Vector2.ZERO)) == printed({}, FAR, water_with(here, Vector2(1.0, 0.0))),
		"Another flow leaves a far room's print alone")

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
