extends SceneTree

# ImportedSource against Godot's own reading (FEAT.154, cold read backs). Under --headless the renderer is the dummy
# one, which keeps each mesh's surfaces and each texture's picture on the CPU, so surface_get_arrays() and get_image()
# there are Godot's own C++ decoding of the same imported data the GPU gets. This loads every imported model under the
# folders given (.glb, .gltf, .fbx, .blend with a .import), and for each mesh with a resource path compares
# ImportedSource.arrays() to surface_get_arrays() and ImportedSource.surfaces() to `_surfaces`, and for each albedo
# texture ImportedSource.image() to get_image(): equal bit for bit, or a mismatch line. Run off screen on a GPU
# (tools/headless_gpu_run.sh, as tools/gpu_sync_probe.gd) it compares against real GPU read backs.
#
#   ./run.sh --headless --script tools/imported_source_check.gd -- [--dirs=res://assets/nature,res://assets/props]
#       [--limit=N]
# One line `IMPORTED_CHECK models= meshes= surfaces= same= differ= unread= images= images_same= images_differ=
# images_unread= decode_ms= vertices=` (decode_ms: ImportedSource's time for all the surfaces), then `IMPORTED_CHECK done`.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var _dirs: PackedStringArray = ["res://assets"]
var _limit: int = 0
var _tally: Dictionary[String, int] = {}

func _initialize() -> void:
	_dirs = HeadlessWorld.list("dirs", _dirs)
	_limit = int(HeadlessWorld.argument("limit", str(_limit)))
	for key: String in ["models", "meshes", "surfaces", "same", "differ", "unread", "images", "images_same", "images_differ", "images_unread", "decode_us", "vertices"]:
		_tally[key] = 0
	var models: PackedStringArray = []
	for dir: String in _dirs:
		_models(dir, models)
	var seen: Dictionary[String, bool] = {}
	for path: String in models:
		if _limit > 0 and _tally["models"] >= _limit:
			break
		var scene: Variant = load(path)
		if not scene is PackedScene:
			continue
		_tally["models"] += 1
		var root: Node = (scene as PackedScene).instantiate()
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh
			if mesh is ArrayMesh and not mesh.resource_path.is_empty() and not seen.has(mesh.resource_path):
				seen[mesh.resource_path] = true
				_mesh(mesh as ArrayMesh)
		root.free()
	var line: String = "IMPORTED_CHECK"
	for key: String in _tally:
		line += " %s=%d" % [key, _tally[key]]
	print(line)
	print("IMPORTED_CHECK done")
	quit(1 if _tally["differ"] > 0 or _tally["images_differ"] > 0 else 0)

func _models(dir: String, into: PackedStringArray) -> void:
	for name: String in DirAccess.get_files_at(dir):
		if name.get_extension().to_lower() in ["glb", "gltf", "fbx", "blend"] and FileAccess.file_exists(dir.path_join(name) + ".import"):
			into.append(dir.path_join(name))
	for sub: String in DirAccess.get_directories_at(dir):
		_models(dir.path_join(sub), into)

func _mesh(mesh: ArrayMesh) -> void:
	_tally["meshes"] += 1
	var started: int = Time.get_ticks_usec()
	var raw: Array = ImportedSource.surfaces(mesh)
	var decoded: Array = []
	for surface: int in range(raw.size()):
		decoded.append(ImportedSource.decode(raw[surface]))
	_tally["decode_us"] += Time.get_ticks_usec() - started
	var godot: Array = mesh.get(&"_surfaces")
	for surface: int in range(mesh.get_surface_count()):
		_tally["surfaces"] += 1
		_tally["vertices"] += mesh.surface_get_array_len(surface)
		if raw.is_empty():
			_tally["unread"] += 1
			print("IMPORTED_CHECK unread mesh %s surface=%d" % [mesh.resource_path, surface])
			continue
		var want: Array = mesh.surface_get_arrays(surface)
		var why: String = _differs(decoded[surface], want)
		var mine: Dictionary = (raw[surface] as Dictionary).duplicate()
		var theirs: Dictionary = (godot[surface] as Dictionary).duplicate()
		for key: String in ["material", "name"]:
			mine.erase(key)
			theirs.erase(key)
		if why.is_empty() and mine != theirs:
			why = "surface data: keys %s against %s" % [mine.keys(), theirs.keys()]
		if why.is_empty():
			_tally["same"] += 1
		else:
			_tally["differ"] += 1
			print("IMPORTED_CHECK differ mesh %s surface=%d %s" % [mesh.resource_path, surface, why])
		var material: Material = mesh.surface_get_material(surface)
		if material is BaseMaterial3D and (material as BaseMaterial3D).albedo_texture != null:
			_image((material as BaseMaterial3D).albedo_texture)

func _differs(mine: Array, want: Array) -> String:
	if mine.size() != want.size():
		return "size %d against %d" % [mine.size(), want.size()]
	for i: int in range(want.size()):
		if typeof(mine[i]) != typeof(want[i]):
			return "array %d: type %d against %d" % [i, typeof(mine[i]), typeof(want[i])]
		if want[i] != null and var_to_bytes(mine[i]) != var_to_bytes(want[i]):
			return "array %d differs" % i
	return ""

var _images_seen: Dictionary[String, bool] = {}
func _image(texture: Texture2D) -> void:
	if texture.resource_path.is_empty() or _images_seen.has(texture.resource_path):
		return
	_images_seen[texture.resource_path] = true
	_tally["images"] += 1
	var mine: Image = ImportedSource.image(texture)
	if mine == null:
		_tally["images_unread"] += 1
		print("IMPORTED_CHECK unread image %s" % texture.resource_path)
		return
	var want: Image = texture.get_image()
	if mine.get_format() == want.get_format() and mine.get_size() == want.get_size() and mine.has_mipmaps() == want.has_mipmaps() and mine.get_data() == want.get_data():
		_tally["images_same"] += 1
	else:
		_tally["images_differ"] += 1
		print("IMPORTED_CHECK differ image %s %s/%s against %s/%s" % [texture.resource_path, mine.get_format(), mine.get_size(), want.get_format(), want.get_size()])
