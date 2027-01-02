# tier: fast
extends "res://tests/test_support.gd"

# A path's way-in marker is laid on the land piece by piece, never seated LEVEL on a foot of rock under its whole box (FIX.531, the
# screenshot check of 2026-11-16 at 110774 N and 11950 N: "a bare flat dark-grey slab strip along the north edge"; the signpost and the
# stone stand up to a cell apart, and the crag foot spanned them). On a made-up slope: PortalIcon.build_path() turned a little, SINK at the
# land under its origin and draped as ModelFooting.seat() lays DRAPED_MARKERS: no piece is a "Foot", and every piece's lowest vertex lies
# as far over the land under it as it stood over the marker's flat base as built (the cairn's top stone on the others, the rest on it).

const TOLERANCE: float = 0.1
const SLOPE := Vector2(0.35, -0.2)
const CLIFF: float = 12.0
const CLIFF_TOLERANCE: float = 0.7
var failed: bool = false
var cliff: float = 0.0

func ground(at: Vector3) -> float:
	return SLOPE.x * at.x + SLOPE.y * at.z + 0.3 * sin(at.x * 0.5) + cliff * clampf(at.x - 4.0, 0.0, 1.0)

func run() -> void:
	check("path" in ModelFooting.DRAPED_MARKERS, "ModelFooting.DRAPED_MARKERS names the path's marker")
	laid(TOLERANCE)
	cliff = CLIFF
	laid(CLIFF_TOLERANCE)
	end_test(1 if failed else 0)

func laid(tolerance: float) -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.build_path(16.0, 16.0, {})
	check(icon.pieces.size() >= 2, "The marker has pieces: %d" % icon.pieces.size())
	icon.rotation.y = 0.4
	icon.position = Vector3(4.0, 0.0, -2.0)
	var built: Dictionary = {}
	for piece: MeshInstance3D in icon.pieces:
		built[piece] = lowest(icon, piece, false)
	# As seat() lays a settled or draped model: SINK at the land under its origin, then each piece bent to the land under it.
	var middle: float = ground(icon.position)
	var spot: Placement.Spot = Placement.spot(Callable(self, "ground"))
	spot.box = ModelFooting.bounds(icon)
	spot.level = middle - Placement.bottom_of(icon, spot.box) - Placement.DRAPE_SINK
	spot.close_air = false
	Placement.place(icon, spot, Placement.Footing.SINK)
	Placement.drape(icon, icon.pieces, Callable(self, "ground"), middle)
	# Each piece's lowest vertex over the land, less its height over the base as built: one small sink for all (the slope is gone).
	var least: float = INF
	var most: float = -INF
	for piece: MeshInstance3D in icon.pieces:
		check(not Placement.is_foot(piece), "No piece of the marker is a foot of rock")
		var offset: float = lowest(icon, piece, true) - float(built[piece])
		least = minf(least, offset)
		most = maxf(most, offset)
	check(most - least <= tolerance, "Every piece stands on the land under it alike: offsets %.3f..%.3f" % [least, most])
	check(least >= -0.3 - tolerance and most <= tolerance, "... sunk a hair into it, never over it: %.3f..%.3f" % [least, most])
	icon.queue_free()

## The lowest vertex of `piece`: over the land under it (`on_land`), else its height in the icon's frame (the flat base as built).
func lowest(icon: PortalIcon, piece: MeshInstance3D, on_land: bool) -> float:
	var low: float = INF
	for surface: int in range(piece.mesh.get_surface_count()):
		for v: Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var in_icon: Vector3 = piece.transform * v
			var at: Vector3 = icon.transform * in_icon
			low = minf(low, at.y - ground(at) if on_land else in_icon.y)
	return low
