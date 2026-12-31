extends RefCounted
const LapSpy_tower_passages = preload("res://tools/lap_spy.gd")

const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const LINING := &"tower_lining"
const FOUNDATION := 0.35
const HALF := 1.86
const HEAD := 4.2
const BED := -0.16
const EDGE := MeshCarve.EDGE


static func fit(room: MapRoomView, holder: Node3D, drawn: MeshInstance3D) -> void:
	LapSpy_tower_passages.lap("tower_passages:13")
	var source := drawn.mesh
	LapSpy_tower_passages.lap("tower_passages:14")
	if ModelMeshes.is_stand_in(source) or room.shell_facts == null:
		LapSpy_tower_passages.lap("tower_passages:15")
		return
	LapSpy_tower_passages.lap("tower_passages:16")
	var placed := Transform3D(Basis(Vector3.UP, holder.rotation.y), Vector3.ZERO) * drawn.transform
	LapSpy_tower_passages.lap("tower_passages:17")
	var ways: Array[Vector3] = []
	LapSpy_tower_passages.lap("tower_passages:18")
	var volumes: Array[Array] = []
	LapSpy_tower_passages.lap("tower_passages:19")
	for side: int in room.shell_facts.sides.size():
		LapSpy_tower_passages.lap("tower_passages:20")
		if not TypedRead.flag(ShellFacts.whole_side(room.shell_facts.sides[side]), ShellFacts.OPENING):
			LapSpy_tower_passages.lap("tower_passages:21")
			continue
		LapSpy_tower_passages.lap("tower_passages:22")
		var out := (room.normals[side] * (Grid.SIZE * 0.5) + room.shell_facts.toward[side]).normalized()
		LapSpy_tower_passages.lap("tower_passages:23")
		var right := Vector3.UP.cross(out)
		LapSpy_tower_passages.lap("tower_passages:24")
		ways.append(out)
		LapSpy_tower_passages.lap("tower_passages:25")
		volumes.append([Plane(out, ActiveArea.RADIUS), Plane(right, -HALF), Plane(-right, -HALF), Plane(Vector3.DOWN, -HEAD), Plane(Vector3.UP, BED * 0.5)])
	LapSpy_tower_passages.lap("tower_passages:26")
	if ways.is_empty():
		LapSpy_tower_passages.lap("tower_passages:27")
		return
	LapSpy_tower_passages.lap("tower_passages:28")
	var key := "tower|%d|%s|%s" % [source.get_instance_id(), placed, ways]
	LapSpy_tower_passages.lap("tower_passages:29")
	var cut := ModelMeshes.of(key, func() -> Mesh: return MeshCarve.carve(source, placed, volumes))
	LapSpy_tower_passages.lap("tower_passages:30")
	drawn.mesh = cut
	LapSpy_tower_passages.lap("tower_passages:31")
	for out: Vector3 in ways:
		LapSpy_tower_passages.lap("tower_passages:32")
		var frame := Basis(Vector3.UP.cross(out), Vector3.UP, out)
		LapSpy_tower_passages.lap("tower_passages:33")
		var into := Transform3D(frame.inverse(), Vector3.ZERO) * placed
		LapSpy_tower_passages.lap("tower_passages:34")
		var stone := ModelMeshes.of("%s|%s" % [key, out], func() -> Mesh: return lining(cut, into))
		LapSpy_tower_passages.lap("tower_passages:35")
		if stone != null:
			LapSpy_tower_passages.lap("tower_passages:36")
			var surround := MeshInstance3D.new()
			LapSpy_tower_passages.lap("tower_passages:37")
			surround.mesh = stone
			LapSpy_tower_passages.lap("tower_passages:38")
			surround.set_meta(LINING, true)
			LapSpy_tower_passages.lap("tower_passages:39")
			surround.material_override = Hall.stone()
			LapSpy_tower_passages.lap("tower_passages:40")
			surround.transform = into.affine_inverse()
			LapSpy_tower_passages.lap("tower_passages:41")
			drawn.add_child(surround)


static func lining(cut: Mesh, into: Transform3D) -> Mesh:
	LapSpy_tower_passages.lap("tower_passages:45")
	var inner := INF
	LapSpy_tower_passages.lap("tower_passages:46")
	var outer := -INF
	LapSpy_tower_passages.lap("tower_passages:47")
	for surface: int in cut.get_surface_count():
		LapSpy_tower_passages.lap("tower_passages:48")
		var vertices: PackedVector3Array = GpuReadback.arrays(cut, surface)[Mesh.ARRAY_VERTEX]
		LapSpy_tower_passages.lap("tower_passages:49")
		var points: PackedVector3Array = into * vertices
		LapSpy_tower_passages.lap("tower_passages:50")
		for point: Vector3 in points:
			LapSpy_tower_passages.lap("tower_passages:51")
			if point.z <= ActiveArea.RADIUS or point.y < BED or point.y > HEAD + EDGE or absf(point.x) > HALF + EDGE:
				LapSpy_tower_passages.lap("tower_passages:52")
				continue
			LapSpy_tower_passages.lap("tower_passages:53")
			if absf(point.x) >= HALF - EDGE or point.y >= HEAD - EDGE:
				LapSpy_tower_passages.lap("tower_passages:54")
				inner = minf(inner, point.z)
				LapSpy_tower_passages.lap("tower_passages:55")
				outer = maxf(outer, point.z)
	LapSpy_tower_passages.lap("tower_passages:56")
	if inner > outer:
		LapSpy_tower_passages.lap("tower_passages:57")
		return null
	LapSpy_tower_passages.lap("tower_passages:58")
	var tool := SurfaceTool.new()
	LapSpy_tower_passages.lap("tower_passages:59")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_tower_passages.lap("tower_passages:60")
	var depth := outer - inner + 0.52
	LapSpy_tower_passages.lap("tower_passages:61")
	var middle := (inner + outer) * 0.5
	LapSpy_tower_passages.lap("tower_passages:62")
	for hand: float in [-1.0, 1.0]:
		LapSpy_tower_passages.lap("tower_passages:63")
		var x := hand * (HALF + 0.11)
		LapSpy_tower_passages.lap("tower_passages:64")
		Hall.block(tool, Vector3(x, (HEAD + BED) * 0.5, middle), Vector3(0.62, HEAD - BED, depth), 0.74)
		LapSpy_tower_passages.lap("tower_passages:65")
		for course: int in 2:
			LapSpy_tower_passages.lap("tower_passages:66")
			var step := 0.18 * (course + 1)
			LapSpy_tower_passages.lap("tower_passages:67")
			Hall.block(tool, Vector3(x - hand * step, HEAD - 0.69 + course * 0.27, middle), Vector3(0.64, 0.27, depth + step), 0.85 + course * 0.12)
	LapSpy_tower_passages.lap("tower_passages:68")
	Hall.block(tool, Vector3(0, HEAD - 0.04, middle), Vector3(4.62, 0.5, depth + 0.4), 0.75)
	LapSpy_tower_passages.lap("tower_passages:69")
	for face: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		LapSpy_tower_passages.lap("tower_passages:70")
		var end := middle + face.z * depth * 0.5
		LapSpy_tower_passages.lap("tower_passages:71")
		for hand: float in [-1.0, 1.0]:
			LapSpy_tower_passages.lap("tower_passages:72")
			Hall.support(tool, Vector3(hand * (HALF + 0.14), BED, end), HEAD - 0.29 - BED, 0.86, 0.74, true, face)
		LapSpy_tower_passages.lap("tower_passages:73")
		Hall.block(tool, Vector3(0, HEAD + 0.28, end), Vector3(4.94, 0.18, 0.84), 0.94)
		LapSpy_tower_passages.lap("tower_passages:74")
		Hall.block(tool, Vector3(0, HEAD + 0.16, end) + face * 0.39, Vector3(3.9, 0.06, 0.1), 0.56)
	LapSpy_tower_passages.lap("tower_passages:75")
	return GpuReadback.made(tool)
