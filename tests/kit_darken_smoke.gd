# tier: fast
extends "res://tests/test_support.gd"

# FEAT.318: KitDarken.of() multiplies a mesh's own material colour by the catalogue entry's albedo and gain, for any entry that has one; the source is untouched.
#
#   ./run.sh --headless --script tests/nature_kit_darkened_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	var source := ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.6, 0.4)
	source.surface_set_material(0, material)
	var out: Mesh = KitDarken.of(source, {"gain": 0.5})
	var got := out.surface_get_material(0) as StandardMaterial3D
	check(got != null and absf(got.albedo_color.r - 0.4) < 0.01 and absf(got.albedo_color.g - 0.3) < 0.01, "gain darkens the colour")
	var again: Mesh = KitDarken.of(source, {"gain": 0.5})
	check(is_same(again.surface_get_material(0), got), "repeated KitDarken.of shares the same darkened material")
	check(absf(material.albedo_color.r - 0.8) < 0.001, "the source material is untouched")
	var tinted: Mesh = KitDarken.of(source, {"albedo": "808080"})
	check(absf((tinted.surface_get_material(0) as StandardMaterial3D).albedo_color.r - 0.8 * 0.502) < 0.01, "albedo multiplies too")
	print("NatureKit darkened smoke: %s" % ["FAILED" if failed else "OK"])
	end_test(1 if failed else 0)
