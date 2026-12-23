class_name PlantColours
extends RefCounted

const TABLE: JSON = preload("res://data/render/plant_colours.json")
const SHARE: String = "share"
const DYED: String = "dyed"

static var _models: Dictionary[String, Dictionary] = {}
static var _found: Dictionary[String, String] = {}

static func share_of(source: StandardMaterial3D) -> float:
	return TypedRead.num(_group_of(source), SHARE, 0.0)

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
	return bool(_group_of(source).get(DYED, true))

static func share_at(path: String) -> float:
	return TypedRead.num(models().get(model_in(path), {}) as Dictionary, SHARE, 0.0)

static func key_of(path: String) -> String:
	var file: String = path.get_slice("::", 0).get_basename()
	return file.get_base_dir().get_file().path_join(file.get_file())

static func model_in(path: String) -> String:
	if _found.has(path):
		return _found[path]
	var listed: Dictionary[String, Dictionary] = models()
	var key: String = key_of(path)
	var folder: int = key.find("/")
	while not key.is_empty() and not listed.has(key):
		var cut: int = key.rfind("_")
		key = key.left(cut) if cut > folder else ""
	_found[path] = key
	return key

static func models() -> Dictionary[String, Dictionary]:
	if not _models.is_empty():
		return _models
	var made: Dictionary[String, Dictionary] = {}
	for group: Dictionary in ((TABLE.data as Dictionary)["groups"] as Dictionary).values():
		for piece: String in group["pieces"]:
			made[key_of(str(ImportedPieces.value(piece, "path", piece)))] = group
	_models = made
	return made

static func _group_of(source: StandardMaterial3D) -> Dictionary:
	if source == null:
		return {}
	if source.albedo_texture == null:
		return models().get(source.resource_name, {})
	return models().get(model_in(source.albedo_texture.resource_path), {})
