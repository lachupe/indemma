class_name RectIndex
extends RefCounted

# The rectangle and cell index's questions, moved out of MapLayout (docs/current/architecture.md, "Split files"):
# the rectangle maths, where a room stands among the rooms beside, over and under it, where a way between two rooms
# crosses, what a point of a window picks, and whether a step between two rooms is walked. MapLayout holds the state
# and answers the small questions that only read it (frame_of(), cell_of(), rect_of(), beside(), is_free() ...),
# which stay there because a member read on another object costs a named lookup; what works something out from them
# is here, as static functions given the layout. Nothing here is kept between calls, so any thread that may ask its
# layout may ask these (LayoutPipeline.relayout() lays a fresh layout out on a worker). MapLayout keeps a forwarder of
# the same signature for each, so no caller changes.

## Where a room of a miniature stands in the miniature's own layout, its authoring frame, in cells of it:
## rect_of() as it was before the miniature was drawn in the frame round it. rect_of() for any other room.
static func authored_rect(layout: MapLayout, id: String) -> Rect2:
	if not layout.rects.authored.has(id):
		return layout.rect_of(id)
	var authored: Dictionary = layout.rects.authored[id]
	var cell: Vector3i = authored["cell"]
	var centre: Vector2 = authored["centre"] if authored["centre"] is Vector2 else Vector2(cell.x, cell.y)
	var size: Vector2 = authored["size"] if authored["size"] is Vector2 else Vector2.ONE
	return Rect2(centre - size * 0.5, size)

## The cell of its miniature's own layout a room of a miniature stands in (cell_of() before it was drawn in
## the frame round it); cell_of() for any other room.
static func authored_cell(layout: MapLayout, id: String) -> Vector3i:
	if layout.rects.authored.has(id):
		return layout.rects.authored[id]["cell"]
	return layout.cell_of(id)

## The rest of a room as the space that holds it has it (space_of()), its authoring frame: its rectangle's centre
## and size, its storey, the whole cells it covers. The editor reads and writes a room's lines there
## (GeometryOps): a miniature's rooms' lines are the miniature's own, as before R3.
static func authored_centre(layout: MapLayout, id: String) -> Vector2:
	return authored_rect(layout, id).get_center() if layout.rects.authored.has(id) else layout.centre_of(id)

static func authored_dims(layout: MapLayout, id: String) -> Vector2:
	return authored_rect(layout, id).size if layout.rects.authored.has(id) else layout.dims_of(id)

static func authored_storey(layout: MapLayout, id: String) -> int:
	return authored_cell(layout, id).z

static func authored_size(layout: MapLayout, id: String) -> Vector2i:
	var size: Vector2 = authored_dims(layout, id)
	return Vector2i(maxi(1, ceili(size.x - MapLayout.RECT_EPSILON)), maxi(1, ceili(size.y - MapLayout.RECT_EPSILON)))

## Every cell of its miniature's own layout a room of a miniature's rectangle overlaps there (cells_under()).
static func authored_cells_under(layout: MapLayout, id: String) -> Array[Vector3i]:
	return rect_cells(authored_rect(layout, id), authored_cell(layout, id).z)

## Where a room of a miniature stands in its miniature's own units, as LocalSpaceRoot placed it when it
## drew the miniature's rooms under its own transform: stretched over its rectangle there, and a room of an
## open space raised over its foot as MapElevation raises it. What the lids, the rock and the ground of a
## miniature, still drawn in its own frame, measure against.
static func authored_placement(layout: MapLayout, id: String) -> Transform3D:
	var rect: Rect2 = authored_rect(layout, id)
	var cell: Vector3i = authored_cell(layout, id)
	var middle: Vector2 = rect.get_center()
	var basis: Basis = Basis.IDENTITY if rect.size.is_equal_approx(Vector2.ONE) else Basis.from_scale(Vector3(rect.size.x, 1.0, rect.size.y))
	return Transform3D(basis, Vector3(middle.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT, -middle.y * Grid.SIZE)
		+ Vector3.UP * layout.ground.entrance_lift(id))

## Whether a room stands inside another by design: a room of a miniature standing inside its anchor room (a
## small building drawn in the room it opens into, place()), or of one nested in such, and that anchor room,
## either way round. Their rectangles overlap on one band, and nothing is wrong.
static func stands_inside(layout: MapLayout, a: String, b: String) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var space: StringName = layout.space_of(str(pair[0]))
		var steps: int = 0
		while space != MapLayout.WORLD and layout.frames.spaces.has(space) and layout.miniature_space(space) and steps < 16:
			var record: Dictionary = layout.frames.spaces[space]
			if bool(record.get("inside", false)) and str(layout.front_way(space).get("room", "")) == str(pair[1]):
				return true
			space = record["parent"]
			steps += 1
	return false

## Whether one room stands over or under another on the same storey of one frame, their rectangles sharing
## some area on two bands (same_lift()): a loft over its hall, a cellar under it. A way up or down between
## two such rooms is no jump.
static func stands_over(layout: MapLayout, a: String, b: String) -> bool:
	return a != b and layout.frame_of(a) == layout.frame_of(b) and layout.storey_of(a) == layout.storey_of(b) and not layout.ground.same_band(a, b) \
		and rects_overlap(layout.rect_of(a), layout.rect_of(b))

## The cell a rectangle's centre stands in, on `storey`: the cell the point lies in, and where the centre is on
## the edge between two cells -- a room two cells wide -- the one to the west or south, which is the cell such
## a room grew from in schema 2.
static func centre_cell(centre: Vector2, storey: int) -> Vector3i:
	return Vector3i(ceili(centre.x - 0.5 - MapLayout.RECT_EPSILON), ceili(centre.y - 0.5 - MapLayout.RECT_EPSILON), storey)

## Whether two rectangles share some area, more than RECT_EPSILON either way: two rooms side by side only
## touch.
static func rects_overlap(a: Rect2, b: Rect2) -> bool:
	return minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x) > MapLayout.RECT_EPSILON \
		and minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y) > MapLayout.RECT_EPSILON

## A cell as a rectangle: a cell wide, its middle at the cell.
static func cell_rect(cell: Vector3i) -> Rect2:
	return Rect2(cell.x - 0.5, cell.y - 0.5, 1.0, 1.0)

## The cell a point of a frame lies in, the point in cells, on `storey`.
static func cell_at(point: Vector2, storey: int) -> Vector3i:
	return Vector3i(floori(point.x + 0.5), floori(point.y + 0.5), storey)

## The cells a rectangle overlaps with some area, on `storey`: south to north, each row west to east. An
## edge within RECT_EPSILON of a cell's edge counts as on it.
static func rect_cells(rect: Rect2, storey: int) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for y: int in range(floori(rect.position.y + 0.5 + MapLayout.RECT_EPSILON), ceili(rect.end.y + 0.5 - MapLayout.RECT_EPSILON)):
		for x: int in range(floori(rect.position.x + 0.5 + MapLayout.RECT_EPSILON), ceili(rect.end.x + 0.5 - MapLayout.RECT_EPSILON)):
			cells.append(Vector3i(x, y, storey))
	if cells.is_empty():
		cells.append(cell_at(rect.get_center(), storey))
	return cells

## The thin strip just beyond one side of a rectangle, BESIDE_GAP deep: what stands across that side
## overlaps it.
static func side_strip(rect: Rect2, side: int) -> Rect2:
	match side:
		0:
			return Rect2(rect.position.x - MapLayout.BESIDE_GAP, rect.position.y, MapLayout.BESIDE_GAP, rect.size.y)
		1:
			return Rect2(rect.position.x, rect.end.y, rect.size.x, MapLayout.BESIDE_GAP)
		2:
			return Rect2(rect.end.x, rect.position.y, MapLayout.BESIDE_GAP, rect.size.y)
	return Rect2(rect.position.x, rect.position.y - MapLayout.BESIDE_GAP, rect.size.x, MapLayout.BESIDE_GAP)

## Where two rectangles share a stretch of one side of the first, as an interval along that side: y for
## west and east, x for north and south. Empty (x >= y) where they share none.
static func overlap_along(rect: Rect2, other: Rect2, side: int) -> Vector2:
	if side % 2 == 0:
		return Vector2(maxf(rect.position.y, other.position.y), minf(rect.end.y, other.end.y))
	return Vector2(maxf(rect.position.x, other.position.x), minf(rect.end.x, other.end.x))

## Whether `other` stands across the side `side` of `rect`: it reaches into the strip beyond that side
## and shares at least BESIDE_OVERLAP of it, or half the shorter of the two sides.
static func stands_across(rect: Rect2, other: Rect2, side: int) -> bool:
	if not other.intersects(side_strip(rect, side)):
		return false
	var along: Vector2 = overlap_along(rect, other, side)
	var shorter: float = minf(rect.size.y, other.size.y) if side % 2 == 0 else minf(rect.size.x, other.size.x)
	return along.y - along.x >= minf(MapLayout.BESIDE_OVERLAP, shorter * 0.5) - 0.0001

## The stretch of the side `side` of `id` that `other`, beside it there, shares with it: an interval in
## cells along that side (overlap_along()).
static func overlap(layout: MapLayout, id: String, other: String, side: int) -> Vector2:
	return overlap_along(layout.rect_of(id), layout.rect_of(other), side)

## The room an exit of `id` the way `side` leads to where it stands beside it that way (beside()); "" where
## the exit leads anywhere else, or there is none.
static func across(layout: MapLayout, id: String, side: int) -> String:
	var targets_there: Array[String] = ExitRule.of_room(layout.rooms, id, side_name(side))
	if targets_there.is_empty():
		return ""
	var next: Array = layout.beside(id, side)
	for target: String in targets_there:
		if target in next:
			return target
	return ""

## The rooms of a frame's storey whose rectangle meets the square `radius` cells about `point` (a point
## in cells), found through the index in rings of cells out from the point's: nearest ring first, each
## ring south to north and west to east, a cell's rooms in the index's order.
static func near_point(layout: MapLayout, point: Vector2, radius: float, frame: StringName, storey: int) -> Array[String]:
	var found: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	var index: Dictionary = layout.index_of(frame)
	if index.is_empty():
		return found
	var middle: Vector3i = cell_at(point, storey)
	var box := Rect2(point - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var rings: int = ceili(radius + 0.5)
	for ring: int in range(rings + 1):
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var cell: Vector3i = middle + Vector3i(x, y, 0)
				if not index.has(cell):
					continue
				for room: String in index[cell]:
					if not seen.has(room) and layout.rect_of(room).intersects(box):
						seen[room] = true
						found.append(room)
	return found

## The room of a frame's storey whose rectangle holds `point` (in cells): `prefer` where it is one of
## several there, else the first in the index's order. "" where none does.
static func pick_room(layout: MapLayout, point: Vector2, frame: StringName, storey: int, prefer: String = "") -> String:
	var first: String = ""
	for room: String in layout.index_of(frame).get(cell_at(point, storey), MapLayout.NOBODY):
		if not layout.rect_in(room, frame).grow(0.0001).has_point(point):
			continue
		if room == prefer:
			return prefer
		if first.is_empty():
			first = room
	return first

## Whether two rooms of one frame and storey stand beside each other on any side (beside()).
static func touching(layout: MapLayout, a: String, b: String) -> bool:
	if a == b or layout.frame_of(a) != layout.frame_of(b) or layout.storey_of(a) != layout.storey_of(b) or not layout.ground.same_band(a, b):
		return false
	for side: int in range(4):
		if b in layout.beside(a, side):
			return true
	return false

## Whether two rooms of one frame and storey share some area (rects_overlap()), their floors within half a
## storey of each other (same_band()): a loft over a hall does not overlap it.
static func overlaps(layout: MapLayout, a: String, b: String) -> bool:
	return a != b and layout.frame_of(a) == layout.frame_of(b) and layout.storey_of(a) == layout.storey_of(b) and rects_overlap(layout.rect_of(a), layout.rect_of(b)) \
		and same_band(layout.ground.raise_of(a), layout.ground.raise_of(b)) and layout.ground.same_band(a, b)

## Whether two raisings off one storey (elevation_of()) are within half a storey of each other: the same storey
## band, where two rectangles may not overlap (docs/current/map-layout.md, "Rooms as rectangles").
static func same_band(a: float, b: float) -> bool:
	return absf(a - b) < Grid.LEVEL_HEIGHT * 0.5

## Whether a size is one a room may have: each side from ROOM_SIZE_MIN to ROOM_SIZE_MAX cells.
static func valid_dims(size: Vector2) -> bool:
	return size.x >= MapLayout.ROOM_SIZE_MIN - 0.0001 and size.y >= MapLayout.ROOM_SIZE_MIN - 0.0001 \
		and size.x <= MapLayout.ROOM_SIZE_MAX + 0.0001 and size.y <= MapLayout.ROOM_SIZE_MAX + 0.0001

## Enters a room in a frame's index `cells` in every cell its rectangle overlaps (cells_under()) that it is not
## in yet, a cell's list replaced rather than changed, since the world's index shares the catalogue's lists
## until it changes (see move_world_room()). A room already in a cell keeps its place in that cell's list.
static func enter(cells: Dictionary, id: String, under: Array[Vector3i]) -> void:
	for cell: Vector3i in under:
		var there: Array = cells.get(cell, MapLayout.NOBODY)
		if there.has(id):
			continue
		var more: Array = there.duplicate()
		more.append(id)
		cells[cell] = more

## Takes a room out of a frame's index `cells` in each of `under`, the same way.
static func leave(cells: Dictionary, id: String, under: Array[Vector3i]) -> void:
	for cell: Vector3i in under:
		if not cells.has(cell) or not (cells[cell] as Array).has(id):
			continue
		var left: Array = []
		for room: Variant in cells[cell]:
			if str(room) != id:
				left.append(room)
		if left.is_empty():
			cells.erase(cell)
		else:
			cells[cell] = left

## Where a space's footprint stands in its parent, turned the way it faces, at full size: the frame
## a portal's model is built in. Its door faces -Z before it is turned.
static func footprint_transform(layout: MapLayout, frame: StringName) -> Transform3D:
	var record: Dictionary = layout.frames.spaces.get(frame, {})
	return record.get("placement", Transform3D.IDENTITY)

## Where a room is drawn while the body is in the frame `active`, as a whole transform, measured
## from the cell `origin` of the active frame, which is the window's origin. The active frame is
## always drawn at scale 1, so a room of it stands at its own cell, a room's size to a cell and
## Grid.LEVEL_HEIGHT to a level. A room of another frame goes through the transforms between
## the two: a space drawn in the active frame at its footprint's scale, or the frame the active one
## stands in, through the inverse.
static func room_transform(layout: MapLayout, id: String, active: StringName = MapLayout.WORLD, origin: Vector3i = Vector3i.ZERO) -> Transform3D:
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	if frame == active:
		var step: Vector3i = cell - origin
		# A room of the world stands on the land (the world surface), and a raised room its height
		# off that (MapElevation); a miniature's rooms, drawn through the branch below, stand level
		# in their frame, which stands on the land as a whole.
		return Transform3D(size_basis(layout, id),
			Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id), -step.y * Grid.SIZE) + size_offset(layout, id))
	var between: Transform3D = frame_in(layout, frame, active)
	return Transform3D(Basis.IDENTITY, -units(origin)) * between * Transform3D(size_basis(layout, id), units(cell) + size_offset(layout, id) + Vector3.UP * layout.ground.open_lift(id))

## Where a cell of a room's frame stands, from the window's origin, as room_transform() puts the room but at `cell` and
## without the room's own size and offset: what a building's lid is laid from, cell by cell (WindowRoofs.add_roof()), so
## that a lid stands on its cells where the room it is anchored on is drawn off its own (FIX.75). At the room's floor.
static func cell_origin(layout: MapLayout, id: String, cell: Vector3i, active: StringName = MapLayout.WORLD,
		origin: Vector3i = Vector3i.ZERO) -> Vector3:
	var frame: StringName = layout.frame_of(id)
	if frame == active:
		var step: Vector3i = cell - origin
		return Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id), -step.y * Grid.SIZE)
	var between: Transform3D = frame_in(layout, frame, active)
	return (Transform3D(Basis.IDENTITY, -units(origin)) * between) * (units(cell) + Vector3.UP * layout.ground.open_lift(id))

## How `frame` is placed in `outer`: where `outer` is a frame it stands in, the transforms of the
## frames between, composed outward from `frame` so that no scale is undone -- a portal's space can be
## drawn at a hundredth of its size, and taking that back through its inverse cost whole units --
## and otherwise through the world.
static func frame_in(layout: MapLayout, frame: StringName, outer: StringName) -> Transform3D:
	var placed := Transform3D.IDENTITY
	var up: StringName = frame
	var steps: int = 0
	while up != outer and layout.frames.spaces.has(up) and steps < 64:
		placed = (layout.frames.spaces[up]["transform"] as Transform3D) * placed
		up = layout.frames.spaces[up]["parent"]
		steps += 1
	if up == outer:
		return placed
	return layout.chain_of(outer).affine_inverse() * layout.chain_of(frame)

## A cell's middle, on its floor, in the units of its frame: a room's size to a cell and
## Grid.LEVEL_HEIGHT to a level, north being -Z.
static func units(cell: Vector3i) -> Vector3:
	return Vector3(cell.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT, -cell.y * Grid.SIZE)

## Which side of `a` the room `b` stands beside (beside()), as in Grid.SIDES; -1 where it stands beside none.
## `lists`, where given, are beside(a, side) for the four sides, worked out once by the caller (RoomFacts.side_facts()).
static func side_toward(layout: MapLayout, a: String, b: String, lists: Array = []) -> int:
	if a == b or not layout.rooms.has(a) or not layout.rooms.has(b) or layout.frame_of(a) != layout.frame_of(b) or layout.storey_of(a) != layout.storey_of(b):
		return -1
	var known: bool = lists.size() == 4
	for side: int in range(4):
		if b in (lists[side] as Array if known else layout.beside(a, side)):
			return side
	return -1

static func way_crossing(layout: MapLayout, a: String, b: String, lists: Array = []) -> Vector2:
	var side: int = side_toward(layout, a, b, lists)
	if side < 0:
		return MapLayout.NO_CROSSING
	var rect: Rect2 = layout.rect_of(a)
	var other: Rect2 = layout.rect_of(b)
	var shared: Vector2 = overlap_along(rect, other, side)
	# On the line between them: halfway across the gap beside() allows, so that it is the same asked from either.
	var line: float
	match side:
		0:
			line = (rect.position.x + other.end.x) * 0.5
		1:
			line = (rect.end.y + other.position.y) * 0.5
		2:
			line = (rect.end.x + other.position.x) * 0.5
		_:
			line = (rect.position.y + other.end.y) * 0.5
	var along: float = (shared.x + shared.y) * 0.5 + crossing_shift(layout, a, b, side, line, shared)
	return Vector2(line, along) if side % 2 == 0 else Vector2(along, line)

## How far, in cells along the side, the way between `a` and `b` (beside each other across `side` of `a`) crosses
## off the middle of the stretch `shared` they share, `line` being the line between them (way_crossing()): a
## shift of its own for every pair, up to CROSSING_SHIFT either way, seeded from the line and the stretch alone,
## so that the same pair asked from either room, in any build, shifts the same. None where either is not a room
## of one cell at full size (RoomFacts.unit_room()); where either is built or dug -- a town's street between
## its houses, a cave's mouth, whose opening stands at the side's middle --; where either has a space's model in it
## or at its side (a space entered from it, the Forsaken Inn standing in the road east of Bree, or a portal's way in),
## which a road shifted off the middle would run into; across a door, whose gate stands at its slot
## (MapRoomView.door_slot()); and where the stretch is too short to leave CROSSING_ROOM clear.
static func crossing_shift(layout: MapLayout, a: String, b: String, side: int, line: float, shared: Vector2) -> float:
	if not RoomFacts.unit_room(layout, a) or not RoomFacts.unit_room(layout, b) or layout.built_or_dug(a) or layout.built_or_dug(b):
		return 0.0
	if layout.frames.fronts_from.has(a) or layout.frames.fronts_from.has(b) or layout.doors.has_side_doors(a) or layout.doors.has_side_doors(b):
		return 0.0
	for pair: Array in [[a, side], [b, (side + 2) % 4]]:
		var entry: Dictionary = (layout.rooms[str(pair[0])]["exits"] as Dictionary).get(MapLayout.HORIZONTAL[int(pair[1])], {})
		if "DOOR" in (entry.get("flags", []) as Array):
			return 0.0
	var reach: float = minf(MapLayout.CROSSING_SHIFT, ((shared.y - shared.x) * Grid.SIZE - MapLayout.CROSSING_ROOM) * 0.5)
	if reach <= 0.0:
		return 0.0
	# The line as MapRoomView.edge_key() names a side: a line between two columns of cells ("v", the column east
	# of it) or two rows ("h", the row north of it), at the stretch's middle, on the storey.
	var middle: float = (shared.x + shared.y) * 0.5
	var column: int = roundi(line + 0.5) if side % 2 == 0 else roundi(middle)
	var row: int = roundi(middle) if side % 2 == 0 else roundi(line + 0.5)
	return (line_hash(side % 2, column, row, layout.storey_of(a)) * 2.0 - 1.0) * reach / Grid.SIZE

## A number from 0 to 1 for a line between cells (crossing_shift()): `kind` 0 for a line between two columns, 1
## between two rows, the cell east of or north of it and the storey, well mixed, so that the lines side by side
## along a road shift independently.
static func line_hash(kind: int, column: int, row: int, storey: int) -> float:
	var h: int = (kind * 0x2545F491) ^ (column * 0x9E3779B1) ^ (row * 0x85EBCA77) ^ (storey * 0xC2B2AE3D)
	h &= 0xFFFFFFFF
	for mixing: int in range(3):
		h ^= h >> 16
		h = (h * 0x045D9F3B) & 0xFFFFFFFF
	h ^= h >> 16
	return float(h & 0xFFFFFF) / float(0xFFFFFF)

## How wide a way between two rooms beside each other can be where it crosses, in cells: the length of the
## stretch of the side they share (way_crossing()); 0 where they are not beside each other.
static func crossing_width(layout: MapLayout, a: String, b: String, lists: Array = []) -> float:
	var side: int = side_toward(layout, a, b, lists)
	if side < 0:
		return 0.0
	var shared: Vector2 = overlap(layout, a, b, side)
	return maxf(0.0, shared.y - shared.x)

## Which cell along one of its sides a room drawn over several cells has its way out to `targets` by, as an index of
## edge_cells(): the one the room it leads to stands across; for a way out of its frame -- into another space, out of
## this one -- the one nearest where that room is drawn; else the first with nobody across, else the middle one. Small
## Street, drawn up the east side of White Square, had its way east into Hobbiton Central, next door in another
## space, at its southern end, where nothing of the square is. Its opening, its road and its marker all stand there.
static func way_cell(layout: MapLayout, id: String, side: int, targets: Array) -> int:
	var cells: Array[Vector3i] = layout.edge_cells(id, side)
	var frame: StringName = layout.frame_of(id)
	for k: int in range(cells.size()):
		for target: Variant in targets:
			if str(target) in layout.rooms_at(frame, cells[k]):
				return k
	var drawn: Array[Vector3] = []
	for target: Variant in targets:
		if layout.rooms.has(str(target)) and layout.frame_of(str(target)) != frame:
			drawn.append(room_transform(layout, str(target), MapLayout.WORLD).origin)
	if not drawn.is_empty():
		var room: Transform3D = room_transform(layout, id, MapLayout.WORLD)
		var best: int = -1
		var nearest: float = INF
		for k: int in range(cells.size()):
			var along: float = ((k + 0.5) / cells.size() - 0.5) * Grid.SIZE
			var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
			var local: Vector3 = normal * Grid.SIZE * 0.5 \
				+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
			var point: Vector3 = room * local
			for at: Vector3 in drawn:
				var distance: float = Vector2(point.x - at.x, point.z - at.z).length()
				if distance < nearest:
					nearest = distance
					best = k
		if best >= 0:
			return best
	for k: int in range(cells.size()):
		var nobody: bool = true
		for room_there: Variant in layout.rooms_at(frame, cells[k]):
			nobody = nobody and str(room_there) == id
		if nobody:
			return k
	return (cells.size() - 1) / 2

## Where a room's middle -- its rectangle's centre -- stands from its own cell's, in units of its frame.
static func size_offset(layout: MapLayout, id: String) -> Vector3:
	if not layout.rects.centres.has(id):
		return Vector3.ZERO
	var cell: Vector3i = layout.cell_of(id)
	var centre: Vector2 = layout.rects.centres[id]
	return Vector3((centre.x - cell.x) * Grid.SIZE, 0.0, -(centre.y - cell.y) * Grid.SIZE)

## How a sized room is drawn: its rectangle's width and depth in rooms, its height its own. A room of steep country
## drawn as a mild miniature (ReliefScale.of()) that much smaller east and north, about its cell's middle; its height
## its own still, its contents taking the scale through scale_of().
## The turn back that keeps a thing's own shape in a room drawn `stretch` times longer east and north than a cell (size_basis(), a
## mild miniature's `relief` under 1 included) and at the room's `scale`: applied in the view's frame, what stands in the room is
## drawn uniformly at the room's scale, never squeezed east and north and not up (FIX: the Fornost ruins, the user 2026-10-25:
## "Something is off in the way miniatures draw some models"). The one rule for props, mobs, ways, dressing and border pieces
## (LocalSpaceRoot.unstretch_by(), RoomBorders.lay_border()).
static func shape_back(stretch: Vector2, scale: float = 1.0, relief: float = 1.0) -> Basis:
	if relief < 1.0:
		stretch *= relief
	if stretch.is_equal_approx(Vector2.ONE) and is_equal_approx(scale, 1.0):
		return Basis.IDENTITY
	return Basis.from_scale(Vector3(scale / stretch.x, scale, scale / stretch.y))

## shape_back() of a room as the layout draws it: its rectangle, its scale (MapLayout.scale_of()) and its relief (ReliefScale).
static func shape_back_of(layout: MapLayout, id: String) -> Basis:
	return shape_back(layout.dims_of(id), clampf(layout.scale_of(id), 0.01, 1.0), ReliefScale.of(layout, id))

static func size_basis(layout: MapLayout, id: String) -> Basis:
	var size: Vector2 = layout.dims_of(id) * ReliefScale.of(layout, id)
	return Basis.IDENTITY if size == Vector2.ONE else Basis.from_scale(Vector3(size.x, 1.0, size.y))

## The rooms of the same frame directly over a room: in a space, the storey the local layout
## stacked over it. The list is the layout's own.
static func above(layout: MapLayout, id: String) -> Array:
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		var p: Array = layout.rooms[id]["map_position_enu"]
		return layout.cells.get(Vector3i(p[0], p[1], p[2] + 1), [])
	if layout.rects.realised.has(id):
		return stacked_on(layout, id, 1)
	return layout.rooms_at(layout.frame_of(id), layout.cell_of(id) + Vector3i(0, 0, 1))

## The rooms of the same frame directly under a room. The list is the layout's own.
static func below(layout: MapLayout, id: String) -> Array:
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		var p: Array = layout.rooms[id]["map_position_enu"]
		return layout.cells.get(Vector3i(p[0], p[1], p[2] - 1), [])
	if layout.rects.realised.has(id):
		return stacked_on(layout, id, -1)
	return layout.rooms_at(layout.frame_of(id), layout.cell_of(id) - Vector3i(0, 0, 1))

## The rooms of its miniature standing over (`step` 1) or under (-1) a room of a miniature on the storey of
## its own layout next to its own, on its rectangle: its miniature's storeys stand over one another on one
## storey of the frame drawn (realise()). A new list.
static func stacked_on(layout: MapLayout, id: String, step: int) -> Array:
	var found: Array = []
	var space: StringName = layout.space_of(id)
	var storey: int = int(layout.lifted.subs.get(id, 0)) + step
	for other: String in layout.taken_by(layout.rect_of(id), layout.frame_of(id), layout.storey_of(id), [id]):
		if layout.space_of(other) == space and int(layout.lifted.subs.get(other, 0)) == storey:
			found.append(other)
	return found

## The rooms a window around a room holds: the room first, then those of its frame and level in
## rings of cells out to `radius`, at most `limit` of them. The rings keep the room first even
## where rooms share a cell. Only the room's own storey: the ones above and below it are left out,
## in a space as in the world, and so are the deathtraps (deathtrap()).
static func near(layout: MapLayout, id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	if not BuildClock.on:
		return _near_body(layout, id, radius, limit)
	var clock_at: int = BuildClock.enter()
	var result: Array[String] = _near_body(layout, id, radius, limit)
	BuildClock.leave(&"RectIndex.near", clock_at)
	return result

static func _near_body(layout: MapLayout, id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	var result: Array[String] = [id]
	# Round the centre of its rectangle.
	for candidate: String in near_point(layout, layout.centre_of(id), radius, layout.frame_of(id), layout.storey_of(id)):
		if result.size() >= limit:
			break
		if candidate != id and not layout.deathtrap(candidate):
			result.append(candidate)
	return result

## Whether an exit joins two rooms either way.
static func joined(layout: MapLayout, a: String, b: String) -> bool:
	for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
		if b in ExitRule.of_room(layout.rooms, a, direction) or a in ExitRule.of_room(layout.rooms, b, direction):
			return true
	return false

## Whether `to` stands right across the side `side` of `from`, in the same frame -- a room of a miniature as
## any, since its rooms are rectangles of the frame it is entered from (realise()) -- or, between rooms of
## two spaces, is drawn near enough across it (drawn_across()): whether a step between them can be walked.
## The exit itself is the caller's to check.
static func adjacent(layout: MapLayout, from: String, to: String, side: int) -> bool:
	if layout.frame_of(from) != layout.frame_of(to):
		return false
	# Whether its rectangle stands across that side (the rectangle index).
	if to in layout.beside(from, side):
		return true
	# Or a storey up or down across it, the way a stair along the side (stair_across()).
	if stair_across(layout, from, to, side):
		return true
	if layout.space_of(from) == layout.space_of(to):
		return false
	# Into a miniature, or out of it, by its door: along its main way, in and back, which the miniature
	# stands against -- or inside, a small building in the room it is entered from.
	if main_door(layout, from, to):
		return true
	# A room of an open space and a room of the frame round it are side by side where their cells are:
	# a perch's foot keeps its MMapper cell (lay_out_perch()), and it is walked into as any room.
	if (layout.in_open_space(from) or layout.in_open_space(to)) and authored_cell(layout, to) - authored_cell(layout, from) == Grid.OFFSETS[side]:
		return true
	# By any other way where its doors are drawn close together: "Even when they are very close and
	# visible, it just jumps in without rendering the walking in animations."
	return drawn_across(layout, from, to, side)

## Whether `to` stands one storey up or down right across the side `side` of `from`, in the frame of a space whose rooms
## are drawn in it (an instance, a space over or under its anchor): the way along that side is a stair from one storey
## to the next, built in the lower room against the side (SideStairs), and walked, not a jump. The user, 2026-10-15, of
## the Last Bridge Fortress's Tower Stairwell (5587): "5587 should have an actual exit north leading north and up to
## the room 5630, which should be located accordingly" (MAPEDIT.16). Only where a hand stood the rooms so: the local
## layout puts rooms joined along the ground on one storey. Never in the world, whose steps along the ground are its
## land's, nor between rooms of a miniature drawn in the frame round it (realise()). The exit is the caller's to check.
static func stair_across(layout: MapLayout, from: String, to: String, side: int) -> bool:
	if side < 0 or side > 3:
		return false
	var frame: StringName = layout.frame_of(from)
	if frame == MapLayout.WORLD or layout.frame_of(to) != frame or layout.realised(from) or layout.realised(to):
		return false
	if absi(layout.storey_of(to) - layout.storey_of(from)) != 1:
		return false
	return stands_across(layout.rect_of(from), layout.rect_of(to), side)

## Whether a step goes through a space's main door: along its main way (MapLayout.front_way()), in or back out.
static func main_door(layout: MapLayout, from: String, to: String) -> bool:
	for id: StringName in [layout.space_of(to), layout.space_of(from)]:
		if front_step(layout, id, from, to) or front_step(layout, id, to, from):
			return true
	return false

## Whether a step from `from` to `to` goes in along the main way of the space `space` (MapLayout.front_way()): from the
## room it is entered from to the room the way comes to.
static func front_step(layout: MapLayout, space: StringName, from: String, to: String) -> bool:
	var front: Dictionary = layout.front_way(space)
	return not front.is_empty() and from == str(front["room"]) and to == str(front["to"])

## Whether a way between rooms of two spaces drawn in one frame, not beside each other -- a room of a
## miniature and a room of the frame round it, or of another miniature standing there -- is drawn so that
## a step along it can be walked: the door of `to` it comes in by, on its side opposite `side`, within
## WALK_REACH of the door of `from` on `side`, facing it (WALK_FACING), within WALK_RISE of its floor, in
## front of that side or on the floor of `from`, and nothing else drawn between the two (clear_between()).
## A miniature's own door (main_door()) is walked whatever this says. Before, that door and a perch's foot
## were all that was walked, and every other way in was a jump however near it was drawn: the ways into a
## village from its roads, the lane between two miniatures side by side. Where the doors stand further
## apart, or something stands between them, the step is still a jump.
static func drawn_across(layout: MapLayout, from: String, to: String, side: int) -> bool:
	var shown: StringName = layout.frame_of(from)
	var here: Transform3D = room_transform(layout, from, shown)
	var there: Transform3D = room_transform(layout, to, shown)
	var arrive: int = (side + 2) % 4
	var leave: Vector3 = here * door_local(layout, from, side)
	var enter: Vector3 = there * door_local(layout, to, arrive)
	if absf(enter.y - leave.y) > MapLayout.WALK_RISE:
		return false
	var out: Vector3 = flat(here.basis * side_normal(side))
	if flat(there.basis * side_normal(arrive)).dot(-out) < MapLayout.WALK_FACING:
		return false
	var gap: Vector3 = flat(enter - leave, false)
	if gap.length() > MapLayout.WALK_REACH + 0.01:
		return false
	# In front of the side it leaves by, or on the floor of the room it leaves: a small building drawn
	# inside that room is walked into from the room. One drawn beside the room or behind it is not that way.
	var on_floor: Vector3 = here.affine_inverse() * enter
	var within: bool = absf(on_floor.x) <= Grid.SIZE * 0.5 + 0.01 and absf(on_floor.z) <= Grid.SIZE * 0.5 + 0.01
	if gap.dot(out) < -0.01 and not within:
		return false
	var level: int = layout.cell_of(from).z
	var except: Array[String] = [from, to]
	# Along a line two rooms side by side share, the ground on either side of it will do, so that the way
	# is walked both ways or neither.
	return clear_between(layout, shown, level, leave, enter, out * MapLayout.WALK_ASIDE, except) \
		or clear_between(layout, shown, level, leave, enter, -out * MapLayout.WALK_ASIDE, except)

## Where a room's way out across one of its sides leaves it, in the room's own frame before its
## placement: the middle of the side, or for a room a hand sized over several cells the middle of the
## stretch of the side the way goes out by (way_stretch()), where its door is built.
static func door_local(layout: MapLayout, id: String, side: int) -> Vector3:
	var door: Vector3 = side_normal(side) * Grid.SIZE * 0.5
	if not layout.rects.sizes.has(id):
		return door
	var stretches: int = layout.edge_cells(id, side).size()
	var along: float = ((way_stretch(layout, id, side) + 0.5) / stretches - 0.5) * Grid.SIZE
	return door + (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))

## Which stretch of one of its long sides a room a hand sized over several cells has its way across that
## side built in, counted from the west or the south, as MapRoomView.build_long_side() builds it: the
## first with one of the rooms the way leads to across it, else the first with nobody across, else the
## middle one.
static func way_stretch(layout: MapLayout, id: String, side: int) -> int:
	var frame: StringName = layout.frame_of(id)
	var cells: Array[Vector3i] = layout.edge_cells(id, side)
	var leads_to: Array[String] = ExitRule.of_room(layout.rooms, id, MapLayout.HORIZONTAL[side])
	for k: int in range(cells.size()):
		for target: String in leads_to:
			if target in layout.rooms_at(frame, cells[k]):
				return k
	for k: int in range(cells.size()):
		if (layout.rooms_at(frame, cells[k]) as Array).filter(func(room: Variant) -> bool: return str(room) != id).is_empty():
			return k
	return (cells.size() - 1) / 2

## The way one side of a room faces, in its own frame, as a unit vector: north is -Z.
static func side_normal(side: int) -> Vector3:
	var offset: Vector3i = Grid.OFFSETS[side]
	return Vector3(float(offset.x), 0.0, -float(offset.y))

## A vector laid flat on the floor, and made a unit long unless `unit` is false.
static func flat(vector: Vector3, unit: bool = true) -> Vector3:
	var level := Vector3(vector.x, 0.0, vector.z)
	return level.normalized() if unit else level

## Whether nothing is drawn on the ground a figure crosses from one point of a frame to another, in its
## units, on the storey `level`: no room of the frame but those `except`, no building mass in a hole
## (holes()), no room of a miniature standing there, no model of a space. The land and a footprint's
## own ground are walked over. The ground is sampled `aside` off the line between the two points.
static func clear_between(layout: MapLayout, frame: StringName, level: int, start: Vector3, end: Vector3, aside: Vector3, except: Array[String]) -> bool:
	var count: int = ceili(flat(end - start, false).length() / MapLayout.WALK_SAMPLE)
	var masses: Array[Vector3i] = SpaceNesting.holes(layout, frame)
	for i: int in range(1, count):
		if stands_at(layout, frame, level, start.lerp(end, float(i) / count) + aside, except, masses):
			return false
	return true

## Whether something a walk would have to go through is drawn at a point of a frame, in its units, on its
## storey `level`: a room of the frame but those `except`, a building mass in one of `masses`, or, in a
## space standing there, a room of its miniature -- or of one nested in it -- or the model of what it is.
static func stands_at(layout: MapLayout, frame: StringName, level: int, at: Vector3, except: Array[String], masses: Array[Vector3i]) -> bool:
	var cell := Vector3i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5), level)
	var point := Vector2(at.x / Grid.SIZE, -at.z / Grid.SIZE)
	for room: Variant in layout.rooms_at(frame, cell):
		# Where its rectangle is: a room of a miniature, or a room a hand sized, takes a part of the cell.
		if not str(room) in except and not layout.deathtrap(str(room)) and layout.rect_in(str(room), frame).grow(0.0001).has_point(point):
			return true
	if masses.has(cell):
		return true
	for space: StringName in SpaceNesting.spaces_over(layout, frame, cell):
		var record: Dictionary = layout.frames.spaces[space]
		if record["display"] == "miniature":
			var local: Vector3 = (record["transform"] as Transform3D).affine_inverse() * at
			if stands_at(layout, space, roundi(local.y / Grid.LEVEL_HEIGHT), local, except, SpaceNesting.holes(layout, space)):
				return true
		elif footprint_holds(record, at) and not str(layout.front_way(space).get("to", "")) in except:
			return true
	return false

## What a step from one room to another crosses: {} for a step within a frame; otherwise
##
##   space     the space entered or left
##   entering  whether the step goes into it
##   main      whether it is the space's main way (MapLayout.front_way()): in from the room it is entered from to
##             the room the way comes to, or back out
##   side      the direction of the space's main way: a compass word, "up" or "down"
##   arrive    the side of `to` the body comes in by: its way back to `from`, or "" for none
##   jump      set when the two frames are not a space and the frame it stands in, as after a
##             teleport; such a step is a relocation, not a walk
static func crossing(layout: MapLayout, from: String, to: String) -> Dictionary:
	var here: StringName = layout.frame_of(from)
	var there: StringName = layout.frame_of(to)
	# Into or out of a miniature is a step like any other: its rooms are the frame's (realise()).
	if here == there:
		return {}
	# An instance entered from a room of a miniature stands in the frame that miniature is drawn in.
	if layout.frames.spaces.has(there) and layout.drawn_frame(layout.frames.spaces[there]["parent"]) == here:
		return {"space": there, "entering": true, "main": front_step(layout, there, from, to),
			"side": entry_side(layout, there), "arrive": arrival_side(layout, from, to, there)}
	if layout.frames.spaces.has(here) and layout.drawn_frame(layout.frames.spaces[here]["parent"]) == there:
		return {"space": here, "entering": false, "main": front_step(layout, here, to, from),
			"side": entry_side(layout, here), "arrive": arrival_side(layout, from, to, here)}
	return {"space": there if layout.frames.spaces.has(there) else here, "entering": layout.frames.spaces.has(there), "main": false,
		"side": "", "arrive": "", "jump": true}

## The side of `to` a body stepping in from `from` arrives by: the compass way from `to` back to
## `from` where the map has one, otherwise, for the two rooms of the main way of the space `space`
## (MapLayout.front_way()), the side its door is drawn on inside and the way's own side outside. "" where
## nothing says.
static func arrival_side(layout: MapLayout, from: String, to: String, space: StringName) -> String:
	for direction: String in MapLayout.HORIZONTAL:
		if from in ExitRule.of_room(layout.rooms, to, direction):
			return direction
	# Up or down a stair into a space over or under its anchor, or out of it: the body comes off the
	# way back, as up or down a stair anywhere.
	for direction: String in MapLayout.VERTICAL:
		if from in ExitRule.of_room(layout.rooms, to, direction):
			return direction
	var front: Dictionary = layout.front_way(space)
	if front.is_empty():
		return ""
	var direction: String = str(front["dir"])
	var vertical: bool = not direction.is_empty() and not direction in MapLayout.HORIZONTAL
	if to == str(front["to"]):
		if vertical:
			return "down" if direction == "up" else "up"
		return side_name(int(front["door"]))
	if to == str(front["room"]):
		return direction
	return ""

## The direction of a space's main way (MapLayout.front_way()) as a word: a compass side, or "up" or "down" for a
## space entered by a way up or down; "" for none.
static func entry_side(layout: MapLayout, space: StringName) -> String:
	return str(layout.front_way(space).get("dir", ""))

## The room drawn at `hit`, a point of the window measured from the window's `origin` cell with
## the body in the frame `active`. The spaces drawn in the frame are asked first: a miniature gives
## the room drawn there, a portal its entrance room. Otherwise it is the cell under the point on the
## floor of its level; of rooms sharing that cell, `prefer` if it is one of them, and otherwise the
## first. "" where no room is drawn.
static func pick(layout: MapLayout, active: StringName, hit: Vector3, origin: Vector3i = Vector3i.ZERO, prefer: String = "") -> String:
	if not layout.frames.spaces.is_empty():
		var at: Vector3 = hit + units(origin)
		var column := Vector3i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5), 0)
		# The ground under the point itself (GroundHeight.at(): the drawn ground), not the cell's middle: over a slope the
		# two stand apart by more than the level of a space's claim allows.
		var land: float = layout.ground.at(at.x, at.z) if active == MapLayout.WORLD else 0.0
		var under := Vector3i(column.x, column.y, roundi((at.y - land) / Grid.LEVEL_HEIGHT))
		# A space inside a raised room stands on that room's raised floor (stand()): its level is the one
		# whose room's floor the point is nearest, as for a room of the frame (raised_cell()).
		if not layout.land.elevation.is_empty():
			under = LayoutLand.raised_cell(layout, active, under, at.y)
		var found: String = pick_in_spaces(layout, SpaceNesting.spaces_over(layout, active, under), at, prefer)
		if not found.is_empty():
			return found
	var cell := Vector3i(floori(hit.x / Grid.SIZE + 0.5) + origin.x, floori(-hit.z / Grid.SIZE + 0.5) + origin.y, 0)
	var ground: float = layout.ground.at_local(Vector2(hit.x, hit.z), origin) if active == MapLayout.WORLD else 0.0
	cell.z = roundi((hit.y - ground) / Grid.LEVEL_HEIGHT) + origin.z
	# Over the land the ray has settled on the storey's floor (ray_floor()), and the room is one of the
	# storey the window draws, the eye's room's own: a room of the storey over or under it, which the
	# window does not draw, is never picked however near its floor. Without the eye's room the column
	# is searched for the nearest floor; without the land, the eye's room's own raising says the level.
	if layout.has_land() and layout.rooms.has(prefer) and layout.frame_of(prefer) == active:
		cell.z = layout.cell_of(prefer).z
	elif not layout.land.elevation.is_empty() or layout.has_land():
		cell = LayoutLand.raised_cell(layout, active, cell, hit.y + origin.z * Grid.LEVEL_HEIGHT, "" if layout.has_land() else prefer)
	# The room whose rectangle holds the point, on the storey found (the rectangle index).
	var point := Vector2(hit.x / Grid.SIZE + origin.x, -hit.z / Grid.SIZE + origin.y)
	var column: Vector3i = cell_at(point, cell.z)
	if column.x != cell.x or column.y != cell.y:
		point = Vector2(cell.x, cell.y)
	return pick_room(layout, point, active, cell.z, prefer)

## The room drawn at a point of a frame, in its units, among `spaces` standing over it: in a miniature,
## first a space nested in it that stands at the point -- the small street in Hobbiton, the stables
## drawn inside By an Inn -- then its own room there; on a footprint with no room at the point, its
## entrance. "" where none of them is drawn at the point. A press on a room of a miniature nested in
## another took the outer one's entrance, and the editor selected and dragged the outer one.
static func pick_in_spaces(layout: MapLayout, spaces: Array[StringName], at: Vector3, prefer: String) -> String:
	for space: StringName in spaces:
		var record: Dictionary = layout.frames.spaces[space]
		if record["display"] == "miniature":
			var local: Vector3 = (record["transform"] as Transform3D).affine_inverse() * at
			var cell := Vector3i(floori(local.x / Grid.SIZE + 0.5), floori(-local.z / Grid.SIZE + 0.5),
				roundi(local.y / Grid.LEVEL_HEIGHT))
			var nested: String = pick_in_spaces(layout, SpaceNesting.spaces_over(layout, space, cell), local, prefer)
			if not nested.is_empty():
				return nested
			var point := Vector2(local.x / Grid.SIZE, -local.z / Grid.SIZE)
			if cell_at(point, cell.z) != cell:
				point = Vector2(cell.x, cell.y)
			var drawn: String = pick_room(layout, point, space, cell.z, prefer)
			if not drawn.is_empty():
				return drawn
		if footprint_holds(record, at):
			return str(layout.front_way(space).get("to", ""))
	return ""

## Whether a space is a delving: most of its rooms under rock, as the rules counted them, or a cave
## or a mine by its kind where they did not count.
static func delving(record: Dictionary) -> bool:
	var skies: Dictionary = (record.get("found", {}) as Dictionary).get("skies", {})
	var rock: int = int(skies.get("underground", 0))
	var total: int = rock + int(skies.get("open", 0)) + int(skies.get("roofed", 0))
	if total > 0:
		return rock * 2 > total
	return str(record.get("kind", "")) in ["cave", "mine"]

## Whether a point of a space's parent frame, in its units, lies on the space's footprint.
static func footprint_holds(record: Dictionary, at: Vector3) -> bool:
	var centre: Vector3 = record.get("footprint_centre", Vector3.INF)
	var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ZERO)
	if not (absf(at.x - centre.x) <= size.x * 0.5 and absf(at.z - centre.z) <= size.y * 0.5 \
			and absf(at.y - centre.y) < Grid.LEVEL_HEIGHT * 0.5):
		return false
	# A space standing in its own cells (place_in_own_cells()) holds those, not the rooms of the parent
	# its rectangle takes in round them.
	if not record.has("cells"):
		return true
	var column := Vector2i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5))
	for cell: Vector3i in record["cells"]:
		if cell.x == column.x and cell.y == column.y:
			return true
	return false

## The local spaces standing in a frame, to be drawn there as icons or miniatures: every space it
## is the parent of, but those with no way in, which are drawn only from inside.
static func spaces_in(layout: MapLayout, frame: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(layout.frames.children.get(frame, []))
	return found

## The level a room is drawn on, which is what the distant map is built for: the level of its cell for
## a room of the world frame (cell_of(), as the distant map reads it: a room a rule stood over its way up
## is on the storey over it), and for a member of a space the level of the anchor it is entered from,
## out to the world.
static func level_of(layout: MapLayout, id: String) -> int:
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return layout.cell_of(id).z
	var from: String = str(layout.front_way(frame).get("room", ""))
	return level_of(layout, from) if not from.is_empty() else layout.cell_of(id).z

## A side's compass word, or "" for none.
static func side_name(side: int) -> String:
	return MapLayout.HORIZONTAL[side] if side >= 0 and side < 4 else ""
