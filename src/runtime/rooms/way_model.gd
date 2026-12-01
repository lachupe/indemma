class_name WayModel
extends RefCounted
## A model that is a room's way (the ruined catacomb over a way down): how it sits in the land by its ground layer and
## whether a room's way is such a model. Moved out of NatureKit and RoomWaysBuilder, which are at their size.

## How far up a model the land meets it, a share of its height over its lowest point (its entry's `ground_line`): the
## ground layer it stands on, all under it in the land. The ruined catacomb's narrow base under its paved ground stood on
## the land as a plinth (the user, 2026-11-05: the ground layer "sit on the terrain, a little deeper to cover holes").
## 0 for a model whose lowest point is its foot. Read by both its footings: a way's head in a room
## (RoomWaysBuilder.head_model()) and a space's model on the land (ModelFooting.seat()).
static func ground_line(piece: String) -> float:
	return clampf(float(NatureKit.entry_of(piece).get("ground_line", 0.0)), 0.0, 1.0)

## ground_line() of the imported piece whose file is `path`; 0 for a path no piece names.
static func ground_line_of_path(path: String) -> float:
	if path.is_empty():
		return 0.0
	var pieces: Dictionary = NatureKit.imported_pieces()
	for piece: String in pieces:
		if str((pieces[piece] as Dictionary).get("path", "")) == path:
			return ground_line(piece)
	return 0.0

## How far under the land a model's ground line is set, so that no sliver of air shows round its ground layer.
const GROUND_LINE_SINK: float = 0.15

## Sets a way's head model `node` (its mesh box `box`) into the land `land` by the
## ground line of its `piece` (ground_line()), where it has one: leaned to the land as a model on the land is
## (ModelFooting.seat()), then its ground layer to the land along its edge, `sink` under it.
static func seat_head(node: Node3D, box: AABB, piece: String, land: Callable, sink: float) -> void:
	var line: float = ground_line(piece)
	if line <= 0.0:
		return
	var lean: Placement.Spot = Placement.spot(land)
	lean.box = box
	Placement.lean_to(node, lean)
	Placement.set_to_line(node, box, box.position.y + line * box.size.y, land, sink)

## Whether a model is the room's way `direction`: a hand's ruin over it (RoomWaysBuilder.way_head()), a space's stairwell model at it
## (RoomWaysBuilder.space_head()), or a model the build kept in SideFacts.model_way. Nothing of the built way is drawn then: no hole in the
## floor (RoomExits.stair_hole()) and no ring of stones round a mouth in the land (WayBuilder.build_room(); at Rocky Slope up
## to a Hill 13612 the ring stood beside the catacomb once the catacomb sat in the land, the user, 2026-11-05: "Why do we need both?").
static func is_way(view: MapRoomView, direction: String) -> bool:
	return view.side_facts.model_way.has(direction) or not RoomWaysBuilder.way_head(view, direction).is_empty() or RoomWaysBuilder.space_head(view, direction)

## How far the land under a way's head may stand off the slope it leans to (seat_head(): the plane through it, no steeper than
## Placement.MAX_LEAN) for the head to stand there at that size: its ground layer meets the land along its edge, never over a step.
const EVEN_MOST: float = 0.6
## Whether the land `land` (a point of the way's frame -> its height) under `rect` (x across, y along the way's frame) is even enough for
## a way's head (EVEN_MOST): read on 5 x 5 points, a plane fitted to them, its slope held to the lean the head may take. The ruin at
## Ruins of a Fort (101155) stood 6.4 wide over a step of 2 at its back, its ground layer 1.4 into the land there (FIX.593).
static func even_under(land: Callable, rect: Rect2) -> bool:
	var points: Array[Vector3] = []
	var middle: Vector2 = rect.get_center()
	for u: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		for v: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var at := Vector3(rect.position.x + rect.size.x * u, 0.0, rect.position.y + rect.size.y * v)
			points.append(Vector3(at.x - middle.x, float(land.call(at)), at.z - middle.y))
	# Least squares over centred points: height = mean + gx * x + gz * z.
	var mean: float = 0.0
	var sxx: float = 0.0
	var szz: float = 0.0
	var sxy: float = 0.0
	var szy: float = 0.0
	for p: Vector3 in points:
		mean += p.y / points.size()
	for p: Vector3 in points:
		sxx += p.x * p.x
		szz += p.z * p.z
		sxy += p.x * (p.y - mean)
		szy += p.z * (p.y - mean)
	var slope := Vector2(sxy / maxf(sxx, 0.0001), szy / maxf(szz, 0.0001))
	slope = slope.limit_length(tan(Placement.MAX_LEAN))
	for p: Vector3 in points:
		if absf(p.y - (mean + slope.x * p.x + slope.y * p.z)) > EVEN_MOST:
			return false
	return true
