class_name SlidingPanel
extends RefCounted

const LEAF: String = "sliding_panel"
const FACE := Color("a4bed6")
const EDGE := Color("b1c2ce")
const UNDERSIDE := Color("384752")
const ROUGHNESS: float = 0.5
const METALLIC: float = 0.5
const FOLD: float = 0.18
const FOLD_DEEP: float = 0.02

static func draws(lid: Dictionary) -> bool:
	return TypedRead.text(lid, "leaf") == LEAF

static func leaf(view: MapRoomView, hatch: Node3D, anchor: Dictionary) -> MeshInstance3D:
	var panel: Dictionary = TypedRead.dict(anchor, WayShape.PANEL)
	if panel.is_empty():
		WayLid.count(view, WayLid.UNBAKED)
		return null
	var spot: Vector3 = WayShape.point(anchor)
	var place := Transform3D(WayShape.back_of(anchor), Vector3(spot.x, TypedRead.num(panel, "top"), spot.z))
	var metal := MeshInstance3D.new()
	metal.mesh = mesh(TypedRead.num(panel, "side"), TypedRead.num(panel, "bevel"), TypedRead.num(panel, "thick"))
	var colours: Array[Color] = [FACE, EDGE, UNDERSIDE]
	for surface: int in colours.size():
		metal.set_surface_override_material(surface, MaterialLibrary.standard(colours[surface], ROUGHNESS, 0, METALLIC))
	hatch.add_child(metal)
	WayLid.hang_leaf(view, metal, hatch.transform.affine_inverse() * RoomGroundFrame.ground_node(view).transform * place,
		Vector3.FORWARD, Vector3.ZERO, Vector3.ONE, Transform3D.IDENTITY, 1.0)
	var door: Door = Door.of(metal)
	door.slide = Vector3.RIGHT * TypedRead.num(panel, "travel")
	door.fixed = true
	return metal

static func mesh(side: float, bevel: float, thick: float) -> Mesh:
	return ModelMeshes.of("sliding_panel|%.3f|%.3f|%.3f" % [side, bevel, thick], build.bind(side, bevel, thick))

static func build(side: float, bevel: float, thick: float) -> ArrayMesh:
	var half: float = side / 2.0
	var made := ArrayMesh.new()
	var face := _begun()
	_plate(face, half - bevel, 0.0, Vector3.UP)
	var edge := _begun()
	_skirt(edge, Vector2(half - bevel, 0.0), Vector2(half, -bevel))
	var under := _begun()
	_skirt(under, Vector2(half, -bevel), Vector2(half, -thick))
	_skirt(under, Vector2(half, -thick), Vector2(half - FOLD, -thick))
	_skirt(under, Vector2(half - FOLD, -thick), Vector2(half - FOLD, FOLD_DEEP - thick))
	_plate(under, half - FOLD, FOLD_DEEP - thick, Vector3.DOWN)
	for tool: SurfaceTool in [face, edge, under]:
		made = GpuReadback.made(tool, made)
	return made

static func _begun() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool

static func _plate(tool: SurfaceTool, half: float, height: float, normal: Vector3) -> void:
	_quad(tool, [Vector3(-half, height, -half), Vector3(half, height, -half), Vector3(half, height, half), Vector3(-half, height, half)], normal)

static func _skirt(tool: SurfaceTool, from: Vector2, to: Vector2) -> void:
	for turn: int in range(4):
		var basis := Basis(Vector3.UP, turn * PI / 2.0)
		var corners: Array[Vector3] = [Vector3(-from.x, from.y, from.x), Vector3(from.x, from.y, from.x), Vector3(to.x, to.y, to.x), Vector3(-to.x, to.y, to.x)]
		var run: Vector2 = to - from
		var normal: Vector3 = Vector3(0.0, run.x, -run.y).normalized()
		_quad(tool, corners.map(func(corner: Vector3) -> Vector3: return basis * corner), basis * normal)

static func _quad(tool: SurfaceTool, corners: Array, normal: Vector3) -> void:
	var p: Array[Vector3] = []
	p.assign(corners)
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(normal) > 0.0:
		order.reverse()
	for index: int in order:
		tool.set_normal(normal)
		tool.add_vertex(p[index])
