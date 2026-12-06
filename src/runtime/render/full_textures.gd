extends ResourceFormatLoader

## Graphics > Full-quality textures (FEAT.148): on, a model's pictures are built at the start from the original files on the
## disk (the `source_file` of the picture's .import), uncompressed, with mipmaps, so they look as they did before the
## import compressed them (tools/texture_imports.py); off (the default), the compressed ones the import made are used.
## ModelTextures.resolve() installs this loader once, before the first model is read, when the setting says on at the
## start (a change takes effect after a restart). It is the only code that decides it: it sits in front of Godot's
## texture loader, so every way a model's textures are read (load, threaded load, a scene's own references) gets the
## same answer. A picture not beside a .glb (the UI, the ground), or one whose source file is not there (an exported
## build has the imported files only), is left to Godot's loader: the compressed one; the first such miss is logged.

static var installed: ResourceFormatLoader = null
static var lock := Mutex.new()

var _models: Dictionary[String, PackedStringArray] = {}  # folder -> the .glb stems in it
var _guard := Mutex.new()
var _missing_logged: bool = false

## Installs the loader once when the running settings say on; whether it is installed.
static func install_if_on() -> bool:
	lock.lock()
	if installed == null and GraphicsSettings.live_full_textures():
		installed = (load("res://src/runtime/render/full_textures.gd") as GDScript).new()
		ResourceLoader.add_resource_format_loader(installed, true)
	lock.unlock()
	return installed != null

static func uninstall() -> void:
	lock.lock()
	if installed != null:
		ResourceLoader.remove_resource_format_loader(installed)
		installed = null
	lock.unlock()

func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(["ctex"])

func _handles_type(type: StringName) -> bool:
	return type == &"Texture2D" or type == &"CompressedTexture2D"

func _get_resource_type(path: String) -> String:
	return "CompressedTexture2D" if path.get_extension() == "ctex" else ""

func _recognize_path(path: String, type: StringName) -> bool:
	return path.get_extension() == "ctex" and (type == &"" or _handles_type(type))

func _exists(_path: String) -> bool:
	return false

## The original file of the model picture `picture` (res://.../X_Image_0.jpg), or "" where it is not one or has no source.
func source_of(picture: String) -> String:
	if not _beside_model(picture):
		return ""
	var record := ConfigFile.new()
	if record.load(picture + ".import") != OK:
		return _miss(picture)
	var source: String = str(record.get_value("deps", "source_file", ""))
	if source.is_empty() or not FileAccess.file_exists(source):
		return _miss(picture)
	return source

func _miss(picture: String) -> String:
	_guard.lock()
	var first: bool = not _missing_logged
	_missing_logged = true
	_guard.unlock()
	if first:
		push_warning("Full-quality textures: no source picture for %s (and maybe others): the compressed ones are used" % picture)
	return ""

## Whether a .glb of this folder is named `<stem>` with the picture's name beginning `<stem>_` (texture_imports.py's test).
func _beside_model(picture: String) -> bool:
	var folder: String = picture.get_base_dir()
	_guard.lock()
	if not _models.has(folder):
		var stems := PackedStringArray()
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == "glb" or file.ends_with(".glb.import"):
				stems.append(file.get_basename().get_basename() if file.ends_with(".import") else file.get_basename())
		_models[folder] = stems
	var stems: PackedStringArray = _models[folder]
	_guard.unlock()
	var name: String = picture.get_file()
	for stem: String in stems:
		if name.begins_with(stem + "_"):
			return true
	return false

func _load(_path: String, original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
	var source: String = source_of(original_path)
	if source.is_empty():
		return ERR_FILE_NOT_FOUND  # Godot's own loader takes it
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(source)
	var image := Image.new()
	var loaded: Error = ERR_FILE_UNRECOGNIZED
	match source.get_extension().to_lower():
		"jpg", "jpeg":
			loaded = image.load_jpg_from_buffer(bytes)
		"png":
			loaded = image.load_png_from_buffer(bytes)
		"webp":
			loaded = image.load_webp_from_buffer(bytes)
	if loaded != OK or image.is_empty():
		return ERR_FILE_CORRUPT
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
