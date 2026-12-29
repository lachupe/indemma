extends RefCounted

const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const LINING := &"tower_lining"
const FOUNDATION := 0.35
const HALF := 1.86
const HEAD := 4.2
const BED := -0.16
const EDGE := MeshCarve.EDGE


static func fit(room: MapRoomView, holder: Node3D, drawn: MeshInstance3D) -> void:
	var source := drawn.mesh
	if ModelMeshes.is_stand_in(source) or room.shell_facts == null:
		return
	var placed := Transform3D(Basis(Vector3.UP, holder.rotation.y), Vector3.ZERO) * drawn.transform
	var ways: Array[Vector3] = []
	var volumes: Array[Array] = []
	for side: int in room.shell_facts.sides.size():
		if not TypedRead.flag(ShellFacts.whole_side(room.shell_facts.sides[side]), ShellFacts.OPENING):
			continue
		var out := (room.normals[side] * (Grid.SIZE * 0.5) + room.shell_facts.toward[side]).normalized()
		var right := Vector3.UP.cross(out)
		ways.append(out)
		volumes.append([Plane(out, ActiveArea.RADIUS), Plane(right, -HALF), Plane(-right, -HALF), Plane(Vector3.DOWN, -HEAD), Plane(Vector3.UP, BED * 0.5)])
	if ways.is_empty():
		return
	var key := "tower|%d|%s|%s" % [source.get_instance_id(), placed, ways]
	var cut := ModelMeshes.of(key, func() -> Mesh: return MeshCarve.carve(source, placed, volumes))
	drawn.mesh = cut
	for out: Vector3 in ways:
		var frame := Basis(Vector3.UP.cross(out), Vector3.UP, out)
		var into := Transform3D(frame.inverse(), Vector3.ZERO) * placed
		var stone := ModelMeshes.of("%s|%s" % [key, out], func() -> Mesh: return lining(cut, into))
		if stone != null:
			var surround := MeshInstance3D.new()
			surround.mesh = stone
			surround.set_meta(LINING, true)
			surround.material_override = Hall.stone()
			surround.transform = into.affine_inverse()
			drawn.add_child(surround)


static func lining(cut: Mesh, into: Transform3D) -> Mesh:
	var inner := INF
	var outer := -INF
	for surface: int in cut.get_surface_count():
		var vertices: PackedVector3Array = GpuReadback.arrays(cut, surface)[Mesh.ARRAY_VERTEX]
		var points: PackedVector3Array = into * vertices
		for point: Vector3 in points:
			if point.z <= ActiveArea.RADIUS or point.y < BED or point.y > HEAD + EDGE or absf(point.x) > HALF + EDGE:
				continue
			if absf(point.x) >= HALF - EDGE or point.y >= HEAD - EDGE:
				inner = minf(inner, point.z)
				outer = maxf(outer, point.z)
	if inner > outer:
		return null
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var depth := outer - inner + 0.52
	var middle := (inner + outer) * 0.5
	for hand: float in [-1.0, 1.0]:
		var x := hand * (HALF + 0.11)
		Hall.block(tool, Vector3(x, (HEAD + BED) * 0.5, middle), Vector3(0.62, HEAD - BED, depth), 0.74)
		for course: int in 2:
			var step := 0.18 * (course + 1)
			Hall.block(tool, Vector3(x - hand * step, HEAD - 0.69 + course * 0.27, middle), Vector3(0.64, 0.27, depth + step), 0.85 + course * 0.12)
	Hall.block(tool, Vector3(0, HEAD - 0.04, middle), Vector3(4.62, 0.5, depth + 0.4), 0.75)
	for face: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		var end := middle + face.z * depth * 0.5
		for hand: float in [-1.0, 1.0]:
			Hall.support(tool, Vector3(hand * (HALF + 0.14), BED, end), HEAD - 0.29 - BED, 0.86, 0.74, true, face)
		Hall.block(tool, Vector3(0, HEAD + 0.28, end), Vector3(4.94, 0.18, 0.84), 0.94)
		for mark: int in range(-2, 3):
			Hall.lozenge(tool, Vector3(mark * 0.83, HEAD - 0.04, end) + face * 0.2, face, 0.44)
	return GpuReadback.made(tool)
