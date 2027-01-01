extends "res://bake/steps/bake_step.gd"

const FAR_SHADER: Shader = preload("res://bake/land_painter/world_terrain_bake.gdshader")
const PLACE_SHADER: Shader = preload("res://bake/land_painter/land_tone.gdshader")
const REDUCE_SHADER: Shader = preload("res://bake/land_painter/land_reduce.gdshader")
const Painter = preload("res://bake/steps/land_painter_bind.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LYING_MOST: int = 8
const WAIT_MS: int = 10
const NEAR_POINTS: int = WorldSurfaceScript.FINE_PER_CELL
const CROWNS_FROM: float = 0.25
const CROWNS_TO: float = 0.7
const HOLLOW_FROM: float = 0.38
const HOLLOW_TO: float = 0.78
const FAR: String = "far"
const MINI: String = "mini"
const FOUND: String = "found"
const FACES_FOUND: String = "faces_found.bin"

class Rig extends RefCounted:
	var viewports: Array[SubViewport] = []
	var materials: Array[ShaderMaterial] = []

class Near extends RefCounted:
	var heights: Image
	var cuts: Image
	var paint: Image
	var levels: Image

class Given extends RefCounted:
	var task: int = -1
	var layers: Array[Image] = []
	var near := Near.new()
	var refused: String = ""

var held: Array = []
var ahead: Given
var surface := WorldSurfaceScript.new()
var far_rig: Rig
var place_rig: Rig
var plane: PlaneMesh
var plane_texel: float = 0.0
var shown: Image
var shown_texture: ImageTexture
var shown_changed: bool = false
var faces_plain: Image = null
var near_held: Array[Texture] = []
var reducers: Array[SubViewport] = []
var reduce_materials: Array[ShaderMaterial] = []
var flat_crowns: float = 0.0
var flat_hollow: float = 0.0
var input_wait_usec: int = 0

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
	if not write_output(jobs.path_join("driver.json"), JSON.stringify({"driver": driver}).to_utf8_buffer()):
		done(1)
		return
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
	for at: int in range(rows.size()):
		var row: Dictionary = rows[at]
		if kind_of(row) != kind:
			kind = kind_of(row)
			set_globals(LandTable.FAR_GLOBALS)
			if kind != FAR:
				set_globals(LandTable.PLACE_GLOBALS)
		var ready: bool = await turn(jobs, row)
		var given: Given = given_of(jobs, row) if ready else null
		if at + 1 < rows.size() and given != null:
			read_ahead(jobs, rows[at + 1])
		if given == null or not await draw_row(jobs, row, given):
			finish_reading()
			done(1)
			return
	print("far_tiles: %d tiles in %.1f s on %s" % [rows.size(), float(Time.get_ticks_msec() - started) / 1000.0, driver])
	var waited: String = JSON.stringify({"input_wait_s": float(input_wait_usec) / 1000000.0})
	if not write_output(jobs.path_join("waited.json"), waited.to_utf8_buffer()):
		done(1)
		return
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
	var noise_picture: Image = LandBind.noise_image()
	var flats: Vector2 = flat_means(noise_picture)
	flat_crowns = flats.x
	flat_hollow = flats.y
	var noise := ImageTexture.create_from_image(noise_picture)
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

func show_faces(jobs: String, row: Dictionary) -> bool:
	var found: bool = kind_of(row) == FOUND
	if found == (faces_plain != null):
		return true
	if not found:
		surface.faces_texture.update(faces_plain)
		faces_plain = null
		return true
	var plain: Image = surface.faces_texture.get_image()
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(jobs.path_join(FACES_FOUND))
	if raw.size() != plain.get_data().size():
		push_error("far_tiles: %s is %d bytes, not the %d of the faces" % [FACES_FOUND, raw.size(), plain.get_data().size()])
		return false
	surface.faces_texture.update(Image.create_from_data(plain.get_width(), plain.get_height(), false, plain.get_format(), raw))
	faces_plain = plain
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
		var lacking: bool = not FileAccess.file_exists(given)
		var began: int = Time.get_ticks_usec()
		OS.delay_msec(WAIT_MS)
		await process_frame
		if lacking:
			input_wait_usec += Time.get_ticks_usec() - began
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

static func flat_means(image: Image) -> Vector2:
	var data: PackedByteArray = image.get_data()
	var count: int = image.get_width() * image.get_height()
	var curve: float = 0.0
	var blue: float = 0.0
	for index: int in range(count):
		curve += smoothstep(CROWNS_FROM, CROWNS_TO, float(data[index * 4 + 1]) / 255.0)
		blue += float(data[index * 4 + 2]) / 255.0
	curve /= float(count)
	blue /= float(count)
	var hollow: float = 0.0
	for index: int in range(count):
		hollow += smoothstep(HOLLOW_FROM, HOLLOW_TO, float(data[index * 4 + 1]) / 255.0 * 0.65 + blue * 0.35)
	var low: float = CROWNS_FROM
	var high: float = CROWNS_TO
	for _step: int in range(40):
		var middle: float = 0.5 * (low + high)
		if smoothstep(CROWNS_FROM, CROWNS_TO, middle) < curve:
			low = middle
		else:
			high = middle
	return Vector2(0.5 * (low + high), hollow / float(count))

func flat_of(value: Variant, mean: float) -> float:
	if value is String:
		return mean
	var number: float = value
	return number

func make_reducers(count: int) -> void:
	while reducers.size() < count:
		var material := ShaderMaterial.new()
		material.shader = REDUCE_SHADER
		var viewport := SubViewport.new()
		viewport.transparent_bg = true
		viewport.disable_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var cover := ColorRect.new()
		cover.material = material
		viewport.add_child(cover)
		root.add_child(viewport)
		reducers.append(viewport)
		reduce_materials.append(material)

func texture_of(rig: Rig, index_of: Dictionary[String, int], name: String) -> Texture2D:
	return rig.viewports[index_of[name]].get_texture()

func draw_place(jobs: String, row: Dictionary, given: Given) -> bool:
	var started: int = Time.get_ticks_msec()
	var texel: float = num(row, "texel")
	var units: Vector2 = vector_of(row, "units")
	var corner: Vector2 = corner_of(row)
	if not show_classes(jobs, row) or not show_faces(jobs, row):
		return false
	var rig: Rig = place_rig
	Painter.field(rig.materials, field_of(given), texel, corner)
	bind_near(rig.materials, given.near, row)
	if plane == null or plane.size != units or plane_texel != texel:
		plane = Painter.quad(units, texel)
		plane_texel = texel
	var timed: bool = row.get("time_passes", false)
	var draws: Array[Dictionary] = []
	draws.assign(list_of(row, "draws"))
	var index_of: Dictionary[String, int] = {}
	var draw_names: Array[String] = []
	for at: int in range(draws.size()):
		var drawing: Dictionary = draws[at]
		var draw_name: String = drawing["name"]
		var rooms: bool = drawing["rooms"]
		index_of[draw_name] = at
		draw_names.append(draw_name)
		var material: ShaderMaterial = rig.materials[at]
		material.set_shader_parameter("bake_pass", whole(drawing, "pass"))
		var one: Array[ShaderMaterial] = [material]
		LandBind.rooms_drawn(one, rooms)
		material.set_shader_parameter("accents_off", num(drawing, "accents_off"))
		material.set_shader_parameter("accents_probe", num(drawing, "accents_probe"))
		material.set_shader_parameter("bake_pixel", num(drawing, "pixel"))
		material.set_shader_parameter("crowns_flat", flat_of(drawing["crowns"], flat_crowns))
		material.set_shader_parameter("hollow_flat", flat_of(drawing["hollow"], flat_hollow))
		Painter.aim(rig.viewports[at], plane, corner + units * 0.5, Vector2i(units / num(drawing, "texel")))
		if timed:
			RenderingServer.viewport_set_measure_render_time(rig.viewports[at].get_viewport_rid(), true)
		rig.viewports[at].render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if timed:
		for at: int in range(draws.size()):
			var seen: RID = rig.viewports[at].get_viewport_rid()
			print("far_tiles_pass: %s %s gpu=%.3f cpu=%.3f" % [row["name"], draw_names[at], RenderingServer.viewport_get_measured_render_time_gpu(seen), RenderingServer.viewport_get_measured_render_time_cpu(seen)])
	var drawn: int = Time.get_ticks_msec()
	var plan: Array[Dictionary] = []
	plan.assign(list_of(row, "reduces"))
	make_reducers(plan.size())
	for at: int in range(plan.size()):
		var step: Dictionary = plan[at]
		var shape: Array = list_of(step, "shape")
		var ids := PackedInt32Array(list_of(step, "ids"))
		var gains := PackedFloat32Array(list_of(step, "gains"))
		var use_state: bool = step["use_state"]
		var source: String = step["source"]
		var source_b: String = step["source_b"]
		var reference: String = step["reference"]
		var state: String = step["state"]
		var material: ShaderMaterial = reduce_materials[at]
		material.set_shader_parameter("source", texture_of(rig, index_of, source))
		material.set_shader_parameter("source_b", texture_of(rig, index_of, source_b))
		material.set_shader_parameter("reference", texture_of(rig, index_of, reference))
		material.set_shader_parameter("state", texture_of(rig, index_of, state))
		material.set_shader_parameter("mode", whole(step, "mode"))
		material.set_shader_parameter("block", whole(step, "block"))
		material.set_shader_parameter("reference_block", whole(step, "reference_block"))
		material.set_shader_parameter("ids", Vector4i(ids[0], ids[1], ids[2], ids[3]))
		material.set_shader_parameter("gains", Vector4(gains[0], gains[1], gains[2], gains[3]))
		material.set_shader_parameter("use_state", use_state)
		var target: SubViewport = reducers[at]
		var size := Vector2i(int(shape[1]), int(shape[0]))
		target.size = size
		var cover: ColorRect = target.get_child(0)
		cover.size = Vector2(size)
		if timed:
			RenderingServer.viewport_set_measure_render_time(target.get_viewport_rid(), true)
		target.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var reduced_at: int = Time.get_ticks_msec()
	if timed:
		var gpu_total: float = 0.0
		var cpu_total: float = 0.0
		for at: int in range(plan.size()):
			var seen: RID = reducers[at].get_viewport_rid()
			gpu_total += RenderingServer.viewport_get_measured_render_time_gpu(seen)
			cpu_total += RenderingServer.viewport_get_measured_render_time_cpu(seen)
			print("far_tiles_pass: %s reduce_%s gpu=%.3f cpu=%.3f" % [row["name"], plan[at]["name"], RenderingServer.viewport_get_measured_render_time_gpu(seen), RenderingServer.viewport_get_measured_render_time_cpu(seen)])
		print("far_tiles_pass: %s reduce_all gpu=%.3f cpu=%.3f" % [row["name"], gpu_total, cpu_total])
	var path: String = jobs.path_join("drawn_%s.bin" % row["name"])
	var out := StepOutput.new(path)
	for at: int in range(plan.size()):
		var image: Image = reducers[at].get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		out.put(image.get_data())
	print("far_tiles_pass: %s read_back ms=%d" % [row["name"], Time.get_ticks_msec() - reduced_at])
	var keep_raw: bool = row.get("keep_raw", false)
	if keep_raw:
		for at: int in range(draws.size()):
			var raw: Image = rig.viewports[at].get_texture().get_image()
			raw.convert(Image.FORMAT_RGBA8)
			var raw_path: String = jobs.path_join("raw_%s_%s.bin" % [row["name"], draw_names[at]])
			if not write_output(raw_path, raw.get_data()):
				out.discard()
				return false
	print("far_tiles: %s drawn in %d ms, reduced in %d ms" % [row["name"], drawn - started, Time.get_ticks_msec() - drawn])
	if not out.finish():
		return false
	if timed:
		for at: int in range(draws.size()):
			var begun: int = Time.get_ticks_usec()
			rig.viewports[at].render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var shown_picture: Image = rig.viewports[at].get_texture().get_image()
			print("far_tiles_pass: %s %s seq_ms=%.1f pixels=%d" % [row["name"], draw_names[at], float(Time.get_ticks_usec() - begun) / 1000.0, shown_picture.get_width() * shown_picture.get_height()])
	return true

func draw_row(jobs: String, row: Dictionary, given: Given) -> bool:
	if kind_of(row) != FAR:
		return await draw_place(jobs, row, given)
	if not show_faces(jobs, row):
		return false
	var rig: Rig = far_rig
	var texel: float = num(row, "texel")
	var pixels: Vector2i = pixels_of(row)
	var corner: Vector2 = corner_of(row)
	var units: Vector2 = Vector2(pixels) * texel
	Painter.field(rig.materials, field_of(given), texel, corner)
	if plane == null or plane.size != units or plane_texel != texel:
		plane = Painter.quad(units, texel)
		plane_texel = texel
	var passes: int = whole(row, "passes")
	for bake_pass: int in range(passes):
		rig.materials[bake_pass].set_shader_parameter("spacing", texel)
		Painter.aim(rig.viewports[bake_pass], plane, corner + units * 0.5, pixels)
		rig.viewports[bake_pass].render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path: String = jobs.path_join("drawn_%s.bin" % row["name"])
	var out := StepOutput.new(path)
	for bake_pass: int in range(passes):
		var image: Image = rig.viewports[bake_pass].get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		out.put(image.get_data())
	return out.finish()

static func side_of(row: Dictionary) -> int:
	var pixels: Vector2i = pixels_of(row) if kind_of(row) == FAR else Vector2i(vector_of(row, "units") / num(row, "texel"))
	return maxi(pixels.x, pixels.y)

func read_ahead(jobs: String, row: Dictionary) -> void:
	if not FileAccess.file_exists(jobs.path_join("cover_%s.bin" % row["name"])):
		return
	ahead = Given.new()
	ahead.task = WorkerThreadPool.add_task(read_given.bind(jobs, row, ahead))

func finish_reading() -> void:
	if ahead != null:
		WorkerThreadPool.wait_for_task_completion(ahead.task)

func given_of(jobs: String, row: Dictionary) -> Given:
	finish_reading()
	var given: Given = ahead
	ahead = null
	if given == null:
		given = Given.new()
		read_given(jobs, row, given)
	if given.refused.is_empty():
		return given
	push_error("far_tiles: %s" % given.refused)
	return null

static func field_of(given: Given) -> Texture2DArray:
	var field := Texture2DArray.new()
	field.create_from_images(given.layers)
	return field

static func read_given(jobs: String, row: Dictionary, given: Given) -> void:
	var side: int = side_of(row)
	var points: int = int(PackedFloat32Array(list_of(row, "window"))[2]) * NEAR_POINTS if row.has("window") else 0
	var pictures: int = CoverCodecs.FIELD_NEAR_PICTURES if points > 0 else CoverCodecs.FIELD_PICTURES
	var picture_size: int = side * side * 4
	var size: int = picture_size * pictures + points * points * (2 + 1 + 8 + 4)
	var name: String = "cover_%s.bin" % row["name"]
	var raw: PackedByteArray = BakeFolder.inflate(jobs.path_join(name), size)
	if raw.is_empty():
		given.refused = "%s does not inflate to %d bytes" % [name, size]
		return
	for picture: int in range(pictures):
		given.layers.append(Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, raw.slice(picture * picture_size, (picture + 1) * picture_size)))
	if points > 0:
		var near: Near = given.near
		var heights_at: int = picture_size * pictures
		var cuts_at: int = heights_at + points * points * 2
		var paint_at: int = cuts_at + points * points
		var levels_at: int = paint_at + points * points * 8
		near.heights = Image.create_from_data(points, points, false, Image.FORMAT_RH, raw.slice(heights_at, cuts_at))
		near.cuts = Image.create_from_data(points, points, false, Image.FORMAT_R8, raw.slice(cuts_at, paint_at))
		near.cuts.convert(near.heights.get_format())
		near.paint = Image.create_from_data(points * 2, points, false, Image.FORMAT_RGBA8, raw.slice(paint_at, levels_at))
		near.levels = Image.create_from_data(points, points, false, Image.FORMAT_RF, raw.slice(levels_at))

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
