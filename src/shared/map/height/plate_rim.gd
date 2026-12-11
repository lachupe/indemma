class_name PlateRim
extends RefCounted

# The one place a plate's published rim is eased into a radius toward a bearing (BAKE.5 P1/P3). It stands in the map layer so that
# GroundHeight (edge_point) and RoomGround (holds, clip_slot) both reach it; tests/test_rim_easing_owner.py forbids a second copy.
# The bake publishes the rim itself (surface.json plates `rim`: bake/surface/surface_plates.py rim_of(), the plate's edge where plate_sd last
# crosses 0 at 32 bearings); the client only eases between those bearings and derives no rim of its own.

## The bearings of the bake's rim (bake/surface/surface_plates.py RIM_BEARINGS).
const BEARINGS: int = 32

## The radius toward `angle` (radians from east, counter clockwise) of a plate of published `rim` radii (evenly spaced bearings from east),
## eased linearly from one bearing to the next.
static func radius_toward(rim: PackedFloat32Array, angle: float) -> float:
	var count: int = rim.size()
	var turns: float = fposmod(angle, TAU) / (TAU / float(count))
	var first: int = int(floorf(turns)) % count
	return lerpf(rim[first], rim[(first + 1) % count], turns - floorf(turns))

static func plate_of(layout: MapLayout, id: String) -> Dictionary:
	var ground: GroundHeight = layout.ground
	if ground == null or not ground.owns_any() or ground.land.surface == null:
		return {}
	var entry: Variant = ground.land.surface.plates.get(id)
	return plate_from(entry if entry is Dictionary else {}, layout.centre_of(id))

static func plate_from(entry: Dictionary, centre: Vector2) -> Dictionary:
	var radii: Array = entry.get("rim", [])
	var at: Array = entry.get("c", [])
	if radii.size() == PlateRim.BEARINGS and at.size() == 2:
		var middle: Array = entry.get("middle", [centre.x, centre.y])
		return {"r": PackedFloat32Array(radii), "c": Vector2(float(at[0]) - float(middle[0]), float(at[1]) - float(middle[1])) * Grid.SIZE}
	var stub := PackedFloat32Array()
	stub.resize(PlateRim.BEARINGS)
	stub.fill(STUB_RADIUS)
	return {"r": stub, "c": Vector2.ZERO}

static func clip_slot(plate: Dictionary, at: Vector2) -> Vector2:
	var centre: Vector2 = plate["c"]
	var offset: Vector2 = at - centre
	var reach: float = maxf(PlateRim.radius_toward(plate["r"], offset.angle()) - RIM_MARGIN - PROP_RADIUS, 0.0)
	if offset.length() <= reach:
		return at
	return centre + offset.normalized() * reach

static func opening_on(plate: Dictionary, outline: Rect2) -> bool:
	var a: Vector2 = outline.position
	var b: Vector2 = outline.end
	for point: Vector2 in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), Vector2((a.x + b.x) * 0.5, a.y), Vector2(b.x, (a.y + b.y) * 0.5),
			Vector2((a.x + b.x) * 0.5, b.y), Vector2(a.x, (a.y + b.y) * 0.5)]:
		var edge: Vector2 = point - (plate["c"] as Vector2)
		if edge.length() + HOLE_MARGIN > PlateRim.radius_toward(plate["r"], edge.angle()):
			return false
	return true

const HOLE_MARGIN: float = 0.5

const PROP_RADIUS: float = 1.0

const RIM_MARGIN: float = 0.3

const STUB_RADIUS: float = 6.0
