class_name PlateRim
extends RefCounted

# The one place a plate's published rim is eased into a radius toward a bearing (BAKE.5 P1/P3). It stands in the map layer so that
# GroundHeight (edge_point) and RoomGround (holds, clip_slot) both reach it; tests/test_rim_easing_owner.py forbids a second copy.
# The bake publishes the rim itself (surface.json plates `rim`: bake/surface_plates.py rim_of(), the plate's edge where plate_sd last
# crosses 0 at 32 bearings); the client only eases between those bearings and derives no rim of its own.

## The bearings of the bake's rim (bake/surface_plates.py RIM_BEARINGS).
const BEARINGS: int = 32

## The radius toward `angle` (radians from east, counter clockwise) of a plate of published `rim` radii (evenly spaced bearings from east),
## eased linearly from one bearing to the next.
static func radius_toward(rim: PackedFloat32Array, angle: float) -> float:
	var count: int = rim.size()
	var turns: float = fposmod(angle, TAU) / (TAU / float(count))
	var first: int = int(floorf(turns)) % count
	return lerpf(rim[first], rim[(first + 1) % count], turns - floorf(turns))
