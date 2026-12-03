class_name GroundEdges
extends RefCounted

# One set of answers for how the grounds of level 0 meet (TODO R.2, docs/current/ground-and-ways.md, "Plates, edges and skirts"): a room's floor, a
# portal's footprint and the land between the rooms. Four places decided on their own which sides of a ground give
# way -- MapRoomView.land_spans_of() for room plates, LocalSpaceRoot.land_sides_of() for footprints, GroundRaster's
# FOOT_BLEND for the land's mask and GroundEdges.blend_kind() / cell_grounds() for the colour warp -- and where they
# disagreed one edge was a wandering line from one side and a straight one from the other. Their rules moved here as
# they were (landing L1, no change of behaviour), with forwarders left in MapTerrain, LocalSpaceRoot and
# GroundDiscovery; join() answers for an edge from either side. Landing L2 joins a portal's footprint to the rooms and
# the footprints beside it (GROUND, room_meets_foot(), feet_meet()): the same colour warp from both sides
# (cell_grounds(), foot_cell_grounds()) at the same height (join_level()), and the footprint's roads as the land paints
# them (foot_roads()).
#
# Rules from the map layer only (RoomSky, RoomFacts, TerrainFacts, MapLayout, MapElevation, MapPresentation): no view
# and no Node (docs/current/architecture.md, "Layers"). A view's own flags (MapRoomView.indoor, sky, miniature, "aloft")
# reach land_spans() as `standing`, worked out by its forwarder from the view as they always were; lies_open() is the
# same from the map, for join().
#
# Threads: pure statics over the catalogue, the overlay and the layout; marshiness() reads the bake's heights.json through the
# locked JsonFile.cache, so any thread may ask.

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## The ground shader's terrain types (terrain.gdshader's terrain_type), by terrain. Hills are grassland that rises
## (their slopes show bare earth where they are steep), so they are drawn as grass rather than as rocky ground;
## mountains keep the rock.
const TYPES: Dictionary = {"FOREST": 1, "BRUSH": 1, "HILLS": 0, "MOUNTAINS": 2, "TUNNEL": 2, "CAVERN": 2, "CITY": 3, "INDOORS": 3, "WATER": 4, "SHALLOW": 5, "RAPIDS": 6, "UNDERWATER": 7}

## The terrain types whose grounds run into each other where they meet: grass, forest floor, rocky
## ground, a marsh's and a stream's shallows, and the banks of rivers and rapids. A street's paving (type 3, terrain
## CITY) does too since landing L3b ("Paving should blend as well", the user, 2026-10-01: it kept a clean edge, a street
## ending at its kerb), but where a wall, a fence or a hedge stands along its side (paving_open()); blend_kind() takes it
## apart from INDOORS, which shares its type and keeps its edge.
const BLENDED_TYPES: Array[int] = [0, 1, 2, 4, 5, 6]
## A street's paving: the ground shader's type for CITY and INDOORS, of which only a street blends (blend_kind()).
const PAVING: int = 3
## A street of bare earth or of sand (MaterialRule.street_floor(), FIX.116): kinds of blending only, never a room's own
## terrain_type (that stays PAVING, its floor_kind drawing it). The grounds round such a street lay it as what it is
## (terrain.gdshader's land(), the same mixes as built_floor()'s earth and sand), not as paving at its corners, and it
## meets a paved street along the wandering line, as two grounds do, not on the room's line.
const BARE_EARTH: int = 8
const BARE_SAND: int = 9
## The kinds a street blends as: paving, or bare earth or sand. Each meets the ground beside it only across a side
## nothing is built along (paving_open()).
const STREET_KINDS: Array[int] = [PAVING, BARE_EARTH, BARE_SAND]
## The ones that are dry land under the sky: grass, forest floor and rocky ground.
const LAND_TYPES: Array[int] = [0, 1, 2]
## The ones that are open water: a room of land beside them draws nothing of theirs, since a river's
## bank is drawn in the river's room (terrain.gdshader, water_field()).
const WATER_TYPES: Array[int] = [TYPES["WATER"], TYPES["RAPIDS"]]

## How an edge of a ground meets what lies across it (join()): a straight edge, or a face where the two stand apart;
## the same ground's colour warp into the ground across, at one height (terrain.gdshader's cell_blend); giving way to
## the land between the rooms along its wandering line (land_sides).
const STRAIGHT: int = 0
const GROUND: int = 1
const LAND: int = 2
## Who lays the ground of a cell of level 0 (owner()): nobody, a room, a space's footprint, the land between the rooms.
const NONE: int = 0
const ROOM: int = 1
const FOOT: int = 2
const OPEN: int = 3

# --- The land across a room's sides (from MapTerrain) ---------------------------------------------------------------

## Whether a room's ground lies open on the world's land as its view is built (land_spans()'s `standing`): not a
## miniature's room drawn in the world (MapLayout.realised()), not up a tree (RoomFacts.stands_aloft()), not indoors
## and under the open sky. The view's own flags say the same (MapRoomView.land_spans_of()).
static func lies_open(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	return not layout.realised(id) and not RoomFacts.stands_aloft(catalogue, overlay, id) \
		and not MapPresentation.is_indoor(catalogue, overlay, id) and RoomSky.look_sky_of(catalogue, overlay, id) == RoomSky.OPEN

## The sides of a room of the world -- west, north, east, south -- across which the land between the
## rooms lies somewhere along them, where its ground gives way to the land along a wandering line
## (edge_wander.gdshaderinc), as 1: open ground under the sky, level with the land, with no room and no
## footprint across that stretch of the side (land_spans() says which stretches). A river's or a marsh's
## too: a river's bank begins where the land's line is, with a strip of mud down to the water, and a
## marsh's pools stop at it. Elsewhere the room keeps its straight edge: a room across, a raised room
## standing over the land by a face, the sea, which is not land. (A cliff between two rooms cuts the upper room's
## floor back too, but is no land: the cliff sides said it, apart from these (gone).)
static func land_sides(catalogue: MapCatalogue, id: String, terrain_type: int, standing: bool, overlay: MapOverlay = null) -> Vector4:
	var sides := Vector4.ZERO
	var spans: Array = land_spans(catalogue, id, terrain_type, standing, overlay)
	for side: int in range(4):
		if not (spans[side] as Array).is_empty():
			sides[side] = 1.0
	return sides

## Where along each side of a room of the world -- west, north, east, south -- the land lies across it
## (land_sides()): for each side the stretches, as Vector2(from, to) in the room's own units along it (x east
## on a north or south side, z south on a west or east one, -8 to 8 over the side; a stretch that reaches a
## corner runs on past it), where nobody stands across, no footprint takes the cell across and there is land.
## A room across any stretch of the side keeps it: the room of a whole cell whose east side a room half a cell
## deep meets on its northern half gives way to the land on the southern half only, as the land's mask leaves
## it (WorldTerrain.mark_rect()); it kept a straight edge along the whole side. A road leaving where nobody
## stands across gives way to the land too, frayed along the same line: it kept its straight edge against the
## land, a road cut off with a ruler. `standing`: the room's ground lies open on the land (lies_open()).
## A street's paving too (landing L3, open_city_sides()), on its sides with no wall, fence, hedge or rock: its plate
## kept a straight edge the land drew under (the inn's stables, the squares of Hobbiton and the White Downs).
## `overlay` is what the street's sides are read with; without it a street keeps every side.
static func land_spans(catalogue: MapCatalogue, id: String, terrain_type: int, standing: bool, overlay: MapOverlay = null) -> Array:
	var layout: MapLayout = catalogue.layout
	var spans: Array = [[], [], [], []]
	var city: bool = terrain_type == TYPES["CITY"] and catalogue.field(id, "terrain", "") == "CITY" and overlay != null
	if not layout.has_land() or not standing or layout.frame_of(id) != MapLayout.WORLD \
			or not (terrain_type in BLENDED_TYPES or city) \
			or absf(layout.ground.raise_of(id)) > MapElevation.SAME \
			or layout.deathtrap(id):
		return spans
	var sides_open: Array[bool] = [true, true, true, true]
	if city:
		sides_open = open_city_sides(catalogue, overlay, id)
	if not sides_open.has(true):
		return spans
	var rect: Rect2 = layout.rect_of(id)
	var storey: int = layout.storey_of(id)
	var centre: Vector2 = rect.get_center()
	# The side its way up or down is drawn as a ledge on (RoomFacts.climb_side(), R.3) keeps its edge: the face is it.
	var climb: int = RoomFacts.climb_side(layout, id)
	if climb >= 0:
		sides_open[climb] = false
	# A side a face against the land stands on (TerrainFacts.land_side(): FACED) is cut along the wandering line as a
	# merged one is, and the face stands on that line (MapRoomView.face_seam()). Round 7 kept such a side straight
	# (9c58b424): the floor's ruled edge, with slivers of the cliff's shoulder across it, was the worse picture
	# (docs/current/map-knowledge.md, "The relief reading"). "We should eliminate straight lines in the nature."
	for side: int in range(4):
		if not sides_open[side]:
			continue
		var span: Vector2 = RoomFacts.side_span(rect, side)
		var strip: Rect2 = RectIndex.side_strip(rect, side)
		# The cuts along the side: its ends, where a room across starts or stops, where a cell across does.
		var taken: Array[Vector2] = []
		var cuts: Array[float] = [span.x, span.y]
		var cells: Array[Vector3i] = RectIndex.rect_cells(strip, storey)
		for there: Vector3i in cells:
			var edge: float = (float(there.y) if side % 2 == 0 else float(there.x)) - 0.5
			if edge > span.x + MapLayout.RECT_EPSILON and edge < span.y - MapLayout.RECT_EPSILON:
				cuts.append(edge)
			for other: Variant in layout.rooms_at(MapLayout.WORLD, there):
				if str(other) == id:
					continue
				var theirs: Rect2 = layout.rect_of(str(other))
				var shared: Vector2 = RectIndex.overlap_along(rect, theirs, side)
				if not theirs.intersects(strip) or shared.y - shared.x <= MapLayout.RECT_EPSILON:
					continue
				taken.append(shared)
				for at: float in [shared.x, shared.y]:
					if at > span.x + MapLayout.RECT_EPSILON and at < span.y - MapLayout.RECT_EPSILON:
						cuts.append(at)
		cuts.sort()
		var line: float = [rect.position.x, rect.end.y, rect.end.x, rect.position.y][side]
		var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		var open: Array[Vector2] = []
		for k: int in range(cuts.size() - 1):
			if cuts[k + 1] - cuts[k] <= MapLayout.RECT_EPSILON:
				continue
			var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
			if taken.any(func(shared: Vector2) -> bool: return shared.x <= middle and middle <= shared.y):
				continue
			var across: Vector3i = RectIndex.cell_at((Vector2(line, middle) if side % 2 == 0 else Vector2(middle, line)) + normal * MapElevation.PROBE, storey)
			if layout.covered(MapLayout.WORLD, across) or layout.ground.at_cell(across) <= 0.5:
				continue
			if not open.is_empty() and absf(open.back().y - cuts[k]) <= MapLayout.RECT_EPSILON:
				open[open.size() - 1] = Vector2(open.back().x, cuts[k + 1])
			else:
				open.append(Vector2(cuts[k], cuts[k + 1]))
		for stretch: Vector2 in open:
			# In the room's own units along the side, a stretch that reaches a corner running on past it.
			var ends: Array[float] = []
			for at: float in [stretch.x, stretch.y]:
				var local: float = (at - centre.x) / rect.size.x * Grid.SIZE if side % 2 == 1 \
					else -(at - centre.y) / rect.size.y * Grid.SIZE
				if absf(at - span.x) <= MapLayout.RECT_EPSILON or absf(at - span.y) <= MapLayout.RECT_EPSILON:
					local = signf(local) * LAND_PAST
				ends.append(local)
			(spans[side] as Array).append(Vector2(minf(ends[0], ends[1]), maxf(ends[0], ends[1])))
	# A corner the land meets only on the diagonal -- rooms across both sides there, nobody past the corner -- gives way
	# round it (a stretch of no length at the corner of its west or east side): the land reaches round the corner of
	# its texels (world_terrain.gdshader), and the room beside, giving way along its side, left a straight edge
	# against this room's corner for as far as the line reaches.
	# A river's and a marsh's too (FIX.19): its bank reads the stretch as the land does (terrain.gdshader's margin, the
	# distance round the end of a stretch), so its bank runs round the corner from the banks of the rooms beside it. It
	# was dry land only, and a river's water kept a square corner jutting into the land as a notch, the banks of the
	# rivers beside it stopping at it in straight lines.
	for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var x_side: int = 0 if corner.x < 0 else 2
		var y_side: int = 1 if corner.y > 0 else 3
		var z: float = -8.0 * corner.y
		var x: float = 8.0 * corner.x
		# A street's corner only between two open sides.
		if not (sides_open[x_side] and sides_open[y_side]):
			continue
		if (spans[x_side] as Array).any(func(s: Vector2) -> bool: return s.x <= z and z <= s.y) \
				or (spans[y_side] as Array).any(func(s: Vector2) -> bool: return s.x <= x and x <= s.y):
			continue
		var point: Vector2 = Vector2(rect.end.x if corner.x > 0 else rect.position.x, rect.end.y if corner.y > 0 else rect.position.y)
		var beyond: Vector2 = point + Vector2(corner) * MapElevation.PROBE
		var there: Vector3i = RectIndex.cell_at(beyond, storey)
		if not MapElevation.rooms_holding(layout, MapLayout.WORLD, storey, beyond).is_empty() \
				or layout.covered(MapLayout.WORLD, there) or layout.ground.at_cell(there) <= 0.5:
			continue
		# Only where no land lies across either side at the corner -- a room there, or a space's footprint, or no land at
		# all: a side with the land across it at the corner has its stretch already. Where a footprint of rooms smaller
		# than a cell stood across the one side, the corner kept its edge while the room beside it, the land across its
		# own side, drew its bank from the land's line: the banks met across the river in a straight line (the Nan Duin,
		# 266 and 267).
		var across_x: bool = not open_land(layout, storey, point + Vector2(corner.x, -corner.y) * MapElevation.PROBE)
		var across_y: bool = not open_land(layout, storey, point + Vector2(-corner.x, corner.y) * MapElevation.PROBE)
		if across_x and across_y:
			(spans[x_side] as Array).append(Vector2(z, z))
	return spans

# --- The cliff between two rooms (docs/relief/cliff-second-route.md) -------------------------------------------------
# (The cliff between two rooms of one cell, round 9 and 10 -- cliff_side(), cliff_sides(), cliff_spans(), cut_stretch(),
# foot_stretch(), cliff_end(), mass_corners(), cliff_room() -- is gone: the world stands on the grid since the height
# field's step 2b (2298274c1, 2026-10-17), whose MapElevation.across() answers {} for every room of the world's storey 0
# while cliff_room() demanded exactly that storey, so they answered 0 for every side. Whether a side is a cliff is
# CliffSide's to say, the one classification of an edge (ARCH.15). RoomFaces.cliff_facts() keeps the zeros the callers read.)

## How a cliff ENDS at one end of its side (round 10, "corners and ends"): what the rock does there, so
## that no plumb rib stands where the rock itself can go on.
##   - END_JOINT: the room next along the line is the upper room of a cliff on the same line: the row runs on.
##   - END_HIP: the upper room has a cliff on its next side too (a convex corner of the upper floor): the two cliffs
##     turn the corner in one rounded mass (MapRoomView.build_corner_masses()), which stands on the corner of the cell
##     on the diagonal.
##   - END_HOLLOW: the lower room lies under a cliff on its next side too (a concave corner): the two cliffs' feet run
##     on and cross on its floor.
##   - END_LAND: past the corner, on the lower side, lies the land of an empty cell: the rock runs on into that cell
##     and dies into the land (a tail).
##   - END_MEETS: past the corner the land lies on the upper side and a room on the lower, which has its own face
##     against that land along the same line: the rock runs on into that face's.
##   - END_CLOSED: anything else -- a slab, a wall, a ledge, water, a room at another height with no face --: the
##     cliff closes to the cell's corner on a rib, as before.
const END_CLOSED: int = 0
const END_JOINT: int = 1
const END_HIP: int = 2
const END_HOLLOW: int = 3
const END_LAND: int = 4
const END_MEETS: int = 5

## Whether a cell of the world's level 0 is open land the land draws: no room, no space's footprint, not covered, land.
static func open_cell(layout: MapLayout, cell: Vector3i) -> bool:
	return layout.rooms_at(MapLayout.WORLD, cell).is_empty() and not layout.covered(MapLayout.WORLD, cell) \
		and is_nan(layout.footprint_level(cell)) and layout.ground.at_cell(cell) > 0.5

## A cell's four corners in a room's own units (x east, y south), as the cliff corner masses listed them (cliff_clear()).
const CORNER_POINTS: Array[Vector2] = [Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)]

## The cells on a room's four diagonals, as the cliff corner masses listed their corners: north-west, north-east, south-east,
## south-west (x east, y north).
const CORNER_WAYS: Array[Vector3i] = [Vector3i(-1, 1, 0), Vector3i(1, 1, 0), Vector3i(1, -1, 0), Vector3i(-1, -1, 0)]

## Whether a thing `radius` wide may stand at `local` of a room (x east, y south, from its middle; `world` the same
## point on the map) for the room's cliffs -- `sides` and `spans` as RoomFaces.cliff_facts() gives them --: not where its
## floor is cut back along a cliff (the upper room: nothing is drawn there but the cliff's rock), nor under a cliff's
## foot on its floor (the lower room), nor within CLIFF_KEEP of either. The cut is read at the point, as the floor's
## shader cuts it; the foot at the point of the cell's line it lies out from, as the cliff's mesh stands
## (MapRoomView.cliff_toe()).
static func cliff_clear(sides: Vector4, spans: Array, local: Vector2, world: Vector2, radius: float, corners: Vector4 = Vector4.ZERO) -> bool:
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	# A cliff's rounded corner on a corner of the cell (RoomFaces.cliff_facts()[2]): as far out as a toe may stand.
	if corners != Vector4.ZERO:
		for corner: int in range(4):
			if corners[corner] > 0.5 and local.distance_to(CORNER_POINTS[corner]) < TerrainFacts.CLIFF_TOE.y + radius + CLIFF_KEEP:
				return false
	for side: int in range(4):
		if sides[side] == 0.0 or (spans[side] as Array).is_empty():
			continue
		var stretch: Vector2 = spans[side][0]
		var along: float = local.y if side % 2 == 0 else local.x
		var away: float = Vector2(from_side[side], maxf(maxf(stretch.x - along, along - stretch.y), 0.0)).length()
		var inside: float = minf(along - stretch.x, stretch.y - along)
		var reach: float = TerrainFacts.cut_reach(world, inside)
		if sides[side] < 0.0:
			var on_line: Vector2 = world + Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y) * from_side[side]
			reach = TerrainFacts.toe_reach(on_line, inside)
		if away < reach + radius + CLIFF_KEEP:
			return false
	return true

## How far from a cliff's cut and from its toe things keep (cliff_clear()).
const CLIFF_KEEP: float = 0.4

## How far before a corner a cliff's stretch ends where nothing is cut past it (the cliff stretches, gone): the most the land's
## line reaches, which the cliff's own comes down to at a stretch's end (TerrainFacts.cut_reach()), so that the cut,
## rounding the stretch's end, comes out on the cell's line at the corner at the latest.
const CLIFF_SHORT: float = TerrainFacts.EDGE_WANDER

## Whether one of a side's stretches (land_spans()) lies across the point `at` along it.
static func span_covers(stretches: Array, at: float) -> bool:
	for stretch: Vector2 in stretches:
		if stretch.y - stretch.x > 0.001 and stretch.x <= at and at <= stretch.y:
			return true
	return false

## What cuts a room's floor (terrain.gdshader's discards): eight lists of stretches, the land's along its four sides
## (land_spans()) and then the cliff's along the sides it is the UPPER room of (none: see the note above, the cliff
## lists are empty); floor_gap() reads them. `standing` as land_spans() takes it.
static func floor_spans(catalogue: MapCatalogue, overlay: MapOverlay, id: String, standing: bool) -> Array:
	var spans: Array = land_spans(catalogue, id, ground_type(catalogue, id), standing, overlay).duplicate()
	for _side: int in range(4):
		spans.append([])
	return spans

## How far inside its floor's edge a point of a room lies (under 0: the floor is cut away there), as terrain.gdshader
## cuts it: `spans` its floor_spans() (or its land_spans() alone), `local` the point from the room's middle (x east, y
## south), `world` the same point on the map (east, and south in the map's own units), which the wandering lines are
## read off. The land's stretches by the land's line (TerrainFacts.edge_reach()), a cliff's by the cliff's
## (TerrainFacts.cut_reach()); each from its side and round the end of the stretch. INF with nothing across any side.
static func floor_gap(spans: Array, local: Vector2, world: Vector2) -> float:
	var nearest: float = INF
	if spans.size() < 4:
		return nearest
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	var to_land: float = INF
	for side: int in range(4):
		var along: float = local.y if side % 2 == 0 else local.x
		for stretch: Vector2 in spans[side]:
			var past: float = maxf(maxf(stretch.x - along, along - stretch.y), 0.0)
			to_land = minf(to_land, Vector2(from_side[side], past).length())
	if to_land < TerrainFacts.EDGE_WANDER:
		nearest = to_land - TerrainFacts.edge_reach(world)
	elif to_land < INF:
		nearest = to_land - TerrainFacts.EDGE_WANDER
	for side: int in range(4, mini(8, spans.size())):
		var along: float = local.y if side % 2 == 0 else local.x
		for stretch: Vector2 in spans[side]:
			var past: float = maxf(maxf(stretch.x - along, along - stretch.y), 0.0)
			var away: float = Vector2(from_side[side - 4], past).length()
			if away < TerrainFacts.CLIFF_WANDER:
				nearest = minf(nearest, away - TerrainFacts.cut_reach(world, minf(along - stretch.x, stretch.y - along)))
			else:
				nearest = minf(nearest, away - TerrainFacts.CLIFF_WANDER)
	return nearest

## Which sides of a street -- a room of CITY under the open sky, not indoors (land_spans()) -- may give way to the
## land: those MapPresentation.boundary() builds nothing along (kind "none": no wall, fence, hedge, rock, or a building's
## doorless wall). A room indoors, roofed or under the rock is not a street and keeps every side.
static func open_city_sides(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Array[bool]:
	var open: Array[bool] = [false, false, false, false]
	if MapPresentation.is_indoor(catalogue, overlay, id) or RoomSky.look_sky_of(catalogue, overlay, id) != RoomSky.OPEN:
		return open
	for side: int in range(4):
		open[side] = str(MapPresentation.boundary(catalogue, overlay, id, side).get("kind", "none")) == "none"
	return open

## Whether a street's ground and the ground of the cell `east` and `south` of room `id` (each -1, 0 or 1, as
## cell_grounds() lays the nine) may run into each other (landing L3b): nothing built along the sides between them --
## MapPresentation.boundary()'s kind "none", no wall, fence, hedge or rock -- asked of both rooms, along the room's sides
## towards the cell and the other's towards the room (both of each for a cell on the diagonal). The same answer from
## both rooms, so their nine grounds agree. `across`, where given, is the room across (join()'s owner()), else
## cell_room()'s.
static func paving_open(catalogue: MapCatalogue, overlay: MapOverlay, id: String, east: int, south: int, across: Variant = null) -> bool:
	var sides: Array[int] = []
	if east != 0:
		sides.append(0 if east < 0 else 2)
	if south != 0:
		sides.append(3 if south > 0 else 1)
	for side: int in sides:
		if str(MapPresentation.boundary(catalogue, overlay, id, side).get("kind", "none")) != "none":
			return false
	# The room across asked too: a side's boundary is mostly the same from both rooms, but not always (a miniature's
	# room closes a side its way leaves the space by, a doorless wall is the built room's).
	var other: String = str(across) if across != null else cell_room(catalogue.layout, id, east, south)
	if not other.is_empty() and other != id:
		for side: int in sides:
			if str(MapPresentation.boundary(catalogue, overlay, other, (side + 2) % 4).get("kind", "none")) != "none":
				return false
	return true

## Whether the land between the rooms lies at a point of the world's level `storey` (land_spans()): no room holds it, no
## space's footprint covers its cell, and the cell has land.
static func open_land(layout: MapLayout, storey: int, at: Vector2) -> bool:
	if not MapElevation.rooms_holding(layout, MapLayout.WORLD, storey, at).is_empty():
		return false
	var cell: Vector3i = RectIndex.cell_at(at, storey)
	return not layout.covered(MapLayout.WORLD, cell) and layout.ground.at_cell(cell) > 0.5

## How far past a room's corner a stretch of its side the land lies across runs on (land_spans()), in its units:
## past the floor's skirt and round the corner.
const LAND_PAST: float = 100.0

# --- The grounds round a room, for the colour warp (from MapTerrain) ------------------------------------------------

## The grounds of a room and of the eight cells round it, for blending one ground into the next where
## they meet (terrain.gdshader, land_blend()): nine colours, row by row from the north-west with the
## room itself fifth, each a ground's colour and, in its alpha, the ground shader's terrain_type plus
## one -- and for shallows a fifth of its marsh share (marshiness()) on top -- or 0 for a cell whose
## ground is not blended: no room there, a room of paving, one under a roof or rock, or a deathtrap,
## which is not drawn. Empty where the room's own ground is not blended, or where nothing round it
## changes it: every ground the same as its own, or, for a room of land, what differs only water.
##
## Every room's ground was one colour to its edge, so where a wood met a field the line between them was
## the straight side of the rooms, and from above a forest was a pattern of squares. The shader warps
## the grid with noise read at the map position and blends the cells round the nearest corner, so the
## rooms either side of a side, or round a corner, draw the same wandering line; which is why a cell's
## ground here is the one that room lays, and whether it takes part is the cell's alone, not the pair's.
## A marsh and a river took no part until the Rushock Bog (2397), where the bog's rooms, the Water's and
## the fields beside them were squares that did not fit: "square pieces that do not fit together.
## straight borders, colours that do not match."
static func cell_grounds(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedColorArray:
	if not BuildClock.on:
		return _cell_grounds_body(catalogue, overlay, id)
	var clock_at: int = BuildClock.enter()
	var result: PackedColorArray = _cell_grounds_body(catalogue, overlay, id)
	BuildClock.leave(&"GroundEdges.cell_grounds", clock_at)
	return result

static func _cell_grounds_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedColorArray:
	var own: Array = blend_ground(catalogue, overlay, id)
	if own.is_empty():
		return PackedColorArray()
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	# Water round a room of land changes nothing in it; round shallows it soaks the marsh, and round a
	# river it is the rest of the river.
	var wet: bool = int(own[0]) in WATER_TYPES or int(own[0]) == TYPES["SHALLOW"]
	var cells := PackedColorArray()
	var other_ground: bool = false
	var on_grid: bool = world_grid(layout, id)
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			var ground: Array = own
			var same: bool = east == 0 and south == 0
			if (east != 0 or south != 0) and on_grid:
				# The world's cell there, for a room not of whole cells (world_grid()): the room over its middle.
				var there: Vector3i = layout.cell_of(id) + Vector3i(east, -south, 0)
				var other: String = ground_room(layout, frame, there)
				same = other == id
				ground = (foot_across(catalogue, overlay, id, there) if frame == MapLayout.WORLD else []) if other.is_empty() \
					else own if other == id else blend_ground(catalogue, overlay, other)
			elif east != 0 or south != 0:
				var other: String = cell_room(layout, id, east, south)
				# A cell of no room: a footprint's that the room meets as one ground (landing L2).
				ground = (foot_across(catalogue, overlay, id, layout.around_cell(id, east, -south)) if frame == MapLayout.WORLD else []) \
					if other.is_empty() else blend_ground(catalogue, overlay, other)
			# A street meets the ground beside it only across a side nothing is built along (paving_open()).
			if not ground.is_empty() and not same and (int(own[0]) in STREET_KINDS or int(ground[0]) in STREET_KINDS) \
					and not paving_open(catalogue, overlay, id, east, south):
				ground = []
			if ground.is_empty():
				cells.append(Color(0.0, 0.0, 0.0, 0.0))
				continue
			var colour: Color = ground[1]
			var kind: int = int(ground[0])
			cells.append(Color(colour.r, colour.g, colour.b, float(kind + 1) + float(ground[2]) * 0.4))
			if kind in WATER_TYPES and not wet:
				continue
			if kind != int(own[0]) or not colour.is_equal_approx(own[1] as Color) or not is_equal_approx(float(ground[2]), float(own[2])):
				other_ground = true
	# A room that blends by rectangle (ground_rects()) may meet another ground inside its own cell or the next.
	if not other_ground and rect_grid(layout, id):
		var grounds: PackedColorArray = (ground_rects(catalogue, overlay, id).get("grounds", PackedColorArray()) as PackedColorArray)
		for k: int in range(1, grounds.size()):
			var kind: int = int(grounds[k].a + 0.5) - 1
			if (not kind in WATER_TYPES or wet) and not grounds[k].is_equal_approx(grounds[0]):
				other_ground = true
	return cells if other_ground else PackedColorArray()

## The rooms of a cell that stand on its ground: a perch laid over its foot (a space's `layout` "over", cb1cf1b9d,
## 2026-10-09: the perch on its foot's spot a storey up, MapLayout.storey_in_space() 1) shares the foot's cell and lays
## no ground there, which is its foot's. Left out where a room of the ground is there too: Small Flet (21922) up its
## tree, first in its cell, gave the Celebrant (21449) a bank of the flet's deck colour where Landing in the Forest
## (119475), its foot, lays the forest floor (FIX.178).
static func on_ground(layout: MapLayout, there: Array) -> Array:
	if there.size() < 2:
		return there
	var kept: Array = there.filter(func(room: Variant) -> bool: return layout.storey_in_space(str(room)) == 0)
	return kept if not kept.is_empty() else there

## The room whose ground a room's nine grounds have in the cell `east` and `south` of it, each -1, 0 or 1 (cell_grounds(), for
## a room not blended on the world's cells): beyond the room's whole rectangle, for a room a hand drew over several cells
## (MapLayout.around_cell()), the cell's own ground, which under a bridge is the river's (MapLayout.facing_in()). The
## deck's, a road's taken for grass, drew a bank across the river beside it, under the deck. "" for none.
static func cell_room(layout: MapLayout, id: String, east: int, south: int) -> String:
	var there: Array = on_ground(layout, layout.rooms_at(layout.frame_of(id), layout.around_cell(id, east, -south)))
	var other: String = LayoutLand.facing_in(layout, "", there)
	# A W-river path's free cell (LayoutLand.river_cell()): the river's channel, its water room's ground.
	if other.is_empty() and layout.paths_drawn:
		return LayoutLand.river_cell(layout, layout.around_cell(id, east, -south))
	# A room of dry land under a bridge, drawn as shallows (ground_type()), is ground only to the water on its
	# course, which runs on through it: a room meeting the deck there stands over it at a face, and its bank
	# took the shallows' pools round the deck's ends at the Old Sturdy Bridge.
	if not other.is_empty() and not layout.water(other) and not LayoutLand.under_bridge(layout, other).is_empty() \
			and LayoutLand.facing_in(layout, id, there) != other:
		return ""
	return other

## The most rooms a room's ground blends with by rectangle (ground_rects()), itself the first.
const GROUND_RECTS: int = 16
## How far round a room the rooms whose grounds it blends with by rectangle are looked for, in cells: past the
## reach of the bent line (terrain.gdshader's ground_warp(), 5.8 units) and the blend's softness.
const GROUND_REACH: float = 0.45

## Whether a room's ground blends with the grounds round it by their rooms' rectangles (ground_rects()) rather
## than by cells: a room not of one whole cell, or with such a room in the nine cells round it (MapElevation.by_cell()),
## and no more than three cells either way. On the world's cells (world_grid()) a cell has one ground, so two rooms
## 0.75 wide of different grounds sharing a cell met at a straight edge, each drawing its own to its side.
static func rect_grid(layout: MapLayout, id: String) -> bool:
	var dims: Vector2 = layout.dims_of(id)
	return dims.x <= 3.001 and dims.y <= 3.001 and not MapElevation.by_cell(layout, id)

## The rooms a room's ground blends with by rectangle (rect_grid()): {"rects": the rectangles, each Vector4(west,
## north, east, south) in world units from the room's middle, x east and y south as terrain.gdshader's point is;
## "grounds": their grounds as cell_grounds() gives them}, the room itself first, then the rooms whose ground
## blends (blend_ground()) within GROUND_REACH of it, nearest first, GROUND_RECTS at most. {} where it does not blend
## so. The shader takes each point's ground from the rectangle its bent point falls in (rect_blend()), the same
## function of the world's point in every room round, so two rooms meet along one wandering line wherever their
## rectangles stand.
static func ground_rects(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	if overlay == null or not rect_grid(layout, id):
		return {}
	var own: Array = blend_ground(catalogue, overlay, id)
	if own.is_empty():
		return {}
	var frame: StringName = layout.frame_of(id)
	var rect: Rect2 = layout.rect_of(id)
	var centre: Vector2 = rect.get_center()
	var area: Rect2 = rect.grow(GROUND_REACH)
	var found: Array = []
	var seen: Dictionary[String, bool] = {id: true}
	for there: Vector3i in RectIndex.rect_cells(area, layout.storey_of(id)):
		for other: Variant in layout.rooms_at(frame, there):
			var key: String = str(other)
			if seen.has(key):
				continue
			seen[key] = true
			var theirs: Rect2 = layout.rect_of(key)
			if not RectIndex.rects_overlap(theirs, area):
				continue
			var ground: Array = blend_ground(catalogue, overlay, key)
			if ground.is_empty():
				continue
			found.append([theirs.get_center().distance_squared_to(centre), theirs, ground])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	found.push_front([0.0, rect, own])
	var rects: Array[Vector4] = []
	var grounds := PackedColorArray()
	for entry: Array in found.slice(0, GROUND_RECTS):
		var theirs: Rect2 = entry[1]
		var ground: Array = entry[2]
		rects.append(Vector4((theirs.position.x - centre.x) * Grid.SIZE, -(theirs.end.y - centre.y) * Grid.SIZE,
			(theirs.end.x - centre.x) * Grid.SIZE, -(theirs.position.y - centre.y) * Grid.SIZE))
		var colour: Color = ground[1]
		grounds.append(Color(colour.r, colour.g, colour.b, float(int(ground[0]) + 1) + float(ground[2]) * 0.4))
	return {"rects": rects, "grounds": grounds}

## A room's ground for blending, [terrain_type, colour, marsh share], or [] where it keeps its edges: not
## open land or water (BLENDED_TYPES under the open sky), or a deathtrap, which is not drawn. The marsh
## share is a room of shallows' (marshiness()), and 0 for every other ground.
static func blend_ground(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	var kind: int = blend_kind(catalogue, overlay, id)
	if kind < 0:
		return []
	return [kind, ground_colour(catalogue, overlay, id), marshiness(catalogue, id)]

## The kind of a room's ground for blending (blend_ground()'s first), or -1 where it keeps its edges; -1 for no room.
static func blend_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> int:
	if id.is_empty():
		return -1
	var kind: int = ground_type(catalogue, id)
	var street: bool = kind == PAVING and catalogue.field(id, "terrain", "") == "CITY" \
		and not MapPresentation.is_indoor(catalogue, overlay, id)
	if not (kind in BLENDED_TYPES or street) or catalogue.layout.deathtrap(id) \
			or RoomSky.look_sky_of(catalogue, overlay, id) != RoomSky.OPEN:
		return -1
	return street_kind(catalogue, overlay, id) if street else kind

## The kind a street blends as (STREET_KINDS): bare earth or sand where MaterialRule.street_floor() lays it so, else its
## paving (cobbles and broken paving are paving). Read from the overlay's data, as GroundModel.room_ground() does, not
## through resolve(): this runs on the build's threads.
static func street_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> int:
	if overlay == null:
		return PAVING
	var areas: Variant = overlay.areas()
	var rooms: Variant = overlay.rooms()
	var own: Variant = (rooms as Dictionary).get(id) if rooms is Dictionary else null
	var area: Variant = (areas as Dictionary).get(catalogue.field(id, "area", "")) if areas is Dictionary else null
	match MaterialRule.street_floor(catalogue.field(id, "terrain", ""), area, own, PlacePeople.said_culture(catalogue, id)):
		"earth":
			return BARE_EARTH
		"sand":
			return BARE_SAND
	return PAVING

## The ground's shader's terrain_type a room's ground is drawn as (TYPES): its terrain's, but a room of dry land placed
## under a bridge on its river's course (MapLayout.place_under_bridges()) is drawn as shallows -- the river runs on
## through it in a stream's channel between its banks, and the river's rooms either side draw that channel on into their
## water (terrain.gdshader's stream_channel()). Beneath the Wooden Bridge (765), "the river narrows here and the stone
## banks provide sturdy footing", was drawn as its field: the Nan Duin closed in round banks either side of the Old
## Sturdy Bridge, with grass under the deck.
static func ground_type(catalogue: MapCatalogue, id: String) -> int:
	var kind: int = int(TYPES.get(PlaceFloor.terrain_of(catalogue, id), 0))
	if kind in LAND_TYPES and not LayoutLand.under_bridge(catalogue.layout, id).is_empty():
		return TYPES["SHALLOW"]
	return kind

## The colour a room lays its ground in: its overlay's, else its terrain's (GroundModel.COLOURS, the room view's). A room
## drawn as shallows that is not (ground_type()) takes the shallows' colour, unless a region or a hand gave it one of its
## own: in its field's, turned as a marsh's is, Beneath the Wooden Bridge was a yellow patch round the deck.
static func ground_colour(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Color:
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	var colour := Color(str(overlay.resolve(catalogue, id).get("ground_color", GroundModel.COLOURS.get(terrain, GroundModel.COLOUR_NONE))))
	if terrain != "SHALLOW" and ground_type(catalogue, id) == TYPES["SHALLOW"]:
		var terrains: Dictionary = overlay.terrains()
		var own: Dictionary = terrains.get(terrain, {})
		if colour.is_equal_approx(Color(str(own.get("ground_color", GroundModel.COLOURS.get(terrain, GroundModel.COLOUR_NONE))))):
			var shallows: Dictionary = terrains.get("SHALLOW", {})
			colour = Color(str(shallows.get("ground_color", GroundModel.COLOURS.get("SHALLOW", GroundModel.COLOUR_NONE))))
	return colour

# Words that make a room of water alone -- no water or shallows across any side -- a pond rather than a creek's run
# (MapTerrain.pool_shape()), in its name first.
# (the list: data/vocab/room_words.json, "ground_edges.POND_WORDS")

## STREAM_WORDS and POND_WORDS compiled (MapTerrain.pool_shape()).
static func stream_words() -> RegEx:
	return WordLists.rx("ground_edges.STREAM_WORDS")

static func pond_words() -> RegEx:
	return WordLists.rx("ground_edges.POND_WORDS")

## What marshiness() answers for a room of shallows the bake has no value for (a room outside its grid, or no heights.json): a stream.
const MARSH_UNBAKED: float = 0.2

## How much of a room of shallows is marsh rather than a stream, 0 to 1, for the ground's shader: the bake's value (heights.json
## `marshiness`, bake/marsh.py marshiness(): the words of its name, then its description, and where neither says, the shallows
## round it), the one marsh rule. 0 for every other terrain.
static func marshiness(catalogue: MapCatalogue, id: String) -> float:
	if catalogue.field(id, "terrain", "") != "SHALLOW":
		return 0.0
	if not BakeFolder.story_on():
		return MARSH_UNBAKED
	var story: Variant = BakeFolder.heights_of()
	if story is Dictionary:
		var baked: Variant = (story as Dictionary).get("marshiness")
		if baked is Dictionary and (baked as Dictionary).has(id):
			return float((baked as Dictionary)[id])
	return MARSH_UNBAKED

## Whether a room's ground blends on the world's own cells rather than on its rectangle (cell_grounds(),
## terrain.gdshader's world_grid): a room not of whole cells and no more than two cells either way, which stands
## within its cell and the eight round it. Two rooms 0.75 wide share a cell; blending each on its own rectangle,
## they drew the ground across them (a wood north of one and not of the other) along different lines, which met
## at the rooms' edge in a straight cut.
static func world_grid(layout: MapLayout, id: String) -> bool:
	var dims: Vector2 = layout.dims_of(id)
	return not MapElevation.whole_cells(layout, id) and dims.x <= 2.0 + 0.001 and dims.y <= 2.0 + 0.001

## The room whose ground a cell of a frame is, for blending on the world's cells (world_grid()): the one whose
## rectangle holds the cell's middle, else the first there, and of a river and the bridge over it the river
## (MapLayout.facing_in()); "" for none.
static func ground_room(layout: MapLayout, frame: StringName, cell: Vector3i) -> String:
	var own: String = LayoutLand.facing_in(layout, "", on_ground(layout, layout.rooms_at(frame, cell)))
	var over: String = RectIndex.pick_room(layout, Vector2(cell.x, cell.y), frame, cell.z, own)
	return over if not over.is_empty() else own

# --- A portal's footprint and the land round it (from LocalSpaceRoot and GroundDiscovery) ---------------------------

## Whether a hand cuts the land away under the space's footprint (its `footing` "cut", OverlaySchema.FOOTINGS): its model is its
## ground there, a sunken place with its own floor -- Rivendell's valley and its river (FIX.308) -- which the land, owned by the
## bake or blended round it and sunk only a few units, would show through. A hard hole (the mask's 255, discarded), no blend.
## A "draped" model keeps the land under it: it lies on the land (Fornost's Old Castle on its hill).
static func cuts_land(layout: MapLayout, space: StringName) -> bool:
	return str(layout.space(space).get("footing", "")) == "cut"

## The footprints of the world's frame whose land is cut away (cuts_land()), in cells, y north, near `cell` (within a cell of it):
## what the dressing of the rooms round them keeps off (TerrainDressing.lay_groups()). Found once a layout (a meta on it; a layout
## laid out again is a new one), a handful of places.
const CUT_FEET_META: StringName = &"cut_feet"
static func cut_feet_near(layout: MapLayout, cell: Vector3i) -> Array[Rect2]:
	var near: Array[Rect2] = []
	if not layout.has_meta(CUT_FEET_META):
		var feet: Array[Rect2] = []
		for space: StringName in SpaceNesting.space_ids(layout):
			if cuts_land(layout, space) and StringName(str(layout.space(space).get("parent", MapLayout.WORLD))) == MapLayout.WORLD:
				feet.append(footprint_rect(layout, space))
		layout.set_meta(CUT_FEET_META, feet)
	var around := Rect2(cell.x - 1.5, cell.y - 1.5, 3.0, 3.0)
	for foot: Rect2 in layout.get_meta(CUT_FEET_META) as Array[Rect2]:
		if foot.size != Vector2.ZERO and around.intersects(foot):
			near.append(foot)
	return near

## Whether the ground of a space's footprint meets the world's land along a wandering line (LocalSpaceRoot
## .build_ground(), and the land's mask, WorldTerrain.build_mask_base()): a portal's, in the world with its land, beside
## its anchor room rather than inside it, on a footprint of its own rather than its rooms' cells. Its ground was flat
## squares with straight edges and a step of height against the land (the Angmar barrow off the Strange-looking Hill):
## "grounds blend along wandering lines, never straight cell edges". A miniature's ground stays as it is
## (stands_on_land()), and so does an instance's, which has no land of the world round it.
static func blends_with_land(layout: MapLayout, space: StringName) -> bool:
	var record: Dictionary = layout.space(space)
	return layout.has_land() and not record.is_empty() and str(record.get("display", "")) != "miniature" and not cuts_land(layout, space) \
		and not bool(record.get("inside", true)) and not record.has("cells") \
		and StringName(str(record.get("parent", MapLayout.WORLD))) == MapLayout.WORLD

## The sides -- west, north, east, south -- of a cell of a footprint that blends (blends_with_land()) the land lies
## across, as the terrain shader's land_sides: the cell across is no footprint's with a hole in the land (a miniature
## standing on the land has none, stands_on_land()), and at the side's middle and a quarter from either end no room
## of the world holds the ground and there is land (open_land()'s test). A side a room or another footprint lies
## across keeps its straight edge, as a room's does against a room.
static func land_sides_of(layout: MapLayout, cell: Vector3i, claimed: Dictionary) -> Vector4:
	var sides := Vector4.ZERO
	for side: int in range(4):
		var offset: Vector3i = Grid.OFFSETS[side]
		var owner: Variant = claimed.get(cell + offset)
		if owner != null and lays_ground(layout, StringName(str(owner)), cell + offset):
			continue
		var normal := Vector2(offset.x, offset.y)
		var along := Vector2(absf(normal.y), absf(normal.x))
		var open: bool = true
		for share: float in [-0.25, 0.0, 0.25]:
			var at: Vector2 = Vector2(cell.x, cell.y) + normal * (0.5 + MapElevation.PROBE) + along * share
			if not MapElevation.rooms_holding(layout, MapLayout.WORLD, cell.z, at).is_empty() \
					or layout.ground.at_cell(RectIndex.cell_at(at, cell.z)) <= 0.5:
				open = false
				break
		if open:
			sides[side] = 1.0
	return sides

## The radius, in room units, a footprint's ground and the land round it round a corner of it off by, where the land
## lies across both its sides: a texel of the land's mask (16 / WorldTerrain.MASK_TEXELS), inside which the land
## draws the same curve (world_terrain.gdshader), and the terrain shader's land_round.
const LAND_ROUND: float = 8.0

## How far in from the land a point of a cell of footprint lies, in room units, `local` from the cell's middle (x
## east, y south): from the nearest side the land lies across, or round a corner between two such sides, rounded by
## LAND_ROUND. terrain.gdshader's to_land is the same, the land's line (edge_reach()) aside.
static func from_land(sides: Vector4, local: Vector2) -> float:
	var from_side := Vector4(local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y)
	var nearest: float = INF
	for side: int in range(4):
		if sides[side] > 0.5:
			nearest = minf(nearest, from_side[side])
	for corner: Vector2i in [Vector2i(0, 1), Vector2i(2, 1), Vector2i(2, 3), Vector2i(0, 3)]:
		# Only inside the corner's square: past it the sides' own distances hold.
		if sides[corner.x] > 0.5 and sides[corner.y] > 0.5 and from_side[corner.x] < LAND_ROUND and from_side[corner.y] < LAND_ROUND:
			var inside: Vector2 = Vector2.ONE * LAND_ROUND - Vector2(from_side[corner.x], from_side[corner.y])
			nearest = minf(nearest, LAND_ROUND - inside.length())
	return nearest

## Whether a miniature stands on the world's land with no ground of its own (LocalSpaceRoot.build_ground()): drawn in
## the world, the land running on over the part of its footprint no room of it covers (WorldTerrain.build_mask_base()).
## Not a miniature with a storey under its entrance's, nor one with a space nested in it that has one: a cellar is seen
## from over it through the footprint with the body in it (LocalSpaceRoot.follow(), open_ground()), and the land does
## not open.
## Whether the land is the ground of a portal's footprint in the world (one ground, review 2026-10-18 E-8551): the bake owns
## its cells (tools/surface_bake.py owned_cells() marks every portal's footprint), so the land draws there at its heights and
## nothing else does -- no hole in the land's mask, no footprint ground of the space's own (LocalSpaceRoot.build_ground()), no
## FOOT across a room's side. Its own ground over a cliff stood as a dark sheet hanging down the face from the ledge's top to
## the gorge below High Ledge (8551, cave:mume:8635837 and the Troll Cave): two grounds over one cell. `cells` the cells to
## ask about (empty: the footprint's own claimed cells); a miniature's footprint is its terrace's, not asked here.
static func land_owns_foot(layout: MapLayout, space: StringName, cells: Array) -> bool:
	if layout.ground == null or not layout.ground.owns_any() or layout.miniature_space(space) \
			or layout.space(space).get("parent", MapLayout.WORLD) != MapLayout.WORLD or cuts_land(layout, space):
		return false
	if SpaceNesting.house_apart(layout, space): return true   # the land's as it was (FEAT.271): cut, it sank 6 round the model, bare
	var asked: Array = cells.duplicate()
	if asked.is_empty():
		var claimed: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
		for cell: Variant in claimed:
			if StringName(str(claimed[cell])) == space:
				asked.append(cell)
	if asked.is_empty(): return false
	for cell: Vector3i in asked:
		if cell.z != 0 or not layout.ground.owns(Vector2i(cell.x, cell.y)):
			return false
	return true

## Whether a space lays a ground of its own in a cell its footprint claims (FIX.662): not a miniature standing on the land
## (stands_on_land()), and a miniature only in the cells its rooms take on any storey (LayoutLand.ground_cells()), the rest of
## its box being the world's land, as the land's cut (GroundDiscovery.spaces_index()) and its plate (LocalSpaceRoot.build_ground())
## take it.
static func lays_ground(layout: MapLayout, space: StringName, cell: Vector3i) -> bool:
	if stands_on_land(layout, space):
		return false
	return not LayoutLand.ground_cells(layout, space, [cell]).is_empty()

static func stands_on_land(layout: MapLayout, space: StringName) -> bool:
	# The rule lives in the map's layer, where the land under these miniatures is laid level (LayoutLand.settled_heights()).
	# A model a hand lays on the land (`footing` draped: Fornost's Old Castle on its granite hill) has no hole under it either:
	# the hill is the land's.
	return LayoutLand.miniature_on_land(layout, space) or str(layout.space(space).get("footing", "")) == "draped"

## Whether a miniature that does not stand on the land (stands_on_land(): a cellar under its entrance) lies under it: the
## land drawn over any of its claimed `cells` (on a grid a quarter of a cell apart) stands more than a storey over its
## entrance's floor. The land is then not cut over its footprint (GroundDiscovery.spaces_index()): cut, it opened the
## surface there into a hole with the miniature and its rock far down in it (the Troll Cave 8564 under High Ledge 8604,
## 2026-10-18: "It appears miniatures like this break things"). It lies in the hill, as a cave does.
static func under_land(layout: MapLayout, space: StringName, cells: Array) -> bool:
	if not layout.miniature_space(space) or layout.ground == null or not layout.ground.has_land():
		return false
	var entrance: int = int(layout.space(space).get("front_level", 0))
	var floor_y: float = (layout.frame_transform(space) * Vector3(0.0, RectIndex.units(Vector3i(0, 0, entrance)).y, 0.0)).y
	for cell: Vector3i in cells:
		for j: int in range(5):
			for i: int in range(5):
				var land: float = layout.ground.land_at_point((cell.x - 0.5 + i * 0.25) * Grid.SIZE, -(cell.y - 0.5 + j * 0.25) * Grid.SIZE)
				if land - TerrainFacts.LAND_UNDER - floor_y > Grid.LEVEL_HEIGHT:
					return true
	return false

## What a space's footprint is laid with (LocalSpaceRoot.build_ground()): the terrain its entry names (`ground`), else
## that of `outside`, the room outside the way in it stands at (its main way's, MapLayout.front_way()). Hobbiton is entered from its bridge, which is paved, and the gaps between its
## rooms were paved with it: "ground": "FIELD" lays them with grass, as the land between rooms is.
static func ground_terrain(catalogue: MapCatalogue, record: Dictionary, outside: String) -> String:
	if stated_ground(record):
		return str((record["entry"] as Dictionary)["ground"])
	return catalogue.field(outside, "terrain", "FIELD")

static func stated_ground(record: Dictionary) -> bool:
	return not str((record.get("entry", {}) as Dictionary).get("ground", "")).is_empty()

## A space's footprint as a rectangle of the frame it stands in, in cells, y north: its front Portal's `at` and `size`
## as place() fitted them (LayoutPlacement.put_fit(); MapLayout.place(), which claims the cells this overlaps).
static func footprint_rect(layout: MapLayout, space: StringName) -> Rect2:
	return LayoutLand.footprint_of(layout, space)

# --- One answer for an edge -------------------------------------------------------------------------------------------

## Who lays the ground of a cell of the world's level (cell.z the storey): [kind, who] -- [FOOT, the space] where a
## space's footprint with a ground of its own claims it (not a miniature standing on the land, whose cells are the
## land's: stands_on_land()), as the land's grounds rank footprints over rooms (GroundRaster.Base.paint()); [ROOM, the
## room] where a room of the world stands there (ground_room()); [OPEN, ""] where the land between the rooms lies; [NONE,
## ""] for none. `memo` (optional) keeps the footprints' claims and stands_on_land() for a pass over many cells.
static func owner(catalogue: MapCatalogue, cell: Vector3i, memo: Dictionary = {}) -> Array:
	var layout: MapLayout = catalogue.layout
	if not memo.has("claimed"):
		memo["claimed"] = SpaceNesting.footprints(layout, MapLayout.WORLD)
		memo["on_land"] = {}
	var claimed: Dictionary = memo["claimed"]
	var space: Variant = claimed.get(cell)
	if space != null and not land_owns_foot(layout, StringName(str(space)), [cell]):
		var key := StringName(str(space))
		var on_land: Dictionary = memo["on_land"]
		if not on_land.has(key):
			on_land[key] = stands_on_land(layout, key)
		if not bool(on_land[key]) and not LayoutLand.ground_cells(layout, key, [cell]).is_empty():
			return [FOOT, key]
	var room: String = ground_room(layout, MapLayout.WORLD, cell)
	if not room.is_empty():
		return [ROOM, room]
	if layout.has_land() and layout.ground.at_cell(cell) > 0.5:
		return [OPEN, ""]
	return [NONE, ""]

## The ground a cell of the world's level has (owner()): {"owner": NONE, ROOM, FOOT or OPEN, "who": the room or the
## space, "kind": the ground's kind where it blends under the open sky (blend_kind() for a room; a footprint that
## blends with the land, blends_with_land(), its ground_terrain()'s, where that is of BLENDED_TYPES), else -1; "level":
## the height its ground lies at -- a room's floor (GroundHeight.room_floor()), a footprint's land (MapLayout.place()'s
## record["land"]) --, NAN for none or the land}.
static func cell_ground(catalogue: MapCatalogue, overlay: MapOverlay, cell: Vector3i, memo: Dictionary = {}) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var here: Array = owner(catalogue, cell, memo)
	var result: Dictionary = {"owner": here[0], "who": here[1], "kind": -1, "level": NAN}
	match int(here[0]):
		ROOM:
			var id: String = str(here[1])
			result["level"] = layout.ground.room_floor(id)
			if absf(layout.ground.raise_of(id)) <= MapElevation.SAME:
				result["kind"] = blend_kind(catalogue, overlay, id)
		FOOT:
			var space := StringName(str(here[1]))
			var record: Dictionary = layout.space(space)
			result["level"] = float(record.get("land", 0.0))
			var kind: int = int(TYPES.get(ground_terrain(catalogue, record, str(layout.front_way(space).get("room", ""))), 0))
			if blends_with_land(layout, space) and kind in BLENDED_TYPES:
				result["kind"] = kind
	return result

## How the ground of a cell of the world's level meets the cell across its side `side` (west, north, east, south):
## STRAIGHT, GROUND or LAND, as the one who lays it draws it (owner()).
##   - A room: LAND where its floor gives way to the land across that stretch (land_spans(), the view's flags read from
##     the map, lies_open()); GROUND where a room across blends with it (blend_kind() both, cell_room()'s rule for who
##     is across, as its nine grounds have it, cell_grounds()); else STRAIGHT -- a footprint across included.
##   - A footprint: LAND where it blends with the land (blends_with_land()) and its cell's side has the land across
##     (land_sides_of()); else STRAIGHT -- a room or another footprint across included.
##   - The land: it lies LAND_UNDER under every plate and draws into a room's or a footprint's texels along its line
##     (GroundRaster.texel_value()), which a plate keeping its edge covers: what shows is the plate's answer, so the
##     land gives that one; LAND against the land; STRAIGHT against nothing.
## `memo` keeps what a pass over many cells looks up once (owner(), the rooms' spans).
static func join(catalogue: MapCatalogue, overlay: MapOverlay, cell: Vector3i, side: int, memo: Dictionary = {}) -> int:
	var here: Array = owner(catalogue, cell, memo)
	var across_cell: Vector3i = cell + Grid.OFFSETS[side]
	var across: Array = owner(catalogue, across_cell, memo)
	match int(here[0]):
		ROOM:
			return room_join(catalogue, overlay, str(here[1]), cell, side, across, memo)
		FOOT:
			return foot_join(catalogue, overlay, StringName(str(here[1])), cell, side, across, memo)
		OPEN:
			match int(across[0]):
				ROOM, FOOT:
					return join(catalogue, overlay, across_cell, (side + 2) % 4, memo)
				OPEN:
					return LAND
	return STRAIGHT

## join() for a room's cell (owner() ROOM).
static func room_join(catalogue: MapCatalogue, overlay: MapOverlay, id: String, cell: Vector3i, side: int, across: Array,
		memo: Dictionary) -> int:
	var layout: MapLayout = catalogue.layout
	# A ledge drawn on the side (RoomFacts.climb_side(), R.3): its face is the edge, from both sides.
	if RoomFacts.climb_side(layout, id) == side:
		return STRAIGHT
	if int(across[0]) == ROOM and str(across[1]) != id and RoomFacts.climb_side(layout, str(across[1])) == (side + 2) % 4:
		return STRAIGHT
	match int(across[0]):
		ROOM:
			var other: String = str(across[1])
			if other == id:
				return GROUND
			# Who is across as the room's nine grounds have it (cell_room()): a room of dry land under a bridge is
			# ground only to the water on its course.
			var there: Array = layout.rooms_at(MapLayout.WORLD, cell + Grid.OFFSETS[side])
			if not other.is_empty() and not layout.water(other) and not LayoutLand.under_bridge(layout, other).is_empty() \
					and LayoutLand.facing_in(layout, id, there) != other:
				return STRAIGHT
			var mine: int = blend_kind(catalogue, overlay, id)
			var theirs: int = blend_kind(catalogue, overlay, other)
			if mine < 0 or theirs < 0:
				return STRAIGHT
			if (mine in STREET_KINDS or theirs in STREET_KINDS) and not paving_open(catalogue, overlay, id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side], other):
				return STRAIGHT
			return GROUND
		FOOT:
			return GROUND if room_meets_foot(catalogue, overlay, id, StringName(str(across[1]))) else STRAIGHT
		OPEN:
			var key: String = "spans|" + id
			if not memo.has(key):
				memo[key] = land_spans(catalogue, id, ground_type(catalogue, id), lies_open(catalogue, overlay, id), overlay)
			var stretches: Array = (memo[key] as Array)[side]
			if stretches.is_empty():
				return STRAIGHT
			# The cell's stretch of the side, in the room's own units along it (land_spans()).
			var rect: Rect2 = layout.rect_of(id)
			var centre: Vector2 = rect.get_center()
			var from: float
			var to: float
			if side % 2 == 1:
				from = (float(cell.x) - 0.5 - centre.x) / rect.size.x * Grid.SIZE
				to = (float(cell.x) + 0.5 - centre.x) / rect.size.x * Grid.SIZE
			else:
				from = -(float(cell.y) + 0.5 - centre.y) / rect.size.y * Grid.SIZE
				to = -(float(cell.y) - 0.5 - centre.y) / rect.size.y * Grid.SIZE
			for stretch: Vector2 in stretches:
				if stretch.y > from + 0.01 and stretch.x < to - 0.01:
					return LAND
			return STRAIGHT
	return STRAIGHT

## join() for a footprint's cell (owner() FOOT): LAND towards the land where it blends with it (land_sides_of()); GROUND
## towards a room it meets (room_meets_foot()), another footprint it meets (feet_meet()) or its own cells; else STRAIGHT.
static func foot_join(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName, cell: Vector3i, side: int, across: Array,
		memo: Dictionary) -> int:
	var layout: MapLayout = catalogue.layout
	match int(across[0]):
		OPEN:
			if not blends_with_land(layout, space):
				return STRAIGHT
			if not memo.has("claimed"):
				memo["claimed"] = SpaceNesting.footprints(layout, MapLayout.WORLD)
			return LAND if land_sides_of(layout, cell, memo["claimed"])[side] > 0.5 else STRAIGHT
		ROOM:
			return GROUND if room_meets_foot(catalogue, overlay, str(across[1]), space) else STRAIGHT
		FOOT:
			var other := StringName(str(across[1]))
			if other == space:
				return GROUND
			return GROUND if feet_meet(catalogue, overlay, space, other) else STRAIGHT
	return STRAIGHT

# --- A footprint's ground meeting the grounds beside it (landing L2) ---------------------------------------------------

## The largest gap between the levels of a room and a footprint, or of two footprints, that still meet as one ground
## (GROUND): their ground eases from one level to the other (LocalSpaceRoot.edge_heights()). A bigger gap keeps its
## face, since heights are chosen for play.
const JOIN_GAP: float = 2.0

## A footprint's ground for blending, as blend_ground() gives a room's -- [terrain_type, colour, 0] --, or [] where it
## keeps its edges: a footprint that does not meet the land along its line (blends_with_land()), or whose ground
## (ground_terrain()) is not of BLENDED_TYPES. Its colour as LocalSpaceRoot.build_ground() lays it: its stated
## ground's terrain's, else the overlay colour or the terrain's of the room outside its main way (MapLayout.front_way()); a space with no main
## way has no outside room, and keeps the terrain's colour.
static func foot_ground(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> Array:
	var layout: MapLayout = catalogue.layout
	var record: Dictionary = layout.space(space)
	if record.is_empty() or not blends_with_land(layout, space):
		return []
	var outside: String = str(layout.front_way(space).get("room", ""))
	var terrain: String = ground_terrain(catalogue, record, outside)
	var kind: int = int(TYPES.get(terrain, 0))
	if not kind in BLENDED_TYPES:
		return []
	var fallback: String = str(GroundModel.COLOURS.get(terrain, GroundModel.COLOUR_NONE))
	var colour := Color(fallback) if stated_ground(record) or overlay == null or outside.is_empty() \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", fallback)))
	return [kind, colour, 0.0]

## Whether a room and a footprint beside it meet as one ground (GROUND): the room's ground blends (blend_kind()), it
## stands on the world's level unraised and is no miniature's room drawn in the world, the footprint's ground blends
## (foot_ground()), and their levels lie within JOIN_GAP. The Angmar barrow stood 1.4 over the Strange-looking Hill
## (7589) behind a straight edge and a step.
static func room_meets_foot(catalogue: MapCatalogue, overlay: MapOverlay, id: String, space: StringName) -> bool:
	return room_foot_gap(catalogue, overlay, id, space) <= JOIN_GAP

## How far a room's floor and the land of a footprint beside it lie apart where both grounds could meet (room_meets_foot()'s
## other conditions hold); INF where they never meet whatever the levels.
static func room_foot_gap(catalogue: MapCatalogue, overlay: MapOverlay, id: String, space: StringName) -> float:
	var layout: MapLayout = catalogue.layout
	if id.is_empty() or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) \
			or absf(layout.ground.raise_of(id)) > MapElevation.SAME or blend_kind(catalogue, overlay, id) < 0:
		return INF
	if foot_ground(catalogue, overlay, space).is_empty():
		return INF
	return absf(layout.ground.room_floor(id) - float(layout.space(space).get("land", 0.0)))

## Whether two footprints beside each other meet as one ground: both blend (foot_ground()), within JOIN_GAP.
static func feet_meet(catalogue: MapCatalogue, overlay: MapOverlay, a: StringName, b: StringName) -> bool:
	if a == b:
		return true
	var layout: MapLayout = catalogue.layout
	if foot_ground(catalogue, overlay, a).is_empty() or foot_ground(catalogue, overlay, b).is_empty():
		return false
	return absf(float(layout.space(a).get("land", 0.0)) - float(layout.space(b).get("land", 0.0))) <= JOIN_GAP

## The ground a room's nine grounds (cell_grounds()) have in a cell of the world with no room in it: the footprint's
## that claims it, where the room meets it (room_meets_foot()); [] for none.
static func foot_across(catalogue: MapCatalogue, overlay: MapOverlay, id: String, cell: Vector3i) -> Array:
	var layout: MapLayout = catalogue.layout
	var space: Variant = SpaceNesting.footprints(layout, MapLayout.WORLD).get(cell)
	if space == null or not lays_ground(layout, StringName(str(space)), cell):
		return []
	if not room_meets_foot(catalogue, overlay, id, StringName(str(space))):
		return []
	return foot_ground(catalogue, overlay, StringName(str(space)))

## The nine grounds of a cell of a footprint, as cell_grounds() gives a room's (terrain.gdshader's cell_grounds, row by
## row from the north-west, the cell itself fifth): its own ground (foot_ground()), its own cells', those of the rooms
## and footprints it meets (room_meets_foot(), feet_meet()), and 0 for the rest -- the land, which it meets along the
## land's line instead (land_sides_of()). Empty where it does not blend or nothing round it differs.
static func foot_cell_grounds(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName, cell: Vector3i,
		memo: Dictionary = {}) -> PackedColorArray:
	var own: Array = foot_ground(catalogue, overlay, space)
	if own.is_empty():
		return PackedColorArray()
	var cells := PackedColorArray()
	var other_ground: bool = false
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			var ground: Array = own
			if east != 0 or south != 0:
				var there: Array = owner(catalogue, cell + Vector3i(east, -south, 0), memo)
				ground = []
				match int(there[0]):
					FOOT:
						if feet_meet(catalogue, overlay, space, StringName(str(there[1]))):
							ground = foot_ground(catalogue, overlay, StringName(str(there[1])))
					ROOM:
						if room_meets_foot(catalogue, overlay, str(there[1]), space):
							ground = blend_ground(catalogue, overlay, str(there[1]))
			if ground.is_empty():
				cells.append(Color(0.0, 0.0, 0.0, 0.0))
				continue
			var colour: Color = ground[1]
			var kind: int = int(ground[0])
			cells.append(Color(colour.r, colour.g, colour.b, float(kind + 1) + float(ground[2]) * 0.4))
			if kind in WATER_TYPES:
				continue
			if kind != int(own[0]) or not colour.is_equal_approx(own[1] as Color) or not is_equal_approx(float(ground[2]), float(own[2])):
				other_ground = true
	return cells if other_ground else PackedColorArray()

## The height a footprint's cell meets the ground across its side `side` at, where it joins it as GROUND (join()), at
## `along` room units from the side's middle (x east on a north or south side, y south on a west or east one): a room's
## -- its floor and its relief there (GroundHeight.room_relief_at()), since a room's heights are the play heights --, or
## between two footprints the mean of their levels. NAN where nothing across joins it so.
static func join_level(catalogue: MapCatalogue, overlay: MapOverlay, cell: Vector3i, side: int, along: float,
		memo: Dictionary = {}) -> float:
	var layout: MapLayout = catalogue.layout
	var here: Array = owner(catalogue, cell, memo)
	if int(here[0]) != FOOT or join(catalogue, overlay, cell, side, memo) != GROUND:
		return NAN
	var across: Array = owner(catalogue, cell + Grid.OFFSETS[side], memo)
	var level: float = float(layout.space(StringName(str(here[1]))).get("land", 0.0))
	match int(across[0]):
		FOOT:
			if StringName(str(across[1])) == StringName(str(here[1])):
				return NAN
			return (level + float(layout.space(StringName(str(across[1]))).get("land", 0.0))) * 0.5
		ROOM:
			return room_side_level(catalogue, str(across[1]), cell, side, along, memo)
	return NAN

## How high the ground of the room `id` lies at a point of the side `side` of the world's cell `cell` it stands across,
## `along` room units from the side's middle as join_level() has it: its floor and its relief there, eased down to the
## land near it (GroundHeight.room_ground_at()), since a room's heights are the play heights. What a footprint's ground
## meets along that side (join_level(); LocalSpaceRoot.across_level() where a lower room stands across a straight side).
static func room_side_level(catalogue: MapCatalogue, id: String, cell: Vector3i, side: int, along: float, memo: Dictionary = {}) -> float:
	var layout: MapLayout = catalogue.layout
	var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	# The point of the side, in cells (y north).
	var point: Vector2 = Vector2(cell.x, cell.y) + normal * 0.5 \
		+ (Vector2(along / Grid.SIZE, 0.0) if side % 2 == 1 else Vector2(0.0, -along / Grid.SIZE))
	var rect: Rect2 = layout.rect_of(id)
	var centre: Vector2 = rect.get_center()
	var local := Vector2((point.x - centre.x) / rect.size.x * Grid.SIZE, -(point.y - centre.y) / rect.size.y * Grid.SIZE)
	var key: String = "relief|" + id
	if not memo.has(key):
		var edge: PackedFloat32Array = TerrainFacts.land_edge(catalogue, id)
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id)
		memo[key] = [TerrainFacts.flat_relief(catalogue, id) if relief.is_empty() and not edge.is_empty() else relief, edge]
	return layout.ground.room_floor(id) + GroundHeight.room_ground_at(memo[key][0], memo[key][1], local)

## The roads a footprint's cells carry, as the land paints them (GroundRaster.Base.add_foot()) and its ground draws them
## (LocalSpaceRoot.build_ground()): for each cell of `cells` with a road, the widths by side (west, north, east, south)
## of the roads of the rooms of `frame` across each side towards it, `roads_of` giving a room's widths by its own sides
## (table_roads(), GroundModel.room_ground()'s third). The land painted a footprint's cells with no roads, and a road
## stopped short at its edge. Pure.
static func foot_roads(layout: MapLayout, cells: Array, roads_of: Callable, frame: StringName = MapLayout.WORLD) -> Dictionary:
	var result: Dictionary = {}
	for cell: Vector3i in cells:
		var widths := Color(0, 0, 0, 0)
		for side: int in range(4):
			for room: Variant in layout.rooms_at(frame, cell + Grid.OFFSETS[side]):
				var theirs: Color = roads_of.call(str(room))
				var width: float = theirs[(side + 2) % 4]
				if not is_nan(width) and width > 0.0:
					widths[side] = width
		if widths != Color(0, 0, 0, 0):
			result[cell] = widths
	return result

## A room's roads by side from a level's table (GroundModel.GroundTable), for foot_roads(): none for a room not in it,
## a row left empty (with Discovery mode on, a room not entered: WorldTerrain.level_rows()), or with a road through a
## secret door, which the footprints beside it leave out whether or not it is found. A table with no rows by id
## (level_rows()'s) is looked up by its ids. With Discovery mode on (`hidden`), a room not in `visited` gives none: the
## load's table has every room's row.
static func table_roads(table: GroundModel.GroundTable, hidden: bool = false, visited: Dictionary = {}) -> Callable:
	var rows: Dictionary = table.rows
	if rows.is_empty():
		rows = {}
		for row: int in range(table.ids.size()):
			rows[table.ids[row]] = row
	return func(id: String) -> Color:
		var row: int = int(rows.get(id, -1))
		if row < 0 or table.secret[row] != 0 or (hidden and not visited.has(id)):
			return Color(0, 0, 0, 0)
		return table.roads[row]

## The same from the overlay's data (GroundModel.room_ground()), where no table is to hand (the footprint's own ground).
static func data_roads(catalogue: MapCatalogue, data: Dictionary) -> Callable:
	return func(id: String) -> Color:
		if not catalogue.rooms.has(id):
			return Color(0, 0, 0, 0)
		var ground: Array = GroundModel.room_ground(catalogue, data, id)
		return Color(0, 0, 0, 0) if bool(ground[3]) else ground[2]
