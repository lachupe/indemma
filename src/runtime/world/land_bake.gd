extends Node

const LandBakePlan = preload("res://src/runtime/world/land_bake_plan.gd")
const VARIANT_MATERIALS: Dictionary[String, ShaderMaterial] = {
	"LAND_BAKE": preload("res://data/render/shader_materials/shared/world/shaders/world_terrain_bake.tres"),
	"LAND_SAMPLED": preload("res://data/render/shader_materials/runtime/world/shaders/world_terrain_sampled.tres"),
	"LAND_SAMPLED LAND_LIT": preload("res://data/render/shader_materials/runtime/world/shaders/world_terrain_sampled_lit.tres"),
}
const LandRingsScript = preload("res://src/runtime/world/land_rings.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
const LEVEL_UNITS: Array[float] = [64.0, 192.0, 512.0]
const NEAR_LEVELS: int = 3
const SLOTS: int = 3
const HELD_ROWS: int = 32
const DETAIL_TEXELS: Dictionary[String, int] = {"low": 1024, "medium": 1536, "high": 2048}
const CHUNK: int = 64
const PASSES: int = 5
const BUDGET_TARGET_MS: float = 4.0
const BUDGET_CEILING_MS: float = 250.0
const BUDGET_HARD_MS: float = 1000.0
const MEASURE_FRAMES: int = 12
const PIECES_FRAMES: int = 2
const WARM_LEAST_MS: int = 300
const WARM_ROUNDS: int = 2
const WAIT_LINE_MS: int = 1000
enum Render {UNASKED, ASKED, DREW, BLANK}

class Level:
	var units: float
	var texels: int
	var chunks: int
	var origin := Vector2(INF, INF)
	var held: Dictionary[Vector2i, Vector2i] = {}
	var queue: Dictionary[Vector2i, bool] = {}

	func chunk_units() -> float:
		return units * float(CHUNK) / float(texels)

	func slot(chunk: Vector2i) -> Vector2i:
		return Vector2i(posmod(chunk.x, chunks), posmod(chunk.y, chunks))

	func holds(chunk: Vector2i) -> bool:
		var at: Vector2i = slot(chunk)
		return held.has(at) and held[at] == chunk

var texels: int = 0
var live: ShaderMaterial
var water: WaterReachesScript
var materials: Array[ShaderMaterial] = []
var _slots: Array[PackedInt32Array] = []
var levels: Array[Level] = []
var _bake_shader: Shader
var _sampled_shader: Shader
var _names: PackedStringArray = []
var pass_viewports: Array[SubViewport] = []
var _bake_materials: Array[ShaderMaterial] = []
var flight: LandBakePlan.Plan = null
var _flight_stale: bool = false
var _flight_forgotten: bool = false
var _renders := PackedInt32Array()
var _measures: Array[LandBakePlan.Plan] = []
var _drawn_at: PackedInt64Array = []
var _read_frame: int = -1
var _said_over: Array[bool] = []
var _said_blind: bool = false
var measuring: bool = true
var _reported: bool = true
var stopped: bool = false
var _format: RDTextureFormat
var _unorm: int = -1
var _arrays: Array[Texture2DArrayRD] = []
var _array_rids: Array[RID] = []
var held_bits := PackedInt32Array()
var stats: Dictionary = {"chunks": 0, "passes": 0, "copied": 0, "changed": 0, "changed_local": 0, "requeued": 0, "stale_chunks": 0, "blank_tiles": 0,
	"levels": [], "stopped": "",
	"late_frames": 0, "late_worst": 0, "whole_frames": 0, "fill_from_frame": -1, "offset": -1, "relearned": 0,
	"fill_from_msec": 0}
var first_fill: bool = true
var warm_stage: int = 0
var _warm_began_ms: int = 0
var _pieces_frame: int = -1
var _wait_said_ms: int = 0
var _first_pass_said: bool = false
var wait := CompileWait.new()
var materials_unseen: Callable
var frames_drawn: Callable = func() -> int: return Engine.get_frames_drawn()
var clock_ms: Callable = func() -> int: return Time.get_ticks_msec()
var draws: Callable = CompileStall.window_draws
var _wait_asked: bool = false
var _ring_mesh: Mesh
var _warm_pieces: Array[MeshInstance3D] = []
var _sampled_variant: String = "LAND_SAMPLED"
var field: GroundFieldWindow

static func variant_material(define: String, lit: bool = false) -> ShaderMaterial:
	var defines := PackedStringArray()
	if not define.is_empty():
		defines.append(define)
	if lit:
		defines.append("LAND_LIT")
	return VARIANT_MATERIALS[" ".join(defines)]

static func variant(define: String, lit: bool = false) -> Shader:
	return variant_material(define, lit).shader

static func level_texels(_index: int, detail_texels: int) -> int:
	return detail_texels

static func level_layer(index: int) -> int:
	return index * PASSES

static func level_chunks(index: int, detail_texels: int) -> int:
	return level_texels(index, detail_texels) / CHUNK

static func level_texel(index: int, detail_texels: int) -> float:
	return LEVEL_UNITS[index] / float(level_texels(index, detail_texels))

static func level_spacing(index: int, detail_texels: int) -> float:
	var texel: float = level_texel(index, detail_texels)
	for ring: int in range(LandRingsScript.LEVELS):
		if LandRingsScript.spacing(ring) >= texel:
			return LandRingsScript.spacing(ring)
	return LandRingsScript.spacing(LandRingsScript.LEVELS - 1)

static func chunk_segments(index: int, detail_texels: int) -> int:
	return LandBind.pass_segments(LEVEL_UNITS[index] * float(CHUNK) / float(level_texels(index, detail_texels)), level_texel(index, detail_texels))

static func slots_for(inner_half: float) -> PackedInt32Array:
	var slots := PackedInt32Array()
	for index: int in range(LEVEL_UNITS.size()):
		if LEVEL_UNITS[index] * 0.5 > inner_half and slots.size() < SLOTS:
			slots.append(index)
	while slots.size() < SLOTS:
		slots.append(-1)
	return slots

static func bake_order(count: int) -> Array[int]:
	var order: Array[int] = [mini(NEAR_LEVELS, count) - 1]
	for index: int in range(count):
		if index != order[0]:
			order.append(index)
	return order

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
				if not seen.has(target) and catalogue.room_table.has(target):
					seen[target] = true
					queue.append(target)
	return ""

static func frame(terrain: Node3D, hidden: bool) -> void:
	if terrain.rings.is_empty():
		return
	Prof.begin("terrain.ring0_cut")
	terrain.ring0_cut_frame()
	Prof.end("terrain.ring0_cut")
	var detail: String = GraphicsSettings.live_land_detail() if available() else "off"
	if detail != terrain.land_detail:
		terrain.land_detail = detail
		drop(terrain)
		if StartLadder.land_allowed(detail) and detail != "off":
			var made: Node = (load("res://src/runtime/world/land_bake.gd") as GDScript).new()
			made.name = "LandBake"
			made.materials_unseen = terrain.materials_unseen
			made.water = terrain.water
			terrain.add_child(made)
			made.setup(terrain.materials, int(DETAIL_TEXELS[detail]), terrain.rings[0].mesh, terrain.surface)
			terrain.land_bake = made
	var at: Vector3 = terrain.rings[0].global_position
	var centre := Vector2(at.x, at.z)
	if hidden and terrain.way_out != Vector2.INF:
		centre = terrain.way_out + Vector2(terrain.global_position.x, terrain.global_position.z)
	terrain.follow_far_levels(centre)
	var bake: Node = terrain.land_bake
	if bake == null:
		return
	bake.update(centre)
	if bake.stopped:
		drop(terrain)

static func drop(terrain: Node3D) -> void:
	if terrain.land_bake == null:
		return
	terrain.land_bake.release()
	terrain.land_bake.queue_free()
	terrain.land_bake = null

static func compiled_for(terrain: Node3D) -> bool:
	if terrain == null or terrain.rings.is_empty():
		return true
	var bake: Node = terrain.land_bake
	if bake != null:
		return bake.compiled()
	return terrain.land_detail != "" or not available()

static func available() -> bool:
	return RenderingServer.get_rendering_device() != null

func pick_variants(natural: bool) -> void:
	_bake_shader = variant("LAND_BAKE")
	_sampled_variant = "LAND_SAMPLED LAND_LIT" if natural else "LAND_SAMPLED"
	_sampled_shader = variant("LAND_SAMPLED", natural)

func setup(ring_materials: Array[ShaderMaterial], detail_texels: int, ring_mesh: Mesh, surface: Object) -> void:
	materials = ring_materials
	if surface != null:
		field = GroundFieldWindow.open(str(surface.get("bake_dir")), (surface.get("surface_info") as Dictionary).get("ground_field"))
	live = materials[0]
	texels = detail_texels
	StartLadder.enter(StartLadder.LAND_VARIANTS, {"land": GraphicsSettings.live_land_detail()})
	for index: int in range(materials.size()):
		_slots.append(slots_for(LandRingsScript.inner_half(index)))
	_ring_mesh = ring_mesh
	LandBind.clock(float(LandTable.FAR_GLOBALS["land_clock"]))
	pick_variants(GraphicsSettings.effective_land_light() == "natural")
	ShaderWarmup.report_shader("land_warm", "%s variant LAND_BAKE" % ShaderWarmup.id_of(VARIANT_MATERIALS["LAND_BAKE"]), _bake_shader.resource_path)
	_bake_shader.get_rid()
	ShaderWarmup.report_shader("land_warm", "%s variant %s" % [ShaderWarmup.id_of(VARIANT_MATERIALS[_sampled_variant]), _sampled_variant], _sampled_shader.resource_path)
	_sampled_shader.get_rid()
	ShaderWarmup.report_shader("land_warm", "rids ready variants LAND_BAKE %s %s pool_threads=%d low_priority_threads=%d" % [
		_sampled_variant, compile_words(), Workers.pool_threads(), Workers.low_priority_threads()])
	held_bits.resize(LEVEL_UNITS.size() * HELD_ROWS)
	held_bits.fill(0)
	RenderingServer.frame_post_draw.connect(read_measures)
	_warm_began_ms = int(clock_ms.call())
	for uniform: Dictionary in _bake_shader.get_shader_uniform_list():
		_names.append(str(uniform["name"]))
	for index: int in range(LEVEL_UNITS.size()):
		var level := Level.new()
		level.units = LEVEL_UNITS[index]
		level.texels = level_texels(index, texels)
		level.chunks = level_chunks(index, texels)
		levels.append(level)
		(stats["levels"] as Array).append(LandBakePlan.Cost.new())
		_said_over.append(false)
	for bake_pass: int in range(PASSES):
		var material := ShaderMaterial.new()
		material.shader = _bake_shader
		var viewport: SubViewport = LandBind.pass_viewport(material)
		viewport.size = Vector2i(CHUNK, CHUNK)
		add_child(viewport)
		RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)
		pass_viewports.append(viewport)
		_bake_materials.append(material)

static func warm_drawn() -> Array[Dictionary]:
	var piece := MeshInstance3D.new()
	piece.mesh = LandBind.pass_quad(float(CHUNK), 2)
	piece.material_override = VARIANT_MATERIALS["LAND_BAKE"]
	return [{"piece": piece, "needs": {"heavy": true, "device": true}}]

func warmed() -> bool:
	return not stopped and warm_stage >= 2 and not levels.is_empty() and levels.all(func(level: Level) -> bool:
		return level.origin != Vector2(INF, INF))

func compiled() -> bool:
	return stopped or warm_stage >= 2

func idle() -> bool:
	return stopped or (warmed() and flight == null and (water == null or not water.levels_due())
		and levels.all(func(level: Level) -> bool: return level.queue.is_empty()))

func stale_held() -> int:
	var count: int = 0
	for index: int in range(levels.size()):
		var level: Level = levels[index]
		var drawing_now: Array[Vector2i] = []
		if flight != null and flight.level == index:
			drawing_now.assign(LandBakePlan.tile_chunks(flight.origin, flight.size))
		for chunk: Vector2i in level.held.values():
			if level.queue.has(chunk) or chunk in drawing_now:
				count += 1
	return count

func say_settled() -> void:
	print("LandBake: the start settled; %d held tiles older than the last change, water levels still to come: %s" % [
		stale_held(), water != null and water.levels_due()])

func changed() -> void:
	stats["changed"] += 1
	for level: Level in levels:
		for slot: Vector2i in level.held:
			stale(level, level.held[slot])
		stats["requeued"] += level.held.size()
	_flight_stale = flight != null

func forget() -> void:
	for index: int in range(levels.size()):
		var level: Level = levels[index]
		for slot: Vector2i in level.held:
			level.queue[level.held[slot]] = true
			hold(index, slot, false)
		level.held.clear()
	_flight_forgotten = flight != null
	push_held()

func changed_in(region: Array[Rect2]) -> void:
	stats["changed"] += 1
	stats["changed_local"] += 1
	for level: Level in levels:
		if level.origin == Vector2(INF, INF):
			continue
		var held: Array[Vector2i] = []
		held.assign(level.held.values())
		for chunk: Vector2i in LandBakePlan.units_touched(first_chunk(level), level.chunks, level.chunk_units(), held,
				region, LandBakePlan.CHANGE_REACH):
			stale(level, chunk)
			stats["requeued"] += 1
	if flight != null and LandBakePlan.tile_touched(flight.origin, flight.size, levels[flight.level].chunk_units(),
			region, LandBakePlan.CHANGE_REACH):
		_flight_stale = true

func stale(level: Level, chunk: Vector2i) -> void:
	if not level.queue.has(chunk):
		level.queue[chunk] = false

func update(centre: Vector2) -> void:
	if warm_stage < 2:
		warm_step()
		return
	if stopped:
		return
	if flight != null and not renders_out() and (flight.last_pass() == PASSES - 1 or _renders.has(Render.BLANK)):
		land_flight()
	for index: int in range(levels.size()):
		follow(index, centre)
	follow_field(centre)
	if not renders_out():
		draw_next(centre)
	if not _reported and flight == null and _measures.is_empty() and levels.all(func(level: Level) -> bool:
			return level.queue.is_empty()):
		_reported = true
		if first_fill:
			first_fill = false
			StartLadder.leave(StartLadder.LAND_DRAW)
			StartLadder.land_filled()
		print("LandBake: all baked, %d tiles in %d passes, %d frames and %.1f s since the queue began; GPU ms a pass by level %s" % [
			stats["chunks"], stats["passes"], Engine.get_frames_drawn() - int(stats["fill_from_frame"]),
			(Time.get_ticks_msec() - int(stats["fill_from_msec"])) / 1000.0, cost_words()])
		ShaderWarmup.report_shader("land_all_baked", "tiles=%d passes=%d %s" % [stats["chunks"], stats["passes"], compile_words()])

func warm_step() -> void:
	if warm_stage == 0:
		if compiled_ahead():
			warm_done("ahead")
		else:
			show_pieces()
		return
	say_wait()
	if compiled_ahead():
		wait.finish()
		drop_pieces()
		warm_done("ahead")
		return
	var drawing: bool = bool(draws.call())
	if int(frames_drawn.call()) - _pieces_frame < PIECES_FRAMES:
		return
	if not _wait_asked:
		_wait_asked = true
		wait.begin_rounds(WARM_ROUNDS, _warm_began_ms, WARM_LEAST_MS)
		return
	if not wait.through(int(clock_ms.call()), drawing):
		return
	drop_pieces()
	if wait.timed_out:
		stopped = true
		stats["stopped"] = "its variants never compiled"
		warm_done("hung")
		return
	warm_done("pieces")

func drop_pieces() -> void:
	for piece: MeshInstance3D in _warm_pieces:
		piece.queue_free()
	_warm_pieces.clear()

func pieces_out() -> int:
	return _warm_pieces.size()

func compiled_ahead() -> bool:
	if not materials_unseen.is_valid():
		return false
	var unseen: PackedStringArray = materials_unseen.call(PackedStringArray([_bake_shader.resource_path, _sampled_shader.resource_path]))
	return unseen.is_empty()

func show_pieces() -> void:
	var grid := ShapeLibrary.make_plane(Vector2(1.0, 1.0), 1)
	for pair: Array in [[_ring_mesh, _sampled_shader], [grid, _bake_shader]]:
		if pair[0] == null:
			continue
		var piece := MeshInstance3D.new()
		var material := ShaderMaterial.new()
		material.shader = pair[1]
		var define: String = _sampled_variant if pair[1] == _sampled_shader else "LAND_BAKE"
		ShaderWarmup.report_shader("land_warm", "%s variant %s piece" % [ShaderWarmup.id_of(material), define], ShaderWarmup.id_of(material))
		piece.mesh = pair[0]
		piece.material_override = material
		piece.visible = false
		DrawReach.none(piece)
		add_child(piece)
		_warm_pieces.append(piece)
	_pieces_frame = int(frames_drawn.call())
	_wait_said_ms = int(clock_ms.call())
	Workers.take_long_jobs(WorkerClock.LONG_MS)
	warm_stage = 1
	ShaderWarmup.report_shader("land_warm", "pieces shown variants LAND_BAKE %s %s" % [_sampled_variant, compile_words()])

func say_wait() -> void:
	var now: int = int(clock_ms.call())
	if now - _wait_said_ms < WAIT_LINE_MS:
		return
	_wait_said_ms = now
	ShaderWarmup.report_shader("land_wait", "round=%d of %d waited_ms=%d threads=%d unbroken=%d in_long_runs=%d %s long_jobs=[%s]" % [
		wait.rounds_done + 1, WARM_ROUNDS, now - _warm_began_ms, Workers.pool_threads(), wait.clock().unbroken(), wait.clock().in_long_runs(),
		compile_words(),
		"; ".join(Workers.take_long_jobs(WorkerClock.LONG_MS))])

func warm_done(way: String) -> void:
	var now: int = int(clock_ms.call())
	warm_stage = 2
	StartLadder.leave(StartLadder.LAND_VARIANTS)
	stats["warm_ms"] = now - _warm_began_ms
	stats["warm_way"] = way
	ShaderWarmup.report_shader("land_warm", "done variants LAND_BAKE %s way=%s ms=%d %s" % [_sampled_variant, way, now - _warm_began_ms, compile_words()])
	print("LandBake: its shader variants %s; bakes from %d ms after its setup" % [
		{"ahead": "were compiled by the warm-up", "hung": "never came through (the land draws live)"}.get(way, "compiled behind hidden pieces"), now - _warm_began_ms])

static func compile_words() -> String:
	var at_draw: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	var specialized: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)
	return "asked_ahead=%d at_draw=%d specialized=%d" % [CompileWait.pipelines_asked() - at_draw, at_draw, specialized]

func _exit_tree() -> void:
	StartLadder.leave(StartLadder.LAND_VARIANTS)
	StartLadder.leave(StartLadder.LAND_DRAW)
	if RenderingServer.frame_post_draw.is_connected(read_measures):
		RenderingServer.frame_post_draw.disconnect(read_measures)
	wait.finish()

func first_chunk(level: Level) -> Vector2i:
	var step: float = level.chunk_units()
	return Vector2i(roundi(level.origin.x / step), roundi(level.origin.y / step))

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
				hold(index, slot, false)
				level.queue[chunk] = true
				dirty = true
	for chunk: Vector2i in level.queue.keys():
		if chunk.x < first.x or chunk.y < first.y or chunk.x >= first.x + level.chunks or chunk.y >= first.y + level.chunks:
			level.queue.erase(chunk)
	if dirty:
		push_held()
	bind()

func world_origin() -> Vector2:
	var at: Variant = live.get_shader_parameter("world_origin") if live != null else null
	return at if at is Vector2 else Vector2.ZERO

func follow_field(centre: Vector2) -> void:
	if field == null:
		return
	var origin: Vector2 = world_origin()
	field.follow(levels[NEAR_LEVELS - 1].origin, origin)
	if field.tiles.renamed:
		field.tiles.renamed = false
		_flight_stale = _flight_stale or flight != null
	field.tiles.step(field.near_tile(centre, origin))

func waiting_for_field(index: int, chunk: Vector2i) -> bool:
	if field == null or index >= NEAR_LEVELS or field.tiles.settled_all():
		return false
	var step: float = levels[index].chunk_units()
	return not field.holds(Rect2(Vector2(chunk) * step, Vector2(step, step)), world_origin())

func draw_next(centre: Vector2) -> void:
	var next: LandBakePlan.Plan = LandBakePlan.plan(flight, plan_levels(centre), bake_order(levels.size()), BUDGET_TARGET_MS,
		BUDGET_CEILING_MS, BUDGET_HARD_MS)
	if next == null:
		return
	if not next.stop.is_empty():
		stop(next)
		return
	if next.pass_index == 0:
		var level: Level = levels[next.level]
		for chunk: Vector2i in LandBakePlan.tile_chunks(next.origin, next.size):
			level.queue.erase(chunk)
		_flight_stale = false
		set_up_tile(next)
		stats["chunks"] += 1
		if not next.bare:
			stats["stale_chunks"] += 1
		if _reported:
			stats["fill_from_frame"] = Engine.get_frames_drawn()
			stats["fill_from_msec"] = Time.get_ticks_msec()
		_reported = false
		if stats["chunks"] == 1:
			StartLadder.enter(StartLadder.LAND_DRAW, {"land": GraphicsSettings.live_land_detail()})
			ShaderWarmup.report_shader("land_first_pass", "asked level=%d size=%d %s" % [next.level, next.size, compile_words()])
	draw_pass(next)
	flight = next

func plan_level(index: int, queue: Dictionary, centre: Vector2) -> LandBakePlan.LevelState:
	var level: Level = levels[index]
	return LandBakePlan.LevelState.new(queue, centre / level.chunk_units(), level.chunks, CHUNK,
		chunk_segments(index, texels), PASSES, stats["levels"][index])

func set_up_tile(tile: LandBakePlan.Plan) -> void:
	var level: Level = levels[tile.level]
	var step: float = level.chunk_units() * float(tile.size)
	var middle := (Vector2(tile.origin) + Vector2(tile.size, tile.size) * 0.5) * level.chunk_units()
	var plane: PlaneMesh = LandBind.pass_quad(step, tile.size * chunk_segments(tile.level, texels))
	var pixels := Vector2i(tile.size * CHUNK, tile.size * CHUNK)
	begin_renders()
	for bake_pass: int in range(PASSES):
		var material: ShaderMaterial = _bake_materials[bake_pass]
		dress(material)
		if field != null:
			field.bind(material)
		material.set_shader_parameter("spacing", level_spacing(tile.level, texels))
		material.set_shader_parameter("bake_pass", bake_pass)
		LandBind.pass_aim(pass_viewports[bake_pass], plane, middle, pixels)

func dress(material: ShaderMaterial) -> void:
	for name: String in _names:
		material.set_shader_parameter(name, live.get_shader_parameter(name))
	for name: String in LandTable.BAKE_SET:
		material.set_shader_parameter(name, LandTable.BAKE_SET[name])
	material.set_shader_parameter("world_on", LandTable.FAR_SET["world_on"])
	material.set_shader_parameter("field_fade", LandTable.NEAR_FADE)

func draw_pass(tile: LandBakePlan.Plan) -> void:
	if tile.passes == PASSES:
		stats["whole_frames"] += 1
	for bake_pass: int in range(tile.pass_index, tile.last_pass() + 1):
		pass_viewports[bake_pass].render_target_update_mode = SubViewport.UPDATE_ONCE
		_renders[bake_pass] = Render.ASKED
		var drawn := LandBakePlan.Plan.new()
		drawn.level = tile.level
		drawn.size = tile.size
		drawn.pass_index = bake_pass
		_measures.append(drawn)
		_drawn_at.append(Engine.get_frames_drawn())
		stats["passes"] += 1

func read_measures() -> void:
	if stopped or levels.is_empty():
		return
	took_renders(pass_draw_calls())
	if not _first_pass_said and int(stats["passes"]) > 0 and not renders_out():
		_first_pass_said = true
		ShaderWarmup.report_shader("land_first_pass", "drawn %s" % compile_words())
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if measuring and rd != null and rd.get_captured_timestamps_frame() != _read_frame:
		_read_frame = rd.get_captured_timestamps_frame()
		var stamps: Dictionary[String, int] = {}
		for index: int in range(rd.get_captured_timestamps_count()):
			var name: String = rd.get_captured_timestamp_name(index)
			if name.begins_with("vp_"):
				stamps[name] = rd.get_captured_timestamp_gpu_time(index)
		var times: Dictionary[int, float] = {}
		for bake_pass: int in range(pass_viewports.size()):
			var id: int = pass_viewports[bake_pass].get_viewport_rid().get_id()
			var begin: String = "vp_begin_%d" % id
			var end: String = "vp_end_%d" % id
			if stamps.has(begin) and stamps.has(end):
				times[bake_pass] = float(stamps[end] - stamps[begin]) / 1000000.0
		take(_read_frame, times)
	var now: int = Engine.get_frames_drawn()
	while not _measures.is_empty() and now - _drawn_at[0] > MEASURE_FRAMES:
		var lost: LandBakePlan.Plan = _measures.pop_front()
		_drawn_at.remove_at(0)
		(stats["levels"][lost.level] as LandBakePlan.Cost).unmeasured += 1
	if not _said_blind and LandBakePlan.blind(plan_levels(Vector2.ZERO)):
		_said_blind = true
		print("LandBake: no GPU time from this driver; the land bakes at its smallest tile, one pass a frame (%s)" % cost_words())

func take(captured: int, times: Dictionary[int, float]) -> void:
	var passes := PackedInt32Array()
	for tile: LandBakePlan.Plan in _measures:
		passes.append(tile.pass_index)
	var found: Dictionary = LandBakePlan.match_stamps(passes, _drawn_at, int(stats["offset"]), captured, times)
	stats["offset"] = found["offset"]
	stats["relearned"] += int(found["relearned"])
	var now: int = Engine.get_frames_drawn()
	var done: Array[int] = []
	var taken: Dictionary = found["taken"]
	for k: int in taken:
		var gpu: float = taken[k]
		if gpu > 0.0:
			var late: int = now - _drawn_at[k]
			stats["late_frames"] += late
			stats["late_worst"] = maxi(int(stats["late_worst"]), late)
		record(_measures[k], gpu)
		done.append(k)
	for k: int in found["lost"]:
		(stats["levels"][_measures[k].level] as LandBakePlan.Cost).unmeasured += 1
		done.append(k)
	done.sort()
	done.reverse()
	for k: int in done:
		_measures.remove_at(k)
		_drawn_at.remove_at(k)

func begin_renders() -> void:
	_renders.resize(PASSES)
	_renders.fill(Render.UNASKED)

func renders_out() -> bool:
	return _renders.has(Render.ASKED)

func pass_draw_calls() -> PackedInt32Array:
	var calls := PackedInt32Array()
	for viewport: SubViewport in pass_viewports:
		calls.append(RenderingServer.viewport_get_render_info(viewport.get_viewport_rid(),
			RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	return calls

func took_renders(draw_calls: PackedInt32Array) -> void:
	for bake_pass: int in range(_renders.size()):
		if _renders[bake_pass] == Render.ASKED:
			_renders[bake_pass] = Render.DREW if draw_calls[bake_pass] > 0 else Render.BLANK

func land_flight() -> void:
	if not _flight_forgotten and _renders.size() == PASSES and _renders.count(Render.DREW) == PASSES:
		copy_pending()
	else:
		drop_flight()

func drop_flight() -> void:
	var tile: LandBakePlan.Plan = flight
	flight = null
	_flight_stale = false
	if not _flight_forgotten:
		stats["blank_tiles"] += 1
	_flight_forgotten = false
	var level: Level = levels[tile.level]
	var first: Vector2i = first_chunk(level)
	for chunk: Vector2i in LandBakePlan.tile_chunks(tile.origin, tile.size):
		if chunk.x < first.x or chunk.y < first.y or chunk.x >= first.x + level.chunks or chunk.y >= first.y + level.chunks:
			continue
		level.queue[chunk] = not level.holds(chunk)
		stats["requeued"] += 1

func pass_viewport_ids() -> Array[int]:
	var ids: Array[int] = []
	for viewport: SubViewport in pass_viewports:
		ids.append(viewport.get_viewport_rid().get_id())
	return ids

func outstanding_frames() -> PackedInt64Array:
	return _drawn_at.duplicate()

func plan_levels(centre: Vector2) -> Array[LandBakePlan.LevelState]:
	var inputs: Array[LandBakePlan.LevelState] = []
	for index: int in range(levels.size()):
		var ready: Dictionary = levels[index].queue
		if field != null and index < NEAR_LEVELS and not field.tiles.settled_all():
			ready = {}
			for chunk: Vector2i in levels[index].queue:
				if not waiting_for_field(index, chunk):
					ready[chunk] = levels[index].queue[chunk]
		inputs.append(plan_level(index, ready, centre))
	return inputs

func record(tile: LandBakePlan.Plan, gpu: float) -> void:
	var index: int = tile.level
	if gpu <= 0.0:
		(stats["levels"][index] as LandBakePlan.Cost).unmeasured += 1
		return
	LandBakePlan.measured(plan_level(index, {}, Vector2.ZERO), tile.size, gpu)
	if gpu > BUDGET_TARGET_MS and not _said_over[index]:
		_said_over[index] = true
		print("LandBake: a pass of level %d, a tile %d texels across, took %.2f GPU ms, over the target of %.1f ms (the first at this level; the rest are in the all-baked line)" % [index,
			tile.size * CHUNK, gpu, BUDGET_TARGET_MS])

func cost_words() -> String:
	var words: PackedStringArray = []
	for index: int in range(levels.size()):
		var cost: LandBakePlan.Cost = stats["levels"][index]
		words.append("L%d=%.2f/%.2f/%.2f@%d(n=%d,unmeasured=%d)" % [index, cost.last, cost.mean, cost.worst,
			cost.size * CHUNK, cost.draws, cost.unmeasured])
	var read: int = 0
	for cost: LandBakePlan.Cost in stats["levels"]:
		read += cost.draws
	words.append("late_frames_mean=%.1f late_frames_worst=%d whole_tile_frames=%d stamp_offset=%d relearned=%d blank_tiles=%d" % [
		float(stats["late_frames"]) / float(maxi(read, 1)), stats["late_worst"], stats["whole_frames"], stats["offset"],
		stats["relearned"], stats["blank_tiles"]])
	return " ".join(words)

func stop(why: LandBakePlan.Plan) -> void:
	stopped = true
	StartLadder.leave(StartLadder.LAND_DRAW)
	StartLadder.land_tripped(GraphicsSettings.live_land_detail())
	stats["stopped"] = why.stop
	flight = null
	_renders.clear()
	_measures.clear()
	_drawn_at.clear()
	var verb: String = "is predicted to take %.1f GPU ms" % why.ms
	if why.stop == LandBakePlan.STOP_MEASURED:
		var cost: LandBakePlan.Cost = stats["levels"][why.level]
		verb = "took %.1f GPU ms (the pass before %.1f ms; one alone stops past %.0f ms)" % [why.ms, cost.previous, BUDGET_HARD_MS]
	print("LandBake: stopped: a pass of level %d, a tile %d texels across, %s, over the ceiling of %.0f ms; the land draws live (%s)" % [
		why.level, why.size * CHUNK, verb, BUDGET_CEILING_MS, cost_words()])

func copy_pending() -> void:
	var tile: LandBakePlan.Plan = flight
	flight = null
	var index: int = tile.level
	var level: Level = levels[index]
	var first: Vector2i = first_chunk(level)
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if _arrays.is_empty():
		make_arrays()
		bind()
	var sources: Array[RID] = []
	for bake_pass: int in range(PASSES):
		sources.append(RenderingServer.texture_get_rd_texture(pass_viewports[bake_pass].get_texture().get_rid()))
	var again: bool = _flight_stale
	_flight_stale = false
	var copied: bool = false
	for chunk: Vector2i in LandBakePlan.tile_chunks(tile.origin, tile.size):
		if chunk.x < first.x or chunk.y < first.y or chunk.x >= first.x + level.chunks or chunk.y >= first.y + level.chunks:
			continue
		var slot: Vector2i = level.slot(chunk)
		var from: Vector2i = (chunk - tile.origin) * CHUNK
		for bake_pass: int in range(PASSES):
			rd.texture_copy(sources[bake_pass], _array_rids[0], Vector3(from.x, from.y, 0),
				Vector3(slot.x * CHUNK, slot.y * CHUNK, 0), Vector3(CHUNK, CHUNK, 1), 0, 0, 0, level_layer(index) + bake_pass)
		level.held[slot] = chunk
		hold(index, slot, true)
		if again:
			stale(level, chunk)
		copied = true
		stats["copied"] += 1
	if copied:
		push_held()

static func held_bit(index: int, chunks: int, chunk: Vector2i) -> Vector2i:
	var slot := Vector2i(posmod(chunk.x, chunks), posmod(chunk.y, chunks))
	return Vector2i(index * HELD_ROWS + slot.y, slot.x)

func hold(index: int, slot: Vector2i, on: bool) -> void:
	var at: Vector2i = held_bit(index, levels[index].chunks, slot)
	var bit: int = 1 << at.y
	held_bits[at.x] = (held_bits[at.x] | bit) if on else (held_bits[at.x] & ~bit)

func push_held() -> void:
	for material: ShaderMaterial in materials:
		material.set_shader_parameter("bake_held", held_bits)

func make_arrays() -> void:
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if _format == null:
		var source: RID = RenderingServer.texture_get_rd_texture(pass_viewports[0].get_texture().get_rid())
		_format = rd.texture_get_format(source)
		_unorm = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM if _format.format == RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB else -1
		print("LandBake: the viewports' format %d (%s)" % [_format.format,
			"sRGB, read through a UNORM view" if _unorm >= 0 else "read as it is"])
	var format := RDTextureFormat.new()
	format.texture_type = RenderingDevice.TEXTURE_TYPE_2D_ARRAY
	format.width = texels
	format.height = texels
	format.array_layers = LEVEL_UNITS.size() * PASSES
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
	_array_rids.append(rid)
	var texture := Texture2DArrayRD.new()
	texture.texture_rd_rid = read
	_arrays.append(texture)

func bind() -> void:
	if live == null:
		return
	for ring: int in range(materials.size()):
		var rects := PackedVector4Array()
		var layer := PackedInt32Array()
		var row := PackedInt32Array()
		var chunks := PackedInt32Array()
		for slot: int in range(SLOTS):
			var index: int = _slots[ring][slot]
			var level: Level = levels[index] if index >= 0 else null
			var held: bool = level != null and level.origin != Vector2(INF, INF)
			rects.append(Vector4(level.origin.x, level.origin.y, level.units, level.texels) if held else Vector4.ZERO)
			layer.append(level_layer(index) if held else 0)
			row.append(held_bit(index, level.chunks, Vector2i.ZERO).x if held else 0)
			chunks.append(level.chunks if held else 1)
		var material: ShaderMaterial = materials[ring]
		if not _arrays.is_empty():
			material.set_shader_parameter("bake_near_levels", _arrays[0])
		material.set_shader_parameter("bake_rect", rects)
		material.set_shader_parameter("bake_layer", layer)
		material.set_shader_parameter("bake_row", row)
		material.set_shader_parameter("bake_chunks", chunks)
		material.set_shader_parameter("bake_held", held_bits)

func release() -> void:
	if field != null:
		field.tiles.settle()
		field = null
	for material: ShaderMaterial in materials:
		material.set_shader_parameter("bake_rect", PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	for texture: Texture2DArrayRD in _arrays:
		texture.texture_rd_rid = RID()
	_arrays.clear()
	for rid: RID in _array_rids:
		if rd != null and rid.is_valid():
			rd.free_rid(rid)
	_array_rids.clear()
	levels.clear()
