# tier: fast
extends "res://tests/test_support.gd"

const LandBakePlan = preload("res://src/runtime/world/land_bake_plan.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const TARGET: float = 4.0
const CEILING: float = 250.0
const HARD: float = 1000.0
const FIRST := Vector2i(-5, 3)
const STAMP_PASSES: int = 3

func levels_at(detail_texels: int, only: int = -1) -> Array[LandBakePlan.LevelState]:
	var made: Array[LandBakePlan.LevelState] = []
	for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
		var chunks: int = LandBakeScript.level_chunks(index, detail_texels)
		var queue: Dictionary[Vector2i, bool] = {}
		for j: int in range(chunks if only < 0 or only == index else 0):
			for i: int in range(chunks):
				queue[FIRST + Vector2i(i, j)] = true
		made.append(LandBakePlan.LevelState.new(queue, Vector2(FIRST) + Vector2(chunks, chunks) * 0.37, chunks,
			LandBakeScript.CHUNK, LandBakeScript.chunk_segments(index, detail_texels), LandBakeScript.PASSES,
			LandBakePlan.Cost.new()))
	return made

func order() -> Array[int]:
	return LandBakeScript.bake_order(LandBakeScript.LEVEL_UNITS.size())

func plan(flight: LandBakePlan.Plan, levels: Array[LandBakePlan.LevelState]) -> LandBakePlan.Plan:
	return LandBakePlan.plan(flight, levels, order(), TARGET, CEILING, HARD)

func stop_of(made: LandBakePlan.Plan) -> String:
	return "" if made == null else made.stop

func cover_all(detail: String, levels: Array[LandBakePlan.LevelState]) -> void:
	var flight: LandBakePlan.Plan = null
	var plans: int = 0
	var started: Dictionary[int, bool] = {}
	while plans < 100000:
		var next: LandBakePlan.Plan = plan(flight, levels)
		if next == null:
			break
		plans += 1
		if not next.stop.is_empty():
			check(false, "%s: cheap passes never stop the bake: %s" % [detail, next.stop])
			break
		check(next.level >= 0 and next.size > 0 and next.pass_index >= 0 and next.last_pass() < levels[next.level].passes,
			"%s: a plan names passes of one tile" % detail)
		var sum: float = LandBakePlan.predicted(levels, next.level, next.size) * float(next.passes)
		check(next.passes == 1 or (levels[next.level].cost.measured() and sum <= TARGET),
			"%s: the passes planned for one frame are one, unless the level is measured and their predicted sum is within the target (%d passes, %.2f ms)" % [detail, next.passes, sum])
		if flight != null and flight.last_pass() < levels[flight.level].passes - 1:
			check(next.pass_index == flight.last_pass() + 1 and next.origin == flight.origin and next.size == flight.size
				and next.level == flight.level, "%s: a tile's passes follow on, the next tile only after the last" % detail)
		else:
			check(next.pass_index == 0, "%s: a new tile starts at its first pass" % detail)
			if not started.has(next.level):
				var finer_ready: bool = true
				for finer: int in range(next.level):
					finer_ready = finer_ready and (levels[finer].cost.measured() or levels[finer].queue.is_empty())
				check(finer_ready, "%s: level %d is first drawn only after every finer level is measured" % [detail, next.level])
				started[next.level] = true
			var queue: Dictionary = levels[next.level].queue
			for chunk: Vector2i in LandBakePlan.tile_chunks(next.origin, next.size):
				check(queue.has(chunk), "%s: a tile covers only chunks still to bake, each once" % detail)
				queue.erase(chunk)
			if not levels[next.level].cost.measured():
				LandBakePlan.measured(levels[next.level], next.size, 0.01)
		flight = next
	for index: int in range(levels.size()):
		check(levels[index].queue.is_empty(), "%s: every chunk of level %d's square is covered by the tiles planned" % [detail, index])

func held_bits_are_one_a_chunk() -> void:
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		var seen: Dictionary[Vector2i, Vector2i] = {}
		var own: bool = true
		var wraps: bool = true
		var fits: bool = true
		for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
			var chunks: int = LandBakeScript.level_chunks(index, texels)
			fits = fits and chunks <= LandBakeScript.HELD_ROWS and chunks <= 32
			for j: int in range(chunks):
				for i: int in range(chunks):
					var chunk := FIRST + Vector2i(i, j)
					var at: Vector2i = LandBakeScript.held_bit(index, chunks, chunk)
					own = own and not seen.has(at)
					seen[at] = chunk
					fits = fits and at.y >= 0 and at.y < 32 and at.x >= index * LandBakeScript.HELD_ROWS \
						and at.x < (index + 1) * LandBakeScript.HELD_ROWS
					wraps = wraps and LandBakeScript.held_bit(index, chunks, chunk + Vector2i(chunks, -chunks)) == at
		check(own, "%s: every chunk of a level's window has its own bit, apart from every other level's" % detail)
		check(fits, "%s: a level's bits lie in its own rows of the held array, 32 to a row" % detail)
		check(wraps, "%s: a chunk a window away takes the same bit (the level wraps)" % detail)

func frame_holds_the_passes_that_fit(case: String, levels: Array[LandBakePlan.LevelState], made: LandBakePlan.Plan) -> void:
	var one: float = LandBakePlan.predicted(levels, made.level, made.size)
	var left: int = levels[made.level].passes - made.pass_index
	check(made.passes >= 1 and made.passes <= left, "%s: a frame plans between one pass and the passes left (%d of %d)" % [case, made.passes, left])
	check(made.passes == 1 or one * float(made.passes) <= TARGET,
		"%s: a frame's passes fit the target unless it is the single pass of the floor (%d at %.2f ms)" % [case, made.passes, one])
	check(made.passes == left or one * float(made.passes + 1) > TARGET,
		"%s: a frame takes as many of the tile's passes as fit the target (%d of %d at %.2f ms)" % [case, made.passes, left, one])

func chosen_tile_finishes_the_most_chunks_a_millisecond() -> void:
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
			for passes: int in range(1, 7):
				for size: int in LandBakePlan.sizes_for(LandBakeScript.level_chunks(index, texels)):
					for ms: float in [0.05, 0.3, 0.8, 1.5, 3.0]:
						var levels: Array[LandBakePlan.LevelState] = levels_at(texels, index)
						levels[index].passes = passes
						LandBakePlan.measured(levels[index], size, ms)
						var made: LandBakePlan.Plan = plan(null, levels)
						if made == null or made.stop != "":
							continue
						var options: Array[int] = [LandBakePlan.tile_size(levels, index, TARGET)]
						var whole: int = LandBakePlan.tile_size(levels, index, TARGET, passes)
						if LandBakePlan.passes_for(levels, index, whole, TARGET, passes) == passes:
							options.append(whole)
						var case: String = "%s: level %d at %d passes, a %d-chunk pass of %.2f ms" % [detail, index, passes, size, ms]
						frame_holds_the_passes_that_fit(case, levels, made)
						if made.last_pass() < passes - 1:
							var started := LandBakePlan.Plan.new()
							started.level = made.level
							started.origin = made.origin
							started.size = made.size
							frame_holds_the_passes_that_fit(case + ", the next frame of a tile begun with one pass", levels,
								plan(started, levels))
						var finished: float = LandBakePlan.throughput(levels, index, made.size)
						for option: int in options:
							check(finished >= LandBakePlan.throughput(levels, index, option),
								"%s: level %d at %d passes, a %d-chunk pass of %.2f ms: the tile chosen (%d) finishes no fewer chunks a predicted millisecond than %d"
								% [detail, index, passes, size, ms, made.size, option])

func reached(chunk: Vector2i, unit: float, region: Array[Rect2], margin: float) -> bool:
	for rect: Rect2 in region:
		var low := Vector2(chunk) * unit
		var gap_x: float = maxf(rect.position.x - (low.x + unit), low.x - rect.end.x)
		var gap_y: float = maxf(rect.position.y - (low.y + unit), low.y - rect.end.y)
		if gap_x < margin and gap_y < margin:
			return true
	return false

func square_units(first: Vector2i, across: int) -> Array[Vector2i]:
	var made: Array[Vector2i] = []
	for j: int in range(across):
		for i: int in range(across):
			made.append(first + Vector2i(i, j))
	return made

func same_units(got: Array[Vector2i], wanted: Array[Vector2i]) -> bool:
	var a: Array[Vector2i] = got.duplicate()
	var b: Array[Vector2i] = wanted.duplicate()
	a.sort()
	b.sort()
	return a == b

func region_rules() -> void:
	var margin: float = LandBakePlan.CHANGE_REACH
	var random := RandomNumberGenerator.new()
	random.seed = 61
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
			var across: int = LandBakeScript.level_chunks(index, texels)
			var unit: float = LandBakeScript.LEVEL_UNITS[index] * float(LandBakeScript.CHUNK) / float(LandBakeScript.level_texels(index, texels))
			var first := Vector2i(-across / 3, 2)
			var held: Array[Vector2i] = square_units(first, across)
			var span: float = unit * float(across)
			var exact: bool = true
			for trial: int in range(40):
				var corner := Vector2(first) * unit + Vector2(random.randf_range(-0.5, 1.2), random.randf_range(-0.5, 1.2)) * span
				var rect := Rect2(corner, Vector2(random.randf_range(0.0, 0.4), random.randf_range(0.0, 0.4)) * span)
				var region: Array[Rect2] = [rect]
				var wanted: Array[Vector2i] = []
				for chunk: Vector2i in held:
					if reached(chunk, unit, region, margin):
						wanted.append(chunk)
				exact = exact and same_units(LandBakePlan.units_touched(first, across, unit, held, region, margin), wanted)
			check(exact, "%s level %d: every unit within the reach of a changed rectangle is queued, and none further" % [detail, index])
			var away: Array[Rect2] = [Rect2(Vector2(first) * unit + Vector2(span + margin + unit, 0.0), Vector2(unit, unit))]
			check(LandBakePlan.units_touched(first, across, unit, held, away, margin).is_empty(),
				"%s level %d: a rectangle beyond the level's square and its reach queues nothing there" % [detail, index])
			var outside: Array[Vector2i] = [first - Vector2i(1, 1), first + Vector2i(across, 0)]
			var whole: Array[Rect2] = [Rect2(Vector2(first - Vector2i(2, 2)) * unit, Vector2(span, span) + Vector2(4.0, 4.0) * unit)]
			var mixed: Array[Vector2i] = held.duplicate()
			mixed.append_array(outside)
			check(same_units(LandBakePlan.units_touched(first, across, unit, mixed, whole, margin), held),
				"%s level %d: a unit outside the level's square is never queued" % [detail, index])
			var seam: int = first.x + posmod(-first.x, across)
			var at_seam: Array[Rect2] = [Rect2(Vector2(float(seam) * unit - 1.0, float(first.y + 1) * unit), Vector2(2.0, 1.0))]
			var wanted_seam: Array[Vector2i] = []
			for chunk: Vector2i in held:
				if reached(chunk, unit, at_seam, margin):
					wanted_seam.append(chunk)
			var got_seam: Array[Vector2i] = LandBakePlan.units_touched(first, across, unit, held, at_seam, margin)
			check(same_units(got_seam, wanted_seam) and got_seam.has(Vector2i(seam - 1, first.y + 1)) and got_seam.has(Vector2i(seam, first.y + 1)),
				"%s level %d: a rectangle across the seam where the slots wrap queues the units by world index on both sides" % [detail, index])
	bake_rules()
	near_rules()
	order_rules()
	conversion_rules()

func square_round(centre: Vector2, units: float, unit: float) -> Vector2i:
	return Vector2i(floori((centre.x - units / 2.0) / unit), floori((centre.y - units / 2.0) / unit))

func unit_of(xz: Vector2, unit: float) -> Vector2i:
	return Vector2i(floori(xz.x / unit), floori(xz.y / unit))

func conversion_rules() -> void:
	var surface := WorldSurfaceScript.new()
	surface.west = -40
	surface.north = 120
	surface.width = 200
	surface.height = 180
	var size := Vector2(surface.width, surface.height)
	for origin: Vector3i in [Vector3i(10, 50, 0), Vector3i(-3, -7, 2)]:
		for texel: Vector2i in [Vector2i(3, 4), Vector2i(150, 170)]:
			var cells: Rect2 = WorldTerrainScript.grounds_cells(Rect2i(texel, Vector2i.ONE), surface.west, surface.north)
			var xz: Rect2 = WorldTerrainScript.cells_xz(cells, origin)
			var middle: Vector2 = xz.get_center()
			var back := Vector2i((surface.uv_of(middle, origin) * size).floor())
			check(back == texel, "texel %s at origin %s: the middle of the rectangle it is given falls on that texel as the land reads it (%s)" % [texel, origin, back])
			var cell := Vector2(surface.west + texel.x, surface.north - texel.y)
			var shader_cell := Vector2(middle.x / Grid.SIZE + origin.x, -middle.y / Grid.SIZE + origin.y)
			check(shader_cell.is_equal_approx(cell), "texel %s: its rectangle's middle is the cell's middle in the land's cell arithmetic" % texel)
			for step: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				var away: Vector2 = middle + Vector2(step) * Grid.SIZE
				var lands := Vector2i((surface.uv_of(away, origin) * size).floor())
				check(lands == texel + step and not xz.has_point(away),
					"texel %s at origin %s: the cell two texels %s away is outside the rectangle" % [texel, origin, step])
			for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
				var units: float = LandBakeScript.LEVEL_UNITS[index]
				var across: int = LandBakeScript.level_chunks(index, 1024)
				var unit: float = units * float(LandBakeScript.CHUNK) / float(LandBakeScript.level_texels(index, 1024))
				var first: Vector2i = square_round(middle + Vector2(units * 0.3, -units * 0.2), units, unit)
				var held: Array[Vector2i] = square_units(first, across)
				var region: Array[Rect2] = [xz]
				var got: Array[Vector2i] = LandBakePlan.units_touched(first, across, unit, held, region, LandBakePlan.CHANGE_REACH)
				check(got.has(unit_of(middle, unit)), "a level %.0f units across: the unit holding a changed room's middle is queued" % units)

func measured_levels(queues: Array[Dictionary]) -> Array[LandBakePlan.LevelState]:
	var made: Array[LandBakePlan.LevelState] = []
	for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
		var queue: Dictionary = queues[index] if index < queues.size() else {}
		var level := LandBakePlan.LevelState.new(queue, Vector2(8.0, 8.0), 16, LandBakeScript.CHUNK,
			LandBakeScript.chunk_segments(index, 1024), LandBakeScript.PASSES, LandBakePlan.Cost.new())
		LandBakePlan.measured(level, 1, 0.5)
		LandBakePlan.measured(level, 1, 0.5)
		made.append(level)
	return made

func order_rules() -> void:
	var near := Vector2i(8, 8)
	var far := Vector2i(1, 1)
	var bare_coarse: Array[Dictionary] = [{far: false, near + Vector2i(1, 0): false}, {}, {Vector2i(14, 14): true}]
	var made: LandBakePlan.Plan = plan(null, measured_levels(bare_coarse))
	check(made != null and made.level == 2 and made.bare and made.origin == Vector2i(14, 14),
		"a unit with nothing to show is drawn before any stale one, whatever its level")
	var stale_only: Array[Dictionary] = [{far: false, near + Vector2i(1, 0): false}, {near: false}, {near: false}]
	made = plan(null, measured_levels(stale_only))
	check(made != null and made.level == 0 and not made.bare and made.origin == near + Vector2i(1, 0) and made.size == 1,
		"stale units are drawn finest level first, nearest first, a tile of stale units only")
	var coverage: Array[Dictionary] = [{far: true}, {}, {near: true}]
	made = plan(null, measured_levels(coverage))
	check(made != null and made.level == order()[0] and made.bare,
		"units with nothing to show keep the coverage order (%d first)" % order()[0])
	check(made.next_pass().bare == made.bare, "a tile's later passes keep what kind of unit it draws")

func bake_rules() -> void:
	var bake: Node = LandBakeScript.new()
	var level := LandBakeScript.Level.new()
	level.units = 64.0
	level.texels = 1024
	level.chunks = 16
	level.origin = Vector2(-40.0, 12.0)
	var first: Vector2i = bake.first_chunk(level)
	var unit: float = level.chunk_units()
	for chunk: Vector2i in square_units(first, level.chunks):
		level.held[level.slot(chunk)] = chunk
	bake.levels.append(level)
	level.queue[first + Vector2i(level.chunks, 0)] = true
	bake.changed()
	check(level.queue.size() == level.chunks * level.chunks + 1, "a change with no rectangle queues every unit the level holds")
	check(level.queue.values().count(true) == 1, "a change marks held units stale and leaves a unit with nothing to show as it was")
	level.queue.clear()
	level.queue.clear()
	var rect := Rect2(Vector2(first) * unit + Vector2(unit * 0.5, unit * 0.5), Vector2(1.0, 1.0))
	var region: Array[Rect2] = [rect]
	bake.changed_in(region)
	var wanted: Array[Vector2i] = []
	for chunk: Vector2i in square_units(first, level.chunks):
		if reached(chunk, unit, region, LandBakePlan.CHANGE_REACH):
			wanted.append(chunk)
	var got: Array[Vector2i] = []
	got.assign(level.queue.keys())
	check(same_units(got, wanted) and got.size() < level.chunks * level.chunks,
		"a change in a rectangle queues the held units within its reach, not the level")
	check(not LandBakePlan.tile_touched(first + Vector2i(12, 12), 2, unit, region, LandBakePlan.CHANGE_REACH),
		"a tile in flight that the changed rectangle's reach misses is not drawn again")
	check(LandBakePlan.tile_touched(first + Vector2i(1, 1), 2, unit, region, LandBakePlan.CHANGE_REACH),
		"a tile in flight that the changed rectangle's reach overlaps is drawn again")
	bake.free()

func published_levels_rules() -> void:
	var terrain: Node = WorldTerrainScript.new()
	var surface := WorldSurfaceScript.new()
	surface.west = -40
	surface.north = 120
	surface.width = 200
	surface.height = 180
	surface.water_levels = PackedFloat32Array([0.0, 5.0])
	var key := Vector2i(4, 4)
	surface.water_chunks = {key: PackedInt32Array([266, 261, 20, 1])}
	terrain.water.surface = surface
	var water_xz: Rect2 = WorldTerrainScript.cells_xz(Rect2(-8.5, 80.5, 8.0, 8.0), Vector3i.ZERO)
	var bake: Node = LandBakeScript.new()
	var level := LandBakeScript.Level.new()
	level.units = LandBakeScript.LEVEL_UNITS[-1]
	level.texels = 1024
	level.chunks = 16
	level.origin = water_xz.get_center() - Vector2.ONE * level.chunk_units() * level.chunks * 0.5
	var held: Array[Vector2i] = square_units(bake.first_chunk(level), level.chunks)
	for chunk: Vector2i in held:
		level.held[level.slot(chunk)] = chunk
	bake.levels.append(level)
	terrain.land_bake = bake
	var region: Array[Rect2] = [water_xz]
	var over_water: Array[Vector2i] = []
	for chunk: Vector2i in held:
		if reached(chunk, level.chunk_units(), region, LandBakePlan.CHANGE_REACH):
			over_water.append(chunk)
	check(not over_water.is_empty() and over_water.size() < held.size(), "the level holds units over the water and units away from it")
	var queued := func() -> Array[Vector2i]:
		var made: Array[Vector2i] = []
		made.assign(level.queue.keys())
		level.queue.clear()
		return made
	terrain.water.publish_levels(key)
	check(same_units(queued.call(), held), "the first publication of water levels queues every held unit: until it the land reads its water without them")
	terrain.water.publish_levels(key)
	check(queued.call().is_empty(), "publishing the same levels queues nothing")
	var side: int = WorldSurfaceScript.WATER_CHUNK + 1
	var sheet := PackedFloat32Array()
	sheet.resize(side * side)
	sheet.fill(NAN)
	sheet[10 * side + 5] = 3.0
	terrain.water.sheets[key] = sheet
	terrain.water.publish_levels(key)
	check(same_units(queued.call(), over_water), "a chunk whose sheet then differs from its flat level queues the units it reaches and no others")
	terrain.water.publish_levels(key + Vector2i(20, 20))
	check(same_units(queued.call(), over_water), "water leaving the published window queues the units it reaches")
	terrain.water.publish_levels(key)
	check(same_units(queued.call(), over_water), "water entering the published window queues the units it reaches")
	terrain.water.clear()
	check(same_units(queued.call(), held), "withdrawing the levels queues every held unit")
	settings_rules(terrain, held, queued)
	instance_rules(bake)
	due_rules(terrain, bake, level, key)
	terrain.land_bake = null
	bake.free()
	terrain.free()

func settings_rules(terrain: Node, held: Array[Vector2i], queued: Callable) -> void:
	var ring := ShaderMaterial.new()
	terrain.materials.append(ring)
	GraphicsSettings.hold(GraphicsSettings.WATER_KEY, "low")
	terrain.follow_settings()
	queued.call()
	terrain.follow_settings()
	check(queued.call().is_empty(), "unchanged settings queue nothing")
	ring.set_shader_parameter("ground_fine_on", not GraphicsSettings.live_ground_fine())
	terrain.follow_settings()
	check(same_units(queued.call(), held), "a change of the fine ground setting queues every held unit")
	GraphicsSettings.hold(GraphicsSettings.WATER_KEY, "plain")
	terrain.follow_settings()
	check(same_units(queued.call(), held), "a water setting that changes the painted water queues every held unit")
	GraphicsSettings.release_hold(GraphicsSettings.WATER_KEY)

func instance_rules(bake: Node) -> void:
	var material := ShaderMaterial.new()
	material.set_shader_parameter("world_on", 0.0)
	bake.dress(material)
	check(material.get_shader_parameter("world_on") == 1.0,
		"a tile drawn while the player is in an instance is drawn as the world shows it on the way back")

func due_rules(terrain: Node, bake: Node, level: RefCounted, key: Vector2i) -> void:
	bake.warm_stage = 2
	bake.water = terrain.water
	level.queue.clear()
	terrain.visible = true
	check(bake.idle() and bake.stale_held() == 0, "a bake with nothing queued and no levels to come is idle")
	terrain.water.wanted.assign([key])
	check(not bake.idle(), "a bake is not idle while water levels are still to be published")
	terrain.visible = false
	check(bake.idle(), "a hidden land, whose water is not followed, does not keep the bake waiting")
	terrain.visible = true
	check(not bake.idle(), "the land shown again waits for them")
	terrain.water.wanted.clear()
	level.queue[level.held.values()[0]] = false
	check(bake.stale_held() == 1, "a held tile awaiting its redraw is counted")
	level.queue.clear()

func near_rules() -> void:
	var before := Vector4(100.0, 300.0, 96.0, 1.0)
	check(LandHeight.near_changed(before, before).is_empty(), "the near window that did not move changes nothing")
	for after: Vector4 in [Vector4(125.0, 300.0, 96.0, 1.0), Vector4(76.0, 330.0, 96.0, 1.0), Vector4(300.0, 600.0, 96.0, 1.0)]:
		var region: Array[Rect2] = LandHeight.near_changed(before, after)
		var covered_all: bool = true
		var nothing_else: bool = true
		for j: int in range(300):
			for i: int in range(240):
				var cell := Vector2(50.0 + float(i) * 1.5, 180.0 + float(j) * 1.5) + Vector2(0.13, 0.29)
				var differs: bool = not is_equal_approx(LandHeight.near_weight(before, cell), LandHeight.near_weight(after, cell))
				var inside: bool = region.any(func(rect: Rect2) -> bool: return rect.has_point(cell))
				covered_all = covered_all and (inside or not differs)
				var deep: bool = LandHeight.near_weight(before, cell) >= 1.0 and LandHeight.near_weight(after, cell) >= 1.0
				nothing_else = nothing_else and not (inside and deep)
		check(covered_all, "every cell whose near weight differs between the windows %s and %s is in the changed region" % [before, after])
		check(nothing_else, "no cell deep inside both windows %s and %s is in the changed region" % [before, after])

func run() -> void:
	held_bits_are_one_a_chunk()
	chosen_tile_finishes_the_most_chunks_a_millisecond()
	region_rules()
	published_levels_rules()
	var count: int = LandBakeScript.LEVEL_UNITS.size()
	var smallest: int = LandBakePlan.TILE_CHUNKS[0]
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		var levels: Array[LandBakePlan.LevelState] = levels_at(texels)
		var first: LandBakePlan.Plan = plan(null, levels)
		check(first != null and first.level == 0 and first.size == smallest and first.pass_index == 0,
			"%s: the first plan is the first pass of the smallest tile of the finest level" % detail)
		levels[0].queue.erase(first.origin)
		var waiting: LandBakePlan.Plan = plan(null, levels)
		check(waiting != null and waiting.level == 0 and waiting.size == smallest,
			"%s: until a pass is measured only the finest level's smallest tiles are drawn" % detail)
		cover_all(detail, levels_at(texels))
		for index: int in range(count):
			var chunks: int = LandBakeScript.level_chunks(index, texels)
			for size: int in LandBakePlan.sizes_for(chunks):
				check(chunks % size == 0, "%s: level %d's tile of %d chunks divides its %d chunks, so an aligned tile never wraps" % [detail, index, size, chunks])
				var over: Array[LandBakePlan.LevelState] = levels_at(texels)
				LandBakePlan.measured(over[index], size, TARGET * 1.01)
				var next_size: int = LandBakePlan.tile_size(over, index, TARGET)
				check(next_size <= maxi(smallest, size / 2),
					"%s: a pass over the target at %d chunks across makes level %d's next tile at most half: %d" % [detail, size, index, next_size])
				var under: Array[LandBakePlan.LevelState] = levels_at(texels)
				LandBakePlan.measured(under[index], size, TARGET * 0.001)
				check(LandBakePlan.tile_size(under, index, TARGET) <= size * 2,
					"%s: level %d's tile grows at most to twice the size measured" % [detail, index])
			check(LandBakePlan.tile_size(levels_at(texels), index, TARGET) == smallest,
				"%s: level %d with no measured pass draws the smallest tile" % [detail, index])
			var spike: Array[LandBakePlan.LevelState] = levels_at(texels)
			LandBakePlan.measured(spike[index], smallest, CEILING * 1.5)
			check(stop_of(plan(null, spike)) == "", "%s: one reading of level %d over the ceiling alone does not stop the bake" % [detail, index])
			LandBakePlan.measured(spike[index], smallest, 1.0)
			check(stop_of(plan(null, spike)) == "", "%s: a spike then a normal reading of level %d: no stop" % [detail, index])
			var far: Array[LandBakePlan.LevelState] = levels_at(texels)
			LandBakePlan.measured(far[index], smallest, HARD * 1.01)
			check(stop_of(plan(null, far)) == LandBakePlan.STOP_MEASURED, "%s: one reading of level %d past the hard limit stops the bake" % [detail, index])
			var slow: Array[LandBakePlan.LevelState] = levels_at(texels)
			LandBakePlan.measured(slow[index], smallest, CEILING * 1.01)
			LandBakePlan.measured(slow[index], smallest, CEILING * 1.01)
			var stopped: LandBakePlan.Plan = plan(null, slow)
			check(stop_of(stopped) == LandBakePlan.STOP_MEASURED and stopped.level == index and stopped.ms > CEILING,
				"%s: two passes in a row of level %d's smallest tile over the ceiling stop the bake, naming the level and the ms" % [detail, index])
			var halfway := LandBakePlan.Plan.new()
			halfway.level = index
			halfway.size = smallest
			check(stop_of(plan(halfway, slow)) == LandBakePlan.STOP_MEASURED,
				"%s: once level %d is over the ceiling no pass is planned, not even the rest of a tile" % [detail, index])
			if index > 0:
				check(LandBakePlan.work(slow[index], smallest) >= LandBakePlan.work(slow[index - 1], smallest),
					"%s: a coarser level's tile is predicted no cheaper than a finer one's (more vertices, the same pixels)" % detail)
		var guarded: Array[LandBakePlan.LevelState] = levels_at(texels)
		var coarsest: int = count - 1
		var ratio: float = LandBakePlan.work(guarded[coarsest], smallest) / LandBakePlan.work(guarded[0], smallest)
		LandBakePlan.measured(guarded[0], smallest, CEILING / ratio * 1.01)
		LandBakePlan.measured(guarded[0], smallest, CEILING / ratio * 1.02)
		for index: int in range(1, coarsest):
			guarded[index].queue.clear()
		var refused: LandBakePlan.Plan = plan(null, guarded)
		check(stop_of(refused) == LandBakePlan.STOP_PREDICTED and refused.level == coarsest and refused.ms > CEILING,
			"%s: a level whose first pass is predicted over the ceiling is never drawn: the bake stops" % detail)
	var spiked: Array[LandBakePlan.LevelState] = levels_at(1024)
	var heavy: float = LandBakePlan.work(spiked[count - 1], smallest) / LandBakePlan.work(spiked[0], smallest)
	LandBakePlan.measured(spiked[0], smallest, 0.1)
	LandBakePlan.measured(spiked[0], smallest, CEILING / heavy * 1.5)
	for index: int in range(1, count - 1):
		spiked[index].queue.clear()
	check(stop_of(plan(null, spiked)) == "",
		"a level's first pass is predicted for a stop from the lower of the last two readings: one spike does not stop it")
	var cheap: Array[LandBakePlan.LevelState] = levels_at(1024)
	LandBakePlan.measured(cheap[0], smallest, TARGET * 0.001)
	for index: int in range(1, count):
		cheap[index].queue.clear()
	var whole: LandBakePlan.Plan = plan(null, cheap)
	check(whole != null and whole.passes == cheap[whole.level].passes,
		"a measured level whose passes fit the target draws all of a tile's passes in one frame, as before")
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var silent: Array[LandBakePlan.LevelState] = levels_at(LandBakeScript.DETAIL_TEXELS[detail])
		var flight: LandBakePlan.Plan = null
		var plans: int = 0
		var blind_ok: bool = true
		while plans < 100000:
			var next: LandBakePlan.Plan = plan(flight, silent)
			if next == null:
				break
			plans += 1
			if not next.stop.is_empty() or next.size != smallest or next.passes != 1:
				blind_ok = false
				break
			if next.pass_index == 0:
				for chunk: Vector2i in LandBakePlan.tile_chunks(next.origin, next.size):
					silent[next.level].queue.erase(chunk)
			silent[next.level].cost.unmeasured += 1
			flight = next
		check(blind_ok, "%s: with no GPU time every plan is one pass of the smallest tile and the bake never stops" % detail)
		check(silent.all(func(level: LandBakePlan.LevelState) -> bool: return level.queue.is_empty()),
			"%s: with no GPU time the levels still fill" % detail)
		check(LandBakePlan.blind(silent), "%s: a bake that never got a reading is known as blind" % detail)
	for offset: int in [0, 1, 2, 3]:
		for lost_frame: int in [-1, 13, 20]:
			var passes := PackedInt32Array()
			var drawn := PackedInt64Array()
			var learned: int = -1
			var readings: Dictionary[int, float] = {}
			var losses: Array[int] = []
			for frame: int in range(10, 40):
				if frame < 34:
					passes.append(frame % STAMP_PASSES)
					drawn.append(frame)
				var captured: int = frame
				var source: int = captured - offset
				var times: Dictionary[int, float] = {}
				if source >= 10 and source < 34 and source != lost_frame:
					times[source % STAMP_PASSES] = float(source)
				var found: Dictionary = LandBakePlan.match_stamps(passes, drawn, learned, captured, times)
				learned = int(found["offset"])
				var done: Array[int] = []
				for k: int in (found["taken"] as Dictionary):
					readings[int(drawn[k])] = float(found["taken"][k])
					done.append(k)
				for k: int in (found["lost"] as Array):
					losses.append(int(drawn[k]))
					done.append(k)
				done.sort()
				done.reverse()
				for k: int in done:
					passes.remove_at(k)
					drawn.remove_at(k)
			check(learned == offset, "stamps %d frames late: the offset is learnt from the exact case (%d)" % [offset, learned])
			var own: bool = true
			for frame: int in readings:
				own = own and is_equal_approx(readings[frame], float(frame))
			check(own, "stamps %d frames late, the stamp of frame %d lost: every reading goes to the draw it came from" % [offset, lost_frame])
			var expected_readings: int = 24 - (1 if lost_frame >= 10 else 0)
			check(readings.size() == expected_readings, "stamps %d frames late, frame %d lost: every other draw has its reading (%d of %d)" % [offset, lost_frame, readings.size(), expected_readings])
			check(lost_frame < 10 or losses == [lost_frame], "stamps %d frames late: the draw whose stamp was lost is counted unmeasured, and only it: %s" % [offset, losses])
	end_test(0)
