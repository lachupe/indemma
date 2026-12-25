# tier: capture
extends "res://tests/test_support.gd"

const PRODUCER: Shader = preload("res://bake/land_painter/world_terrain_bake.gdshader")
const Painter = preload("res://bake/steps/land_painter_bind.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const CELLS: int = 64
const CELL: float = 16.0
const PATCH: int = 24
const TEXELS: Array[float] = [2.0, 8.0, 32.0]
const OFF_AT_MOST: int = 8
const HALF_OFF_AT_MOST: int = 24
const SHALLOW: int = GroundKinds.TYPES["SHALLOW"]
const PATCHES: Dictionary[String, Array] = {
	"a marsh": [Vector2i(4, 4), SHALLOW, 1.0, 0.0],
	"a half marsh": [Vector2i(36, 4), SHALLOW, 0.5, 0.5],
	"an open shallow": [Vector2i(4, 36), SHALLOW, 0.0, 1.0],
	"a river": [Vector2i(36, 36), GroundKinds.TYPES["WATER"], 0.0, 1.0],
}

var failed: bool = false
var held: Array = []

func run() -> void:
	if RenderingServer.get_rendering_device() == null or DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: the land's bake passes draw only with a rendering device (%s)" % DisplayServer.get_name())
		return
	var material := ShaderMaterial.new()
	material.shader = PRODUCER
	bind(material)
	var viewport: SubViewport = LandBind.pass_viewport(material)
	root.add_child(viewport)
	for texel: float in TEXELS:
		var drawn: Image = await water_pass(viewport, material, texel)
		for named: String in PATCHES:
			var patch: Array = PATCHES[named]
			var first: Vector2i = patch[0]
			var seen: Vector4i = water_of(drawn, first, texel)
			var wanted: int = roundi(float(patch[3]) * 255.0)
			var off: int = HALF_OFF_AT_MOST if wanted > 0 and wanted < 255 else OFF_AT_MOST
			print("far_open_water_smoke: %s at %s units a texel: water %d to %d, open %d to %d" % [named, texel, seen.x, seen.y, seen.z, seen.w])
			check(seen.x >= 255 - OFF_AT_MOST, "%s is water at %s units a texel (%d of 255)" % [named, texel, seen.x])
			check(seen.z >= wanted - off and seen.w <= wanted + off,
				"%s is open by %d of 255 at %s units a texel (drawn %d to %d)" % [named, wanted, texel, seen.z, seen.w])
	viewport.queue_free()
	end_test(1 if failed else 0)

func grounds() -> Image:
	var image := Image.create_empty(CELLS, CELLS, false, Image.FORMAT_RGBA8)
	image.fill(Color8(99, 110, 66, GroundRaster.kind_byte(0)))
	for named: String in PATCHES:
		var patch: Array = PATCHES[named]
		var marshiness: float = patch[2]
		var code: int = GroundTable.kind_code(named, patch[1], func(_id: String) -> float: return marshiness)
		image.fill_rect(Rect2i(patch[0], Vector2i.ONE * PATCH), Color8(90, 110, 120, GroundRaster.kind_byte(code)))
	return image

func bind(material: ShaderMaterial) -> void:
	var surface := WorldSurfaceScript.new()
	surface.width = CELLS
	surface.height = CELLS
	surface.east = CELLS - 1
	surface.south = 1 - CELLS
	surface.heights = Image.create_empty(CELLS * 2, CELLS * 2, false, Image.FORMAT_RF)
	surface.classes = Image.create_empty(CELLS * 2, CELLS * 2, false, Image.FORMAT_RGBA8)
	surface.sea_mask = Image.create_empty(CELLS * 2, CELLS * 2, false, Image.FORMAT_R8)
	surface.loaded = true
	surface.textures()
	var layers: Array[Image] = []
	for layer: int in range(3):
		layers.append(Image.create_empty(CELLS, CELLS, false, Image.FORMAT_RGBA8))
	var land := Texture2DArray.new()
	land.create_from_images(layers)
	var offsets := Image.create_empty(CELLS, CELLS, false, Image.FORMAT_RGBA8)
	offsets.fill(Color8(128, 128, 128, 128))
	var fields: Texture2DArray = LandBind.fields_of(grounds(), Image.create_empty(CELLS, CELLS, false, Image.FORMAT_RGBA8), offsets,
		LandBind.cells_of(surface))
	var noise := ImageTexture.create_from_image(LandBind.noise_image())
	var mask := ImageTexture.create_from_image(Image.create_empty(CELLS * 2, CELLS * 2, true, Image.FORMAT_R8))
	held = [surface, land, fields, noise, mask]
	var materials: Array[ShaderMaterial] = [material]
	LandBind.surface(materials, surface, Vector2.ZERO)
	LandBind.land(materials, surface, noise, {})
	Painter.land_inputs(materials, land)
	LandBind.country(materials, false, false)
	LandBind.owned(materials, false)
	LandBind.room_mask(materials, mask)
	LandBind.rooms_drawn(materials, true)
	LandBind.room_fields(materials, fields)
	LandBind.sight(materials, false, Vector4i.ZERO)
	LandBind.detail_box(materials, Vector4i.ZERO)
	Painter.paint(materials, null)
	LandBind.ground(materials, {})
	for settings: Dictionary in [LandTable.BAKE_SET, LandTable.FAR_SET]:
		for key: String in settings:
			material.set_shader_parameter(key, settings[key])
	for key: String in LandTable.FAR_GLOBALS:
		RenderingServer.global_shader_parameter_set(key, LandTable.FAR_GLOBALS[key])
	material.set_shader_parameter("bake_pass", 2)

func water_pass(viewport: SubViewport, material: ShaderMaterial, texel: float) -> Image:
	var units: float = CELLS * CELL
	var side: int = roundi(units / texel)
	var layers: Array[Image] = []
	for picture: int in range(CoverCodecs.FIELD_PICTURES):
		layers.append(Image.create_empty(side, side, false, Image.FORMAT_RGBA8))
	var field := Texture2DArray.new()
	field.create_from_images(layers)
	Painter.field([material] as Array[ShaderMaterial], field, texel, Vector2.ONE * texel * 0.5)
	material.set_shader_parameter("spacing", texel)
	LandBind.pass_aim(viewport, LandBind.pass_quad(units, LandBind.pass_segments(units, texel)), Vector2.ONE * units * 0.5, Vector2i(side, side))
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await settle(4)
	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image

func water_of(drawn: Image, first: Vector2i, texel: float) -> Vector4i:
	var seen := Vector4i(255, 0, 255, 0)
	var middle: Vector2 = (Vector2(first) + Vector2.ONE * (PATCH - 1) * 0.5) * CELL / texel
	var reach: float = PATCH * 0.25 * CELL / texel
	for y: int in range(ceili(middle.y - reach), floori(middle.y + reach)):
		for x: int in range(ceili(middle.x - reach), floori(middle.x + reach)):
			var pixel: Color = drawn.get_pixel(x, y)
			seen = Vector4i(mini(seen.x, pixel.b8), maxi(seen.y, pixel.b8), mini(seen.z, pixel.a8), maxi(seen.w, pixel.a8))
	return seen
