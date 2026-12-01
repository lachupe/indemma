extends Node

# The land baked round the camera (the laptop's frame cost of 2026-10-23): world_terrain.gdshader works the land's colour,
# its bumped normal and what the cover reads of it out per pixel from a few hundred texture reads; on the ThinkPad's Intel
# GPU that was 130 of 147 ms at 7014. Here it is drawn once into textures round the camera and ring 0 draws from them
# (the same shader in LAND_SAMPLED: about ten reads, the cut-outs, the cutaway, the cut faces, the cover and the light
# live). Graphics > Land detail chooses the textures' size (DETAIL_TEXELS) or the live shader (off).
#
# Three levels (LEVEL_UNITS: 64, 192 and 512 units, the last a margin round ring 0's 384), each a square of `texels`
# across that wraps: a world point always has the same texel (texel = floor(x / texel size) mod texels), so as the camera
# moves only the chunks it uncovers are baked. A chunk is CHUNK texels square, drawn by the shader in LAND_BAKE (its code
# with the define in front: the file stays one) on a flat grid seen from above in three SubViewports of their own world,
# one a pass (`bake_pass` 0 the colour, 1 the normal's x, z and the flat water, 2 the reported snow's hold, the road and
# the open water), and copied on the GPU into the level's textures the frame after (RenderingDevice.texture_copy). One
# chunk a frame, the coarsest level's first, then the finest. A level's chunk slots are marked in a small validity
# texture: until a slot holds its chunk the sampled shader shows the next coarser level there, and where the coarsest
# holds none a stand-in of the classes' flat colours (land_stand_in(), FIX.580). The bake runs while the land is hidden
# too (an instance's visit, the load), round where the land will show again (frame()).
#
# The bake reads ring 0's material for everything else (set_shader_parameter: refreshed before each chunk), so whatever
# WorldTerrain hands the land reaches it; WorldTerrain calls changed() where the land's inputs change (the near window,
# the masks, the classes, the paint, the country, what is owned or seen), and every chunk is baked again in turn, the old
# texels shown until then. Not done: the detail mask (the rooms built in detail round the character, every step) bakes
# no change; the levels have no mipmaps (the shader picks the level by the pixel's size instead).
#
# Its two shader variants are the land's whole shader: on the ThinkPad's Intel GPU, drawn the first time with nothing
# compiled, one frame of 29.7 s (2026-10-23). So nothing is baked until they are compiled (warm_step()): their
# materials made, bound to nothing (the shaders compile to SPIR-V on the worker threads), then a hidden piece of each
# on the mesh it draws (ring 0's, the bake's grid: their pipelines compile there too), each stage waited out until
# its compiles are through (a marker task, then WorkerClock.compiled(): no worker thread in a long unbroken run),
# however long that takes: ring 0 draws live meanwhile. Never a time cap (FIX.573): Godot cannot cancel a compile, and
# the first bake draw would block on it (for good on the laptop, 2026-11-20: "waited out at 90 s", then no frame). The start's
# shader warm-up has the same materials (StartupWatch.warm_materials()) and, once a run has shown their pieces, their
# kinds (ShaderWarmup's record), so a later start compiles them while the map loads.
#
# The land's shader writes to_output() (linear) of colours it works in sRGB, and the viewport stores sRGB: the textures
# hold the shader's own values, read back as they are (read through a UNORM view where the viewport's format is sRGB).

const SHADER: Shader = preload("res://src/runtime/world/shaders/world_terrain.gdshader")
const LEVEL_UNITS: Array[float] = [64.0, 192.0, 512.0]
## Graphics > Land detail: each level's texels across.
const DETAIL_TEXELS: Dictionary[String, int] = {"low": 1024, "medium": 1536, "high": 2048}
const CHUNK: int = 256
const PASSES: int = 3
## How far apart the bake grid's vertices stand (units): the heights are ring 0's own (ring0_height()) at them, its slope
## over ring 0's spacing, as ring 0's vertices have.
const GRID_STEP: float = 0.5
## What a bake must not have of a ring: its band, skirt, inner square or cut.
## The least a stage of the variants' compiling is waited for (warm_step()): the compile asked for has begun.
const WARM_LEAST_MS: int = 300
const BAKE_SET: Dictionary = {"split_on": false, "ring_half": 1.0e7, "skirt_depth": 0.0, "inner": Vector4.ZERO,
	"cutaway": 0.0}

class Level:
	var units: float
	var texels: int
	var chunks: int
	## The square's west-north corner (world xz), on its chunks' grid.
	var origin := Vector2(INF, INF)
	var textures: Array[Texture2DRD] = []
	var rids: Array[RID] = []
	## Which global chunk each slot holds.
	var held: Dictionary[Vector2i, Vector2i] = {}
	var valid: Image
	var valid_texture: ImageTexture
	## Chunks to bake (global chunk indices), the nearest first when picked.
	var queue: Dictionary[Vector2i, bool] = {}

	func chunk_units() -> float:
		return units * float(CHUNK) / float(texels)

	func slot(chunk: Vector2i) -> Vector2i:
		return Vector2i(posmod(chunk.x, chunks), posmod(chunk.y, chunks))

	func holds(chunk: Vector2i) -> bool:
		var at: Vector2i = slot(chunk)
		return held.has(at) and held[at] == chunk

var texels: int = 0
## Ring 0's material: the bake's parameters come from it, and it draws from the levels.
var live: ShaderMaterial
var levels: Array[Level] = []
var _bake_shader: Shader
var _sampled_shader: Shader
## Ring 0's shader where it draws live (WorldTerrain's: the land's own, or its lit variant in Natural, set_lit()).
var _full_shader: Shader = SHADER
var _lit: bool = false
var _names: PackedStringArray = []
var _viewports: Array[SubViewport] = []
var _cameras: Array[Camera3D] = []
var _quads: Array[MeshInstance3D] = []
var _bake_materials: Array[ShaderMaterial] = []
## The chunk drawn last frame, copied into its level this frame: [level index, global chunk], or empty.
var _pending: Array = []
var _format: RDTextureFormat
var _unorm: int = -1
var stats: Dictionary = {"chunks": 0, "copied": 0, "changed": 0}
## Whether ring 0 draws from the levels (draw_from_levels()).
var drawing: bool = false
## Ring 0 kept live although the levels are ready (frame_cost_probe's rows that time it live beside the bake).
var held_live: bool = false
## The variants' compiling (warm_step()): 0 their materials made, 1 their pieces shown hidden, 2 done.
var warm_stage: int = 0
var _warm_since_ms: int = 0
var _warm_began_ms: int = 0
var _clock: WorkerClock
var _ring_mesh: Mesh
var _warm_pieces: Array[MeshInstance3D] = []
## The marker tasks of the stage waited on (-1: none posted), and whether the clocks were restarted once they ran.
var _marker: int = -1
var _marker_low: int = -1
var _marked: bool = false

## The land's shader with `define` in front of its code.
static func variant(define: String, lit: bool = false) -> Shader:
	var shader := Shader.new()
	var defines: String = "#define %s" % define + ("\n#define LAND_LIT" if lit else "")
	shader.code = SHADER.code.replace("shader_type spatial;", "shader_type spatial;\n" + defines)
	return shader

## The world's room the nearest way out of the instance `id` is in leads to (by steps through the exits the character
## knows, looking through at most `most` rooms), or "" where none is found: the bake bakes round it while the land is
## hidden (FIX.580). A room of the world above ground is its own.
static func way_out(catalogue: MapCatalogue, id: String, most: int = 4000) -> String:
	var seen: Dictionary[String, bool] = {id: true}
	var queue: Array[String] = [id]
	var head: int = 0
	while head < queue.size() and head < most:
		var at: String = queue[head]
		head += 1
		if catalogue.layout.frame_of(at) == MapLayout.WORLD and catalogue.layout.storey_of(at) >= 0:
			return at
		for direction: String in catalogue.exits_of(at):
			for target: String in catalogue.known_targets(at, direction):
				if not seen.has(target) and catalogue.rooms.has(target):
					seen[target] = true
					queue.append(target)
	return ""

## A frame of WorldTerrain `terrain`'s land bake: ring 0 drawn from the land baked round it at Graphics > Land detail, or
## live where that is off and on Compatibility (no RenderingDevice), and while the variants compile; a change of the
## setting sets the bake up again. Shown or `hidden` (FIX.580: an instance's visit, the load): the bake compiles and bakes
## all the same, round ring 0 or, hidden, round the way out of the instance (WorldTerrain.way_out), so the land is drawn
## from it from the first frame it shows again.
static func frame(terrain: Node3D, hidden: bool) -> void:
	if terrain.rings.is_empty():
		return
	Prof.begin("terrain.ring0_cut")   # a Tracy zone when profiling (src/shared/core/prof.gd)
	terrain.ring0_cut_frame()
	Prof.end("terrain.ring0_cut")
	var detail: String = GraphicsSettings.live_land_detail() if available() else "off"
	if detail != terrain.land_detail:
		terrain.land_detail = detail
		if terrain.land_bake != null:
			terrain.land_bake.release()
			terrain.land_bake.queue_free()
			terrain.land_bake = null
		if detail != "off":
			var made: Node = (load("res://src/runtime/world/land_bake.gd") as GDScript).new()
			made.name = "LandBake"
			terrain.add_child(made)
			made.setup(terrain.materials[0], int(DETAIL_TEXELS[detail]), terrain.rings[0].mesh)
			terrain.land_bake = made
	var bake: Node = terrain.land_bake
	if bake == null:
		return
	var at: Vector3 = terrain.rings[0].global_position
	var centre := Vector2(at.x, at.z)
	if hidden and terrain.way_out != Vector2.INF:
		centre = terrain.way_out + Vector2(terrain.global_position.x, terrain.global_position.z)
	bake.update(centre)
	if not bake.drawing and not bake.held_live and bake.warmed():
		bake.draw_from_levels(true)

## Whether the renderer can bake: the RenderingDevice's (Forward+, Mobile), not Compatibility.
static func available() -> bool:
	return RenderingServer.get_rendering_device() != null

## The two variants of the land's shader, each on a material of its own: what the start's warm-up is handed
## (StartupWatch.warm_materials()).
static func warm_materials() -> Array[ShaderMaterial]:
	var made: Array[ShaderMaterial] = []
	# In Natural (Graphics > Land light, FEAT.382 C) ring 0 samples through the lit variant: that one is warmed instead.
	var natural: bool = GraphicsSettings.live_land_light() == "natural"
	for define: String in ["LAND_BAKE", "LAND_SAMPLED"]:
		var material := ShaderMaterial.new()
		material.shader = variant(define, natural and define == "LAND_SAMPLED")
		made.append(material)
	return made

## Set up on ring 0's material and mesh, its levels `detail_texels` across; the variants start compiling.
func setup(ring_material: ShaderMaterial, detail_texels: int, ring_mesh: Mesh) -> void:
	live = ring_material
	texels = detail_texels
	_ring_mesh = ring_mesh
	_bake_shader = variant("LAND_BAKE")
	# Natural chosen at the start: the lit variant is the one compiled and waited for (set_lit() changes it later).
	_lit = GraphicsSettings.live_land_light() == "natural"
	_sampled_shader = variant("LAND_SAMPLED", _lit)
	# Made, bound to nothing: their compiling starts on the worker threads and holds no frame.
	_bake_shader.get_rid()
	_sampled_shader.get_rid()
	_clock = WorkerClock.new()
	_warm_began_ms = Time.get_ticks_msec()
	_warm_since_ms = _warm_began_ms
	for uniform: Dictionary in SHADER.get_shader_uniform_list():
		_names.append(str(uniform["name"]))
	for index: int in range(LEVEL_UNITS.size()):
		var level := Level.new()
		level.units = LEVEL_UNITS[index]
		level.texels = texels
		level.chunks = texels / CHUNK
		level.valid = Image.create_empty(level.chunks, level.chunks, false, Image.FORMAT_R8)
		level.valid_texture = ImageTexture.create_from_image(level.valid)
		levels.append(level)
	for bake_pass: int in range(PASSES):
		var viewport := SubViewport.new()
		viewport.size = Vector2i(CHUNK, CHUNK)
		viewport.own_world_3d = true
		viewport.transparent_bg = false
		viewport.msaa_3d = Viewport.MSAA_DISABLED
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.near = 1.0
		camera.far = 4000.0
		# Straight down, north (-z) up the picture: a chunk's u runs east, its v south.
		camera.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
		viewport.add_child(camera)
		var quad := MeshInstance3D.new()
		var material := ShaderMaterial.new()
		material.shader = _bake_shader
		quad.material_override = material
		viewport.add_child(quad)
		add_child(viewport)
		_viewports.append(viewport)
		_cameras.append(camera)
		_quads.append(quad)
		_bake_materials.append(material)

## Whether ring 0 can draw from the levels: once the variants are compiled. Where no level holds a point yet the sampled
## shader draws its stand-in (land_stand_in()), never the live shader (FIX.580).
func warmed() -> bool:
	return warm_stage >= 2 and not levels.is_empty() and levels.all(func(level: Level) -> bool:
		return level.origin != Vector2(INF, INF))

## Whether nothing of the land waits to be baked (the capture console's tiles_idle, FEAT.355): the variants compiled, no
## chunk drawn and waiting to be copied in, and no level with a chunk queued.
func idle() -> bool:
	return warmed() and _pending.is_empty() and levels.all(func(level: Level) -> bool: return level.queue.is_empty())

## Every chunk to be baked again (the land's inputs changed); the old texels stay shown until then.
func changed() -> void:
	stats["changed"] += 1
	for level: Level in levels:
		for slot: Vector2i in level.held:
			level.queue[level.held[slot]] = true

## A frame's work round `centre` (world xz): the chunk drawn last frame copied in, the levels moved, the next chunk drawn.
func update(centre: Vector2) -> void:
	if warm_stage < 2:
		warm_step()
		return
	if not _pending.is_empty():
		copy_pending()
	for index: int in range(levels.size()):
		follow(index, centre)
	draw_next(centre)

## A frame of the variants' compiling: each stage held until its compiles are through, with no cap: a marker task of
## each priority posted behind them, and once both ran, WorkerClock.compiled() (asked every frame); then the hidden
## pieces (stage 1), then the bake begins (stage 2).
func warm_step() -> void:
	var now: int = Time.get_ticks_msec()
	var clear: bool = _clock.compiled()
	if now - _warm_since_ms < WARM_LEAST_MS:
		return
	if _marker < 0:
		_marker = Workers.start(_noop, null, true, "LandBake marker")
		_marker_low = Workers.start(_noop, null, false, "LandBake marker (low priority)")
		return
	if not (WorkerThreadPool.is_task_completed(_marker) and WorkerThreadPool.is_task_completed(_marker_low)):
		return
	if not _marked:
		_marked = true
		_clock.restart()
		return
	if not clear:
		return
	_finish_marker()
	_warm_since_ms = now
	if warm_stage == 0:
		var grid := ShapeLibrary.make_plane(Vector2(1.0, 1.0), 1)
		for pair: Array in [[_ring_mesh, _sampled_shader], [grid, _bake_shader]]:
			if pair[0] == null:
				continue
			var piece := MeshInstance3D.new()
			var material := ShaderMaterial.new()
			material.shader = pair[1]
			piece.mesh = pair[0]
			piece.material_override = material
			piece.visible = false
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(piece)
			_warm_pieces.append(piece)
		warm_stage = 1
		return
	for piece: MeshInstance3D in _warm_pieces:
		piece.queue_free()
	_warm_pieces.clear()
	warm_stage = 2
	stats["warm_ms"] = now - _warm_began_ms
	print("LandBake: the shader variants compiled in %d ms" % (now - _warm_began_ms))

func _finish_marker() -> void:
	if _marker >= 0:
		WorkerThreadPool.wait_for_task_completion(_marker)
		WorkerThreadPool.wait_for_task_completion(_marker_low)
	_marker = -1
	_marker_low = -1
	_marked = false

func _noop() -> void:
	pass

func _exit_tree() -> void:
	_finish_marker()

func first_chunk(level: Level) -> Vector2i:
	var step: float = level.chunk_units()
	return Vector2i(roundi(level.origin.x / step), roundi(level.origin.y / step))

## Level `index`'s square round `centre`, on its chunks' grid; the chunks it gains queued (their slots no longer valid).
func follow(index: int, centre: Vector2) -> void:
	var level: Level = levels[index]
	var step: float = level.chunk_units()
	var origin := Vector2(floor((centre.x - level.units / 2.0) / step), floor((centre.y - level.units / 2.0) / step)) * step
	if origin == level.origin:
		return
	level.origin = origin
	var first: Vector2i = first_chunk(level)
	var dirty: bool = false
	for j: int in range(level.chunks):
		for i: int in range(level.chunks):
			var chunk := first + Vector2i(i, j)
			if not level.holds(chunk):
				var slot: Vector2i = level.slot(chunk)
				level.held.erase(slot)
				level.valid.set_pixel(slot.x, slot.y, Color(0.0, 0.0, 0.0))
				level.queue[chunk] = true
				dirty = true
	# What left the square is not baked any more.
	for chunk: Vector2i in level.queue.keys():
		if chunk.x < first.x or chunk.y < first.y or chunk.x >= first.x + level.chunks or chunk.y >= first.y + level.chunks:
			level.queue.erase(chunk)
	if dirty:
		level.valid_texture.update(level.valid)
	bind_level(index)

## The next chunk: the coarsest level's first, then the finest's, the nearest to `centre` in each.
func draw_next(centre: Vector2) -> void:
	var order: Array[int] = [levels.size() - 1]
	for index: int in range(levels.size() - 1):
		order.append(index)
	for index: int in order:
		var level: Level = levels[index]
		if level.queue.is_empty():
			continue
		var step: float = level.chunk_units()
		var best := Vector2i.ZERO
		var best_distance: float = INF
		for chunk: Vector2i in level.queue:
			var distance: float = ((Vector2(chunk) + Vector2(0.5, 0.5)) * step).distance_squared_to(centre)
			if distance < best_distance:
				best_distance = distance
				best = chunk
		level.queue.erase(best)
		draw_chunk(index, best)
		return

## Chunk `chunk` of level `index` drawn in the three passes' viewports (copied in next frame).
func draw_chunk(index: int, chunk: Vector2i) -> void:
	var level: Level = levels[index]
	var step: float = level.chunk_units()
	var middle := (Vector2(chunk) + Vector2(0.5, 0.5)) * step
	var plane := ShapeLibrary.make_plane(Vector2(step, step))
	var subdivisions: int = maxi(1, int(ceil(step / GRID_STEP)) - 1)
	plane.subdivide_width = subdivisions
	plane.subdivide_depth = subdivisions
	for bake_pass: int in range(PASSES):
		var material: ShaderMaterial = _bake_materials[bake_pass]
		for name: String in _names:
			material.set_shader_parameter(name, live.get_shader_parameter(name))
		for name: String in BAKE_SET:
			material.set_shader_parameter(name, BAKE_SET[name])
		material.set_shader_parameter("bake_pass", bake_pass)
		_quads[bake_pass].mesh = plane
		_quads[bake_pass].position = Vector3(middle.x, 0.0, middle.y)
		_quads[bake_pass].custom_aabb = AABB(Vector3(-step, -1000.0, -step), Vector3(step * 2.0, 2000.0, step * 2.0))
		_cameras[bake_pass].size = step
		_cameras[bake_pass].position = Vector3(middle.x, 2000.0, middle.y)
		_viewports[bake_pass].render_target_update_mode = SubViewport.UPDATE_ONCE
	_pending = [index, chunk]
	stats["chunks"] += 1

## The chunk drawn last frame into its level's textures, its slot marked held (unless the level moved off it).
func copy_pending() -> void:
	var index: int = _pending[0]
	var chunk: Vector2i = _pending[1]
	_pending = []
	var level: Level = levels[index]
	var first: Vector2i = first_chunk(level)
	if chunk.x < first.x or chunk.y < first.y or chunk.x >= first.x + level.chunks or chunk.y >= first.y + level.chunks:
		return
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if level.textures.is_empty():
		make_textures(level)
		bind_level(index)
	var slot: Vector2i = level.slot(chunk)
	for bake_pass: int in range(PASSES):
		var source: RID = RenderingServer.texture_get_rd_texture(_viewports[bake_pass].get_texture().get_rid())
		rd.texture_copy(source, level.rids[bake_pass], Vector3.ZERO, Vector3(slot.x * CHUNK, slot.y * CHUNK, 0),
			Vector3(CHUNK, CHUNK, 1), 0, 0, 0, 0)
	level.held[slot] = chunk
	level.valid.set_pixel(slot.x, slot.y, Color(1.0, 1.0, 1.0))
	level.valid_texture.update(level.valid)
	stats["copied"] += 1

## The level's three textures, in the viewports' own format (and a UNORM view to read where that is sRGB).
func make_textures(level: Level) -> void:
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if _format == null:
		var source: RID = RenderingServer.texture_get_rd_texture(_viewports[0].get_texture().get_rid())
		_format = rd.texture_get_format(source)
		_unorm = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM if _format.format == RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB else -1
		print("LandBake: the viewports' format %d (%s)" % [_format.format,
			"sRGB, read through a UNORM view" if _unorm >= 0 else "read as it is"])
	for bake_pass: int in range(PASSES):
		var format := RDTextureFormat.new()
		format.width = level.texels
		format.height = level.texels
		format.format = _format.format
		format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
		if _unorm >= 0:
			format.shareable_formats = PackedInt32Array([_format.format, _unorm])
		var rid: RID = rd.texture_create(format, RDTextureView.new())
		var read: RID = rid
		if _unorm >= 0:
			var view := RDTextureView.new()
			view.format_override = _unorm
			read = rd.texture_create_shared(view, rid)
		level.rids.append(rid)
		var texture := Texture2DRD.new()
		texture.texture_rd_rid = read
		level.textures.append(texture)

## Level `index`'s textures, square and validity on ring 0's material.
## A level with no textures yet binds its validity alone (all invalid: the finer level or the stand-in shows).
func bind_level(index: int) -> void:
	var level: Level = levels[index]
	if live == null or level.origin == Vector2(INF, INF):
		return
	if not level.textures.is_empty():
		live.set_shader_parameter("bake_colour_%d" % index, level.textures[0])
		live.set_shader_parameter("bake_bump_%d" % index, level.textures[1])
		live.set_shader_parameter("bake_cover_%d" % index, level.textures[2])
	live.set_shader_parameter("bake_valid_%d" % index, level.valid_texture)
	live.set_shader_parameter("bake_rect_%d" % index, Vector4(level.origin.x, level.origin.y, level.units, level.texels))

## Graphics > Land light (FEAT.382 C): ring 0 sampled from the levels through the lit variant (LAND_SAMPLED and LAND_LIT) or
## the unshaded one, and drawn live by `full` (WorldTerrain's). The levels keep their texels: pass 0 is the colour before any
## light (the live tail lights it), so nothing is baked again.
func set_lit(on: bool, full: Shader) -> void:
	_full_shader = full
	if on != _lit:
		_lit = on
		_sampled_shader = variant("LAND_SAMPLED", on)
	if live != null:
		live.shader = _sampled_shader if drawing else _full_shader

## Ring 0 drawn from the levels (true) or live (false).
func draw_from_levels(on: bool) -> void:
	drawing = on
	live.shader = _sampled_shader if on else _full_shader
	if on:
		for index: int in range(levels.size()):
			bind_level(index)

## Ring 0 back on the live shader and the levels' textures freed.
func release() -> void:
	if live != null:
		live.shader = _full_shader
	drawing = false
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	for level: Level in levels:
		for texture: Texture2DRD in level.textures:
			texture.texture_rd_rid = RID()
		for rid: RID in level.rids:
			if rd != null and rid.is_valid():
				rd.free_rid(rid)
	levels.clear()
