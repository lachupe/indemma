class_name HillLaneBuilder
extends RefCounted
const LapSpy_hill_lane_builder = preload("res://tools/lap_spy.gd")

const PIECE: String = "lane"
const KERB_TOP: float = 0.12
const VERGE_SINK: float = 0.2
const TREAD_LAP: float = 0.02

static func build(view: MapRoomView, land: Node3D, way: Dictionary) -> Node3D:
	LapSpy_hill_lane_builder.lap("hill_lane_builder:10")
	var layout: MapLayout = view.room_build.catalogue.layout
	LapSpy_hill_lane_builder.lap("hill_lane_builder:11")
	var stairs: Array[PackedVector3Array] = []
	LapSpy_hill_lane_builder.lap("hill_lane_builder:12")
	for stair: PackedVector3Array in TypedRead.arr(way, "stairs"):
		LapSpy_hill_lane_builder.lap("hill_lane_builder:13")
		stairs.append(WayShape.local_points(layout, view.id, stair))
	LapSpy_hill_lane_builder.lap("hill_lane_builder:14")
	var verges: Array[PackedVector3Array] = []
	LapSpy_hill_lane_builder.lap("hill_lane_builder:15")
	for run: Array in TypedRead.arr(way, "gravel"):
		LapSpy_hill_lane_builder.lap("hill_lane_builder:16")
		for side: PackedVector3Array in run:
			LapSpy_hill_lane_builder.lap("hill_lane_builder:17")
			verges.append(WayShape.local_points(layout, view.id, side))
	LapSpy_hill_lane_builder.lap("hill_lane_builder:18")
	return laid(land, verges, stairs, TypedRead.num(way, "width"), view.kit_tint)

static func laid(land: Node3D, verges: Array[PackedVector3Array], stairs: Array[PackedVector3Array], width: float, tint: Color) -> Node3D:
	LapSpy_hill_lane_builder.lap("hill_lane_builder:21")
	var node := Node3D.new()
	LapSpy_hill_lane_builder.lap("hill_lane_builder:22")
	node.name = "GroundWay"
	LapSpy_hill_lane_builder.lap("hill_lane_builder:23")
	node.set_meta("piece", PIECE)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:24")
	land.add_child(node)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:25")
	var gravel := SurfaceTool.new()
	LapSpy_hill_lane_builder.lap("hill_lane_builder:26")
	gravel.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:27")
	for at: int in range(0, verges.size(), 2):
		LapSpy_hill_lane_builder.lap("hill_lane_builder:28")
		ribbon(gravel, verges[at], verges[at + 1])
	LapSpy_hill_lane_builder.lap("hill_lane_builder:29")
	var stone := SurfaceTool.new()
	LapSpy_hill_lane_builder.lap("hill_lane_builder:30")
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:31")
	stone.set_smooth_group(-1)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:32")
	for stair: PackedVector3Array in stairs:
		LapSpy_hill_lane_builder.lap("hill_lane_builder:33")
		flight(stone, stair, width)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:34")
	add_part(node, "Gravel", gravel, WayMaterial.plain(tint, WayMaterial.GRAVEL))
	LapSpy_hill_lane_builder.lap("hill_lane_builder:35")
	add_part(node, "Stairs", stone, WayMaterial.plain(tint, WayMaterial.STONE))
	LapSpy_hill_lane_builder.lap("hill_lane_builder:36")
	return node

static func add_part(node: Node3D, part: String, tool: SurfaceTool, material: ShaderMaterial) -> void:
	LapSpy_hill_lane_builder.lap("hill_lane_builder:39")
	tool.generate_normals()
	LapSpy_hill_lane_builder.lap("hill_lane_builder:40")
	var mesh: ArrayMesh = GpuReadback.made(tool)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:41")
	if mesh.get_surface_count() == 0:
		LapSpy_hill_lane_builder.lap("hill_lane_builder:42")
		return
	LapSpy_hill_lane_builder.lap("hill_lane_builder:43")
	var shown := MeshInstance3D.new()
	LapSpy_hill_lane_builder.lap("hill_lane_builder:44")
	shown.name = part
	LapSpy_hill_lane_builder.lap("hill_lane_builder:45")
	shown.mesh = mesh
	LapSpy_hill_lane_builder.lap("hill_lane_builder:46")
	shown.material_override = material
	LapSpy_hill_lane_builder.lap("hill_lane_builder:47")
	DrawReach.none(shown)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:48")
	node.add_child(shown)

static func ribbon(tool: SurfaceTool, left: PackedVector3Array, right: PackedVector3Array) -> void:
	LapSpy_hill_lane_builder.lap("hill_lane_builder:51")
	var lift: Vector3 = Vector3.UP * SurfaceRank.offset(SurfaceRank.Layer.TRACK)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:52")
	var sink: Vector3 = Vector3.DOWN * VERGE_SINK
	LapSpy_hill_lane_builder.lap("hill_lane_builder:53")
	tool.set_color(WayPalette.GRAVEL)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:54")
	for i: int in left.size() - 1:
		LapSpy_hill_lane_builder.lap("hill_lane_builder:55")
		tool.set_smooth_group(0)
		LapSpy_hill_lane_builder.lap("hill_lane_builder:56")
		quad(tool, left[i] + lift, left[i + 1] + lift, right[i + 1] + lift, right[i] + lift)
		LapSpy_hill_lane_builder.lap("hill_lane_builder:57")
		tool.set_smooth_group(1)
		LapSpy_hill_lane_builder.lap("hill_lane_builder:58")
		quad(tool, left[i] + sink, left[i + 1] + sink, left[i + 1] + lift, left[i] + lift)
		LapSpy_hill_lane_builder.lap("hill_lane_builder:59")
		quad(tool, right[i + 1] + sink, right[i] + sink, right[i] + lift, right[i + 1] + lift)

static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	LapSpy_hill_lane_builder.lap("hill_lane_builder:62")
	for corner: Vector3 in [a, b, c, a, c, d]:
		LapSpy_hill_lane_builder.lap("hill_lane_builder:63")
		tool.add_vertex(corner)

static func flight(tool: SurfaceTool, risers: PackedVector3Array, width: float) -> void:
	LapSpy_hill_lane_builder.lap("hill_lane_builder:66")
	var lift: float = SurfaceRank.offset(SurfaceRank.Layer.TRACK)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:67")
	var kerb: float = WayShape.lane_edge()
	LapSpy_hill_lane_builder.lap("hill_lane_builder:68")
	for i: int in risers.size() - 1:
		LapSpy_hill_lane_builder.lap("hill_lane_builder:69")
		var foot: Vector3 = risers[i]
		LapSpy_hill_lane_builder.lap("hill_lane_builder:70")
		var head: Vector3 = risers[i + 1]
		LapSpy_hill_lane_builder.lap("hill_lane_builder:71")
		var along := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
		LapSpy_hill_lane_builder.lap("hill_lane_builder:72")
		var across: Vector3 = Vector3(-along.z, 0.0, along.x).normalized()
		LapSpy_hill_lane_builder.lap("hill_lane_builder:73")
		slab(tool, foot, head, Vector3.ZERO, width, head.y + lift, WayPalette.PALE_TREAD.darkened(0.03 * (i % 2)))
		LapSpy_hill_lane_builder.lap("hill_lane_builder:74")
		for side: float in [-1.0, 1.0]:
			LapSpy_hill_lane_builder.lap("hill_lane_builder:75")
			slab(tool, foot, head, across * side * (width + kerb) * 0.5, kerb, head.y + lift + KERB_TOP, WayPalette.PALE_STONE)

static func slab(tool: SurfaceTool, foot: Vector3, head: Vector3, aside: Vector3, width: float, top: float, colour: Color) -> void:
	LapSpy_hill_lane_builder.lap("hill_lane_builder:78")
	var low: float = foot.y - GroundWayBuilder.SINK
	LapSpy_hill_lane_builder.lap("hill_lane_builder:79")
	var along := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
	LapSpy_hill_lane_builder.lap("hill_lane_builder:80")
	var middle: Vector3 = (foot + head) * 0.5 + aside
	LapSpy_hill_lane_builder.lap("hill_lane_builder:81")
	middle.y = (top + low) * 0.5
	LapSpy_hill_lane_builder.lap("hill_lane_builder:82")
	GroundWayBuilder.box(tool, middle, along, Vector3(width, top - low, along.length() + TREAD_LAP), colour)
