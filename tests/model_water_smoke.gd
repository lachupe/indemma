# tier: fast
extends "res://tests/test_support.gd"

const ModelWater = preload("res://src/runtime/render/model_water.gd")
const FALL: Dictionary = {"pools": [[0.5, 2.0], [1.5, 1.0]], "falls": [[1.6, 1.1, 0.5, 1.4, 8, 0.1]]}
const SWIRL: Dictionary[String, Array] = {"swirls": [[0.1, 0.6, -2.3, 0.15, 0.96, 3, 0.05]]}

func run() -> void:
	var model := MeshInstance3D.new()
	ModelWater.fill(model, "smoke", FALL)
	check(model.get_child_count() == 2, "a fountain has its pools and its falling water")
	var pools := model.get_child(0) as MeshInstance3D
	var running := pools.material_override as ShaderMaterial
	var falls := model.get_child(1) as MeshInstance3D
	check(pools.is_in_group(WaterShaders.SURFACE_GROUP), "the pools follow the player's water setting")
	check(WaterShaders.is_surface_shader((pools.material_override as ShaderMaterial).shader), "the pools are water, not paint")
	var box := pools.mesh.get_aabb()
	check(is_equal_approx(box.position.y, 0.5) and is_equal_approx(box.end.y, 1.5), "each pool lies at its own level")
	var drop := falls.mesh.get_aabb()
	check(is_equal_approx(drop.position.y, 0.5) and is_equal_approx(drop.end.y, 1.6), "the water falls from the lip into the pool")
	check(drop.end.x < 2.0, "the water falls inside the pool")
	check(turned_to_the_eye(falls.mesh), "each stream is a line with a width of its own to either side, not a board standing in the air")
	check(slender(falls.mesh), "and is far longer than it is wide")
	var twin := MeshInstance3D.new()
	ModelWater.fill(twin, "smoke", FALL)
	check((twin.get_child(0) as MeshInstance3D).mesh == pools.mesh, "copies of one fountain share one mesh")
	twin.free()
	model.free()
	var still := MeshInstance3D.new()
	ModelWater.fill(still, "smoke_still", {"still": true, "pools": [[1.0, 1.0]]})
	check(still.get_child_count() == 1, "still water falls nowhere")
	var mirror := (still.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	check(mirror.get_shader_parameter(&"stillness") == 1.0, "still water holds the sky")
	var tint: Vector3 = mirror.get_shader_parameter(&"tint")
	check(tint.length() < 0.12, "still water is dark")
	check(mirror.get_shader_parameter(&"wave_gain") == Vector2.ZERO, "still water lies flat, without a ripple to break the sky in it")
	check(running.get_shader_parameter(&"stillness") == null, "running water keeps its look")
	still.free()
	var shaft := MeshInstance3D.new()
	ModelWater.fill(shaft, "smoke_shaft", SWIRL)
	check(shaft.get_child_count() == 1, "a shaft without pools or falls has its winding water alone")
	var winding := shaft.get_child(0) as MeshInstance3D
	check((winding.material_override as ShaderMaterial).shader == ModelWater.FALL_SHADER, "the winding water runs like the falling water")
	var reach := winding.mesh.get_aabb()
	check(is_equal_approx(reach.position.y, -2.3) and is_equal_approx(reach.end.y, 0.1), "it runs from its top to its foot")
	check(reach.end.x <= 0.601 and reach.position.x >= -0.601 and reach.end.z <= 0.601 and reach.position.z >= -0.601, "inside the shaft")
	check(turned_to_the_eye(winding.mesh), "each winding strand is a line with a width of its own")
	check(winds_down(winding.mesh), "it winds round one way, always down, inwards and quicker towards the foot")
	shaft.free()
	var bath := MeshInstance3D.new()
	ModelWater.fill(bath, "smoke_bath", {"clear": true, "tint": [0.5, 0.4, 0.2], "pools": [[0.3, 2.0]]})
	var spring := (bath.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	check(spring.get_shader_parameter(&"tint") == Vector3(0.5, 0.4, 0.2), "a pool whose row names a tint wears it")
	check(spring.get_shader_parameter(&"body") == 0.0, "the bed shows through clear water")
	check(running.get_shader_parameter(&"body") == 1.0 and running.get_shader_parameter(&"tint") == null, "and other pools keep their own look")
	bath.free()
	end_test()

func winds_down(mesh: Mesh) -> bool:
	var surface := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
	var spots: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
	var strands := 0
	var first := 0.0
	var pace := 0.0
	for at: int in range(0, points.size() - 2, 2):
		if spots[at + 2].y < spots[at].y:
			strands += 1
			if pace < first * 1.5:
				return false
			first = 0.0
			continue
		var step := points[at + 2] - points[at]
		pace = step.length()
		if first == 0.0:
			first = pace
		var here := Vector2(points[at].x, points[at].z)
		var there := Vector2(points[at + 2].x, points[at + 2].z)
		if step.y >= 0.0 or there.length() >= here.length() or here.cross(there) >= 0.0 or ways[at].dot(step) < pace * 0.8:
			return false
	return strands == 2 and pace > first * 1.5

func turned_to_the_eye(mesh: Mesh) -> bool:
	var surface: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var spots: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
	var marks: PackedColorArray = surface[Mesh.ARRAY_COLOR]
	for at: int in range(0, points.size() - 1):
		if marks[at].g < 0.5 and spots[at].x < 0.0 and not (points[at].is_equal_approx(points[at + 1]) and is_equal_approx(spots[at + 1].x, 1.0)):
			return false
	return not points.is_empty()

func slender(mesh: Mesh) -> bool:
	var surface: Array = mesh.surface_get_arrays(0)
	var sizes: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV2]
	var marks: PackedColorArray = surface[Mesh.ARRAY_COLOR]
	var drop: float = TypedRead.num_of(TypedRead.arr_of(TypedRead.arr(FALL, "falls")[0])[0]) - TypedRead.num_of(TypedRead.arr_of(TypedRead.arr(FALL, "falls")[0])[2])
	for at: int in sizes.size():
		if marks[at].g < 0.5 and sizes[at].x * 2.0 > drop * 0.2:
			return false
	return not sizes.is_empty()
