class_name ModelWindows
extends RefCounted

const WINDOW_SHADER: Shader = preload("res://src/runtime/world/shaders/window_glow.gdshader")
const REACH: float = 115.0

const ROUND_MODELS: PackedStringArray = [
	"hobbit_stone_cottage.glb",
	"hobbit_thatched_cottage.glb",
	"hobbit_two_wing.glb",
	"hobbit_low_thatch.glb",
	"hobbit_hole.glb",
]

const SPECS: Dictionary[String, Array] = {
	"prancing_pony_inn.glb": [
		[-13.60, 2.90, 3.68, 1.25, 1.22, 0.0],
		[-10.28, 2.90, 3.68, 1.25, 1.22, 0.0],
		[-6.85, 2.90, 3.68, 1.25, 1.22, 0.0],
		[-3.50, 2.90, 3.68, 1.25, 1.22, 0.0],
		[6.38, 2.90, 3.68, 1.25, 1.22, 0.0],
		[10.00, 2.90, 3.68, 1.25, 1.22, 0.0],
		[13.38, 2.90, 3.68, 1.25, 1.22, 0.0],
		[-13.60, 6.32, 3.68, 1.25, 1.26, 0.0],
		[-10.28, 6.32, 3.68, 1.25, 1.26, 0.0],
		[-6.92, 6.32, 3.68, 1.25, 1.26, 0.0],
		[-3.52, 6.32, 3.68, 1.25, 1.26, 0.0],
		[6.32, 6.32, 3.68, 1.25, 1.26, 0.0],
		[9.95, 6.32, 3.68, 1.25, 1.26, 0.0],
		[13.35, 6.32, 3.68, 1.25, 1.26, 0.0],
		[-8.49, 9.22, 2.74, 1.06, 1.06, 0.0],
		[0.54, 9.18, 2.74, 1.06, 1.06, 0.0],
		[9.65, 9.18, 2.74, 1.06, 1.06, 0.0],
		[15.66, 2.89, -2.70, 1.25, 1.22, PI * 0.5],
		[15.66, 6.35, -2.74, 1.25, 1.26, PI * 0.5],
		[-15.66, 2.82, -2.74, 1.25, 1.22, -PI * 0.5],
		[-15.66, 6.22, -2.85, 1.25, 1.26, -PI * 0.5],
	],
	"timbered_house.glb": [
		[-2.02, 3.10, 2.18, 1.10, 1.15, 0.0],
		[1.96, 3.04, 2.18, 1.10, 1.15, 0.0],
		[-2.45, 6.26, 2.18, 1.10, 1.15, 0.0],
		[2.12, 6.42, 2.18, 1.10, 1.15, 0.0],
	],
	"tudor_cottage.glb": [
		[-2.30, 1.95, 2.76, 0.92, 0.98, 0.0],
		[2.30, 1.95, 2.76, 0.92, 0.98, 0.0],
		[-1.50, 4.70, 3.17, 0.92, 1.05, 0.0],
		[1.50, 4.70, 3.17, 0.92, 1.05, 0.0],
	],
	"village_house_timber_mannish.glb": [
		[-2.30, 1.62, 2.38, 0.88, 0.92, 0.0],
		[1.60, 1.62, 2.38, 0.88, 0.92, 0.0],
		[-0.36, 3.94, 2.52, 0.86, 0.90, 0.0],
	],
	"hobbit_stone_cottage.glb": [
		[-3.45, 2.68, 3.74, 0.85, 0.85, 0.0],
		[-1.25, 2.48, 3.68, 0.85, 0.85, 0.0],
		[2.42, 2.18, 3.68, 0.85, 0.85, 0.0],
		[3.47, 2.78, 3.78, 0.85, 0.85, 0.0],
	],
	"hobbit_thatched_cottage.glb": [
		[-2.05, 1.75, 2.98, 0.82, 0.82, 0.0],
		[-0.84, 2.04, 3.24, 0.86, 0.86, 0.0],
		[1.25, 1.94, 3.04, 0.86, 0.86, 0.0],
	],
	"hobbit_two_wing.glb": [
		[-3.45, 1.05, 2.28, 0.72, 0.72, 0.0],
		[-2.50, 1.05, 2.28, 0.72, 0.72, 0.0],
		[2.50, 1.05, 2.28, 0.72, 0.72, 0.0],
		[3.45, 1.05, 2.28, 0.72, 0.72, 0.0],
	],
	"hobbit_low_thatch.glb": [
		[-2.15, 1.35, 3.04, 0.80, 0.80, 0.0],
		[1.35, 1.40, 3.26, 0.98, 0.98, 0.0],
	],
	"hobbit_hole.glb": [
		[1.50, 1.35, 2.38, 0.88, 0.88, 0.0],
	],
}

static func specs_for(path: String) -> Array:
	var file: String = path.get_file().to_lower()
	return SPECS.get(file, [])

static func attach(icon: Node3D, path: String, seat: Transform3D, record: Dictionary, lit: bool = true) -> MultiMeshInstance3D:
	if icon == null or path.is_empty():
		return null
	return dress(icon, path, seat * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), str(record.get("id", path.get_file())),
		WindowLight.use_told(PackedStringArray(), "%s %s" % [record.get("name", ""), path.get_file()]), lit)

static func placements(path: String, to_local: Transform3D) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	for pane: Variant in SPECS.get(path.get_file().to_lower(), []):
		var entry: Array = TypedRead.arr_of(pane)
		var raw_pos := Vector3(TypedRead.num_of(entry[0]), TypedRead.num_of(entry[1]), TypedRead.num_of(entry[2]))
		var scale := Vector3(TypedRead.num_of(entry[3]), TypedRead.num_of(entry[4]), 1.0)
		found.append(to_local * Transform3D(Basis(Vector3.UP, TypedRead.num_of(entry[5])) * Basis.from_scale(scale), raw_pos))
	return found

static func lights_of(file: String, house: String, use: WindowLight.Use) -> Array[Color]:
	var rows: Array = SPECS.get(file, [])
	var lowest: float = INF
	for row: Array in rows:
		lowest = minf(lowest, TypedRead.num_of(row[1]))
	var lights: Array[Color] = []
	for i: int in range(rows.size()):
		var row: Array = rows[i]
		var storey: WindowLight.Floor = WindowLight.model_floor(TypedRead.num_of(row[1]) - lowest)
		var room: String = "%d|%d" % [storey, roundi(TypedRead.num_of(row[0]) / Grid.SIZE)]
		lights.append(WindowLight.pane(house, use, storey, room, str(i)))
	return lights

static func dress(holder: Node3D, path: String, to_local: Transform3D, house: String, use: WindowLight.Use, lit: bool = true) -> MultiMeshInstance3D:
	var file: String = path.get_file().to_lower()
	var panes: Array[Transform3D] = placements(path, to_local)
	if holder == null or panes.is_empty():
		return null
	var lights: Array[Color] = lights_of(file, house, use)
	var round_flag: float = 1.0 if file in ROUND_MODELS else 0.0
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = ShapeLibrary.make_quad(Vector2.ONE)
	for i: int in range(panes.size()):
		lights[i].b = round_flag
		if not lit:
			lights[i].r = 0.0
	var laid: PackedFloat32Array = WindowLight.lay(batch, panes, lights)
	var view: MultiMeshInstance3D = DrawReach.batch(batch, FarLevels.bias_of(panes))
	view.name = "ModelWindowPanes"
	view.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
	DrawReach.none(view)
	DrawReach.camera_end(view, REACH)
	WindowLight.follow_night(view, laid)
	holder.add_child(view)
	return view
