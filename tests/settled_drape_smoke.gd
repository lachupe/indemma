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
	check_steep()
	check_levels()
	check_too_steep()
	check_one_house()
	check_gentle()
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

const SLAB := Vector3(14.0, 0.3, 14.0)
const HOUSE := Vector3(2.5, 2.0, 2.5)
const HOUSE_SIDE: float = 4.0

func steep(at: Vector3) -> float:
	return 0.5 * at.x + 0.15 * at.z

func too_steep(at: Vector3) -> float:
	return 1.5 * at.x

func gentle(at: Vector3) -> float:
	return 0.03 * at.x - 0.015 * at.z

func settlement(house_sides: PackedFloat32Array) -> PortalIcon:
	var tool := SurfaceTool.new()
	var slab := BoxMesh.new()
	slab.size = SLAB
	tool.append_from(slab, 0, Transform3D(Basis.IDENTITY, Vector3.UP * SLAB.y * 0.5))
	var house := BoxMesh.new()
	house.size = HOUSE
	for side: float in house_sides:
		tool.append_from(house, 0, Transform3D(Basis.IDENTITY, Vector3(side, SLAB.y + HOUSE.y * 0.5, side * 0.5)))
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.add_piece(GpuReadback.commit(tool), Transform3D.IDENTITY, StandardMaterial3D.new(), "Village")
	icon.rotation.y = PI * 0.5
	icon.position = Vector3(5.0, 1.0, -3.0)
	return icon

func drawn(icon: PortalIcon) -> PackedVector3Array:
	var found := PackedVector3Array()
	var body: MeshInstance3D = icon.pieces[0]
	for surface: int in range(body.mesh.get_surface_count()):
		var arrays: Array = body.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index: int in SettlementHouses.corner_indices(arrays):
			found.append(icon.transform * (body.transform * vertices[index]))
	return found

func check_steep() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(icon, icon.pieces, Callable(self, "steep"), 0.0, true)
	var corners: PackedVector3Array = drawn(icon)
	check(not corners.is_empty(), "Houses stand on the steep land")
	for side: float in [-HOUSE_SIDE, HOUSE_SIDE]:
		var middle: Vector3 = icon.transform * Vector3(side, 0.0, side * 0.5)
		var box := AABB()
		var count: int = 0
		for corner: Vector3 in corners:
			if absf(corner.x - middle.x) > HOUSE.x * 0.5 + 0.01 or absf(corner.z - middle.z) > HOUSE.z * 0.5 + 0.01:
				continue
			box = box.expand(corner) if count > 0 else AABB(corner, Vector3.ZERO)
			count += 1
		check(count >= 30, "The house at %.0f keeps its walls and roof: %d corners" % [side, count])
		check((box.size - HOUSE).length() < 0.01, "The house at %.0f is rigid and upright: %s" % [side, box.size])
		var lowest: float = steep(middle) - 0.5 * HOUSE.x * 0.5 - 0.15 * HOUSE.z * 0.5
		check(absf(box.position.y - lowest + Placement.DRAPE_SINK) < 0.01,
			"The house at %.0f stands on the lowest land under it: %.3f, land %.3f" % [side, box.position.y, lowest])
	for corner: Vector3 in corners:
		var in_model: Vector3 = icon.transform.affine_inverse() * corner
		var near: float = minf(absf(in_model.x - HOUSE_SIDE), absf(in_model.x + HOUSE_SIDE))
		check(near < HOUSE.x * 0.5 + 0.01, "No corner of the slab is left: %s" % in_model)
	Placement.drape(icon, icon.pieces, Callable(self, "steep"), 0.0, true)
	check(drawn(icon) == corners, "A second drape stands the houses from the model as built")
	Placement.drape(icon, icon.pieces, Callable(self, "gentle"), 0.0, true)
	check(drawn(icon).size() == 36 * 3, "On gentle land again the whole model is back")
	icon.free()

func mild(at: Vector3) -> float:
	return 0.2 * at.x

func check_levels() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	var body: MeshInstance3D = icon.pieces[0]
	var arrays: Array = GpuReadback.arrays(body.mesh, 0)
	var whole: PackedInt32Array = SettlementHouses.corner_indices(arrays)
	arrays[Mesh.ARRAY_INDEX] = whole
	var lighter := whole.slice(0, 18)
	lighter.append_array(whole.slice(36, 54))
	lighter.append_array(whole.slice(72, 90))
	var leveled := ArrayMesh.new()
	GpuReadback.add_surface(leveled, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {4.0: lighter})
	body.mesh = leveled
	var land: PackedFloat32Array = Placement.land_under(Placement.drape_extent(icon, icon.pieces), Callable(self, "mild"))
	check(Placement.span_of(land) > Placement.STEEP_SPAN and Placement.span_of(land) < 7.0, "The mild slope drops a few units: %.2f" % Placement.span_of(land))
	Placement.drape(icon, icon.pieces, Callable(self, "mild"), 0.0, true)
	check(drawn(icon).size() == 60, "On a mild slope both houses stand without their slab and undersides: %d corners" % drawn(icon).size())
	var held: Dictionary = GpuReadback.held_levels(body.mesh as ArrayMesh, 0)
	check(held.keys() == [4.0], "The standing houses keep their lighter level: %s" % [held.keys()])
	var kept: PackedInt32Array = held.get(4.0, PackedInt32Array())
	check(kept == lighter.slice(18), "The lighter level holds the houses alone: %d corners" % kept.size())
	Placement.drape(icon, icon.pieces, Callable(self, "mild"), 0.0, true, true)
	check(drawn(icon).size() == 36 * 3, "A town, joined by its paving, keeps its ground on the same slope")
	icon.free()

func check_too_steep() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(icon, icon.pieces, Callable(self, "too_steep"), 0.0, true)
	var corners: PackedVector3Array = drawn(icon)
	check(corners.size() == 36 * 2, "No house is left out where the land is too steep: %d corners" % corners.size())
	for side: float in [-HOUSE_SIDE, HOUSE_SIDE]:
		var middle: Vector3 = icon.transform * Vector3(side, 0.0, side * 0.5)
		var box := AABB()
		var count: int = 0
		for corner: Vector3 in corners:
			if Vector2(corner.x - middle.x, corner.z - middle.z).length() > HOUSE.x:
				continue
			box = box.expand(corner) if count > 0 else AABB(corner, Vector3.ZERO)
			count += 1
		check((box.size - HOUSE).length() < 0.01, "The house at %.0f is neither bent nor shrunk where shrinking gains nothing: %s" % [side, box.size])
		var highest: float = too_steep(box.end)
		check(absf(box.position.y - highest + SettlementHouses.HIDES * HOUSE.y + Placement.DRAPE_SINK) < 0.01,
			"The house at %.0f shows over the high side of its land: %.3f" % [side, box.position.y])
	icon.free()
	check_squeezed()

func shelf(at: Vector3) -> float:
	return 4.0 * maxf(at.z - 0.5, 0.0)

func check_squeezed() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(icon, icon.pieces, Callable(self, "shelf"), 0.0, true)
	var corners: PackedVector3Array = drawn(icon)
	check(corners.size() == 36 * 2, "Both houses stand in the part of the room that holds them: %d corners" % corners.size())
	var box := AABB(corners[0], Vector3.ZERO)
	for corner: Vector3 in corners:
		box = box.expand(corner)
	var least: float = SettlementHouses.DOOR_OF_FIGURE * EntityView.HEIGHT / (SettlementHouses.DOOR_OF_HOUSE * HOUSE.y)
	check(absf(box.size.y - HOUSE.y * least) < 0.01, "The village shrinks, both houses alike and upright on flat land: %s" % box.size)
	check(box.end.z <= 0.5, "The village moved off the steep land: %.2f" % box.end.z)
	icon.free()

func check_one_house() -> void:
	var limited: PortalIcon = settlement(PackedFloat32Array([HOUSE_SIDE]))
	Placement.drape(limited, limited.pieces, Callable(self, "steep"), 0.0, true)
	check(drawn(limited).size() == 36 * 2, "A model of one house keeps its ground on steep land")
	limited.free()

func check_gentle() -> void:
	var limited: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	var plain: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(limited, limited.pieces, Callable(self, "gentle"), 0.0, true)
	Placement.drape(plain, plain.pieces, Callable(self, "gentle"), 0.0)
	check(limited.pieces[0].mesh.surface_get_arrays(0) == plain.pieces[0].mesh.surface_get_arrays(0),
		"On gentle land a settlement bends as every draped model does")
	limited.free()
	plain.free()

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
