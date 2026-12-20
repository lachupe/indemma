extends RefCounted

const HALLS := &"space:the-dwarven-halls-of-the-blue-mountains"
const WALLS := ["wall", "wall-half", "wall-half-column"]
static var _shafts: Dictionary[float, Mesh] = {}


static func applies(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue != null and catalogue.layout != null and catalogue.layout.space_of(id) == HALLS


static func panel_kind(path: String) -> String:
	if path.get_base_dir() != "res://assets/wallkits/dwarven":
		return ""
	var part := path.get_file().get_basename()
	return part if part in WALLS else ""


static func stone() -> ShaderMaterial:
	return Palette.shade(null, Color(0.54, 0.53, 0.51), 0.0, 0.0, Palette.DETAIL_ROCK)


static func block(tool: SurfaceTool, centre: Vector3, size: Vector3, shade: float) -> void:
	tool.set_color(Color(shade, shade, shade))
	HouseKitCrown._append_box(tool, size, Transform3D(Basis.IDENTITY, centre))


static func panel(bounds: AABB, pilaster: bool) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := bounds.size
	var y := bounds.position.y
	var x := bounds.get_center().x
	var depth := minf(1.0, size.z)
	var back := bounds.end.z
	var front := back - depth
	var bed := size.y * 0.12
	var crown := size.y * 0.15
	var field := size.y - bed - crown
	block(tool, Vector3(x, y + bed + field * 0.5, back - depth * 0.45), Vector3(size.x, field, depth * 0.9), 0.68)
	var course := field / 4.0
	for row: int in 4:
		var low := y + bed + (row + 0.5) * course
		var cut := size.x * (0.34 if row % 2 == 0 else 0.66)
		for span: Vector2 in [Vector2(0, cut), Vector2(cut, size.x)]:
			var centre := bounds.position.x + (span.x + span.y) * 0.5
			var tone := 0.88 + 0.09 * sin(row * 2.4 + span.x)
			block(tool, Vector3(centre, low, front + depth * 0.1), Vector3(span.y - 0.025, course - 0.024, depth * 0.15), tone)
	block(tool, Vector3(x, y + bed * 0.5, back - depth * 0.5), Vector3(size.x, bed, depth), 0.79)
	for step: int in 3:
		var reach := depth * (0.94 if step == 1 else 1.0)
		var level := bounds.end.y - (step + 0.5) * crown / 3.0
		block(tool, Vector3(x, level, back - reach * 0.5), Vector3(size.x, crown / 3.0, reach), 0.77 if step == 1 else 1.0)
	if pilaster:
		support(tool, Vector3(x, y, front + 0.08), size.y, 1.05, 2.0 * (size.z - depth + 0.08))
	return GpuReadback.made(tool)


static func support(tool: SurfaceTool, foot: Vector3, height: float, width: float, depth: float) -> void:
	var end := minf(height * 0.24, 0.85)
	var shaft := height - end * 2.0
	block(tool, foot + Vector3.UP * height * 0.5, Vector3(width * 0.72, shaft, depth * 0.72), 0.88)
	for hand: float in [1.0, -1.0]:
		var origin := foot if hand > 0 else foot + Vector3.UP * height
		var at := 0.0
		for course: Vector3 in [Vector3(0.32, 1.0, 0.81), Vector3(0.19, 0.91, 0.97), Vector3(0.34, 0.8, 0.62), Vector3(0.15, 0.86, 1.0)]:
			var centre := origin + Vector3.UP * (hand * end * (at + course.x * 0.5))
			block(tool, centre, Vector3(width * course.y, end * course.x, depth * course.y), course.z)
			at += course.x


static func column(height: float) -> Mesh:
	var tall := snappedf(height, 0.01)
	if not _shafts.has(tall):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		support(tool, Vector3.ZERO, tall, 1.74, 1.74)
		_shafts[tall] = GpuReadback.made(tool)
	return _shafts[tall]
