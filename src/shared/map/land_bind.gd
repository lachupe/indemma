class_name LandBind
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const PASS_GRID_STEP: float = 0.5


static func surface(materials: Array[ShaderMaterial], loaded: WorldSurfaceScript, origin: Vector2) -> void:
	LapSpy.lap("land_bind:9")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:10")
		loaded.bind(each)
		LapSpy.lap("land_bind:11")
		each.set_shader_parameter("world_origin", origin)


static func land(materials: Array[ShaderMaterial], loaded: WorldSurfaceScript, noise: Texture2D, palette: Dictionary) -> void:
	LapSpy.lap("land_bind:15")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:16")
		each.set_shader_parameter("world_classes", loaded.classes_texture)
		LapSpy.lap("land_bind:17")
		each.set_shader_parameter("world_sea_mask", loaded.sea_mask_texture)
		LapSpy.lap("land_bind:18")
		loaded.bind_faces(each)
		LapSpy.lap("land_bind:19")
		each.set_shader_parameter("noise_map", noise)
		LapSpy.lap("land_bind:20")
		each.set_shader_parameter("cover_held_tables", CoverCodecs.held_tables())
		LapSpy.lap("land_bind:21")
		each.set_shader_parameter("cover_all_tables", CoverCodecs.all_tables())
		LapSpy.lap("land_bind:22")
		each.set_shader_parameter("base", -SurfaceRank.LAND_UNDER)
		LapSpy.lap("land_bind:23")
		for key: String in palette:
			LapSpy.lap("land_bind:24")
			each.set_shader_parameter(key, palette[key])


static func land_of(inputs: LandInputsFile) -> Texture2DArray:
	LapSpy.lap("land_bind:28")
	var rock: Image = inputs.region_rock()
	LapSpy.lap("land_bind:29")
	var layers: Array[Image] = [inputs.country(), inputs.owned(),
		rock if rock != null else Image.create_empty(inputs.width, inputs.height, false, Image.FORMAT_RGBA8)]
	LapSpy.lap("land_bind:31")
	for layer: Image in layers:
		LapSpy.lap("land_bind:32")
		layer.convert(Image.FORMAT_RGBA8)
	LapSpy.lap("land_bind:33")
	var land := Texture2DArray.new()
	LapSpy.lap("land_bind:34")
	land.create_from_images(layers)
	LapSpy.lap("land_bind:35")
	return land


static func country(materials: Array[ShaderMaterial], on: bool, rock: bool) -> void:
	LapSpy.lap("land_bind:39")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:40")
		each.set_shader_parameter("country_on", on)
		LapSpy.lap("land_bind:41")
		each.set_shader_parameter("region_rock_on", on and rock)


static func owned(materials: Array[ShaderMaterial], on: bool) -> void:
	LapSpy.lap("land_bind:45")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:46")
		each.set_shader_parameter("owned_on", on)


static func room_mask(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	LapSpy.lap("land_bind:50")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:51")
		each.set_shader_parameter("room_mask", texture)


static func rooms_drawn(materials: Array[ShaderMaterial], on: bool) -> void:
	LapSpy.lap("land_bind:55")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:56")
		each.set_shader_parameter("rooms_drawn", on)


static func room_fields(materials: Array[ShaderMaterial], fields: Texture2DArray) -> void:
	LapSpy.lap("land_bind:60")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:61")
		each.set_shader_parameter("room_fields", fields)


static func land_fields(grounds: Image, cells: Array[Image], owned: Image) -> Texture2DArray:
	LapSpy.lap("land_bind:65")
	var layers: Array[Image] = [grounds]
	LapSpy.lap("land_bind:66")
	layers.append_array(cells)
	LapSpy.lap("land_bind:67")
	layers.append(owned)
	LapSpy.lap("land_bind:68")
	var fields := Texture2DArray.new()
	LapSpy.lap("land_bind:69")
	fields.create_from_images(layers)
	LapSpy.lap("land_bind:70")
	return fields


static func owned_layer(owned: Image, width: int, height: int) -> Image:
	LapSpy.lap("land_bind:74")
	if owned == null or owned.get_width() != width or owned.get_height() != height:
		LapSpy.lap("land_bind:75")
		return Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	LapSpy.lap("land_bind:76")
	var made: Image = Image.create_from_data(width, height, false, Image.FORMAT_L8, owned.get_data())
	LapSpy.lap("land_bind:77")
	made.convert(Image.FORMAT_RGBA8)
	LapSpy.lap("land_bind:78")
	return made


static func cells_of(loaded: WorldSurfaceScript) -> Array[Image]:
	LapSpy.lap("land_bind:82")
	var cells: Array[Image] = loaded.cover_cells if not loaded.cover_cells.is_empty() else CoverCells.blank(loaded.width, loaded.height)
	LapSpy.lap("land_bind:83")
	return [cells[CoverCells.BASE], cells[CoverCells.REGION]]


static func fields_of(grounds: Image, roads: Image, offsets: Image, cells: Array[Image]) -> Texture2DArray:
	LapSpy.lap("land_bind:87")
	var layers: Array[Image] = [grounds, roads, offsets]
	LapSpy.lap("land_bind:88")
	layers.append_array(cells)
	LapSpy.lap("land_bind:89")
	var fields := Texture2DArray.new()
	LapSpy.lap("land_bind:90")
	fields.create_from_images(layers)
	LapSpy.lap("land_bind:91")
	return fields


static func sight_first(materials: Array[ShaderMaterial], row: int) -> void:
	LapSpy.lap("land_bind:95")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:96")
		each.set_shader_parameter("sight_first", row)


static func sight(materials: Array[ShaderMaterial], on: bool, box: Vector4i) -> void:
	LapSpy.lap("land_bind:100")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:101")
		each.set_shader_parameter("sight_on", on)
		LapSpy.lap("land_bind:102")
		each.set_shader_parameter("sight_box", box)


static func land_window(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	LapSpy.lap("land_bind:106")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:107")
		each.set_shader_parameter("land_window", texture)


static func land_cuts(materials: Array[ShaderMaterial], shape: Vector4i, box: Vector4, count: int) -> void:
	LapSpy.lap("land_bind:111")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:112")
		each.set_shader_parameter("land_cut_shape", shape)
		LapSpy.lap("land_bind:113")
		each.set_shader_parameter("land_cut_box", box)
		LapSpy.lap("land_bind:114")
		each.set_shader_parameter("land_cut_count", count)


static func detail_box(materials: Array[ShaderMaterial], box: Vector4i) -> void:
	LapSpy.lap("land_bind:118")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:119")
		each.set_shader_parameter("detail_box", box)


static func ground_maps(pictures: Dictionary[String, Texture]) -> Dictionary[String, Texture]:
	LapSpy.lap("land_bind:123")
	var maps: Dictionary[String, Texture] = {}
	LapSpy.lap("land_bind:124")
	for parameter: String in LandTable.GROUND_MAPS:
		LapSpy.lap("land_bind:125")
		var texture: Texture = pictures.get(parameter)
		LapSpy.lap("land_bind:126")
		if texture == null:
			LapSpy.lap("land_bind:127")
			push_warning("LandBind: %s is missing (the store's \"ground\" pack, tools/store.sh pull): the land keeps its old grass and wood" % LandTable.GROUND_MAPS[parameter])
			LapSpy.lap("land_bind:128")
			return {}
		LapSpy.lap("land_bind:129")
		maps[parameter] = texture
	LapSpy.lap("land_bind:130")
	return CoverCodecs.checked_ground(maps)


static func ground(materials: Array[ShaderMaterial], maps: Dictionary[String, Texture]) -> void:
	LapSpy.lap("land_bind:134")
	for each: ShaderMaterial in materials:
		LapSpy.lap("land_bind:135")
		each.set_shader_parameter("mountain_surface_on", not maps.is_empty())
		LapSpy.lap("land_bind:136")
		each.set_shader_parameter("ground_surface_on", not maps.is_empty())
		LapSpy.lap("land_bind:137")
		for parameter: String in maps:
			LapSpy.lap("land_bind:138")
			each.set_shader_parameter(parameter, maps[parameter])


static func ring(material: ShaderMaterial, spacing: float, coarse: float, half: float, skirt: float, split: bool) -> void:
	LapSpy.lap("land_bind:142")
	material.set_shader_parameter("spacing", spacing)
	LapSpy.lap("land_bind:143")
	material.set_shader_parameter("coarse", coarse)
	LapSpy.lap("land_bind:144")
	material.set_shader_parameter("ring_half", half)
	LapSpy.lap("land_bind:145")
	material.set_shader_parameter("skirt_depth", skirt)
	LapSpy.lap("land_bind:146")
	material.set_shader_parameter("split_on", split)


static func tables_texture() -> ImageTexture:
	LapSpy.lap("land_bind:150")
	return ImageTexture.create_from_image(CoverCodecs.tables_image())


static func noise_image(size: int = 256) -> Image:
	LapSpy.lap("land_bind:154")
	var layers: Array[Image] = []
	LapSpy.lap("land_bind:155")
	for kind: int in range(4):
		LapSpy.lap("land_bind:156")
		var noise := FastNoiseLite.new()
		LapSpy.lap("land_bind:157")
		noise.seed = 1729 + kind
		LapSpy.lap("land_bind:158")
		match kind:
			0:
				LapSpy.lap("land_bind:160")
				noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
				LapSpy.lap("land_bind:161")
				noise.fractal_type = FastNoiseLite.FRACTAL_FBM
				LapSpy.lap("land_bind:162")
				noise.fractal_octaves = 4
				LapSpy.lap("land_bind:163")
				noise.frequency = 8.0 / size
			1:
				LapSpy.lap("land_bind:165")
				noise.noise_type = FastNoiseLite.TYPE_CELLULAR
				LapSpy.lap("land_bind:166")
				noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
				LapSpy.lap("land_bind:167")
				noise.frequency = 16.0 / size
			2:
				LapSpy.lap("land_bind:169")
				noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
				LapSpy.lap("land_bind:170")
				noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
				LapSpy.lap("land_bind:171")
				noise.fractal_octaves = 4
				LapSpy.lap("land_bind:172")
				noise.frequency = 6.0 / size
			3:
				LapSpy.lap("land_bind:174")
				noise.noise_type = FastNoiseLite.TYPE_VALUE
				LapSpy.lap("land_bind:175")
				noise.frequency = 64.0 / size
		LapSpy.lap("land_bind:176")
		layers.append(noise.get_seamless_image(size, size))
	LapSpy.lap("land_bind:177")
	var channels: Array[PackedByteArray] = []
	LapSpy.lap("land_bind:178")
	for layer: Image in layers:
		LapSpy.lap("land_bind:179")
		layer.convert(Image.FORMAT_L8)
		LapSpy.lap("land_bind:180")
		channels.append(layer.get_data())
	LapSpy.lap("land_bind:181")
	var data := PackedByteArray()
	LapSpy.lap("land_bind:182")
	data.resize(size * size * 4)
	LapSpy.lap("land_bind:183")
	for index: int in range(size * size):
		LapSpy.lap("land_bind:184")
		data[index * 4] = channels[0][index]
		LapSpy.lap("land_bind:185")
		data[index * 4 + 1] = channels[1][index]
		LapSpy.lap("land_bind:186")
		data[index * 4 + 2] = channels[2][index]
		LapSpy.lap("land_bind:187")
		data[index * 4 + 3] = channels[3][index]
	LapSpy.lap("land_bind:188")
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	LapSpy.lap("land_bind:189")
	image.generate_mipmaps()
	LapSpy.lap("land_bind:190")
	return image


static func pass_viewport(material: ShaderMaterial) -> SubViewport:
	LapSpy.lap("land_bind:194")
	var made := SubViewport.new()
	LapSpy.lap("land_bind:195")
	made.own_world_3d = true
	LapSpy.lap("land_bind:196")
	made.transparent_bg = true
	LapSpy.lap("land_bind:197")
	made.msaa_3d = Viewport.MSAA_DISABLED
	LapSpy.lap("land_bind:198")
	made.render_target_update_mode = SubViewport.UPDATE_DISABLED
	LapSpy.lap("land_bind:199")
	var camera := Camera3D.new()
	LapSpy.lap("land_bind:200")
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	LapSpy.lap("land_bind:201")
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	LapSpy.lap("land_bind:202")
	camera.near = 1.0
	LapSpy.lap("land_bind:203")
	camera.far = 4000.0
	LapSpy.lap("land_bind:204")
	camera.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	LapSpy.lap("land_bind:205")
	made.add_child(camera)
	LapSpy.lap("land_bind:206")
	var quad := MeshInstance3D.new()
	LapSpy.lap("land_bind:207")
	quad.material_override = material
	LapSpy.lap("land_bind:208")
	made.add_child(quad)
	LapSpy.lap("land_bind:209")
	return made


static func pass_segments(units: float, texel: float) -> int:
	LapSpy.lap("land_bind:213")
	return maxi(2, ceili(units / maxf(PASS_GRID_STEP, texel)))


static func pass_quad(units: float, across: int) -> PlaneMesh:
	LapSpy.lap("land_bind:217")
	var made := PlaneMesh.new()
	LapSpy.lap("land_bind:218")
	made.size = Vector2(units, units)
	LapSpy.lap("land_bind:219")
	made.subdivide_width = across - 1
	LapSpy.lap("land_bind:220")
	made.subdivide_depth = across - 1
	LapSpy.lap("land_bind:221")
	return made


static func pass_aim(target: SubViewport, mesh: PlaneMesh, middle: Vector2, pixels: Vector2i) -> void:
	LapSpy.lap("land_bind:225")
	var units: float = mesh.size.x
	LapSpy.lap("land_bind:226")
	var camera: Camera3D = target.get_child(0)
	LapSpy.lap("land_bind:227")
	var shown: MeshInstance3D = target.get_child(1)
	LapSpy.lap("land_bind:228")
	shown.mesh = mesh
	LapSpy.lap("land_bind:229")
	shown.position = Vector3(middle.x, 0.0, middle.y)
	LapSpy.lap("land_bind:230")
	shown.custom_aabb = AABB(Vector3(-units, -1000.0, -units), Vector3(units * 2.0, 2000.0, units * 2.0))
	LapSpy.lap("land_bind:231")
	camera.size = units
	LapSpy.lap("land_bind:232")
	camera.position = Vector3(middle.x, 2000.0, middle.y)
	LapSpy.lap("land_bind:233")
	if target.size != pixels:
		LapSpy.lap("land_bind:234")
		target.size = pixels
