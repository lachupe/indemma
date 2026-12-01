class_name CliffSide
extends RefCounted

## Whether a side of a room is a cliff, and which room is its top: ONE classification of the edge between two rooms (ARCH.15).
## The bake decides (BAKE.5 S3, the user 2026-11-02: "the bake owns the closed-side decision; the client shows the bake's answer and
## only warns on disagreement"): a side is closed where heights.json `sides` gives C (bake/closed_sides.py), climbed where it gives
## L (a steep way, never closed), open otherwise. The client holds no closing rule of its own: no land measure, side fact, reading or
## exit decides here (tests/test_no_client_closing.py keeps them out). The edge is read once, in the frame of one room of it
## (owner_of()), from the letters of BOTH rooms of it; each room takes that answer, mirrored: UPPER for the room on top, LOWER for
## the one at the foot (which one is the land's fall across the side, an orientation, not a decision). A runtime layer (doors, levers,
## ferries opening or closing a side on top of the baked answer) plugs in at SideRuntime.
##
## A side of a room the land does not hold is NONE (no_land). RoomBorders.cliff_side() is "is this face my border" over it;
## tests/cliff_side_agreement_smoke.gd holds the client to the bake's letter and the two rooms of every edge to one answer.

enum Kind { NONE, UPPER, LOWER }

## What the side is, and why (a word for tests and reports: REASONS).
var kind: Kind = Kind.NONE
var reason: StringName = &"no_face"

const REASONS: Array[StringName] = [&"no_land", &"open", &"climb", &"bake_letter", &"bake_closed", &"runtime"]

## Where along a side the land is read, from its middle, and how many of those points must step for a face along the side
## (the border dressing's rim rule, RoomBorders.rim_rule(): a look, not the closed-side decision).
const CLIFF_ALONG: Array[float] = [-6.0, -3.0, 0.0, 3.0, 6.0]
const CLIFF_POINTS: int = 4
## How far in and across the side's line the fall is read to orient the edge (the across reach divided by the room's land scale).
const READ_INSIDE: float = 1.5
const READ_ACROSS: float = 2.5

## How far the land must step across a side for the rim rule (RoomBorders.rim_rule()) to read a rim there; the closed side itself is the bake's.
const LAND_STEP: float = 2.4

## A face closes a side only where it is steep (MAPEDIT.111-117: a 2.7 step on a walkable slope, 7649 east toward 7721, read as
## closed and lost its rocks): along a profile across the side, read every STEEP_DX, only the stretches whose land rises or falls by
## STEEP_SLOPE a unit at least make the face, and their sum is its height (steep_part()).
const STEEP_DX: float = 0.5
const STEEP_SLOPE: float = 1.0

## The room-frame outward normal of each side (west, north, east, south), as Chamber.normals.
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

func _init(made_kind: Kind = Kind.NONE, made_reason: StringName = &"no_face") -> void:
	kind = made_kind
	reason = made_reason

## Whether the side is a cliff at all (either room of it).
func cliff() -> bool:
	return kind != Kind.NONE

## The same edge as the room across reads it: UPPER and LOWER swap.
func mirrored() -> CliffSide:
	return CliffSide.new(Kind.LOWER if kind == Kind.UPPER else Kind.UPPER if kind == Kind.LOWER else Kind.NONE, reason)

## The classification of side `side` of room `id` (Grid.SIDES: 0 west, 1 north, 2 east, 3 south). `overlay` may be null (the
## readings then say nothing).
static func of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> CliffSide:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null or not catalogue.layout.ground.has_land():
		return CliffSide.new(Kind.NONE, &"no_land")
	var owner: Array = owner_of(catalogue, overlay, id, side)
	if owner.is_empty():
		return CliffSide.new(Kind.NONE, &"no_land")
	var owner_id: String = owner[0]
	var owner_side: int = owner[1]
	var read: CliffSide = _read(catalogue, owner_id, owner_side)
	read = SideRuntime.apply(catalogue, owner_id, owner_side, read)
	return read if owner_id == id else read.mirrored()

## The room and side the edge is read from: [id, side], or [] where neither room is one the land holds (surfaced()). Of two rooms
## that are each other's only room across, the land's (surfaced()) and of those the lesser id; where the room across is the only
## one but its own side holds others too, that room (its side is the longer, read whole), and none where the land does not hold
## it (a building's long side is its wall, whatever the rooms beside it); else the room itself. The same from either room.
static func owner_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Array:
	var layout: MapLayout = catalogue.layout
	var opposite: int = (side + 2) % 4
	var across: Array = layout.beside(id, side)
	var mine: bool = surfaced(catalogue, overlay, id)
	if across.size() == 1:
		var other: String = str(across[0])
		var theirs: bool = surfaced(catalogue, overlay, other)
		var back: Array = layout.beside(other, opposite)
		if back.size() > 1 and back.has(id):
			return [other, opposite] if theirs else []
		if back.size() == 1 and str(back[0]) == id:
			if mine and theirs:
				return [id, side] if id < other else [other, opposite]
			return [id, side] if mine else [other, opposite] if theirs else []
	return [id, side] if mine else []

## Whether the land holds room `id` and draws its ground (MapRoomView.surfaced, set the same way): not indoors, or a natural place
## under its shelter, and a room of the land (GroundHeight.land_holds()).
static func surfaced(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var indoor: bool = overlay != null and MapPresentation.is_indoor(catalogue, overlay, id)
	return (not indoor or not PlaceFloor.natural_terrain(catalogue, id).is_empty()) and catalogue.layout.ground.land_holds(id)

## The bake's letters, read in the frame of `id` (owner_of()'s): kind UPPER where `id` is the top. A climb letter on either room of
## the edge opens it; else a C letter on either closes it; else open.
static func _read(catalogue: MapCatalogue, id: String, side: int) -> CliffSide:
	var layout: MapLayout = catalogue.layout
	var pairs: Array = [[id, side]]
	for other: Variant in layout.beside(id, side):
		pairs.append([str(other), (side + 2) % 4])
	var closed: bool = false
	for pair: Array in pairs:
		var pair_room: String = pair[0]
		var pair_side: int = pair[1]
		var info: Dictionary = layout.story.side(pair_room, pair_side) if layout.story != null else {}
		if TypedRead.flag(info, "climb"):
			return CliffSide.new(Kind.NONE, &"climb")
		closed = closed or TypedRead.flag(info, "closed")
	# A water room's closed side (water_verdict R6, heights.json `closed`, also its letter C): the room across stands over the water, the
	# water room is the foot.
	for pair: Array in pairs:
		var pair_room: String = pair[0]
		var pair_side: int = pair[1]
		if layout.story != null and str(layout.story.baked(pair_room).get("closed", "")).contains(HeightStory.letter_of(pair_side)):
			return CliffSide.new(Kind.LOWER if pair_room == id else Kind.UPPER, &"bake_closed")
	if not closed:
		return CliffSide.new(Kind.NONE, &"open")
	return CliffSide.new(top_of(catalogue, id, side), &"bake_letter")

## Which room of a closed edge is the top: UPPER where the land falls from `id`'s side to across it (the sum over CLIFF_ALONG's points),
## LOWER where it rises. An orientation of the bake's closed side, not a reason to close one.
static func top_of(catalogue: MapCatalogue, id: String, side: int) -> Kind:
	var layout: MapLayout = catalogue.layout
	var ground: Callable = Placement.land_through(layout.ground, Vector3i.ZERO, RectIndex.room_transform(layout, id))
	var normal: Vector3 = NORMALS[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var line: Vector3 = normal * Grid.SIZE * 0.5
	var scale: float = land_scale(catalogue, id)
	var fall: float = 0.0
	for along: float in CLIFF_ALONG:
		var inside: float = ground.call(line - normal * READ_INSIDE + tangent * along)
		var across: float = ground.call(line + normal * READ_ACROSS / scale + tangent * along)
		fall += inside - across
	return Kind.UPPER if fall >= 0.0 else Kind.LOWER

## The scale a land room of a miniature (FEAT.118, GroundHeight.baked_land_room()) is drawn at, 1 for any other room: its levels
## are a storey at that scale apart, so the land closes its side by a step that much smaller (a 1.97 drop at 0.43 is the cliff
## between two of A Steep Slope's levels, MAPEDIT.127: "use cliff drops", not a line of boulders).
static func land_scale(catalogue: MapCatalogue, id: String) -> float:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null \
			or not catalogue.layout.ground.baked_land_room(id):
		return 1.0
	return minf(catalogue.layout.scale_of(id), 1.0)

## The steep part of the land's profile from `from` to `to` (both in the frame `ground` reads), read every STEEP_DX: the larger of
## what it rises and what it falls over the stretches at least `slope` (STEEP_SLOPE) steep. A slope gentler than that, however long,
## is none; and none where its first steep stretch is further than `begin` from `from`.
static func steep_part(ground: Callable, from: Vector3, to: Vector3, slope: float = STEEP_SLOPE, begin: float = INF) -> float:
	var length: float = from.distance_to(to)
	var count: int = maxi(1, ceili(length / STEEP_DX))
	var dx: float = length / count
	var rise: float = 0.0
	var fall: float = 0.0
	var last: float = ground.call(from)
	for i: int in range(1, count + 1):
		var h: float = ground.call(from.lerp(to, float(i) / count))
		var dh: float = h - last
		if absf(dh) >= slope * dx:
			if rise == 0.0 and fall == 0.0 and (i - 1) * dx > begin:
				return 0.0
			if dh > 0.0:
				rise += dh
			else:
				fall -= dh
		last = h
	return maxf(rise, fall)
