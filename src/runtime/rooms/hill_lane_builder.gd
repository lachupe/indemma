class_name HillLaneBuilder
extends RefCounted

const PIECE: String = "lane"
const KERB_TOP: float = 0.12
const VERGE_SINK: float = 0.2
const TREAD_LAP: float = 0.02

static func build(view: MapRoomView, land: Node3D, way: Dictionary) -> Node3D:
	var layout: MapLayout = view.room_build.catalogue.layout
	var stairs: Array[PackedVector3Array] = []
	for stair: PackedVector3Array in TypedRead.arr(way, "stairs"):
		stairs.append(WayShape.local_points(layout, view.id, stair))
	var verges: Array[PackedVector3Array] = []
	for run: Array in TypedRead.arr(way, "gravel"):
		for side: PackedVector3Array in run:
			verges.append(WayShape.local_points(layout, view.id, side))
	return laid(land, verges, stairs, TypedRead.num(way, "width"), view.kit_tint)

static func laid(land: Node3D, verges: Array[PackedVector3Array], stairs: Array[PackedVector3Array], width: float, tint: Color) -> Node3D:
	var node := Node3D.new()
	node.name = "GroundWay"
	node.set_meta("piece", PIECE)
	land.add_child(node)
	var gravel := SurfaceTool.new()
	gravel.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: int in range(0, verges.size(), 2):
		ribbon(gravel, verges[at], verges[at + 1])
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone.set_smooth_group(-1)
	for stair: PackedVector3Array in stairs:
		flight(stone, stair, width)
	add_part(node, "Gravel", gravel, WayMaterial.plain(tint, WayMaterial.GRAVEL))
	add_part(node, "Stairs", stone, WayMaterial.plain(tint, WayMaterial.STONE))
	return node

static func add_part(node: Node3D, part: String, tool: SurfaceTool, material: ShaderMaterial) -> void:
	tool.generate_normals()
	var mesh: ArrayMesh = GpuReadback.made(tool)
	if mesh.get_surface_count() == 0:
		return
	var shown := MeshInstance3D.new()
	shown.name = part
	shown.mesh = mesh
	shown.material_override = material
	DrawReach.none(shown)
	node.add_child(shown)

static func ribbon(tool: SurfaceTool, left: PackedVector3Array, right: PackedVector3Array) -> void:
	var lift: Vector3 = Vector3.UP * SurfaceRank.offset(SurfaceRank.Layer.TRACK)
	var sink: Vector3 = Vector3.DOWN * VERGE_SINK
	tool.set_color(WayPalette.GRAVEL)
	for i: int in left.size() - 1:
		tool.set_smooth_group(0)
		quad(tool, left[i] + lift, left[i + 1] + lift, right[i + 1] + lift, right[i] + lift)
		tool.set_smooth_group(1)
		quad(tool, left[i] + sink, left[i + 1] + sink, left[i + 1] + lift, left[i] + lift)
		quad(tool, right[i + 1] + sink, right[i] + sink, right[i] + lift, right[i + 1] + lift)

static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(corner)

static func flight(tool: SurfaceTool, risers: PackedVector3Array, width: float) -> void:
	var lift: float = SurfaceRank.offset(SurfaceRank.Layer.TRACK)
	var kerb: float = WayShape.lane_edge()
	for i: int in risers.size() - 1:
		var foot: Vector3 = risers[i]
		var head: Vector3 = risers[i + 1]
		var along := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
		var across: Vector3 = Vector3(-along.z, 0.0, along.x).normalized()
		slab(tool, foot, head, Vector3.ZERO, width, head.y + lift, WayPalette.PALE_TREAD.darkened(0.03 * (i % 2)))
		for side: float in [-1.0, 1.0]:
			slab(tool, foot, head, across * side * (width + kerb) * 0.5, kerb, head.y + lift + KERB_TOP, WayPalette.PALE_STONE)

static func slab(tool: SurfaceTool, foot: Vector3, head: Vector3, aside: Vector3, width: float, top: float, colour: Color) -> void:
	var low: float = foot.y - GroundWayBuilder.SINK
	var along := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
	var middle: Vector3 = (foot + head) * 0.5 + aside
	middle.y = (top + low) * 0.5
	GroundWayBuilder.box(tool, middle, along, Vector3(width, top - low, along.length() + TREAD_LAP), colour)
