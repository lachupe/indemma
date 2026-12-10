extends "res://bake/steps/bake_step.gd"

const PRODUCER: Shader = preload("res://src/runtime/world/shaders/world_terrain_bake.gdshader")
const FIELD_PICTURES: int = 5
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var viewports: Array[SubViewport] = []
var cameras: Array[Camera3D] = []
var quads: Array[MeshInstance3D] = []
var materials: Array[ShaderMaterial] = []
var held: Array = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var jobs: String = BakeLoad.argument("jobs")
	var order: Variant = null if jobs.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(jobs.path_join("jobs.json")))
	if not order is Dictionary:
		push_error("far_tiles: --jobs=DIR with DIR/jobs.json is required")
		done(2)
		return
	var tiles: Array = (order as Dictionary).get("tiles", []) as Array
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
	var driver: String = "%s %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()]
	var finished := FileAccess.open(jobs.path_join("done.json"), FileAccess.WRITE)
	finished.store_string(JSON.stringify({"driver": driver, "tiles": tiles.size(), "ms": Time.get_ticks_msec() - started}))
	finished.close()
	print("far_tiles: %d tiles in %.1f s on %s" % [tiles.size(), float(Time.get_ticks_msec() - started) / 1000.0, driver])
	done(0)

func make_viewports(passes: int) -> void:
	for bake_pass: int in range(passes):
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.transparent_bg = true
		viewport.msaa_3d = Viewport.MSAA_DISABLED
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.near = 1.0
		camera.far = 4000.0
		camera.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
		viewport.add_child(camera)
		var quad := MeshInstance3D.new()
		var material := ShaderMaterial.new()
		material.shader = PRODUCER
		quad.material_override = material
		viewport.add_child(quad)
		root.add_child(viewport)
		viewports.append(viewport)
		cameras.append(camera)
		quads.append(quad)
		materials.append(material)

func bind_inputs(jobs: String) -> String:
	var surface := WorldSurfaceScript.new()
	if not surface.load_file(jobs.path_join(BakeFolder.WORLD)):
		return surface.error
	surface.textures()
	var inputs: LandInputsFile = LandInputsFile.open(jobs)
	if inputs == null:
		return "no %s in %s" % [LandInputsFile.FILE, jobs]
	var rows: RoomRowsFile = RoomRowsFile.open(jobs)
	if rows == null:
		return "no room rows in %s" % jobs
	var table: GroundTable = GroundTable.of_rows(rows)
	var input: GroundRaster.BaseInput = GroundRaster.input_of(table, GroundInput.of_rows(rows, table), rows, GroundSight.far(rows),
		Rect2i(surface.west, surface.north, surface.width, surface.height), rows.paths_drawn)
	var built: Dictionary = GroundRaster.build(input)
	var base: GroundRaster.Base = built["base"]
	var chain: PackedByteArray = built["chain"]
	var mask := Image.create_from_data(surface.width * GroundRaster.MASK_TEXELS, surface.height * GroundRaster.MASK_TEXELS, true,
		Image.FORMAT_R8, chain)
	var noise := ImageTexture.create_from_image(LandBind.noise_image())
	var country := ImageTexture.create_from_image(inputs.country())
	var rock: Image = inputs.region_rock()
	var rock_texture: ImageTexture = ImageTexture.create_from_image(rock) if rock != null else null
	var owned := ImageTexture.create_from_image(inputs.owned())
	var mask_texture := ImageTexture.create_from_image(mask)
	var fields: Texture2DArray = LandBind.fields_of(image_of(base.grounds, surface), image_of(base.roads, surface),
		image_of(base.offsets, surface), surface)
	held = [surface, noise, country, rock_texture, owned, mask_texture, fields]
	LandBind.surface(materials, surface, Vector2.ZERO)
	LandBind.land(materials, surface, noise, inputs.palette)
	LandBind.country(materials, country, rock_texture)
	LandBind.owned(materials, owned)
	LandBind.room_mask(materials, mask_texture)
	LandBind.rooms_drawn(materials, true)
	LandBind.room_fields(materials, fields)
	LandBind.sight(materials, false, Vector4i.ZERO)
	LandBind.detail_box(materials, Vector4i.ZERO)
	LandBind.paint(materials, null)
	LandBind.ground(materials, LandBind.ground_maps())
	for material: ShaderMaterial in materials:
		for name: String in LandTable.BAKE_SET:
			material.set_shader_parameter(name, LandTable.BAKE_SET[name])
		for name: String in LandTable.FAR_SET:
			material.set_shader_parameter(name, LandTable.FAR_SET[name])
	for name: String in LandTable.FAR_GLOBALS:
		RenderingServer.global_shader_parameter_set(name, LandTable.FAR_GLOBALS[name])
	return ""

func image_of(bytes: PackedByteArray, surface: WorldSurfaceScript) -> Image:
	return Image.create_from_data(surface.width, surface.height, false, Image.FORMAT_RGBA8, bytes)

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
	var plane := PlaneMesh.new()
	plane.size = Vector2(units, units)
	var out := PackedByteArray()
	for bake_pass: int in range(int(row["passes"])):
		var material: ShaderMaterial = materials[bake_pass]
		LandBind.field(material, field, Vector2i.ZERO, 1, texel, corner + Vector2.ONE * texel * 0.5)
		material.set_shader_parameter("spacing", texel)
		material.set_shader_parameter("bake_pass", bake_pass)
		quads[bake_pass].mesh = plane
		quads[bake_pass].position = Vector3(middle.x, 0.0, middle.y)
		quads[bake_pass].custom_aabb = AABB(Vector3(-units, -1000.0, -units), Vector3(units * 2.0, 2000.0, units * 2.0))
		cameras[bake_pass].size = units
		cameras[bake_pass].position = Vector3(middle.x, 2000.0, middle.y)
		viewports[bake_pass].size = Vector2i(side, side)
		viewports[bake_pass].render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for bake_pass: int in range(int(row["passes"])):
		var image: Image = viewports[bake_pass].get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		out.append_array(image.get_data())
	return out
