class_name WaterArch
extends RefCounted

const YAW: Dictionary[String, float] = {"north": 0.0, "west": PI * 0.5, "south": PI, "east": -PI * 0.5}
const STEPS: int = 16
const SPRING_LEAST: float = 0.1
const DARK_BACK: float = 0.3
const DARK_OVER_WATER: float = 0.03

static func stand(holder: Node3D, row: Dictionary, foot: float) -> void:
	var way := TypedRead.dict(row, "waterway")
	var levels := TypedRead.arr(way, "levels")
	for raw: Variant in TypedRead.arr(way, "openings"):
		var opening: Dictionary = raw
		var wall := TypedRead.dict(opening, "wall")
		if wall.is_empty():
			continue
		var at := TypedRead.arr(wall, "at")
		var node := Node3D.new()
		node.name = "WaterArch%s" % str(opening["side"]).capitalize()
		node.transform = Transform3D(Basis(Vector3.UP, YAW[str(opening["side"])]), Vector3(-float(at[0]), 0.0, float(at[1])))
		var water := float(levels[TypedRead.int_val(opening["vertex"])]) - float(row["level"])
		var masonry := HouseKitCrown.material_for("rubble", "82786a")
		var arch := MeshInstance3D.new()
		arch.name = "Arch"
		arch.mesh = arch_mesh(wall, foot, water, TypedRead.num(opening, "crown"))
		arch.material_override = masonry
		arch.set_meta("opaque_material", masonry)
		node.add_child(arch)
		if opening.has("portal"):
			node.add_child(dark(wall, water, TypedRead.num(opening, "crown")))
		holder.add_child(node)

static func dark(wall: Dictionary, water: float, crown: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Dark"
	var back := -TypedRead.num(wall, "depth") * DARK_BACK
	node.mesh = OpeningDark.arch_fan(Vector3(0.0, water + DARK_OVER_WATER, back), Vector3.BACK, TypedRead.num(wall, "half") * 1.15, crown * 1.15)
	node.material_override = OpeningDark.fan()
	DrawReach.none(node)
	return node

static func intrados(half: float, water: float, crown: float) -> PackedVector2Array:
	var rise := minf(half, crown - SPRING_LEAST)
	var spring := water + crown - rise
	var points := PackedVector2Array()
	for k: int in range(STEPS + 1):
		var a := PI * float(k) / STEPS
		points.append(Vector2(-cos(a) * half, spring + sin(a) * rise))
	return points

static func arch_mesh(wall: Dictionary, foot: float, water: float, crown: float) -> ArrayMesh:
	var half := TypedRead.num(wall, "half")
	var frame := TypedRead.num(wall, "frame")
	var top := TypedRead.num(wall, "top")
	var z := TypedRead.num(wall, "depth") * 0.5
	var curve := intrados(half, water, crown)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var outer := frame * side
		var inner := half * side
		var x0 := minf(outer, inner)
		HouseKitCrown._append_box(tool, Vector3(frame - half, top - foot, z * 2.0), Transform3D(Basis.IDENTITY, Vector3(x0 + (frame - half) * 0.5, (foot + top) * 0.5, 0.0)))
	for k: int in range(STEPS):
		var a := curve[k]
		var b := curve[k + 1]
		for face: float in [-1.0, 1.0]:
			var p0 := Vector3(a.x, a.y, z * face)
			var p1 := Vector3(b.x, b.y, z * face)
			var p2 := Vector3(b.x, top, z * face)
			var p3 := Vector3(a.x, top, z * face)
			if face > 0.0:
				HouseKitCrown._emit_quad(tool, p0, p1, p2, p3, Vector3.BACK)
			else:
				HouseKitCrown._emit_quad(tool, p1, p0, p3, p2, Vector3.FORWARD)
		var down := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
		HouseKitCrown._emit_quad(tool, Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z), down)
		HouseKitCrown._emit_quad(tool, Vector3(a.x, top, z), Vector3(b.x, top, z), Vector3(b.x, top, -z), Vector3(a.x, top, -z), Vector3.UP)
	return GpuReadback.made(tool)
