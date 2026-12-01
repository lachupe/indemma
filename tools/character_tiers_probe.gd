# ticket: FEAT.102
extends SceneTree

# FEAT.102: what each character texture tier of a body costs: the files on disk (the GLB and its extracted pictures, as
# installed) and the video memory of its textures as Godot imported them (format, mipmaps), for every body in
# data/character_texture_tiers.json, or the bodies named after --:
#
#     ./run.sh --headless --script tools/character_tiers_probe.gd [-- res://assets/creatures/tripo/X.glb ...]
#
# Video memory is the imported image's data size (Image.get_data_size(): the compressed blocks and the mip chain), which
# is what the texture takes on the card; headless draws nothing, so the renderer's own counter stays at 0.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var bodies: Dictionary = (ModelTextures.TIERS.data as Dictionary).get("bodies", {})
	var named: PackedStringArray = HeadlessWorld.positional()
	for path: String in (named if not named.is_empty() else PackedStringArray(bodies.keys())):
		var entry: Dictionary = bodies.get(path, {})
		for tier: String in GraphicsSettings.CHARACTER_TEXTURE_CHOICES:
			var file: String = path if tier == "low" else str(entry.get(tier, ""))
			if file.is_empty() or not ResourceLoader.exists(file):
				print("TIER %s %s: not installed" % [path.get_file(), tier])
				continue
			print("TIER %s %s disk %.2f MB, video %.2f MB (%s)" % [path.get_file(), tier, disk(file) / 1048576.0,
				video(file) / 1048576.0, ", ".join(formats(file))])
	quit(0)

## The GLB and its extracted pictures beside it.
func disk(file: String) -> int:
	var total: int = 0
	var folder: String = file.get_base_dir()
	var stem: String = file.get_file().get_basename()
	for name: String in DirAccess.get_files_at(folder):
		if name == file.get_file() or (name.begins_with(stem + "_") and not name.ends_with(".import")):
			total += FileAccess.get_file_as_bytes(folder.path_join(name)).size()
	return total

func textures(file: String) -> Array[Texture2D]:
	var found: Array[Texture2D] = []
	var body: Node = (load(file) as PackedScene).instantiate()
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface: int in (mesh.get_surface_count() if mesh != null else 0):
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null:
				continue
			for slot: int in BaseMaterial3D.TEXTURE_MAX:
				var texture: Texture2D = material.get_texture(slot)
				if texture != null and not texture in found:
					found.append(texture)
	body.free()
	return found

func video(file: String) -> int:
	var total: int = 0
	for texture: Texture2D in textures(file):
		total += texture.get_image().get_data_size()
	return total

func formats(file: String) -> PackedStringArray:
	var words: PackedStringArray = []
	for texture: Texture2D in textures(file):
		var image: Image = texture.get_image()
		words.append("%dx%d format %d%s" % [image.get_width(), image.get_height(), image.get_format(),
			" mips" if image.has_mipmaps() else ""])
	return words
