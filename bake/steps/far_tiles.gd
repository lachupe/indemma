extends "res://bake/steps/bake_step.gd"

const PRODUCER: Shader = preload("res://src/runtime/world/shaders/world_terrain_bake.gdshader")
const FIELD_PICTURES: int = 5
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var viewports: Array[SubViewport] = []
var materials: Array[ShaderMaterial] = []
var held: Array = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var jobs: String = argument("jobs")
	var order: Variant = null if jobs.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(jobs.path_join("jobs.json")))
	if not order is Dictionary:
		push_error("far_tiles: --jobs=DIR with DIR/jobs.json is required")
		done(2)
		return
	var method: String = RenderingServer.get_current_rendering_method()
	if method != LandTable.FAR_METHOD:
		push_error("far_tiles: drawn on %s, the far levels are drawn on %s (LandTable.FAR_METHOD, bake/land_table.py)" % [method, LandTable.FAR_METHOD])
		done(2)
		return
	var driver: String = "%s %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()]
	var named := FileAccess.open(jobs.path_join("driver.json"), FileAccess.WRITE)
	named.store_string(JSON.stringify({"driver": driver}))
	named.close()
	var tiles: Array = (order as Dictionary).get("tiles", []) as Array
	if tiles.is_empty():
		print("far_tiles: 0 tiles in 0.0 s on %s" % driver)
		done(0)
		return
	var passes: int = 0
	for tile: Variant in tiles:
		passes = maxi(passes, int((tile as Dictionary)["passes"]))
	make_viewports(passes)
	var why: String = bind_inputs(jobs)
	if not why.is_empty():
		push_error("far_tiles: %s" % why)
		done(1)
		return
	var started: int = Time.get_ticks_msec()
	for tile: Variant in tiles:
		var row: Dictionary = tile
		var drawn: PackedByteArray = await draw_tile(jobs, row)
		if drawn.is_empty():
			done(1)
			return
		var out := FileAccess.open(jobs.path_join("drawn_%s.bin" % row["name"]), FileAccess.WRITE)
		out.store_buffer(drawn)
		out.close()
	print("far_tiles: %d tiles in %.1f s on %s" % [tiles.size(), float(Time.get_ticks_msec() - started) / 1000.0, driver])
	done(0)

func make_viewports(passes: int) -> void:
	for bake_pass: int in range(passes):
		var material := ShaderMaterial.new()
		material.shader = PRODUCER
		var viewport: SubViewport = LandBind.pass_viewport(material)
		root.add_child(viewport)
		viewports.append(viewport)
		materials.append(material)

func bind_inputs(jobs: String) -> String:
	var surface := WorldSurfaceScript.new()
	if not surface.load_file(jobs.path_join(BakeFolder.WORLD)):
		return surface.error
	surface.textures()
	var inputs := LandInputsFile.new()
	var refused: String = inputs.read_in(jobs)
	if not refused.is_empty():
		return refused
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(jobs.path_join("far_rasters.json")))
	if not meta is Dictionary or int(meta["width"]) != surface.width or int(meta["height"]) != surface.height:
		return "far_rasters.json does not hold the rasters of the surface's %d x %d cells" % [surface.width, surface.height]
	var per: int = int(meta["mask_texels"])
	var chain: PackedByteArray = FileAccess.get_file_as_bytes(jobs.path_join("mask.bin"))
	var mask := Image.create_from_data(surface.width * per, surface.height * per, true, Image.FORMAT_R8, chain)
	var noise := ImageTexture.create_from_image(LandBind.noise_image())
	var land: Texture2DArray = LandBind.land_of(inputs)
	var mask_texture := ImageTexture.create_from_image(mask)
	var fields: Texture2DArray = LandBind.fields_of(raster_of(jobs, "grounds", surface), raster_of(jobs, "roads", surface),
		raster_of(jobs, "offsets", surface), [raster_of(jobs, "cover_base", surface), raster_of(jobs, "cover_region", surface)])
	held = [surface, noise, land, mask_texture, fields]
	LandBind.surface(materials, surface, Vector2.ZERO)
	LandBind.land(materials, surface, noise, inputs.palette)
	LandBind.land_inputs(materials, land)
	LandBind.country(materials, true, inputs.has_rock())
	LandBind.owned(materials, true)
	LandBind.room_mask(materials, mask_texture)
	LandBind.rooms_drawn(materials, true)
	LandBind.room_fields(materials, fields)
	LandBind.sight(materials, false, Vector4i.ZERO)
	LandBind.detail_box(materials, Vector4i.ZERO)
	LandBind.paint(materials, null)
	var pictures: Dictionary[String, Texture] = {
		"gs_albedo_map": load("res://assets/ground/ground_albedo_height.webp") as Texture,
		"gs_normal_map": load("res://assets/ground/ground_normals.webp") as Texture,
	}
	LandBind.ground(materials, LandBind.ground_maps(pictures))
	for material: ShaderMaterial in materials:
		for name: String in LandTable.BAKE_SET:
			material.set_shader_parameter(name, LandTable.BAKE_SET[name])
		for name: String in LandTable.FAR_SET:
			material.set_shader_parameter(name, LandTable.FAR_SET[name])
	for name: String in LandTable.FAR_GLOBALS:
		RenderingServer.global_shader_parameter_set(name, LandTable.FAR_GLOBALS[name])
	return ""

func raster_of(jobs: String, name: String, surface: WorldSurfaceScript) -> Image:
	return Image.create_from_data(surface.width, surface.height, false, Image.FORMAT_RGBA8,
		FileAccess.get_file_as_bytes(jobs.path_join("%s.bin" % name)))

func field_of(jobs: String, row: Dictionary, side: int) -> Texture2DArray:
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(jobs.path_join("cover_%s.bin" % row["name"]))
	var size: int = side * side * 4
	if raw.size() != size * FIELD_PICTURES:
		push_error("far_tiles: cover_%s.bin is %d bytes, not %d" % [row["name"], raw.size(), size * FIELD_PICTURES])
		return null
	var layers: Array[Image] = []
	for picture: int in range(FIELD_PICTURES):
		layers.append(Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, raw.slice(picture * size, (picture + 1) * size)))
	var field := Texture2DArray.new()
	field.create_from_images(layers)
	return field

func draw_tile(jobs: String, row: Dictionary) -> PackedByteArray:
	var texel: float = float(row["texel"])
	var side: int = int(row["tile"]) + 2 * int(row["apron"])
	var units: float = texel * float(side)
	var corner := Vector2(float(row["x"]), float(row["s"])) * texel * float(row["tile"]) - Vector2.ONE * texel * float(row["apron"])
	var middle: Vector2 = corner + Vector2.ONE * units * 0.5
	var field: Texture2DArray = field_of(jobs, row, side)
	if field == null:
		return PackedByteArray()
	var plane: PlaneMesh = LandBind.pass_quad(units, LandBind.pass_segments(units, texel))
	var out := PackedByteArray()
	for bake_pass: int in range(int(row["passes"])):
		var material: ShaderMaterial = materials[bake_pass]
		LandBind.field(material, field, Vector2i.ZERO, 1, texel, corner + Vector2.ONE * texel * 0.5)
		material.set_shader_parameter("spacing", texel)
		material.set_shader_parameter("bake_pass", bake_pass)
		LandBind.pass_aim(viewports[bake_pass], plane, middle, Vector2i(side, side))
		viewports[bake_pass].render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for bake_pass: int in range(int(row["passes"])):
		var image: Image = viewports[bake_pass].get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		out.append_array(image.get_data())
	return out
