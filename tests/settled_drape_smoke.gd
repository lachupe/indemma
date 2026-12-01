# tier: fast
extends "res://tests/test_support.gd"

# A whole settlement's model sits in the land, never on a plinth (FIX.308, the user, 2026-10-28: "The city icon sits on this bulky
# thermopaste like glue strip"): Placement.drape() on a made-up slope. A walled town (TownModel.walled(), as PortalIcon builds the
# "town" icon) turned a quarter, SINK at the land under its middle, then draped: every vertex of its lowest layer (the yard) lies within
# TOLERANCE of the land under it, its walls keep their height over the land, a second drape bends from the model as built (never
# twice), and ModelFooting.SETTLED names the town and the village. The real map's icons: placement_contract_smoke (judge_settled()).

const TOLERANCE: float = 0.1
var failed: bool = false
const SLOPE := Vector2(0.3, -0.15)

func ground(at: Vector3) -> float:
	return SLOPE.x * at.x + SLOPE.y * at.z + 0.2 * sin(at.x * 0.4)

func run() -> void:
	check("town" in ModelFooting.SETTLED and "village" in ModelFooting.SETTLED, "ModelFooting.SETTLED holds the town and the village")
	var icon := PortalIcon.new()
	root.add_child(icon)
	for part: Array in TownModel.walled(16.0, 16.0, {}, "settled-drape"):
		icon.add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
	icon.rotation.y = PI * 0.5
	icon.position = Vector3(5.0, 0.0, -3.0)
	var middle: float = ground(icon.position)
	var spot: Placement.Spot = Placement.spot(Callable(self, "ground"))
	spot.box = ModelFooting.bounds(icon)
	spot.level = middle - Placement.bottom_of(icon, spot.box) - Placement.DRAPE_SINK
	Placement.place(icon, spot, Placement.Footing.SINK)
	var tall_before: float = spot.box.size.y
	var most: float = Placement.drape(icon, icon.pieces, Callable(self, "ground"), middle)
	check(most > 1.0, "The slope bends the model: %.2f" % most)
	var first: Array = yard_gaps(icon)
	Placement.drape(icon, icon.pieces, Callable(self, "ground"), middle)
	var again: Array = yard_gaps(icon)
	check(int(first[0]) > 20, "The yard has vertices: %d" % int(first[0]))
	check(float(first[1]) <= TOLERANCE, "Every yard vertex lies on the land: worst %.3f" % float(first[1]))
	check(absf(float(again[1]) - float(first[1])) < 0.001, "A second drape bends from the model as built: %.3f, %.3f" % [float(first[1]), float(again[1])])
	# The walls keep their height over the land: their highest vertex over the land under it is the wall's height, give or take.
	var wall_top: float = -INF
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) != "Wall":
			continue
		for v: Vector3 in vertices_in_parent(icon, piece):
			wall_top = maxf(wall_top, v.y - ground(v))
	check(wall_top > TownModel.WALL_HIGH * 0.9 and wall_top < tall_before + TOLERANCE,
		"The walls stand their height over the land: %.2f (the model %.2f tall)" % [wall_top, tall_before])
	check(icon.has_meta(Placement.DRAPED), "The model says it is draped")
	end_test(1 if failed else 0)

## The yard's vertices (its piece "Yard"): how many, and the most any lies off the land under it.
func yard_gaps(icon: PortalIcon) -> Array:
	var count: int = 0
	var worst: float = 0.0
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) != "Yard":
			continue
		for v: Vector3 in vertices_in_parent(icon, piece):
			count += 1
			worst = maxf(worst, absf(v.y - ground(v)))
	return [count, worst]

func vertices_in_parent(icon: PortalIcon, piece: MeshInstance3D) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for surface: int in range(piece.mesh.get_surface_count()):
		for v: Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			found.append(icon.transform * (piece.transform * v))
	return found
