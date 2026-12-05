class_name CliffSide
extends RefCounted


enum Kind { NONE, UPPER, LOWER }

var kind: Kind = Kind.NONE
var reason: StringName = &"no_face"

const REASONS: Array[StringName] = [&"no_land", &"open", &"climb", &"bake_letter", &"bake_closed", &"runtime"]

const CLIFF_ALONG: Array[float] = [-6.0, -3.0, 0.0, 3.0, 6.0]
const CLIFF_POINTS: int = 4
const READ_INSIDE: float = 1.5
const READ_ACROSS: float = 2.5

const LAND_STEP: float = 2.4

const STEEP_DX: float = 0.5
const STEEP_SLOPE: float = 1.0

const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

func _init(made_kind: Kind = Kind.NONE, made_reason: StringName = &"no_face") -> void:
	kind = made_kind
	reason = made_reason

func cliff() -> bool:
	return kind != Kind.NONE

func mirrored() -> CliffSide:
	return CliffSide.new(Kind.LOWER if kind == Kind.UPPER else Kind.UPPER if kind == Kind.LOWER else Kind.NONE, reason)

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

static func surfaced(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	return catalogue.layout.ground.surfaced(id)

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
	for pair: Array in pairs:
		var pair_room: String = pair[0]
		var pair_side: int = pair[1]
		if layout.story != null and str(layout.story.baked(pair_room).get("closed", "")).contains(HeightStory.letter_of(pair_side)):
			return CliffSide.new(Kind.LOWER if pair_room == id else Kind.UPPER, &"bake_closed")
	if not closed:
		return CliffSide.new(Kind.NONE, &"open")
	return CliffSide.new(top_of(catalogue, id, side), &"bake_letter")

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

static func land_scale(catalogue: MapCatalogue, id: String) -> float:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null \
			or not catalogue.layout.ground.baked_land_room(id):
		return 1.0
	return minf(catalogue.layout.scale_of(id), 1.0)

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
