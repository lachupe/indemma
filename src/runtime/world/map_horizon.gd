class_name MapHorizon
extends MultiMeshInstance3D

# One lightweight batch covers every mapped cell on the current level of the frame the body is in.
# Near rooms replace their instances; distant cells never create walls, lights or scene trees.
#
# The frame is the world or a local space (MapLayout). The world's batches leave out every room
# that belongs to a space, and each space drawn in a frame has one tile of its own there, the size
# of its footprint and the colour of its main terrain, in a second small batch beside the rooms'.
# A space's batch is its own rooms on the level the body is on, built on first entry and kept, so
# that neither entering nor leaving a space builds the world's batch again.
const SHADER: Shader = preload("res://src/runtime/world/shaders/horizon.gdshader")
var indices: Dictionary[String, int] = {}
var transforms: Array[Transform3D] = []
var hidden_ids: Dictionary[String, bool] = {}
var level: int = 0
## The frame the batch drawn is of.
var frame: StringName = MapLayout.WORLD
## The footprint tiles of the spaces drawn in the frame, on this level: their batch, and each
## space's instances in it -- one, or one a cell for a space standing in its own cells.
var tiles := MultiMeshInstance3D.new()
var tile_indices: Dictionary[StringName, PackedInt32Array] = {}
var tile_transforms: Array[Transform3D] = []
var hidden_tiles: Dictionary[StringName, bool] = {}
## The corners of what the batch shows: with Discovery mode on only the rooms and tiles discovered
## (apply_discovery()), which is what the whole-map view frames; the whole level otherwise.
var minimum := Vector3.ZERO
var maximum := Vector3.ZERO
## The corners of the whole level, discovered or not: how far the map camera may pan and pull back,
## over the land, whatever has been found.
var full_minimum := Vector3.ZERO
var full_maximum := Vector3.ZERO
## With Discovery mode on, the rooms of the batch not discovered yet, and the tiles of the spaces whose
## way in is not known, hidden as a room drawn in detail hides its own (DiscoveryPolicy). The batch
## itself always holds the whole level, so that a room discovered costs one instance, not a rebuild.
var fogged: Dictionary[String, bool] = {}
var fogged_tiles: Dictionary[StringName, bool] = {}
## The batch drawn as it is kept (_kept), which carries its fog with it.
var _record: Dictionary = {}
## Whether a level is drawn. Setting it false, which is how the window asks for the batch to be
## made again after the overlay changed, also forgets every level kept below.
var built: bool = false:
	set(value):
		built = value
		if not value:
			forget_levels()
var material := ShaderMaterial.new()
## The map's rooms by level, in the map's own order, sorted once per map rather than on every
## change of level: a level of 200 rooms used to cost a pass over all 30,000.
var _level_rooms: Dictionary[int, PackedStringArray] = {}
var _level_rooms_of: MapCatalogue
## Every level built since the overlay last changed, by level: its batch, its lookups and its
## extent, so that going back to a level takes it up again instead of resolving every room on
## it. Level 0 has 29,713 rooms, and building it took 2.3-3.5 s on every return by the stairs.
var _kept: Dictionary[int, Dictionary] = {}
## What the kept levels were built from. Another map, overlay, origin or layout of the spaces
## starts them over.
var _kept_catalogue: MapCatalogue
var _kept_overlay: MapOverlay
var _kept_origin := Vector3i.ZERO
var _kept_version: int = -1
## The layout the kept levels were made from (or taken up to, adopt_layout()): what GroundDiff compares a new one with.
var _kept_layout: MapLayout
## What GroundDiff compares of the overlay the world's level 0 kept was made from, or last taken up to
## (GroundDiff.overlay_snapshot(), taken when its making starts and at adopt_layout()): the geometry editor edits the
## overlay in place, so the object itself no longer says what the ground was made from.
var _ground_overlay: MapOverlay
## How long the last of those snapshots took, for the perf probe and the tests.
var last_snapshot_us: int = 0
## The kept batches of the spaces' frames, by frame and level.
var _kept_spaces: Dictionary[String, Dictionary] = {}
var _level_rooms_version: int = -1

## On a storey of the world over the ground -- a platform up a tree, a loft, a hilltop stacked over its
## way up -- the ground floor under it: the world's level 0 as it was kept when the body left it, its
## rooms' batch and its footprints' tiles, so that the country the storey stands over is drawn round
## it rather than the land alone.
var ground_below := MultiMeshInstance3D.new()
var ground_tiles := MultiMeshInstance3D.new()

## Whether the land (WorldTerrain) draws the rooms of the world's level 0 that are not built in detail, as ground
## in their colours with its relief and its wandering lines (FIX.22): then the tiles of that level -- the batch
## drawn on the ground, or the ground floor drawn under a storey -- are not drawn, which they were as flat
## squares of colour with ruler edges set into holes in the land. Set by WorldTerrain (set_land_over()).
var land_over: bool = false
## Counts every change to what is drawn in detail on the batch drawn (hidden_ids, hidden_tiles), for the land to
## give way to those rooms only (WorldTerrain.update_detail()).
var detail_revision: int = 0
## How many times the world's level 0 was made and kept (keep_level()), for the perf probe (tools/perf_probe.gd): 21,000
## rooms a time, so a count that grows on a step says the step rebuilt it.
var level0_builds: int = 0
## Which rooms the world's level 0 holds, with their tiles' colours, kinds and roads, as the land draws them (WorldTerrain
## .base_key(), FIX.22): it grows only when a level 0 made again holds other rooms or tiles than the one before, and is
## kept in its record as "ground_version". The land was keyed on the batch itself, so every level 0 made again -- the
## window's origin moved, the overlay's props switched, the same rooms -- worked the land's mask out again.
var ground_version: int = 0
var _ground_digest: int = 0

func _init() -> void:
	tiles.name = "FootprintTiles"
	tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tiles)
	for node: MultiMeshInstance3D in [ground_below, ground_tiles]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
	ground_below.name = "GroundBelow"
	ground_tiles.name = "GroundTilesBelow"

## A worker's batch still running is waited for: its task must not outlive the queue that would take it up.
func _exit_tree() -> void:
	# A quit that ends without the free (QuitExit) does not wait: the process ends with the jobs (0.9 s, 2026-10-16).
	if QuitExit.planned():
		QuitClock.mark("the distant map's jobs left running (the process ends without the free)")
		return
	jobs.drain(false)
	QuitClock.mark("the distant map's jobs drained")

## Whether the batch drawn is not the one for this level of this frame.
func needs_rebuild_in(in_frame: StringName, in_level: int) -> bool:
	return not built or _drawn_stale or in_level != level or in_frame != frame

## Whether the batch drawn, another than the world's level 0, was made for a layout before the one taken up
## (adopt_layout()): made again when next asked for, level 0 kept.
var _drawn_stale: bool = false

## Forgets the levels kept for going back to. The one being drawn stays drawn until the next
## build_level(); a level being made over frames is dropped.
func forget_levels() -> void:
	_kept.clear()
	_kept_spaces.clear()
	drop_job()
	building = false

## Drops the level being made over frames, and a worker's batch for it (its result is then never taken up).
func drop_job() -> void:
	if not _job.is_empty() and _job.has("table"):
		jobs.bump(LEVEL_JOBS)
	_job = {}

## A level of the world is made over frames where build_level() is asked to spread it (`spread`, the level a
## load starts on) and it has more rooms than this: the world's level 0 has 21,000, and made at once it was
## 460-600 ms of the load's last frame (the review, 2026-09-30). Smaller levels are made at once: at 3,000 that was
## still up to 85 ms of a step's frame (the window asks for every level spread since 2026-10-02), so 600, about 15 ms.
const SPREAD_ROOMS: int = 600
## How many rooms are made between looks at the clock.
const MAKE_CHUNK: int = 32
## Emitted when a level made over frames (make_some()) is made and kept: drawn at once where it is the level drawn.
signal level_made(made_frame: StringName, made_level: int)
## The level being made over frames: what it is made from, how far it has got and what it has made so far, as
## start_level() lays it out; {} for none. One at a time: the level a load starts on, or the world's ground floor
## made ahead while the body is elsewhere (prefetch()).
var _job: Dictionary = {}
## Whether the level drawn waits for its batch, being made over frames: nothing of it is drawn meanwhile, and the
## land (WorldTerrain), which draws the rooms of level 0 from the batch, waits for it too.
var building: bool = false

## The world's level 0 made from a table on a worker (docs/current/world-streaming.md, "Level 0 residency"). The load's ground
## stage hands over the level's rooms as data (take_ground(), GroundModel.GroundTable); a level 0 made while that table
## stands for the map, the layout and the overlay starts no room work here: a job on a worker (GroundModel.batch(),
## the queue `jobs`, owner LEVEL_JOBS) fills the MultiMesh's buffer, the transforms, the lookups and the fog from the
## table, the window's origin and a copy of what is discovered, and make_rooms() takes its result up (take_batch():
## the MultiMesh made, its buffer set once). The job being made (_job) then holds "table", and "result" once the
## worker's has come. Without a table -- a map handed over laid out (the tests, the demo studio), a layout taken up
## since, an overlay edited since, or a job that came to nothing -- the level's rooms are made here over frames
## (start_rooms(), make_rooms()), as before.
var jobs := JobQueue.new()
const LEVEL_JOBS: StringName = &"level0"
## The lane the ground's jobs of level 0 run in, one at a time, and their code's first run on this thread
## (GroundJobs, godot#124010): this map's batch and, taken from here at WorldTerrain.configure(), the land's base,
## mipmaps and index.
var ground_jobs := GroundJobs.new()
var _table: GroundModel.GroundTable = null
## The layout's count of changes when the table was taken up, after commit().
var _table_version: int = -1
## Emitted when a level 0 starts being made from a table: the land makes its base from the same table meanwhile
## (WorldTerrain.request_base()).
signal ground_started(table: GroundModel.GroundTable)
## Asked with the table once the worker's batch has come: whether whoever draws over the level from the same table
## -- the land's base, made on a worker beside it -- is still at it. The level is kept, drawn and told of
## (level_made) once it is not, or GROUND_WAIT_USEC after the batch came, whichever is first, so that the land comes
## with its rooms and not some frames after the tiles. Not valid where nobody draws over it.
var ground_wait: Callable = Callable()
const GROUND_WAIT_USEC: int = 1500000
## How much of each frame the ground's work on the main thread takes, here and in the land (GroundModel.FrameMeter).
var meter := GroundModel.FrameMeter.new()
## How many times a level 0 was made from a table on a worker, how many times a table handed over no longer held, how
## long the last worker took and how long its take-up, for the perf probe and the tests.
var level0_batches: int = 0
var tables_refused: int = 0
var last_batch_us: int = 0
var last_take_us: int = 0

## Takes up the ground's input a load worked out (LayoutResult.ground), after LayoutPipeline.commit() and before the
## window is configured: its table, where commit() left it standing (GroundModel.holds()), is what the next level 0 of
## its map, layout and overlay is made from, and its lists of every level's rooms and its ranks are rooms_on()'s and
## room_ranks()'s, which were two passes over the map's 30,000 rooms here. Null, or a table that no longer holds,
## forgets it. Main thread.
func take_ground(input: GroundModel.GroundInput) -> void:
	_table = null
	_table_version = -1
	if input == null or input.table == null:
		return
	var table: GroundModel.GroundTable = input.table
	if not GroundModel.holds(table):
		tables_refused += 1
		return
	_table = table
	_table_version = table.layout.version
	# Copies: the table is never written, and adopt_rooms_on() changes these lists.
	_level_rooms.clear()
	for z: int in table.level_rooms:
		_level_rooms[z] = table.level_rooms[z].duplicate()
	_level_rooms_of = table.catalogue
	_level_rooms_version = table.layout.version
	_level_rooms_partial = false
	_ranks = table.rank_of
	_ranks_of = table.catalogue

## The table a level is to be made from, null for none: the table taken up, for the world's level 0 of its own map
## and layout as it stood at the take-up, where the overlay says of the ground what it said when the table was made
## (the geometry editor edits its overlay in place).
func table_for(catalogue: MapCatalogue, overlay: MapOverlay, in_frame: StringName, in_level: int) -> GroundModel.GroundTable:
	if _table == null or in_frame != MapLayout.WORLD or in_level != 0:
		return null
	if not is_same(_table.catalogue, catalogue) or not is_same(_table.layout, catalogue.layout) \
			or catalogue.layout.version != _table_version:
		return null
	# Not the overlay's identity but what it says of the ground: the geometry editor lays out from a copy.
	var changed: Dictionary[String, bool] = {}
	if not GroundDiff.overlay_rooms(_table.ground_overlay, overlay, catalogue, changed) or not changed.is_empty():
		_table = null
		return null
	return _table

## The world's level 0 kept as a table of its rows, for the land to work its base out from on a worker
## (WorldTerrain.ask_later()): the table the record was made from while it stands for it, else one made here of the
## record as it is now -- its columns copied, each room's id and rank by its place in the batch, a place freed
## left without an id -- and kept with the record until a layout is next taken up a room at a time. Null where no
## level 0 with its rows is kept. A table made here knows no levels and no rows by id: it is the land's only.
func ground_table(catalogue: MapCatalogue) -> GroundModel.GroundTable:
	var record: Dictionary = _kept.get(0, {})
	if record.is_empty() or not record.has("kinds") or not record.has("rects") or catalogue == null:
		return null
	if record.has("table") and int(record.get("table_version", -1)) == int(record.get("ground_version", -2)):
		return record["table"]
	var indices: Dictionary = record["indices"]
	var count: int = (record["transforms"] as Array).size()
	var table := GroundModel.GroundTable.new()
	table.catalogue = catalogue
	table.layout = catalogue.layout
	table.version = catalogue.layout.version
	table.rects = (record["rects"] as PackedVector2Array).duplicate()
	table.colours = (record["colours"] as PackedColorArray).duplicate()
	table.kinds = (record["kinds"] as PackedByteArray).duplicate()
	table.roads = (record["roads"] as PackedColorArray).duplicate()
	table.ids.resize(count)
	table.ranks.resize(count)
	table.secret.resize(count)
	table.secret_sides.resize(count)
	var ranks: Dictionary[String, int] = room_ranks(catalogue)
	for id: String in indices:
		var slot: int = indices[id]
		table.ids[slot] = id
		table.ranks[slot] = ranks[id]
	for id: String in record["secret_roads"]:
		var slot: int = indices[id]
		table.secret[slot] = 1
		table.secret_sides[slot] = GroundModel.secret_sides(catalogue, id)
	table.rank_count = catalogue.rooms.size()
	table.stats = {"rooms": indices.size(), "of": "record"}
	record["table"] = table
	record["table_version"] = record.get("ground_version", 0)
	return table

## The table the level being made is made from (start_level()), null where none is or it is made here.
func making_table() -> GroundModel.GroundTable:
	return _job.get("table") if not _job.is_empty() else null

## The level of a room's frame drawn as the distant map, round room `id`: its storey, or `shown` where given (MapWindow.shown_storey(),
## the storey of a river's banks drawn from the water, FIX.908 R6).
func build_level(catalogue: MapCatalogue, overlay: MapOverlay, id: String, origin: Vector3i, spread: bool = false, shown: int = ROOM_LEVEL) -> void:
	meter.begin()
	build_level_now(catalogue, overlay, id, origin, spread, shown)
	meter.end()

## build_level()'s `shown` where the room's own storey is the level.
const ROOM_LEVEL: int = -(1 << 30)

func build_level_now(catalogue: MapCatalogue, overlay: MapOverlay, id: String, origin: Vector3i, spread: bool, shown: int = ROOM_LEVEL) -> void:
	# The batch being left is kept whole: what the near rooms hid in it is put back first.
	var none: Dictionary[String, MapRoomView] = {}
	sync_details(none)
	sync_spaces({})
	_drawn_stale = false
	var layout: MapLayout = catalogue.layout
	if not (is_same(catalogue, _kept_catalogue) and is_same(overlay, _kept_overlay) and origin == _kept_origin
			and layout.version == _kept_version):
		forget_levels()
		_kept_catalogue = catalogue
		_kept_overlay = overlay
		_kept_origin = origin
		_kept_version = layout.version
		_kept_layout = layout
	# On a storey of the world over the ground, the ground floor is drawn under it (show_ground_below()):
	# built first where it was never kept -- arriving there at load, by a relocation, or after the layout
	# changed -- from one of its rooms, the way it is built on the ground.
	if layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) > 0 and not _kept.has(0):
		var ground: PackedStringArray = rooms_on(catalogue, 0)
		if not ground.is_empty():
			build_level(catalogue, overlay, ground[0], origin)
	frame = layout.frame_of(id)
	level = layout.storey_of(id) if shown == ROOM_LEVEL else shown
	var fresh_hidden: Dictionary[String, bool] = {}
	hidden_ids = fresh_hidden
	var fresh_tiles: Dictionary[StringName, bool] = {}
	hidden_tiles = fresh_tiles
	detail_revision += 1
	building = false
	var kept: Dictionary = kept_record(frame, level)
	if not kept.is_empty():
		adopt(kept)
		built = true
		apply_discovery(catalogue)
		show_ground_below()
		return
	material.shader = SHADER
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Being made over frames already: waited for where it may be, made to its end now where not.
	if making(frame, level):
		if spread:
			wait_for_level()
			return
		var running: Dictionary = _job
		_job = {}
		make_rooms(running, -1)
		keep_level(running)
		return
	# Another level being made ahead (prefetch()) gives way to a big one wanted now: it is made ahead again later.
	if spread and frame == MapLayout.WORLD and not _job.is_empty() and level_rooms(catalogue, frame, level) > SPREAD_ROOMS:
		drop_job()
	var job: Dictionary = start_level(catalogue, overlay, origin, frame, level)
	if spread and frame == MapLayout.WORLD and _job.is_empty() and (job["ids"] as PackedStringArray).size() > SPREAD_ROOMS:
		_job = job
		wait_for_level()
		return
	make_rooms(job, -1)
	keep_level(job)

## How many rooms a level has, without starting it.
func level_rooms(catalogue: MapCatalogue, in_frame: StringName, in_level: int) -> int:
	if in_frame == MapLayout.WORLD:
		return rooms_on(catalogue, in_level).size()
	return space_rooms(catalogue.layout, in_frame, in_level).size()

## The rooms of a space's storey the level is made of: its members but the deathtraps, which are never drawn, in a
## space as in the world (rooms_on()). A deathtrap a hand stood inside a space was a tile of its own there, a flat
## plane no room built in detail ever hid, since the window builds no deathtrap (the user, 2026-10-07: "Huge deathtrap
## plane covers the view"). Its rectangle stays what the layout and the surround have it as: a hole in the rock.
static func space_rooms(layout: MapLayout, in_frame: StringName, in_level: int) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in SpaceNesting.members_at(layout, in_frame, in_level):
		if not layout.deathtrap(id):
			found.append(id)
	return found

## The batch record of a level kept, {} where it is not.
func kept_record(in_frame: StringName, in_level: int) -> Dictionary:
	return _kept.get(in_level, {}) if in_frame == MapLayout.WORLD else _kept_spaces.get("%s|%d" % [in_frame, in_level], {})

## Whether a level is being made over frames.
func making(in_frame: StringName, in_level: int) -> bool:
	return not _job.is_empty() and _job["frame"] == in_frame and int(_job["level"]) == in_level

## Whether any level is being made over frames: the one drawn (`building`), or one made ahead (prefetch()).
func making_any() -> bool:
	return not _job.is_empty()

## Draws nothing of the level until it is made (make_some()): its batch is not there yet.
func wait_for_level() -> void:
	building = true
	built = true
	_record = {}
	multimesh = null
	tiles.multimesh = null
	var no_indices: Dictionary[String, int] = {}
	indices = no_indices
	var no_transforms: Array[Transform3D] = []
	transforms = no_transforms
	var no_tiles: Dictionary[StringName, PackedInt32Array] = {}
	tile_indices = no_tiles
	var no_tile_transforms: Array[Transform3D] = []
	tile_transforms = no_tile_transforms
	var no_fog: Dictionary[String, bool] = {}
	fogged = no_fog
	var no_fog_tiles: Dictionary[StringName, bool] = {}
	fogged_tiles = no_fog_tiles
	minimum = Vector3.ZERO
	maximum = Vector3.ZERO
	full_minimum = Vector3.ZERO
	full_maximum = Vector3.ZERO
	show_ground_below()

## Makes the world's level `in_level` ahead, over frames, where it is neither kept nor being made and nothing else
## is being made: the ground floor a body in an instance or under the ground comes out onto, which cost 460-600 ms
## in the step out where it had never been made. Whether it was started.
func prefetch(catalogue: MapCatalogue, overlay: MapOverlay, origin: Vector3i, in_level: int) -> bool:
	if not _job.is_empty() or catalogue == null or not kept_record(MapLayout.WORLD, in_level).is_empty():
		return false
	if not (is_same(catalogue, _kept_catalogue) and is_same(overlay, _kept_overlay) and origin == _kept_origin
			and catalogue.layout.version == _kept_version) or rooms_on(catalogue, in_level).is_empty():
		return false
	_job = start_level(catalogue, overlay, origin, MapLayout.WORLD, in_level)
	return true

## Works on the level being made until `until_usec` (Time.get_ticks_usec()); once it is made, keeps it, draws it if
## it is the level drawn, and says so (level_made). Whether the level drawn was made and drawn in this call.
func make_some(until_usec: int) -> bool:
	if _job.is_empty():
		return false
	var job: Dictionary = _job
	meter.begin()
	var drawn: bool = false
	# Made, and whoever draws over it from the same table done too (ground_wait), or not waited for (-1).
	if make_rooms(job, until_usec) and not (until_usec >= 0 and waits_for_ground(job)):
		_job = {}
		drawn = job["frame"] == frame and int(job["level"]) == level and building
		keep_level(job)
		level_made.emit(job["frame"], int(job["level"]))
	meter.end()
	return drawn

## Whether a level made from a table is held back for the land's base, made beside it (ground_wait).
func waits_for_ground(job: Dictionary) -> bool:
	if not job.has("made_at") or not ground_wait.is_valid():
		return false
	return Time.get_ticks_usec() - int(job["made_at"]) < GROUND_WAIT_USEC and bool(ground_wait.call(job["table_made"]))

## How far the level being made over frames has got, for the start-up monitor (StartupMonitor), read only: x rooms
## made of y; (0, 0) while none is being made.
func progress() -> Vector2i:
	if _job.is_empty():
		return Vector2i.ZERO
	return Vector2i(int(_job["next"]), (_job["ids"] as PackedStringArray).size())

## Makes the rest of the level the window waits for at once: for a window that is to be looked at straight away
## (MapWindow.build_all_pending()), as the tests make them.
func finish_making() -> bool:
	if not building or _job.is_empty():
		return false
	return make_some(-1)

## What making a level starts from: its rooms (rooms_on(), space_rooms() in a space's frame) and where
## each of its parts goes as it is made (make_rooms()).
func start_level(catalogue: MapCatalogue, overlay: MapOverlay, origin: Vector3i, in_frame: StringName, in_level: int) -> Dictionary:
	var table: GroundModel.GroundTable = table_for(catalogue, overlay, in_frame, in_level)
	if table != null:
		return start_batch(catalogue, overlay, origin, table)
	var ids: PackedStringArray = rooms_on(catalogue, in_level) if in_frame == MapLayout.WORLD \
		else space_rooms(catalogue.layout, in_frame, in_level)
	var job: Dictionary = {"catalogue": catalogue, "overlay": overlay, "origin": origin, "frame": in_frame, "level": in_level,
		"ids": ids, "next": 0}
	start_rooms(job)
	# The world's level 0: what it is made from, for GroundDiff to tell a later overlay from (ground_overlay()).
	if in_frame == MapLayout.WORLD and in_level == 0:
		job["ground_overlay"] = snapshot_overlay(overlay)
	return job

## What a level's rooms are made into here, a room at a time (make_rooms()): the batch, the lookups and the rooms'
## columns, empty.
func start_rooms(job: Dictionary) -> void:
	var ids: PackedStringArray = job["ids"]
	var made_indices: Dictionary[String, int] = {}
	for i: int in range(ids.size()):
		made_indices[ids[i]] = i
	var made_transforms: Array[Transform3D] = []
	var secret_roads: Dictionary[String, Color] = {}
	job["next"] = 0
	job["batch"] = new_batch(ids.size())
	job["indices"] = made_indices
	job["transforms"] = made_transforms
	job["secret_roads"] = secret_roads
	job["colours"] = PackedColorArray()
	job["roads"] = PackedColorArray()
	job["kinds"] = PackedByteArray()
	job["rects"] = PackedVector2Array()
	job["minimum"] = Vector3.INF
	job["maximum"] = -Vector3.INF

## A batch of `count` tiles, nothing set.
static func new_batch(count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	var plane := ShapeLibrary.make_plane(Vector2.ONE * Grid.SIZE)
	batch.mesh = plane
	batch.instance_count = count
	return batch

## The world's level 0 started from a table (table_for()): a worker makes it (GroundModel.batch()) from the table, the
## window's origin and what is discovered as it stands -- copies, since the policy's own change with every room entered
## -- and make_rooms() takes its result up. Says so (ground_started).
func start_batch(catalogue: MapCatalogue, overlay: MapOverlay, origin: Vector3i, table: GroundModel.GroundTable) -> Dictionary:
	var policy: DiscoveryPolicy = catalogue.discovery
	var job: Dictionary = {"catalogue": catalogue, "overlay": overlay, "origin": origin, "frame": MapLayout.WORLD, "level": 0,
		"ids": table.ids, "next": 0, "table": table, "ground_overlay": table.ground_overlay,
		"fog_revision": policy.map_revision, "fog_configured_at": policy.configured_at}
	var visited: Dictionary = policy.visited.duplicate() if policy.enabled else {}
	var work: Callable = GroundModel.batch.bind(table, origin, policy.enabled, visited, policy.secrets.duplicate(true))
	# The result into the job itself; a job dropped meanwhile (drop_job()) is never taken up.
	var take: Callable = func(result: Variant) -> void:
		if result is Dictionary:
			job["result"] = result
	jobs.run(LEVEL_JOBS, jobs.bump(LEVEL_JOBS), ground_jobs.guarded(work), take)
	level0_batches += 1
	ground_started.emit(table)
	return job

## The worker's batch taken up (start_batch()): the MultiMesh made and its buffer set once, and the job given what
## make_rooms() would have made, with the fog the worker worked out (keep_level()).
func take_batch(job: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	var result: Dictionary = job["result"]
	var table: GroundModel.GroundTable = job["table"]
	var count: int = table.ids.size()
	var batch: MultiMesh = new_batch(count)
	if count > 0:
		# One instance set first keeps the instances on this side: without it the first instance hidden afterwards
		# (sync_details()) reads the whole buffer back from the renderer.
		batch.set_instance_transform(0, Transform3D.IDENTITY)
		batch.buffer = result["buffer"]
	job["batch"] = batch
	for key: String in ["indices", "transforms", "secret_roads", "colours", "roads", "kinds", "rects", "minimum", "maximum",
			"digest"]:
		job[key] = result[key]
	job["fog"] = {"fogged": result["fogged"], "low": result["low"], "high": result["high"]}
	job["next"] = count
	# The land's base is made from the same table: the level waits for it (waits_for_ground()).
	job["table_made"] = table
	job["made_at"] = Time.get_ticks_usec()
	job.erase("table")
	job.erase("result")
	last_batch_us = int(result["us"])
	last_take_us = Time.get_ticks_usec() - started

## GroundDiff.overlay_snapshot() of `overlay`, timed (last_snapshot_us).
func snapshot_overlay(overlay: MapOverlay) -> MapOverlay:
	var started: int = Time.get_ticks_usec()
	var copy: MapOverlay = GroundDiff.overlay_snapshot(overlay)
	last_snapshot_us = Time.get_ticks_usec() - started
	return copy

## Makes the tiles of a level's rooms, from where it got to, until `until_usec` (Time.get_ticks_usec()), or to its
## end with -1: each room's tile and its colour, its ground's kind and its roads' widths, which the land draws the
## room by (WorldTerrain, FIX.22) without reading them back from the batch. Whether it is at its end.
##
## A level started from a table (start_batch()) is made by a worker: its result is looked for (and waited for with
## -1, which is quicker than making the rooms here) and taken up (take_batch()). Where the worker's job came to
## nothing -- it failed -- the rooms are made here after all.
func make_rooms(job: Dictionary, until_usec: int) -> bool:
	if job.has("table"):
		if not job.has("result"):
			jobs.poll()
		if not job.has("result") and until_usec < 0 and jobs.busy(LEVEL_JOBS):
			jobs.drain()
			jobs.poll(1 << 30)
		if job.has("result"):
			take_batch(job)
			return true
		if jobs.busy(LEVEL_JOBS):
			return false
		push_warning("MapHorizon: the worker's batch of level 0 came to nothing; its rooms are made on the main thread")
		job.erase("table")
		start_rooms(job)
	var catalogue: MapCatalogue = job["catalogue"]
	var overlay: MapOverlay = job["overlay"]
	var layout: MapLayout = catalogue.layout
	var origin: Vector3i = job["origin"]
	var ids: PackedStringArray = job["ids"]
	var batch: MultiMesh = job["batch"]
	var rects: PackedVector2Array = job["rects"]
	var made_transforms: Array[Transform3D] = job["transforms"]
	# The roads of the rooms with a secret door that has a road through it, as the whole map has them:
	# the fog takes each such road off its side until the door is found (apply_discovery()).
	var secret_roads: Dictionary[String, Color] = job["secret_roads"]
	var colours: PackedColorArray = job["colours"]
	var roads: PackedColorArray = job["roads"]
	var kinds: PackedByteArray = job["kinds"]
	var low: Vector3 = job["minimum"]
	var high: Vector3 = job["maximum"]
	var i: int = int(job["next"])
	var done: bool = true
	while i < ids.size():
		if until_usec >= 0 and i % MAKE_CHUNK == 0 and i > int(job["next"]) and Time.get_ticks_usec() > until_usec:
			done = false
			break
		var key: String = ids[i]
		# Its rectangle (MapLayout.rect_of()), in cells of the frame, whatever its size -- over every cell of
		# a room a hand drew over several, or between whole cells -- its middle the rectangle's.
		var rect: Rect2 = layout.rect_of(key)
		rects.append(rect.position)
		rects.append(rect.size)
		var pose: Transform3D = GroundModel.pose_of(rect, layout.storey_of(key), origin)
		made_transforms.append(pose)
		batch.set_instance_transform(i, pose)
		var half: Vector3 = GroundModel.half_extent(pose)
		var center: Vector3 = pose.origin
		low = low.min(center - half)
		high = high.max(center + half)
		var ground: Array = GroundModel.room_ground(catalogue, overlay.data, key)
		var tint: Color = ground[0]
		var widths: Color = ground[2]
		batch.set_instance_color(i, tint)
		colours.append(tint)
		kinds.append(int(ground[1]))
		batch.set_instance_custom_data(i, widths)
		roads.append(widths)
		if ground[3]:
			secret_roads[key] = widths
		i += 1
	job["next"] = i
	job["colours"] = colours
	job["roads"] = roads
	job["kinds"] = kinds
	job["rects"] = rects
	job["minimum"] = low
	job["maximum"] = high
	return done

## Keeps a level made (make_rooms()) with its spaces' tiles, and draws it where it is the level drawn; on a storey
## of the world, a ground floor made shows under it.
func keep_level(job: Dictionary) -> void:
	var catalogue: MapCatalogue = job["catalogue"]
	# The tiles' corners apart from the rooms', for a level whose rooms are taken up a room at a time (adopt_layout()).
	var made: Dictionary = make_tiles(catalogue, job["origin"], job["frame"], int(job["level"]), Vector3.INF, -Vector3.INF)
	var low: Vector3 = (job["minimum"] as Vector3).min(made["minimum"])
	var high: Vector3 = (job["maximum"] as Vector3).max(made["maximum"])
	if low == Vector3.INF:
		low = Vector3.ZERO
		high = Vector3.ZERO
	var fresh_fog: Dictionary[String, bool] = {}
	var fresh_fog_tiles: Dictionary[StringName, bool] = {}
	var record: Dictionary = {"multimesh": job["batch"], "indices": job["indices"], "transforms": job["transforms"],
		"minimum": low, "maximum": high, "full_minimum": low, "full_maximum": high,
		"tiles": made["tiles"], "tile_indices": made["tile_indices"], "tile_transforms": made["tile_transforms"],
		"secret_roads": job["secret_roads"], "fogged": fresh_fog, "fogged_tiles": fresh_fog_tiles, "fog_revision": -1,
		"low": Vector3.INF, "high": -Vector3.INF, "colours": job["colours"], "roads": job["roads"], "kinds": job["kinds"],
		"rooms_minimum": job["minimum"], "rooms_maximum": job["maximum"], "tiles_minimum": made["minimum"],
		"tiles_maximum": made["maximum"], "free": PackedInt32Array(), "rects": job["rects"]}
	# Made on a worker, the rooms come fogged as the policy stood when it started (GroundModel.batch()): the tiles are
	# fogged here, and what was discovered since comes a discovery at a time (fog()). The profile's knowledge read
	# again meanwhile (DiscoveryPolicy.configure()) leaves the whole to fog()'s pass over the level, which starts from
	# the rooms the worker hid.
	var policy: DiscoveryPolicy = catalogue.discovery
	if job.has("fog"):
		var worked: Dictionary = job["fog"]
		record["fogged"] = worked["fogged"]
		if int(job["fog_configured_at"]) == policy.configured_at:
			record["low"] = worked["low"]
			record["high"] = worked["high"]
			fog_spaces(record, catalogue, (record["tile_indices"] as Dictionary).keys(), {})
			settle_corners(record, policy)
			record["fog_revision"] = int(job["fog_revision"])
	if job["frame"] == MapLayout.WORLD:
		_kept[int(job["level"])] = record
		if int(job["level"]) == 0:
			level0_builds += 1
			_ground_overlay = job.get("ground_overlay")
			# The ground floor's rooms as the land draws them, whatever batch they were made in (ground_version).
			var digest: int = int(job["digest"]) if job.has("digest") else [job["ids"], job["colours"], job["roads"],
				job["kinds"], (job["secret_roads"] as Dictionary).keys()].hash()
			if digest != _ground_digest:
				_ground_digest = digest
				ground_version += 1
			record["ground_version"] = ground_version
			# The table its rooms are the rows of, until a layout is taken up a room at a time (ground_table()).
			if job.has("table_made"):
				record["table"] = job["table_made"]
				record["table_version"] = ground_version
	else:
		_kept_spaces["%s|%d" % [job["frame"], job["level"]]] = record
	if job["frame"] == frame and int(job["level"]) == level:
		building = false
		built = true
		adopt(record)
		apply_discovery(catalogue)
	show_ground_below()

## Where a room's tile stands, from the window's origin cell: the plane a cell across (Grid.SIZE),
## moved to the middle of the room's rectangle (MapLayout.rect_of()) on its storey and scaled to the
## rectangle's size, which may be any float. A room of one cell keeps an identity basis.
static func room_pose(layout: MapLayout, id: String, origin: Vector3i) -> Transform3D:
	return GroundModel.pose_of(layout.rect_of(id), layout.storey_of(id), origin)

## A room's road widths by side, as the whole map gives them, less a road through a secret door the
## character has not found, which is the door's to give away.
static func known_roads(catalogue: MapCatalogue, id: String, widths: Color) -> Color:
	var known: Color = widths
	for side: int in range(4):
		if catalogue.discovery.secret_unknown(catalogue, id, MapPresentation.SIDES[side]):
			known[side] = 0.0
	return known

## Draws a kept batch: its instances, its lookups, its fog and its corners.
func adopt(record: Dictionary) -> void:
	_record = record
	indices = record["indices"]
	transforms = record["transforms"]
	multimesh = record["multimesh"]
	tiles.multimesh = record["tiles"]
	tile_indices = record["tile_indices"]
	tile_transforms = record["tile_transforms"]
	fogged = record["fogged"]
	fogged_tiles = record["fogged_tiles"]
	minimum = record["minimum"]
	maximum = record["maximum"]
	full_minimum = record["full_minimum"]
	full_maximum = record["full_maximum"]
	detail_revision += 1
	apply_land_over()

## Hides what the profile has not discovered, and shows again what it has since, in the batch drawn:
## a room not entered, and the tile of a space whose way in is not known (DiscoveryPolicy), and a road
## through a secret door not found. With Discovery mode off everything shows. Only the instances that
## change are touched, so a room discovered costs one; the corners the whole-map view frames are those
## of what shows. Nothing is done while the fog is as the policy stands.
func apply_discovery(catalogue: MapCatalogue) -> void:
	if _record.is_empty() or catalogue == null:
		return
	fog(_record, catalogue, hidden_ids, hidden_tiles)
	minimum = _record["minimum"]
	maximum = _record["maximum"]

## The fog of one kept batch, which may be the one drawn (whose rooms and tiles drawn in detail stay
## hidden as they are) or the ground floor drawn under a storey. Brought up to date a discovery at a time
## where the policy logged them since (DiscoveryPolicy.changes), and over every instance otherwise.
func fog(record: Dictionary, catalogue: MapCatalogue, detailed: Dictionary, detailed_tiles: Dictionary) -> void:
	if int(record["fog_revision"]) == catalogue.discovery.map_revision:
		return
	meter.begin()
	fog_now(record, catalogue, detailed, detailed_tiles)
	meter.end()

func fog_now(record: Dictionary, catalogue: MapCatalogue, detailed: Dictionary, detailed_tiles: Dictionary) -> void:
	var policy: DiscoveryPolicy = catalogue.discovery
	var since: int = int(record["fog_revision"])
	record["fog_revision"] = policy.map_revision
	var batch: MultiMesh = record["multimesh"]
	var ids: Dictionary = record["indices"]
	var poses: Array = record["transforms"]
	var hidden: Dictionary = record["fogged"]
	var secret_roads: Dictionary = record["secret_roads"]
	var none := Basis.from_scale(Vector3.ONE * 0.000001)
	var owned: Dictionary = record["tile_indices"]
	# The spaces whose tiles may have come or gone: those a room discovered is the way into, or the way
	# out of, or a secret door found opens; every space where the fog starts over.
	var spaces: Array = []
	if since >= 0 and since >= policy.configured_at:
		var layout: MapLayout = catalogue.layout
		for change: Array in policy.changes_since(since):
			var id: String = change[2]
			spaces.append_array(SpaceNesting.fronts_from(layout, id))
			if change[1] == "visit":
				spaces.append(layout.frame_of(id))
				if hidden.has(id):
					hidden.erase(id)
					var index: int = ids[id]
					if not detailed.has(id):
						batch.set_instance_transform(index, poses[index])
					grow(record, (poses[index] as Transform3D).origin, GroundModel.half_extent(poses[index]))
			elif secret_roads.has(id):
				batch.set_instance_custom_data(int(ids[id]), known_roads(catalogue, id, secret_roads[id]))
	else:
		spaces = owned.keys()
		var low := Vector3.INF
		var high := -Vector3.INF
		if not policy.enabled and record.has("rooms_minimum"):
			# Everything shows: only the rooms hidden are touched, and the corners shown are the level's rooms'. The
			# pass over the level's 21,000 rooms was 18 ms of the frame the mode was switched off in.
			for id: String in hidden.keys():
				var index: int = ids[id]
				if not detailed.has(id):
					batch.set_instance_transform(index, poses[index])
			hidden.clear()
			low = record["rooms_minimum"]
			high = record["rooms_maximum"]
		else:
			var enabled: bool = policy.enabled
			var visited: Dictionary[String, bool] = policy.visited
			var reach := Vector3(Grid.SIZE / 2.0, 0.0, Grid.SIZE / 2.0)
			for id: String in ids:
				var index: int = ids[id]
				if not enabled or visited.has(id):
					if hidden.has(id):
						hidden.erase(id)
						if not detailed.has(id):
							batch.set_instance_transform(index, poses[index])
					var shown: Transform3D = poses[index]
					var half: Vector3 = (shown.basis * reach).abs()
					low = low.min(shown.origin - half)
					high = high.max(shown.origin + half)
				elif not hidden.has(id):
					hidden[id] = true
					var pose: Transform3D = poses[index]
					pose.basis = none
					batch.set_instance_transform(index, pose)
		record["low"] = low
		record["high"] = high
		for id: String in secret_roads:
			batch.set_instance_custom_data(int(ids[id]), known_roads(catalogue, id, secret_roads[id]))
	fog_spaces(record, catalogue, spaces, detailed_tiles)
	settle_corners(record, policy)

## The fog of the tiles of `spaces` in a kept batch (fog()): each shown where its way in is known (and not drawn in
## detail, `detailed_tiles`), hidden where not, and what shows taken into the corners shown.
func fog_spaces(record: Dictionary, catalogue: MapCatalogue, spaces: Array, detailed_tiles: Dictionary) -> void:
	var policy: DiscoveryPolicy = catalogue.discovery
	var owned: Dictionary = record["tile_indices"]
	var none := Basis.from_scale(Vector3.ONE * 0.000001)
	var tile_batch: MultiMesh = record["tiles"]
	var tile_poses: Array = record["tile_transforms"]
	var hidden_spaces: Dictionary = record["fogged_tiles"]
	for space: StringName in spaces:
		if not owned.has(space):
			continue
		var shows: bool = policy.space_drawn(catalogue, space)
		if shows:
			for index: int in owned[space]:
				var shown: Transform3D = tile_poses[index]
				grow(record, shown.origin, GroundModel.half_extent(shown))
		if shows != hidden_spaces.has(space):
			continue
		if shows:
			hidden_spaces.erase(space)
		else:
			hidden_spaces[space] = true
		for index: int in owned[space]:
			var pose: Transform3D = tile_poses[index]
			if not shows or detailed_tiles.has(space):
				pose.basis = none
			tile_batch.set_instance_transform(index, pose)

## Takes a box round `centre` into what a kept batch shows.
static func grow(record: Dictionary, centre: Vector3, half: Vector3) -> void:
	record["low"] = (record["low"] as Vector3).min(centre - half)
	record["high"] = (record["high"] as Vector3).max(centre + half)

## Draws the world's ground floor under a storey of the world over it, from the batch kept of level 0:
## the rooms round a platform up a tree or a loft are then there below it. Level 0's batch was kept
## whole when the body left it; where it was never built, nothing is drawn below.
func show_ground_below() -> void:
	var kept: Dictionary = _kept.get(0, {}) if frame == MapLayout.WORLD and level > 0 else {}
	ground_below.visible = not kept.is_empty()
	ground_tiles.visible = not kept.is_empty()
	if kept.is_empty():
		ground_below.multimesh = null
		ground_tiles.multimesh = null
		return
	# Kept as it was when the body went up, the ground floor may not know what was discovered since.
	if _kept_catalogue != null:
		fog(kept, _kept_catalogue, {}, {})
	ground_below.multimesh = kept["multimesh"]
	ground_below.material_override = material
	ground_tiles.multimesh = kept["tiles"]
	ground_tiles.material_override = material
	apply_land_over()

## Whether the land draws the world's level 0 (land_over), and so the tiles of it are left undrawn: the batch drawn
## where it is that level of the world, the ground floor under a storey. Left undrawn by their render layers, not
## hidden, so that ground_below.visible still says whether the ground floor is shown (WorldTerrain.update_mask()).
func set_land_over(on: bool) -> void:
	if on == land_over:
		return
	land_over = on
	apply_land_over()

func apply_land_over() -> void:
	var over_here: bool = land_over and frame == MapLayout.WORLD and level == 0
	var over_below: bool = land_over and frame == MapLayout.WORLD and level > 0
	# On the layer no camera draws and every light still reaches, not on none (RenderLayers.UNDRAWN_LAYER says why).
	layers = RenderLayers.UNDRAWN_LAYER if over_here else 1
	tiles.layers = RenderLayers.UNDRAWN_LAYER if over_here else 1
	ground_below.layers = RenderLayers.UNDRAWN_LAYER if over_below else 1
	ground_tiles.layers = RenderLayers.UNDRAWN_LAYER if over_below else 1

## The batch kept of a level of the world (build_level()), {} where it was never built: for the land to draw the
## rooms of level 0 in their colours (WorldTerrain).
func kept_level(z: int) -> Dictionary:
	return _kept.get(z, {})

## The world's level 0 as kept (its rooms' batch and its footprints' tiles), fogged as the profile's
## discoveries stand, for what is seen of the world from a room of an instance that looks out
## (InstanceSurround, TODO 1.16): {"multimesh", "tiles"}, or {} where it was never built, which it is not
## for this: building it costs seconds.
func world_ground(catalogue: MapCatalogue) -> Dictionary:
	var kept: Dictionary = _kept.get(0, {})
	if kept.is_empty():
		return {}
	if catalogue != null:
		fog(kept, catalogue, {}, {})
	return {"multimesh": kept["multimesh"], "tiles": kept["tiles"]}

## One tile per space drawn in the frame on a level: its footprint, in the colour of its main terrain, a little
## over the ground so that it shows over the room it may stand inside. As {"tiles": the batch, "tile_indices",
## "tile_transforms", and "minimum" and "maximum", `low` and `high` taken out to hold the tiles too}.
func make_tiles(catalogue: MapCatalogue, origin: Vector3i, in_frame: StringName, in_level: int, low: Vector3,
		high: Vector3) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var fresh_indices: Dictionary[StringName, PackedInt32Array] = {}
	var fresh_transforms: Array[Transform3D] = []
	var spaces: Array[StringName] = []
	for space: StringName in RectIndex.spaces_in(layout, in_frame):
		var record: Dictionary = layout.space(space)
		# Nothing of a place a hand draws nothing of at its way in (`outside`: "none", a legend's home): no tile either.
		if layout.storey_of(SpaceEntries.front_room(record)) == in_level and str(record.get("outside", "")) != "none":
			spaces.append(space)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	var plane := ShapeLibrary.make_plane(Vector2.ONE * Grid.SIZE)
	batch.mesh = plane
	# A tile a footprint, but a tile a cell for a space standing in its own cells (MapLayout
	# .place_in_own_cells()): the rectangle round them takes in rooms of the frame, which it would cover.
	var poses: Array[Transform3D] = []
	var colours: Array[Color] = []
	for space: StringName in spaces:
		var record: Dictionary = layout.space(space)
		var colour := Color(str(MapRoomView.COLORS.get(str(record["terrain"]), "73796c")))
		# The shader stands every tile on the land (world_lift()): the footprint's own height over its
		# storey is left out here, or its tile stood twice as high as the land, over a hole.
		var lift := Vector3(0.0, 0.03 - float(record.get("land", 0.0)), 0.0)
		var own: PackedInt32Array = []
		if record.has("cells"):
			var centre: Vector3 = record["footprint_centre"]
			for cell: Vector3i in record["cells"]:
				var middle: Vector3 = RectIndex.units(Vector3i(cell.x, cell.y, 0)) - RectIndex.units(Vector3i(origin.x, origin.y, 0))
				own.append(poses.size())
				poses.append(Transform3D(Basis.IDENTITY, Vector3(middle.x, centre.y - RectIndex.units(origin).y, middle.z) + lift))
				colours.append(colour)
		else:
			var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ZERO)
			var centre: Vector3 = (record["footprint_centre"] as Vector3) - RectIndex.units(origin) + lift
			own.append(poses.size())
			poses.append(Transform3D(Basis.from_scale(Vector3(size.x / Grid.SIZE, 1.0, size.y / Grid.SIZE)), centre))
			colours.append(colour)
		fresh_indices[space] = own
	batch.instance_count = poses.size()
	for i: int in range(poses.size()):
		var pose: Transform3D = poses[i]
		fresh_transforms.append(pose)
		batch.set_instance_transform(i, pose)
		batch.set_instance_color(i, colours[i])
		batch.set_instance_custom_data(i, Color(0, 0, 0, 0))
		var half: Vector3 = GroundModel.half_extent(pose)
		low = low.min(pose.origin - half)
		high = high.max(pose.origin + half)
	tiles.material_override = material
	return {"tiles": batch, "tile_indices": fresh_indices, "tile_transforms": fresh_transforms, "minimum": low,
		"maximum": high}

## Hides the tile of each space drawn in detail, whose model or miniature stands there instead, and
## shows the others.
func sync_spaces(drawn: Dictionary) -> void:
	if tiles.multimesh == null:
		return
	for space: StringName in tile_indices:
		var hide: bool = drawn.has(space)
		if hide == hidden_tiles.has(space):
			continue
		for index: int in tile_indices[space]:
			var pose: Transform3D = tile_transforms[index]
			if hide or fogged_tiles.has(space):
				pose.basis = Basis.from_scale(Vector3.ONE * 0.000001)
			tiles.multimesh.set_instance_transform(index, pose)
		if hide:
			hidden_tiles[space] = true
		else:
			hidden_tiles.erase(space)
		detail_revision += 1

## The rooms of the world frame on one level, in the map's own order: every room of the map but
## those a local space holds, and the deathtraps, which are never drawn.
func rooms_on(catalogue: MapCatalogue, z: int) -> PackedStringArray:
	if not is_same(catalogue, _level_rooms_of) or catalogue.layout.version != _level_rooms_version \
			or (_level_rooms_partial and z != 0):
		_level_rooms_partial = false
		_level_rooms.clear()
		_level_rooms_of = catalogue
		_level_rooms_version = catalogue.layout.version
		var layout: MapLayout = catalogue.layout
		var sorted: Dictionary[int, Array] = {}
		for candidate: String in catalogue.rooms:
			if layout.frame_of(candidate) != MapLayout.WORLD or layout.deathtrap(candidate):
				continue
			# A miniature's loft or cellar stands on its ground floor's storey, over or under it (R3,
			# MapLayout.realise()): the ground floor's tile stands for the house.
			if layout.storey_in_space(candidate) != 0:
				continue
			# Where the layout stands it, which is its MMapper cell but for a river under a bridge.
			var storey: int = layout.storey_of(candidate)
			if not sorted.has(storey):
				sorted[storey] = []
			sorted[storey].append(candidate)
		for z_level: int in sorted:
			_level_rooms[z_level] = PackedStringArray(sorted[z_level])
	return _level_rooms.get(z, PackedStringArray())

## Whether _level_rooms holds level 0 alone, taken up a room at a time (adopt_layout()): any other level asked for
## sorts the map again.
var _level_rooms_partial: bool = false

## Every room of the map by its place in the map's own order (MapCatalogue.rooms), worked out once per map: what the land
## ranks the rooms of level 0 by where two paint one cell (GroundRaster.Base.paint()), and where a room coming onto the
## level goes among rooms_on()'s. It was the room's place in the batch, which a room coming onto the level a room at a
## time would not keep.
func room_ranks(catalogue: MapCatalogue) -> Dictionary[String, int]:
	if not is_same(catalogue, _ranks_of) or _ranks.size() != catalogue.rooms.size():
		var ranks: Dictionary[String, int] = {}
		var rank: int = 0
		for id: String in catalogue.rooms:
			ranks[id] = rank
			rank += 1
		_ranks = ranks
		_ranks_of = catalogue
	return _ranks

var _ranks: Dictionary[String, int] = {}
var _ranks_of: MapCatalogue

## How many times the world's level 0 was taken up to a new layout a room at a time (adopt_layout()), and how long the
## last took, for the perf probe and the tests.
var level0_adopts: int = 0
var last_adopt_us: int = 0

## The layout the world's level 0 kept stands for: what GroundDiff.changed_level0() compares the new one with, null
## where none is kept.
func ground_layout() -> MapLayout:
	return _kept_layout if not _kept.get(0, {}).is_empty() else null

## What GroundDiff compares of the overlay the world's level 0 kept was made from, or last taken up to: a snapshot
## (GroundDiff.overlay_snapshot()), GroundDiff.changed_level0()'s `old_overlay`; null where no level 0 is kept.
func ground_overlay() -> MapOverlay:
	return _ground_overlay if not _kept.get(0, {}).is_empty() else null

## Takes the world's level 0 kept up to the catalogue's layout and `overlay` a room at a time, instead of making its
## 21,000 rooms again (docs/current/world-streaming.md, "Level 0 residency"): `ids` are GroundDiff.changed_level0() of the layout
## and the overlay it was made from (ground_layout()) and these. Each room named is posed, coloured and given its roads
## again (room_ground(), resolve() on the main thread); one that came onto the level takes a free place in the batch or
## one past its end (the batch grows by a chunk, its buffer copied whole), one that left it frees its place, hidden. The
## rooms_on() of level 0 is kept up in the map's order; the fog and the corners follow; the spaces' tiles are made
## again where GroundDiff says their footprints changed. ground_version moves on once. Every other level kept, and the
## spaces' batches, are forgotten, as forget_levels() forgets them: they are made again when asked for.
##
## Returns what was taken up -- {"rooms": the rooms of level 0 named, "left", "joined", "spaces": whether the tiles were
## made again, "layout": the layout it stood for before} -- or {} where it was not, and then every level is forgotten
## and made afresh when next drawn, as before: nothing kept of level 0, another map or origin, level 0 being made over
## frames, GroundDiff asking for the whole level, or more than GroundDiff.MOST rooms.
func adopt_layout(catalogue: MapCatalogue, overlay: MapOverlay, ids: PackedStringArray) -> Dictionary:
	meter.begin()
	var taken: Dictionary = adopt_layout_now(catalogue, overlay, ids)
	meter.end()
	return taken

func adopt_layout_now(catalogue: MapCatalogue, overlay: MapOverlay, ids: PackedStringArray) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var record: Dictionary = _kept.get(0, {})
	var named: PackedStringArray = GroundDiff.rooms(ids)
	var job_level0: bool = not _job.is_empty() and _job["frame"] == MapLayout.WORLD and int(_job["level"]) == 0
	# A layout laid out again in place (apply_spaces() on the same object) left nothing of the one before to compare with.
	var in_place: bool = catalogue != null and is_same(catalogue.layout, _kept_layout) and catalogue.layout.version != _kept_version
	if record.is_empty() or not record.has("kinds") or catalogue == null or not is_same(catalogue, _kept_catalogue) \
			or overlay == null or job_level0 or in_place or GroundDiff.whole(ids) or named.size() > GroundDiff.MOST:
		forget_levels()
		return {}
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = catalogue.discovery
	var before: MapLayout = _kept_layout
	var before_version: int = _kept_version
	# Every other level and the spaces' batches go, as a new layout drops them (a level made ahead with them).
	for z: int in _kept.keys():
		if z != 0:
			_kept.erase(z)
	_kept_spaces.clear()
	if not _job.is_empty():
		drop_job()
		building = false
	var drawn: bool = is_same(record, _record)
	var batch: MultiMesh = record["multimesh"]
	var indices: Dictionary = record["indices"]
	var poses: Array = record["transforms"]
	var colours: PackedColorArray = record["colours"]
	var roads: PackedColorArray = record["roads"]
	var kinds: PackedByteArray = record["kinds"]
	# The rooms' rectangles by their place in the batch, kept up with them (ground_table()).
	var rects: PackedVector2Array = record.get("rects", PackedVector2Array())
	rects.resize(poses.size() * 2)
	var secret: Dictionary = record["secret_roads"]
	var hidden: Dictionary = record["fogged"]
	var free: PackedInt32Array = record.get("free", PackedInt32Array())
	var rooms_low: Vector3 = record.get("rooms_minimum", Vector3.INF)
	var rooms_high: Vector3 = record.get("rooms_maximum", -Vector3.INF)
	var shown_low: Vector3 = record["low"]
	var shown_high: Vector3 = record["high"]
	var none := Basis.from_scale(Vector3.ONE * 0.000001)
	var refit: bool = not record.has("rooms_minimum")
	var refog: bool = false
	var left: PackedStringArray = []
	var joined: PackedStringArray = []
	# Room for the rooms coming onto the level, made first: the batch grown by a chunk past what they need.
	var coming: int = 0
	for id: String in named:
		if not indices.has(id) and GroundDiff.level0(layout, catalogue, id):
			coming += 1
	var wanted: int = poses.size() + maxi(coming - free.size(), 0)
	if wanted > batch.instance_count:
		grow_level(record, catalogue, wanted + maxi(64, wanted / 16), drawn)
	for id: String in named:
		var now: bool = GroundDiff.level0(layout, catalogue, id)
		var was: bool = indices.has(id)
		var slot: int = int(indices[id]) if was else -1
		if was:
			# A box on the corners of the level, or of what the fog shows of it, may take them in with it: worked out again.
			var old: Transform3D = poses[slot]
			var half: Vector3 = GroundModel.half_extent(old)
			refit = refit or on_edge(old.origin - half, old.origin + half, rooms_low, rooms_high)
			refog = refog or (policy.enabled and not hidden.has(id) and on_edge(old.origin - half, old.origin + half,
				shown_low, shown_high))
		if not now:
			if was:
				indices.erase(id)
				free.append(slot)
				var gone: Transform3D = poses[slot]
				gone.basis = none
				batch.set_instance_transform(slot, gone)
				colours[slot] = Color(0, 0, 0, 0)
				roads[slot] = Color(0, 0, 0, 0)
				kinds[slot] = 0
				secret.erase(id)
				hidden.erase(id)
				if drawn:
					hidden_ids.erase(id)
				left.append(id)
			continue
		if not was:
			if not free.is_empty():
				slot = free[free.size() - 1]
				free.remove_at(free.size() - 1)
			else:
				slot = poses.size()
				poses.append(Transform3D())
				colours.append(Color(0, 0, 0, 0))
				roads.append(Color(0, 0, 0, 0))
				kinds.append(0)
				rects.append(Vector2.ZERO)
				rects.append(Vector2.ZERO)
			indices[id] = slot
			joined.append(id)
		var rect: Rect2 = layout.rect_of(id)
		rects[slot * 2] = rect.position
		rects[slot * 2 + 1] = rect.size
		var pose: Transform3D = GroundModel.pose_of(rect, layout.storey_of(id), _kept_origin)
		poses[slot] = pose
		var ground: Array = GroundModel.room_ground(catalogue, overlay.data, id)
		colours[slot] = ground[0]
		kinds[slot] = int(ground[1])
		roads[slot] = ground[2]
		batch.set_instance_color(slot, ground[0])
		if ground[3]:
			secret[id] = ground[2]
			batch.set_instance_custom_data(slot, known_roads(catalogue, id, ground[2]))
		else:
			secret.erase(id)
			batch.set_instance_custom_data(slot, ground[2])
		var half: Vector3 = GroundModel.half_extent(pose)
		rooms_low = rooms_low.min(pose.origin - half)
		rooms_high = rooms_high.max(pose.origin + half)
		# Fogged as fog() fogs it: hidden where not discovered, and while drawn in detail.
		var fogged: bool = not policy.mapped(id)
		if fogged:
			hidden[id] = true
		else:
			hidden.erase(id)
			grow(record, pose.origin, half)
		var shown: Transform3D = pose
		if fogged or (drawn and hidden_ids.has(id)):
			shown.basis = none
		batch.set_instance_transform(slot, shown)
	record["colours"] = colours
	record["roads"] = roads
	record["kinds"] = kinds
	record["rects"] = rects
	record["free"] = free
	if refit:
		rooms_low = Vector3.INF
		rooms_high = -Vector3.INF
		for id: String in indices:
			var pose: Transform3D = poses[int(indices[id])]
			var half: Vector3 = GroundModel.half_extent(pose)
			rooms_low = rooms_low.min(pose.origin - half)
			rooms_high = rooms_high.max(pose.origin + half)
	record["rooms_minimum"] = rooms_low
	record["rooms_maximum"] = rooms_high
	# The spaces' tiles, made again where their footprints may have changed; fogged afresh with the rooms.
	var spaces: bool = GroundDiff.spaces_changed(ids)
	if spaces:
		# A tile shown on the corners of what the fog shows may take them in with it: the fog worked out again.
		if policy.enabled:
			var old_poses: Array = record["tile_transforms"]
			var old_hidden: Dictionary = record["fogged_tiles"]
			var owned: Dictionary = record["tile_indices"]
			for space: StringName in owned:
				if old_hidden.has(space):
					continue
				for index: int in owned[space]:
					var tile: Transform3D = old_poses[index]
					var extent: Vector3 = GroundModel.half_extent(tile)
					refog = refog or on_edge(tile.origin - extent, tile.origin + extent, shown_low, shown_high)
		var made: Dictionary = make_tiles(catalogue, _kept_origin, MapLayout.WORLD, 0, Vector3.INF, -Vector3.INF)
		record["tiles"] = made["tiles"]
		record["tile_indices"] = made["tile_indices"]
		record["tile_transforms"] = made["tile_transforms"]
		record["tiles_minimum"] = made["minimum"]
		record["tiles_maximum"] = made["maximum"]
		var fresh_fog_tiles: Dictionary[StringName, bool] = {}
		record["fogged_tiles"] = fresh_fog_tiles
		if drawn:
			var no_tiles: Dictionary[StringName, bool] = {}
			hidden_tiles = no_tiles
		# The new tiles all shown: those whose way in is not known hidden, as fog() hides them.
		if policy.enabled and not refog:
			fog_spaces(record, catalogue, (record["tile_indices"] as Dictionary).keys(), {})
	var low: Vector3 = rooms_low.min(record.get("tiles_minimum", Vector3.INF))
	var high: Vector3 = rooms_high.max(record.get("tiles_maximum", -Vector3.INF))
	if low == Vector3.INF:
		low = Vector3.ZERO
		high = Vector3.ZERO
	record["full_minimum"] = low
	record["full_maximum"] = high
	if refog:
		record["fog_revision"] = -1
	else:
		settle_corners(record, policy)
	ground_version += 1
	record["ground_version"] = ground_version
	# Unknown: a level 0 made afresh after this moves ground_version on whatever it holds.
	_ground_digest = 0
	_kept_version = layout.version
	_kept_layout = layout
	_kept_overlay = overlay
	_ground_overlay = snapshot_overlay(overlay)
	adopt_rooms_on(catalogue, before_version, left, joined)
	if drawn:
		adopt(record)
		apply_discovery(catalogue)
	else:
		# The batch drawn is another level's, made for the layout before: made again when next asked for. The ground
		# floor drawn under a storey meanwhile: its tiles may be new, its fog to be worked out.
		_drawn_stale = built
		show_ground_below()
	level0_adopts += 1
	last_adopt_us = Time.get_ticks_usec() - started
	return {"rooms": named, "left": left, "joined": joined, "spaces": spaces, "layout": before}

## Whether a box lies on the edge of the box `low`..`high` (or outside it) across the ground: the box may have held it
## out that far. Not up and down, where every tile of a level stands at its one height.
static func on_edge(box_low: Vector3, box_high: Vector3, low: Vector3, high: Vector3) -> bool:
	return box_low.x <= low.x or box_low.z <= low.z or box_high.x >= high.x or box_high.z >= high.z

## The corners a kept batch shows (fog()'s end): the level's with Discovery mode off, what is discovered with it on.
static func settle_corners(record: Dictionary, policy: DiscoveryPolicy) -> void:
	if not policy.enabled:
		record["minimum"] = record["full_minimum"]
		record["maximum"] = record["full_maximum"]
	elif record["low"] == Vector3.INF:
		record["minimum"] = Vector3.ZERO
		record["maximum"] = Vector3.ZERO
	else:
		record["minimum"] = record["low"]
		record["maximum"] = record["high"]

## A kept batch made room for `count` instances, what it draws kept: its buffer copied whole where the renderer gives it
## back (setting instance_count empties it), else -- the headless renderer keeps none -- every room set again from the
## record, fogged and hidden as it was. The instances past the old end are zeros, which draw nothing.
func grow_level(record: Dictionary, catalogue: MapCatalogue, count: int, drawn: bool) -> void:
	var batch: MultiMesh = record["multimesh"]
	var old: int = batch.instance_count
	var stride: int = 12 + (4 if batch.use_colors else 0) + (4 if batch.use_custom_data else 0)
	var data: PackedFloat32Array = batch.buffer
	batch.instance_count = count
	if old > 0 and data.size() == old * stride:
		data.resize(count * stride)
		batch.buffer = data
		return
	var indices: Dictionary = record["indices"]
	var poses: Array = record["transforms"]
	var colours: PackedColorArray = record["colours"]
	var roads: PackedColorArray = record["roads"]
	var secret: Dictionary = record["secret_roads"]
	var hidden: Dictionary = record["fogged"]
	var none := Basis.from_scale(Vector3.ONE * 0.000001)
	for id: String in indices:
		var slot: int = indices[id]
		var pose: Transform3D = poses[slot]
		if hidden.has(id) or (drawn and hidden_ids.has(id)):
			pose.basis = none
		batch.set_instance_transform(slot, pose)
		batch.set_instance_color(slot, colours[slot])
		batch.set_instance_custom_data(slot, known_roads(catalogue, id, roads[slot]) if secret.has(id) else roads[slot])
	count_grow += 1

## How many times a kept level 0's batch was grown the slow way (grow_level()): the tests.
var count_grow: int = 0

## rooms_on()'s level 0 kept up with the rooms that left it and came onto it (adopt_layout()), in the map's order
## (room_ranks()), where it was sorted for the layout before; the other levels are sorted again when asked for.
func adopt_rooms_on(catalogue: MapCatalogue, before_version: int, left: PackedStringArray, joined: PackedStringArray) -> void:
	var layout: MapLayout = catalogue.layout
	if not (is_same(catalogue, _level_rooms_of) and _level_rooms_version == before_version and _level_rooms.has(0)):
		_level_rooms_version = -1
		_level_rooms_partial = false
		return
	var list: PackedStringArray = _level_rooms[0]
	if not left.is_empty():
		var gone: Dictionary[String, bool] = {}
		for id: String in left:
			gone[id] = true
		var kept: PackedStringArray = []
		for id: String in list:
			if not gone.has(id):
				kept.append(id)
		list = kept
	var ranks: Dictionary[String, int] = room_ranks(catalogue)
	for id: String in joined:
		var rank: int = ranks[id]
		var low: int = 0
		var high: int = list.size()
		while low < high:
			var middle: int = (low + high) >> 1
			if ranks[list[middle]] < rank:
				low = middle + 1
			else:
				high = middle
		list.insert(low, id)
	_level_rooms.clear()
	_level_rooms[0] = list
	_level_rooms_version = layout.version
	_level_rooms_partial = true

func sync_details(views: Dictionary[String, MapRoomView]) -> void:
	for id: String in hidden_ids.keys():
		if not views.has(id):
			if not fogged.has(id):
				multimesh.set_instance_transform(indices[id], transforms[indices[id]])
			hidden_ids.erase(id)
			detail_revision += 1
	for id: String in views:
		if indices.has(id) and not hidden_ids.has(id):
			var pose: Transform3D = transforms[indices[id]]
			pose.basis = Basis.from_scale(Vector3.ONE * 0.000001)
			multimesh.set_instance_transform(indices[id], pose)
			hidden_ids[id] = true
			detail_revision += 1

## The same as sync_details() for only these rooms, the ones that came into the window or left
## it: what a step or a streamed room costs, instead of a pass over every room built.
func sync_rooms(views: Dictionary[String, MapRoomView], ids: Array[String]) -> void:
	for id: String in ids:
		if not indices.has(id):
			continue
		if views.has(id) and not hidden_ids.has(id):
			var pose: Transform3D = transforms[indices[id]]
			pose.basis = Basis.from_scale(Vector3.ONE * 0.000001)
			multimesh.set_instance_transform(indices[id], pose)
			hidden_ids[id] = true
			detail_revision += 1
		elif not views.has(id) and hidden_ids.has(id):
			if not fogged.has(id):
				multimesh.set_instance_transform(indices[id], transforms[indices[id]])
			hidden_ids.erase(id)
			detail_revision += 1

## The room grid on the tiles; `soft` fainter (FEAT.385: the tiles are rooms' already, so soft only lowers it).
func set_grid(value: bool, soft: bool = false) -> void:
	material.set_shader_parameter("grid_enabled", value)
	material.set_shader_parameter("grid_soft", soft)

## How dark the level is drawn, and from where.
##
## The batch is unshaded, so nothing the sky does to the lights reaches it and it would
## stay a bright plan of the country while the rooms around the character went black.
## `reach` follows the zoom: close in the eye stops a few rooms away, and the whole-map
## view still shows the whole map.
func set_darkness(value: float, focus: Vector3, reach: float) -> void:
	material.set_shader_parameter("darkness", value)
	material.set_shader_parameter("focus", Vector2(focus.x, focus.z))
	material.set_shader_parameter("reach", maxf(reach, 1.0))

## The open sky's light on the country: the hour and the weather, which reach the lit rooms
## through the sun and the ambient and reach this batch only as a colour. See MapLighting.tint().
func set_tint(value: Color) -> void:
	material.set_shader_parameter("sky_tint", Vector3(value.r, value.g, value.b))

## The light the rooms are lit by (MapLighting.flat_light()), for the tiles to be lit as the rooms near
## them and the land under them are: wholly while the land is drawn -- the world's own levels -- and not
## at all under the ground, where the tiles keep their colour and the darkness alone dims them.
func set_light(light: Dictionary, share: float) -> void:
	apply_light(material, light, share)

## Hands a material that includes world_surface.gdshaderinc the rooms' light, at `share` of its colour.
static func apply_light(target: ShaderMaterial, light: Dictionary, share: float) -> void:
	target.set_shader_parameter("lit_ambient", light["ambient"])
	target.set_shader_parameter("lit_sun", light["sun"])
	target.set_shader_parameter("lit_sun_way", light["way"])
	target.set_shader_parameter("lit_split", light["split"])
	target.set_shader_parameter("lit_share", share)
