class_name PlantColours
extends RefCounted

const TABLE: JSON = preload("res://data/render/plant_colours.json")
const SHARE: String = "share"
const DYED: String = "dyed"
const LIGHT: String = "light"

static func share_of(source: StandardMaterial3D) -> float:
	return TypedRead.num(_group_of(source), SHARE, 0.0)

static func light_of(source: StandardMaterial3D) -> float:
	return TypedRead.num(_group_of(source), LIGHT, 1.0)

static func region_tint(region: String, room: String = "") -> Color:
	if region.is_empty():
		return Color.WHITE
	return Color(str(TreeSpecies.tone(NatureKit.trial_wood(room), region, "tint", "ffffff")))

static func lean(source: StandardMaterial3D, tint: Color, region: String, room: String = "") -> Color:
	return tint * region_tint(region, room) if natural(source) else tint

static func natural(source: StandardMaterial3D) -> bool:
	return not _group_of(source).is_empty()

static func natural_mesh(mesh: Mesh) -> bool:
	if mesh == null:
		return false
	for surface: int in range(mesh.get_surface_count()):
		if natural(mesh.surface_get_material(surface) as StandardMaterial3D):
			return true
	return false

static func takes_dye(source: StandardMaterial3D) -> bool:
	return TypedRead.flag(_group_of(source), DYED, true)

static func share_at(path: String) -> float:
	return TypedRead.num(_group_named(model_in(path)), SHARE, 0.0)

static func key_of(path: String) -> String:
	var file: String = path.get_slice("::", 0).get_basename()
	return file.get_base_dir().get_file().path_join(file.get_file())

static func model_in(path: String) -> String:
	var listed: Dictionary = models()
	var key: String = key_of(path)
	var folder: int = key.find("/")
	while not key.is_empty() and not listed.has(key):
		var cut: int = key.rfind("_")
		key = key.left(cut) if cut > folder else ""
	return key

static func models() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(TABLE.data), "models")

static func _group_named(model: String) -> Dictionary:
	var group: String = TypedRead.text(models(), model)
	return TypedRead.dict(TypedRead.dict(TypedRead.dict_of(TABLE.data), "groups"), group)

static func _group_of(source: StandardMaterial3D) -> Dictionary:
	if source == null:
		return {}
	return _group_named(source.resource_name if source.albedo_texture == null else model_in(source.albedo_texture.resource_path))
