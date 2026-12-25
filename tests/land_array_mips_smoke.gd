# tier: fast
extends "res://tests/test_support.gd"

const SIDE: int = 16
const LAYERS: int = 3
const MIPS: int = 5
const PROBE: Array[String] = [
	"shader_type canvas_item;",
	"uniform sampler2DArray arr : filter_nearest_mipmap, repeat_disable;",
	"uniform float layer;",
	"uniform float mip;",
	"void fragment() {",
	"\tCOLOR = textureLod(arr, vec3(0.5, 0.5, layer), mip);",
	"}"]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func colour_of(layer: int, mip: int) -> Color:
	return Color8(20 + 60 * layer, 20 + 40 * mip, 100, 254)

func solid_block(colour: Color) -> PackedByteArray:
	var low: int = 0x40
	var at: int = 7
	for channel: int in [colour.r8, colour.g8, colour.b8, colour.a8]:
		var seven: int = channel >> 1
		low |= seven << at
		low |= seven << (at + 7)
		at += 14
	var block := PackedByteArray()
	block.resize(16)
	block.encode_s64(0, low)
	return block

func mip_blocks(side: int) -> int:
	var across: int = maxi(1, (side + 3) >> 2)
	return across * across

func layer_bytes(layer: int) -> PackedByteArray:
	var data := PackedByteArray()
	for mip: int in range(MIPS):
		var block: PackedByteArray = solid_block(colour_of(layer, mip))
		for each: int in range(mip_blocks(SIDE >> mip)):
			data.append_array(block)
	return data

func layer_images() -> Array[Image]:
	var images: Array[Image] = []
	for layer: int in range(LAYERS):
		images.append(Image.create_from_data(SIDE, SIDE, true, Image.FORMAT_BPTC_RGBA, layer_bytes(layer)))
	return images

func dds_bytes() -> PackedByteArray:
	var file := PackedByteArray()
	file.resize(148)
	file.encode_u32(0, 0x20534444)
	file.encode_u32(4, 124)
	file.encode_u32(8, 0x1 | 0x2 | 0x4 | 0x1000 | 0x20000 | 0x80000)
	file.encode_u32(12, SIDE)
	file.encode_u32(16, SIDE)
	file.encode_u32(20, mip_blocks(SIDE) * 16)
	file.encode_u32(28, MIPS)
	file.encode_u32(76, 32)
	file.encode_u32(80, 0x4)
	file.encode_u32(84, 0x30315844)
	file.encode_u32(108, 0x8 | 0x400000 | 0x1000)
	file.encode_u32(128, 98)
	file.encode_u32(132, 3)
	file.encode_u32(140, LAYERS)
	file.encode_u32(144, 1)
	for layer: int in range(LAYERS):
		file.append_array(layer_bytes(layer))
	return file

func near(a: Color, b: Color, tolerance: float) -> bool:
	return absf(a.r - b.r) <= tolerance and absf(a.g - b.g) <= tolerance and absf(a.b - b.b) <= tolerance

func check_stored(array: TextureLayered, route: String) -> void:
	check_eq(array.get_layers(), LAYERS, route + ": layers")
	check(array.has_mipmaps(), route + ": the array has mips")
	if RenderingServer.get_current_rendering_method() == "gl_compatibility" or DisplayServer.get_name() == "headless":
		return
	for layer: int in range(LAYERS):
		var image: Image = array.get_layer_data(layer)
		check_eq(image.get_mipmap_count() + 1, MIPS, "%s: layer %d holds %d mips" % [route, layer, MIPS])
		var plain: Image = image.duplicate()
		if plain.is_compressed():
			plain.decompress()
		check_eq(plain.get_format(), Image.FORMAT_RGBA8, route + ": decompressed")
		var bytes: PackedByteArray = plain.get_data()
		for mip: int in range(MIPS):
			var at: int = plain.get_mipmap_offset(mip)
			var got := Color8(bytes[at], bytes[at + 1], bytes[at + 2], bytes[at + 3])
			check(near(got, colour_of(layer, mip), 1.5 / 255.0), "%s: layer %d mip %d holds its own colour (got %s)" % [route, layer, mip, got])

func check_drawn(array: TextureLayered, route: String) -> void:
	var shader := Shader.new()
	shader.code = "\n".join(PROBE)
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"arr", array)
	var view := SubViewport.new()
	view.size = Vector2i(4, 4)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	rect.size = Vector2(4, 4)
	rect.material = material
	view.add_child(rect)
	root.add_child(view)
	for layer: int in range(LAYERS):
		for mip: int in range(MIPS):
			material.set_shader_parameter(&"layer", float(layer))
			material.set_shader_parameter(&"mip", float(mip))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var got: Color = view.get_texture().get_image().get_pixel(2, 2)
			check(near(got, colour_of(layer, mip), 2.5 / 255.0), "%s: drawn layer %d mip %d (got %s, wanted %s)" % [route, layer, mip, got, colour_of(layer, mip)])
	view.queue_free()

func run() -> void:
	var headless: bool = DisplayServer.get_name() == "headless"
	print("LAND_ARRAY renderer=%s display=%s" % [RenderingServer.get_current_rendering_method(), DisplayServer.get_name()])
	var made := Texture2DArray.new()
	var error: int = made.create_from_images(layer_images())
	check_eq(error, OK, "blocks: the array is made from the raw blocks")
	if error == OK:
		check_stored(made, "blocks")
		if not headless:
			await check_drawn(made, "blocks")
	var dds_path: String = test_path("land_array_mips_probe.dds")
	var file: FileAccess = FileAccess.open(dds_path, FileAccess.WRITE)
	file.store_buffer(dds_bytes())
	file.close()
	var loaded: Resource = ResourceLoader.load(dds_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	var dds_ok: bool = loaded is TextureLayered and (loaded as TextureLayered).get_layers() == LAYERS
	print("LAND_ARRAY dds route: %s" % [("loaded as %s" % loaded.get_class()) if loaded != null else "not loaded"])
	if dds_ok:
		check_stored(loaded as TextureLayered, "dds")
		if not headless:
			await check_drawn(loaded as TextureLayered, "dds")
	print("LAND_ARRAY verdict: blocks=%s dds=%s gpu_checked=%s" % [error == OK and not failed, dds_ok, not headless])
	end_test(1 if failed else 0)
