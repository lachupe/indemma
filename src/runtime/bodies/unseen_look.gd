class_name UnseenLook
extends RefCounted

const SKINS: Dictionary[String, Texture2D] = {
	"unseen": preload("res://assets/figures/inky_shade_unseen.png"),
	"unseen_beast": preload("res://assets/figures/huge_wolfkin_unseen.png"),
}
const OWN_LIGHT: float = 0.16
const HEARD_AS: PackedStringArray = ["Someone", "Something"]

static func wear(body: Node3D, finish: String) -> void:
	var skin: Texture2D = SKINS[finish]
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface: int in range(mesh.get_surface_override_material_count()):
			var plain := mesh.get_active_material(surface) as StandardMaterial3D
			if plain != null:
				mesh.set_surface_override_material(surface, MaterialLibrary.reskinned(plain, skin, OWN_LIGHT))

static func is_worn(look: Material) -> bool:
	var plain := look as BaseMaterial3D
	return plain != null and plain.albedo_texture in SKINS.values()

static func warm_drawn() -> Array[Dictionary]:
	var catalogue := CreatureCatalogue.load_default()
	var drawn: Array[Dictionary] = []
	for heard: String in HEARD_AS:
		var figure := EntityView.new()
		figure.configure_creature(catalogue.resolve(heard), "")
		drawn.append({"piece": figure})
	return drawn
