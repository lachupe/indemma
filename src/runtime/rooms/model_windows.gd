class_name ModelWindows
extends RefCounted
const LapSpy_model_windows = preload("res://tools/lap_spy.gd")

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
	LapSpy_model_windows.lap("model_windows:83")
	var file: String = path.get_file().to_lower()
	LapSpy_model_windows.lap("model_windows:84")
	return SPECS.get(file, [])

static func attach(icon: Node3D, path: String, seat: Transform3D, record: Dictionary) -> MultiMeshInstance3D:
	LapSpy_model_windows.lap("model_windows:87")
	if icon == null or path.is_empty():
		LapSpy_model_windows.lap("model_windows:88")
		return null
	LapSpy_model_windows.lap("model_windows:89")
	return dress(icon, path, seat * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), str(record.get("id", path.get_file())),
		WindowLight.use_told(PackedStringArray(), "%s %s" % [record.get("name", ""), path.get_file()]))

static func placements(path: String, to_local: Transform3D) -> Array[Transform3D]:
	LapSpy_model_windows.lap("model_windows:93")
	var found: Array[Transform3D] = []
	LapSpy_model_windows.lap("model_windows:94")
	for pane: Variant in SPECS.get(path.get_file().to_lower(), []):
		LapSpy_model_windows.lap("model_windows:95")
		var entry: Array = TypedRead.arr_of(pane)
		LapSpy_model_windows.lap("model_windows:96")
		var raw_pos := Vector3(TypedRead.num_of(entry[0]), TypedRead.num_of(entry[1]), TypedRead.num_of(entry[2]))
		LapSpy_model_windows.lap("model_windows:97")
		var scale := Vector3(TypedRead.num_of(entry[3]), TypedRead.num_of(entry[4]), 1.0)
		LapSpy_model_windows.lap("model_windows:98")
		found.append(to_local * Transform3D(Basis(Vector3.UP, TypedRead.num_of(entry[5])) * Basis.from_scale(scale), raw_pos))
	LapSpy_model_windows.lap("model_windows:99")
	return found

static func lights_of(file: String, house: String, use: WindowLight.Use) -> Array[Color]:
	LapSpy_model_windows.lap("model_windows:102")
	var rows: Array = SPECS.get(file, [])
	LapSpy_model_windows.lap("model_windows:103")
	var lowest: float = INF
	LapSpy_model_windows.lap("model_windows:104")
	for row: Array in rows:
		LapSpy_model_windows.lap("model_windows:105")
		lowest = minf(lowest, TypedRead.num_of(row[1]))
	LapSpy_model_windows.lap("model_windows:106")
	var lights: Array[Color] = []
	LapSpy_model_windows.lap("model_windows:107")
	for i: int in range(rows.size()):
		LapSpy_model_windows.lap("model_windows:108")
		var row: Array = rows[i]
		LapSpy_model_windows.lap("model_windows:109")
		var storey: WindowLight.Floor = WindowLight.model_floor(TypedRead.num_of(row[1]) - lowest)
		LapSpy_model_windows.lap("model_windows:110")
		var room: String = "%d|%d" % [storey, roundi(TypedRead.num_of(row[0]) / Grid.SIZE)]
		LapSpy_model_windows.lap("model_windows:111")
		lights.append(WindowLight.pane(house, use, storey, room, str(i)))
	LapSpy_model_windows.lap("model_windows:112")
	return lights

static func dress(holder: Node3D, path: String, to_local: Transform3D, house: String, use: WindowLight.Use) -> MultiMeshInstance3D:
	LapSpy_model_windows.lap("model_windows:115")
	var file: String = path.get_file().to_lower()
	LapSpy_model_windows.lap("model_windows:116")
	var panes: Array[Transform3D] = placements(path, to_local)
	LapSpy_model_windows.lap("model_windows:117")
	if holder == null or panes.is_empty():
		LapSpy_model_windows.lap("model_windows:118")
		return null
	LapSpy_model_windows.lap("model_windows:119")
	var lights: Array[Color] = lights_of(file, house, use)
	LapSpy_model_windows.lap("model_windows:120")
	var round_flag: float = 1.0 if file in ROUND_MODELS else 0.0
	LapSpy_model_windows.lap("model_windows:121")
	var batch := MultiMesh.new()
	LapSpy_model_windows.lap("model_windows:122")
	batch.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_model_windows.lap("model_windows:123")
	batch.use_custom_data = true
	LapSpy_model_windows.lap("model_windows:124")
	batch.mesh = ShapeLibrary.make_quad(Vector2.ONE)
	LapSpy_model_windows.lap("model_windows:125")
	for i: int in range(panes.size()):
		LapSpy_model_windows.lap("model_windows:126")
		lights[i].b = round_flag
	LapSpy_model_windows.lap("model_windows:127")
	var laid: PackedFloat32Array = WindowLight.lay(batch, panes, lights)
	LapSpy_model_windows.lap("model_windows:128")
	var view: MultiMeshInstance3D = DrawReach.batch(batch, FarLevels.bias_of(panes))
	LapSpy_model_windows.lap("model_windows:129")
	view.name = "ModelWindowPanes"
	LapSpy_model_windows.lap("model_windows:130")
	view.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
	LapSpy_model_windows.lap("model_windows:131")
	DrawReach.none(view)
	LapSpy_model_windows.lap("model_windows:132")
	DrawReach.camera_end(view, REACH)
	LapSpy_model_windows.lap("model_windows:133")
	WindowLight.follow_night(view, laid)
	LapSpy_model_windows.lap("model_windows:134")
	holder.add_child(view)
	LapSpy_model_windows.lap("model_windows:135")
	return view
