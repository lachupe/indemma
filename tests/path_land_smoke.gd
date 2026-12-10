# tier: fast
extends "res://tests/test_support.gd"

# The land paints the trodden paths (docs/current/ground-and-ways.md, "Trodden paths"; package P3): GroundPath.rows() reads the layout's
# PathRecords, and GroundRaster's base paints each free cell at the lowest rank (Base.show_paths(), paint_path_cell()):
# the cell's ground kind byte PATH_MARK ("no room, a path"), the trail's width on the side the path comes in by and the
# side it leaves by, and where it crosses each (the record's crossing offsets, as room_offsets' bytes, kept clear of the
# corners as the floors' arms are: PathRecord.offset_on()). A made-up map, no
# map file, the fast tier:
#   - with the flag off (BaseInput.paths_on) nothing is painted, and the bytes are those of a base with no paths;
#   - on, the cells of an X (two free cells round the corner) and of a W (three free cells straight on) are marked, with
#     their widths and offsets, the offsets carried across each side the path crosses (the same byte from the cells
#     either side, and the record's own); the mask is untouched (the land runs on under a path);
#   - a steep record is painted as any other (package P8), a river's channel is not;
#   - Discovery: a path shows only when both its rooms are entered and no secret door on its way is unfound; taken in
#     a discovery at a time (show_paths()) it leaves the bytes a base worked out whole with the same knowledge makes.
#
#   ./run.sh --headless --script tests/path_land_smoke.gd

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const WEST: int = -10
const NORTH: int = 20
const EAST: int = 400
const SOUTH: int = -10

var failed: bool = false

## A room of the made-up map: its exits {direction: to}, its terrain, and the directions whose exit is a secret door.
func add(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}, terrain: String = "FIELD", secret: Array = []) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT", "DOOR"] if direction in secret else ["EXIT"], "outgoing": [str(exits[direction])],
			"door_name": "", "door_flags": ["HIDDEN"] if direction in secret else [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	# X: east to the room north of it, over the free cells east and north-east of it; the way back west.
	add(map, "100", Vector3i(0, 0, 0), {"east": "101"})
	add(map, "101", Vector3i(0, 1, 0), {"west": "100"})
	# W over three free cells straight on, and back.
	add(map, "140", Vector3i(80, 0, 0), {"east": "141"})
	add(map, "141", Vector3i(84, 0, 0), {"west": "140"})
	# W-river: water on to water over a free cell.
	add(map, "150", Vector3i(100, 0, 0), {"east": "151"}, "WATER")
	add(map, "151", Vector3i(102, 0, 0), {"west": "150"}, "WATER")
	# W over one free cell through a secret door, and back through it.
	add(map, "170", Vector3i(140, 0, 0), {"east": "171"}, "FIELD", ["east"])
	add(map, "171", Vector3i(142, 0, 0), {"west": "170"}, "FIELD", ["west"])
	# A rise too steep: the land under the room it leads to stands 20 over the room it leaves.
	add(map, "290", Vector3i(320, 0, 0), {"east": "291"})
	add(map, "291", Vector3i(322, 0, 0), {})
	return map

func surface() -> WorldSurfaceScript:
	var made := WorldSurfaceScript.new()
	made.loaded = true
	made.west = WEST
	made.east = EAST
	made.south = SOUTH
	made.north = NORTH
	made.width = made.east - made.west + 1
	made.height = made.north - made.south + 1
	made.classes = Image.create(made.width, made.height, false, Image.FORMAT_RGBA8)
	made.classes.fill(Color(0, 0, 0, 0))
	# The river's cell (0.78) is free.
	made.classes.set_pixel(101 - made.west, made.north - 0, Color(0, 0, 0.78, 0))
	return made

## A base of the made-up map's level 0, worked out whole (GroundRaster.build()).
func build(table: GroundTable, rows: Array[GroundPath], on: bool, enabled: bool = false,
		visited: Dictionary = {}, secrets: Dictionary = {}) -> GroundRaster.Base:
	var input := GroundRaster.BaseInput.new()
	input.table = table
	input.west = WEST
	input.north = NORTH
	input.width = EAST - WEST + 1
	input.height = NORTH - SOUTH + 1
	input.enabled = enabled
	input.visited = visited
	input.secrets = secrets
	input.mipmaps = false
	input.paths_on = on
	if on:
		input.paths = rows
	return GroundRaster.build(input)["base"]

func at(base: GroundRaster.Base, cell: Vector2i) -> int:
	return (base.north - cell.y) * base.width + (cell.x - base.west)

## The cells whose ground is marked as a path's.
func marked(base: GroundRaster.Base) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for index: int in range(base.width * base.height):
		if base.grounds[index * 4 + 3] == GroundRaster.PATH_MARK:
			found.append(Vector2i(base.west + index % base.width, base.north - index / base.width))
	return found

func same_bytes(a: GroundRaster.Base, b: GroundRaster.Base) -> bool:
	return a.mask == b.mask and a.grounds == b.grounds and a.roads == b.roads and a.offsets == b.offsets

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	var layout: MapLayout = map.layout
	LayoutLand.set_land(layout, func(x: int, y: int) -> float: return 20.0 if x == 322 and y == 0 else 0.0)
	var baking: MapOverlay = BakedFixture.baking(overlay)
	PathRules.find_all(layout, map, baking, surface())
	var x: PathRecord = layout.path_of("100", "east")
	var w: PathRecord = layout.path_of("140", "east")
	var secret: PathRecord = layout.path_of("170", "east")
	var river: PathRecord = layout.path_of("150", "east")
	var steep: PathRecord = layout.path_of("290", "east")
	check(x != null and x.kind == PathRecord.X and x.cells == [Vector2i(1, 0), Vector2i(1, 1)], "the X: %s" % x)
	check(w != null and w.kind == PathRecord.W and w.cells.size() == 3, "the W over three: %s" % w)
	check(secret != null and secret.cells == [Vector2i(141, 0)], "the W through a secret door: %s" % secret)
	check(river != null and river.river, "the river's channel: %s" % river)
	check(steep != null and steep.steep, "the steep record: %s" % steep)
	if x == null or w == null or secret == null or river == null or steep == null:
		end_test(1)
		return
	LayoutFacts.fill(map, baking)
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var table: GroundTable = GroundTable.of(map, map.layout)
	check(not table.stats.has("error") and table.ids.size() == 10, "the table holds the ten rooms of level 0: %s" % [table.stats])
	var rows: Array[GroundPath] = GroundPath.rows(layout.room_rows)
	check(rows.size() == 4, "four paths to paint, one a pair (the X, the W, the secret door's W, the steep one), not the river's: %d" % rows.size())

	# The flag off: nothing painted, and the bytes are a base's with no paths.
	var off: GroundRaster.Base = build(table, rows, false)
	var bare: GroundRaster.Base = build(table, [], false)
	check(marked(off).is_empty() and same_bytes(off, bare) and off.paths.is_empty(), "With the flag off no path is painted: %s" % [marked(off)])
	var any_road: bool = false
	for byte: int in off.roads:
		any_road = any_road or byte != 0
	check(not any_road, "and no road (the made-up rooms have none)")

	# The flag on, Discovery mode off: every path's cells.
	var on: GroundRaster.Base = build(table, rows, true)
	var cells: Array[Vector2i] = marked(on)
	cells.sort()
	var expected: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(81, 0), Vector2i(82, 0), Vector2i(83, 0), Vector2i(141, 0), Vector2i(321, 0)]
	check(cells == expected, "With the flag on the free cells of the X, the W, the secret door's W and the steep one are marked: %s" % [cells])
	check(not cells.has(Vector2i(101, 0)), "not the river's channel")
	check(on.mask == off.mask, "The mask is untouched: the land runs on under a path")
	var width: float = float(WayShape.TRAIL["width"])
	var trail: int = roundi(width * GroundRaster.ROAD_STEP)
	for cell: Vector2i in cells:
		var index: int = at(on, cell)
		check(on.grounds[index * 4] == 0 and on.grounds[index * 4 + 1] == 0 and on.grounds[index * 4 + 2] == 0 and on.ground_owner[index] == 0,
			"%s: no room's colour, no owner" % cell)
	# The X: (1, 0) in by its west side, out by its north; (1, 1) in by its south, out by its west into 101's east.
	var first: int = at(on, Vector2i(1, 0))
	var second: int = at(on, Vector2i(1, 1))
	check(on.roads.slice(first * 4, first * 4 + 4) == PackedByteArray([trail, trail, 0, 0]),
		"X's first cell: the trail on its west and north sides: %s" % [on.roads.slice(first * 4, first * 4 + 4)])
	check(on.roads.slice(second * 4, second * 4 + 4) == PackedByteArray([trail, 0, 0, trail]),
		"X's second cell: the trail on its south and west sides: %s" % [on.roads.slice(second * 4, second * 4 + 4)])
	var wanted: Array[int] = [GroundModel.path_offset_byte(0, x.crossings[0].offset, width), GroundModel.path_offset_byte(1, x.crossings[1].offset, width),
		GroundModel.path_offset_byte(3, x.crossings[1].offset, width), GroundModel.path_offset_byte(0, x.crossings[2].offset, width)]
	check(on.offsets[first * 4] == wanted[0] and on.offsets[first * 4 + 1] == wanted[1] and on.offsets[first * 4 + 2] == GroundRaster.OFFSET_ZERO
		and on.offsets[second * 4 + 3] == wanted[2] and on.offsets[second * 4] == wanted[3] and on.offsets[second * 4 + 1] == GroundRaster.OFFSET_ZERO,
		"X's offsets are the record's crossings': %s %s, wanted %s" % [on.offsets.slice(first * 4, first * 4 + 4), on.offsets.slice(second * 4, second * 4 + 4), wanted])
	check(on.offsets[first * 4 + 1] == on.offsets[second * 4 + 3], "the crossing between X's two cells is the same point from either")
	# The offsets as a floor reads them: a north or south side's to the east, a west or east one's to the south.
	# kept clear of the corners as the floors' arms are (PathRecord.offset_on(): half the width and half a unit).
	var reach: float = Grid.SIZE * 0.5 - width * 0.5 - PathRecord.CORNER_CLEAR
	var units: float = (on.offsets[first * 4] - GroundRaster.OFFSET_ZERO) / RoadOffsets.OFFSET_STEP
	check(absf(units - clampf(-x.crossings[0].offset * Grid.SIZE, -reach, reach)) <= 0.5 / RoadOffsets.OFFSET_STEP + 0.0001,
		"a west side's offset runs south, the record's north: %.3f units, record %.3f" % [units, x.crossings[0].offset])
	check(GroundModel.path_offset_byte(1, 0.5, width) == GroundRaster.OFFSET_ZERO + roundi(reach * RoadOffsets.OFFSET_STEP)
		and GroundModel.path_offset_byte(0, 0.5, width) == GroundRaster.OFFSET_ZERO - roundi(reach * RoadOffsets.OFFSET_STEP)
		and GroundModel.path_offset_byte(2, 0.1, width) == GroundRaster.OFFSET_ZERO - roundi(1.6 * RoadOffsets.OFFSET_STEP),
		"an offset at a corner is kept %.1f units off the middle; one well inside is taken as it is" % reach)
	# The W: each crossing between its cells carried across, the same byte either side, the record's own.
	var carried: bool = true
	for k: int in range(1, 3):
		var west_cell: int = at(on, w.cells[k - 1])
		var east_cell: int = at(on, w.cells[k])
		carried = carried and on.offsets[west_cell * 4 + 2] == on.offsets[east_cell * 4] \
			and on.offsets[east_cell * 4] == GroundModel.path_offset_byte(0, w.crossings[k].offset, width)
		carried = carried and on.roads[west_cell * 4 + 2] == trail and on.roads[east_cell * 4] == trail \
			and on.roads[east_cell * 4 + 1] == 0 and on.roads[east_cell * 4 + 3] == 0
	check(carried, "The W's crossings are carried from cell to cell, at the record's offsets")
	check(on.offsets[at(on, w.cells[0]) * 4] == GroundModel.path_offset_byte(0, w.crossings[0].offset, width)
		and on.offsets[at(on, w.cells[2]) * 4 + 2] == GroundModel.path_offset_byte(2, w.crossings[3].offset, width),
		"and its first and last crossings, where the floors' arms of the two rooms meet it")

	# Discovery: none until both rooms are entered; the secret door's once found too.
	var seen: Dictionary = {}
	var found_doors: Dictionary = {}
	var none: GroundRaster.Base = build(table, rows, true, true, seen, found_doors)
	check(marked(none).is_empty(), "Discovery on, nothing entered: no path")
	seen = {"100": true, "140": true, "141": true, "170": true, "171": true}
	var some: GroundRaster.Base = build(table, rows, true, true, seen, found_doors)
	var shown: Array[Vector2i] = marked(some)
	shown.sort()
	check(shown == [Vector2i(81, 0), Vector2i(82, 0), Vector2i(83, 0)],
		"one room of the X entered, both of the W, the secret door not found: the W's cells alone: %s" % [shown])
	# Taken in a discovery at a time: 101 entered, then the secret door found from the far side, then from the near.
	# The course's door is the from room's exit (MapPresentation.path_shown() asks it alone, as the floors' arms do).
	seen["101"] = true
	some.tracking = true
	check(some.show_paths(true, seen, found_doors) == 1, "101 entered shows the X")
	var door_row: GroundPath = null
	for row: GroundPath in rows:
		if not row.doors.is_empty():
			door_row = row
	check(door_row != null and door_row.from == secret.from and door_row.doors == [[secret.from, secret.dir]],
		"the secret door on the way is the from room's exit: %s" % [door_row.doors if door_row != null else []])
	var near: String = secret.from
	var far: String = "171" if near == "170" else "170"
	found_doors = {far: {"west" if far == "171" else "east": true}}
	check(some.show_paths(true, seen, found_doors) == 0, "the door found from the far side alone shows nothing yet")
	found_doors[near] = {secret.dir: true}
	check(some.show_paths(true, seen, found_doors) == 1 and some.show_paths(true, seen, found_doors) == 0,
		"found from the side the course leaves by, the secret door's W shows, once")
	var whole: GroundRaster.Base = build(table, rows, true, true, seen, found_doors)
	# (The room 101 itself is not taken in here, as GroundDiscovery.add_discoveries() would: its own cell aside.)
	check(some.roads == whole.roads and some.offsets == whole.offsets and marked(some) == marked(whole) and marked(whole).size() == 6,
		"taken in a discovery at a time, the paths are those of a base worked out whole with the same knowledge")
	check(some.dirty[GroundRaster.GROUNDS].has_area() and some.dirty[GroundRaster.ROADS].has_area()
		and some.dirty[GroundRaster.OFFSETS].has_area(), "and what changed is noted for the textures")
	check(GroundPath.shown(rows[0], false, {}, {}), "with Discovery mode off a path always shows")
	print("Path land smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
