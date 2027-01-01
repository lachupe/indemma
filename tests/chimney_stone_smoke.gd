# tier: fast
extends "res://tests/test_support.gd"

const ChimneyStone = preload("res://src/runtime/world/chimney_stone.gd")

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var stone: ShaderMaterial = ChimneyStone.material(Color.WHITE)
	check(stone.shader == Palette.SCAN_SHADER, "the stone draws in the palette's scan shader")
	check(stone.get_shader_parameter("scan_albedo_height") != null, "it carries the hewn picture")
	check(ChimneyStone.material(Color.WHITE) == stone, "one material per colour")
	var cut: ShaderMaterial = Palette.cut(stone, 4.5)
	check(cut.shader == Palette.SCAN_CUT_SHADER, "a cut keeps the scan shader")
	check(cut.get_shader_parameter("scan_albedo_height") == stone.get_shader_parameter("scan_albedo_height"), "and its picture")
	for piece: String in ["moria_chimney_stair", "moria_chimney_crossing"]:
		var node := MeshInstance3D.new()
		node.mesh = BoxMesh.new()
		ChimneyStone.dress(node, piece, Color.WHITE)
		check((node.get_surface_override_material(0) != null) == (piece in ChimneyStone.PIECES), piece + " is dressed only if stone")
		node.free()
	print("Chimney stone smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
