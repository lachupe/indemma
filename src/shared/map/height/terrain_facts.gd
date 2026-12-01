class_name TerrainFacts
extends RefCounted

# The facts about a room's ground that the map's model reads: whether its rectangle is whole cells, how the
# ground lies in it (relief_of(), relief_height(), and the noise, knolls and land fade they are made of) (where scenery
# keeps clear of is the room's active area, ActiveArea). They lived in MapTerrain, the class that builds a room's
# ground, and moved here as they were (docs/current/architecture.md, "Layers") so that the elevation
# can read them without reaching the builder. MapTerrain keeps forwarders and aliases for one round. Not here:
# TerrainDressing.accent_draws(), pure since package 1.13 but sized by NatureKit, the kit of meshes (a view class), and
# ground_height(), which reads a room's Node.
#
# Nothing here reads a scene, a Node or a static variable: every function is a function of its arguments and of
# the catalogue and layout it is handed. So it holds no cache and has no reset, and it may be asked from any
# thread that may read that catalogue and layout (MapElevation's Solver asks relief_of() on the layout worker).

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## Where a relief keeps which cells round the room are open land (relief_of(), land_cells_round()), after the origin
## and the hills' nine; and where its nine heights for a raised room's ground start, after that.
const LAND_AT: int = 11
const LIFT_AT: int = 12
## What relief[LAND_AT] carries: one whole number kept in a float (exact up to 2^24), in two fields of bits.
##   - Bits 0 to 8 (LAND_BITS, LAND_MASK): which of the nine cells round the room are open land, bit
##     (dy + 1) * 3 + (dx + 1) with dx east and dy north, each -1, 0 or 1; bit 4, the room's own cell, is never set.
##     Written by land_cells_round(), read by land_fade(): the cells the room's hills come down to the land by.
##   - Bits 9 to 12 (BANK_AT, BANK_BITS, BANK_MASK): the sides of the room a small climb's bank stands at, bit
##     BANK_AT + side with the sides as Grid.SIDES has them: west 9, north 10, east 11, south 12. Written by
##     bank_sides(), read by lift_height() (bank_lift()): the ledge's, docs/current/ground-and-ways.md, "Ways up and down".
##   - Bits 13 to 16 (WAY_AT, WAY_BITS, WAY_MASK): the sides of the room a road or trail of hill or mountain country
##     leaves it by, bit WAY_AT + side, west 13 to south 16. Written by way_sides(), read by way_cover() (hill_height(),
##     lift_height(), ground_height()): the way's level bed (TODO FIX.81).
##   - Bits 17 and up are free. A new field takes the next bits and is named here, with its mask.
## A reader takes its own field through its mask, so that a field added over it changes nothing for it.
const LAND_BITS: int = 9
const LAND_MASK: int = (1 << LAND_BITS) - 1
const BANK_AT: int = LAND_BITS
const BANK_BITS: int = 4
const BANK_MASK: int = (1 << BANK_BITS) - 1
const WAY_AT: int = BANK_AT + BANK_BITS
const WAY_BITS: int = 4
const WAY_MASK: int = (1 << WAY_BITS) - 1


## How high the ground rises, at most, in hill country and in the mountains, in room units: a
## person is a little over one and a half. Hills are higher than a person, so that they hide
## the next valley, and low enough that walking over them still looks like walking.
const RELIEF_HEIGHT: Dictionary = {"HILLS": 3.4, "MOUNTAINS": 4.6}
## Terrains whose ground may be shaped at all. A hill's slopes run on into the corners of the
## field, wood or scrub beside it, as foothills. A town, water, anything under a roof or rock,
## and a room with a way up or down, whose stairwell stands on its floor, stay level, and so
## does any corner or edge they share.
const RELIEF_TERRAINS: Array[String] = ["FIELD", "FOREST", "BRUSH", "ROAD", "HILLS", "MOUNTAINS"]
## The hills leave a disc round the room's middle level, out to RELIEF_FLAT, and stand in full from
## RELIEF_FULL, short of the edge so that they meet the next room's hills level across it. Everyone
## stands in the disc -- the player in the middle, the nearer rings of the room's crowd out to 4.2.
## It was a cross along both middle lines, and the hills rose in the four corners only: one round
## mound on every corner of the cells, a grid seen from any height ("The hills also have a very
## formal structure like a grid", the user, 2026-09-30).
const RELIEF_FLAT: float = 4.4
const RELIEF_FULL: float = 7.6
## The knolls on hill country (knolls()): KNOLL_SHARE of the rooms' corners have one, some of those a second, off
## the corner by up to KNOLL_OFFSET, KNOLL_RADIUS wide at most and KNOLL_HEIGHT of the country's height high.
const KNOLL_SHARE: float = 0.6
const KNOLL_OFFSET: float = 4.5
const KNOLL_RADIUS := Vector2(3.0, 6.5)
const KNOLL_HEIGHT := Vector2(0.4, 1.2)
## Spacing of the shaped floor's grid: fine enough for a hill to be round, coarse enough that
## building a room of it costs little.
const RELIEF_STEP: float = 1.0

## How the ground lies in a room: where its map origin is, and how high it may rise at its
## middle, the middle of each side and each corner, or nothing where it is level.
##
## Heights at a side or a corner are the average of every room that shares it, and nothing
## where any of them has to stay level, so two rooms work out the same heights for the edge
## between them and their ground meets without a step. PackedFloat32Array: origin x, origin z,
## centre, west, north, east, south, north-west, north-east, south-east, south-west; then which cells round it are open
## land (LAND_AT, land_cells_round()).
##
## A room raised or sunk off its level, or beside one, has nine more after those (from LIFT_AT): the
## heights its ground runs to at the same places to meet its neighbours' floors, relative to its own
## (MapElevation.controls()); its hills stand on that. `hills` off leaves the hills out, for a room
## under a roof or rock, whose floor is shaped only where it is raised.
static func relief_of(catalogue: MapCatalogue, id: String, hills: bool = true) -> PackedFloat32Array:
	var memo: RoomDataCache = catalogue.layout.data_cache if catalogue.layout != null else null
	if memo != null:
		return memo.relief_of(catalogue, id, hills)
	if not BuildClock.on:
		return _relief_of_body(catalogue, id, hills)
	var clock_at: int = BuildClock.enter()
	var result: PackedFloat32Array = _relief_of_body(catalogue, id, hills)
	BuildClock.leave(&"TerrainFacts.relief_of", clock_at)
	return result

static func _relief_of_body(catalogue: MapCatalogue, id: String, hills: bool = true) -> PackedFloat32Array:
	# A floor the ground gives (grid_floor()) has no hills of its own and is lifted by nothing: the grid is
	# its shape (land_edge(): floor_grid()).
	if grid_floor(catalogue.layout, id):
		return PackedFloat32Array()
	var frame: StringName = catalogue.layout.frame_of(id)
	var cell: Vector3i = catalogue.layout.cell_of(id)
	var controls: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	if hills:
		var around: Array[float] = []
		for dy: int in [-1, 0, 1]:
			for dx: int in [-1, 0, 1]:
				around.append(around_relief(catalogue, id, dx, dy))
		# around[(dy + 1) * 3 + (dx + 1)], dx to the east and dy to the north.
		if around[4] >= 0.0:
			controls = [
				around[4],
				shared_rise([around[4], around[3]]), shared_rise([around[4], around[7]]),
				shared_rise([around[4], around[5]]), shared_rise([around[4], around[1]]),
				shared_rise([around[4], around[3], around[7], around[6]]),
				shared_rise([around[4], around[5], around[7], around[8]]),
				shared_rise([around[4], around[5], around[1], around[2]]),
				shared_rise([around[4], around[3], around[1], around[0]]),
			]
	var lift: PackedFloat32Array = MapElevation.controls(catalogue, id)
	if controls.max() <= 0.0 and lift.is_empty():
		return PackedFloat32Array()
	var result := PackedFloat32Array([cell.x * Grid.SIZE, -cell.y * Grid.SIZE])
	# Water, which has no hills, marks its hills' middle -1: its ground keeps a level middle (lift_height()).
	if MapElevation.water_level(catalogue.layout, id):
		controls[0] = -1.0
	result.append_array(PackedFloat32Array(controls))
	# Which cells round it are open land, which its hills come down to (hill_height()), in bits 0 to 8 (LAND_MASK);
	# and over those, the sides a small climb's bank stands at (bank_sides()), in bits 9 to 12 (BANK_AT, BANK_MASK).
	# And over those, the sides a road or trail of the hills leaves by (way_sides()), in bits 13 to 16 (WAY_AT, WAY_MASK).
	result.append(float(((land_cells_round(catalogue.layout, id) | land_sides_round(catalogue.layout, id)) & LAND_MASK)
		| ((bank_sides(catalogue.layout, id) & BANK_MASK) << BANK_AT) | ((way_sides(catalogue, id) & WAY_MASK) << WAY_AT)))
	if not lift.is_empty():
		result.append_array(lift.slice(0, 9))
		# How high the room stands, for the shading of its ground (relief_mesh()).
		result.append(catalogue.layout.ground.raise_of(id))
		# And the stretches of the sides not met whole by one room, where the room has any
		# (MapElevation.controls_by_point(), lift_at()).
		result.append_array(lift.slice(9))
	return result

## Which of the eight cells round a room of the world of one whole cell are open land, the land between the rooms
## drawn there (land_spans()'s test: no room, no space's footprint, land), as bits 1 << ((dy + 1) * 3 + (dx + 1)), dx
## east and dy north (bit 4, the room's own, never): the cells its hills come down to the land by (hill_height()). The
## same cells for every room round a side or a corner, so their hills meet there still. 0 for any other room.
static func land_cells_round(layout: MapLayout, id: String) -> int:
	if not layout.has_land() or layout.frame_of(id) != MapLayout.WORLD or not MapElevation.whole_cells(layout, id) \
			or layout.dims_of(id) != Vector2.ONE:
		return 0
	var cell: Vector3i = layout.cell_of(id)
	var bits: int = 0
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var there: Vector3i = cell + Vector3i(dx, dy, 0)
			if (dx != 0 or dy != 0) and layout.rooms_at(MapLayout.WORLD, there).is_empty() \
					and not layout.covered(MapLayout.WORLD, there) and layout.ground.at_cell(there) > 0.5:
				bits |= 1 << ((dy + 1) * 3 + (dx + 1))
	return bits

## The sides of a room of the world other than one whole cell -- a hand's or a layout's sized room -- with open land
## across some of their length, as the bits of the cells across them (side_bit()): land_cells_round() names none for
## such a room, so its hills stood at full height where its floor gives way to the land (GroundEdges.land_spans()), a
## slit under the floor's edge (terrain_smoke's "Hill country comes down to the land"). Read by land_fade() through
## relief_of()'s LAND_AT only, in the room's own units, where a side's bit fades the hills along that whole side; the
## easing (land_edge()) keeps land_cells_round(). The Bruinen pocket's three Base of a Cliff rooms (7625-7627, two
## thirds of a cell wide since MAPEDIT.16 item 6, c1751321), the Trail to the Misty Mountains (7680, two cells) and
## others of that kind; and Tall Hill (1314, 1315), the review's T11 (FIX.178).
static func land_sides_round(layout: MapLayout, id: String) -> int:
	if not layout.has_land() or layout.frame_of(id) != MapLayout.WORLD \
			or (MapElevation.whole_cells(layout, id) and layout.dims_of(id) == Vector2.ONE):
		return 0
	var rect: Rect2 = layout.rect_of(id)
	var storey: int = layout.storey_of(id)
	var bits: int = 0
	for side: int in range(4):
		for there: Vector3i in RectIndex.rect_cells(RectIndex.side_strip(rect, side), storey):
			if layout.rooms_at(MapLayout.WORLD, there).is_empty() and not layout.covered(MapLayout.WORLD, there) \
					and layout.ground.at_cell(there) > 0.5:
				bits |= side_bit(side)
				break
	return bits

# --- A way's level bed through hill and mountain country (TODO FIX.81, MAPEDIT.9) --------------------------------------
# "The Redhorn Pass drawn as a round rock dome, not a pass" (the user, 2026-10-05, in 15161): a room of the mountains
# lays its ground as the hills and the floors round it give it -- knolls from its level disc out, each corner at the
# mean of the floors that meet there --, and the trail through it went over that as over any ground: tilted across
# by up to 3.8 within 1.5 either side of its line (Trail to the Misty Mountains, 7666), with the hills standing on it
# where it leaves its side. A trail along a mountainside is a bench cut into the slope. So where a road or trail
# leaves a room by a side in hill or mountain country (way_sides()), the ground keeps a level bed along the way's
# line: across the bed it stands at the height the way's own line has there -- the even run from the room's middle
# to the middle of the side, as MapElevation.lift_at() lays it --, with no hills on it, and from the bed's edge it
# eases to the ground as it lay over WAY_EASE: the cut's bank up on the one hand and the fill's down on the other.
# The climb along the way stays what the floors make it (the Redhorn's four units a room).
#
# Shared points. The bed is a function of the map's point and of the side's bit, which both rooms of a side have or
# have not together (way_sides() reads the way out and the way back), and at the side's line it takes the height of
# the side's middle, which both rooms work out alike already; so the two halves of a bed meet along their side, and
# every other side and corner stands as before (the bed has eased out WAY_EASE and its wobble from its line, under
# half a cell).

## How far either side of a way's line its bed lies level, in units: a stony road is 2.8 wide and sways by 0.8
## (MapPresentation.ROAD_WIDTH, road_line.gdshaderinc); from where the ground is its own again; how far the bed's edge
## wanders either way along it by the map's point, so that neither the cut nor the fill has a ruled foot; and how far
## from the room's middle towards the side a way's bed holds whole: two ways that meet in a room turn into each other
## round its middle, where the ground lies as the floors give it (and the hills leave their own level disc).
const WAY_LEVEL: float = 2.3
const WAY_EASE: float = 5.4
const WAY_WOBBLE: float = 0.45
const WAY_START: float = 4.0
## Between which shares of the land's height in the easing (ease_weight()) a bed's bank gives way to the land's line
## (ground_height()): the bed's whole say under the first, none from the second, which is the line itself.
const WAY_LAND_LINE := Vector2(0.8, 0.995)
## The power of its share each way's bed weighs by where two reach one point (lift_height()).
const WAY_SHARPNESS: float = 6.0
## The ground a way's bed is cut in: hill and mountain country, on either hand of the side it crosses.
const WAY_COUNTRY: Array[String] = ["HILLS", "MOUNTAINS"]

## The sides of a room a road or trail of hill or mountain country leaves it by along the ground, as bits (1 << side,
## the sides as Grid.SIDES has them): a way out across the side flagged ROAD on the map, its own or the way back of the
## room across, between two rooms of dry natural ground, one whole cell each in the world's frame and alone in it
## (way_room()), at least one of them HILLS or MOUNTAINS (WAY_COUNTRY), and no ledge between them (a ledge has its own
## face and path). By the map alone -- every way, found or not, but none through a door that is secret from either
## side (MapPresentation.secret_door()): the ground is the same before and after a door is found, and a level way to a
## door not found would give it away. The same answer from both rooms of a side, which is what lets the two lay the way's
## bed alike along it (way_cover()). 0 for any other room.
static func way_sides(catalogue: MapCatalogue, id: String) -> int:
	var layout: MapLayout = catalogue.layout
	if layout == null or not catalogue.rooms.has(id) or not way_room(catalogue, id):
		return 0
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	var country: bool = catalogue.field(id, "terrain", "FIELD") in WAY_COUNTRY
	var bits: int = 0
	for side: int in range(4):
		var out: Dictionary = exits.get(Grid.SIDES[side], {})
		var beyond: Array = layout.beside(id, side)
		if beyond.size() != 1:
			continue
		var other: String = str(beyond[0])
		if not catalogue.rooms.has(other) or not (country or catalogue.field(other, "terrain", "FIELD") in WAY_COUNTRY):
			continue
		var back: Dictionary = (catalogue.rooms[other]["exits"] as Dictionary).get(Grid.SIDES[(side + 2) % 4], {})
		if MapPresentation.secret_door(out) or MapPresentation.secret_door(back):
			continue
		if not ((other in (out.get("outgoing", []) as Array) and way_marked(out)) or (id in (back.get("outgoing", []) as Array) and way_marked(back))):
			continue
		if way_room(catalogue, other) and not MapElevation.ledge_between(layout, id, other) and not MapElevation.ledge_between(layout, other, id):
			bits |= 1 << side
	return bits

## Whether a room's ground can carry a way's bed (way_sides()): ground that may be shaped (RELIEF_TERRAINS) of one whole
## cell of the world's frame, alone in its cell on the ground storey, not a miniature's room drawn there, no bridge, no
## deck and no river under one (their banks keep their own lie, MapElevation.abutment()).
static func way_room(catalogue: MapCatalogue, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD or not catalogue.field(id, "terrain", "FIELD") in RELIEF_TERRAINS \
			or layout.dims_of(id) != Vector2.ONE or not MapElevation.whole_cells(layout, id) or layout.realised(id):
		return false
	var cell: Vector3i = layout.cell_of(id)
	return cell.z == 0 and layout.rooms_at(MapLayout.WORLD, cell).size() == 1 and not layout.is_bridge(id) and not layout.is_deck(id) \
		and LayoutLand.river_under(layout, id).is_empty() and LayoutLand.under_bridge(layout, id).is_empty()

## Whether a way out is a road or a trail on the map (its ROAD flag; way_sides()).
static func way_marked(entry: Dictionary) -> bool:
	return "ROAD" in (entry.get("flags", []) as Array)

## The sides of a relief a way's bed runs to (relief_of()'s WAY_AT), as bits; 0 for a relief without them.
static func way_bits(relief: PackedFloat32Array) -> int:
	return (int(relief[LAND_AT]) >> WAY_AT) & WAY_MASK if relief.size() > LAND_AT else 0

## How much of the bed of the way to `side` the ground at `local` is, 0 to 1, `ways` the relief's (way_bits()): all of
## it within WAY_LEVEL of the way's line -- from the room's middle square to the side's middle --, none from WAY_EASE,
## the two wandering by the map's point (WAY_WOBBLE); and none at the room's middle, all of it from WAY_START towards
## the side -- but for a way that runs on through the room to the side opposite, whose bed is whole from side to side.
static func way_share(relief: PackedFloat32Array, local: Vector2, side: int, ways: int) -> float:
	var toward: float = [-local.x, -local.y, local.x, local.y][side]
	if toward < 0.0:
		return 0.0
	var off: float = absf(local.y if side % 2 == 0 else local.x)
	if off >= WAY_EASE + WAY_WOBBLE:
		return 0.0
	var wobble: float = (relief_noise(Vector2(relief[0] + local.x, relief[1] + local.y) * 0.23 + Vector2(41.0, 13.0)) - 0.5) * 2.0 * WAY_WOBBLE
	var held: float = 1.0 if ways & (1 << ((side + 2) % 4)) != 0 else smoothstep(0.0, WAY_START, toward)
	return (1.0 - smoothstep(WAY_LEVEL + wobble, WAY_EASE + wobble, off)) * held

## How much of a way's bed the ground at `local` is, whichever way's, 0 to 1 (the most of way_share() over the relief's
## ways): what the hills and the easing to the land leave alone (hill_height(), ground_height()).
static func way_cover(relief: PackedFloat32Array, local: Vector2) -> float:
	var ways: int = way_bits(relief)
	if ways == 0:
		return 0.0
	var most: float = 0.0
	for side: int in range(4):
		if ways & (1 << side) != 0:
			most = maxf(most, way_share(relief, local, side, ways))
	return most

## How high the ground round a room may rise one way from it, `dx` east and `dy` north each -1, 0 or 1 (0 and 0
## the room itself), or -1 where it must stay level (cell_relief()): round a room of one whole cell among such
## rooms, the cell there; round any other, the rooms holding the point just past the middle of that side or past
## that corner, or the room's middle, as its ground's heights are read (MapElevation.controls_by_point()). Read
## by cell, a room 0.75 wide could find its own cell across its side.
static func around_relief(catalogue: MapCatalogue, id: String, dx: int, dy: int) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if MapElevation.by_cell(layout, id):
		return cell_relief(catalogue, layout.around_cell(id, dx, dy), frame)
	var rect: Rect2 = layout.rect_of(id)
	var half: Vector2 = rect.size * 0.5
	var point: Vector2 = rect.get_center() + Vector2(dx * (half.x + MapElevation.PROBE), dy * (half.y + MapElevation.PROBE))
	return rooms_relief(catalogue, MapElevation.rooms_holding(layout, frame, layout.storey_of(id), point))

## How high the ground in a cell of a frame may rise, or -1 where it must stay level.
static func cell_relief(catalogue: MapCatalogue, cell: Vector3i, frame: StringName = MapLayout.WORLD) -> float:
	return rooms_relief(catalogue, catalogue.layout.rooms_at(frame, cell))

## How high the ground where `rooms` stand may rise, or -1 where it must stay level (cell_relief()).
static func rooms_relief(catalogue: MapCatalogue, rooms: Array) -> float:
	var best: float = 0.0
	for other: String in rooms:
		var terrain: String = catalogue.field(other, "terrain", "FIELD")
		if not terrain in RELIEF_TERRAINS:
			return -1.0
		var exits: Dictionary = catalogue.exits_of(other)
		for direction: String in ["up", "down"]:
			if MapPresentation.visible_exit(exits.get(direction, {})):
				return -1.0
		best = maxf(best, float(RELIEF_HEIGHT.get(terrain, 0.0)))
	return best

static func shared_rise(heights: Array[float]) -> float:
	var total: float = 0.0
	for height: float in heights:
		if height < 0.0:
			return 0.0
		total += height
	return total / heights.size()

## lift_height() before a way's bed is cut in it: the ground as the floors round the room lay it (MapElevation.lift_at()),
## with a small climb's bank (bank_lift()).
static func lift_lie(relief: PackedFloat32Array, local: Vector2) -> float:
	var lift: float = MapElevation.lift_at(relief, LIFT_AT, local, relief[2] < 0.0)
	var banks: int = (int(relief[LAND_AT]) >> BANK_AT) & BANK_MASK
	if banks == 0 or relief[2] < 0.0:
		return lift
	return lift + bank_lift(relief, local, banks)

# --- The bank of a small climb (docs/current/ground-and-ways.md, "Ways up and down") ---
#
# A way up of a small rise between two rooms side by side is no ledge: the ground runs on over the side they share,
# which stands halfway between the two floors (MapElevation.eased_between()). Spread evenly from one room's middle to
# the other's, a rise of 2.3 is a grade of 0.14 and reads as level ground ("Slope is way too shallow and angle is
# small for exit up", the user, 2026-10-01). So the rise is gathered at the side: each room's ground lies level at
# its floor to within bank_half() of the side and climbs, or drops, to the side's height over that, steepest at the
# side itself, where the two rooms' halves meet with one slope. It is added to what MapElevation.lift_at() lays, not
# worked into it: nothing at the room's middle lines, nothing at the side, and fading out towards the side's two ends,
# so that the other sides and the corners stand as their neighbours work them out.

# Which sides of a room have a bank is kept in relief[LAND_AT], bits BANK_AT to BANK_AT + 3 (see LAND_AT, above).
## How far along its side from the side's middle a bank stands whole, and where it has faded to nothing.
const BANK_WHOLE: float = 3.5
const BANK_GONE: float = 7.0

## The sides of a room a small climb's bank stands at, as bits (1 << side): its way up or down on a side that is a
## climb left to the ground as a "bank" (RoomWays.LEDGE_EASED_KINDS; MapElevation's Solver marks it).
static func bank_sides(layout: MapLayout, id: String) -> int:
	if layout == null or not LayoutLand.has_ledge(layout, id):
		return 0
	var bits: int = 0
	for direction: String in ["up", "down"]:
		var way: Dictionary = LayoutLand.border_way(layout, id, direction)
		if bool(way.get("eased", false)) and str(way.get("kind", "")) == "bank":
			bits |= 1 << int(way["side"])
	return bits

## How far in from the side a bank reaches in each room, where the side stands `side_height` off the floor: twice
## that, so that it climbs at one in two on the whole, and 1.5 to 3.0. A rise of 2.3 is a bank 4.6 across.
static func bank_half(side_height: float) -> float:
	return clampf(absf(side_height) * 2.0, 1.5, 3.0)

## How high a bank's ground stands off the room's floor `from_side` units in from the side, the side standing
## `side_height` off it and the bank reaching `half` in (bank_half() where not given): level at the floor from
## `half` in, steepest at the side (1.5 times its mean slope). Beyond the side (`from_side` under 0) it runs on as
## the room across lays its own half, which the floor's mesh reads a step past its edge for its light.
static func bank_profile(side_height: float, from_side: float, half: float = -1.0) -> float:
	var reach: float = half if half > 0.0 else bank_half(side_height)
	if from_side < 0.0:
		return 2.0 * side_height - bank_profile(side_height, -from_side, reach)
	var s: float = clampf(1.0 - from_side / reach, 0.0, 1.0)
	return side_height * s * s * (1.5 - 0.5 * s)

## What a room's banks add at `local` to the ground MapElevation.lift_at() lays (lift_height()): for each side of
## `banks`, the bank's own profile less the even slope from the room's middle to that side, by how near the side's
## middle the point lies along it. The bank's reach wanders along the side by the map's point, which both rooms read
## alike, so that its foot and its top are no ruled lines.
static func bank_lift(relief: PackedFloat32Array, local: Vector2, banks: int) -> float:
	var total: float = 0.0
	for side: int in range(4):
		if banks & (1 << side) == 0:
			continue
		var toward: float = [-local.x, -local.y, local.x, local.y][side]
		if toward <= 0.0:
			continue
		var along: float = local.y if side % 2 == 0 else local.x
		var weight: float = 1.0 - smoothstep(BANK_WHOLE, BANK_GONE, absf(along))
		if weight <= 0.0:
			continue
		var side_height: float = relief[LIFT_AT + 1 + side] - relief[LIFT_AT]
		var map_along: float = along + (relief[1] if side % 2 == 0 else relief[0])
		var half: float = bank_half(side_height) * (0.8 + 0.4 * relief_noise(Vector2(map_along * 0.31, 7.3)))
		var t: float = toward / (Grid.SIZE * 0.5)
		total += weight * (bank_profile(side_height, Grid.SIZE * 0.5 - toward, half) - side_height * (2.0 * t * t - t * t * t))
	return total

## How much of its hills a room's ground keeps at `local` for the open land round it (relief_of()'s LAND_AT,
## land_cells_round()): none out past the line its floor gives way to the land along (terrain.gdshader's to_land against
## edge_reach()) and for a step of the floor's grid (RELIEF_STEP) past it, which a triangle across the line spans, then
## all of it from LAND_FADE further in. The land has no hills: the hills stood over it where they met it, and 758 of
## adra.xml's 1,719 sides of hill and mountain rooms facing the land stood more than a unit over it somewhere along that
## line, a slit to the sky under the floor's edge (the review of 2026-09-30, T3); 271 with the fade, where the ground's
## own lift is off the land (tools/terrain_faults_probe.gd). The rooms keep 86% of their hills. The same function
## of the map's point in every room round a side, as the cells are: an open cell within LAND_FADE and EDGE_WANDER of a
## point of a side is round both rooms that share it. A cell of open land counted as ground that may rise 0, so the
## sides and corners facing it stand at half the hills' height; as ground that must stay level (rooms_relief()'s -1)
## it flattened the hills whole rooms deep.
const LAND_FADE: float = 2.0
static func land_fade(relief: PackedFloat32Array, local: Vector2, world: Vector2) -> float:
	var bits: int = int(relief[LAND_AT]) & LAND_MASK if relief.size() > LAND_AT else 0
	if bits == 0:
		return 1.0
	var to_land: float = INF
	for k: int in range(LAND_BITS):
		if bits & (1 << k) == 0:
			continue
		# The cell's middle in the room's units, x east and z south.
		var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
		var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
		to_land = minf(to_land, outside.length())
	if to_land >= EDGE_WANDER + RELIEF_STEP + LAND_FADE:
		return 1.0
	return smoothstep(RELIEF_STEP, RELIEF_STEP + LAND_FADE, to_land - edge_reach(world))

## How far the land reaches in from a room's side facing it at the map's point `p` (east, and south in the map's own
## units): edge_wander.gdshaderinc's edge_reach(), which the room's floor gives way along and the land is drawn to, the
## same number to the bit.
const EDGE_WANDER: float = 3.6
static func edge_reach(p: Vector2) -> float:
	var n: float = edge_noise(p * 0.19) * 0.7 + edge_noise(p * 0.71 + Vector2(17.0, 5.0)) * 0.3
	return EDGE_WANDER * smoothstep(0.18, 0.82, n)

## The cliff between two rooms (docs/relief/cliff-second-route.md; whether a side is one: CliffSide). From how high a face
## between two rooms is a cliff (MapRoomView.CLIFF_LOOK_LEAST is this); how far at most the upper room's floor is cut
## back from the cell's line (PLAY_RADIUS, 3, stays whole: people stand on uncut floor).
const CLIFF_LEAST: float = 2.56
const CLIFF_WANDER: float = 4.5
## Over how far from an end of the cliff's stretch the cut comes from the land's own reach to the cliff's (so that
## it meets the land's line of the room next along it, and rounds a stretch's end as the land's does); the foot of
## the cliff, on the lower room's floor: how far out from the cell's line its toe stands, least and most (the lower
## room's PLAY_RADIUS stays clear too), and over how far from an end of the foot's stretch it comes in to the line.
const CLIFF_TAPER: float = 4.0
const CLIFF_TOE: Vector2 = Vector2(1.5, 5.0)
const CLIFF_CLOSE: float = 2.0
## The cliff's own wandering, 0 to 1 at the map's point `p` (edge_wander.gdshaderinc's cliff_noise()): three sweeps
## about 44, 7 and 3.6 units long. A cell is 16: a row of cliffs is one line, and no cell's stretch of it is the next's.
## Round 10: the two shorter sweeps weigh more (0.40 and 0.25 of it; they were 0.30 and 0.15 of sweeps 10 and 3 long,
## under a broad one of 0.55): the line kept within 0.3 of a straight one for 6 to 7 units in the middle row, since the
## broad sweep is nearly straight over a cell and the shortest moved the line by under half a unit.
static func cliff_noise(p: Vector2) -> float:
	return edge_noise(p * 0.045) * 0.35 + edge_noise(p * 0.27 + Vector2(-11.0, 23.0)) * 0.40 + edge_noise(p * 0.55 + Vector2(5.0, -17.0)) * 0.25

## How far a cliff cuts the upper room's floor back at the map's point `p`, away from the ends of its stretch.
static func cliff_reach(p: Vector2) -> float:
	return CLIFF_WANDER * smoothstep(0.15, 0.85, cliff_noise(p))

## How far the upper room's floor is cut back from a cliff side at the map's point `p` (terrain.gdshader's cut, the
## same number to the bit), `inside` how far the point lies along the side from the nearer end of the cliff's stretch
## (GroundEdges.cliff_spans()): the cliff's own reach, and towards an end of the stretch the land's.
static func cut_reach(p: Vector2, inside: float) -> float:
	return lerpf(edge_reach(p), cliff_reach(p), smoothstep(0.0, CLIFF_TAPER, inside))

## How far out from the cell's line, on the lower room's floor, a cliff's toe stands at the map's point `p`
## (edge_wander.gdshaderinc's toe_reach()), `inside` how far the point lies along the side from the nearer end of the
## FOOT's stretch (GroundEdges.cliff_spans() of the lower room): the same wandering read further along, so that the
## foot is not the top's shadow.
static func toe_reach(p: Vector2, inside: float) -> float:
	return lerpf(CLIFF_TOE.x, CLIFF_TOE.y, smoothstep(0.15, 0.85, cliff_noise(p + Vector2(101.0, 37.0)))) * smoothstep(0.0, CLIFF_CLOSE, inside)

static func edge_noise(p: Vector2) -> float:
	var i := Vector2(floorf(p.x), floorf(p.y))
	var f: Vector2 = p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var c := Vector2i(int(i.x), int(i.y))
	return lerpf(lerpf(ValueHash.cell(c.x, c.y), ValueHash.cell(c.x + 1, c.y), f.x),
		lerpf(ValueHash.cell(c.x, c.y + 1), ValueHash.cell(c.x + 1, c.y + 1), f.x), f.y)

## The knolls of hill country at the map's point `world`, 0 to 1.2: round each corner of the rooms' cells none, one
## or two, each off the corner by up to KNOLL_OFFSET in a way of its own, of its own height, and wide as it may be
## while its foot stays out of the level disc round every room's middle (RELIEF_FLAT): a knoll cut off by the disc was
## a crater's rim round the room, a grid of rings (tried first, 2026-09-30). Drawn from a hash of the corner, so each
## place keeps its knolls; where two overlap, the higher. The same everywhere a point is read, so a knoll runs on
## across the rooms' sides.
static func knolls(world: Vector2) -> float:
	var size: float = Grid.SIZE
	var best: float = 0.0
	# The corners of the cell the point is in, and one further out, which a knoll reaches no nearer than the cell's
	# side from (KNOLL_RADIUS.y + KNOLL_OFFSET is under a cell).
	# The rooms' middles lie on whole cells of the map (relief_of()), their corners half a cell off.
	var base := Vector2(floorf((world.x + size * 0.5) / size), floorf((world.y + size * 0.5) / size))
	for dy: int in range(0, 2):
		for dx: int in range(0, 2):
			var corner: Vector2 = (base + Vector2(dx, dy)) * size - Vector2(size, size) * 0.5
			for k: int in range(2):
				var seed := Vector2(corner.x / size + 131.0 * k, corner.y / size - 71.0 * k)
				if lattice(seed.x + 17.0, seed.y - 5.0) > (KNOLL_SHARE if k == 0 else KNOLL_SHARE * 0.45):
					continue
				var angle: float = lattice(seed.x, seed.y + 41.0) * TAU
				var site: Vector2 = corner + Vector2(cos(angle), sin(angle)) * KNOLL_OFFSET * sqrt(lattice(seed.x - 23.0, seed.y))
				var middle: Vector2 = Vector2(roundf(site.x / size), roundf(site.y / size)) * size
				var room_space: float = site.distance_to(middle) - RELIEF_FLAT - 0.6
				var radius: float = minf(lerpf(KNOLL_RADIUS.x, KNOLL_RADIUS.y, lattice(seed.x + 3.0, seed.y + 7.0)), room_space)
				if radius < 2.2:
					continue
				var t: float = clampf(1.0 - world.distance_squared_to(site) / (radius * radius), 0.0, 1.0)
				best = maxf(best, t * t * lerpf(KNOLL_HEIGHT.x, KNOLL_HEIGHT.y, lattice(seed.x - 9.0, seed.y + 13.0)))
	return best

## Smooth value noise in 0..1, the same on every machine.
static func relief_noise(p: Vector2) -> float:
	var cell := Vector2(floorf(p.x), floorf(p.y))
	var f: Vector2 = p - cell
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var a: float = lattice(cell.x, cell.y)
	var b: float = lattice(cell.x + 1.0, cell.y)
	var c: float = lattice(cell.x, cell.y + 1.0)
	var d: float = lattice(cell.x + 1.0, cell.y + 1.0)
	return lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)

static func lattice(x: float, y: float) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)

# --- The plate's edge eased down to the land (TODO R.2 L4-A) ---------------------------------------------------------
# "Reduce the flat and square area of the room in terrain where there are a lot of ups and downs, to enable smoother
# edges" (the user, 2026-10-01). A room's floor stood at its play height out to the line it gives way to the land along
# (edge_reach()), and in steep country the land there lay well under it: a lip, and from a low camera the sky under the
# floor. Its ground now eases from its own height, kept inside PLAY_RADIUS, down (or up) to the land's height at the line
# (ground_height(), from land_edge()), so the flat plate shrinks with the slope round it and the land takes the margin.
# Drawing the floor in from the land (an inset, tried first) only moved the lip inwards: it is gone. The heights are the
# land's as the land is drawn (land_between() less LAND_UNDER), read once when the room's view is built, the same at
# every point two rooms share, so their ground meets along their side.

## How far the land is drawn under its own heights where it is flat (world_terrain.gdshader's `base`;
## LocalSpaceRoot.LAND_UNDER).
const LAND_UNDER: float = 0.3
## How far over the land the eased edge stays, so that where both are drawn the floor is never under the land.
const EASE_LIFT: float = 0.06
## How far round a room's middle its own height holds, in room units: where it is played.
const PLAY_RADIUS: float = 3.0
## Over how far from a side shared with a room that does not ease the easing fades out, so both keep their own height
## along it (land_edge()'s mask).
const EASE_TAPER: float = 4.0
## How far in from the land's line the easing reaches at most, in room units: under a cell (16) less the line's reach
## (EDGE_WANDER), so that every land cell that weighs at a point of a side is round both rooms that share it.
const EASE_REACH: float = 12.0
## How far off the room's floor the land must be somewhere round it for its edge to be eased at all.
const EASE_LEAST: float = 0.4
## The rooms whose edge eases: dry land of one whole cell (GroundEdges.LAND_TYPES' terrains), not water, a marsh or
## paving.
const EASE_TERRAINS: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS", "ROAD"]
## land_edge()'s layout: the room's map origin (2), the land's heights on a lattice of 5 x 5 points 4 units apart over the
## cell (row by row from the north-west), then the open land cells it eases towards (bits as land_cells_round()) and
## the cells round it it fades out near (the same bits).
const EDGE_LATTICE: int = 5
const EDGE_STEP: float = 4.0
const EDGE_BITS: int = 2 + EDGE_LATTICE * EDGE_LATTICE
const EDGE_MASK: int = EDGE_BITS + 1
const EDGE_SIZE: int = EDGE_MASK + 1

## The land's height at a point of the world, in cells (x east, y north), as the land's shader reads it: GroundHeight.at().
## TerrainFacts.land_between() is this.
static func land_between(layout: MapLayout, point: Vector2) -> float:
	return lands_between(layout, PackedVector2Array([point]))[0]

## land_between() for several points, the surface looked up once (land_edge()'s lattice).
static func lands_between(layout: MapLayout, points: PackedVector2Array) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	# The land is read from the ground (GroundHeight.at()), at the point itself: the fine grid, or today's coarse heights
	# between their texels' middles, as the land's shader reads the near texture.
	for point: Vector2 in points:
		result.append(layout.ground.at(point.x * Grid.SIZE, -point.y * Grid.SIZE))
	return result

## The land's height at a point of the world, in cells (x east, y north), as the land is DRAWN near the rooms built in
## detail (round 10): the finest ring of WorldTerrain's clipmap raises its vertices, EDGE_STEP (WorldTerrain.FINEST)
## apart on the world's own lattice -- a cell's corners, the middles of its sides and its texels' middles --, to
## land_between() there, and each quad of four is two triangles cut from its north-east corner to its south-west (a
## PlaneMesh's cut: x + z the same along it). Between the lattice's points land_between() is the height's own bilinear
## patch, which stands up to a sixteenth of a texel's twist off those triangles -- 2 to 3 units on a scarp that climbs
## 37 in a cell, where a face that read land_between() stood under the land's cut edge and the sky showed between the
## two (panels 46 and 48 of round 9). The land's own detail is none near rooms (world_terrain.gdshader's land_height()).
static func land_drawn(layout: MapLayout, point: Vector2) -> float:
	# On the fine grid the land is drawn on the grid's own triangles (R1, WorldTerrain.ring_arrays()), which at() reads.
	if layout.ground != null and layout.ground.has_fine():
		return layout.ground.at(point.x * Grid.SIZE, -point.y * Grid.SIZE)
	var per_cell: float = Grid.SIZE / EDGE_STEP
	var x: float = point.x * per_cell
	var z: float = -point.y * per_cell
	var x0: float = floorf(x)
	var z0: float = floorf(z)
	var u: float = x - x0
	var v: float = z - z0
	var heights: PackedFloat32Array = lands_between(layout, PackedVector2Array([Vector2(x0, -z0) / per_cell, Vector2(x0 + 1.0, -z0) / per_cell,
		Vector2(x0, -(z0 + 1.0)) / per_cell, Vector2(x0 + 1.0, -(z0 + 1.0)) / per_cell]))
	if u + v <= 1.0:
		return heights[0] + u * (heights[1] - heights[0]) + v * (heights[2] - heights[0])
	return heights[3] + (1.0 - u) * (heights[2] - heights[3]) + (1.0 - v) * (heights[1] - heights[3])

## How a side of a room meets the land of the empty cell beside it (land_side()).
const NONE: int = 0
const MERGED: int = 1
const FACED: int = 2

## How `side` (0 west, 1 north, 2 east, 3 south) of a room of one cell of the world meets the land of the empty cell
## beside it: NONE (a room, a footprint or a covered cell is there), MERGED (the floor gives way to the land along its
## wandering edge and eases to it: no face), FACED (a face stands there and the floor keeps its height: round 9, along
## the floor's wandering edge again, GroundEdges.land_spans(); round 7 had kept such a side's edge straight). One
## answer by side for eases() and land_edge(), and for MapRoomView.steps_across() (the face; the lip of a side that is
## MERGED and still apart): they each worked it out, the same expression in two places (the proposal of
## docs/current/map-knowledge.md, "The relief reading").
##
## A raised or sunk room stands on a face towards every such cell. Water lying on the land keeps its level against its
## bank and has no face, however far off the land is (MapElevation.water_level()). Any other has a face where the land
## of the cell beside is more than twice MapElevation.CLIFF off its surface: the land meets the room's edge halfway
## between the two cells' heights. Whether the floor does give way along a MERGED side is GroundEdges.land_spans()'s
## (its ground's kind, a street's walls, a ledge on the side, whether the cell has land at all). It reads the land:
## a change here is checked with tools/land_signatures.gd, not tools/room_signatures.gd, which has none.
static func land_side(catalogue: MapCatalogue, id: String, side: int) -> int:
	var layout: MapLayout = catalogue.layout
	# The grid is the world's ground on its storey 0 (MapElevation.on_grid()): no face stands at a cell's line, the land
	# is its own slope or cliff (SPEC sections 2 and 3).
	if MapElevation.on_grid(layout, id):
		return NONE
	var beside: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
	if not layout.rooms_at(MapLayout.WORLD, beside).is_empty() or layout.covered(MapLayout.WORLD, beside) \
			or not is_nan(layout.footprint_level(beside)):
		return NONE
	if absf(layout.ground.raise_of(id)) > MapElevation.SAME:
		return FACED
	if MapElevation.water_level(layout, id):
		return MERGED
	return FACED if absf((layout.ground.at_cell(beside) - layout.ground.ground_under(id)) * 0.5) > MapElevation.CLIFF else MERGED

## The bit of the cell across `side` of a room among the nine round it (land_cells_round(), land_edge()'s two fields).
static func side_bit(side: int) -> int:
	return 1 << ((Grid.OFFSETS[side].y + 1) * 3 + (Grid.OFFSETS[side].x + 1))

## The cells across a room's sides by how the side meets the land there (land_side()), as bits (side_bit()): x the
## MERGED ones that hold open land (land_cells_round(): a cell with no land is not eased towards), y the FACED ones.
static func land_sides(catalogue: MapCatalogue, id: String) -> Vector2i:
	var found := Vector2i.ZERO
	var open: int = land_cells_round(catalogue.layout, id)
	for side: int in range(4):
		match land_side(catalogue, id, side):
			MERGED:
				found.x |= side_bit(side) & open
			FACED:
				found.y |= side_bit(side)
	return found

## Whether a room's ground may ease down to the land at all, by the room alone (eases()): dry land (EASE_TERRAINS) of
## one whole cell in the world's frame, alone in its cell, not a miniature's room drawn there, not under a bridge, not
## a bridge, not raised.
static func may_ease(catalogue: MapCatalogue, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if not catalogue.field(id, "terrain", "FIELD") in EASE_TERRAINS or not layout.has_land() \
			or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or MapElevation.on_grid(layout, id):
		return false
	var cell: Vector3i = layout.cell_of(id)
	# Nor a bridge (MapLayout.is_bridge(), TODO FIX.84): it lays no ground of its own, and its banks come to its deck
	# at their side. Easing, a bank's edge under the deck's end sank towards the land between the two cells, halfway
	# down to the bank's floor again (the Rope Bridge, 119246, 0.95 over one bank's edge and 1.11 under the other's).
	return layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(cell)) and LayoutLand.under_bridge(layout, id).is_empty() \
		and not layout.is_bridge(id) \
		and absf(layout.ground.raise_of(id)) <= MapElevation.SAME and layout.rooms_at(MapLayout.WORLD, cell).size() == 1

## Whether a room's ground eases down to the land on EVERY side the land lies across: may_ease(), with no face down or
## up to the land beside it (land_side(): no side FACED). The rooms beside such a room ease with it along the sides
## they share; near any other room their easing fades out (land_edge()'s mask). eases() was this until the easing was
## decided by side.
static func eases_whole(catalogue: MapCatalogue, id: String) -> bool:
	if not may_ease(catalogue, id):
		return false
	for side: int in range(4):
		if land_side(catalogue, id, side) == FACED:
			return false
	return true

## Whether a room's ground eases down to the land at its edge (land_edge()): may_ease(), and either no face stands
## between it and the land (eases_whole()) or, with a face on one side, the land lies MERGED across another (land_side()).
## One face turned the easing off on every side, and a lip of rock stood along the others where floor and land were
## apart (40 of the 418 lips on round 4's dry-run land, docs/current/map-knowledge.md, "The relief reading"). A room whose sides run to its
## neighbours' floors (MapElevation.controls(), the lift of relief_of()) eases from that ground.
static func eases(catalogue: MapCatalogue, id: String) -> bool:
	if not may_ease(catalogue, id):
		return false
	var sides: Vector2i = land_sides(catalogue, id)
	return sides.y == 0 or sides.x != 0

## What a room's ground eases to at its edge (ground_height()), worked out when its view is built: [] where it does not
## ease (eases(), no open land round it, or the land nowhere EASE_LEAST off its floor), else EDGE_SIZE floats
## (EDGE_LATTICE): the land's height as drawn, EASE_LIFT over it, relative to the room's floor; the open land cells
## (land_cells_round(); for a room with a face on a side, those across its MERGED sides only); and the cells it fades
## out near -- a room there that does not ease on every side (eases_whole()), the cells across a line a ledge is drawn
## over beside it (ledge_between()), and for a room with a face on a side the cells across its FACED sides and every room
## round it. A render fact of what is loaded; a stored layer (TODO R.4) could replace it.
static func land_edge(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	if grid_floor(catalogue.layout, id):
		return floor_grid(catalogue.layout, id)
	return eased_edge(catalogue, id)

## land_edge()'s eased edge alone (EDGE_SIZE floats, or [] where the room does not ease): what land_edge() was until
## round 10.
static func eased_edge(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var none := PackedFloat32Array()
	if not eases(catalogue, id):
		return none
	var layout: MapLayout = catalogue.layout
	var bits: int = land_cells_round(layout, id)
	var mask: int = 0
	# A room with a face against the land on a side (land_side(): FACED) eases ALONE: only towards the cells across its
	# MERGED sides, fading out near the cells across its FACED ones, where its floor keeps its height for the face, and
	# near EVERY room round it. The rooms round it fade out near it as they did when it did not ease at all (it does
	# not ease on every side: eases_whole()), so along each side it shares both stand at their own height, and no room
	# without a face reads anything new. The cell on the diagonal between two MERGED sides is never the nearer one,
	# and one beside a FACED side or a room would draw the floor down towards land past the corner: neither is taken.
	var sides: Vector2i = land_sides(catalogue, id)
	var alone: bool = sides.y != 0
	if alone:
		bits &= sides.x
		mask = sides.y
	if bits == 0:
		return none
	var cell: Vector3i = layout.cell_of(id)
	# The cells round it holding a room that does not ease on every side, as bits (dy + 1) * 3 + (dx + 1) (dx east, dy
	# north), and the cells a ledge is drawn towards (below): near them the easing fades out.
	# A function of the cells alone, so every room round them fades alike and two rooms still meet along their side.
	# The ledge's term is one of the cells too (FIX.93): a cell beside this one is faded out near where a ledge crosses
	# the line between the two, drawn by either room; a cell on the diagonal where a ledge crosses the line between it
	# and either of the two cells beside this one that it touches (ledge_between()). It was this room's own ledge
	# alone, so the room beside the ledge's room eased fully towards the land at the corner where the other kept its
	# height: six shared sides of the Misty block stood up to 3.26 apart there.
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var k: int = (dy + 1) * 3 + (dx + 1)
			var there: Vector3i = cell + Vector3i(dx, dy, 0)
			var ledged: bool = ledge_between(layout, cell, there) if dx == 0 or dy == 0 \
				else ledge_between(layout, there, cell + Vector3i(dx, 0, 0)) or ledge_between(layout, there, cell + Vector3i(0, dy, 0))
			if ledged:
				mask |= 1 << k
				continue
			for other: Variant in layout.rooms_at(MapLayout.WORLD, cell + Vector3i(dx, dy, 0)):
				if alone or not eases_whole(catalogue, str(other)):
					mask |= 1 << k
					break
	var floor: float = layout.ground.room_floor(id)
	var result := PackedFloat32Array([cell.x * Grid.SIZE, -cell.y * Grid.SIZE])
	var far: float = 0.0
	var points := PackedVector2Array()
	for j: int in range(EDGE_LATTICE):
		for i: int in range(EDGE_LATTICE):
			points.append(Vector2(cell.x + (-8.0 + EDGE_STEP * i) / Grid.SIZE, cell.y - (-8.0 + EDGE_STEP * j) / Grid.SIZE))
	for height: float in lands_between(layout, points):
		var target: float = height - LAND_UNDER + EASE_LIFT - floor
		far = maxf(far, absf(target))
		result.append(target)
	if far < EASE_LEAST:
		return none
	result.append(float(bits))
	result.append(float(mask))
	return result

## Whether a ledge is drawn across the line between two cells of the world side by side (eased_edge()): a room in
## either whose ledge's side (RoomFacts.climb_side()) looks at the other. Either way round, since a room names one
## ledge only, and the upper room of one may name another.
static func ledge_between(layout: MapLayout, a: Vector3i, b: Vector3i) -> bool:
	var toward: int = Grid.OFFSETS.find(b - a)
	if toward < 0:
		return false
	for id: Variant in layout.rooms_at(MapLayout.WORLD, a):
		if RoomFacts.climb_side(layout, str(id)) == toward:
			return true
	for id: Variant in layout.rooms_at(MapLayout.WORLD, b):
		if RoomFacts.climb_side(layout, str(id)) == (toward + 2) % 4:
			return true
	return false

# --- The shoulders of a cliff (round 10) and the tall falls trial (FIX.36, FIX.121) are gone (ARCH.15): their side rule
# (shoulder_side()) read MapElevation.across(), which answers {} for every room of the world's storey 0 since the grid
# (2298274c1) while it demanded that storey, so no room ever carried a shoulder. Whether a side is a cliff is CliffSide's.

# --- The floor from the grid (docs/tasks/archive/height-field/SPEC.md section 2) ---------------------------------------------------
# With a ground (GroundHeight.has_land(): the fine grid, else today's heights) a room of one whole cell on the world's ground storey has no hills,
# lift or eased edge: its floor is the grid's heights, at() (GroundHeight) at each point of the lattice the mesh is laid
# on (RELIEF_STEP apart over the cell and one step beyond it), kept in land_edge()'s place as a "grid edge": the room's
# map origin (2), the floor it stands at (floor_of(), 1), then GRID_COUNT x GRID_COUNT heights over that floor, row by
# row from the north-west corner of the lattice (-GRID_REACH, -GRID_REACH in the room's own units). ground_height()
# reads it before anything else, bilinear, so the mesh, what stands on it and the room across a side read the grid.

const GRID_REACH: int = 9
const GRID_COUNT: int = 2 * GRID_REACH + 1
const GRID_AT: int = 3
const GRID_SIZE: int = GRID_AT + GRID_COUNT * GRID_COUNT

## Whether the floor of `id` is the grid's: the room is a whole cell, alone at its cell's middle, of the world's frame and
## its ground storey, and not a room of a miniature nor a deck the bake stood off the grid. Whether the layout reads a ground
## yet does not matter: a layout laid out on a worker, for which the catalogue's own is the old one, must give the relief the
## committed one gives (the world's storey 0 has no hills: tests/layout_pipeline_smoke.gd's fingerprints).
static func grid_floor(layout: MapLayout, id: String) -> bool:
	return layout != null and layout.frame_of(id) == MapLayout.WORLD \
		and not (layout.ground != null and layout.ground.is_fixed(id)) and not layout.realised(id) and layout.storey_of(id) == 0 \
		and layout.dims_of(id) == Vector2.ONE and MapElevation.whole_cells(layout, id)

## The grid edge of a room whose floor is the grid's (grid_floor()).
static func floor_grid(layout: MapLayout, id: String) -> PackedFloat32Array:
	var cell: Vector3i = layout.cell_of(id)
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	var floor: float = layout.ground.room_floor(id)
	var result := PackedFloat32Array([origin.x, origin.y, floor])
	var heights: PackedFloat32Array = layout.ground.lattice(origin - Vector2.ONE * (GRID_REACH * RELIEF_STEP), RELIEF_STEP, GRID_COUNT)
	for index: int in range(heights.size()):
		result.append(heights[index] - floor)
	return result

## A grid edge's height over the floor at `local`, a point in the room's own frame: bilinear between the lattice's points,
## clamped at its edge.
static func grid_height(edge: PackedFloat32Array, local: Vector2) -> float:
	var p: Vector2 = (local / RELIEF_STEP) + Vector2.ONE * GRID_REACH
	var corner: Vector2 = p.floor()
	var f: Vector2 = p - corner
	var x0: int = clampi(int(corner.x), 0, GRID_COUNT - 1)
	var z0: int = clampi(int(corner.y), 0, GRID_COUNT - 1)
	var x1: int = mini(x0 + 1, GRID_COUNT - 1)
	var z1: int = mini(z0 + 1, GRID_COUNT - 1)
	var top: float = lerpf(edge[GRID_AT + z0 * GRID_COUNT + x0], edge[GRID_AT + z0 * GRID_COUNT + x1], f.x)
	var bottom: float = lerpf(edge[GRID_AT + z1 * GRID_COUNT + x0], edge[GRID_AT + z1 * GRID_COUNT + x1], f.x)
	return lerpf(top, bottom, f.y)

## The relief a room with no hills and no lift is given where its edge eases (land_edge()), so its floor is shaped: its
## origin, nine controls at 0 (no hills: hill_height() is 0), its open land cells (LAND_AT) and the sides a way's bed
## runs to (WAY_AT, which the easing leaves alone as the room across does). Shorter than LIFT_AT + 9: not lifted.
static func flat_relief(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var cell: Vector3i = catalogue.layout.cell_of(id)
	var result := PackedFloat32Array([cell.x * Grid.SIZE, -cell.y * Grid.SIZE, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	result.append(float((land_cells_round(catalogue.layout, id) & LAND_MASK) | ((way_sides(catalogue, id) & WAY_MASK) << WAY_AT)))
	return result

## How much of the land's height the ground takes at `local` (ground_height()).
static func ease_weight(edge: PackedFloat32Array, local: Vector2) -> float:
	var bits: int = int(edge[EDGE_BITS])
	var to_land: float = INF
	for k: int in range(9):
		if bits & (1 << k) == 0:
			continue
		var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
		var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
		to_land = minf(to_land, outside.length())
	if to_land == INF:
		return 0.0
	var world := Vector2(edge[0] + local.x, edge[1] + local.y)
	var past: float = to_land - edge_reach(world)
	var weight: float = 1.0
	if past > 0.0:
		var room: float = maxf(local.length() - PLAY_RADIUS, 0.0)
		weight = 0.0 if room <= 0.0 else 1.0 - smoothstep(0.0, 1.0, past / (past + room))
		# None past EASE_REACH from the line: a land cell that far off is in the nine of one room of a side and not of
		# the other, and the two must weigh it alike.
		weight *= 1.0 - smoothstep(EASE_REACH - 4.0, EASE_REACH, past)
	var mask: int = int(edge[EDGE_MASK])
	if mask != 0 and weight > 0.0:
		for k: int in range(9):
			if mask & (1 << k) == 0:
				continue
			var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
			var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
			weight *= smoothstep(0.0, EASE_TAPER, outside.length())
	return weight

## The land's height at `local` from the edge's lattice (land_edge()), between its points.
static func edge_target(edge: PackedFloat32Array, local: Vector2) -> float:
	var fx: float = clampf((local.x + 8.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1)
	var fy: float = clampf((local.y + 8.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1)
	var i0: int = mini(floori(fx), EDGE_LATTICE - 2)
	var j0: int = mini(floori(fy), EDGE_LATTICE - 2)
	var tx: float = fx - i0
	var ty: float = fy - j0
	var at := func(i: int, j: int) -> float: return edge[2 + j * EDGE_LATTICE + i]
	return lerpf(lerpf(at.call(i0, j0), at.call(i0 + 1, j0), tx), lerpf(at.call(i0, j0 + 1), at.call(i0 + 1, j0 + 1), tx), ty)
