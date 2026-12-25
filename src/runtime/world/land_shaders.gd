class_name LandShaders
extends RefCounted

const UNLIT: ShaderMaterial = preload("res://data/render/shader_materials/runtime/world/shaders/land.tres")
const LIT: ShaderMaterial = preload("res://data/render/shader_materials/runtime/world/shaders/land_lit.tres")


static func variant_material(lit: bool) -> ShaderMaterial:
	return LIT if lit else UNLIT


static func variant(lit: bool) -> Shader:
	return variant_material(lit).shader
