class_name OpsOccupancy
extends RefCounted

# Who and what stands on a cell or a rectangle as the steps not laid out yet leave it -- the rooms, the spaces'
# footprints and their claims, the side ways' doors -- and what blocks a room from standing there, moved out of
# GeometryOps (docs/current/architecture.md, "Split files"; docs/current/editor-and-map-edits.md, "The commands").
# GeometryOps holds the state and the pending reads these build on (cell_now(), rect_now(), footprint_now(),
# authored_now()); everything here is a static function given the ops, keeping nothing between calls. Callers call them
# here directly: GeometryOps' forwarders went in FEAT.83 step 6 (R8).

## The rooms standing in a cell of a frame once the steps not laid out yet are.
static func rooms_now(ops: GeometryOps, frame: StringName, cell: Vector3i) -> Array[String]:
	return rooms_over(ops, frame, RectIndex.cell_rect(cell), cell.z)

## The rooms of a frame's storey whose rectangle shares some area with `rect` once the steps not laid out yet
## are; with `lift`, only those of that storey band (MapLayout.taken_by()).
static func rooms_over(ops: GeometryOps, frame: StringName, rect: Rect2, storey: int, lift: float = NAN) -> Array[String]:
	var found: Array[String] = []
	for id: String in ops.layout.taken_by(rect, frame, storey, [], lift):
		# Not the rooms of the miniatures drawn in the frame (MapLayout.realise()), which stand in their own.
		if ops.layout.realised(id) and ops.layout.space_of(id) != frame:
			continue
		if not ops._pending_rooms.has(id) or here_now(ops, id, rect, storey):
			found.append(id)
	for id: String in ops._pending_rooms:
		if not id in found and ops.catalogue.rooms.has(id) and ops.layout.space_of(id) == frame and here_now(ops, id, rect, storey) \
				and (is_nan(lift) or RectIndex.same_band(ops.layout.ground.raise_of(id), lift)):
			found.append(id)
	return found

## Whether a room stands over `rect` on `storey` once the steps not laid out yet are.
static func here_now(ops: GeometryOps, room: String, rect: Rect2, storey: int) -> bool:
	return ops.cell_now(room).z == storey and RectIndex.rects_overlap(ops.rect_now(room), rect)

## The spaces whose footprint may stand elsewhere once the steps not laid out yet are: those a step changed,
## and those entered from a room a step moved, whose footprint is measured from it.
static func moving_spaces(ops: GeometryOps) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in ops._pending_spaces:
		found.append(id)
	for room: String in ops._pending_rooms:
		if ops.catalogue.rooms.has(room):
			for id: StringName in SpaceNesting.fronts_from(ops.layout, room):
				if not id in found:
					found.append(id)
	return found

## The cells of its parent frame a space's footprint takes once the steps not laid out yet are, as the layout
## claims them (MapLayout.place()): none for a space standing inside the room it is entered from, over or
## under it, or in its own rooms' cells, which keep the layout's claims.
static func footprint_cells_now(ops: GeometryOps, id: StringName) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	var now: Dictionary = footprint_rect_now(ops, id)
	if now.is_empty():
		return cells
	var centre: Vector2 = now["centre"]
	var half: Vector2 = now["half"]
	for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
		for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
			cells.append(Vector3i(x, y, int(now["level"])))
	return cells

## The rectangle of its parent frame a space's footprint takes once the steps not laid out yet are, as the layout
## claims it (MapLayout.claim()): {"centre", "half" (in cells), "rect", "level" (the storey)}, or {} for a space
## standing inside the room it is entered from, over or under it, or in its own rooms' cells (footprint_cells_now()).
static func footprint_rect_now(ops: GeometryOps, id: StringName) -> Dictionary:
	var record: Dictionary = ops.layout.space(id)
	# Round the room its main way leaves from (OpsPortals.footprint_now()); none for a space entered up or down.
	var front: Dictionary = ops.layout.front_way(id)
	var anchor: String = str(front.get("room", ""))
	if record.is_empty() or anchor.is_empty() or str(front.get("dir", "")) in MapLayout.VERTICAL or record.has("cells"):
		return {}
	var foot: Dictionary = OpsPortals.footprint_now(ops, id)
	var at: Vector2 = foot["at"]
	var size: Vector2 = foot["size"]
	if absf(at.x) < Grid.SIZE * 0.5 and absf(at.y) < Grid.SIZE * 0.5:
		return {}
	var anchor_cell: Vector3i = ops.authored_now(anchor)
	var centre: Vector2 = Vector2(anchor_cell.x, anchor_cell.y) + at / Grid.SIZE
	var half: Vector2 = size / Grid.SIZE * 0.5
	return {"centre": centre, "half": half, "rect": Rect2(centre - half, half * 2.0), "level": anchor_cell.z}

## The rectangles footprints take in a frame on a storey that share some area with `rect` (in cells of the frame)
## once the steps not laid out yet are, in the layout's order, each [space, the footprint's rectangle]: the layout's
## claims (SpaceNesting.claim_rects()), a space whose footprint may move (moving_spaces()) at its rectangle now instead,
## one in its own rooms' cells by those whole cells as the layout claims them. A room may stand in a cell a footprint
## claims but outside its rectangle (R5b P3).
static func footprints_over(ops: GeometryOps, frame: StringName, rect: Rect2, storey: int) -> Array:
	var found: Array = []
	var moving: Array[StringName] = moving_spaces(ops)
	for entry: Dictionary in SpaceNesting.claim_rects(ops.layout, frame):
		var id: StringName = entry["space"]
		if int(entry["level"]) != storey or (id in moving and not ops.layout.space(id).has("cells")):
			continue
		if RectIndex.rects_overlap(entry["rect"], rect):
			found.append([id, entry["rect"]])
	for id: StringName in moving:
		if ops.layout.space(id).get("parent", MapLayout.WORLD) != frame:
			continue
		var now: Dictionary = footprint_rect_now(ops, id)
		if not now.is_empty() and int(now["level"]) == storey and RectIndex.rects_overlap(now["rect"], rect):
			found.append([id, now["rect"]])
	return found

## The space whose footprint takes a cell of a frame once the steps not laid out yet are, or &"".
static func claim_now(ops: GeometryOps, frame: StringName, cell: Vector3i) -> StringName:
	var moving: Array[StringName] = moving_spaces(ops)
	var claimed: Variant = SpaceNesting.footprints(ops.layout, frame).get(cell)
	if claimed != null and not StringName(str(claimed)) in moving:
		return StringName(str(claimed))
	for id: StringName in moving:
		if ops.layout.space(id).get("parent", MapLayout.WORLD) == frame and not ops.layout.space(id).has("cells") and cell in footprint_cells_now(ops, id):
			return id
	# A space in its own rooms' cells keeps the layout's claims.
	if claimed != null and ops.layout.space(StringName(str(claimed))).has("cells"):
		return StringName(str(claimed))
	return &""

## The space whose model stands in a cell of a frame at one of its side ways in (MapLayout.side_door()), or &"".
static func side_door_at(ops: GeometryOps, frame: StringName, cell: Vector3i) -> StringName:
	for side: int in range(4):
		for other: Variant in ops.layout.rooms_at(frame, cell - Grid.OFFSETS[side]):
			var door: Dictionary = ops.layout.side_door(str(other), side)
			if not door.is_empty() and not bool(door.get("inside", false)) and door.get("cell") == cell:
				return door["space"]
	return &""

## What stands in a cell of a frame for a room moved or sized onto it, once the steps not laid out yet are:
## another room, a space's footprint, or the model at a side way into a space, as {"why", "ids", "code"}; {}
## where the cell is free. `moving` holds the rooms going with it, by id. A drag's outlines ask the same as
## the step itself, so that a cell drawn free is never refused.
static func blocker(ops: GeometryOps, frame: StringName, cell: Vector3i, moving: Dictionary) -> Dictionary:
	for other: String in rooms_now(ops, frame, cell):
		if not moving.has(other):
			return {"why": "%s stands at %s already" % [ops.label_of([other]), str(cell)], "ids": [other], "code": &"cell_taken"}
	return cell_blocker(ops, frame, cell)

## What stands where a room's rectangle would go once the steps not laid out yet are: a room of the frame's
## storey band `lift` not in `moving` sharing some area with it (a loft may stand over a hall), or a footprint
## or a side way's model in a cell it overlaps (blocker()); {} where it is free. `rough` (a rough move, FEAT.78) lets
## the rectangle stand on another room, a Clash (OpsClashes), and asks only the footprints and the side ways' models.
static func rect_blocker(ops: GeometryOps, frame: StringName, rect: Rect2, storey: int, moving: Dictionary, lift: float, rough: bool = false) -> Dictionary:
	var other: String = "" if rough else first_room_over(ops, frame, rect, storey, moving, lift)
	if not other.is_empty():
		var shown: Array = GeometryOps.cell_array(Vector3(rect.get_center().x, rect.get_center().y, storey))
		return {"why": "%s stands at %s, %s, %s already" % [ops.label_of([other]), shown[0], shown[1], shown[2]], "ids": [other], "code": &"cell_taken"}
	# A footprint by its rectangle, not the whole cells it claims (R5b P3): a room may stand beside it in a cell it
	# claims a part of.
	var under: Array = footprints_over(ops, frame, rect, storey)
	if not under.is_empty():
		var id: StringName = under[0][0]
		var shared: Rect2 = (under[0][1] as Rect2).intersection(rect)
		return {"why": "the footprint of %s takes %s; move or shrink it first" % [ops.space_name(id), str(RectIndex.cell_at(shared.get_center(), storey))],
			"ids": [str(id)], "code": &"footprint_taken"}
	for cell: Vector3i in RectIndex.rect_cells(rect, storey):
		var door: StringName = side_door_at(ops, frame, cell)
		if not door.is_empty():
			return {"why": "the model of a way into %s stands at %s" % [ops.space_name(door), str(cell)], "ids": [str(door)], "code": &"footprint_taken"}
	return {}

## The first room of a frame's storey band `lift` not in `moving` whose rectangle shares some area with `rect` once the
## steps not laid out yet are (rooms_over()), or "".
static func first_room_over(ops: GeometryOps, frame: StringName, rect: Rect2, storey: int, moving: Dictionary, lift: float) -> String:
	for other: String in rooms_over(ops, frame, rect, storey, lift):
		if not moving.has(other):
			return other
	return ""

## The edges `rect`'s sides could lie flush against: those of the rooms of a frame's storey within `reach` cells
## of it and across a side of it (their extent along that side overlapping its own), once the steps not laid out yet
## are, those in `except` left out (the rooms moving with it). By the side of `rect` that would meet them, in cells
## of the frame: {"west": the east edges of the rooms to its west, "east", "south", "north"}. What a drag's edges snap
## to (TODO 1.14, the retired editor's EDGE_REACH): the rooms it would stand beside (MapLayout.beside()), of the storey
## as beside() takes it, whatever their storey band. An edge in line with a room across the other axis is no flush.
static func edges_near(ops: GeometryOps, frame: StringName, rect: Rect2, storey: int, except: Dictionary, reach: float) -> Dictionary:
	var west: Array[float] = []
	var east: Array[float] = []
	var south: Array[float] = []
	var north: Array[float] = []
	for other: String in rooms_over(ops, frame, rect.grow(reach), storey):
		if except.has(other):
			continue
		var theirs: Rect2 = ops.rect_now(other)
		if minf(rect.end.y, theirs.end.y) - maxf(rect.position.y, theirs.position.y) > MapLayout.RECT_EPSILON:
			west.append(theirs.end.x)
			east.append(theirs.position.x)
		if minf(rect.end.x, theirs.end.x) - maxf(rect.position.x, theirs.position.x) > MapLayout.RECT_EPSILON:
			south.append(theirs.end.y)
			north.append(theirs.position.y)
	return {"west": west, "east": east, "south": south, "north": north}

## How far `value` must shift to lie on the nearest of `edges` within `reach` (strictly less than it), or NAN where
## none is that near: the smaller shift of the two where `best` (a shift found before, or NAN) is nearer.
static func edge_shift(value: float, edges: Array[float], reach: float, best: float = NAN) -> float:
	for edge: float in edges:
		var shift: float = edge - value
		if absf(shift) < reach and (is_nan(best) or absf(shift) < absf(best)):
			best = shift
	return best

## A footprint or a side way's model in a cell of a frame, as blocker() says it; {} where neither.
static func cell_blocker(ops: GeometryOps, frame: StringName, cell: Vector3i) -> Dictionary:
	var claimed: StringName = claim_now(ops, frame, cell)
	if not claimed.is_empty():
		return {"why": "the footprint of %s takes %s; move or shrink it first" % [ops.space_name(claimed), str(cell)], "ids": [str(claimed)], "code": &"footprint_taken"}
	var door: StringName = side_door_at(ops, frame, cell)
	if not door.is_empty():
		return {"why": "the model of a way into %s stands at %s" % [ops.space_name(door), str(cell)], "ids": [str(door)], "code": &"footprint_taken"}
	return {}

## The rooms of a space's frame in a cell of it: the frame's index, less the rooms of the miniatures drawn in the
## frame (MapLayout.realise()), which stand in their own spaces.
static func authoring_rooms(ops: GeometryOps, frame: StringName, cell: Vector3i) -> Array:
	return ops.layout.rooms_at(frame, cell).filter(func(room: Variant) -> bool:
		return ops.layout.space_of(str(room)) == frame or not ops.layout.realised(str(room)))
