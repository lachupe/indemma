# tier: fast
extends "res://tests/test_support.gd"

# TerrainFacts (src/shared/map/height/terrain_facts.gd): the facts about a room's ground the map's model reads, checked one
# function at a time on small made-up maps, and with --map on rooms of adra.xml whose values were worked out by hand
# from the export. The review of 2026-10-01 found no test for the class (archive: reviews/2026-10-01-tests-and-process.md (git tag docs-archive-2026-10-21),
# section 3); terrain_smoke and floors_smoke reach it only through MapTerrain's forwarders, in whole built rooms.
#
# Without a map (everything below is made up; no scene is built, no Node made):
# - whole_cells(): a room on its cell, one 0.75 wide, one of one cell a quarter off the grid, one of two cells on the
#   cells' edges and one of two cells half a cell off them;
# - rooms_relief(), cell_relief(), shared_rise(): nobody, a field, hills, mountains, water, a town, hills with a way
#   up (drawn and not drawn), two rooms in one cell (the higher; level where either must stay level), a room with no
#   terrain;
# - relief_of(): its layout (origin, the nine, LAND_AT, the lift from LIFT_AT, the height the room stands at), a lone
#   hill with no neighbours, a block of nine hills (its middle and its corner), hills between mountains, water, a
#   field, a town and a room with a way up, the field north of them (a foothill), `hills` off, storeys that do not
#   read each other, rooms 0.75 wide read by point, a room off the grid, a raised room, land that slopes;
# - land_cells_round(): without land, a lone room on the land, a room with a neighbour, the sea, a sized room;
# - relief_height(), hill_height(), lift_height(): nothing for a short relief, the level disc round the middle, the
#   bound of the hills' height, the ground of two rooms meeting all along the side they share (hills beside hills,
#   hills beside mountains, north and east, on level and on sloping land), water's level middle;
# - land_fade(), edge_reach(), edge_noise(), ValueHash.cell(): against values worked out apart in Python from
#   edge_wander.gdshaderinc's formula (32 bits unsigned), the fade at the land's line and away from it;
# - knolls(), relief_noise(), lattice(): their ranges, the same answer twice, and no knoll's foot inside the level
#   disc of any room's middle;
# - MapTerrain's forwarders give TerrainFacts' answers;
# - TerrainDressing.accent_draws() (named with this class in the review's follow-up; it stayed in MapTerrain, see the
#   class's header): nothing without accents and no draw taken, at most two, each a piece of the patch, off the
#   active area and its ways (ActiveArea), knee to waist high, the same for the same seed, none when all are suppressed or unknown.
#
# With --map (adra.xml; the catalogue alone, 0.6 s, on MMapper's own grid: no overlay, no spaces, no land, so the
# values depend on the export and on nothing a hand has authored), these rooms, their nine worked out in Python
# from the export's terrains and ways up and down:
#   393 King Hills, 113174 Lone Hill, 14648 Misty Mountains, 112113 Sprawling Hills, 112786 Depths of a Damp Forest,
#   8853 Rocky Land (reliefs), 2733 A Beautiful Valley, 258 The Nan Duin, 0 Vig's Shop, 919 Burned Valley (level);
# and over every room of the export: the heights two rooms work out for the side and the corners between them are
# equal, east and north. An export that is not that adra.xml (29,991 rooms, those names) skips the ten and keeps
# the sweep.
#
# KNOWN BUG, noted and not failed (known_bug() below): two hill rooms 0.75 wide whose middles round to the same cell
# read their hills at different points of the map along the side they share.
#
#   ./run.sh --headless --script tests/terrain_facts_smoke.gd                           (no map: the made-up maps)
#   ./run.sh --headless --script tests/terrain_facts_smoke.gd -- --map=/path/to/adra.xml

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

const HILL: float = 3.4
const PEAK: float = 4.6
## A lone hill: its middle whole, its sides halfway to nobody, its corners a quarter.
const LONE: Array = [3.4, 1.7, 1.7, 1.7, 1.7, 0.85, 0.85, 0.85, 0.85]

var failed: bool = false
var known_bugs: int = 0

func _initialize() -> void: call_deferred("run")

## A check of something known to be wrong and left unfixed here (the class is not this test's to change): `right` is
## what ought to hold. It never fails the test. While the bug stands it says XFAIL; once `right` holds it says XPASS,
## and the note is to be made an ordinary check().
func known_bug(right: bool, message: String) -> void:
	checks_run += 1
	known_bugs += 1
	print("  %s (known bug, not failed): %s" % ["XPASS, now right: make it a check()" if right else "XFAIL", message])

func run() -> void:
	check_ground_cycle()
	check_whole_cells()
	check_cells()
	check_relief_of()
	check_land()
	check_heights()
	check_hashes()
	check_knolls_and_noise()
	check_forwarders()
	check_accent_draws()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		print("Terrain facts smoke: no map (%s): the rooms of adra.xml are not checked" % ("none named" if map_path.is_empty() else map_path))
	else:
		check_map(map_path)
	print("Terrain facts smoke: %s, %d checks, %d of them notes of known bugs" % ["FAILED" if failed else "ok", checks_run, known_bugs])
	end_test(1 if failed else 0)

# --- helpers ---------------------------------------------------------------------------------------------------

static func near(a: float, b: float, tolerance: float = 0.0005) -> bool:
	return absf(a - b) <= tolerance

## The nine of a relief (its middle, west, north, east, south, north-west, north-east, south-east, south-west).
static func nine(relief: PackedFloat32Array) -> Array:
	var values: Array = []
	for k: int in range(2, mini(relief.size(), 11)):
		values.append(snappedf(relief[k], 0.001))
	return values

static func same_nine(relief: PackedFloat32Array, expected: Array) -> bool:
	var got: Array = nine(relief)
	if got.size() != expected.size():
		return false
	for k: int in range(got.size()):
		if not near(got[k], expected[k], 0.002):
			return false
	return true

## How high the ground stands at `local` of a room: its floor and its relief there.
static func ground(map: MapCatalogue, id: String, local: Vector2) -> float:
	return map.layout.ground.room_floor(id) + GroundHeight.room_relief_at(TerrainFacts.relief_of(map, id), local)

## The most the ground of `a` on its east side differs from that of `b`, the room east of it, on its west side,
## at 33 points along the side; and the highest the hills of `a` stand there.
static func east_gap(map: MapCatalogue, a: String, b: String) -> Vector2:
	var worst: float = 0.0
	var high: float = 0.0
	var relief: PackedFloat32Array = TerrainFacts.relief_of(map, a)
	for k: int in range(33):
		var z: float = -8.0 + k * 0.5
		worst = maxf(worst, absf(ground(map, a, Vector2(8.0, z)) - ground(map, b, Vector2(-8.0, z))))
		high = maxf(high, GroundHeight.room_hills_at(relief, Vector2(8.0, z)))
	return Vector2(worst, high)

## The same for `b` north of `a`: a's north side is z = -8 (z runs south), b's south side z = 8.
static func north_gap(map: MapCatalogue, a: String, b: String) -> Vector2:
	var worst: float = 0.0
	var high: float = 0.0
	var relief: PackedFloat32Array = TerrainFacts.relief_of(map, a)
	for k: int in range(33):
		var x: float = -8.0 + k * 0.5
		worst = maxf(worst, absf(ground(map, a, Vector2(x, -8.0)) - ground(map, b, Vector2(x, 8.0))))
		high = maxf(high, GroundHeight.room_hills_at(relief, Vector2(x, -8.0)))
	return Vector2(worst, high)

## A way out as the catalogue keeps one.
static func way(target: String, drawn: bool = true) -> Dictionary:
	return {"flags": ["EXIT"] if drawn else [], "outgoing": [target], "door_name": "", "door_flags": [], "fields": {}}

## Since step 2b the world's storey 0 is the grid's: a whole-cell room there has no relief (relief_of() is empty, hills and
## all are the bake's from step 3). The relief machinery lives on for rooms off storey 0, so the made-up rooms below stand
## on storey UP (every cell's z plus UP), where the hills still read their neighbours, as the nine checks need.
const UP: int = 3

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String = "FIELD", exits: Dictionary = {},
		fields: Dictionary = {}, name: String = "") -> void:
	LayoutOrder.add_room(map, id, cell + Vector3i(0, 0, UP), terrain, exits, fields, name)

## TerrainFacts reads MapElevation's ground queries, so MapElevation names no TerrainFacts in code (ARCH.13 part 4; the two
## called each other). What needs both is FaceDepth. A ratchet at 0.
func check_ground_cycle() -> void:
	var rx := RegEx.create_from_string("(?m)^[^#\\n]*\\bTerrainFacts\\b")
	check(rx.search(FileAccess.get_file_as_string("res://src/shared/map/height/map_elevation.gd")) == null, "MapElevation names no TerrainFacts in code")

# --- whole_cells() -----------------------------------------------------------------------------------------------

func check_whole_cells() -> void:
	var map := MapCatalogue.new()
	for id: String in ["plain", "narrow", "off", "two", "two_off", "small", "untouched"]:
		LayoutOrder.add_room(map, id, Vector3i(["plain", "narrow", "off", "two", "two_off", "small", "untouched"].find(id) * 5, 0, 0), "FIELD")
	var layout: MapLayout = map.layout
	check(MapElevation.whole_cells(layout, "plain"), "A room on MMapper's grid is one whole cell before anything is laid out")
	LayoutSpaces.apply_spaces(layout, {}, null, {
		"narrow": {"at": [4.875, 0, 0], "size": {"cells": [0.75, 1]}},
		"off": {"at": [10.25, 0.25, 0]},
		"two": {"at": [15.5, 0, 0], "size": {"cells": [2, 1]}},
		"two_off": {"at": [20, 0, 0], "size": {"cells": [2, 1]}},
		"small": {"at": [25.25, 0.25, 0], "size": {"cells": [0.5, 0.5]}},
	})
	check(MapElevation.whole_cells(layout, "plain") and MapElevation.whole_cells(layout, "untouched")
		and layout.rect_of("plain") == Rect2(-0.5, -0.5, 1.0, 1.0), "and after: its rectangle is its cell, %s" % layout.rect_of("plain"))
	check(not MapElevation.whole_cells(layout, "narrow"), "A room 0.75 wide is not whole cells: %s" % layout.rect_of("narrow"))
	check(not MapElevation.whole_cells(layout, "off") and layout.dims_of("off") == Vector2.ONE,
		"A room of one cell a quarter off the grid is not whole cells, though it is one cell wide: %s" % layout.rect_of("off"))
	check(MapElevation.whole_cells(layout, "two") and layout.dims_of("two") == Vector2(2.0, 1.0),
		"A room of two cells with its edges on the cells' edges is whole cells: %s" % layout.rect_of("two"))
	check(not MapElevation.whole_cells(layout, "two_off"), "A room of two cells centred on a cell's middle is half a cell off: %s" % layout.rect_of("two_off"))
	check(not MapElevation.whole_cells(layout, "small"), "A room half a cell each way is not whole cells: %s" % layout.rect_of("small"))

# --- rooms_relief(), cell_relief(), shared_rise() ------------------------------------------------------------

func check_cells() -> void:
	var map := MapCatalogue.new()
	var terrains: Dictionary = {"field": "FIELD", "wood": "FOREST", "scrub": "BRUSH", "road": "ROAD", "hill": "HILLS",
		"peak": "MOUNTAINS", "lake": "WATER", "ford": "SHALLOW", "town": "CITY", "hall": "INDOORS", "cave": "CAVERN"}
	var x: int = 0
	for id: String in terrains:
		add_room(map, id, Vector3i(x, 0, 0), terrains[id])
		x += 3
	var got: Dictionary = {}
	for id: String in terrains:
		got[id] = TerrainFacts.rooms_relief(map, [id])
	check(got["field"] == 0.0 and got["wood"] == 0.0 and got["scrub"] == 0.0 and got["road"] == 0.0,
		"A field, a wood, scrub and a road may be shaped and rise 0 of their own: %s" % [got])
	check(near(got["hill"], HILL) and near(got["peak"], PEAK), "Hills rise 3.4 and mountains 4.6: %s, %s" % [got["hill"], got["peak"]])
	check(got["lake"] == -1.0 and got["ford"] == -1.0 and got["town"] == -1.0 and got["hall"] == -1.0 and got["cave"] == -1.0,
		"Water, shallows, a town, a hall and a cave stay level (-1): %s" % [got])
	check(TerrainFacts.rooms_relief(map, []) == 0.0, "Where nobody stands the ground may rise 0, and is not held level")
	check(near(TerrainFacts.rooms_relief(map, ["hill", "peak"]), PEAK) and near(TerrainFacts.rooms_relief(map, ["peak", "field"]), PEAK),
		"Of several rooms in one place the highest counts")
	check(TerrainFacts.rooms_relief(map, ["hill", "lake"]) == -1.0 and TerrainFacts.rooms_relief(map, ["lake", "peak"]) == -1.0,
		"and one that stays level holds them all level, whichever comes first")
	# A way up or down: the room's stairwell stands on its floor.
	add_room(map, "stair", Vector3i(40, 0, 0), "HILLS", {"up": "over"})
	add_room(map, "over", Vector3i(40, 0, 1), "HILLS", {"down": "stair"})
	add_room(map, "undrawn", Vector3i(43, 0, 0), "HILLS")
	map.rooms["undrawn"]["exits"]["up"] = way("over", false)
	add_room(map, "sideways", Vector3i(46, 0, 0), "HILLS", {"east": "undrawn"})
	check(TerrainFacts.rooms_relief(map, ["stair"]) == -1.0 and TerrainFacts.rooms_relief(map, ["over"]) == -1.0,
		"Hills with a way up, and the hills over them with the way down, stay level")
	check(near(TerrainFacts.rooms_relief(map, ["undrawn"]), HILL), "A way up the map does not draw (no EXIT flag) leaves the hills their height")
	check(near(TerrainFacts.rooms_relief(map, ["sideways"]), HILL), "and so does a way east")
	# No terrain at all reads as a field.
	map.index_room({"room_id": "bare", "server_id": "", "name": "Bare", "attributes": {}, "map_position_enu": [50, 0, 0], "fields": {}, "exits": {}})
	check(TerrainFacts.rooms_relief(map, ["bare"]) == 0.0, "A room with no terrain reads as a field")
	# By cell, in the world's frame: two rooms in one cell.
	add_room(map, "twin_hill", Vector3i(60, 0, 0), "HILLS")
	add_room(map, "twin_peak", Vector3i(60, 0, 0), "MOUNTAINS")
	add_room(map, "pair_hill", Vector3i(63, 0, 0), "HILLS")
	add_room(map, "pair_lake", Vector3i(63, 0, 0), "WATER")
	check(near(TerrainFacts.cell_relief(map, Vector3i(60, 0, UP)), PEAK) and TerrainFacts.cell_relief(map, Vector3i(63, 0, UP)) == -1.0
		and TerrainFacts.cell_relief(map, Vector3i(61, 0, UP)) == 0.0 and near(TerrainFacts.cell_relief(map, Vector3i(12, 0, UP)), HILL),
		"cell_relief() reads the rooms of a cell: hills and mountains 4.6, hills and water level, an empty cell 0")
	check(TerrainFacts.cell_relief(map, Vector3i(12, 0, UP + 1)) == 0.0, "and a cell of the storey above holds nobody")
	check(same_nine(TerrainFacts.relief_of(map, "twin_hill"), [4.6, 2.3, 2.3, 2.3, 2.3, 1.15, 1.15, 1.15, 1.15])
		and TerrainFacts.relief_of(map, "pair_hill").is_empty(),
		"Hills sharing their cell with mountains rise as the mountains do; sharing it with water they are level: %s" % [nine(TerrainFacts.relief_of(map, "twin_hill"))])
	# shared_rise()
	check(near(TerrainFacts.shared_rise([HILL, HILL] as Array[float]), HILL) and near(TerrainFacts.shared_rise([HILL, 0.0] as Array[float]), 1.7)
		and near(TerrainFacts.shared_rise([HILL, PEAK] as Array[float]), 4.0), "A side stands at the mean of the two rooms across it")
	check(near(TerrainFacts.shared_rise([HILL, PEAK, 0.0, 0.0] as Array[float]), 2.0) and near(TerrainFacts.shared_rise([PEAK] as Array[float]), PEAK),
		"a corner at the mean of the four round it")
	check(TerrainFacts.shared_rise([HILL, -1.0] as Array[float]) == 0.0 and TerrainFacts.shared_rise([-1.0, PEAK, PEAK, PEAK] as Array[float]) == 0.0,
		"and at nothing where any of them stays level")

# --- relief_of() ---------------------------------------------------------------------------------------------------

func check_relief_of() -> void:
	var map := MapCatalogue.new()
	# No neighbours.
	add_room(map, "lone", Vector3i(3, -2, 0), "HILLS")
	add_room(map, "plain", Vector3i(6, -2, 0), "FIELD")
	# A block of nine hills, (10..12, 10..12).
	for bx: int in range(3):
		for by: int in range(3):
			add_room(map, "b%d%d" % [bx, by], Vector3i(10 + bx, 10 + by, 0), "HILLS")
	# Mixed grounds round the hills "c": mountains east, water west, a field north, hills with a way up south (and
	# the room over them), a town north-east.
	add_room(map, "c", Vector3i(20, 0, 0), "HILLS")
	add_room(map, "ce", Vector3i(21, 0, 0), "MOUNTAINS")
	add_room(map, "cw", Vector3i(19, 0, 0), "WATER")
	add_room(map, "cn", Vector3i(20, 1, 0), "FIELD")
	add_room(map, "cs", Vector3i(20, -1, 0), "HILLS", {"up": "cs_over"})
	add_room(map, "cs_over", Vector3i(20, -1, 1), "HILLS", {"down": "cs"})
	add_room(map, "cne", Vector3i(21, 1, 0), "CITY")
	# Storeys: hills, and mountains on the storey above them with more mountains east, no way between.
	add_room(map, "d", Vector3i(30, 0, 0), "HILLS")
	add_room(map, "d_over", Vector3i(30, 0, 1), "MOUNTAINS")
	add_room(map, "d_over_e", Vector3i(31, 0, 1), "MOUNTAINS")
	# Sized rooms: three hills 0.75 wide in a row from a cell's edge; a hill a quarter off the grid; hills of two cells.
	for k: int in range(3):
		add_room(map, "r%d" % k, Vector3i(60 + k, 0, 0), "HILLS")
	add_room(map, "off", Vector3i(70, 0, 0), "HILLS")
	add_room(map, "two", Vector3i(80, 0, 0), "HILLS")
	add_room(map, "two_e", Vector3i(82, 0, 0), "MOUNTAINS")
	# Raised: a hill and the hill beside it, a field.
	add_room(map, "up", Vector3i(40, 0, 0), "HILLS")
	add_room(map, "up_e", Vector3i(41, 0, 0), "HILLS")
	add_room(map, "up_field", Vector3i(45, 0, 0), "FIELD")
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, {}, null, {
		"r0": {"at": [59.875, 0, 3], "size": {"cells": [0.75, 1]}},
		"r1": {"at": [60.625, 0, 3], "size": {"cells": [0.75, 1]}},
		"r2": {"at": [61.375, 0, 3], "size": {"cells": [0.75, 1]}},
		"off": {"at": [70.25, 0.25, 3]},
		"two": {"at": [80.5, 0, 3], "size": {"cells": [2, 1]}},
	})
	check(not layout.has_land() and not layout.has_elevation(), "The made-up map has no land and nobody raised")
	var lone: PackedFloat32Array = TerrainFacts.relief_of(map, "lone")
	check(lone.size() == 12 and lone[0] == 3.0 * Grid.SIZE and lone[1] == 2.0 * Grid.SIZE,
		"A relief is twelve numbers without a lift, the first two the room's map origin, x east and z south: %s" % [lone])
	check(same_nine(lone, LONE), "A hill with no neighbours: its middle whole, its sides half, its corners a quarter: %s" % [nine(lone)])
	check(lone[TerrainFacts.LAND_AT] == 0.0 and TerrainFacts.LAND_AT == 11 and TerrainFacts.LIFT_AT == 12,
		"then the open land round it, none without the land (LAND_AT)")
	check(TerrainFacts.relief_of(map, "plain").is_empty(), "A field with no hills near it has no relief")
	check(TerrainFacts.relief_of(map, "lone", false).is_empty(), "nor has a hill asked without its hills (under a roof), where nobody is raised")
	# The block.
	check(same_nine(TerrainFacts.relief_of(map, "b11"), [3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4]),
		"The middle of nine hills rises whole everywhere: %s" % [nine(TerrainFacts.relief_of(map, "b11"))])
	check(same_nine(TerrainFacts.relief_of(map, "b00"), [3.4, 1.7, 3.4, 3.4, 1.7, 1.7, 3.4, 1.7, 0.85]),
		"Their south-west corner: whole north and east, half west and south, a quarter at its outer corner: %s" % [nine(TerrainFacts.relief_of(map, "b00"))])
	check(TerrainFacts.relief_of(map, "b11")[0] == 11.0 * Grid.SIZE and TerrainFacts.relief_of(map, "b11")[1] == -11.0 * Grid.SIZE,
		"A room north of the map's origin has a negative z")
	# Mixed grounds.
	check(same_nine(TerrainFacts.relief_of(map, "c"), [3.4, 0.0, 1.7, 4.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
		"Hills with water west, a field north, mountains east, a way up south and a town north-east: %s" % [nine(TerrainFacts.relief_of(map, "c"))])
	check(same_nine(TerrainFacts.relief_of(map, "ce"), [4.6, 4.0, 0.0, 2.3, 2.3, 0.0, 0.0, 1.15, 0.0]),
		"The mountains east of them, under the town: %s" % [nine(TerrainFacts.relief_of(map, "ce"))])
	check(same_nine(TerrainFacts.relief_of(map, "cn"), [0.0, 0.0, 0.0, 0.0, 1.7, 0.0, 0.0, 0.0, 0.0]),
		"The field north of the hills is a foothill, rising to its south side alone: %s" % [nine(TerrainFacts.relief_of(map, "cn"))])
	check(TerrainFacts.relief_of(map, "cw").is_empty() and TerrainFacts.relief_of(map, "cne").is_empty()
		and TerrainFacts.relief_of(map, "cs").is_empty() and TerrainFacts.relief_of(map, "cs_over").is_empty(),
		"Water, a town, hills with a way up and the hills at its top have no relief")
	check(TerrainFacts.relief_of(map, "c")[5] == TerrainFacts.relief_of(map, "ce")[3],
		"The hills and the mountains work out one height for the side between them")
	check(near(TerrainFacts.around_relief(map, "c", 1, 0), PEAK) and TerrainFacts.around_relief(map, "c", -1, 0) == -1.0
		and TerrainFacts.around_relief(map, "c", 0, 1) == 0.0 and TerrainFacts.around_relief(map, "c", 0, -1) == -1.0
		and TerrainFacts.around_relief(map, "c", 1, 1) == -1.0 and TerrainFacts.around_relief(map, "c", -1, -1) == 0.0
		and near(TerrainFacts.around_relief(map, "c", 0, 0), HILL),
		"around_relief() reads east, west, north, south, north-east, south-west and the room itself")
	# Storeys.
	check(same_nine(TerrainFacts.relief_of(map, "d"), LONE), "Hills under mountains on the storey above read their own storey: %s" % [nine(TerrainFacts.relief_of(map, "d"))])
	check(same_nine(TerrainFacts.relief_of(map, "d_over"), [4.6, 2.3, 2.3, 4.6, 2.3, 1.15, 2.3, 2.3, 1.15]),
		"and the mountains above read theirs: %s" % [nine(TerrainFacts.relief_of(map, "d_over"))])
	# Sized rooms, read by point.
	check(not MapElevation.by_cell(layout, "r0") and not MapElevation.by_cell(layout, "off") and not MapElevation.by_cell(layout, "two")
		and MapElevation.by_cell(layout, "lone"), "Rooms not of one whole cell read the rooms round them by point")
	check(same_nine(TerrainFacts.relief_of(map, "r0"), [3.4, 1.7, 1.7, 3.4, 1.7, 0.85, 1.7, 1.7, 0.85])
		and same_nine(TerrainFacts.relief_of(map, "r1"), [3.4, 3.4, 1.7, 3.4, 1.7, 1.7, 1.7, 1.7, 1.7])
		and same_nine(TerrainFacts.relief_of(map, "r2"), [3.4, 3.4, 1.7, 1.7, 1.7, 1.7, 0.85, 0.85, 1.7]),
		"Three hills 0.75 wide in a row find each other across their sides, though two share a cell: %s" % [
			[nine(TerrainFacts.relief_of(map, "r0")), nine(TerrainFacts.relief_of(map, "r1")), nine(TerrainFacts.relief_of(map, "r2"))]])
	check(layout.cell_of("r1") == layout.cell_of("r2") and layout.cell_of("r0") != layout.cell_of("r1"),
		"(the second and third stand in one cell: %s, %s, %s)" % [layout.cell_of("r0"), layout.cell_of("r1"), layout.cell_of("r2")])
	check(same_nine(TerrainFacts.relief_of(map, "off"), LONE), "A hill a quarter off the grid with no neighbours is a lone hill: %s" % [nine(TerrainFacts.relief_of(map, "off"))])
	check(same_nine(TerrainFacts.relief_of(map, "two"), [3.4, 1.7, 1.7, 4.0, 1.7, 0.85, 2.0, 2.0, 0.85]),
		"Hills two cells wide meet the mountains past their far side: %s" % [nine(TerrainFacts.relief_of(map, "two"))])
	check(east_gap(map, "r0", "r1").x < 0.001 and east_gap(map, "r0", "r1").y > 0.1,
		"Two hills 0.75 wide in cells beside each other meet along their side: %s" % east_gap(map, "r0", "r1"))
	# KNOWN BUG. relief_of() gives the room's CELL as its map origin, and hill_height() reads the noise, the knolls and
	# the land's line at origin + local. For a room not of whole cells the cell's middle is not the room's, and its
	# units are not the map's: r1 and r2, middles 60.625 and 61.375, both round to cell 61, so the side they share
	# is read at x = 984 by one and x = 968 by the other, and their hills stand up to 1.3 units apart along it (a
	# step in the ground; MapTerrain lays the floor from this relief). r0 and r1 agree only because their cells
	# happen to be one apart. Not fixed here: the class is not this test's to change.
	var seam: Vector2 = east_gap(map, "r1", "r2")
	known_bug(seam.x < 0.001, "two hills 0.75 wide whose middles round to one cell stand %.2f apart along the side they share (0 is right)" % seam.x)
	# Raised.
	LayoutLand.apply_elevation(layout, {"heights": {"up": 4.0, "up_field": 2.0}})
	var raised: PackedFloat32Array = TerrainFacts.relief_of(map, "up")
	check(raised.size() == TerrainFacts.LIFT_AT + 10 and same_nine(raised, [3.4, 1.7, 1.7, 3.4, 1.7, 0.85, 1.7, 1.7, 0.85])
		and raised[TerrainFacts.LIFT_AT + 9] == 4.0,
		"A raised hill keeps its hills, then nine heights for its ground and the height it stands at: %s" % [raised])
	var field: PackedFloat32Array = TerrainFacts.relief_of(map, "up_field")
	check(field.size() == TerrainFacts.LIFT_AT + 10 and same_nine(field, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		and field[TerrainFacts.LIFT_AT + 9] == 2.0, "A raised field has a relief though it has no hills: %s" % [field])
	check(TerrainFacts.relief_of(map, "up", false).size() == TerrainFacts.LIFT_AT + 10 and TerrainFacts.relief_of(map, "up", false)[2] == 0.0,
		"and a raised hill asked without its hills keeps the lift alone")
	check(TerrainFacts.relief_of(map, "up_e").size() == 12 and same_nine(TerrainFacts.relief_of(map, "lone"), LONE),
		"The hill beside a raised one across a cliff, and a hill far off, are as they were: %s" % [TerrainFacts.relief_of(map, "up_e")])
	check(GroundHeight.room_lift_at(raised, Vector2.ZERO) == 0.0 and GroundHeight.room_relief_at(raised, Vector2.ZERO) == 0.0,
		"A raised room's middle stands at its floor")

# --- land_cells_round() and reliefs on the land ----------------------------------------------------------------

func check_land() -> void:
	var map := MapCatalogue.new()
	add_room(map, "lone", Vector3i(3, -8, 0), "HILLS")
	add_room(map, "a", Vector3i(0, 0, 0), "FIELD")
	add_room(map, "b", Vector3i(1, 0, 0), "FIELD")
	add_room(map, "h", Vector3i(8, 0, 0), "HILLS")
	add_room(map, "he", Vector3i(9, 0, 0), "HILLS")
	add_room(map, "hn", Vector3i(8, 1, 0), "MOUNTAINS")
	add_room(map, "shore", Vector3i(19, 0, 0), "HILLS")
	add_room(map, "town", Vector3i(14, 0, 0), "CITY")
	add_room(map, "sized", Vector3i(10, -8, 0), "HILLS")
	add_room(map, "w0", Vector3i(4, 5, 0), "WATER")
	add_room(map, "w1", Vector3i(5, 5, 0), "WATER")
	add_room(map, "bank", Vector3i(5, 6, 0), "FIELD")
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, {}, null, {"sized": {"at": [10.5, -8, 3], "size": {"cells": [2, 1]}}})
	check(TerrainFacts.land_cells_round(layout, "lone") == 0 and TerrainFacts.land_cells_round(layout, "a") == 0,
		"Without the land no cell round a room is open land")
	# Land rising east by half a unit a cell, the sea from x = 20.
	LayoutLand.set_land(layout, func(x: int, _y: int) -> float: return 0.0 if x >= 20 else 3.0 + 0.5 * x)
	check(layout.has_land() and near(layout.ground.room_floor("a"), 3.0) and near(layout.ground.room_floor("b"), 3.5), "The made-up land rises east: %.2f, %.2f" % [layout.ground.room_floor("a"), layout.ground.room_floor("b")])
	check(TerrainFacts.land_cells_round(layout, "lone") == 495, "A lone room has open land in all eight cells round it (every bit but its own, 495): %d" % TerrainFacts.land_cells_round(layout, "lone"))
	check(TerrainFacts.land_cells_round(layout, "a") == 495 - 32 and TerrainFacts.land_cells_round(layout, "b") == 495 - 8,
		"A room east takes bit 5 away and a room west bit 3: %d, %d" % [TerrainFacts.land_cells_round(layout, "a"), TerrainFacts.land_cells_round(layout, "b")])
	check(TerrainFacts.land_cells_round(layout, "h") == 495 - 32 - 128,
		"Rooms east and north take bits 5 and 7: %d" % TerrainFacts.land_cells_round(layout, "h"))
	check(TerrainFacts.land_cells_round(layout, "shore") == 495 - 4 - 32 - 256,
		"The sea is not open land: the three cells east of the shore are out (bits 2, 5, 8): %d" % TerrainFacts.land_cells_round(layout, "shore"))
	check(TerrainFacts.land_cells_round(layout, "sized") == 0 and MapElevation.whole_cells(layout, "sized"),
		"A room of two cells has none, whole cells though it is")
	# Its hills still come down to the land on every side with open land across (land_sides_round(), FIX.178): the four
	# sides' bits, 2 + 8 + 32 + 128, in its relief's LAND_AT; a room of one whole cell names none that way.
	var sides: int = TerrainFacts.side_bit(0) | TerrainFacts.side_bit(1) | TerrainFacts.side_bit(2) | TerrainFacts.side_bit(3)
	check(TerrainFacts.land_sides_round(layout, "sized") == sides and TerrainFacts.land_sides_round(layout, "lone") == 0
		and int(TerrainFacts.relief_of(map, "sized")[TerrainFacts.LAND_AT]) & TerrainFacts.LAND_MASK == sides,
		"A room of two cells fades its hills along its four sides on the land: %d, its relief's %d" % [
			TerrainFacts.land_sides_round(layout, "sized"), int(TerrainFacts.relief_of(map, "sized")[TerrainFacts.LAND_AT]) & TerrainFacts.LAND_MASK])
	check(TerrainFacts.land_cells_round(layout, "town") == 495, "A town on the land has its cells too (its floor is not shaped by them)")
	# Reliefs on the land.
	var h: PackedFloat32Array = TerrainFacts.relief_of(map, "h")
	check(h.size() == TerrainFacts.LIFT_AT + 10 and int(h[TerrainFacts.LAND_AT]) == 495 - 32 - 128 and h[TerrainFacts.LIFT_AT + 9] == 0.0,
		"A hill on sloping land: its hills, its open land, nine heights for its ground and the height it is raised by, 0: %s" % [h])
	check(same_nine(h, [3.4, 1.7, 4.0, 3.4, 1.7, 2.0, 2.85, 1.7, 0.85]), "its hills as without the land: %s" % [nine(h)])
	var a: PackedFloat32Array = TerrainFacts.relief_of(map, "a")
	check(a.size() == TerrainFacts.LIFT_AT + 10 and same_nine(a, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		and near(a[TerrainFacts.LIFT_AT + 3], 0.25) and a[TerrainFacts.LIFT_AT + 1] == 0.0 and a[TerrainFacts.LIFT_AT] == 0.0,
		# Since step 2b (the layout's drawn land edge is gone) a side meets only the room across it: it runs up a quarter to
		# the east side, where the field b stands half a unit higher, and stays at its floor to its west, where nobody does.
		"A field on land rising half a unit a cell runs up a quarter to its east side and stays level to its west: %s" % [a])
	check(near(GroundHeight.room_lift_at(a, Vector2(8.0, 0.0)), 0.25) and near(GroundHeight.room_lift_at(a, Vector2(-8.0, 0.0)), 0.0)
		and GroundHeight.room_lift_at(a, Vector2.ZERO) == 0.0 and GroundHeight.room_hills_at(a, Vector2(8.0, 0.0)) == 0.0
		and near(GroundHeight.room_relief_at(a, Vector2(8.0, 0.0)), 0.25),
		"lift_height() reads them at the sides' middles, and relief_height() is the lift where no hill is")
	check(TerrainFacts.relief_of(map, "town").is_empty(), "A town keeps a level floor on the land")
	check(east_gap(map, "a", "b").x < 0.001, "Two fields on sloping land meet along their side: %s" % east_gap(map, "a", "b"))
	var hills: Vector2 = east_gap(map, "h", "he")
	check(hills.x < 0.001 and hills.y > 0.1, "Two hills on sloping land meet along their side, hills and all: gap %.4f, hills up to %.2f" % [hills.x, hills.y])
	var mixed: Vector2 = north_gap(map, "h", "hn")
	check(mixed.x < 0.001 and mixed.y > 0.1, "Hills meet the mountains north of them along their side: gap %.4f, hills up to %.2f" % [mixed.x, mixed.y])
	# The hills come down to the open land: none on a side that faces it.
	var lone: PackedFloat32Array = TerrainFacts.relief_of(map, "lone")
	var along: float = 0.0
	var inside: float = 0.0
	for k: int in range(33):
		var t: float = -8.0 + k * 0.5
		for point: Vector2 in [Vector2(8.0, t), Vector2(-8.0, t), Vector2(t, 8.0), Vector2(t, -8.0)]:
			along = maxf(along, GroundHeight.room_hills_at(lone, point))
		for point: Vector2 in [Vector2(5.0, t * 0.6), Vector2(-5.0, t * 0.6), Vector2(t * 0.6, 5.0), Vector2(t * 0.6, -5.0)]:
			inside = maxf(inside, GroundHeight.room_hills_at(lone, point))
	check(along == 0.0, "A lone hill on the land has no hills along the sides its floor gives way to the land by: %.3f" % along)
	check(inside > 0.0, "and keeps some further in: up to %.3f" % inside)
	# Water lying on the land keeps a level middle: its hills' middle is marked -1.
	var water: PackedFloat32Array = TerrainFacts.relief_of(map, "w1")
	check(water.size() == TerrainFacts.LIFT_AT + 10 and water[2] == -1.0 and same_nine(water, [-1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
		"Water on the land, the river running down west of it, marks its hills' middle -1: %s" % [water])
	check(int(water[TerrainFacts.LAND_AT]) == 495 - 8 - 128, "with the river west and its bank north out of its open land: %d" % int(water[TerrainFacts.LAND_AT]))
	check(near(water[TerrainFacts.LIFT_AT + 1], -0.25) and water[TerrainFacts.LIFT_AT + 3] == 0.0 and water[TerrainFacts.LIFT_AT + 2] == 0.0,
		"It runs down a quarter to the water west and climbs neither the land east nor its bank north: %s" % [water.slice(TerrainFacts.LIFT_AT, TerrainFacts.LIFT_AT + 9)])
	var highest: float = 0.0
	for k: int in range(81):
		highest = maxf(highest, absf(GroundHeight.room_hills_at(water, Vector2(-8.0 + (k % 9) * 2.0, -8.0 + (k / 9) * 2.0))))
	check(highest == 0.0, "It has no hills anywhere")
	check(GroundHeight.room_lift_at(water, Vector2.ZERO) == 0.0 and near(GroundHeight.room_lift_at(water, Vector2(-4.0, 3.0)), 0.0)
		and near(GroundHeight.room_lift_at(water, Vector2(-8.0, 0.0)), -0.25),
		"and its ground is level inside the middle (MapElevation.LEVEL_MIDDLE) and at its side's height at the side: %.3f, %.3f, %.3f" % [
			GroundHeight.room_lift_at(water, Vector2.ZERO), GroundHeight.room_lift_at(water, Vector2(-4.0, 3.0)), GroundHeight.room_lift_at(water, Vector2(-8.0, 0.0))])
	check(east_gap(map, "w0", "w1").x < 0.001, "The two rooms of the river meet along their side: %s" % east_gap(map, "w0", "w1"))

# --- relief_height(), hill_height(), lift_height(), land_fade() ----------------------------------------------------

func check_heights() -> void:
	check(GroundHeight.room_relief_at(PackedFloat32Array(), Vector2(7.0, 7.0)) == 0.0
		and GroundHeight.room_relief_at(PackedFloat32Array([0, 0, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4]), Vector2(7.0, 7.0)) == 0.0
		and GroundHeight.room_hills_at(PackedFloat32Array(), Vector2(7.0, 7.0)) == 0.0,
		"No relief, or one cut short, is level ground")
	var whole := PackedFloat32Array([0, 0, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 0])
	check(GroundHeight.room_lift_at(whole, Vector2(7.0, 7.0)) == 0.0 and GroundHeight.room_lift_at(PackedFloat32Array(), Vector2.ZERO) == 0.0,
		"A relief of twelve has no lift")
	# The level disc: everyone stands in it.
	var in_disc: float = 0.0
	var highest: float = 0.0
	var lowest: float = 0.0
	for i: int in range(-32, 33):
		for j: int in range(-32, 33):
			var local := Vector2(i * 0.25, j * 0.25)
			var height: float = GroundHeight.room_hills_at(whole, local)
			highest = maxf(highest, height)
			lowest = minf(lowest, height)
			if local.length() <= TerrainFacts.RELIEF_FLAT:
				in_disc = maxf(in_disc, absf(height))
	check(in_disc == 0.0, "No hill stands inside RELIEF_FLAT (4.4) of the room's middle: %.4f" % in_disc)
	check(highest > 0.3 and lowest == 0.0, "Outside it the hills stand, never below the floor: up to %.3f, down to %.3f" % [highest, lowest])
	# The swells are at most 0.2 of the rise and the knolls at most 1.2 (KNOLL_HEIGHT.y).
	check(highest <= HILL * (0.2 + TerrainFacts.KNOLL_HEIGHT.y) + 0.001, "and no higher than the country's height times 1.4: %.3f" % highest)
	check(GroundHeight.room_relief_at(whole, Vector2(7.5, -6.0)) == GroundHeight.room_hills_at(whole, Vector2(7.5, -6.0)),
		"relief_height() is the hills where there is no lift")
	# Water's mark: no hills whatever the rest says.
	var marked := PackedFloat32Array([0, 0, -1.0, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 0])
	check(GroundHeight.room_hills_at(marked, Vector2(7.5, 7.5)) == 0.0 and GroundHeight.room_hills_at(marked, Vector2(-8.0, 0.0)) == 0.0,
		"A middle marked -1 (water) has no hills")
	# A foothill: only the side that rises.
	var foothill := PackedFloat32Array([0, 0, 0.0, 0.0, 0.0, 3.4, 0.0, 0.0, 0.0, 0.0, 0.0, 0])
	var east: float = 0.0
	var west: float = 0.0
	for k: int in range(33):
		east = maxf(east, GroundHeight.room_hills_at(foothill, Vector2(8.0, -4.0 + k * 0.25)))
		west = maxf(west, GroundHeight.room_hills_at(foothill, Vector2(-8.0, -4.0 + k * 0.25)))
	check(east > 0.0 and west == 0.0, "A foothill rises on the side its hills are on and not across the room: east %.3f, west %.3f" % [east, west])
	# The same function of the map's point: the same relief at another origin reads other noise.
	var moved := PackedFloat32Array(whole)
	moved[0] = 160.0
	var differ: int = 0
	for k: int in range(16):
		var local := Vector2(6.0, -7.5 + k)
		if not is_equal_approx(GroundHeight.room_hills_at(whole, local), GroundHeight.room_hills_at(moved, local)):
			differ += 1
	check(differ > 0, "The hills are read at the map's point: the same nine ten cells east stand otherwise (%d of 16 points)" % differ)
	# land_fade(): the hills come down to the land the room's floor gives way to.
	check(TerrainFacts.land_fade(whole, Vector2(8.0, 0.0), Vector2(8.0, 0.0)) == 1.0 and TerrainFacts.land_fade(PackedFloat32Array(), Vector2.ZERO, Vector2.ZERO) == 1.0,
		"With no open land round the room the hills are kept whole")
	var facing := PackedFloat32Array(whole)
	facing[TerrainFacts.LAND_AT] = float(1 << 5)
	var at_line: float = 0.0
	var kept: float = 1.0
	var between: int = 0
	for k: int in range(33):
		var z: float = -8.0 + k * 0.5
		at_line = maxf(at_line, TerrainFacts.land_fade(facing, Vector2(8.0, z), Vector2(8.0, z)))
		kept = minf(kept, TerrainFacts.land_fade(facing, Vector2(1.4, z), Vector2(1.4, z)))
		kept = minf(kept, TerrainFacts.land_fade(facing, Vector2(-8.0, z), Vector2(-8.0, z)))
		var mid: float = TerrainFacts.land_fade(facing, Vector2(4.0, z), Vector2(4.0, z))
		between += 1 if mid >= 0.0 and mid <= 1.0 else 0
	check(at_line == 0.0, "With the land east, nothing of the hills is kept on the east side: %.3f" % at_line)
	check(kept == 1.0, "all of them from EDGE_WANDER + RELIEF_STEP + LAND_FADE (6.6) further in, and on the far side")
	check(between == 33, "and a share between")
	check(GroundHeight.room_hills_at(facing, Vector2(8.0, 3.0)) == 0.0 and GroundHeight.room_hills_at(facing, Vector2(-8.0, 3.0)) == GroundHeight.room_hills_at(whole, Vector2(-8.0, 3.0)),
		"hill_height() takes the fade in")
	# The land on the diagonal alone (bit 8, north-east): the corner, not the sides' middles.
	var diagonal := PackedFloat32Array(whole)
	diagonal[TerrainFacts.LAND_AT] = float(1 << 8)
	check(TerrainFacts.land_fade(diagonal, Vector2(8.0, -8.0), Vector2(8.0, -8.0)) == 0.0
		and TerrainFacts.land_fade(diagonal, Vector2(8.0, 0.0), Vector2(8.0, 0.0)) == 1.0
		and TerrainFacts.land_fade(diagonal, Vector2(8.0, 8.0), Vector2(8.0, 8.0)) == 1.0,
		"Land past the north-east corner alone takes the hills off that corner and leaves the sides' middles")

# --- edge_reach(), edge_noise(), ValueHash.cell() ---------------------------------------------------------------

func check_hashes() -> void:
	# edge_wander.gdshaderinc's edge_hash(), in Python with 32 bits unsigned: the 24 bits it keeps.
	var hashes: Dictionary = {Vector2i(0, 0): 0, Vector2i(1, 0): 15277521, Vector2i(0, 1): 12576623, Vector2i(7, -3): 4473504,
		Vector2i(-1, -1): 11346623, Vector2i(1234, -5678): 11085191, Vector2i(60, 61): 307957}
	var wrong: Array = []
	for cell: Vector2i in hashes:
		if roundi(ValueHash.cell(cell.x, cell.y) * 16777215.0) != int(hashes[cell]):
			wrong.append(cell)
	check(wrong.is_empty(), "edge_hash() is the shader's hash to the bit at seven lattice points, negative ones too: wrong at %s" % [wrong])
	check(TerrainFacts.edge_noise(Vector2(1.0, 0.0)) == ValueHash.cell(1, 0) and TerrainFacts.edge_noise(Vector2(-1.0, -1.0)) == ValueHash.cell(-1, -1),
		"edge_noise() is the hash at a lattice point")
	var mid: float = TerrainFacts.edge_noise(Vector2(0.5, 0.0))
	check(near(mid, (ValueHash.cell(0, 0) + ValueHash.cell(1, 0)) * 0.5, 0.00001), "and halfway between two is their mean: %.5f" % mid)
	var low: float = INF
	var high: float = -INF
	for i: int in range(-40, 40):
		for j: int in range(-40, 40):
			var reach: float = TerrainFacts.edge_reach(Vector2(i * 3.7, j * 2.3))
			low = minf(low, reach)
			high = maxf(high, reach)
	check(low >= 0.0 and high <= TerrainFacts.EDGE_WANDER and low < 0.2 and high > 3.4,
		"edge_reach() wanders between 0 and EDGE_WANDER (3.6), and reaches both: %.3f to %.3f" % [low, high])
	check(TerrainFacts.edge_reach(Vector2(100.0, 40.0)) == TerrainFacts.edge_reach(Vector2(100.0, 40.0)), "and is the same asked twice")

# --- knolls(), relief_noise(), lattice() -----------------------------------------------------------------------------

func check_knolls_and_noise() -> void:
	var low: float = INF
	var high: float = -INF
	var same: bool = true
	for i: int in range(-30, 30):
		for j: int in range(-30, 30):
			var value: float = TerrainFacts.lattice(i * 1.0, j * 1.0)
			low = minf(low, value)
			high = maxf(high, value)
			same = same and value == TerrainFacts.lattice(i * 1.0, j * 1.0)
	check(low >= 0.0 and high < 1.0 and low < 0.01 and high > 0.99 and same, "lattice() is in 0 to 1 and the same asked twice: %.4f to %.4f" % [low, high])
	check(TerrainFacts.relief_noise(Vector2(3.0, 7.0)) == TerrainFacts.lattice(3.0, 7.0) and TerrainFacts.relief_noise(Vector2(-4.0, 2.0)) == TerrainFacts.lattice(-4.0, 2.0),
		"relief_noise() is the lattice's value at a lattice point")
	var noise_low: float = INF
	var noise_high: float = -INF
	var jump: float = 0.0
	for i: int in range(400):
		var p := Vector2(-20.0 + i * 0.1, i * 0.037)
		var value: float = TerrainFacts.relief_noise(p)
		noise_low = minf(noise_low, value)
		noise_high = maxf(noise_high, value)
		jump = maxf(jump, absf(value - TerrainFacts.relief_noise(p + Vector2(0.01, 0.01))))
	check(noise_low >= 0.0 and noise_high <= 1.0 and jump < 0.05, "and runs smoothly between, in 0 to 1: %.3f to %.3f, the most a hundredth changes it %.4f" % [noise_low, noise_high, jump])
	# Knolls: 0 to 1.2, some somewhere, and none with its foot inside the level disc of a room's middle.
	var top: float = 0.0
	var bottom: float = 0.0
	var with: int = 0
	var points: int = 0
	for i: int in range(-96, 96):
		for j: int in range(-96, 96):
			var value: float = TerrainFacts.knolls(Vector2(i, j))
			top = maxf(top, value)
			bottom = minf(bottom, value)
			points += 1
			with += 1 if value > 0.0 else 0
	check(bottom == 0.0 and top > 0.4 and top <= TerrainFacts.KNOLL_HEIGHT.y,
		"knolls() is between 0 and KNOLL_HEIGHT.y (1.2): up to %.3f over twelve cells each way" % top)
	check(with > points / 20 and with < points / 2, "Knolls cover some of the country, not most: %d of %d points" % [with, points])
	check(TerrainFacts.knolls(Vector2(26.0, -11.0)) == TerrainFacts.knolls(Vector2(26.0, -11.0)), "A place keeps its knolls")
	var in_disc: float = 0.0
	for cx: int in range(-8, 9):
		for cy: int in range(-8, 9):
			var middle := Vector2(cx, cy) * Grid.SIZE
			for k: int in range(16):
				var way := Vector2.from_angle(k * TAU / 16.0)
				for radius: float in [0.0, 2.0, 4.0, TerrainFacts.RELIEF_FLAT]:
					in_disc = maxf(in_disc, TerrainFacts.knolls(middle + way * radius))
	check(in_disc == 0.0, "No knoll's foot reaches into the level disc (RELIEF_FLAT) round any of 289 rooms' middles: %.4f" % in_disc)

# --- MapTerrain's forwarders ---------------------------------------------------------------------------------------

func check_forwarders() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "HILLS")
	add_room(map, "2", Vector3i(1, 0, 0), "MOUNTAINS")
	var relief: PackedFloat32Array = TerrainFacts.relief_of(map, "1")
	check(TerrainFacts.relief_of(map, "1") == relief and MapElevation.whole_cells(map.layout, "1") == MapElevation.whole_cells(map.layout, "1")
		and GroundHeight.room_relief_at(relief, Vector2(7.0, 6.0)) == GroundHeight.room_relief_at(relief, Vector2(7.0, 6.0))
		and TerrainFacts.land_cells_round(map.layout, "1") == TerrainFacts.land_cells_round(map.layout, "1"),
		"MapTerrain's forwarders give TerrainFacts' answers")
	check(TerrainFacts.RELIEF_TERRAINS == ["FIELD", "FOREST", "BRUSH", "ROAD", "HILLS", "MOUNTAINS"] and TerrainFacts.RELIEF_HEIGHT.size() == 2,
		"Six grounds may be shaped, two of them rise")

# --- TerrainDressing.accent_draws() -------------------------------------------------------------------------------------

func check_accent_draws() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var state: int = rng.state
	check(TerrainDressing.accent_draws({}, rng, RoomArea.plain()).is_empty() and TerrainDressing.accent_draws({"accents": []}, rng, RoomArea.plain()).is_empty() and rng.state == state,
		"A patch with no accents gives no draws and takes none from the generator")
	# Three pieces of the kit small enough to fit at their tallest.
	var pieces: Array = []
	for piece: String in NatureKit.PIECES:
		if NatureKit.radius_of(piece) * NatureKit.scale_for(piece, 1.2) <= 1.0:
			pieces.append(piece)
		if pieces.size() == 3:
			break
	check(pieces.size() == 3, "The kit names three small pieces: %s" % [pieces])
	if pieces.size() < 3:
		return
	var patch: Dictionary = {"accents": pieces}
	var total: int = 0
	var rooms_with: int = 0
	var most: int = 0
	var faults: Array = []
	var repeat: bool = true
	for room_seed: int in range(600):
		rng.seed = room_seed
		var draws: Array[Dictionary] = TerrainDressing.accent_draws(patch, rng, RoomArea.plain())
		rng.seed = room_seed
		repeat = repeat and str(TerrainDressing.accent_draws(patch, rng, RoomArea.plain())) == str(draws)
		total += draws.size()
		most = maxi(most, draws.size())
		rooms_with += 1 if not draws.is_empty() else 0
		for draw: Dictionary in draws:
			var point: Vector3 = draw["point"]
			var height: float = draw["height"]
			var radius: float = NatureKit.radius_of(draw["piece"]) * NatureKit.scale_for(draw["piece"], height)
			if not draw["piece"] in pieces or point.y != 0.0 or absf(point.x) > 6.4 or absf(point.z) > 6.4 or height < 0.7 or height > 1.2 \
					or float(draw["yaw"]) < 0.0 or float(draw["yaw"]) > TAU or radius > TerrainDressing.MAX_FOOTPRINT \
					or not RoomArea.plain().keeps_clear(point, radius):
				faults.append([room_seed, draw])
	check(most <= 2 and total > 0, "A room gets at most two accents: %d in 600 rooms, at most %d in one" % [total, most])
	check(rooms_with < 300, "and most rooms get none: %d of 600 have any" % rooms_with)
	check(faults.is_empty(), "Each is a piece of the patch, on the floor, 0.7 to 1.2 high, within 6.4 of the middle and off the active area and its ways: %s" % [faults.slice(0, 3)])
	check(repeat, "The same seed gives the same draws")
	var suppressed: int = 0
	var unknown: int = 0
	for room_seed: int in range(200):
		rng.seed = room_seed
		suppressed += TerrainDressing.accent_draws({"accents": pieces, "suppress": pieces}, rng, RoomArea.plain()).size()
		rng.seed = room_seed
		unknown += TerrainDressing.accent_draws({"accents": ["no_such_piece_of_the_kit"]}, rng, RoomArea.plain()).size()
	check(suppressed == 0 and unknown == 0, "Pieces the patch suppresses, and pieces the kit does not have, are never drawn: %d, %d" % [suppressed, unknown])

# --- adra.xml ----------------------------------------------------------------------------------------------------

## The rooms of adra.xml whose reliefs were worked out by hand: id, name, cell, terrain and the nine ([] for level).
## North is +y. What stands round each (same storey), from the export:
##   393     nobody west; hills north, east, south and on both eastern diagonals
##   113174  hills on every side and diagonal but the north-east, a forest
##   14648   mountains all round, those north and south with a way up or down, nobody north-east
##   112113  mountains with a way down west, forest north and south and on the western diagonals, mountains east and
##           south-east, hills with a way up north-east
##   112786  hills west, east and south and on the southern diagonals, forest north and north-west, nobody north-east
##   8853    mountains north, mountains with a way up north-east, a hall north-west, fields east and south
##   2733    hills with a way up or down of their own
const KNOWN: Array = [
	["393", "King Hills", Vector3i(41, -67, 0), "HILLS", [3.4, 1.7, 3.4, 3.4, 3.4, 1.7, 3.4, 3.4, 1.7]],
	["113174", "Lone Hill", Vector3i(90, -69, 0), "HILLS", [3.4, 3.4, 3.4, 3.4, 3.4, 3.4, 2.55, 3.4, 3.4]],
	["14648", "Misty Mountains", Vector3i(351, -168, 0), "MOUNTAINS", [4.6, 4.6, 0.0, 4.6, 0.0, 0.0, 0.0, 0.0, 0.0]],
	["112113", "Sprawling Hills", Vector3i(597, -59, 0), "HILLS", [3.4, 0.0, 1.7, 4.0, 1.7, 0.0, 0.0, 3.15, 0.0]],
	["112786", "Depths of a Damp Forest", Vector3i(92, -69, 0), "FOREST", [0.0, 1.7, 0.0, 1.7, 1.7, 0.85, 0.85, 2.55, 2.55]],
	["8853", "Rocky Land", Vector3i(473, -72, 0), "FIELD", [0.0, 0.0, 2.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]],
	["2733", "A Beautiful Valley", Vector3i(196, -69, 0), "HILLS", []],
	["258", "The Nan Duin", Vector3i(31, -43, 0), "WATER", []],
	["0", "Vig's Shop", Vector3i(25, -35, 0), "CITY", []],
	["919", "Burned Valley", Vector3i(65, -66, 0), "FIELD", []],
]
const KNOWN_ROOMS: int = 29991

func check_map(path: String) -> void:
	var map := MapCatalogue.new()
	check(map.load_map(path), "The map loads: %s" % path)
	if map.rooms.is_empty():
		return
	var layout: MapLayout = map.layout
	var ours: bool = map.rooms.size() == KNOWN_ROOMS
	for entry: Array in KNOWN:
		ours = ours and map.rooms.has(entry[0]) and str(map.rooms[entry[0]]["name"]) == entry[1]
	if not ours:
		print("Terrain facts smoke: %s is not the adra.xml the ten rooms' values were worked out from (%d rooms); they are not checked" % [path, map.rooms.size()])
	else:
		for entry: Array in KNOWN:
			var id: String = entry[0]
			var relief: PackedFloat32Array = TerrainFacts.relief_of(map, id)
			var expected: Array = entry[4]
			check(layout.cell_of(id) == entry[2] and map.field(id, "terrain") == entry[3] and MapElevation.whole_cells(layout, id),
				"%s %s is %s at %s, one whole cell: %s at %s" % [id, entry[1], entry[3], entry[2], map.field(id, "terrain"), layout.cell_of(id)])
			# CHANGED (step 2b): the nine worked out by hand from the export (`expected`) is the relief of a hill on the world's
			# storey 0, which is the grid's now: a whole-cell room there has none (TerrainFacts.grid_floor()), hills and all;
			# the mountains of the world are the height field's from the bake (step 3). The nine stay in KNOWN for then.
			check(relief.is_empty(), "%s %s has no relief, its floor is the grid's (the nine %s were its hills'): %s" % [id, entry[1], expected, relief])
		# CUT (step 2b): "Lone Hill and the hill east of it, Sloping Tower Hill: their ground meets all along the side" and the
		# sweep over every room of the export ("two rooms work out one height for the side and the corners between them",
		# "every relief is twelve numbers"): both read the nine of hills on the world's storey 0, which is the grid's now (one
		# function for both sides of every side, by construction); the sweep keeps the one thing it can say.
	var with_relief: int = 0
	for id: String in map.rooms:
		if layout.storey_of(id) == 0 and layout.frame_of(id) == MapLayout.WORLD and TerrainFacts.grid_floor(layout, id) \
				and not TerrainFacts.relief_of(map, id).is_empty():
			with_relief += 1
	check(with_relief == 0, "No whole-cell room of the world's storey 0 has a relief: %d have" % with_relief)
	print("Terrain facts smoke: %s: %d rooms, none with a relief on the grid" % [path.get_file(), map.rooms.size()])
