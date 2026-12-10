class_name LandBind
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const NAMES: PackedStringArray = [
	"world_height", "world_box", "world_origin",
	"world_classes", "world_sea_mask", "world_faces", "faces_on", "noise_map", "cover_held_tables", "cover_all_tables", "base",
	"world_land", "country_on", "region_rock_on", "owned_on",
	"room_mask", "rooms_drawn", "room_fields",
	"sight_mask", "sight_on", "sight_box", "detail_mask", "detail_box",
	"world_paint", "paint_on", "paint_ways_on",
	"ground_surface_on", "mountain_surface_on", "gs_albedo_map", "gs_normal_map",
	"ground_field", "field_first", "field_held", "field_unit", "field_corner",
	"spacing", "coarse", "ring_half", "skirt_depth", "split_on",
]


static func surface(materials: Array[ShaderMaterial], loaded: WorldSurfaceScript, origin: Vector2) -> void:
	for each: ShaderMaterial in materials:
		loaded.bind(each)
		each.set_shader_parameter("world_origin", origin)


static func land(materials: Array[ShaderMaterial], loaded: WorldSurfaceScript, noise: Texture2D, palette: Dictionary) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_classes", loaded.classes_texture)
		each.set_shader_parameter("world_sea_mask", loaded.sea_mask_texture)
		loaded.bind_faces(each)
		each.set_shader_parameter("noise_map", noise)
		each.set_shader_parameter("cover_held_tables", CoverCodecs.held_tables())
		each.set_shader_parameter("cover_all_tables", CoverCodecs.all_tables())
		each.set_shader_parameter("base", -ReliefMaths.LAND_UNDER)
		for key: String in palette:
			each.set_shader_parameter(key, palette[key])


static func land_of(inputs: LandInputsFile) -> Texture2DArray:
	var rock: Image = inputs.region_rock()
	var layers: Array[Image] = [inputs.country(), inputs.owned(),
		rock if rock != null else Image.create_empty(inputs.width, inputs.height, false, Image.FORMAT_RGBA8)]
	for layer: Image in layers:
		layer.convert(Image.FORMAT_RGBA8)
	var land := Texture2DArray.new()
	land.create_from_images(layers)
	return land


static func land_inputs(materials: Array[ShaderMaterial], land: Texture2DArray) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_land", land)


static func country(materials: Array[ShaderMaterial], on: bool, rock: bool) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("country_on", on)
		each.set_shader_parameter("region_rock_on", on and rock)


static func owned(materials: Array[ShaderMaterial], on: bool) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("owned_on", on)


static func room_mask(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("room_mask", texture)


static func rooms_drawn(materials: Array[ShaderMaterial], on: bool) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("rooms_drawn", on)


static func room_fields(materials: Array[ShaderMaterial], fields: Texture2DArray) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("room_fields", fields)


static func fields_of(grounds: Image, roads: Image, offsets: Image, loaded: WorldSurfaceScript) -> Texture2DArray:
	var layers: Array[Image] = [grounds, roads, offsets]
	layers.append_array(CoverCells.of(loaded.cover_image, loaded.width, loaded.height))
	var fields := Texture2DArray.new()
	fields.create_from_images(layers)
	return fields


static func sight_mask(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("sight_mask", texture)


static func sight(materials: Array[ShaderMaterial], on: bool, box: Vector4i) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("sight_on", on)
		each.set_shader_parameter("sight_box", box)


static func detail_mask(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("detail_mask", texture)


static func detail_box(materials: Array[ShaderMaterial], box: Vector4i) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("detail_box", box)


static func paint(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_paint", texture)
		each.set_shader_parameter("paint_on", texture != null)
		each.set_shader_parameter("paint_ways_on", texture != null)


const GROUND_MAPS: Dictionary[String, String] = {
	"gs_albedo_map": "res://assets/ground/ground_albedo_height.webp",
	"gs_normal_map": "res://assets/ground/ground_normals.webp",
}


static func ground_maps() -> Dictionary[String, Texture]:
	var maps: Dictionary[String, Texture] = {}
	for parameter: String in GROUND_MAPS:
		var path: String = GROUND_MAPS[parameter]
		var texture: Texture = load(path) as Texture if ResourceLoader.exists(path) else null
		if texture == null:
			push_warning("LandBind: %s is missing (the store's \"ground\" pack, tools/store.sh pull): the land keeps its old grass and wood" % path)
			return {}
		maps[parameter] = texture
	return CoverCodecs.checked_ground(maps)


static func ground(materials: Array[ShaderMaterial], maps: Dictionary[String, Texture]) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("mountain_surface_on", not maps.is_empty())
		each.set_shader_parameter("ground_surface_on", not maps.is_empty())
		for parameter: String in maps:
			each.set_shader_parameter(parameter, maps[parameter])


static func field(material: ShaderMaterial, texture: Texture2DArray, first: Vector2i, held: int, unit: float, corner: Vector2) -> void:
	material.set_shader_parameter("ground_field", texture)
	material.set_shader_parameter("field_first", first)
	material.set_shader_parameter("field_held", held)
	material.set_shader_parameter("field_unit", unit)
	material.set_shader_parameter("field_corner", corner)


static func ring(material: ShaderMaterial, spacing: float, coarse: float, half: float, skirt: float, split: bool) -> void:
	material.set_shader_parameter("spacing", spacing)
	material.set_shader_parameter("coarse", coarse)
	material.set_shader_parameter("ring_half", half)
	material.set_shader_parameter("skirt_depth", skirt)
	material.set_shader_parameter("split_on", split)


static func clock(seconds: float) -> void:
	RenderingServer.global_shader_parameter_set("land_clock", seconds)


static func tables_texture() -> ImageTexture:
	return ImageTexture.create_from_image(CoverCodecs.tables_image())


static func noise_image(size: int = 256) -> Image:
	var layers: Array[Image] = []
	for kind: int in range(4):
		var noise := FastNoiseLite.new()
		noise.seed = 1729 + kind
		match kind:
			0:
				noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
				noise.fractal_type = FastNoiseLite.FRACTAL_FBM
				noise.fractal_octaves = 4
				noise.frequency = 8.0 / size
			1:
				noise.noise_type = FastNoiseLite.TYPE_CELLULAR
				noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
				noise.frequency = 16.0 / size
			2:
				noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
				noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
				noise.fractal_octaves = 4
				noise.frequency = 6.0 / size
			3:
				noise.noise_type = FastNoiseLite.TYPE_VALUE
				noise.frequency = 64.0 / size
		layers.append(noise.get_seamless_image(size, size))
	var channels: Array[PackedByteArray] = []
	for layer: Image in layers:
		layer.convert(Image.FORMAT_L8)
		channels.append(layer.get_data())
	var data := PackedByteArray()
	data.resize(size * size * 4)
	for index: int in range(size * size):
		data[index * 4] = channels[0][index]
		data[index * 4 + 1] = channels[1][index]
		data[index * 4 + 2] = channels[2][index]
		data[index * 4 + 3] = channels[3][index]
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	image.generate_mipmaps()
	return image
