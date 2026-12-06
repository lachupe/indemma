# tier: fast
extends "res://tests/test_support.gd"

const MaterialKinds = preload("res://tools/material_kinds.gd")

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var stale: PackedStringArray = MaterialKinds.differences()
	check(stale.is_empty(), "the saved material kinds are MaterialLibrary.kinds() (tools/material_kinds.sh): " + ", ".join(stale.slice(0, 5)))
	var index: Dictionary = MaterialLibrary.kind_index()
	for flags: int in range(MaterialLibrary.FLAGS_ALL + 1):
		for glow: Color in [Color.BLACK, Color(0.9, 0.6, 0.2)]:
			var made: StandardMaterial3D = MaterialLibrary.standard(Color(0.5, 0.4, 0.3, 0.8), 0.7, flags, 0.2, glow, 1.3)
			check(index.has(MaterialLibrary.shader_key(made)), "standard(flags %d) is a saved kind" % flags)
			for front_only: bool in [false, true]:
				var twin := MaterialLibrary.see_through(made, 0.4, front_only) as BaseMaterial3D
				check(index.has(MaterialLibrary.shader_key(twin)), "the twin of standard(flags %d) is a saved kind" % flags)
	var planks: StandardMaterial3D = MaterialLibrary.textured("planks", PlaceholderTexture2D.new(), PlaceholderTexture2D.new())
	check(planks.normal_enabled and index.has(MaterialLibrary.shader_key(planks)), "textured() with a normal map is a saved kind")
	for cull: BaseMaterial3D.CullMode in [BaseMaterial3D.CULL_BACK, BaseMaterial3D.CULL_FRONT, BaseMaterial3D.CULL_DISABLED]:
		check(index.has(MaterialLibrary.shader_key(MaterialLibrary.front_depth(cull))), "front_depth(%d) is a saved kind" % cull)
	var kept: BaseMaterial3D = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.UNSHADED)
	var id: String = ShaderWarmup.id_of(kept)
	check(MaterialLibrary.kind_for_key(MaterialLibrary.shader_key(kept)) != null, "a library kind is found by its shader key")
	var warm: BaseMaterial3D = MaterialLibrary.kind_for_key(id.trim_prefix(ShaderWarmup.STD))
	check(warm != null and ShaderWarmup.id_of(warm) == id, "the warm-up makes a library kind from the saved set")
	var unsaved: PackedStringArray = []
	for key: String in MaterialLibrary.held_keys():
		if MaterialLibrary.kind_for_key(key) == null:
			unsaved.append(key.left(40))
	check(unsaved.is_empty(), "every standard material the warm-up holds is a saved kind (tools/warm_kinds.sh, then tools/material_kinds.sh): %s" % [unsaved])
	print("material_kinds_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
