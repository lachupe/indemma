extends "res://bake/steps/bake_step.gd"

const FAR_SHADER: Shader = preload("res://bake/land_painter/world_terrain_bake.gdshader")
const PLACE_SHADER: Shader = preload("res://bake/land_painter/land_tone.gdshader")
const Painter = preload("res://bake/steps/land_painter_bind.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LYING_MOST: int = 8
const WAIT_MS: int = 10
const NEAR_POINTS: int = WorldSurfaceScript.FINE_PER_CELL
const FAR: String = "far"
const MINI: String = "mini"

class Rig extends RefCounted:
	var viewports: Array[SubViewport] = []
	var materials: Array[ShaderMaterial] = []

class Near extends RefCounted:
	var heights: Image
	var cuts: Image
	var paint: Image
	var levels: Image

var held: Array = []
var surface := WorldSurfaceScript.new()
var far_rig: Rig
var place_rig: Rig
var plane: PlaneMesh
var plane_texel: float = 0.0
var shown: Image
var shown_texture: ImageTexture
var shown_changed: bool = false
var near_held: Array[Texture] = []

func _initialize() -> void:
	run.call_deferred()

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
	var named := FileAccess.open(jobs.path_join("driver.json.part"), FileAccess.WRITE)
	named.store_string(JSON.stringify({"driver": driver}))
	named.close()
	DirAccess.rename_absolute(jobs.path_join("driver.json.part"), jobs.path_join("driver.json"))
	var rows: Array[Dictionary] = []
	rows.assign(list_of(order as Dictionary, "tiles"))
	if rows.is_empty():
		print("far_tiles: 0 tiles in 0.0 s on %s" % driver)
		done(0)
		return
	var why: String = make_rigs(jobs, rows)
	if not why.is_empty():
		push_error("far_tiles: %s" % why)
		done(1)
		return
	var started: int = Time.get_ticks_msec()
	var kind: String = ""
	for row: Dictionary in rows:
		if kind_of(row) != kind:
			kind = kind_of(row)
			set_globals(LandTable.FAR_GLOBALS)
			if kind != FAR:
				set_globals(LandTable.PLACE_GLOBALS)
		if not await turn(jobs, row) or not await draw_row(jobs, row):
			done(1)
			return
	print("far_tiles: %d tiles in %.1f s on %s" % [rows.size(), float(Time.get_ticks_msec() - started) / 1000.0, driver])
	done(0)

static func kind_of(row: Dictionary) -> String:
	var kind: String = row.get("kind", FAR)
	return kind

static func list_of(row: Dictionary, name: String) -> Array:
	var read: Array = row[name]
	return read

static func num(row: Dictionary, name: String) -> float:
	var read: float = row[name]
	return read

static func whole(row: Dictionary, name: String) -> int:
	return int(num(row, name))

func set_globals(table: Dictionary) -> void:
	for name: String in table:
		RenderingServer.global_shader_parameter_set(name, table[name])

func make_rigs(jobs: String, rows: Array[Dictionary]) -> String:
	var far_passes: int = 0
	var place_passes: int = 0
	for row: Dictionary in rows:
		var passes: int = whole(row, "passes")
		if kind_of(row) == FAR:
			far_passes = maxi(far_passes, passes)
		else:
			place_passes = maxi(place_passes, passes)
	far_rig = make_rig(FAR_SHADER, far_passes)
	place_rig = make_rig(PLACE_SHADER, place_passes)
	var materials: Array[ShaderMaterial] = far_rig.materials + place_rig.materials
	var why: String = bind_inputs(jobs, materials)
	if not why.is_empty() or place_rig.materials.is_empty():
		return why
	for material: ShaderMaterial in place_rig.materials:
		for name: String in LandTable.PLACE_SET:
			material.set_shader_parameter(name, LandTable.PLACE_SET[name])
	return bind_shown(jobs)

func make_rig(shader: Shader, passes: int) -> Rig:
	var made := Rig.new()
	for bake_pass: int in range(passes):
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("bake_pass", bake_pass)
		var viewport: SubViewport = LandBind.pass_viewport(material)
		root.add_child(viewport)
		made.viewports.append(viewport)
		made.materials.append(material)
	return made

func bind_inputs(jobs: String, materials: Array[ShaderMaterial]) -> String:
	if not surface.load_file(jobs.path_join(BakeFolder.WORLD)):
		return surface.error
	surface.textures()
	var inputs := LandInputsFile.new()
	var refused: String = inputs.read_in(jobs)
	if not refused.is_empty():
		return refused
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(jobs.path_join("far_rasters.json")))
	if not meta is Dictionary or whole(meta as Dictionary, "width") != surface.width or whole(meta as Dictionary, "height") != surface.height:
		return "far_rasters.json does not hold the rasters of the surface's %d x %d cells" % [surface.width, surface.height]
	var per: int = whole(meta as Dictionary, "mask_texels")
	var chain: PackedByteArray = FileAccess.get_file_as_bytes(jobs.path_join("mask.bin"))
	var mask := Image.create_from_data(surface.width * per, surface.height * per, true, Image.FORMAT_R8, chain)
	var noise := ImageTexture.create_from_image(LandBind.noise_image())
	var land: Texture2DArray = LandBind.land_of(inputs)
	var mask_texture := ImageTexture.create_from_image(mask)
	var fields: Texture2DArray = LandBind.fields_of(raster_of(jobs, "grounds"), raster_of(jobs, "roads"),
		raster_of(jobs, "offsets"), [raster_of(jobs, "cover_base"), raster_of(jobs, "cover_region")])
	held = [noise, land, mask_texture, fields]
	LandBind.surface(materials, surface, Vector2.ZERO)
	LandBind.land(materials, surface, noise, inputs.palette)
	Painter.land_inputs(materials, land)
	LandBind.country(materials, true, inputs.has_rock())
	LandBind.owned(materials, true)
	LandBind.room_mask(materials, mask_texture)
	LandBind.rooms_drawn(materials, true)
	LandBind.room_fields(materials, fields)
	LandBind.sight(materials, false, Vector4i.ZERO)
	LandBind.detail_box(materials, Vector4i.ZERO)
	Painter.paint(materials, null)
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
	return ""

func bind_shown(jobs: String) -> String:
	var wide: int = surface.classes.get_width()
	var deep: int = surface.classes.get_height()
	var raw: PackedByteArray = BakeFolder.inflate(jobs.path_join("classes_shown.bin"), wide * deep * 4)
	if raw.is_empty():
		return "classes_shown.bin does not hold the %d x %d classes" % [wide, deep]
	shown = Image.create_from_data(wide, deep, false, Image.FORMAT_RGBA8, raw)
	shown_texture = ImageTexture.create_from_image(mipmapped(shown))
	Painter.classes(place_rig.materials, shown_texture)
	return ""

static func mipmapped(image: Image) -> Image:
	var made := image.duplicate() as Image
	made.generate_mipmaps()
	return made

func show_classes(jobs: String, row: Dictionary) -> bool:
	if kind_of(row) == MINI:
		var at := Vector2i(vector_of(row, "classes_at"))
		var size := Vector2i(vector_of(row, "classes_size"))
		var raw: PackedByteArray = FileAccess.get_file_as_bytes(jobs.path_join(str(row["classes"])))
		if raw.size() != size.x * size.y * 4:
			push_error("far_tiles: %s is %d bytes, not %d x %d classes" % [row["classes"], raw.size(), size.x, size.y])
			return false
		var laid := shown.duplicate() as Image
		laid.blit_rect(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, raw), Rect2i(Vector2i.ZERO, size), at)
		shown_texture.update(mipmapped(laid))
		shown_changed = true
	elif shown_changed:
		shown_texture.update(mipmapped(shown))
		shown_changed = false
	return true

func raster_of(jobs: String, name: String) -> Image:
	return Image.create_from_data(surface.width, surface.height, false, Image.FORMAT_RGBA8,
		FileAccess.get_file_as_bytes(jobs.path_join("%s.bin" % name)))

static func vector_of(row: Dictionary, name: String) -> Vector2:
	var pair := PackedFloat32Array(list_of(row, name))
	return Vector2(pair[0], pair[1])

static func lying(jobs: String) -> int:
	var count: int = 0
	for name: String in DirAccess.get_files_at(jobs):
		if name.begins_with("drawn_") and name.ends_with(".bin"):
			count += 1
	return count

func turn(jobs: String, row: Dictionary) -> bool:
	var stop: String = jobs.path_join("stop")
	var given: String = jobs.path_join("cover_%s.bin" % row["name"])
	while lying(jobs) > LYING_MOST or not FileAccess.file_exists(given):
		if FileAccess.file_exists(stop):
			break
		OS.delay_msec(WAIT_MS)
		await process_frame
	if FileAccess.file_exists(stop):
		push_error("far_tiles: stopped by its driver")
		return false
	return true

static func corner_of(row: Dictionary) -> Vector2:
	if row.has("corner"):
		return vector_of(row, "corner") * 2.0
	var texel: float = num(row, "texel")
	return Vector2(num(row, "x"), num(row, "s")) * texel * num(row, "tile") - Vector2.ONE * texel * num(row, "apron")

static func pixels_of(row: Dictionary) -> Vector2i:
	if row.has("size"):
		return Vector2i(vector_of(row, "size") * 2.0 / num(row, "texel"))
	return Vector2i.ONE * (whole(row, "tile") + 2 * whole(row, "apron"))

func draw_row(jobs: String, row: Dictionary) -> bool:
	var place: bool = kind_of(row) != FAR
	var rig: Rig = place_rig if place else far_rig
	var texel: float = num(row, "texel")
	var pixels: Vector2i = pixels_of(row)
	var corner: Vector2 = corner_of(row)
	var units: Vector2 = Vector2(pixels) * texel
	var side: int = maxi(pixels.x, pixels.y)
	var near := Near.new()
	var field: Texture2DArray = given_of(jobs, row, side, near)
	if field == null or place and not show_classes(jobs, row):
		return false
	Painter.field(rig.materials, field, texel, corner)
	if place:
		bind_near(rig.materials, near, row)
	if plane == null or plane.size != units or plane_texel != texel:
		plane = Painter.quad(units, texel)
		plane_texel = texel
	var passes: int = whole(row, "passes")
	for bake_pass: int in range(passes):
		if not place:
			rig.materials[bake_pass].set_shader_parameter("spacing", texel)
		Painter.aim(rig.viewports[bake_pass], plane, corner + units * 0.5, pixels)
		rig.viewports[bake_pass].render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path: String = jobs.path_join("drawn_%s.bin" % row["name"])
	var out := FileAccess.open(path + ".part", FileAccess.WRITE)
	for bake_pass: int in range(passes):
		var image: Image = rig.viewports[bake_pass].get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		out.store_buffer(image.get_data())
	out.close()
	return DirAccess.rename_absolute(path + ".part", path) == OK

func given_of(jobs: String, row: Dictionary, side: int, near: Near) -> Texture2DArray:
	var points: int = int(PackedFloat32Array(list_of(row, "window"))[2]) * NEAR_POINTS if row.has("window") else 0
	var pictures: int = CoverCodecs.FIELD_NEAR_PICTURES if points > 0 else CoverCodecs.FIELD_PICTURES
	var picture_size: int = side * side * 4
	var size: int = picture_size * pictures + points * points * (2 + 1 + 8 + 4)
	var name: String = "cover_%s.bin" % row["name"]
	var raw: PackedByteArray = BakeFolder.inflate(jobs.path_join(name), size)
	if raw.is_empty():
		push_error("far_tiles: %s does not inflate to %d bytes" % [name, size])
		return null
	var layers: Array[Image] = []
	for picture: int in range(pictures):
		layers.append(Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, raw.slice(picture * picture_size, (picture + 1) * picture_size)))
	if points > 0:
		var heights_at: int = picture_size * pictures
		var cuts_at: int = heights_at + points * points * 2
		var paint_at: int = cuts_at + points * points
		var levels_at: int = paint_at + points * points * 8
		near.heights = Image.create_from_data(points, points, false, Image.FORMAT_RH, raw.slice(heights_at, cuts_at))
		near.cuts = Image.create_from_data(points, points, false, Image.FORMAT_R8, raw.slice(cuts_at, paint_at))
		near.cuts.convert(near.heights.get_format())
		near.paint = Image.create_from_data(points * 2, points, false, Image.FORMAT_RGBA8, raw.slice(paint_at, levels_at))
		near.levels = Image.create_from_data(points, points, false, Image.FORMAT_RF, raw.slice(levels_at))
	var field := Texture2DArray.new()
	field.create_from_images(layers)
	return field

func bind_near(materials: Array[ShaderMaterial], near: Near, row: Dictionary) -> void:
	var window := PackedFloat32Array(list_of(row, "window"))
	var rect := Vector4(window[0], window[1], window[2], 1.0)
	var heights := Texture2DArray.new()
	heights.create_from_images([near.heights, near.cuts])
	var paint := ImageTexture.create_from_image(near.paint)
	var levels := ImageTexture.create_from_image(near.levels)
	near_held = [heights, paint, levels]
	Painter.near(materials, heights, rect)
	Painter.paint(materials, paint)
	Painter.water_levels(levels, rect)
