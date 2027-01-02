extends WindowHook


const DETAIL: Dictionary = {
	"near": {"band": 3, "share": 0.6, "cap": 1500},
	"normal": {"band": 5, "share": 1.0, "cap": 2500},
	"far": {"band": 5, "share": 1.0, "cap": 2500},
}
const SHADOW_CELLS: int = 2
const CHUNK: int = 8
const ASKED_AT_ONCE: int = 2
const JOBS: StringName = &"filler_chunks"
const BEYOND: StringName = &"beyond"
const KEEP_MARGIN: float = 48.0
const LAYER_EXTENT: float = FillerPose.LAYER_CELL * 0.7072

var shown: bool = true
var threaded: bool = true
var detail: String = ""
var tree_shadows: String = ""
var band: ForestBand
var chunks: Dictionary[Vector2i, Node3D] = {}
var shadow_layers: Dictionary[String, MultiMeshInstance3D] = {}
var capped: Dictionary[Vector2i, int] = {}
var chunk_builds: int = 0

var _catalogue: MapCatalogue
var _task: int = -1
var _made: ForestBand
var _made_for: Array = []
var _place: StringName = MapLayout.WORLD
var _overlay: MapOverlay
var _version: int = -1
var _discovered: int = -1
var _discovery_on: bool = false
var _configured: int = -1
var _detail_seen: String = ""
var _trees_seen: String = "-"
var _looks: Dictionary = {}
var _shadows: String = "off"
var _origin := Vector3i.ZERO
var _player := Vector2i(1 << 30, 1 << 30)
var _here := Vector2(INF, INF)
var _reach_cells: float = 0.0
var _by_chunk: Dictionary[Vector2i, Array] = {}
var _pieces: Dictionary[Vector2i, Array] = {}
var _totals: Dictionary[String, int] = {}
var _extras: Dictionary[String, int] = {}
var _dial: Dictionary = {}
var _square_seen := Rect2()
var _chunks_seen: int = -1
var _meshes: Dictionary[String, Mesh] = {}
var _facts: Dictionary = {}
var _facts_sent: Dictionary = {}
var _facts_changed: bool = true
var _looks_sent: Dictionary = {}
var _dial_sent: Dictionary = {}
var _dial_sent_of: Dictionary = {}
var _jobs := JobQueue.new()
var _asked: Dictionary[Vector2i, bool] = {}
var _renewing: Dictionary[Vector2i, bool] = {}
var _shadows_stale: bool = true
var _near_stale: bool = true
var _levels := ChunkLevels.new()

func _init() -> void:
	name = "MapFiller"

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	forget_asked()
	_jobs.drain(false)

func _process(_delta: float) -> void:
	FrameBudget.begin(&"map_filler")
	process_frame_work()
	FrameBudget.end()

func process_frame_work() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null or window.overlay == null:
		return
	refresh(window)
	if band == null:
		visible = false
		return
	visible = shown and window.details_shown and stands_in(window)
	if visible:
		_levels.follow(window, _dial)
	if visible and not window.budget.yield_scenery():
		take_posed()
		if window.budget.yield_scenery():
			return
		build_near(window, ASKED_AT_ONCE)
		cover_beyond(window)

func stands_in(window: MapWindow) -> bool:
	return window.active_frame == MapLayout.WORLD

func place_of(_window: MapWindow) -> StringName:
	return MapLayout.WORLD

func band_of(catalogue: MapCatalogue, overlay: MapOverlay, _of: StringName) -> ForestBand:
	return ForestBand.for_map(catalogue, overlay)

func detail_now() -> Dictionary:
	return DETAIL.get(_detail_word(), DETAIL["normal"])

func reach_now() -> float:
	return DrawReach.far_reach(_detail_word())

func shadows_now() -> String:
	return tree_shadows if tree_shadows in GraphicsSettings.TREE_SHADOW_CHOICES else GraphicsSettings.live_tree_shadows()

func refresh(window: MapWindow) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var layout: MapLayout = window.catalogue.layout
	if _task >= 0 and (not threaded or WorkerThreadPool.is_task_completed(_task)):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if is_same(_made_for[0], window.catalogue) and is_same(_made_for[1], window.overlay) and int(_made_for[2]) == layout.version \
				and bool(_made_for[3]) == not policy.enabled and _made_for[4] == place_of(window):
			band = _made
			forget_meshes()
			install(policy)
		else:
			_version = -1
	if not is_same(window.catalogue, _catalogue) or not is_same(window.overlay, _overlay) or layout.version != _version \
			or place_of(window) != _place or (band != null and policy.enabled != _discovery_on):
		_place = place_of(window)
		_catalogue = window.catalogue
		_overlay = window.overlay
		_version = layout.version
		_discovery_on = policy.enabled
		band = null
		clear_chunks()
		_pieces.clear()
		_by_chunk.clear()
		prepare(policy)
	if band == null:
		return
	if policy.enabled and policy.configured_at != _configured:
		band.lit.clear()
		band.nearest.clear()
		band.cells.clear()
		band.revision += 1
		install(policy)
	elif policy.map_revision != _discovered:
		_discovered = policy.map_revision
		if policy.enabled:
			grown(lit(entered_seeds(policy)))
	var wanted: String = _detail_word()
	var trees: String = NatureMeshes.made_for() + "|" + shadows_now()
	var dial: Dictionary = DistanceDial.numbers(window.catalogue)
	if wanted != _detail_seen or trees != _trees_seen or not is_same(dial, _dial):
		_detail_seen = wanted
		_dial = dial
		if trees != _trees_seen:
			NatureMeshes.follow_build()
			_trees_seen = trees
			_looks = NatureKit.trial_looks()
			_looks_sent = _looks.duplicate(true)
			_looks_sent.make_read_only()
			_shadows = shadows_now()
			forget_meshes()
		clear_chunks()
		_pieces.clear()
	if window.origin != _origin:
		_origin = window.origin
		for chunk: Vector2i in chunks:
			chunks[chunk].position = chunk_origin(chunk)
		_player = Vector2i(1 << 30, 1 << 30)
		_near_stale = true

func prepare(policy: DiscoveryPolicy) -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	var all: bool = not policy.enabled
	_made_for = [_catalogue, _overlay, _version, all, _place]
	var place: StringName = _place
	var catalogue: MapCatalogue = _catalogue
	var overlay: MapOverlay = OverlayCopies.reading_copy(_overlay) if threaded else _overlay
	var work: Callable = func() -> void:
		var made: ForestBand = band_of(catalogue, overlay, place)
		if all:
			made.light_all()
		_made = made
	if threaded:
		_task = Workers.start(work, null, true, "forest band")
	else:
		work.call()
		band = _made
		forget_meshes()
		install(policy)

func install(policy: DiscoveryPolicy) -> void:
	_discovery_on = policy.enabled
	_configured = policy.configured_at
	_discovered = policy.map_revision
	clear_chunks()
	_pieces.clear()
	_by_chunk.clear()
	if policy.enabled:
		var touched: Dictionary[Vector2i, bool] = lit(entered_seeds(policy))
		for cell: Vector2i in band.cells:
			touched[cell] = true
		for cell: Vector2i in band.lit:
			touched[cell] = true
		grown(touched)
		return
	if band.lit.size() < band.seeds.size():
		band.light_all()
	var all: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in band.cells:
		all[cell] = true
	for cell: Vector2i in band.lit:
		all[cell] = true
	grown(all)

func lit(seeds: Array) -> Dictionary[Vector2i, bool]:
	var touched: Dictionary[Vector2i, bool] = band.light(seeds)
	for cell: Vector2i in seeds:
		touched[cell] = true
	return touched

func entered_seeds(policy: DiscoveryPolicy) -> Array:
	var found: Array = []
	for cell: Vector2i in band.seeds:
		if band.lit.has(cell):
			continue
		for id: Variant in band.seed_ids(cell):
			if policy.mapped(str(id)):
				found.append(cell)
				break
	return found

func grown(touched: Dictionary[Vector2i, bool]) -> void:
	if touched.is_empty():
		return
	var stale: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in touched:
		var chunk: Vector2i = chunk_of(cell)
		stale[chunk] = true
		var list: Array = _by_chunk.get(chunk, [])
		list.erase(cell)
		if band.cells.has(cell) or band.lit.has(cell):
			list.append(cell)
		if list.is_empty():
			_by_chunk.erase(chunk)
		else:
			_by_chunk[chunk] = list
	forget_asked()
	for chunk: Vector2i in stale:
		_pieces.erase(chunk)
		free_chunk(chunk)

static func chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(cell.x / float(CHUNK)), floori(cell.y / float(CHUNK)))

func chunk_origin(chunk: Vector2i) -> Vector3:
	return Vector3((chunk.x * CHUNK - _origin.x) * Grid.SIZE, -_origin.z * Grid.LEVEL_HEIGHT, -(chunk.y * CHUNK - _origin.y) * Grid.SIZE)

func player_cell(window: MapWindow) -> Vector2:
	if not window.catalogue.room_table.has(window.current):
		return Vector2(_origin.x, _origin.y)
	var here: Vector3 = window.center(window.current)
	return Vector2(here.x / Grid.SIZE + _origin.x, -here.z / Grid.SIZE + _origin.y)

func build_near(window: MapWindow, most: int, now: bool = not threaded) -> void:
	var wanted: Dictionary = detail_now()
	var reach_cells: float = reach_now() / Grid.SIZE
	var here: Vector2 = player_cell(window)
	if not _near_stale and here == _here and reach_cells == _reach_cells:
		return
	_near_stale = false
	_here = here
	_reach_cells = reach_cells
	for chunk: Vector2i in chunks.keys():
		if middle_of(chunk).distance_to(here) > reach_cells + CHUNK * 0.75 + KEEP_MARGIN / Grid.SIZE:
			free_chunk(chunk)
	var missing: Array = []
	for chunk: Vector2i in _by_chunk:
		if chunks.has(chunk) or _asked.has(chunk):
			continue
		var far: float = middle_of(chunk).distance_to(here)
		if far <= reach_cells + CHUNK * 0.75:
			missing.append([far, chunk])
	missing.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var room: int = most if now else most - _asked.size()
	if missing.size() > maxi(room, 0):
		_near_stale = true
	for k: int in range(mini(maxi(room, 0), missing.size())):
		if now:
			take_chunk(missing[k][1], pose_now(missing[k][1], wanted), wanted)
		else:
			ask_chunk(missing[k][1], wanted)
	var cell := Vector2i(roundi(here.x), roundi(here.y))
	if cell != _player or _shadows_stale:
		_player = cell
		_shadows_stale = false
		lay_shadows(SHADOW_CELLS if _shadows == "near" else 0)

func middle_of(chunk: Vector2i) -> Vector2:
	return Vector2(chunk.x * CHUNK + CHUNK * 0.5 - 0.5, chunk.y * CHUNK + CHUNK * 0.5 - 0.5)

func wanted_now(chunk: Vector2i) -> bool:
	return not chunks.has(chunk) and _by_chunk.has(chunk) and middle_of(chunk).distance_to(_here) <= _reach_cells + CHUNK * 0.75

func build_all(window: MapWindow) -> void:
	refresh(window)
	if band == null:
		return
	build_near(window, 1 << 20, true)
	cover_beyond(window)
	_levels.follow(window, DistanceDial.numbers(_catalogue))

func ask_chunk(chunk: Vector2i, wanted: Dictionary) -> void:
	FrameBudget.begin(&"map_filler.ask")
	_asked[chunk] = true
	_jobs.run(JOBS, _jobs.stamp(JOBS), FillerPose.pose_chunk.bind(chunk_job(chunk, wanted, true)), took.bind(chunk))
	FrameBudget.end(&"map_filler.ask")

func took(posed: Dictionary, chunk: Vector2i) -> void:
	_asked.erase(chunk)
	_near_stale = true
	var names: PackedStringArray = posed["missing"]
	if not names.is_empty():
		FrameBudget.begin(&"map_filler.learn")
		learn(names)
		FrameBudget.end(&"map_filler.learn")
		if wanted_now(chunk) or _renewing.has(chunk):
			ask_chunk(chunk, detail_now())
		return
	if _posed_from_old_facts(posed):
		if wanted_now(chunk) or _renewing.has(chunk):
			ask_chunk(chunk, detail_now())
		return
	if _renewing.has(chunk):
		_renewing.erase(chunk)
		if not chunks.has(chunk):
			return
		free_chunk(chunk)
		take_chunk(chunk, posed, detail_now())
		return
	if wanted_now(chunk):
		take_chunk(chunk, posed, detail_now())

func _posed_from_old_facts(posed: Dictionary) -> bool:
	var palettes: Dictionary = posed.get("palettes", {})
	var gone: PackedStringArray = []
	for key: String in palettes:
		if not _facts.has(key):
			gone.append(key)
	if not gone.is_empty():
		FrameBudget.begin(&"map_filler.learn")
		learn(gone)
		FrameBudget.end(&"map_filler.learn")
	for key: String in palettes:
		if bool((_facts[key] as Dictionary)["palette"]) != bool(palettes[key]):
			return true
	return false

func take_posed() -> void:
	var budget: FrameBudget = FrameBudget.shared()
	while _jobs.pending() > 0:
		var left: int = budget.take(&"map_filler.take", 1) if budget != null else 0
		if budget != null and left <= 0:
			return
		if budget != null:
			budget.open(&"map_filler.take")
		var got: int = _jobs.poll(1)
		if budget != null:
			budget.close_spent(left <= 0)
		if got == 0:
			return

func forget_asked() -> void:
	_jobs.bump(JOBS)
	_asked.clear()
	_renewing.clear()
	_near_stale = true

func forget_meshes() -> void:
	_meshes.clear()
	_facts.clear()
	_facts_changed = true
	for layer: MultiMeshInstance3D in shadow_layers.values():
		layer.queue_free()
	shadow_layers.clear()
	forget_asked()

func building() -> bool:
	return visible and not _asked.is_empty()

func pose_now(chunk: Vector2i, wanted: Dictionary, cached: bool = true) -> Dictionary:
	var job: Dictionary = chunk_job(chunk, wanted, cached)
	var posed: Dictionary = FillerPose.pose_chunk(job)
	for _again: int in range(2):
		var names: PackedStringArray = posed["missing"]
		if names.is_empty():
			break
		learn(names)
		job["facts"] = facts_sent()
		posed = FillerPose.pose_chunk(job)
	return posed

func chunk_job(chunk: Vector2i, wanted: Dictionary, cached: bool) -> Dictionary:
	var stand: Dictionary = ground_under()
	var density: Dictionary = ForestStand.numbers()
	var rows: Array = []
	var specs: Dictionary[String, Dictionary] = {}
	var cells: Array = (_by_chunk.get(chunk, []) as Array).duplicate()
	cells.sort()
	for value: Variant in cells:
		var cell: Vector2i = value
		var entry: Array = band.cells.get(cell, [])
		var beyond: bool = entry.is_empty() and band.lit.has(cell)
		if beyond:
			entry = [0, band.seeds[cell][0], band.seeds[cell][1], cell, 1.0]
		if entry.is_empty():
			continue
		var region: String = entry[1]
		if not specs.has(region):
			specs[region] = (band.specs.get(region, {}) as Dictionary).duplicate(true)
		rows.append([cell, entry.duplicate(), beyond, specs[region], FillerRanks.trees_of(density, region, seed_name(entry[3]))])
	return {"chunk": chunk, "cells": rows, "tier": wanted.duplicate(), "dial": dial_sent(),
		"looks": _looks_sent, "word": _detail_word(), "ground": stand["ground"], "classes": stand["classes"], "surface": stand["surface"],
		"facts": facts_sent(), "pieces": _pieces.get(chunk) if cached else null}

func facts_sent() -> Dictionary:
	if _facts_changed:
		_facts_changed = false
		_facts_sent = _facts.duplicate(true)
		_facts_sent.make_read_only()
	return _facts_sent

func dial_sent() -> Dictionary:
	var dial: Dictionary = DistanceDial.numbers(_catalogue)
	if not is_same(dial, _dial_sent_of) or _dial_sent.is_empty():
		_dial_sent_of = dial
		_dial_sent = dial.duplicate(true)
		_dial_sent.make_read_only()
	return _dial_sent

func ground_under() -> Dictionary:
	var layout: MapLayout = _catalogue.layout
	var settled := SettledLand.of(layout) if layout.has_land() else null
	if settled == null or not settled.surface.loaded:
		return {"ground": null, "classes": null, "surface": [0, 0, 1]}
	return {"ground": layout.ground.frozen(), "classes": settled.surface.classes,
		"surface": [settled.surface.west, settled.surface.north, settled.surface.width]}

func learn(names: PackedStringArray) -> void:
	for fact: String in names:
		if _facts.has(fact):
			continue
		_facts_changed = true
		if fact.begins_with(FillerPose.FACT_KIND):
			var kind: String = fact.trim_prefix(FillerPose.FACT_KIND)
			_facts[fact] = {"height": NatureKit.height_of(kind), "radius": NatureMeshes.drawn_radius_of(kind) if NatureKit.has(kind) else 0.5}
		else:
			_facts[fact] = {"palette": DialRanks.palette_drawn(mesh_for(fact), null)}

func free_chunk(chunk: Vector2i) -> void:
	_renewing.erase(chunk)
	if not chunks.has(chunk):
		return
	var node: Node3D = chunks[chunk]
	for child: Node in node.get_children():
		var layer := child as MultiMeshInstance3D
		if layer != null:
			var key: String = layer.get_meta("key", "")
			var own: int = int(layer.get_meta(DialRanks.BASE, layer.multimesh.instance_count))
			_totals[key] = maxi(0, int(_totals.get(key, 0)) - own)
			_extras[key] = maxi(0, int(_extras.get(key, 0)) - (layer.multimesh.instance_count - own))
	chunks.erase(chunk)
	_near_stale = true
	_levels.drop(node)
	capped.erase(chunk)
	remove_child(node)
	node.queue_free()

func clear_chunks() -> void:
	forget_asked()
	for chunk: Vector2i in chunks.keys():
		free_chunk(chunk)
	_totals.clear()
	_extras.clear()
	for layer: MultiMeshInstance3D in shadow_layers.values():
		layer.multimesh.instance_count = 0
		layer.visible = false

func pieces_of(chunk: Vector2i, wanted: Dictionary) -> Array:
	return pose_now(chunk, wanted, false)["pieces"]

static func rise_of(kind: String, tall: float) -> float:
	return FillerPose.rise_by(kind, tall, NatureKit.height_of(kind))

static func is_dead(kind: String) -> bool:
	return kind == FillerPose.DEAD

func seed_name(seed: Vector2i) -> String:
	var ids: Array = band.seed_ids(seed)
	return _catalogue.room_table.name_of(str(ids[0])) if not ids.is_empty() else ""

func take_chunk(chunk: Vector2i, posed: Dictionary, wanted: Dictionary) -> void:
	_pieces[chunk] = posed["pieces"]
	var extra_cap: int = DistanceDial.filler_extra(DistanceDial.numbers(_catalogue), _detail_word())
	var left_out: int = 0
	var node := Node3D.new()
	node.name = "Chunk_%d_%d" % [chunk.x, chunk.y]
	node.position = chunk_origin(chunk)
	for group: Dictionary in posed["groups"] as Array:
		var key: String = group["key"]
		var on: bool = group["on"]
		var own: Array = group["own"]
		var extra: Array = group["extra"]
		var kept: int = mini(own.size(), maxi(0, int(wanted["cap"]) - int(_totals.get(key, 0))))
		var extra_room: int = extra.size() if extra_cap < 0 else maxi(0, extra_cap - int(_extras.get(key, 0)))
		var extras: int = mini(extra.size(), extra_room)
		left_out += own.size() - kept + extra.size() - extras
		var layers: Array = group["layers"] if kept == own.size() and extras == extra.size() \
			else FillerPose.layers_of(own.slice(0, kept), extra.slice(0, extras), on)
		for made: Array in layers:
			add_layer(node, key, made, on)
		_totals[key] = int(_totals.get(key, 0)) + kept
		_extras[key] = int(_extras.get(key, 0)) + extras
	add_child(node)
	chunks[chunk] = node
	_levels.take(node)
	if left_out > 0:
		capped[chunk] = left_out
	chunk_builds += 1
	_shadows_stale = true
	_near_stale = true
	KitLoad.when_in(ModelMeshes.under(node), _renew_chunk.bind(chunk, node.get_instance_id()))

func _renew_chunk(chunk: Vector2i, id: int) -> void:
	var node: Node3D = chunks.get(chunk)
	if node == null or node.get_instance_id() != id:
		return
	_renewing[chunk] = true
	if threaded:
		ask_chunk(chunk, detail_now())
		return
	var wanted: Dictionary = detail_now()
	took(pose_now(chunk, wanted), chunk)

func add_layer(node: Node3D, key: String, made: Array, on: bool) -> void:
	var layer := make_layer(key, TypedRead.num_of(made[3]), on)
	layer.multimesh.instance_count = int(made[1])
	layer.multimesh.buffer = made[0]
	layer.set_meta(DialRanks.BASE, int(made[2]))
	var poses: Array = made[4]
	var plan: Rect2 = FarLevels.plan_of(poses)
	DrawReach.far(layer, float(made[3]), plan)
	if DialLevels.keep(layer, float(made[6])):
		layer.set_meta(DialRanks.FEET, AABB(Vector3(plan.position.x, 0.0, plan.position.y), Vector3(plan.size.x, 0.0, plan.size.y)))
	BatchPoses.keep(layer, poses)
	if bool(made[5]):
		layer.name = "Beyond_" + key.get_slice("|", 1)
		layer.set_meta(BEYOND, true)
	node.add_child(layer)

func cover_beyond(window: MapWindow) -> void:
	var square: Rect2 = DialFollow.window_square(window)
	if square == _square_seen and chunk_builds == _chunks_seen:
		return
	_square_seen = square
	_chunks_seen = chunk_builds
	var saving: bool = DistanceDial.saving(DistanceDial.numbers(_catalogue))
	var span: float = CHUNK * Grid.SIZE
	for chunk: Vector2i in chunks:
		var corner: Vector3 = window.global_transform * chunk_origin(chunk)
		var box := Rect2(corner.x - Grid.SIZE * 0.5, corner.z + Grid.SIZE * 0.5 - span, span, span)
		var covered: bool = saving and square.encloses(box)
		for child: Node in chunks[chunk].get_children():
			if child.has_meta(BEYOND):
				(child as Node3D).visible = not covered

func _detail_word() -> String:
	return detail if DETAIL.has(detail) else GraphicsSettings.live_prop_detail()

func make_layer(key: String, largest_scale: float, dial: bool = false) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = dial
	multi.use_colors = dial
	multi.mesh = mesh_for(key)
	var layer: MultiMeshInstance3D = DrawReach.batch(multi, largest_scale)
	layer.name = "Filler_" + key.get_slice("|", 1)
	if _shadows != "all":
		DrawReach.none(layer)
	elif NatureKit.is_tree(key.get_slice("|", 1)):
		DrawReach.tree(layer, "all")
	else:
		DrawReach.cast(layer)
	layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	layer.set_meta("key", key)
	layer.set_meta("decorative", true)
	DrawReach.ring(layer, LAYER_EXTENT, _detail_word())
	return layer

func mesh_for(key: String) -> Mesh:
	return ModelMeshes.keep(_meshes, key, _make_mesh.bind(key), _forget_fact)

func _forget_fact(key: String) -> void:
	_facts.erase(key)
	_facts_changed = true

func _make_mesh(key: String) -> Mesh:
	var region: String = key.get_slice("|", 0)
	var patch: Dictionary = (_overlay.regions() as Dictionary).get(region, {})
	var canopy: bool = bool((band.specs.get(region, {}) as Dictionary).get("canopy", false))
	return dressed(key.get_slice("|", 1), region, patch, canopy)

static func dressed(kind: String, region: String, patch: Dictionary, canopy: bool) -> Mesh:
	var source: Mesh = TerrainDressing.mesh_for(kind)
	var copy: Mesh = GpuReadback.copy(source)
	for surface: int in range(copy.get_surface_count()):
		var own := source.surface_get_material(surface) as StandardMaterial3D
		if own == null:
			continue
		var shaded: ShaderMaterial = RegionTint.shade_for(own, patch, region)
		if canopy and not is_dead(kind):
			copy.surface_set_material(surface, Palette.crowned(Palette.canopy(shaded), source, surface))
		else:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(shaded), source, surface) if kind == "crown" or NatureKit.is_tree(kind) else shaded)
	if SightCone.Props.free_standing(source.get_aabb().size):
		Palette.loosen(copy)
	return copy

func lay_shadows(cells: int) -> void:
	var by_key: Dictionary[String, Array] = {}
	if cells > 0:
		for chunk: Vector2i in chunks:
			if not _pieces.has(chunk):
				continue
			var offset: Vector3 = chunk_origin(chunk)
			for piece: Array in _pieces[chunk]:
				var cell: Vector2i = piece[2]
				if maxi(absi(cell.x - _player.x), absi(cell.y - _player.y)) > cells:
					continue
				if (piece[3] as Color).a < 0.0:
					continue
				var pose: Transform3D = piece[1]
				pose.origin += offset
				if not by_key.has(piece[0]):
					by_key[piece[0]] = []
				by_key[piece[0]].append([pose, piece[3]])
	for key: String in shadow_layers:
		if not by_key.has(key):
			shadow_layers[key].multimesh.instance_count = 0
			shadow_layers[key].visible = false
	for key: String in by_key:
		var poses: Array = by_key[key]
		var largest_scale: float = FarLevels.bias_of(poses.map(func(row: Array) -> Transform3D: return row[0]))
		var layer: MultiMeshInstance3D = shadow_layers.get(key)
		if layer == null:
			layer = make_layer(key, largest_scale, DistanceDial.on(_dial) and DialRanks.palette_drawn(mesh_for(key), null))
			layer.name = "Shadows_" + key.get_slice("|", 1)
			DrawReach.shadow_only(layer)
			add_child(layer)
			shadow_layers[key] = layer
		else:
			DrawReach.levels(layer, largest_scale)
		layer.multimesh.instance_count = poses.size()
		for k: int in range(poses.size()):
			layer.multimesh.set_instance_transform(k, poses[k][0])
			if layer.multimesh.use_custom_data:
				layer.multimesh.set_instance_custom_data(k, poses[k][1])
				layer.multimesh.set_instance_color(k, Color.WHITE)
		layer.visible = true

func piece_count() -> int:
	var count: int = 0
	for key: String in _totals:
		count += _totals[key]
	return count

func totals() -> Dictionary[String, int]:
	return _totals.duplicate()

func extra_count() -> int:
	var count: int = 0
	for key: String in _extras:
		count += _extras[key]
	return count

func drawn_pieces() -> Array:
	var found: Array = []
	for chunk: Vector2i in chunks:
		var offset: Transform3D = chunks[chunk].transform
		for piece: Array in _pieces.get(chunk, []):
			found.append([piece[0], offset * (piece[1] as Transform3D), piece[2], piece[3]])
	return found
