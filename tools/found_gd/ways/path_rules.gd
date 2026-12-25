class_name PathRules
extends RefCounted


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const MOST_FREE: int = 3
const PIVOT_BARRED: Array[String] = ["WATER", "RAPIDS", "SHALLOW", "UNDERWATER", "CITY", "INDOORS"]
const SHEER: float = 0.6
const GENTLE: float = 0.16
const OPPOSITE: Dictionary = {"west": "east", "east": "west", "north": "south", "south": "north"}

class Context:
	extends RefCounted
	var layout: MapLayout
	var catalogue: MapCatalogue
	var overlay: MapOverlay
	var surface: WorldSurfaceScript
	var mazes: MazeRule
	var holes: Dictionary[Vector3i, bool] = {}
	var claims: Dictionary[int, Array] = {}
	var free: Dictionary[Vector3i, bool] = {}
	var covered: Dictionary[String, bool] = {}
	var bridges: Dictionary[String, bool] = {}

static func find_all(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay, surface: WorldSurfaceScript) -> Dictionary[String, PathRecord]:
	GroundChoice.of(layout)
	var ctx: Context = context(layout, catalogue, overlay, surface)
	var found: Dictionary[String, PathRecord] = {}
	var rooms: RoomTable = catalogue.room_table
	for id: String in rooms.ids():
		var exits: Dictionary = rooms.exits(id)
		if exits.is_empty() or layout.frame_of(id) != MapLayout.WORLD:
			continue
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
			for to: String in rooms.outgoing(id, direction):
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
				if found.has(key) and not (made as PathRecord).steep:
					found.erase(key)
				if not found.has(key):
					found[key] = made
				var back: String = to + "|" + str(OPPOSITE[direction])
				if way_back(catalogue, to, str(OPPOSITE[direction]), id) and (not found.has(back) or (found[back].steep and not (made as PathRecord).steep)):
					found[back] = made
				if not (made as PathRecord).steep:
					break
		for direction: String in ["up", "down"]:
			var entry: Variant = exits.get(direction)
			if entry == null:
				continue
			var flags: Array = (entry as Dictionary).get("flags", [])
			if not "EXIT" in flags or "RANDOM" in flags or "SPECIAL" in flags:
				continue
			var key: String = id + "|" + direction
			for to: String in rooms.outgoing(id, direction):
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

static func context(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay, surface: WorldSurfaceScript) -> Context:
	var ctx := Context.new()
	ctx.layout = layout
	ctx.catalogue = catalogue
	ctx.overlay = overlay
	ctx.surface = surface
	ctx.mazes = MazeRule.new(catalogue)
	ctx.mazes.adopt(overlay)
	var kept: bool = layout.claimed.holes.has(MapLayout.WORLD)
	for cell: Vector3i in SpaceNesting.holes(layout, MapLayout.WORLD):
		ctx.holes[cell] = true
	if not kept:
		layout.claimed.holes.erase(MapLayout.WORLD)
	for claim: Variant in SpaceRead.claim_rects(layout, MapLayout.WORLD):
		var level: int = int((claim as Dictionary)["level"])
		if not ctx.claims.has(level):
			ctx.claims[level] = []
		(ctx.claims[level] as Array).append((claim as Dictionary)["rect"])
	return ctx

static func way_back(catalogue: MapCatalogue, from: String, direction: String, to: String) -> bool:
	var entry: Dictionary = catalogue.room_table.exit_of(from, direction)
	var flags: Array = entry.get("flags", [])
	if not "EXIT" in flags or "FALL" in flags or "RANDOM" in flags or "SPECIAL" in flags:
		return false
	return to in catalogue.room_table.outgoing(from, direction)

static func meet(ctx: Context, a: String, b: String) -> bool:
	var exits: Dictionary = ctx.catalogue.room_table.exits(a)
	for side: int in range(4):
		var name: String = Grid.SIDES[side]
		var entry: Dictionary = TypedRead.dict(exits, name)
		var flags: Array = entry.get("flags", [])
		if "EXIT" in flags and not "RANDOM" in flags and not "FALL" in flags and b in ctx.catalogue.room_table.leads(a, name) \
				and RectIndex.adjacent(ctx.layout, a, b, side):
			return true
	return false

static func classify(ctx: Context, a: String, direction: String, b: String) -> Variant:
	var layout: MapLayout = ctx.layout
	var side: int = Grid.SIDES.find(direction)
	if side < 0:
		return "frame"
	if layout.frame_of(a) != MapLayout.WORLD or layout.frame_of(b) != MapLayout.WORLD:
		return "frame"
	if ordinary_step(layout, a, b, side) or RectIndex.adjacent(layout, a, b, side) or meet(ctx, a, b):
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
	if layout.water(a) and layout.water(b) and delta == g * 2:
		var bridge: String = bridge_at(ctx, step, storey)
		if not bridge.is_empty():
			return record(ctx, PathRecord.UNDER, a, direction, b, [], bridge, [here, step, there], rise, true)
	var manhattan: int = absi(delta.x) + absi(delta.y)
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
		if absi(aside.x) + absi(aside.y) != 1:
			return "behind"
		if cell_free(ctx, step, storey):
			return record(ctx, PathRecord.W, a, direction, b, [step], PathRecord.NO_PIVOT, [here, step, there], rise, both_water(ctx, a, b),
				not climbable(rise, 1))
		var pivot: String = open_room(ctx, step, storey, [side_of(-g), side_of(aside)], own_exits(a, direction, b))
		if pivot.is_empty():
			return "K-S"
		var first: float = layout.ground.room_floor(pivot) - layout.ground.room_floor(a)
		var second: float = layout.ground.room_floor(b) - layout.ground.room_floor(pivot)
		return record(ctx, PathRecord.K, a, direction, b, [], pivot, [here, step, there], rise, false,
			absf(first) > GENTLE * Grid.SIZE or absf(second) > GENTLE * Grid.SIZE)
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

static func ordinary_step(layout: MapLayout, a: String, b: String, side: int) -> bool:
	var here: Vector3i = layout.cell_of(a)
	var there: Vector3i = layout.cell_of(b)
	return there - here == Grid.OFFSETS[side] and unit_room(layout, a, here) and unit_room(layout, b, there) and layout.ground.same_band(a, b)

static func unit_room(layout: MapLayout, id: String, cell: Vector3i) -> bool:
	if layout.rects.sizes.has(id) and layout.rects.sizes[id] != Vector2.ONE:
		return false
	return not layout.rects.centres.has(id) or layout.rects.centres[id] == Vector2(cell.x, cell.y)

static func climbable(rise: float, free: int) -> bool:
	return absf(rise) <= SHEER * Grid.SIZE * float(maxi(free, 1))

static func road_in_line(layout: MapLayout, a: String, direction: String, b: String, sides: Array[int]) -> bool:
	return layout.terrain_of(a) == "ROAD" and layout.terrain_of(b) == "ROAD" \
		and sides.all(func(side: int) -> bool: return Grid.SIDES[side] == direction)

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
	var sides: Array[int] = []
	for index: int in range(through.size() - 1):
		sides.append(side_of(through[index + 1] - through[index]))
	var straight: bool = said_straight(ctx, a, direction, b) or road_in_line(ctx.layout, a, direction, b, sides)
	for index: int in range(sides.size()):
		var crossed: int = sides[index]
		made.crossings.append(PathRecord.Crossing.new(through[index], crossed, 0.0 if straight else crossing_offset(through[index], crossed, storey)))
	made.enter_side = side_of(through[through.size() - 2] - through[through.size() - 1])
	if steep:
		made.climb = climb_of(ctx, made, through)
	return made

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

static func land_height(ctx: Context, cell: Vector2i) -> float:
	return ctx.layout.ground.cell_middle(cell, ctx.surface)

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
	var near: bool = not rooms[best].is_empty() and (rooms[best + 1].is_empty() or heights[best] <= heights[best + 1])
	var host: String = rooms[best] if near else rooms[best + 1]
	var side: int = crossing.side if near else (crossing.side + 2) % 4
	var rise_by: float = (heights[best + 1] - heights[best]) * (1.0 if near else -1.0)
	var chosen: Dictionary = {"kind": "ground", "by": "profile"}
	chosen["crossing"] = best
	chosen["room"] = host
	chosen["side"] = side
	chosen["rise"] = rise_by
	return chosen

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

static func said_straight(ctx: Context, a: String, direction: String, b: String) -> bool:
	if ctx.overlay == null:
		return false
	if str((ctx.overlay.resolve(ctx.catalogue, a).get("path_course", {}) as Dictionary).get(direction, "")) == "straight":
		return true
	var back: Dictionary = ctx.overlay.resolve(ctx.catalogue, b).get("path_course", {})
	for side: Variant in back:
		if str(back[side]) == "straight" and a in ctx.catalogue.room_table.leads(b, str(side)):
			return true
	return false

static func crossing_offset(cell: Vector2i, side: int, storey: int) -> float:
	var column: int = cell.x + (1 if side == 2 else 0)
	var row: int = cell.y + (1 if side == 1 else 0)
	return RectIndex.line_hash(side % 2, column, row, storey) - 0.5

static func side_of(step: Vector2i) -> int:
	for side: int in range(4):
		if Grid.OFFSETS[side].x == step.x and Grid.OFFSETS[side].y == step.y:
			return side
	return -1

static func both_water(ctx: Context, a: String, b: String) -> bool:
	return ctx.layout.water(a) and ctx.layout.water(b)

static func under_cover(ctx: Context, id: String) -> bool:
	if ctx.covered.has(id):
		return ctx.covered[id]
	var found: bool = ctx.layout.terrain_of(id) == "UNDERWATER" \
		or SkyRule.on(ctx.catalogue, ctx.overlay, ctx.layout).sky(id) != SkyRule.OPEN
	ctx.covered[id] = found
	return found

static func is_bridge(ctx: Context, id: String) -> bool:
	if ctx.bridges.has(id):
		return ctx.bridges[id]
	var found: bool = ctx.layout.is_deck(id)
	if not found and ctx.overlay != null:
		for prop: String in ctx.overlay.room_props(ctx.catalogue, id):
			if MapOverlay.is_span(PropNames.kind_of(prop)):
				found = true
				break
	ctx.bridges[id] = found
	return found

static func bridge_at(ctx: Context, cell: Vector2i, storey: int) -> String:
	for room: Variant in ctx.layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x, cell.y, storey)):
		var id: String = str(room)
		if not ctx.layout.water(id) and not ctx.layout.deathtrap(id) and is_bridge(ctx, id):
			return id
	return ""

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
		found = not LandRead.cell_sea(ctx.layout, cell)
	ctx.free[cell] = found
	return found

static func open_room(ctx: Context, at: Vector2i, storey: int, sides: Array[int], own: Dictionary[String, bool]) -> String:
	var layout: MapLayout = ctx.layout
	var cell := Vector3i(at.x, at.y, storey)
	var there: Array = layout.rooms_at(MapLayout.WORLD, cell)
	if there.size() != 1:
		return ""
	var id: String = str(there[0])
	if layout.cell_of(id) != cell or layout.deathtrap(id) or layout.terrain_of(id) in PIVOT_BARRED or under_cover(ctx, id):
		return ""
	if is_bridge(ctx, id) or layout.covered(MapLayout.WORLD, cell) or not SpaceRead.fronts_from(layout, id).is_empty() \
			or not layout.side_doors_of(id).is_empty():
		return ""
	for side: int in sides:
		if banded(ctx, id, side, own):
			return ""
	return id

static func own_exits(a: String, direction: String, b: String) -> Dictionary[String, bool]:
	return {a + "|" + direction: true, b + "|" + str(OPPOSITE[direction]): true}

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
		var entry: Dictionary = ctx.catalogue.room_table.exit_of(other, back)
		if Vocab.has_terrain("town", layout.terrain_of(other)) and not "EXIT" in (entry.get("flags", []) as Array):
			return true
	return false

static func door_in(ctx: Context, id: String, side: String, own: Dictionary[String, bool]) -> bool:
	var entry: Dictionary = ctx.catalogue.room_table.exit_of(id, side)
	return "DOOR" in (entry.get("flags", []) as Array) and not own.has(id + "|" + side)

static func stated(ctx: Context, id: String, side: String) -> bool:
	if ctx.overlay == null:
		return false
	var said: Variant = (ctx.overlay.resolve(ctx.catalogue, id).get("boundaries", {}) as Dictionary).get(side)
	return said != null and str(said) != "none"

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
