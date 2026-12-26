# tier: capture
extends "res://tests/test_support.gd"

const SHIPPED: Shader = preload("res://bake/land_painter/land_tone.gdshader")
const Painter = preload("res://bake/steps/land_painter_bind.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const BODY: String = "res://bake/land_painter/world_terrain_body.gdshaderinc"
const EVERY_PASS: String = "bake_pass >= 0"
const NO_PASS: String = "bake_pass < 0"
const PASSES: Array[String] = ["tone", "owner", "word", "facts", "crag", "told_a", "told_b", "accent_kinds", "accent_shares", "state"]
const NEEDED: Dictionary[String, Array] = {
	"coloured": ["tone", "owner"],
	"grounded": ["tone", "owner", "facts", "told_a"],
	"rocks": ["tone", "owner", "facts", "crag", "told_a"],
}
const CELLS: int = 16
const CELL: float = 16.0
const TEXEL: float = 0.25
const SPACING: float = 2.0
const FIELD_SIDE: int = 64
const SEA: Rect2i = Rect2i(0, 0, 8, 32)
const LAKE: Rect2i = Rect2i(0, 24, 6, 8)
const RIVER: Rect2i = Rect2i(12, 0, 3, 32)
const WOOD: Rect2i = Rect2i(15, 0, 6, 14)
const MARSH: Rect2i = Rect2i(15, 20, 6, 10)
const ROAD: Rect2i = Rect2i(8, 16, 24, 1)
const UPLAND_FROM: int = 20
const SHORE_HEIGHTS: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 0.4, 0.7, 1.0, 1.5, 2.0]
const ROOMS: Dictionary[Rect2i, String] = {
	Rect2i(3, 2, 3, 3): "HILLS",
	Rect2i(8, 2, 2, 3): "FOREST",
	Rect2i(8, 11, 2, 3): "SHALLOW",
	Rect2i(3, 9, 2, 3): "WATER",
	Rect2i(11, 5, 4, 5): "MOUNTAINS",
}

var failed: bool = false
var held: Array = []

func run() -> void:
	if RenderingServer.get_rendering_device() == null or DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: the land's bake passes draw only with a rendering device (%s)" % DisplayServer.get_name())
		return
	var maps: Dictionary[String, Texture] = LandBind.ground_maps(ground_pictures())
	check(not maps.is_empty(), "the ground's pictures are there, so the mountain is drawn")
	var shaders: Dictionary[String, Shader] = {"shipped": SHIPPED, "whole": shader_with("")}
	for mask: String in NEEDED:
		shaders[mask] = shader_with(mask)
	var materials: Dictionary[String, ShaderMaterial] = {}
	var views: Dictionary[String, SubViewport] = {}
	for named: String in shaders:
		var material := ShaderMaterial.new()
		material.shader = shaders[named]
		materials[named] = material
		views[named] = LandBind.pass_viewport(material)
		root.add_child(views[named])
	var every: Array[ShaderMaterial] = materials.values()
	bind(every)
	for name: String in views:
		aim(views[name])
	var missed: Dictionary[String, Array] = NEEDED.duplicate(true)
	var bare: Dictionary[String, Texture] = {}
	for surfaced: bool in [true, false]:
		LandBind.ground(every, maps if surfaced else bare)
		for rooms: bool in [true, false]:
			LandBind.rooms_drawn(every, rooms)
			var scene: String = "mountain surface %s, rooms %s" % ["on" if surfaced else "off", "on" if rooms else "off"]
			await compare(scene, materials, views, missed)
	for mask: String in missed:
		check(missed[mask].is_empty(), "the made-up surface shows what `%s` guards in the passes that need it (not in %s)" % [mask, missed[mask]])
	for name: String in views:
		views[name].queue_free()
	end_test(1 if failed else 0)

func ground_pictures() -> Dictionary[String, Texture]:
	var pictures: Dictionary[String, Texture] = {}
	for parameter: String in LandTable.GROUND_MAPS:
		pictures[parameter] = load(LandTable.GROUND_MAPS[parameter]) as Texture
	return pictures

func compare(scene: String, materials: Dictionary[String, ShaderMaterial], views: Dictionary[String, SubViewport], missed: Dictionary[String, Array]) -> void:
	for index: int in range(PASSES.size()):
		var named: String = PASSES[index]
		for name: String in views:
			materials[name].set_shader_parameter("bake_pass", index)
			views[name].render_target_update_mode = SubViewport.UPDATE_ONCE
		await settle(4)
		var whole: PackedByteArray = drawn(views["whole"])
		var off: int = bytes_off(drawn(views["shipped"]), whole)
		check(off == 0, "%s: the pass %s draws the same with its masks as with every mask on (%d of %d bytes differ)" % [scene, named, off, whole.size()])
		for mask: String in NEEDED:
			if named in missed[mask] and drawn(views[mask]) != whole:
				missed[mask].erase(named)

func drawn(view: SubViewport) -> PackedByteArray:
	var image: Image = view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image.get_data()

func bytes_off(one: PackedByteArray, other: PackedByteArray) -> int:
	if one == other:
		return 0
	var off: int = absi(one.size() - other.size())
	for at: int in range(mini(one.size(), other.size())):
		off += int(one[at] != other[at])
	return off

func shader_with(left_out: String) -> Shader:
	var body: String = FileAccess.get_file_as_string(BODY)
	for mask: String in NEEDED:
		var line: RegEx = RegEx.create_from_string("\\tbool %s = [^;]*;" % mask)
		check(line.search_all(body).size() == 1, "the land's body states the mask `%s` once" % mask)
		body = line.sub(body, "\tbool %s = %s;" % [mask, NO_PASS if mask == left_out else EVERY_PASS])
	var include: String = "#include \"%s\"" % BODY
	check(SHIPPED.code.contains(include), "the tone shader is the land's body with its own switches")
	var made := Shader.new()
	made.code = SHIPPED.code.replace(include, body)
	return made

func filled(format: Image.Format, side: int, colour: Color = Color(0.0, 0.0, 0.0, 0.0)) -> Image:
	var image := Image.create_empty(side, side, false, format)
	image.fill(colour)
	return image

func heights() -> Image:
	var image: Image = filled(Image.FORMAT_RF, CELLS * 2)
	for y: int in range(CELLS * 2):
		for x: int in range(CELLS * 2):
			var high: float = SHORE_HEIGHTS[x] if x < SHORE_HEIGHTS.size() else 2.0 + (x - SHORE_HEIGHTS.size()) * 0.3
			if x >= UPLAND_FROM:
				high += (x - UPLAND_FROM) * 16.0 if y < CELLS else (floori((x - UPLAND_FROM) / 3.0) * 30.0)
			image.set_pixel(x, y, Color(high, 0.0, 0.0))
	return image

func classes() -> Image:
	var image: Image = filled(Image.FORMAT_RGBA8, CELLS * 2)
	image.fill_rect(SEA, Color(0.0, 0.0, 1.0, 0.0))
	image.fill_rect(LAKE, Color(0.0, 0.0, 1.0, 0.0))
	image.fill_rect(RIVER, Color(0.0, 0.0, 0.7, 0.0))
	image.fill_rect(WOOD, Color(0.45, 0.0, 0.0, 0.0))
	image.fill_rect(MARSH, Color(0.0, 0.6, 0.0, 0.0))
	image.fill_rect(ROAD, Color(0.0, 0.0, 0.0, 1.0))
	return image

func sea_mask() -> Image:
	var image: Image = filled(Image.FORMAT_R8, CELLS * 2)
	image.fill_rect(SEA.grow(2), Color.WHITE)
	image.fill_rect(LAKE, Color.BLACK)
	return image

func grounds() -> Image:
	var image: Image = filled(Image.FORMAT_RGBA8, CELLS)
	for patch: Rect2i in ROOMS:
		var code: int = GroundTable.kind_code(ROOMS[patch], GroundKinds.TYPES[ROOMS[patch]], func(_id: String) -> float: return 0.5)
		image.fill_rect(patch, Color8(120, 105, 70, GroundRaster.kind_byte(code)))
	return image

func bind(materials: Array[ShaderMaterial]) -> void:
	var surface := WorldSurfaceScript.new()
	surface.width = CELLS
	surface.height = CELLS
	surface.east = CELLS - 1
	surface.south = 1 - CELLS
	surface.heights = heights()
	surface.classes = classes()
	surface.sea_mask = sea_mask()
	surface.loaded = true
	surface.textures()
	var country: Image = filled(Image.FORMAT_RGBA8, CELLS)
	country.fill_rect(Rect2i(floori(UPLAND_FROM / 2.0), 0, CELLS, CELLS), Color.WHITE)
	var land := Texture2DArray.new()
	land.create_from_images([country, filled(Image.FORMAT_RGBA8, CELLS), filled(Image.FORMAT_RGBA8, CELLS)])
	var fields: Texture2DArray = LandBind.fields_of(grounds(), filled(Image.FORMAT_RGBA8, CELLS),
		filled(Image.FORMAT_RGBA8, CELLS, Color8(128, 128, 128, 128)), LandBind.cells_of(surface))
	var noise := ImageTexture.create_from_image(LandBind.noise_image())
	var mask := ImageTexture.create_from_image(Image.create_empty(CELLS * 2, CELLS * 2, true, Image.FORMAT_R8))
	var layers: Array[Image] = []
	for picture: int in range(CoverCodecs.FIELD_PICTURES):
		layers.append(filled(Image.FORMAT_RGBA8, FIELD_SIDE))
	var field := Texture2DArray.new()
	field.create_from_images(layers)
	held = [surface, land, fields, noise, mask, field]
	LandBind.surface(materials, surface, Vector2.ZERO)
	LandBind.land(materials, surface, noise, {})
	Painter.land_inputs(materials, land)
	LandBind.country(materials, true, false)
	LandBind.owned(materials, false)
	LandBind.room_mask(materials, mask)
	LandBind.room_fields(materials, fields)
	LandBind.sight(materials, false, Vector4i.ZERO)
	LandBind.detail_box(materials, Vector4i.ZERO)
	Painter.paint(materials, null)
	Painter.field(materials, field, CELLS * CELL / FIELD_SIDE, Vector2.ONE * -0.5 * CELL)
	for settings: Dictionary in [LandTable.BAKE_SET, LandTable.FAR_SET, LandTable.PLACE_SET, {"spacing": SPACING}]:
		for key: String in settings:
			for material: ShaderMaterial in materials:
				material.set_shader_parameter(key, settings[key])
	for settings: Dictionary in [LandTable.FAR_GLOBALS, LandTable.PLACE_GLOBALS]:
		for key: String in settings:
			RenderingServer.global_shader_parameter_set(key, settings[key])

func aim(view: SubViewport) -> void:
	var units: float = CELLS * CELL
	LandBind.pass_aim(view, LandBind.pass_quad(units, LandBind.pass_segments(units, SPACING)), Vector2.ONE * (units - CELL) * 0.5,
		Vector2i.ONE * roundi(units / TEXEL))
