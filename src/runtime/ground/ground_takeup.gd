class_name GroundTakeup
extends RefCounted


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const MASK_TEXELS: int = GroundRaster.MASK_TEXELS

var surface: WorldSurfaceScript
var stats: Dictionary = {}
var ways: SecretWays
var adopt_chain: Callable = Callable()
var bind_mask: Callable = Callable()
var mask_changed: Callable = Callable()
var hold_base: Callable = Callable()
var spaces_index: Callable = Callable()
var foot_of: Callable = Callable()

func count(key: String, by: int = 1) -> void:
	stats[key] = TypedRead.int_val(stats.get(key, 0)) + by

var base := GroundRaster.Base.new()
var _mask_base_key: String = ""
var _mask_revision: int = -1

var mask_texels: int = 0
var mask_cells: int = 0

var _base_configured_at: int = -1
var _ground_ids: Dictionary = {}
var _base_colours := PackedColorArray()
var _base_roads := PackedColorArray()
var _base_kinds := PackedByteArray()
var _base_secret: Dictionary = {}
var _space_claims: Dictionary[StringName, Array] = {}
var _space_watch: Dictionary = {}

var jobs := JobQueue.new()
const GROUND_JOBS: StringName = &"ground"
var ground_jobs := GroundJobs.new()
const MIP_TILES_MOST: int = 16

var _mask_chain := PackedByteArray()
var _mask_ready: bool = false
var _mask_whole: bool = false
var _mip_whole: bool = false
var _mip_cells := Rect2()

var _whole: Array[bool] = [false, false, false]
var _frame_work_us: int = 0

func whole_pending() -> bool:
	return _whole.has(true)

func request_mipmaps() -> void:
	var width: int = surface.width * MASK_TEXELS
	var height: int = surface.height * MASK_TEXELS
	if base.mask.size() != width * height or jobs.busy(GROUND_JOBS):
		return
	var changed: Dictionary[Vector2i, bool] = base.tiles
	if not _mask_whole and changed.is_empty():
		return
	var whole: bool = _mask_whole or not _mask_ready or changed.size() > MIP_TILES_MOST
	var tiles: Array[Vector2i] = []
	if not whole:
		tiles.assign(changed.keys())
	changed.clear()
	_mip_whole = _mask_whole or not _mask_ready
	_mip_cells = base.touched
	base.touched = Rect2()
	_mask_whole = false
	count("mip_jobs")
	if whole:
		count("mip_whole_jobs")
	var work: Callable = GroundRaster.mipmap_work.bind(base.mask.duplicate(),
		PackedByteArray() if whole else _mask_chain, width, height, tiles)
	jobs.run(GROUND_JOBS, jobs.stamp(GROUND_JOBS), ground_jobs.guarded(work), take_mipmaps)

func take_mipmaps(result: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	var width: int = result["width"]
	var height: int = result["height"]
	if surface == null or width != surface.width * MASK_TEXELS or height != surface.height * MASK_TEXELS:
		return
	adopt_chain.call(result["chain"], width, height)
	count("mip_us", TypedRead.int_of(result, "us"))
	bind_mask.call()
	if mask_changed.is_valid():
		mask_changed.call(_mip_whole, _mip_cells)
	request_mipmaps()
	var spent: int = Time.get_ticks_usec() - started
	count("takeup_us", spent)
	_frame_work_us += spent

func base_key(catalogue: MapCatalogue, record: Dictionary) -> String:
	return base_key_for(catalogue, catalogue.layout, record)

static func base_key_for(catalogue: MapCatalogue, layout: MapLayout, record: Dictionary) -> String:
	return "%d|%d|%d|%s|%s|%s" % [catalogue.get_instance_id(), layout.get_instance_id(), layout.version,
		record.get("ground_version", "none") if record.has("kinds") else "none", DiscoveryPolicy.of(catalogue).enabled, layout.paths_drawn]


const GROUND_BASE: StringName = &"ground_base"
var _base_asked: GroundRaster.BaseInput = null
var _built: Dictionary = {}
var _base_table: GroundTable = null
var _base_enabled: bool = false

func request_base(table: GroundTable) -> bool:
	if table == null or surface == null or not surface.loaded or table.catalogue == null:
		return false
	var catalogue: MapCatalogue = table.catalogue
	if not is_same(catalogue.layout, table.layout) or ways._ground == null or not is_same(ways._ground.catalogue, catalogue) \
			or not is_same(ways._ground.layout, catalogue.layout) or ways._ground_key != SecretWays.offsets_key_for(catalogue, catalogue.layout):
		return false
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if is_same(_base_table, table) and _base_enabled == policy.enabled and not _mask_base_key.is_empty():
		return false
	if _base_asked != null and is_same(_base_asked.table, table) and _base_asked.configured_at == policy.configured_at \
			and jobs.busy(GROUND_BASE):
		return false
	var input: GroundRaster.BaseInput = base_input(catalogue, table)
	_base_asked = input
	_built = {}
	jobs.run(GROUND_BASE, jobs.bump(GROUND_BASE), ground_jobs.guarded(GroundRaster.build.bind(input)), hold_base)
	count("base_jobs")
	return true

func base_input(catalogue: MapCatalogue, table: GroundTable, worker: bool = true) -> GroundRaster.BaseInput:
	var started: int = Time.get_ticks_usec()
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var input := GroundRaster.BaseInput.new()
	input.table = table
	input.west = surface.west
	input.north = surface.north
	input.width = surface.width
	input.height = surface.height
	input.enabled = policy.enabled
	if worker:
		if policy.enabled:
			input.visited = policy.visited.duplicate()
		input.secrets = policy.secrets.duplicate(true)
		input.ground = ways._ground
	else:
		input.visited = policy.visited
		input.secrets = policy.secrets
		input.asked = answer_offsets
		input.mipmaps = false
	input.revision = policy.map_revision
	input.configured_at = policy.configured_at
	input.paths_on = layout.paths_drawn
	if layout.paths_drawn:
		input.paths = GroundPath.rows(layout.room_rows)
	input.catalogue_id = catalogue.get_instance_id()
	input.layout_id = layout.get_instance_id()
	input.layout_version = layout.version
	var found: Array = spaces_index.call(catalogue)
	input.claims = found[0]
	input.watch = found[1]
	for space: StringName in input.claims:
		var foot: Dictionary = foot_of.call(catalogue, space, input.claims[space], not policy.enabled or policy.space_drawn(catalogue, space))
		var foot_cells: Array = foot["cells"]
		var beside: Array = foot["beside"]
		foot["roads"] = GroundTable.foot_roads(foot_cells, beside, GroundTable.table_roads(table, input.enabled, input.visited))
		input.feet.append(foot)
	if worker:
		stats["base_input_ms"] = (Time.get_ticks_usec() - started) / 1000.0
	return input

func base_pending(table: GroundTable) -> bool:
	if _base_asked == null or not is_same(_base_asked.table, table):
		return false
	jobs.poll(1)
	return _base_asked != null and jobs.busy(GROUND_BASE)

func take_built(catalogue: MapCatalogue, record: Dictionary, ranks: Callable, wait: bool = true) -> bool:
	if wait and _built.is_empty() and _base_asked != null and record.has("table") and is_same(record["table"], _base_asked.table) \
			and jobs.busy(GROUND_BASE):
		count("base_waits")
		jobs.drain()
		jobs.poll(1 << 30)
	if _built.is_empty():
		return false
	var result: Dictionary = _built
	_built = {}
	var input: GroundRaster.BaseInput = result["input"]
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if not record.has("kinds") or not record.has("table") or not is_same(record["table"], input.table) \
			or TypedRead.int_of(record, "table_version", -1) != TypedRead.int_of(record, "ground_version", -2) \
			or input.catalogue_id != catalogue.get_instance_id() or input.layout_id != layout.get_instance_id() \
			or input.layout_version != layout.version or input.enabled != policy.enabled \
			or input.configured_at != policy.configured_at or input.paths_on != layout.paths_drawn or input.west != surface.west or input.north != surface.north \
			or input.width != surface.width or input.height != surface.height:
		count("base_jobs_stale")
		return false
	take_base(result, catalogue, record, ranks)
	return true

func take_base(result: Dictionary, catalogue: MapCatalogue, record: Dictionary, ranks: Callable, worker: bool = true) -> void:
	var started: int = Time.get_ticks_usec()
	var input: GroundRaster.BaseInput = result["input"]
	var layout: MapLayout = catalogue.layout
	jobs.bump(GROUND_JOBS)
	_whole = [true, true, true]
	_mask_base_key = base_key(catalogue, record)
	_mask_revision = input.revision
	_base_configured_at = input.configured_at
	base = result["base"]
	base.tracking = true
	_space_claims = input.claims
	_space_watch = input.watch
	_base_layout = layout
	_foot_rects = []
	forget_index()
	_ranks = ranks.call()
	if record.has("kinds"):
		_ground_ids = record["indices"]
		_base_colours = record["colours"]
		_base_roads = record["roads"]
		_base_kinds = record["kinds"]
		_base_secret = record["secret_roads"]
	else:
		var own: Dictionary[String, int] = {}
		var ids: PackedStringArray = input.table.ids
		for index: int in range(ids.size()):
			own[ids[index]] = index
		_ground_ids = own
		_base_colours = PackedColorArray()
		_base_roads = PackedColorArray()
		_base_kinds = PackedByteArray()
		_base_secret = {}
	if worker:
		count("base_takeups")
		_base_table = input.table
		_base_enabled = input.enabled
		var key: String = SecretWays.offsets_key_for(catalogue, layout)
		if key != ways._offsets_key:
			ways._offsets_key = key
			ways._offsets_known = {}
		base.sensitive.clear()
		var left: Array = base.left
		base.left = []
		_asking = catalogue
		var offsets: PackedByteArray = base.offsets
		for entry: Array in left:
			var cell: Vector2i = entry[1]
			var at: int = (base.north - cell.y) * base.width + cell.x - base.west
			if TypedRead.int_val(base.offset_owner.get(at, 0)) == TypedRead.int_val(entry[3]):
				var entry_widths: Color = entry[2]
				var values: PackedByteArray = answer_offsets(str(entry[0]), cell, entry_widths)
				for side: int in range(4):
					offsets[at * 4 + side] = values[side]
		base.asked = answer_offsets
		_mask_whole = false
		adopt_chain.call(result["chain"], surface.width * MASK_TEXELS, surface.height * MASK_TEXELS)
	else:
		_base_table = null
		_mask_whole = true
	mask_texels = base.texels
	mask_cells = mask_texels / (MASK_TEXELS * MASK_TEXELS)
	stats["build_rooms_ms"] = TypedRead.int_of(result, "rooms_us") / 1000.0
	stats["build_spaces_ms"] = TypedRead.int_of(result, "spaces_us") / 1000.0
	if worker:
		stats["base_worker_ms"] = TypedRead.int_of(result, "us") / 1000.0
		stats["base_takeup_ms"] = (Time.get_ticks_usec() - started) / 1000.0
		count("base_worker_us", TypedRead.int_of(result, "us"))
	request_index()

var _asking: MapCatalogue = null

func answer_offsets(id: String, cell: Vector2i, widths: Color) -> PackedByteArray:
	count("paint_offsets_calls")
	return ways.offsets_of(_asking, id, cell, widths)


var _base_layout: MapLayout
var _ranks: Dictionary[String, int] = {}
var _cell_rooms: Dictionary[Vector2i, Array] = {}
var _room_rects: Dictionary[String, Rect2] = {}
var _index_ready: bool = false
const GROUND_INDEX: StringName = &"ground_index"
var _foot_rects: Array = []

func forget_index() -> void:
	var none: Dictionary[Vector2i, Array] = {}
	_cell_rooms = none
	var no_rects: Dictionary[String, Rect2] = {}
	_room_rects = no_rects
	_index_ready = false
	jobs.bump(GROUND_INDEX)

func request_index() -> void:
	if _base_layout == null or _ground_ids.is_empty():
		return
	var work: Callable = GroundRaster.index_work.bind(_base_layout, PackedStringArray(_ground_ids.keys()))
	jobs.run(GROUND_INDEX, jobs.stamp(GROUND_INDEX), ground_jobs.guarded(work), take_index)

func take_index(result: Dictionary) -> void:
	_cell_rooms = result["cells"]
	_room_rects = result["rects"]
	_index_ready = true
	count("index_us", TypedRead.int_of(result, "us"))

func ensure_index() -> void:
	if _index_ready:
		return
	jobs.bump(GROUND_INDEX)
	take_index(GroundRaster.index_work(_base_layout, PackedStringArray(_ground_ids.keys())))
	count("index_now")
