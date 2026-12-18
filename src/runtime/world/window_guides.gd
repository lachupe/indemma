class_name WindowGuides
extends RefCounted

const ALPHA: float = 0.27
const ALPHA_SOFT: float = 0.13
const HALF: float = 7.88
const DASH: float = 0.55
const STEP: float = 0.95
const WIDTH: float = 0.0225
const LIFT: float = 0.035
const NAME: StringName = &"GridGuides"

var window: MapWindow
var sides: Dictionary[String, int] = {}
var batch: MultiMeshInstance3D = null
var dirty: bool = true
var _material: StandardMaterial3D = null

func _init(owner_window: MapWindow) -> void:
	window = owner_window

func set_side(id: String, side: int, shown: bool) -> void:
	var had: int = int(sides.get(id, 0))
	var now: int = (had | (1 << side)) if shown else (had & ~(1 << side))
	if now != had:
		sides[id] = now
		dirty = true

func forget(id: String) -> void:
	sides.erase(id)
	dirty = true

func shows(id: String, side: int) -> bool:
	return window.grid_enabled and (int(sides.get(id, 0)) & (1 << side)) != 0

func count() -> int:
	return batch.multimesh.instance_count if batch != null else 0

func follow() -> void:
	if not window.grid_enabled or not window.is_inside_tree():
		let_go()
		return
	if batch == null:
		batch = MultiMeshInstance3D.new()
		batch.name = NAME
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = dash_mesh()
		batch.multimesh = multi
		batch.material_override = material()
		DrawReach.none(batch)
		window.add_child(batch)
		dirty = true
	var alpha: float = ALPHA_SOFT if window.grid_mode == "soft" else ALPHA
	if not is_equal_approx(material().albedo_color.a, alpha):
		material().albedo_color.a = alpha
	batch.visible = window.details_shown
	if dirty:
		fill()

func let_go() -> void:
	dirty = true
	if batch == null:
		return
	window.remove_child(batch)
	batch.queue_free()
	batch = null

func fill() -> void:
	dirty = false
	var placed: Array[Transform3D] = []
	var into: Transform3D = batch.global_transform.affine_inverse()
	for id: String in window.views:
		var bits: int = int(sides.get(id, 0))
		var view: MapRoomView = window.views[id]
		if bits == 0 or view == null or not is_instance_valid(view) or not view.visible:
			continue
		var at: Transform3D = into * view.global_transform
		for side: int in range(view.normals.size()):
			if (bits & (1 << side)) != 0:
				var normal: Vector3 = view.normals[side]
				placed.append(at * Transform3D(Basis(Vector3.UP, atan2(-normal.z, normal.x)), Vector3.ZERO))
	var multi: MultiMesh = batch.multimesh
	multi.instance_count = placed.size()
	for index: int in range(placed.size()):
		multi.set_instance_transform(index, placed[index])

func material() -> StandardMaterial3D:
	if _material == null:
		_material = shared_material().duplicate() as StandardMaterial3D
	return _material

static func shared_material() -> StandardMaterial3D:
	return MaterialLibrary.standard(Color(0.78, 0.79, 0.7, ALPHA), Chamber.PLAIN_ROUGHNESS,
		MaterialLibrary.UNSHADED | MaterialLibrary.ALPHA | MaterialLibrary.CULL_OFF)

static func warm_drawn() -> Array[Dictionary]:
	var dash := MeshInstance3D.new()
	dash.mesh = dash_mesh()
	dash.material_override = shared_material()
	return [{"piece": dash}]

static func dash_mesh() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal: Vector3 = Vector3.RIGHT
	var along := Vector3(-normal.z, 0, normal.x)
	var across: Vector3 = normal * WIDTH
	var distance: float = -HALF
	while distance < HALF:
		var a: Vector3 = normal * (Grid.SIZE / 2) + along * distance + Vector3.UP * LIFT
		var b: Vector3 = normal * (Grid.SIZE / 2) + along * minf(distance + DASH, HALF) + Vector3.UP * LIFT
		for point: Vector3 in [a - across, a + across, b + across, a - across, b + across, b - across]:
			surface.add_vertex(point)
		distance += STEP
	return GpuReadback.made(surface)
