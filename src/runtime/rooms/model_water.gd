extends RefCounted

const FALL_SHADER: Shader = preload("res://src/runtime/world/shaders/waterfall.gdshader")
const WaterReaches = preload("res://src/runtime/world/water_reaches.gd")

const SIDES := 32
const ROWS := 6
const SPREAD := 1.35
const FALL_LOOK: Dictionary = {"speed": 2.2, "opacity": 0.72, "lip_band": 0.12}
const POOL_LOOK: Dictionary = {"wave_gain": Vector2(0.09, 0.06), "caustics": 0.2}
const STILL_LOOK: Dictionary = {"wave_gain": Vector2(0.012, 0.008), "tint": Vector3(0.10, 0.15, 0.18)}


static func fill(model: Node3D, key: String, water: Dictionary) -> void:
	var shapes := MaterialLibrary.shapes()
	var pools := TypedRead.arr(water, "pools")
	var falls := TypedRead.arr(water, "falls")
	if not pools.is_empty():
		var sheet := laid(model, "Pools", shapes.built("model_pools|" + key, pools_mesh.bind(pools)))
		var look := FrameLand.BODY_LOOK.merged(STILL_LOOK if TypedRead.flag(water, "still") else POOL_LOOK)
		WaterShaders.bind_surface(sheet, MaterialLibrary.shaded_with(WaterShaders.surface_shader(), look))
	if not falls.is_empty():
		var sheet := laid(model, "Falls", shapes.built("model_falls|" + key, falls_mesh.bind(falls)))
		sheet.material_override = MaterialLibrary.shaded_with(FALL_SHADER, FALL_LOOK)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func laid(model: Node3D, name: String, mesh: Mesh) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	sheet.name = name
	sheet.mesh = mesh
	sheet.set_meta(&"decorative", true)
	model.add_child(sheet)
	return sheet


static func pools_mesh(pools: Array) -> Mesh:
	var faces := PackedVector3Array()
	for value: Variant in pools:
		var pool := TypedRead.arr_of(value)
		var level := Vector3.UP * TypedRead.num_of(pool[0])
		var radius := TypedRead.num_of(pool[1])
		for side: int in SIDES:
			faces.append_array(PackedVector3Array([level, level + spoke(side) * radius, level + spoke(side + 1) * radius]))
	return CaveStream.ribbon(faces)


static func spoke(side: int) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, -TAU * side / SIDES)


static func falls_mesh(falls: Array) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for value: Variant in falls:
		var fall := TypedRead.arr_of(value)
		var lip := Vector2(TypedRead.num_of(fall[0]), TypedRead.num_of(fall[1]))
		var foot := Vector2(TypedRead.num_of(fall[2]), TypedRead.num_of(fall[3]))
		var strands := roundi(TypedRead.num_of(fall[4]))
		for strand: int in strands:
			var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * (strand + 0.5) / strands)
			append_strand(tool, out, lip, foot, TypedRead.num_of(fall[5]))
	return GpuReadback.made(tool)


static func append_strand(tool: SurfaceTool, out: Vector3, lip: Vector2, foot: Vector2, half: float) -> void:
	var aside := out.cross(Vector3.UP)
	var drop := lip.x - foot.x
	for row: int in ROWS:
		var a := float(row) / ROWS
		var b := float(row + 1) / ROWS
		for corner: Vector2 in [Vector2(a, -1.0), Vector2(b, -1.0), Vector2(b, 1.0), Vector2(a, -1.0), Vector2(b, 1.0), Vector2(a, 1.0)]:
			var wide := half * lerpf(1.0, SPREAD, corner.x)
			var fallen := drop * corner.x * corner.x
			var at := out * lerpf(lip.y, foot.y, corner.x) + Vector3.UP * (lip.x - fallen) + aside * corner.y * wide
			WaterReaches.fall_vertex(tool, Vector2(corner.y * wide, fallen), Vector2(wide, drop), out, at)


static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for still: bool in [false, true]:
		var model := MeshInstance3D.new()
		fill(model, "warm", {"still": still, "pools": [[0.0, 1.0]], "falls": [[1.0, 0.5, 0.0, 0.8, 1, 0.1]]})
		drawn.append({"piece": model})
	return drawn
