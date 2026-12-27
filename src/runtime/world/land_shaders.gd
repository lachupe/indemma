class_name LandShaders
extends RefCounted

const UNLIT: Shader = preload("res://src/runtime/world/shaders/land.gdshader")
const LIT: Shader = preload("res://src/runtime/world/shaders/land_lit.gdshader")


static func variant(lit: bool) -> Shader:
	return LIT if lit else UNLIT
