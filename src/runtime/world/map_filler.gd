extends WindowHook


const SettledLandScript = preload("res://bake/layout/settled_land.gd")

const DETAIL: Dictionary = {
	"near": {"band": 3, "share": 0.6, "reach": 150.0, "cap": 1500},
	"normal": {"band": 5, "share": 1.0, "reach": 200.0, "cap": 2500},
	"far": {"band": 5, "share": 1.0, "reach": 240.0, "cap": 2500},
}
const SHADOW_CELLS: int = 2
const CHUNK: int = 8
const CHUNKS_PER_FRAME: int = 1
const BEYOND: StringName = &"beyond"
const KEEP_MARGIN: float = 48.0

var shown: bool = true
var threaded: bool = true
var detail: String = ""
var tree_shadows: String = ""
var band: ForestBand
var chunks: Dictionary[Vector2i, Node3D] = {}
var shadow_layers: Dictionary[String, MultiMeshInstance3D] = {}
var capped: Dictionary[Vector2i, int] = {}
var build_count: int = 0
var chunk_builds: int = 0

var _catalogue: MapCatalogue
var _task: int = -1
var _made: ForestBand
var _made_for: Array = []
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
var _by_chunk: Dictionary[Vector2i, Array] = {}
var _pieces: Dictionary[Vector2i, Array] = {}
var _totals: Dictionary[String, int] = {}
var _extras: Dictionary[String, int] = {}
var _dial: Dictionary = {}
var _square_seen := Rect2()
var _chunks_seen: int = -1
var _meshes: Dictionary[String, Mesh] = {}

func _init() -> void:
	name = "MapFiller"

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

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
	visible = shown and window.details_shown and window.active_frame == MapLayout.WORLD
	if visible:
		build_near(window, CHUNKS_PER_FRAME)
		cover_beyond(window)

func detail_now() -> Dictionary:
	var word: String = detail if DETAIL.has(detail) else GraphicsSettings.live_prop_detail()
	return DETAIL.get(word, DETAIL["normal"])

func shadows_now() -> String:
	return tree_shadows if tree_shadows in GraphicsSettings.TREE_SHADOW_CHOICES else GraphicsSettings.live_tree_shadows()

func refresh(window: MapWindow) -> void:
	var policy: DiscoveryPolicy = window.catalogue.discovery
	var layout: MapLayout = window.catalogue.layout
	if _task >= 0 and (not threaded or WorkerThreadPool.is_task_completed(_task)):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if is_same(_made_for[0], window.catalogue) and is_same(_made_for[1], window.overlay) and int(_made_for[2]) == layout.version \
				and bool(_made_for[3]) == not policy.enabled:
			band = _made
			_meshes.clear()
			install(policy)
		else:
			_version = -1
	if not is_same(window.catalogue, _catalogue) or not is_same(window.overlay, _overlay) or layout.version != _version \
			or (band != null and policy.enabled != _discovery_on):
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
	var wanted: String = var_to_str(detail_now())
	var trees: String = GraphicsSettings.live_tree_kit() + "|" + shadows_now()
	var dial: Dictionary = DistanceDial.numbers(window.catalogue)
	if wanted != _detail_seen or trees != _trees_seen or not is_same(dial, _dial):
		_detail_seen = wanted
		_dial = dial
		if trees != _trees_seen:
			if _trees_seen != "-" and trees.get_slice("|", 0) != _trees_seen.get_slice("|", 0):
				NatureKit.forget_made()
			_trees_seen = trees
			_looks = NatureKit.trial_looks()
			_shadows = shadows_now()
			_meshes.clear()
		clear_chunks()
		_pieces.clear()
	if window.origin != _origin:
		_origin = window.origin
		for chunk: Vector2i in chunks:
			chunks[chunk].position = chunk_origin(chunk)
		_player = Vector2i(1 << 30, 1 << 30)

func prepare(policy: DiscoveryPolicy) -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	var all: bool = not policy.enabled
	_made_for = [_catalogue, _overlay, _version, all]
	var catalogue: MapCatalogue = _catalogue
	var overlay: MapOverlay = OverlayCopies.reading_copy(_overlay) if threaded else _overlay
	var work: Callable = func() -> void:
		var made: ForestBand = ForestBand.for_map(catalogue, overlay)
		if all:
			made.light_all()
			ground_of(catalogue, made)
		_made = made
	if threaded:
		_task = Workers.start(work, null, false, "forest band")
	else:
		work.call()
		band = _made
		_meshes.clear()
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
		ground_of(_catalogue, band)
	var all: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in band.cells:
		all[cell] = true
	for cell: Vector2i in band.lit:
		all[cell] = true
	grown(all, false)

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

func grown(touched: Dictionary[Vector2i, bool], ground: bool = true) -> void:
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
	for chunk: Vector2i in stale:
		_pieces.erase(chunk)
		free_chunk(chunk)
	if ground:
		ground_of(_catalogue, band)

static func ground_of(catalogue: MapCatalogue, made: ForestBand) -> void:
	if catalogue == null or made == null or not catalogue.layout.has_land():
		return
	var settled := LayoutLand.settled_land(catalogue.layout)
	if settled != null:
		settled.set_forest(made.cells, made.specs)

static func chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(cell.x / float(CHUNK)), floori(cell.y / float(CHUNK)))

func chunk_origin(chunk: Vector2i) -> Vector3:
	return Vector3((chunk.x * CHUNK - _origin.x) * Grid.SIZE, -_origin.z * Grid.LEVEL_HEIGHT, -(chunk.y * CHUNK - _origin.y) * Grid.SIZE)

func player_cell(window: MapWindow) -> Vector2:
	if not window.catalogue.rooms.has(window.current):
		return Vector2(_origin.x, _origin.y)
	var here: Vector3 = window.center(window.current)
	return Vector2(here.x / Grid.SIZE + _origin.x, -here.z / Grid.SIZE + _origin.y)

func build_near(window: MapWindow, most: int) -> void:
	var wanted: Dictionary = detail_now()
	var reach_cells: float = float(wanted["reach"]) / Grid.SIZE
	var here: Vector2 = player_cell(window)
	var half: float = CHUNK * 0.5
	for chunk: Vector2i in chunks.keys():
		var middle := Vector2(chunk.x * CHUNK + half - 0.5, chunk.y * CHUNK + half - 0.5)
		if middle.distance_to(here) > reach_cells + half * 1.5 + KEEP_MARGIN / Grid.SIZE:
			free_chunk(chunk)
	var missing: Array = []
	for chunk: Vector2i in _by_chunk:
		if chunks.has(chunk):
			continue
		var middle := Vector2(chunk.x * CHUNK + half - 0.5, chunk.y * CHUNK + half - 0.5)
		var far: float = middle.distance_to(here)
		if far <= reach_cells + half * 1.5:
			missing.append([far, chunk])
	if not missing.is_empty():
		missing.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for k: int in range(mini(most, missing.size())):
			build_chunk(window, missing[k][1], wanted)
		build_count += 1
	var cell := Vector2i(roundi(here.x), roundi(here.y))
	if cell != _player or not missing.is_empty():
		_player = cell
		lay_shadows(SHADOW_CELLS if _shadows == "near" else 0)

func build_all(window: MapWindow) -> void:
	refresh(window)
	if band == null:
		return
	build_near(window, 1 << 20)
	cover_beyond(window)

func free_chunk(chunk: Vector2i) -> void:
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
	capped.erase(chunk)
	remove_child(node)
	node.queue_free()

func clear_chunks() -> void:
	for chunk: Vector2i in chunks.keys():
		free_chunk(chunk)
	_totals.clear()
	_extras.clear()
	for layer: MultiMeshInstance3D in shadow_layers.values():
		layer.multimesh.instance_count = 0
		layer.visible = false

func pieces_of(chunk: Vector2i, wanted: Dictionary) -> Array:
	var found: Array = []
	var layout: MapLayout = _catalogue.layout
	var settled := LayoutLand.settled_land(layout) if layout.has_land() else null
	var land: Callable = Callable()
	var classes: Callable = Callable()
	if settled != null and settled.surface.loaded:
		var kinds: Image = settled.surface.classes
		land = func(p: Vector2) -> float: return layout.ground.at(p.x * Grid.SIZE, -p.y * Grid.SIZE)
		if kinds != null:
			classes = func(p: Vector2) -> Color: return sample(kinds, settled.surface, p, false)
	var dial: Dictionary = DistanceDial.numbers(_catalogue)
	var density: Dictionary = ForestStand.numbers()
	var corner := Vector3(chunk.x * CHUNK, 0.0, chunk.y * CHUNK)
	var cells: Array = _by_chunk.get(chunk, [])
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
		var spec: Dictionary = band.specs.get(region, {})
		var canopy: bool = bool(spec.get("canopy", false))
		var tier: Dictionary = wanted.duplicate()
		tier["trees"] = FillerRanks.trees_of(density, region, seed_name(entry[3]))
		var own: Array = ForestBand.cell_pieces(cell, entry, spec, tier, land, classes)
		var foot_of: Callable = func(kind: String, tall: float) -> float: return PiecePlacer.footprint(kind, rise_of(kind, tall))
		var pieces: Array = own + FillerRanks.extras(cell, own, dial, classes, land, foot_of, _detail_word())
		for n: int in range(pieces.size()):
			var piece: Array = pieces[n]
			var kind: String = NatureKit.trial_swap(_looks, str(piece[0]), cell.x * 7919 + cell.y * 104729 + n)
			var at: Vector3 = piece[1]
			var local := Vector3((at.x - corner.x) * Grid.SIZE, at.y, -(at.z - corner.z) * Grid.SIZE)
			var rise: float = rise_of(kind, float(piece[2]))
			var spread: float = rise / (TerrainDressing.DEEP_STRETCH if canopy and not is_dead(kind) else 1.0)
			var basis := Basis(Vector3.UP, float(piece[3])).scaled(Vector3(spread, rise, spread))
			var start: float = float(piece[5]) if piece.size() > 5 else 0.0
			var custom: Color = PiecePlacer.tree_custom(dial, start, DistanceDial.BEYOND if beyond else 0.0)
			if beyond and custom.g < 0.5:
				continue
			found.append([region + "|" + kind, Transform3D(basis, local), cell, custom])
	return found

static func rise_of(kind: String, tall: float) -> float:
	return tall if is_dead(kind) else tall / maxf(NatureKit.height_of(kind), 0.001)

static func is_dead(kind: String) -> bool:
	return kind == "tree_dead"

func seed_name(seed: Vector2i) -> String:
	var ids: Array = band.seed_ids(seed)
	return str((_catalogue.rooms.get(str(ids[0]), {}) as Dictionary).get("name", "")) if not ids.is_empty() else ""

static func sample(image: Image, land: Object, p: Vector2, smooth: bool) -> Color:
	var per: float = float(image.get_width()) / maxf(float(land.get("width")), 1.0)
	var u: float = (p.x - float(land.get("west")) + 0.5) * per - 0.5
	var v: float = (float(land.get("north")) - p.y + 0.5) * per - 0.5
	var w: int = image.get_width()
	var h: int = image.get_height()
	if not smooth:
		return image.get_pixel(clampi(roundi(u), 0, w - 1), clampi(roundi(v), 0, h - 1))
	var i: int = clampi(floori(u), 0, w - 2)
	var j: int = clampi(floori(v), 0, h - 2)
	var fu: float = clampf(u - i, 0.0, 1.0)
	var fv: float = clampf(v - j, 0.0, 1.0)
	var top: Color = image.get_pixel(i, j).lerp(image.get_pixel(i + 1, j), fu)
	var bottom: Color = image.get_pixel(i, j + 1).lerp(image.get_pixel(i + 1, j + 1), fu)
	return top.lerp(bottom, fv)

func build_chunk(_window: MapWindow, chunk: Vector2i, wanted: Dictionary) -> void:
	if not _pieces.has(chunk):
		_pieces[chunk] = pieces_of(chunk, wanted)
	var dial: Dictionary = DistanceDial.numbers(_catalogue)
	var extra_cap: int = DistanceDial.filler_extra(dial, _detail_word())
	var own_of: Dictionary[String, Array] = {}
	var extra_of: Dictionary[String, Array] = {}
	var left_out: int = 0
	for piece: Array in _pieces[chunk]:
		var key: String = piece[0]
		var custom: Color = piece[3]
		var into: Dictionary[String, Array] = extra_of if custom.r > 0.0 or custom.a < 0.0 else own_of
		if not into.has(key):
			into[key] = []
		into[key].append(piece)
	var node := Node3D.new()
	node.name = "Chunk_%d_%d" % [chunk.x, chunk.y]
	node.position = chunk_origin(chunk)
	for key: String in own_of.keys() + extra_of.keys().filter(func(k: String) -> bool: return not own_of.has(k)):
		var on: bool = DistanceDial.on(dial) and DialRanks.palette_drawn(mesh_for(key), null)
		var room_left: int = maxi(0, int(wanted["cap"]) - int(_totals.get(key, 0)))
		var own: Array = own_of.get(key, [])
		var kept: Array = own.slice(0, mini(own.size(), room_left))
		left_out += own.size() - kept.size()
		var extra: Array = extra_of.get(key, []) if on else []
		extra.sort_custom(func(a: Array, b: Array) -> bool: return (a[3] as Color).r < (b[3] as Color).r)
		var extra_room: int = extra.size() if extra_cap < 0 else maxi(0, extra_cap - int(_extras.get(key, 0)))
		left_out += extra.size() - mini(extra.size(), extra_room)
		var extras: Array = extra.slice(0, mini(extra.size(), extra_room))
		var band_extras: Array = extras.filter(func(p: Array) -> bool: return (p[3] as Color).a >= 0.0)
		var beyond: Array = extras.filter(func(p: Array) -> bool: return (p[3] as Color).a < 0.0)
		add_layer(node, key, kept + band_extras, kept.size(), on, false)
		add_layer(node, key, beyond, 0, on, true)
		_totals[key] = int(_totals.get(key, 0)) + kept.size()
		_extras[key] = int(_extras.get(key, 0)) + extras.size()
	add_child(node)
	chunks[chunk] = node
	if left_out > 0:
		capped[chunk] = left_out
	chunk_builds += 1

const LAYER_CELL: float = 32.0

func add_layer(node: Node3D, key: String, pieces: Array, base: int, on: bool, beyond: bool) -> void:
	if pieces.is_empty():
		return
	var cells: Dictionary[Vector2i, Array] = FarLevels.cells_of(pieces.map(func(piece: Array) -> Vector3: return (piece[1] as Transform3D).origin), LAYER_CELL)
	for cell: Vector2i in cells:
		var chosen: Array = cells[cell]
		var layer := make_layer(key, on)
		layer.multimesh.instance_count = chosen.size()
		var own: int = 0
		var poses: Array = []
		for n: int in range(chosen.size()):
			var k: int = chosen[n]
			layer.multimesh.set_instance_transform(n, pieces[k][1])
			poses.append(pieces[k][1])
			if k < base:
				own += 1
			if on:
				layer.multimesh.set_instance_custom_data(n, pieces[k][3])
				layer.multimesh.set_instance_color(n, Color.WHITE)
		layer.set_meta(DialRanks.BASE, own)
		layer.lod_bias = FarLevels.bias_of(poses)
		BatchPoses.keep(layer, poses)
		if beyond:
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

func make_layer(key: String, dial: bool = false) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = dial
	multi.use_colors = dial
	multi.mesh = mesh_for(key)
	var layer := MultiMeshInstance3D.new()
	layer.name = "Filler_" + key.get_slice("|", 1)
	layer.multimesh = multi
	if _shadows != "all":
		DrawReach.none(layer)
	elif NatureKit.is_tree(key.get_slice("|", 1)):
		DrawReach.tree(layer, "all")
	else:
		DrawReach.cast(layer)
	layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	layer.set_meta("key", key)
	layer.set_meta("decorative", true)
	return layer

func mesh_for(key: String) -> Mesh:
	if _meshes.has(key):
		return _meshes[key]
	var region: String = key.get_slice("|", 0)
	var kind: String = key.get_slice("|", 1)
	var source: Mesh = TerrainDressing.mesh_for(kind)
	var patch: Dictionary = (_overlay.regions() as Dictionary).get(region, {})
	var colours: Array = Palette.for_room(patch)
	var canopy: bool = bool((band.specs.get(region, {}) as Dictionary).get("canopy", false))
	var copy: Mesh = GpuReadback.copy(source)
	for surface: int in range(copy.get_surface_count()):
		var own := source.surface_get_material(surface) as StandardMaterial3D
		if own == null:
			continue
		var shaded: ShaderMaterial = Palette.shade(own, colours[0], float(colours[1]))
		if canopy and not is_dead(kind):
			copy.surface_set_material(surface, Palette.crowned(Palette.canopy(shaded), source, surface))
		else:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(shaded), source, surface) if kind == "crown" or NatureKit.is_tree(kind) else shaded)
	_meshes[key] = copy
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
		var layer: MultiMeshInstance3D = shadow_layers.get(key)
		if layer == null:
			layer = make_layer(key, DistanceDial.on(_dial) and DialRanks.palette_drawn(mesh_for(key), null))
			layer.name = "Shadows_" + key.get_slice("|", 1)
			DrawReach.shadow_only(layer)
			add_child(layer)
			shadow_layers[key] = layer
		var poses: Array = by_key[key]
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
