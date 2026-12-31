# tier: fast
extends "res://tests/test_support.gd"


const TOLERANCE: float = 0.1
var failed: bool = false
const SLOPE := Vector2(0.3, -0.15)

func ground(at: Vector3) -> float:
	return SLOPE.x * at.x + SLOPE.y * at.z + 0.2 * sin(at.x * 0.4)

func run() -> void:
	check("town" in ModelFooting.SETTLED and "village" in ModelFooting.SETTLED, "ModelFooting.SETTLED holds the town and the village")
	var icon := PortalIcon.new()
	root.add_child(icon)
	var yard := PlaneMesh.new()
	yard.size = Vector2.ONE * 14.0
	yard.subdivide_width = 12
	yard.subdivide_depth = 12
	var wall := BoxMesh.new()
	wall.size = Vector3(14.0, TownModel.WALL_HIGH, TownModel.WALL_THICK)
	wall.subdivide_width = 12
	icon.add_piece(made(yard), Transform3D.IDENTITY, StandardMaterial3D.new(), "Yard")
	icon.add_piece(made(wall), Transform3D(Basis.IDENTITY, Vector3(0.0, TownModel.WALL_HIGH * 0.5, -7.0)), StandardMaterial3D.new(), "Wall")
	icon.rotation.y = PI * 0.5
	icon.position = Vector3(5.0, 0.0, -3.0)
	var middle: float = ground(icon.position)
	var spot: Placement.Spot = Placement.spot(Callable(self, "ground"))
	spot.box = ModelFooting.bounds(icon)
	spot.level = middle - Placement.bottom_of(icon, spot.box) - Placement.DRAPE_SINK
	Placement.place(icon, spot, Placement.Footing.SINK)
	var tall_before: float = spot.box.size.y
	var most: float = Placement.drape(icon, icon.pieces, Callable(self, "ground"), middle, true)
	check(most > 1.0, "The slope bends the model: %.2f" % most)
	var first: Array = yard_gaps(icon)
	Placement.drape(icon, icon.pieces, Callable(self, "ground"), middle, true)
	var again: Array = yard_gaps(icon)
	check(int(first[0]) > 20, "The yard has vertices: %d" % int(first[0]))
	check(float(first[1]) <= TOLERANCE, "Every yard vertex lies on the land: worst %.3f" % float(first[1]))
	check(absf(float(again[1]) - float(first[1])) < 0.001, "A second drape bends from the model as built: %.3f, %.3f" % [float(first[1]), float(again[1])])
	var wall_top: float = -INF
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) != "Wall":
			continue
		for v: Vector3 in vertices_in_parent(icon, piece):
			wall_top = maxf(wall_top, v.y - ground(v))
	check(wall_top > TownModel.WALL_HIGH * 0.9 and wall_top < tall_before + TOLERANCE,
		"The walls stand their height over the land: %.2f (the model %.2f tall)" % [wall_top, tall_before])
	check(icon.has_meta(Placement.DRAPED), "The model says it is draped")
	check_cliff()
	end_test(1 if failed else 0)

func cliff(at: Vector3) -> float:
	return 6.0 if at.x > 0.5 else 0.0

func check_cliff() -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	var yard := PlaneMesh.new()
	yard.size = Vector2.ONE * 14.0
	yard.subdivide_width = 27
	yard.subdivide_depth = 27
	icon.add_piece(made(yard), Transform3D.IDENTITY, StandardMaterial3D.new(), "Yard")
	Placement.drape(icon, icon.pieces, Callable(self, "cliff"), 0.0, true)
	var spots: Array[Vector3] = vertices_in_parent(icon, icon.pieces[0])
	var steepest: float = 0.0
	var span := Vector2(INF, -INF)
	for spot: Vector3 in spots:
		span = Vector2(minf(span.x, spot.y), maxf(span.y, spot.y))
		for other: Vector3 in spots:
			var apart: float = Vector2(spot.x - other.x, spot.z - other.z).length()
			if apart > 1.0 and apart < 1.5:
				steepest = maxf(steepest, absf(spot.y - other.y) / apart)
	check(steepest <= Placement.BEND_LIMIT * 1.1, "A cliff bends the model no steeper than its limit allows: %.2f" % steepest)
	check(span.y - span.x > 5.5, "The model still climbs from the foot of the cliff to its top: %.2f" % (span.y - span.x))

func made(shape: PrimitiveMesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shape.get_mesh_arrays())
	return mesh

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
