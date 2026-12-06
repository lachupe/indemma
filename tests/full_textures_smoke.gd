# tier: fast
extends "res://tests/test_support.gd"

const FullTextures = preload("res://src/runtime/render/full_textures.gd")

# Graphics > Full-quality textures (FEAT.148, src/runtime/render/full_textures.gd).
#
#   ./run.sh --headless --script tests/full_textures_smoke.gd
#
# Off (the default) a model's picture loads VRAM-compressed with mipmaps; once the running setting says on and the loader is
# installed, the same picture loads as an uncompressed image with mipmaps from its original file; a picture not beside a
# .glb (the UI) stays as Godot loads it; a model picture whose source is missing falls back to the compressed one.

const MODEL: String = "res://assets/props/meshy-rustic/Rustic_Barrel.glb"
const PICTURE: String = "res://assets/props/meshy-rustic/Rustic_Barrel_Image_0.jpg"
const UI: String = "res://assets/ui"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not ResourceLoader.exists(PICTURE):
		skip("the store is not pulled (no %s)" % PICTURE)
		return
	var section: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.FULL_TEXTURES_KEY]
	ProjectSettings.set_setting(section, false)
	check(not FullTextures.install_if_on(), "off: the loader is not installed")
	var compressed: Image = (load(PICTURE) as Texture2D).get_image()
	check(compressed.is_compressed() and compressed.has_mipmaps(), "off: the model picture is compressed with mipmaps")
	check(not ModelTextures.resolve(MODEL).is_empty() and FullTextures.installed == null, "off: resolve() installs nothing")

	ProjectSettings.set_setting(section, true)
	check(FullTextures.install_if_on(), "on: resolve()'s hook installs the loader")
	var loader: FullTextures = FullTextures.installed
	check(loader.source_of(PICTURE) == "res://assets/props/meshy-rustic/Rustic_Barrel_Image_0.jpg", "its source is the .import's source_file")
	check(loader.source_of("res://assets/ui/anything.png").is_empty(), "a picture beside no .glb has none")
	var texture: Texture2D = ResourceLoader.load(PICTURE, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	check(texture != null, "on: the picture loads")
	if texture != null:
		var full: Image = texture.get_image()
		check(not full.is_compressed() and full.has_mipmaps(), "on: uncompressed with mipmaps (format %d)" % full.get_format())
		check(full.get_width() == compressed.get_width(), "at the original size")
	# A model picture without a source file: Godot's loader answers, compressed.
	var scratch: String = "res://assets/props/meshy-rustic/Rustic_Barrel_Image_0.jpg"
	check(loader.source_of(scratch.replace("Image_0", "Image_99")).is_empty(), "a picture with no .import has no source (the fallback)")
	FullTextures.uninstall()
	ProjectSettings.set_setting(section, null)
	end_test()
