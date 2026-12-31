# tier: fast
extends "res://tests/test_support.gd"

const ModelWater = preload("res://src/runtime/rooms/model_water.gd")
const FALL: Dictionary = {"pools": [[0.5, 2.0], [1.5, 1.0]], "falls": [[1.6, 1.1, 0.5, 1.4, 8, 0.1]]}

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
	check(running.get_shader_parameter(&"stillness") == null, "running water keeps its look")
	still.free()
