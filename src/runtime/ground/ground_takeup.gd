class_name GroundTakeup
extends RefCounted

# The land's base of level 0 as it is kept on the main thread, the jobs that make it and their take-up: moved out of
# WorldTerrain as they were (docs/current/architecture.md, "Split files"), which makes one of these (WorldTerrain.takeup) and
# keeps forwarders for what other files and the tests call or read.
#
# - The base kept (GroundRaster.Base) and what stands round it: what it was worked out for (base_key()), the layout it
#   stands for, the rooms' ranks and the columns of their tiles a room is painted from, the footprints it may hold, the
#   index of the level's rooms by cell, and what of it the land has not been handed yet (the mask's chain of mipmaps,
#   which of the cells' textures go whole).
# - The jobs, on a JobQueue, in the ground's lane (GroundJobs): the base worked out whole on a worker (request_base(),
#   taken up by take_built() and take_base()), the mask's mipmaps (request_mipmaps(), take_mipmaps()) and the index
#   (request_index(), take_index()).
#
# Data only (rule 1: the ground layer names no view and no Node of the world): the catalogue, the layout, the
# DiscoveryPolicy, the surface's box, the tables, and the distant map's record of level 0 as the Dictionary it is. What
# it needs of the world its owner gives it as Callables: the mask's chain into its image and the mask bound
# (adopt_chain, bind_mask: the textures), a worker's base come (hold_base), the footprints standing on the level
# (spaces_index, foot_of: they read LocalSpaceRoot), and, per call, the rooms' ranks (MapHorizon.room_ranks()).
#
# What stays in WorldTerrain of the take-up, because it reads the window and the distant map (MapWindow, MapHorizon)
# or the node itself: keep_base(), build_mask_base() and level_rows(), hold_base(), ask_later(), drop_built(),
# seek_base(), and update_mask(), which calls them.
#
# Main thread only, but for the works handed to the queue, which are GroundRaster's statics on their snapshots.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const MASK_TEXELS: int = GroundRaster.MASK_TEXELS

## The surface whose box the base is worked out over (WorldTerrain.surface, which hands it on when it is set).
var surface: WorldSurfaceScript
## The land's counters (WorldTerrain.stats, the owner's own Dictionary, which count() adds to).
var stats: Dictionary = {}
## The roads' offsets (WorldTerrain.ways): the load's input a worker's base is given, the cache a base taken up adds
## to, and the answer to a base painting a road on this thread (answer_offsets()).
var ways: SecretWays
## The owner's, as Callables (see the header). adopt_chain(chain, width, height) and bind_mask(): the mask's chain of
## mipmaps into its image and to the land, and the mask the land reads chosen again. hold_base(result): the take-up of
## the base's job. spaces_index(catalogue) and foot_of(catalogue, space, cells, drawn): the footprints standing on
## level 0, and what one of them cuts and paints.
var adopt_chain: Callable = Callable()
var bind_mask: Callable = Callable()
var hold_base: Callable = Callable()
var spaces_index: Callable = Callable()
var foot_of: Callable = Callable()

## Adds to one of the land's counters (WorldTerrain.count()).
func count(key: String, by: int = 1) -> void:
	stats[key] = TypedRead.int_val(stats.get(key, 0)) + by

## The base of level 0 (GroundRaster.Base; docs/current/world-streaming.md, "Level 0 residency"): the mask's texels the rooms and
## the footprints give with their bookkeeping, the grounds, roads and offsets the land draws the rooms by, who painted
## each cell, the rooms and spaces it holds, and what changed in it since it was handed to the land. Worked out whole
## by GroundRaster.build() -- on a worker (request_base()) or here (build_mask_base()) -- and kept up to date by
## GroundRaster's functions (add_discoveries(), rooms_changed()). The rooms seen from the character's eyes are never
## laid into it, but handed to the land apart (update_sight()). What it was worked out for, and the discoveries it
## holds (DiscoveryPolicy).
var base := GroundRaster.Base.new()
var _mask_base_key: String = ""
var _mask_revision: int = -1

## Texels of the box the mask marks (MASK_TEXELS to a cell each way), and the same in whole cells, rounded
## down: for rooms of whole cells the number of cells.
var mask_texels: int = 0
var mask_cells: int = 0

## The base's map_revision is _mask_revision; its configured_at (DiscoveryPolicy) when last brought up to date.
var _base_configured_at: int = -1
## The rooms of level 0 by their place in the distant map's batch (MapHorizon's `indices`), and their tiles' colours,
## roads, kinds and roads through secret doors (empty where the batch was not there).
var _ground_ids: Dictionary = {}
var _base_colours := PackedColorArray()
var _base_roads := PackedColorArray()
var _base_kinds := PackedByteArray()
var _base_secret: Dictionary = {}
## The footprints the base may hold (index_spaces()), and the spaces to look at again when a room is discovered.
var _space_claims: Dictionary[StringName, Array] = {}
var _space_watch: Dictionary = {}

## The ground's jobs: the mask's mipmaps (owner GROUND_JOBS), the base worked out whole (GROUND_BASE) and the index of
## the level's rooms by cell (GROUND_INDEX). A base worked out afresh bumps the mipmaps' stamp, and a job made for
## the base before is dropped.
var jobs := JobQueue.new()
const GROUND_JOBS: StringName = &"ground"
## The lane the ground's jobs run in, one at a time with the distant map's batch, and their code's first run on this
## thread (GroundJobs, godot#124010): the distant map's own once there is one (configure()).
var ground_jobs := GroundJobs.new()
## More tiles changed than this and the job works the whole chain out (natively, Image.generate_mipmaps()): a tile done by
## hand is about 340 texels of GDScript on the worker.
const MIP_TILES_MOST: int = 16

## The mask's chain of mipmaps as the land has it (Image.generate_mipmaps()' layout; level 0 is the base's bytes),
## which the next job over tiles works from and which is never written in place.
var _mask_chain := PackedByteArray()
## Whether the mask's image holds the chain of the base as it stands but for the tiles in base.tiles.
var _mask_ready: bool = false
## Whether the next job works the whole chain out: the base was worked out afresh.
var _mask_whole: bool = false

## Whether the grounds', roads' and offsets' textures are to go to the land whole (GroundRaster.GROUNDS, ROADS,
## OFFSETS), after a base worked out afresh or another map: the cells changed since are the base's to note
## (base.dirty). Whoever hands them over clears them (GroundTextures.hand_over()).
var _whole: Array[bool] = [false, false, false]
## The main thread's work on the mask this frame (WorldTerrain.update_mask() but for a base worked out whole, and
## take_mipmaps()), for stats["mask_frame_most_us"], the most any frame took.
var _frame_work_us: int = 0

## Asks a worker for the mask's chain of mipmaps where the base changed since the last (the tiles), or whole, unless a
## job is at it: its take_up asks again for what changed meanwhile.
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
	_mask_whole = false
	count("mip_jobs")
	if whole:
		count("mip_whole_jobs")
	# What the job owns: a copy of the base (copied when the main thread next writes it, if the job still holds it) and
	# the chain the land has, which the main thread never writes in place (take_mipmaps() puts another in its stead).
	var work: Callable = GroundRaster.mipmap_work.bind(base.mask.duplicate(),
		PackedByteArray() if whole else _mask_chain, width, height, tiles)
	jobs.run(GROUND_JOBS, jobs.stamp(GROUND_JOBS), ground_jobs.guarded(work), take_mipmaps)

## On the main thread (jobs.poll()): the chain a worker made (GroundRaster.mipmap_work()) into the mask's image, kept, and handed to the
## land; and the next job asked for, if the base changed meanwhile.
func take_mipmaps(result: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	var width: int = result["width"]
	var height: int = result["height"]
	if surface == null or width != surface.width * MASK_TEXELS or height != surface.height * MASK_TEXELS:
		return
	adopt_chain.call(result["chain"], width, height)
	count("mip_us", TypedRead.int_of(result, "us"))
	bind_mask.call()
	request_mipmaps()
	var spent: int = Time.get_ticks_usec() - started
	count("takeup_us", spent)
	_frame_work_us += spent

## What the base was worked out for (build_mask_base()): the map, its layout and the layout's version, the ground floor's
## rooms as the distant map made them (MapHorizon.ground_version, which a batch made again with the same rooms keeps), and
## whether Discovery mode is on. It was keyed on the ground floor's batch itself, and on when Discovery mode was last
## set, so every batch made again -- the same rooms -- and every mode switched or profile read worked it all out again.
func base_key(catalogue: MapCatalogue, record: Dictionary) -> String:
	return base_key_for(catalogue, catalogue.layout, record)

## base_key() for a layout of the catalogue: the one the base stands for (_base_layout), after the catalogue took a new
## one (adopt_layout()).
static func base_key_for(catalogue: MapCatalogue, layout: MapLayout, record: Dictionary) -> String:
	return "%d|%d|%d|%s|%s|%s" % [catalogue.get_instance_id(), layout.get_instance_id(), layout.version,
		record.get("ground_version", "none") if record.has("kinds") else "none", catalogue.discovery.enabled, layout.paths_drawn]

# --- The base worked out on a worker (docs/current/world-streaming.md, "Level 0 residency") --------------------------------------
# The load's ground stage hands the distant map the rooms of level 0 as a table (GroundModel.GroundTable), and the
# distant map makes its batch from it on a worker (MapHorizon.start_batch()). The base is worked out from the same
# table on another (GroundRaster.build()), started with it (seek_base()): the rooms' rectangles, colours, kinds and
# roads are the table's, the roads' offsets the load's (take_ground()), what is discovered a copy taken here, and the
# footprints gathered here after commit(), which stands them (base_input()). The distant map holds its level back
# until both are there (base_pending(), MapHorizon.ground_wait), so the land comes with its rooms, and keep_base()
# takes the worker's result up (take_built(), take_base()) where it still stands for the record, the layout and the
# policy; what was discovered meanwhile goes in a discovery at a time (add_discoveries()). Anything else -- no table, no
# offsets for the layout, a result that no longer stands -- is worked out here by the same pass (build_mask_base()),
# from the layout's and the record's own rows, which the worker's bytes are held to (tests/ground_build_smoke.gd).

const GROUND_BASE: StringName = &"ground_base"
## What the base being worked out on a worker is made from, null where none is.
var _base_asked: GroundRaster.BaseInput = null
## A worker's base come and not taken up yet (GroundRaster.build()'s result), {} for none.
var _built: Dictionary = {}
## The table the base kept was worked out from on a worker, null where it was worked out here; and the mode it was
## worked out for.
var _base_table: GroundModel.GroundTable = null
var _base_enabled: bool = false

## Asks a worker for the base of level 0 from `table` (GroundRaster.build()). Whether it was asked: not without a
## land, a table of the catalogue's layout or the load's offsets for that layout (they would all be worked out at the
## take-up), nor where the base kept, or one being made or held, is that table's already.
func request_base(table: GroundModel.GroundTable) -> bool:
	if table == null or surface == null or not surface.loaded or table.catalogue == null:
		return false
	var catalogue: MapCatalogue = table.catalogue
	if not is_same(catalogue.layout, table.layout) or ways._ground == null or not is_same(ways._ground.catalogue, catalogue) \
			or not is_same(ways._ground.layout, catalogue.layout) or ways._ground_key != SecretWays.offsets_key_for(catalogue, catalogue.layout):
		return false
	var policy: DiscoveryPolicy = catalogue.discovery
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

## What a base is worked out from (GroundRaster.BaseInput), gathered here: the table, the surface's box, what is
## discovered, the roads' offsets, and the footprints on level 0 as the layout stands them (spaces_index(), each as
## foot_of() reads it, with whether it is drawn). For a worker (`worker`): a copy of what is discovered, the load's
## offsets, the mask's mipmaps asked for. For a base worked out at once on this thread (build_mask_base()): the
## policy's own knowledge, this thread's answer for a road's offsets (answer_offsets()), and no mipmaps, which a
## worker makes after (request_mipmaps()).
func base_input(catalogue: MapCatalogue, table: GroundModel.GroundTable, worker: bool = true) -> GroundRaster.BaseInput:
	var started: int = Time.get_ticks_usec()
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = catalogue.discovery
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
	# The trodden paths over the free cells, where the layout draws them (MapLayout.paths_drawn; docs/current/ground-and-ways.md, "Trodden paths").
	input.paths_on = layout.paths_drawn
	if layout.paths_drawn:
		input.paths = GroundModel.path_rows(catalogue, layout)
	input.catalogue_id = catalogue.get_instance_id()
	input.layout_id = layout.get_instance_id()
	input.layout_version = layout.version
	var found: Array = spaces_index.call(catalogue)
	input.claims = found[0]
	input.watch = found[1]
	for space: StringName in input.claims:
		var foot: Dictionary = foot_of.call(catalogue, space, input.claims[space], not policy.enabled or policy.space_drawn(catalogue, space))
		# Its cells' roads, from the level's own table (GroundEdges.foot_roads()).
		var foot_cells: Array = foot["cells"]
		foot["roads"] = GroundEdges.foot_roads(layout, foot_cells, GroundEdges.table_roads(table, input.enabled, input.visited))
		input.feet.append(foot)
	if worker:
		stats["base_input_ms"] = (Time.get_ticks_usec() - started) / 1000.0
	return input

## Whether the base asked of a worker for `table` is still being made: what the distant map waits for before it
## keeps a level 0 made from that table (MapHorizon.ground_wait). The queue is looked at here too, so that the wait
## ends whoever's frame comes first; a job dropped or come to nothing is not waited for.
func base_pending(table: GroundModel.GroundTable) -> bool:
	if _base_asked == null or not is_same(_base_asked.table, table):
		return false
	jobs.poll(1)
	return _base_asked != null and jobs.busy(GROUND_BASE)

## Takes up the base a worker made for the ground floor kept (request_base()), where it stands for it: the record
## made from the same table and not taken up a room at a time since, the map and the layout as they were, the mode
## and the profile's knowledge as they were read (discoveries since are taken in by keep_base()), the surface's box.
## One still being made for this ground floor is waited for, which is quicker than working it out here. Whether a
## base was taken up. `record` is the distant map's record of level 0 (MapHorizon.kept_level(0)), `ranks` gives the
## rooms' ranks when a base is taken up (MapHorizon.room_ranks(), bound to the catalogue): the owner's, which reads
## the window.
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
	var policy: DiscoveryPolicy = catalogue.discovery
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

## A base worked out whole (GroundRaster.build()'s result) made the base kept: the base itself taken as it is, what
## stands round it set -- what it is for, the layout, the ranks, the record's columns the rooms are painted from, the
## footprints it may hold --, a job for the base before dropped, its textures to go to the land whole, and the index
## of the rooms by cell asked for. A worker's (`worker`, take_built()) comes with the table it was made from, the
## rooms it noted as following a secret door, the roads' offsets of the rooms the load's input did not know, which are
## worked out here, and the mask's chain, which goes to the land at once; one worked out here (build_mask_base()) has
## its mipmaps asked of a worker (request_mipmaps()).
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
	# From here on what changes in it is noted, for the land to be handed that alone.
	base.tracking = true
	_space_claims = input.claims
	_space_watch = input.watch
	_base_layout = layout
	_foot_rects = []
	forget_index()
	# The rooms rank by their place in the map (MapHorizon.room_ranks()), which a room taken up on its own keeps.
	_ranks = ranks.call()
	# The rooms' colours, kinds and roads are those their tiles have in the distant map's batch of level 0 (MapHorizon
	# .make_rooms()); without it the rooms cut their holes and nothing of them is painted.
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
		# The rooms whose offsets follow what is found of a secret door, as offsets_of() notes them when it paints one.
		var key: String = SecretWays.offsets_key_for(catalogue, layout)
		if key != ways._offsets_key:
			ways._offsets_key = key
			ways._offsets_known = {}
			ways._sensitive = {}
		var sensitive: Dictionary[String, PackedStringArray] = base.sensitive
		for id: String in sensitive:
			if not ways._sensitive.has(id):
				ways._sensitive[id] = sensitive[id]
		sensitive.clear()
		# The rooms the load's offsets did not know (taken up a room at a time since): worked out here, where they
		# still rank first in their cell.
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
		# From here on a road's offsets are asked of this thread, as in a base worked out here.
		base.asked = answer_offsets
		# The mask's chain, worked out with it: to the land whole.
		_mask_whole = false
		adopt_chain.call(result["chain"], surface.width * MASK_TEXELS, surface.height * MASK_TEXELS)
	else:
		# Worked out here: no table's rows stand behind it (seek_base()), and its mipmaps are a worker's to make.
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
	# Which rooms stand in which cells, for a layout taken up a room at a time (adopt_layout()): on a worker.
	request_index()

## The map whose base is being painted on this thread, for answer_offsets(): set by whoever has GroundRaster paint a
## road (build_mask_base(), take_base(), paint_ground_room()).
var _asking: MapCatalogue = null

## This thread's answer to the base painting the offsets of room `id`'s roads at `cell`, `widths` wide
## (GroundRaster.Base.asked): counted (paint_offsets_calls), and offsets_of()'s.
func answer_offsets(id: String, cell: Vector2i, widths: Color) -> PackedByteArray:
	count("paint_offsets_calls")
	return ways.offsets_of(_asking, id, cell, widths)

# --- The index of the level's rooms by cell (docs/current/world-streaming.md, "Level 0 residency") ------------------------------------

## The layout the base stands for: the one it was worked out over (take_base()) or last taken up to (rooms_changed()).
var _base_layout: MapLayout
## The rooms' ranks (MapHorizon.room_ranks()): with how many rooms the map has (base.rank_count), a room painted apart
## ranks over every room of one whole cell, a footprint over them all (GroundRaster.Base.foot_priority()).
var _ranks: Dictionary[String, int] = {}
## The rooms of level 0 in each cell of the world, whether drawn or not (the cells their rectangle takes more than a
## hair of, GroundRaster.index_cells()), and each one's rectangle, as the base has them: what rooms_changed() paints
## and marks a cell again from. Made on a worker once the base is worked out (request_index()), or at once where a
## layout is taken up before it came.
var _cell_rooms: Dictionary[Vector2i, Array] = {}
var _room_rects: Dictionary[String, Rect2] = {}
var _index_ready: bool = false
const GROUND_INDEX: StringName = &"ground_index"
## The footprints the base marks, each [its rectangle, whether it meets the land along its line], as add_ground_space()
## marks them; worked out when first asked for after the footprints drawn changed.
var _foot_rects: Array = []

## Forgets which rooms stand where, and drops a job making it.
func forget_index() -> void:
	var none: Dictionary[Vector2i, Array] = {}
	_cell_rooms = none
	var no_rects: Dictionary[String, Rect2] = {}
	_room_rects = no_rects
	_index_ready = false
	jobs.bump(GROUND_INDEX)

## Asks a worker for the index of the rooms of level 0 by cell (GroundRaster.index_work()), over the layout the base
## stands for.
func request_index() -> void:
	if _base_layout == null or _ground_ids.is_empty():
		return
	var work: Callable = GroundRaster.index_work.bind(_base_layout, PackedStringArray(_ground_ids.keys()))
	jobs.run(GROUND_INDEX, jobs.stamp(GROUND_INDEX), ground_jobs.guarded(work), take_index)

## On the main thread: the index a worker made, kept.
func take_index(result: Dictionary) -> void:
	_cell_rooms = result["cells"]
	_room_rects = result["rects"]
	_index_ready = true
	count("index_us", TypedRead.int_of(result, "us"))

## The index made now, on the main thread, where the worker's has not come: from the layout the base stands for.
func ensure_index() -> void:
	if _index_ready:
		return
	jobs.bump(GROUND_INDEX)
	take_index(GroundRaster.index_work(_base_layout, PackedStringArray(_ground_ids.keys())))
	count("index_now")
