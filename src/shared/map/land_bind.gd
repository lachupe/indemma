class_name LandBind
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const PASS_GRID_STEP: float = 0.5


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
		each.set_shader_parameter("base", -SurfaceRank.LAND_UNDER)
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


static func land_fields(grounds: Image, cells: Array[Image], owned: Image) -> Texture2DArray:
	var layers: Array[Image] = [grounds]
	layers.append_array(cells)
	layers.append(owned)
	var fields := Texture2DArray.new()
	fields.create_from_images(layers)
	return fields


static func owned_layer(owned: Image, width: int, height: int) -> Image:
	if owned == null or owned.get_width() != width or owned.get_height() != height:
		return Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var made: Image = Image.create_from_data(width, height, false, Image.FORMAT_L8, owned.get_data())
	made.convert(Image.FORMAT_RGBA8)
	return made


static func cells_of(loaded: WorldSurfaceScript) -> Array[Image]:
	var cells: Array[Image] = loaded.cover_cells if not loaded.cover_cells.is_empty() else CoverCells.blank(loaded.width, loaded.height)
	return [cells[CoverCells.BASE], cells[CoverCells.REGION]]


static func fields_of(grounds: Image, roads: Image, offsets: Image, cells: Array[Image]) -> Texture2DArray:
	var layers: Array[Image] = [grounds, roads, offsets]
	layers.append_array(cells)
	var fields := Texture2DArray.new()
	fields.create_from_images(layers)
	return fields


static func sight_first(materials: Array[ShaderMaterial], row: int) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("sight_first", row)


static func sight(materials: Array[ShaderMaterial], on: bool, box: Vector4i) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("sight_on", on)
		each.set_shader_parameter("sight_box", box)


static func land_window(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("land_window", texture)


static func land_cuts(materials: Array[ShaderMaterial], shape: Vector4i, box: Vector4, count: int) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("land_cut_shape", shape)
		each.set_shader_parameter("land_cut_box", box)
		each.set_shader_parameter("land_cut_count", count)


static func detail_box(materials: Array[ShaderMaterial], box: Vector4i) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("detail_box", box)


static func paint(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_paint", texture)
		each.set_shader_parameter("paint_on", texture != null)
		each.set_shader_parameter("paint_ways_on", texture != null)


static func ground_maps(pictures: Dictionary[String, Texture]) -> Dictionary[String, Texture]:
	var maps: Dictionary[String, Texture] = {}
	for parameter: String in LandTable.GROUND_MAPS:
		var texture: Texture = pictures.get(parameter)
		if texture == null:
			push_warning("LandBind: %s is missing (the store's \"ground\" pack, tools/store.sh pull): the land keeps its old grass and wood" % LandTable.GROUND_MAPS[parameter])
			return {}
		maps[parameter] = texture
	return CoverCodecs.checked_ground(maps)


static func ground(materials: Array[ShaderMaterial], maps: Dictionary[String, Texture]) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("mountain_surface_on", not maps.is_empty())
		each.set_shader_parameter("ground_surface_on", not maps.is_empty())
		for parameter: String in maps:
			each.set_shader_parameter(parameter, maps[parameter])


static func field(material: ShaderMaterial, texture: Texture2DArray, first: Vector2i, held: int, unit: float, corner: Vector2,
		pictures: int = CoverCodecs.FIELD_PICTURES) -> void:
	material.set_shader_parameter("ground_field", texture)
	material.set_shader_parameter("field_first", first)
	material.set_shader_parameter("field_held", held)
	material.set_shader_parameter("field_pictures", pictures)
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


static func pass_viewport(material: ShaderMaterial) -> SubViewport:
	var made := SubViewport.new()
	made.own_world_3d = true
	made.transparent_bg = true
	made.msaa_3d = Viewport.MSAA_DISABLED
	made.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.near = 1.0
	camera.far = 4000.0
	camera.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	made.add_child(camera)
	var quad := MeshInstance3D.new()
	quad.material_override = material
	made.add_child(quad)
	return made


static func pass_segments(units: float, texel: float) -> int:
	return maxi(2, ceili(units / maxf(PASS_GRID_STEP, texel)))


static func pass_quad(units: float, across: int) -> PlaneMesh:
	var made := PlaneMesh.new()
	made.size = Vector2(units, units)
	made.subdivide_width = across - 1
	made.subdivide_depth = across - 1
	return made


static func pass_aim(target: SubViewport, mesh: PlaneMesh, middle: Vector2, pixels: Vector2i) -> void:
	var units: float = mesh.size.x
	var camera: Camera3D = target.get_child(0)
	var shown: MeshInstance3D = target.get_child(1)
	shown.mesh = mesh
	shown.position = Vector3(middle.x, 0.0, middle.y)
	shown.custom_aabb = AABB(Vector3(-units, -1000.0, -units), Vector3(units * 2.0, 2000.0, units * 2.0))
	camera.size = units
	camera.position = Vector3(middle.x, 2000.0, middle.y)
	if target.size != pixels:
		target.size = pixels
