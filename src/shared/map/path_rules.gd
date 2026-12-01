class_name PathRules
extends RefCounted

# Exits drawn as trodden paths instead of lines (docs/current/ground-and-ways.md, "Trodden paths", package P1: the classifier). Where MMapper drew a
# room a cell or three off the room its way leads to, the land between the two is mostly empty, and a path over it says
# where the way goes better than a line across the map: out of the named side, over the free cells, round the corner of
# an open room, or under a bridge on the river's own water. find_all() works out, once per layout, which exit ends of
# the world are such paths (X, W, K, UNDER: PathRecord), from LayoutPipeline's "paths" stage, after the spaces, the
# rivers under their bridges and the raised rooms, before the ground's input. The result is the layout's
# (MapLayout.paths, path_of()). ExitLines leaves a path's line out behind its `use_paths` flag; the floors, the land and
# the walker (P2 to P4) draw and walk the course.
#
# Static and pure: it reads the layout, the catalogue, the overlay and the land's classes, and writes nothing but the
# layout's `paths` at the end. What it keeps while it runs is in a Context of its own, so two layouts may be classified
# on two threads at once. Where it reads the overlay (a pivot's stated boundaries, a bridge's props) and a room's sky
# (RoomSky) it reads them as the deck search and the vertical ways do on the loader's thread.
#
# Where this departs from the doc, and why:
# - `pivot` is a room id, a String as every room id in the layout is, and PathRecord.NO_PIVOT ("") for none, not -1.
#   It is also set for X's open room beyond the free cell and for UNDER's bridge: the floors need both.
# - A K pivot's "hedge, fence or wall band" on the two sides it turns through is what a hand or the map says is there,
#   not what the rooms layer draws on a closed side by default: a boundary the overlay states (not "none") on either
#   room of the side, a DOOR on the side but the course's own exit's, or a building (CITY, INDOORS) across it with no way
#   out by that side. Every closed side of open country is a band of growth or rock by default (RoomBands.build_band()),
#   which would leave no K anywhere: the path opens it.
# - "Under cover" is a room's terrain (INDOORS, CAVERN, TUNNEL, UNDERWATER) or its sky (RoomSky.sky_of()) not open.
# - A W course is river channel when both rooms are water (MapLayout.water(): WATER, SHALLOW, RAPIDS), whatever their
#   exits' FLOW flags: On a River (8195) has none on its way east.
# - "Same band": the two rooms' raisings (GroundHeight.raise_of()) within half a storey (RectIndex.same_band()) and
#   the same lift (GroundHeight.same_band()).
# - An X, W or K that fails only the height limits is not dropped (the main session, 2026-10-02): its record is made with
#   `steep` set and its `climb` worked out (climb_of(): the ledge piece at its steepest side crossing that touches a
#   room), and is drawn and walked as a path that climbs (package P8). An up or down exit to a room 1 to 3 free cells
#   aside on the same storey and land is a sideways climb (sideways_climb()): a steep W keyed by the exit's own up or down.
# - Without the surface (a relayout given none), the land's classes are read through the layout's land sampler
#   (LayoutLand.land_kind()); without either, no cell is sea.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

## The most free cells a W course runs over.
const MOST_FREE: int = 3
## The terrains under cover: no trodden path runs over the land from or to them.
const COVER_TERRAIN: Array[String] = ["INDOORS", "CAVERN", "TUNNEL", "UNDERWATER"]
## The terrains a K pivot may not be: water, the bottom of it, a town's street, a building.
const PIVOT_BARRED: Array[String] = ["WATER", "RAPIDS", "SHALLOW", "UNDERWATER", "CITY", "INDOORS"]
## A room across a side whose terrain stands a wall along it.
const BUILT_TERRAIN: Array[String] = ["CITY", "INDOORS"]
## The rise over a free cell's length a path may climb (RoomWays.LEDGE_SHEER_GRADE), and over a crossing from room to
## room (RoomWays.LEDGE_GENTLE_GRADE).
const SHEER: float = 0.6
const GENTLE: float = 0.16
const OPPOSITE: Dictionary = {"west": "east", "east": "west", "north": "south", "south": "north"}

## What one classification keeps while it runs: the inputs, the map's maze rule of its own, and what it has asked.
class Context:
	extends RefCounted
	var layout: MapLayout
	var catalogue: MapCatalogue
	var overlay: MapOverlay
	var surface: WorldSurfaceScript
	## A maze rule of the classification's own (MazeRule keeps what it works out; the catalogue's is the main thread's).
	var mazes: MazeRule
	## The world's holes (SpaceNesting.holes()) and footprints' rectangles by storey (SpaceNesting.claim_rects()).
	var holes: Dictionary[Vector3i, bool] = {}
	var claims: Dictionary[int, Array] = {}
	## Asked once each: whether a cell is free, whether a room is under cover, whether it is drawn as a bridge.
	var free: Dictionary[Vector3i, bool] = {}
	var covered: Dictionary[String, bool] = {}
	var bridges: Dictionary[String, bool] = {}

## Every exit end of the world drawn as a path, keyed "<room>|<direction>", both ends of a pair with a way back on one
## record (a level course over a steep one, whichever end it was worked out from); also set as the layout's `paths`.
## `surface` may be null (see the header).
static func find_all(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay, surface: WorldSurfaceScript) -> Dictionary[String, PathRecord]:
	var ctx: Context = context(layout, catalogue, overlay, surface)
	var found: Dictionary[String, PathRecord] = {}
	var rooms: Dictionary[String, Dictionary] = catalogue.rooms
	for id: String in rooms:
		var exits: Dictionary = rooms[id]["exits"]
		if exits.is_empty() or layout.frame_of(id) != MapLayout.WORLD:
			continue
		# The map's tens of thousands of ordinary steps are passed over here, a room of one cell to the room of one cell
		# in the cell across (ordinary_step(), unrolled): the rest of the pre-test runs on the few thousand left.
		var here: Vector3i = layout.cell_of(id)
		var unit: bool = unit_room(layout, id, here)
		for side: int in range(4):
			var direction: String = Grid.SIDES[side]
			var entry: Variant = exits.get(direction)
			if entry == null:
				continue
			var flags: Array = (entry as Dictionary).get("flags", [])
			if not "EXIT" in flags or "RANDOM" in flags or "SPECIAL" in flags:
				continue
			for target: Variant in (entry as Dictionary).get("outgoing", []):
				var to: String = str(target)
				if to == id or not rooms.has(to):
					continue
				if unit:
					var there: Vector3i = layout.cell_of(to)
					if there - here == Grid.OFFSETS[side] and unit_room(layout, to, there) and layout.ground.same_band(id, to):
						continue
				var key: String = id + "|" + direction
				if found.has(key) and not found[key].steep:
					break
				var made: Variant = classify(ctx, id, direction, to)
				if not made is PathRecord:
					continue
				# A pair's one course: the first found, but a level one over a steep one (worked out from the other end).
				if found.has(key) and not (made as PathRecord).steep:
					found.erase(key)
				if not found.has(key):
					found[key] = made
				var back: String = to + "|" + str(OPPOSITE[direction])
				if way_back(catalogue, to, str(OPPOSITE[direction]), id) and (not found.has(back) or (found[back].steep and not (made as PathRecord).steep)):
					found[back] = made
				if not (made as PathRecord).steep:
					break
		# Sideways climbs (package P8): an up or down exit to a room aside on the same storey, as a steep W.
		for direction: String in ["up", "down"]:
			var entry: Variant = exits.get(direction)
			if entry == null:
				continue
			var flags: Array = (entry as Dictionary).get("flags", [])
			if not "EXIT" in flags or "RANDOM" in flags or "SPECIAL" in flags:
				continue
			var key: String = id + "|" + direction
			for target: Variant in (entry as Dictionary).get("outgoing", []):
				var to: String = str(target)
				if found.has(key) or to == id or not rooms.has(to):
					continue
				var made: Variant = sideways_climb(ctx, id, direction, to)
				if not made is PathRecord:
					continue
				found[key] = made
				var back: String = to + "|" + ("down" if direction == "up" else "up")
				if way_back(catalogue, to, "down" if direction == "up" else "up", id) and not found.has(back):
					found[back] = made
	layout.paths = found
	return found

## A classification's context over a layout (find_all(), and the report tool's look at each line left).
static func context(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay, surface: WorldSurfaceScript) -> Context:
	var ctx := Context.new()
	ctx.layout = layout
	ctx.catalogue = catalogue
	ctx.overlay = overlay
	ctx.surface = surface
	ctx.mazes = MazeRule.new(catalogue)
	ctx.mazes.adopt(overlay)
	# The holes are worked out and kept by the layout when first asked (SpaceNesting.holes()); asked here they are
	# left as they were found, so that the drawing's first ask still works them out from the layout as it is then.
	var kept: bool = layout.claimed.holes.has(MapLayout.WORLD)
	for cell: Vector3i in SpaceNesting.holes(layout, MapLayout.WORLD):
		ctx.holes[cell] = true
	if not kept:
		layout.claimed.holes.erase(MapLayout.WORLD)
	for claim: Variant in SpaceNesting.claim_rects(layout, MapLayout.WORLD):
		var level: int = int((claim as Dictionary)["level"])
		if not ctx.claims.has(level):
			ctx.claims[level] = []
		(ctx.claims[level] as Array).append((claim as Dictionary)["rect"])
	return ctx

## Whether `from` has the plain way `direction` back to `to` (no fall, neither RANDOM nor SPECIAL): the pair is then one
## course, as ExitLines draws it one line.
static func way_back(catalogue: MapCatalogue, from: String, direction: String, to: String) -> bool:
	var entry: Dictionary = (catalogue.rooms[from]["exits"] as Dictionary).get(direction, {})
	var flags: Array = entry.get("flags", [])
	if not "EXIT" in flags or "FALL" in flags or "RANDOM" in flags or "SPECIAL" in flags:
		return false
	return to in entry.get("outgoing", [])

## One exit end, `a` leaving by `direction` to `b`: its PathRecord, or a String saying why it stays a line (or is no
## line at all: "step", "maze"). The reasons: frame, step, maze, death, storey, cover, X-S, X-D, K-S, behind, W-S, W.
## An X, W or K that fails only the height limits is still a record, `steep` (the coordinator, 2026-10-02: phase 2
## draws the climb through the ledge machinery; until then ExitLines keeps its line).
static func classify(ctx: Context, a: String, direction: String, b: String) -> Variant:
	var layout: MapLayout = ctx.layout
	var side: int = Grid.SIDES.find(direction)
	if side < 0:
		return "frame"
	if layout.frame_of(a) != MapLayout.WORLD or layout.frame_of(b) != MapLayout.WORLD:
		return "frame"
	if ordinary_step(layout, a, b, side) or RectIndex.adjacent(layout, a, b, side):
		return "step"
	if ctx.mazes.is_maze(a) or ctx.mazes.is_maze(b):
		return "maze"
	if layout.deathtrap(a) or layout.deathtrap(b):
		return "death"
	if layout.storey_of(a) != layout.storey_of(b) or not layout.ground.same_band(a, b) \
			or not RectIndex.same_band(layout.ground.raise_of(a), layout.ground.raise_of(b)):
		return "storey"
	if under_cover(ctx, a) or under_cover(ctx, b):
		return "cover"
	var storey: int = layout.storey_of(a)
	var here := Vector2i(layout.cell_of(a).x, layout.cell_of(a).y)
	var there := Vector2i(layout.cell_of(b).x, layout.cell_of(b).y)
	var g := Vector2i(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var delta: Vector2i = there - here
	var rise: float = layout.ground.room_floor(b) - layout.ground.room_floor(a)
	var step: Vector2i = here + g
	# UNDER: water on to water two cells on, a dry bridge between.
	if layout.water(a) and layout.water(b) and delta == g * 2:
		var bridge: String = bridge_at(ctx, step, storey)
		if not bridge.is_empty():
			return record(ctx, PathRecord.UNDER, a, direction, b, [], bridge, [here, step, there], rise, true)
	var manhattan: int = absi(delta.x) + absi(delta.y)
	# X: b beside a on a side across the exit's way.
	if manhattan == 1 and delta != -g:
		if not cell_free(ctx, step, storey):
			return "X-S"
		var beyond: Vector2i = step + delta
		if cell_free(ctx, beyond, storey):
			return record(ctx, PathRecord.X, a, direction, b, [step, beyond], PathRecord.NO_PIVOT, [here, step, beyond, there], rise, false,
				not climbable(rise, 2))
		var open: String = open_room(ctx, beyond, storey, [side_of(-delta), side_of(-g)], own_exits(a, direction, b))
		if open.is_empty():
			return "X-D"
		return record(ctx, PathRecord.X, a, direction, b, [step], open, [here, step, beyond, there], rise, false, not climbable(rise, 1))
	if absi(delta.x) == 1 and absi(delta.y) == 1:
		var aside: Vector2i = delta - g
		# A diagonal behind the named side keeps its line.
		if absi(aside.x) + absi(aside.y) != 1:
			return "behind"
		if cell_free(ctx, step, storey):
			return record(ctx, PathRecord.W, a, direction, b, [step], PathRecord.NO_PIVOT, [here, step, there], rise, both_water(ctx, a, b),
				not climbable(rise, 1))
		# K: the quarter turn at the corner of the open room ahead, through its side towards a and its side towards b.
		var pivot: String = open_room(ctx, step, storey, [side_of(-g), side_of(aside)], own_exits(a, direction, b))
		if pivot.is_empty():
			return "K-S"
		var first: float = layout.ground.room_floor(pivot) - layout.ground.room_floor(a)
		var second: float = layout.ground.room_floor(b) - layout.ground.room_floor(pivot)
		return record(ctx, PathRecord.K, a, direction, b, [], pivot, [here, step, there], rise, false,
			absf(first) > GENTLE * Grid.SIZE or absf(second) > GENTLE * Grid.SIZE)
	# W: a breadth-first course over free cells from the cell ahead to a cell beside b; or the cells a hand named
	# (a room's `path_course`, a list of cells), where they are free and run from beside a to beside b.
	var course: Array[Vector2i] = said_cells(ctx, a, direction, here, there, storey)
	if course.is_empty():
		if not cell_free(ctx, step, storey):
			return "W-S"
		course = search(ctx, here, g, there, storey)
	if course.is_empty():
		return "W"
	var through: Array[Vector2i] = [here]
	through.append_array(course)
	through.append(there)
	return record(ctx, PathRecord.W, a, direction, b, course, PathRecord.NO_PIVOT, through, rise, both_water(ctx, a, b),
		not climbable(rise, course.size()))

## Whether a way leads to the room of one cell standing in the cell across that side, on the same band: the answer
## RectIndex.adjacent() gives for the tens of thousands of ordinary steps of the map, without building the lists it
## builds (578 ms for the world's 64,500 compass exits); find_all() unrolls it.
static func ordinary_step(layout: MapLayout, a: String, b: String, side: int) -> bool:
	var here: Vector3i = layout.cell_of(a)
	var there: Vector3i = layout.cell_of(b)
	return there - here == Grid.OFFSETS[side] and unit_room(layout, a, here) and unit_room(layout, b, there) and layout.ground.same_band(a, b)

## Whether a room is a room of one cell standing in the middle of its cell `cell` (its cell_of()).
static func unit_room(layout: MapLayout, id: String, cell: Vector3i) -> bool:
	# dims_of() and centre_of() as they read, without centre_of()'s second cell_of(): this runs for every exit of the map.
	if layout.rects.sizes.has(id) and layout.rects.sizes[id] != Vector2.ONE:
		return false
	return not layout.rects.centres.has(id) or layout.rects.centres[id] == Vector2(cell.x, cell.y)

## Whether a rise may be climbed over `free` free cells: rise / (a cell's length x free) at most SHEER.
static func climbable(rise: float, free: int) -> bool:
	return absf(rise) <= SHEER * Grid.SIZE * float(maxi(free, 1))

## The record for a course through `through` (the from room's cell, every cell between, the to room's cell).
static func record(ctx: Context, kind: String, a: String, direction: String, b: String, cells: Array[Vector2i], pivot: String,
		through: Array[Vector2i], rise: float, river: bool, steep: bool = false) -> PathRecord:
	var made := PathRecord.new()
	made.steep = steep
	made.kind = kind
	made.from = a
	made.to = b
	made.dir = direction
	made.cells = cells
	made.pivot = pivot
	made.rise = rise
	made.river = river
	var storey: int = ctx.layout.storey_of(a)
	# A hand's word for this way, on either of its rooms (a room's `path_course`): straight, through the middles of
	# the sides it crosses ("make this long connection road more straight, without doing this south turn", the user,
	# 2026-10-07, on the way from the Grey Mountains' top west to the road, 7646 to 7645).
	var straight: bool = said_straight(ctx, a, direction, b)
	for index: int in range(through.size() - 1):
		var crossed: int = side_of(through[index + 1] - through[index])
		made.crossings.append(PathRecord.Crossing.new(through[index], crossed, 0.0 if straight else crossing_offset(through[index], crossed, storey)))
	made.enter_side = side_of(through[through.size() - 2] - through[through.size() - 1])
	if steep:
		made.climb = climb_of(ctx, made, through)
	return made

## A sideways climb (docs/current/ground-and-ways.md, "Trodden paths"; package P8): `a`'s up or down exit `direction` to `b`, which stands
## on the same storey and lift, not across a side of `a` but 1 to 3 free cells aside (no further than MOST_FREE cells
## either way: ExitLines.jump() takes such a way as a step and draws no line), beyond GroundWays' reach (a pair within it is a way over
## the ground: GroundWays.applies()). A steep W towards where `b` lies -- along
## the axis it lies further on, the other where that has no course --, its `dir` the exit's own; or a String saying why
## it is none.
static func sideways_climb(ctx: Context, a: String, direction: String, b: String) -> Variant:
	var layout: MapLayout = ctx.layout
	if layout.frame_of(a) != MapLayout.WORLD or layout.frame_of(b) != MapLayout.WORLD:
		return "frame"
	var offset: Vector3i = layout.cell_of(b) - layout.cell_of(a)
	var aside: int = maxi(absi(offset.x), absi(offset.y))
	if offset.z != 0 or layout.storey_of(a) != layout.storey_of(b) or not layout.ground.same_band(a, b):
		return "storey"
	if aside > MOST_FREE or absi(offset.x) + absi(offset.y) <= 1:
		return "step"
	# One way per pair (worker ways5, review 2026-10-18 E15, 8731 Split in the Ridge and 8743 Underneath the Ridge, diagonal
	# neighbours: "Two exits down, both lead in the same room. I like the diagonal one."): within GroundWays' reach the pair is a way
	# over the ground between the two rooms, straight or diagonal (RoomLayout.placed_ways()), and no sideways climb besides.
	if GroundWays.applies(layout, a, b):
		return "ground"
	if ctx.mazes.is_maze(a) or ctx.mazes.is_maze(b):
		return "maze"
	if layout.deathtrap(a) or layout.deathtrap(b):
		return "death"
	if under_cover(ctx, a) or under_cover(ctx, b):
		return "cover"
	var storey: int = layout.storey_of(a)
	var here := Vector2i(layout.cell_of(a).x, layout.cell_of(a).y)
	var there := Vector2i(layout.cell_of(b).x, layout.cell_of(b).y)
	var axes: Array[Vector2i] = [Vector2i(signi(offset.x), 0), Vector2i(0, signi(offset.y))]
	if absi(offset.y) > absi(offset.x):
		axes.reverse()
	for g: Vector2i in axes:
		if g == Vector2i.ZERO:
			continue
		var course: Array[Vector2i] = search(ctx, here, g, there, storey)
		if course.is_empty():
			continue
		var through: Array[Vector2i] = [here]
		through.append_array(course)
		through.append(there)
		return record(ctx, PathRecord.W, a, direction, b, course, PathRecord.NO_PIVOT, through,
			layout.ground.room_floor(b) - layout.ground.room_floor(a), false, true)
	return "W"

## The ground at a cell's middle: the layout's GroundHeight where it has the land, else the surface given (a test's).
static func land_height(ctx: Context, cell: Vector2i) -> float:
	return ctx.layout.ground.cell_middle(cell, ctx.surface)

## A steep record's climb (PathRecord.climb): the ledge piece at the steepest of its side crossings that touch a room
## (a free cell has no room's view to stand a piece in; over the free cells the land's own slope is the climb). The
## heights along `through` (the course's cells, rooms at both ends): a room's floor (GroundHeight.room_floor()); a free cell's
## the line between the two ends' floors, bent as the land's surface bends off its own line between the two ends' cells
## (WorldSurface.height_at()), where the surface is loaded. The kind is GroundWays.choose()'s from the two rooms'
## words, a road (both rooms ROAD, or the exit's ROAD flag) and their terrain, over that crossing's rise and the longest
## ledge a flank has room for (LEDGE_RUN_MOST), as MapElevation's Solver asks it for a climb between neighbours.
static func climb_of(ctx: Context, made: PathRecord, through: Array[Vector2i]) -> Dictionary:
	var layout: MapLayout = ctx.layout
	var last: int = through.size() - 1
	var pivot_cell := Vector2i(1 << 30, 1 << 30)
	if made.pivot != PathRecord.NO_PIVOT:
		pivot_cell = Vector2i(layout.cell_of(made.pivot).x, layout.cell_of(made.pivot).y)
	var rooms: Array[String] = []
	var heights: Array[float] = []
	var floor_a: float = layout.ground.room_floor(made.from)
	var floor_b: float = layout.ground.room_floor(made.to)
	var land: bool = ctx.surface != null and ctx.surface.loaded and ctx.surface.heights != null
	var land_a: float = land_height(ctx, through[0]) if land else 0.0
	var land_b: float = land_height(ctx, through[last]) if land else 0.0
	for index: int in range(through.size()):
		var t: float = float(index) / float(last)
		var room: String = made.from if index == 0 else made.to if index == last else made.pivot if through[index] == pivot_cell else ""
		rooms.append(room)
		if not room.is_empty():
			heights.append(layout.ground.room_floor(room))
		else:
			var bend: float = land_height(ctx, through[index]) - lerpf(land_a, land_b, t) if land else 0.0
			heights.append(lerpf(floor_a, floor_b, t) + bend)
	var best: int = -1
	var steepest: float = -1.0
	for index: int in range(last):
		if rooms[index].is_empty() and rooms[index + 1].is_empty():
			continue
		var rise: float = absf(heights[index + 1] - heights[index])
		if rise > steepest + 0.001:
			steepest = rise
			best = index
	if best < 0:
		return {}
	var crossing: PathRecord.Crossing = made.crossings[best]
	# The room the piece stands in: the lower of two, else the one room; against the side the crossing goes through.
	var near: bool = not rooms[best].is_empty() and (rooms[best + 1].is_empty() or heights[best] <= heights[best + 1])
	var host: String = rooms[best] if near else rooms[best + 1]
	var side: int = crossing.side if near else (crossing.side + 2) % 4
	var rise_by: float = (heights[best + 1] - heights[best]) * (1.0 if near else -1.0)
	# The piece is the ground's to choose (GroundWays, from the profile at the crossing).
	var chosen: Dictionary = {"kind": "ground", "by": "profile"}
	chosen["crossing"] = best
	chosen["room"] = host
	chosen["side"] = side
	chosen["rise"] = rise_by
	return chosen

## The cells a hand named for the way from `a` by `direction` (`a`'s `path_course` for that side, a list of [x, y]):
## the course between the two rooms' cells, or none where a cell is taken or the chain does not join the two (the
## search's own course is then used). For a long way whose shortest course rides a crest: the Grey Mountains'
## 7645 to 7646, whose trail the search lays along the row over the river (2026-10-09, TODO MAPEDIT.19).
static func said_cells(ctx: Context, a: String, direction: String, here: Vector2i, there: Vector2i, storey: int) -> Array[Vector2i]:
	var none: Array[Vector2i] = []
	if ctx.overlay == null:
		return none
	var said: Variant = (ctx.overlay.resolve(ctx.catalogue, a).get("path_course", {}) as Dictionary).get(direction)
	if not said is Array:
		return none
	var course: Array[Vector2i] = []
	var last: Vector2i = here
	for cell: Variant in said as Array:
		if not cell is Array or (cell as Array).size() != 2:
			return none
		var at := Vector2i(int(cell[0]), int(cell[1]))
		if absi(at.x - last.x) + absi(at.y - last.y) != 1 or not cell_free(ctx, at, storey):
			return none
		course.append(at)
		last = at
	if course.is_empty() or absi(there.x - last.x) + absi(there.y - last.y) != 1:
		return none
	return course

## Whether a hand said the way from `a` by `direction` to `b` runs straight: `a`'s `path_course` for that side, or
## `b`'s for a side it has a way back to `a` by.
static func said_straight(ctx: Context, a: String, direction: String, b: String) -> bool:
	if ctx.overlay == null:
		return false
	if str((ctx.overlay.resolve(ctx.catalogue, a).get("path_course", {}) as Dictionary).get(direction, "")) == "straight":
		return true
	var back: Dictionary = ctx.overlay.resolve(ctx.catalogue, b).get("path_course", {})
	for side: Variant in back:
		if str(back[side]) == "straight" and a in ctx.catalogue.targets(b, str(side)):
			return true
	return false

## Where along one side of a cell a course crosses it, -0.5 to 0.5 of the side (PathRecord.Crossing): the line's own
## hash, named as RectIndex.crossing_shift() names it -- a line between two columns by the column east of it, a line
## between two rows by the row north of it --, so the cells either side agree.
static func crossing_offset(cell: Vector2i, side: int, storey: int) -> float:
	var column: int = cell.x + (1 if side == 2 else 0)
	var row: int = cell.y + (1 if side == 1 else 0)
	return RectIndex.line_hash(side % 2, column, row, storey) - 0.5

## The side (Grid.SIDES' order) a unit step leaves a cell by; -1 for anything else.
static func side_of(step: Vector2i) -> int:
	for side: int in range(4):
		if Grid.OFFSETS[side].x == step.x and Grid.OFFSETS[side].y == step.y:
			return side
	return -1

## Whether both rooms are water: the course is then the river's channel.
static func both_water(ctx: Context, a: String, b: String) -> bool:
	return ctx.layout.water(a) and ctx.layout.water(b)

## Whether a room is under cover: its terrain, or its sky (RoomSky) not open.
static func under_cover(ctx: Context, id: String) -> bool:
	if ctx.covered.has(id):
		return ctx.covered[id]
	var found: bool = ctx.layout.terrain_of(id) in COVER_TERRAIN \
		or RoomSky.sky_of(ctx.catalogue, ctx.overlay, id, ctx.layout) != RoomSky.OPEN
	ctx.covered[id] = found
	return found

## Whether a room is drawn as a bridge: a deck over its water (MapLayout.is_deck()) or a prop that spans it
## (MapOverlay.is_span(), as the decks are found).
static func is_bridge(ctx: Context, id: String) -> bool:
	if ctx.bridges.has(id):
		return ctx.bridges[id]
	var found: bool = ctx.layout.is_deck(id)
	if not found and ctx.overlay != null:
		for prop: String in ctx.overlay.room_props(ctx.catalogue, id):
			if MapOverlay.is_span(RoomProps.kind_of(prop)):
				found = true
				break
	ctx.bridges[id] = found
	return found

## The dry room drawn as a bridge in a cell (UNDER's middle), or "".
static func bridge_at(ctx: Context, cell: Vector2i, storey: int) -> String:
	for room: Variant in ctx.layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x, cell.y, storey)):
		var id: String = str(room)
		if not ctx.layout.water(id) and not ctx.layout.deathtrap(id) and is_bridge(ctx, id):
			return id
	return ""

## Whether a cell of the world is free for a path: no room of the storey (any band) overlaps it, no footprint, claim
## rectangle, side door's cell or hole takes it, and the land there is not the sea or a lake.
static func cell_free(ctx: Context, at: Vector2i, storey: int) -> bool:
	var cell := Vector3i(at.x, at.y, storey)
	if ctx.free.has(cell):
		return ctx.free[cell]
	var found: bool = ctx.layout.cell_free(MapLayout.WORLD, cell) and not ctx.holes.has(cell)
	if found:
		var square: Rect2 = RectIndex.cell_rect(cell)
		for rect: Variant in ctx.claims.get(storey, []):
			if RectIndex.rects_overlap(rect as Rect2, square):
				found = false
				break
	if found:
		found = not LandClasses.is_sea(land_class(ctx, cell))
	ctx.free[cell] = found
	return found

## What the land is at a cell (WorldSurface.class_at()): the surface given, else the layout's land.
static func land_class(ctx: Context, cell: Vector3i) -> Color:
	if ctx.surface != null:
		return ctx.surface.class_at(cell.x, cell.y)
	return LayoutLand.land_kind(ctx.layout, cell)

## The open room of a cell a course may turn in (a K pivot, or X's room beyond the free cell), or "": the cell's one
## room, standing in it, outdoors, of open country (not PIVOT_BARRED), not a deathtrap, not a bridge, nobody's
## footprint and no space's anchor, with no band (banded()) on the two sides `sides` (of the room) the course crosses.
## `own` holds the course's own exits ("<room>|<direction>", own_exits()), whose doors it goes through.
static func open_room(ctx: Context, at: Vector2i, storey: int, sides: Array[int], own: Dictionary[String, bool]) -> String:
	var layout: MapLayout = ctx.layout
	var cell := Vector3i(at.x, at.y, storey)
	var there: Array = layout.rooms_at(MapLayout.WORLD, cell)
	if there.size() != 1:
		return ""
	var id: String = str(there[0])
	if layout.cell_of(id) != cell or layout.deathtrap(id) or layout.terrain_of(id) in PIVOT_BARRED or under_cover(ctx, id):
		return ""
	if is_bridge(ctx, id) or layout.covered(MapLayout.WORLD, cell) or not SpaceNesting.fronts_from(layout, id).is_empty() \
			or not layout.side_doors_of(id).is_empty():
		return ""
	for side: int in sides:
		if banded(ctx, id, side, own):
			return ""
	return id

## The exits a course is drawn for: the exit end it was worked out from and the way back, "<room>|<direction>".
static func own_exits(a: String, direction: String, b: String) -> Dictionary[String, bool]:
	return {a + "|" + direction: true, b + "|" + str(OPPOSITE[direction]): true}

## Whether a side of a room has a hedge, a fence or a wall along it that a path may not turn through: a boundary the
## overlay states (not "none") on it from either room; a door in it either way, but the door of the course's own exit
## (`own`), which the path goes through; or a building (CITY, INDOORS) across it with no way out by that side. Not the
## band of growth or rock the rooms draw on every closed side of open country by default (RoomBands.build_band()):
## the path opens that.
static func banded(ctx: Context, id: String, side: int, own: Dictionary[String, bool] = {}) -> bool:
	var layout: MapLayout = ctx.layout
	var name: String = Grid.SIDES[side]
	var back: String = Grid.SIDES[(side + 2) % 4]
	if stated(ctx, id, name) or door_in(ctx, id, name, own):
		return true
	for room: Variant in layout.beside(id, side):
		var other: String = str(room)
		if stated(ctx, other, back) or door_in(ctx, other, back, own):
			return true
		var entry: Dictionary = (ctx.catalogue.rooms[other]["exits"] as Dictionary).get(back, {})
		if layout.terrain_of(other) in BUILT_TERRAIN and not "EXIT" in (entry.get("flags", []) as Array):
			return true
	return false

## Whether a room's exit by a side has a door, other than a course's own exit (`own`).
static func door_in(ctx: Context, id: String, side: String, own: Dictionary[String, bool]) -> bool:
	var entry: Dictionary = (ctx.catalogue.rooms[id]["exits"] as Dictionary).get(side, {})
	return "DOOR" in (entry.get("flags", []) as Array) and not own.has(id + "|" + side)

## Whether the overlay states a boundary other than "none" on a side of a room.
static func stated(ctx: Context, id: String, side: String) -> bool:
	if ctx.overlay == null:
		return false
	var said: Variant = (ctx.overlay.resolve(ctx.catalogue, id).get("boundaries", {}) as Dictionary).get(side)
	return said != null and str(said) != "none"

## The breadth-first course (W) from the cell ahead of `here` (`here + g`) over free cells, 4-connected, at most
## MOST_FREE of them, to a cell beside `there`; [] where there is none. On ahead first, then aside towards `there`, then
## aside away from it, then back, so that of the shortest courses the straightest is taken.
static func search(ctx: Context, here: Vector2i, g: Vector2i, there: Vector2i, storey: int) -> Array[Vector2i]:
	var start: Vector2i = here + g
	var course: Array[Vector2i] = []
	if not cell_free(ctx, start, storey):
		return course
	var aside := Vector2i(-g.y, g.x)
	var towards: Vector2i = there - here
	if towards.x * aside.x + towards.y * aside.y < 0:
		aside = -aside
	var steps: Array[Vector2i] = [g, aside, -aside, -g]
	var parent: Dictionary[Vector2i, Vector2i] = {start: start}
	var depth: Dictionary[Vector2i, int] = {start: 1}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		if absi(cell.x - there.x) + absi(cell.y - there.y) == 1:
			while true:
				course.push_front(cell)
				if cell == start:
					break
				cell = parent[cell]
			return course
		if depth[cell] >= MOST_FREE:
			continue
		for step: Vector2i in steps:
			var next: Vector2i = cell + step
			if parent.has(next) or next == here or next == there or not cell_free(ctx, next, storey):
				continue
			parent[next] = cell
			depth[next] = depth[cell] + 1
			queue.append(next)
	return course
