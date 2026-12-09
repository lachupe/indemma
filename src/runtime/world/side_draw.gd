class_name SideDraw
extends WindowHook
## Draws the pieces the bake placed on the sides of the world (borders design 2026-11-03, sections 7-9, slice P1.6; FEAT.67): the closed
## courses and openings of data/world/side_pieces.bin (SidePieces), one MultiMesh a stand-in mesh per 16-unit part of a 64-unit tile (PART), built a few a frame for the tiles
## round the player and freed past them. The bake decided and placed every piece; this only draws. There is no per-room branch
## (tests/side_draw_smoke.gd, T4): the edge key of a piece is not even looked at here.
##
## Meshes (design section 9): StandIns' rock, log, wall, fence, mound, reed, snow and ice; the forest's own tree models for a tree
## (TREES: the kit trees the forest band and the band growth plant, in the band's palette, one MultiMesh a model, a piece's model
## picked by a hash of its place, scaled evenly to its height as the forest scales its trees) and a box for the small frame parts. A piece's colour is the instance colour (the stand-ins are white), its size the bake's
## footprint diameter and height. Small pieces (SMALL) are drawn only as far as their size allows (DrawReach.decor()), unless the bake
## keeps them far (FIX.505).
##
## What it covers: SidePieces.draws(), closed courses and, since FEAT.67 P2.2 S2, an opening's enclosure, frame, lintel, ford and mouth; since S3.3
## B1 a cave's kit walls on the land (mesh "kit:...", SideKitDraw: the kit's own files, faded between the camera and the player as room walls are).
## RoomBuild.drawn_by_bake() tells the old per-room builders (RoomSides.build_side()) to stand down on the same edges; the door's leaf
## is the room's, hung in the bake's gap (SidePieces.entrance_of()).
## The distance dial (FEAT.294, FEAT.296): a course's pieces get lower far from the figure, in the shader, by their custom data (SideDial).
## PERF.14: a tile is posed on a worker (tile_job() on the main thread: what shows and snapshots; pose_tile() there: the poses and the
## MultiMesh buffers; take_tile() back here a few a frame: the nodes, banks and kit walls). build_tile() runs the same three at once.

## The mesh names of the file and the StandIns kind that stands for each; "" is a made-here shape (box).
const KIND_OF: Dictionary[String, String] = {
	"rock": "rock", "stone": "rock", "rubble": "rock", "log": "log", "wall": "wall", "fence": "fence_post_rail", "mound": "mound",   # "mound" is listed for tests/side_draw_smoke.gd; it is drawn by BankMesh, never as a stand-in (mesh_of())
	"tuft": "mound", "reed": "reed", "snow": "snow", "ice": "ice", "tree": "", "post": "", "lintel": "", "step": "", "cobble": "",
	"recess": "", "mouth": "", "scree": "rock", "thicket": "mound", "lip_crag": "rock", "crown": "", "limb": "", "block": "",
	"wall_broken": "wall", "fence_fallen": "fence_post_rail", "ruin_run": "wall", "ruin_breach": "wall", "ruin_run_numenorean": "wall",
}
## The file's mesh names drawn with a model of their own, by the kit pieces (NatureKit.has()) that draw them; a name whose pieces are not
## installed keeps its stand-in (KIND_OF). The models of the urgent batch of 2026-11-06 (FEAT.178): crest-overhang-crag for a ridge lip's crags.
## PERF.35, the model set of 2026-11-21 (data/props/meshy_kits/models-1121.json): the forest edge's thicket (dense and open, in place of
## forest-edge-thicket-dark), the tussock for a tuft, the fallen log, the boulder, angular rock and slab for a rock, the fieldstones for a stone
## and rubble, the scree heap, the split-rail and wattle runs for a fence. Each is scaled to the piece's footprint and height by its own bounds,
## its foot at the piece's ground, in its own materials (no instance colour). A name with several models draws one of them by a hash of the
## piece's place (variant_of()); a long piece (LINEAR) by its edge, so one side's fence is one kind of fence.
## MODEL_TRIAL_ENV ("lip_crag=night_crag_foot,post=...") swaps others in for a capture by hand, before a piece has records of its own.
const MODEL_OF: Dictionary[String, Array] = {
	"lip_crag": ["urgent_crest_overhang_crag"], "thicket": ["m1121_thicket_dense", "m1121_thicket_open"],
	"step": ["urgent_trail_step_module"],   # P1.8: a made way's tread
	"tuft": ["m1121_tussock"], "log": ["m1121_log_fallen"],
	"rock": ["m1121_boulder", "m1121_rock_angular", "m1121_rock_slab"], "stone": ["m1121_stones"], "rubble": ["m1121_stones"],
	"scree": ["m1121_scree"],
	# a side of ice (bake/side_pieces.py SPEC "ice": "ice-filled cracks", glaciers) is the glacier-ice mound model, long along the side; its
	# stand-in was a cluster of flat pale boxes that read as untextured white cubes on the mountains (beside the Troll Caves, 2026-11-24).
	# Twice: the first stretched to the piece's height (tall bright shards), the second its low, darker look (LOW_LOOK)
	"ice": ["mapedit_ice_mound", "mapedit_ice_mound"],
	"fence": ["m1121_fence_split_rail", "m1121_fence_split_rail", "m1121_fence_split_rail", "m1121_fence_wattle"],
	# FEAT.318: the desolation models (data/props/meshy_kits/desolation-models-1119.json): a ruined room's broken field wall, a desolated
	# room's fallen fence panel, a ruin course's standing stretch (the Mannish run, its breach beside an exit, the Numenorean run)
	"wall_broken": ["desolation_models_dry_stone_field_wall_broken"], "fence_fallen": ["desolation_models_post_rail_fence_fallen"],
	"ruin_run": ["desolation_models_ruin_wall_mannish_run"], "ruin_breach": ["desolation_models_ruin_wall_mannish_breach"],
	"ruin_run_numenorean": ["desolation_models_ruin_wall_numenorean_run"],
	# FIX.629: a town's wall and a building's back wall (SPEC "town_wall", "building_back") are the stone town-wall module, not the stand-in's
	# stacked pale blocks (the white boxes either side of the Fallen Inn's yard way, 4724, showcase 2026-11-24)
	"wall": ["urgent_town_wall_stone_module"],
}
## The model a piece that closes its side draws (SidePieces' closes bit), by its number in MODEL_OF: the dense thicket, never the open one whose
## stems the eye sees through (MAPEDIT.407, 11426 south: "separate bushes with see-through gaps" on a side with no exit).
const CLOSED_MODEL: Dictionary[String, int] = {"thicket": 0}
## What joins a mesh name and its model's number in a layer's key (variant_of()).
const VARIANT: String = "#"
const MODEL_TRIAL_ENV: String = "INDEMMA_SIDE_MODELS"
## The file's meshes drawn with a model of leaves, which open where they stand in front of the room the figure is in as trees do (leaves()):
## the forest edge's thicket stood round the Animal Pen's ridge and hid the figure (MAPEDIT.877).
const LEAFY: PackedStringArray = ["thicket"]
## The forest's tree models a "tree" piece is drawn as: the broadleaves (BandGrowth.BAND_BROADLEAVES' first four) three times in four, a
## conifer of BAND_CONIFERS' first three the fourth. A tree has no hide distance of its own (ranged()): it is drawn as far as its tile is
## built (REACH, from the figure's room). Until FIX.552 it ended 120 units from the CAMERA, which in third person stands up to 1.4 times the
## camera size behind the figure: zooming out from 60 to 100 took a side's whole wood away, tile by tile, among the rooms' own trees that the
## distance dial keeps (the user at 11836, 2026-11-17: "Suddenly big trees disappear and you see very small ones").
const TREES: Array[String] = ["tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
	"tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
	"tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d", "tree_pine", "tree_pine_b", "tree_pine_c", "tree_pine"]
## Undergrowth (bramble, thicket, hedge, tussock) is drawn no darker than this value (HSV): the bake's dark leaf colours read black from above;
## and no more saturated than UNDERGROWTH_SATURATION, so the lift makes no bright lime of a dark green (trial 7, the user: muted Tolkien look).
const UNDERGROWTH: PackedStringArray = ["tuft", "thicket"]
const UNDERGROWTH_VALUE: float = 0.46
const UNDERGROWTH_SATURATION: float = 0.32
## Meshes drawn long along the piece's yaw (their footprint diameter is their length).
const LINEAR: PackedStringArray = ["wall", "fence", "log", "limb", "wall_broken", "fence_fallen", "ruin_run", "ruin_breach", "ruin_run_numenorean"]
## S3.1: a crown (a leaf clump, TerrainDressing.crown_mesh(), fitted by its bounds) and a limb (a bark cylinder along x, its length the footprint
## diameter, its height and, by THIN, its depth the bark's thickness) stand lifted at the platform; their z is their middle, as the mesh is centred.
## The limb's colour is the bake's piece colour.
## A doorway's frame parts drawn as a thin box (FEAT.67 P2.2 S2): their footprint diameter is their length along the yaw (the side's
## line), this their depth across it in units: a lintel is a beam over the gap, a mouth's recess a dark sheet behind it, not a block.
const THIN: Dictionary[String, float] = {"lintel": 0.35, "recess": 0.08, "limb": 0.38}
## The pieces of a tree room's canopy (bake/side_canopy.py): its leaf clumps and the limb along each side. Drawn as one, through the leaves'
## material (canopy_material()): left out together where they stand between the camera and the figure's room. A limb drawn in the plain
## material stayed where its crowns were left out, and floated across the room as a bare brown bar (MAPEDIT.881: 2734 and 2735, stacked up
## the tree over 2733, beside 2736).
const CANOPY_PIECES: PackedStringArray = ["crown", "limb"]
## A ruin wall model drawn this many times deeper than its length scales it (the user, 2026-11-19, 13903: "darker and heavier"): the run keeps its length
## (runs still butt), gains mass across the line; the darker stone is the catalogue's `gain` (NatureKit.darkened()). Less than 1: a long
## model kept long (the ice mound, 1 : 0.52 in plan), not squeezed to a square.
const DEEPER: Dictionary[String, float] = {"ruin_run": 1.6, "ruin_breach": 1.6, "ruin_run_numenorean": 1.4, "ice": 0.6}
## A model of MODEL_OF drawn in its own proportions, not stretched to the piece's height (scaled evenly to its footprint, never taller than the
## stretched one, DEEPER left out), and toned by the colour given (Palette.shade(), LOW_SATURATION): {mesh name: {model's number: tone}}. The
## user, 2026-11-24: icy mountain sides keep both looks, tall bright ice shards and low old glacier ice, greyer blue, by a piece's place.
const LOW_LOOK: Dictionary[String, Dictionary] = {"ice": {1: Color(0.5, 0.56, 0.64)}}
const LOW_SATURATION: float = 0.65
## Small pieces: drawn only as far as their size allows (DrawReach.decor(); design section 8), but those the bake keeps far (SidePieces.CLOSES_BIT: a piece that closes its
## side, and every piece of a side with no exit) show at every distance a tile is built at, so a closed side looks the same at every zoom
## (FIX.505, the user at 116931, 117223 and 5806, 2026-11-14; decided by Fable, 2026-11-14). Trees, reeds and tufts close nothing (bake/side_sparse.py MESHES, FIX.496b): they keep their ranges.
const SMALL: PackedStringArray = ["stone", "tuft", "rubble", "step", "cobble", "scree"]
## A tile's pieces are drawn in PARTS x PARTS parts, PART units square (build_tile()): what Godot culls and takes a far level by.
const PARTS: int = 4
const PART: float = SidePieces.TILE / PARTS
const CLOSING: String = ":closes"
## Tiles built at most in a frame, and how far from the player (units) tiles are drawn, by the Graphics dialog's small-prop detail.
const TILES_PER_FRAME: int = 2
const REACH: Dictionary = {"near": 130.0, "normal": 190.0, "far": 250.0}
const KEEP_MARGIN: float = 64.0
## The prefixes of _facts' names (learn()).
const FACT_FILE: String = "file:"
const FACT_TREE: String = "tree:"
## The workers' owner in _jobs, the tiles taken up at most in a frame, and how many asked a tile build_near() may build in a frame.
const JOBS: StringName = &"side_tiles"
const TAKEN_A_FRAME: int = 2
const ASKED_PER_TILE: int = 3

var shown: bool = true
## A detail word of REACH to use in place of the Graphics dialog's (tests and probes); "" reads the dialog's.
var detail: String = ""
var pieces: SidePieces = null
## Tiles built: their node, by key_of(): (frame, storey, tx, ty), the frame an index into SidePieces.frames (0 the world: its land at storey 0, its rooms off it at theirs).
## The tiles of a frame put away stay built and hidden (the frame cache's rule) until FrameCache.released names the frame.
var built: Dictionary[Vector4i, Node3D] = {}
var instances: int = 0
var layers: int = 0
## The map whose Discovery rule decides which pieces show (null: all show), the revisions of it the tiles were built for, and per tile the
## record indexes then shown.
var catalogue: MapCatalogue = null
var _policy: DiscoveryPolicy = null
var _map_revision: int = -1
var _sight_revision: int = -1
var _seen: Dictionary[String, bool] = {}
## The room the body stands in, as far as which of a miniature's storeys are drawn with it (SidePieces.drawn_with()), and the key of that answer:
## the miniature and its storey the body stands on, "" outside any, "-" before the first.
var _body: String = ""
var _body_key: String = "-"
var _here := Vector2(INF, INF)   # the point build_near() builds round (units of the frame drawn), and its reach
var _reach: float = 0.0
var _shown: Dictionary[Vector4i, PackedInt32Array] = {}
## The frame drawn (an index into SidePieces.frames, -1 where the file has none) and the storeys of it drawn (MapWindow.storeys_drawn()).
var _frame: int = 0
var _storeys: Array[int] = [0]
var _by_frame: Dictionary = {}   # frame index -> Array[Vector4i], the keys of pieces.frame_tiles
## The tiles holding a piece on a room's edge, indexed once for each pieces table. Discovery and storey changes use it instead of
## walking every record in every built tile.
var _indexed_pieces: SidePieces = null
var _tiles_by_room: Dictionary = {}   # room id -> Dictionary[Vector4i, bool]
var _source: Object = null
var _origin := Vector3i(1 << 30, 0, 0)
var _meshes: Dictionary[String, Mesh] = {}
## The mesh facts workers pose pieces by (learn()), by name: a file mesh name under FACT_FILE, a tree's height under FACT_TREE, a layer
## mesh under its own name. Cleared with _meshes.
var _facts: Dictionary = {}
## PERF.14: build_near() and rebuild_tiles() pose their tiles on workers (pose_tile()) and take them up a few a frame, a rebuilt tile's
## old node shown until its new one comes; false (a drawer made by a test or tool) builds them on the main thread in the call (build_tile()).
## The window's drawer sets it (MapWindow).
var async: bool = false
var _jobs := JobQueue.new()
var _asked: Dictionary[Vector4i, bool] = {}
## The built tiles asked again (rebuild_tiles()): their node stays until the worker's new one is taken up.
var _rebuild: Dictionary[Vector4i, bool] = {}
var _kits := SideKitDraw.new()   # the kit walls' meshes and materials, made once per drawer
var _shell := CaveShellDraw.new()   # FEAT.212 POC: the bake's cave shells
## The Trees row the tiles were built for and the kit's trees swapped in (NatureKit.trial_looks(), read again only when
## the row changes, as MapFiller does for the forest band).
var _trees_seen: String = "-"
var _looks: Dictionary = {}
var _material: Material = null

func _init() -> void:
	name = "SideDraw"
	add_child(_shell)

## Hears the window's frame cache let a frame go: its tiles are freed (the only time a frame put away loses them but for a new piece table).
func attach(to: MapWindow) -> void:
	super.attach(to)
	to.cache.released.connect(on_released)

func _exit_tree() -> void:
	forget_asked()
	_jobs.drain(false)

func on_released(frame: StringName, _storey: int) -> void:
	_shell.forget(str(frame))
	var at: int = pieces.frames.find(str(frame)) if pieces != null else -1
	if at <= 0:
		return
	for key: Vector4i in built.keys():
		if key.x == at:
			free_tile(key)

func _process(_delta: float) -> void:
	FrameBudget.begin(&"side_draw")
	var window: MapWindow = attached
	if window != null and window.catalogue != null and window.overlay != null:
		FrameBudget.begin(&"side_draw.table")
		var ways: BakedEdges = BakedEdges.of(window.catalogue)
		var table: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
		FrameBudget.end(&"side_draw.table")
		FrameBudget.begin(&"side_draw.index")
		take_pieces(table)
		FrameBudget.end(&"side_draw.index")
		catalogue = window.catalogue
		FrameBudget.begin(&"side_draw.trees")
		follow_trees()
		FrameBudget.end(&"side_draw.trees")
		visible = shown and window.details_shown
		if visible and pieces != null:
			FrameBudget.begin(&"side_draw.place")
			follow_frame(pieces.frames.find(str(window.active_frame)), window.storeys_drawn())
			follow_origin(window.origin)
			FrameBudget.end(&"side_draw.place")
			FrameBudget.begin(&"side_draw.shell")
			pieces.use_shells(CaveShellFile.of(window.catalogue))
			var here: Vector3 = window.center(window.current) if window.catalogue.rooms.has(window.current) else Vector3.ZERO
			_shell.follow(pieces.shells(), str(window.active_frame), window.storeys_drawn(), window.origin, here, window)
			_shell.cut_holes(window.views, window.to_global(here))
			_shell.follow_cells(window.catalogue)
			if window.catalogue.rooms.has(window.current):
				_shell.clear_to(window.to_global(here) + Vector3.UP)
			FrameBudget.end(&"side_draw.shell")
			FrameBudget.begin(&"side_draw.follow")
			follow_discovery()
			follow_body(window.current)
			follow_inside(window.inside_room())
			FrameBudget.end(&"side_draw.follow")
			build_near(Vector2(here.x + _origin.x * Grid.SIZE, -here.z + _origin.y * Grid.SIZE), TILES_PER_FRAME)
			FrameBudget.begin(&"side_draw.fade")
			var fade: WallFade = window.wall_fade
			var camera: Camera3D = fade.last_camera if fade != null and is_instance_valid(fade.last_camera) else null
			var key: Array = fade_key(camera, fade.last_focus if camera != null else Vector3.ZERO, window.transparent_walls, here, window.current)
			if key != _fade_key:
				_fade_key = key
				if camera != null:
					if SideKitDraw.fade(built, camera, fade.last_focus, window.transparent_walls, fade.kit_faded_rooms, window.catalogue.layout):
						fade.kit_walls_changed()   # a room's kit wall faded or came back: its lid is looked at again
				if window.catalogue.rooms.has(window.current):
					SideKitDraw.fade_over(built, window.to_global(here))   # a gate tower the body stands in (FIX.540)
			FrameBudget.end(&"side_draw.fade")
	FrameBudget.end(&"side_draw")

## What the kit walls were last faded for (fade_key()): while it stays the same nothing is looked at again, so that a
## still view does not walk every wall of every tile each frame (PERF.53: a still frame's work on the user's machine).
var _fade_key: Array = []
## Counts every tile built or freed: a part of fade_key(), as a tile replaced under the same key is new walls.
var _tiles_version: int = 0

## What the walls' fade depends on: the camera's place and lens, the body's point and room, the see-through switch,
## the frame, storeys and origin drawn, and the tiles built.
func fade_key(camera: Camera3D, focus: Vector3, transparent: bool, here: Vector3, room: String) -> Array:
	var lens: Array = [camera.global_transform, camera.projection, camera.size, camera.fov] if camera != null else []
	return [lens, focus, transparent, here, room, _frame, _storeys, _origin, _tiles_version]

## The frame drawn and its storeys: the tiles of that frame and of those storeys show, every other tile built stays hidden. The world is
## frame 0: its land's storey 0 and a storey off it (a cellar, a cave under the land, an attic: FEAT.67 S4 B2) while the window draws them
## (B8: standing in a cave under the land, the land's pieces hide as the land's rooms do, and show again going up; tiles are hidden, kept). -1 is a frame the file knows nothing of.
func follow_frame(frame: int, storeys: Array[int]) -> void:
	_frame = frame
	_storeys = storeys.duplicate()
	for key: Vector4i in built:
		built[key].visible = key.x == _frame and key.y in _storeys

## Takes the window's origin: every tile built is placed anew.
func follow_origin(origin: Vector3i) -> void:
	if origin == _origin:
		return
	_origin = origin
	for tile: Vector4i in built:
		built[tile].position = tile_position(tile)

## The key of the world's tile `tile`.
static func key_of(tile: Vector2i, frame: int = 0, storey: int = 0) -> Vector4i:
	return Vector4i(frame, storey, tile.x, tile.y)

## The records (first, count) of the tile `key`, from the world's table or a frame's.
func span_of(key: Vector4i) -> Vector2i:
	return span_in(pieces, key)

## span_of() in `pieces`, any thread.
static func span_in(table: SidePieces, key: Vector4i) -> Vector2i:
	if key.x == 0 and key.y == 0:
		return table.tiles.get(Vector2i(key.z, key.w), Vector2i.ZERO)
	return table.frame_tiles.get(key, Vector2i.ZERO)

## The keys of the tiles of frame `frame` the file has: the world's land's at storey 0 and its storeys off it, a frame's, from their rows.
func keys_of(frame: int) -> Array:
	if _by_frame.is_empty():
		for key: Vector4i in pieces.frame_tiles:
			if not _by_frame.has(key.x):
				_by_frame[key.x] = []
			(_by_frame[key.x] as Array).append(key)
	if frame == 0:
		var all: Array = (_by_frame.get(0, []) as Array).duplicate()
		for tile: Vector2i in pieces.tiles:
			all.append(key_of(tile))
		return all
	return _by_frame.get(frame, [])

## The kit's trees follow the Trees row as the forest band's do (MapFiller): on a change the looks are read again and the tiles rebuilt.
func follow_trees() -> void:
	var trees: String = GraphicsSettings.live_tree_kit() + "|" + OS.get_environment(NatureKit.TREE_TRIAL_ENV)
	if trees == _trees_seen:
		return
	if _trees_seen != "-" and trees.get_slice("|", 0) != _trees_seen.get_slice("|", 0):
		NatureKit.forget_made()   # the level moved: its models from now on
	_trees_seen = trees
	_looks = NatureKit.trial_looks()
	_meshes.clear()
	_facts.clear()
	clear()

## Takes the pieces of the map's edge table; other pieces drop the tiles built.
func take_pieces(wanted: SidePieces) -> void:
	if is_same(wanted, pieces):
		return
	clear()
	pieces = wanted
	_by_frame.clear()
	_indexed_pieces = null
	_tiles_by_room.clear()
	index_pieces()

## Builds the room -> tiles index once for the pieces table. An edge can have many records in one tile; the dictionary keeps its tile once.
func index_pieces() -> void:
	if is_same(_indexed_pieces, pieces):
		return
	_indexed_pieces = pieces
	_tiles_by_room.clear()
	if pieces == null:
		return
	for tile: Vector2i in pieces.tiles:
		index_span(key_of(tile), pieces.tiles[tile])
	for tile: Vector4i in pieces.frame_tiles:
		index_span(tile, pieces.frame_tiles[tile])

func index_span(tile: Vector4i, span: Vector2i) -> void:
	for at: int in range(span.x, span.x + span.y):
		var edge: int = pieces.data.decode_u32(at * SidePieces.RECORD + 17)
		index_room_tile(pieces.room_a[edge], tile)
		index_room_tile(pieces.room_b[edge], tile)

func index_room_tile(room: String, tile: Vector4i) -> void:
	if room.is_empty():
		return
	if not _tiles_by_room.has(room):
		_tiles_by_room[room] = {}
	(_tiles_by_room[room] as Dictionary)[tile] = true

## Where the map's discovery changed since the tiles were built, builds again only tiles touching rooms whose drawn state may have changed.
## A configure (new knowledge or mode) rebuilds every built tile. A sight change with Discovery mode off updates the stamp and nothing else.
func follow_discovery() -> void:
	if pieces == null:
		return
	index_pieces()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue) if catalogue != null else null
	if policy == null:
		if _policy == null and _map_revision == 0 and _sight_revision == 0:
			return
		_policy = null
		_map_revision = 0
		_sight_revision = 0
		_seen.clear()
		pieces.forget_lit()
		rebuild_tiles(built.keys())
		return
	if is_same(policy, _policy) and policy.map_revision == _map_revision and policy.sight_revision == _sight_revision:
		return
	var whole: bool = not is_same(policy, _policy) or _map_revision < 0 or _map_revision < policy.configured_at
	var rooms: Dictionary[String, bool] = {}
	if not whole and policy.map_revision != _map_revision:
		for change: Array in policy.changes_since(_map_revision):
			rooms[str(change[2])] = true
	if not whole and policy.enabled and policy.sight_revision != _sight_revision:
		for room: String in _seen:
			if not policy.seen.has(room):
				rooms[room] = true
		for room: String in policy.seen:
			if not _seen.has(room):
				rooms[room] = true
	_policy = policy
	_map_revision = policy.map_revision
	_sight_revision = policy.sight_revision
	_seen = policy.seen.duplicate()
	if not whole and rooms.is_empty():
		return
	pieces.forget_lit()
	if whole:
		rebuild_tiles(built.keys())
		return
	var affected: Dictionary[Vector4i, bool] = {}
	for room: String in rooms:
		for tile: Vector4i in (_tiles_by_room.get(room, {}) as Dictionary):
			if built.has(tile):
				affected[tile] = true
	rebuild_tiles(affected.keys())

func _renew_tile(tile: Vector4i, id: int) -> void:
	var node: Node3D = built.get(tile)
	if node != null and node.get_instance_id() == id:
		rebuild_tiles([tile])

func rebuild_tiles(tiles: Array) -> void:
	forget_asked()   # a tile posed by a worker for the sight before this one is not taken up
	if async:
		for tile: Vector4i in tiles:
			if built.has(tile):
				_rebuild[tile] = true
		for tile: Vector4i in _rebuild:
			ask_tile(tile)   # those of an earlier change still waiting too, for what shows now
		return
	for tile: Vector4i in tiles:
		if built.has(tile):
			free_tile(tile)
			build_tile(tile)

## Where the body comes onto another storey of a miniature, or into or out of one, the tiles holding a wall of a miniature's room are built
## again: its storeys over the body's (or all but a cellar's own) are left out with their rooms (shows()).
func follow_body(body: String) -> void:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null:
		return
	var key: String = "%s:%d" % [layout.space_of(body), int(layout.lifted.subs[body])] if layout.lifted.subs.has(body) else ""
	if key == _body_key:
		return
	_body_key = key
	_body = body
	index_pieces()
	var affected: Dictionary[Vector4i, bool] = {}
	for room: String in layout.lifted.subs:
		for tile: Vector4i in (_tiles_by_room.get(room, {}) as Dictionary):
			if built.has(tile):
				affected[tile] = true
	rebuild_tiles(affected.keys())

## MAPEDIT.971: on a room change, a building model's kit walls show while the body is in one of its rooms and hide again outside
## (SideKitDraw.inside_shows()), as its model is taken off; tiles built later take the room from `_kits.here`. The rooms' door leaves in
## those walls' doorways (InsideOnly.tag_leaves()) follow on every call: a room built since has hung its leaf shown.
func follow_inside(room: String) -> void:
	if is_inside_tree():
		InsideOnly.follow(get_tree(), room)
	if room == _kits.here:
		return
	_kits.here = room
	SideKitDraw.follow_inside(built, room)

## Whether edge number `edge` shows: a closed course (SidePieces.draws()), lit under the Discovery rule, and of a room drawn with the body.
func shows(edge: int) -> bool:
	return pieces.closed[edge] == 1 and pieces.lit(edge, catalogue) and pieces.drawn_with(edge, catalogue, _body)

## The record indexes of `tile` that show now (shows()). Keeping identity, not only a count, makes a same-count sight swap checkable.
func shown_records(tile: Vector4i) -> PackedInt32Array:
	var span: Vector2i = span_of(tile)
	var records := PackedInt32Array()
	for at: int in range(span.x, span.x + span.y):
		var edge: int = pieces.data.decode_u32(at * SidePieces.RECORD + 17)
		if shows(edge):
			records.append(at)
	return records

## How many pieces of `tile` show now (shows()).
func shown_count(tile: Vector4i) -> int:
	return shown_records(tile).size()

## The record indexes the built tile currently holds, for checks that compare an incremental update with a fresh build.
func built_records(tile: Vector4i) -> PackedInt32Array:
	return _shown.get(tile, PackedInt32Array())

func clear() -> void:
	forget_asked()
	_rebuild.clear()
	_policy = null
	_map_revision = -1
	_sight_revision = -1
	_seen.clear()
	_body = ""
	_body_key = "-"
	for tile: Vector4i in built.keys():
		free_tile(tile)

## Where tile `tile` stands in the window: its south-west corner (world x east, y north in units; window z is south). A frame's pieces are
## off their storey's level (z in the file), so the tile stands that storey up; the world's land's z is absolute (its storey is 0), a world storey off it is off that level as a frame's (S4 B2).
func tile_position(tile: Vector4i) -> Vector3:
	return Vector3(tile.z * SidePieces.TILE - _origin.x * Grid.SIZE, (tile.y - _origin.z) * Grid.LEVEL_HEIGHT, -(tile.w * SidePieces.TILE - _origin.y * Grid.SIZE))

## Whether tiles are still out with a worker (asked, or rebuilt and not yet taken up): the world is not settled (HeadlessWorld.busy()).
func building() -> bool:
	return not _asked.is_empty() or not _rebuild.is_empty()

## Drops the workers' tiles not taken up yet: their results, made from what was shown before, are let go (JobQueue.bump()).
func forget_asked() -> void:
	_jobs.bump(JOBS)
	_asked.clear()

func reach_now() -> float:
	var word: String = detail if REACH.has(detail) else GraphicsSettings.live_prop_detail()
	return float(REACH.get(word, REACH["normal"]))

## Builds the nearest missing tiles of the frame drawn (its storeys drawn, in a frame) within reach of point `here` (units of that frame), at most
## `most`, and frees those of it well past it. The tiles of a frame put away are not looked at: they stay for its return.
func build_near(here: Vector2, most: int) -> void:
	var reach: float = reach_now()
	var half: float = SidePieces.TILE * 0.5
	FrameBudget.begin(&"side_draw.free")
	for tile: Vector4i in built.keys():
		if tile.x == _frame and centre_of(tile).distance_to(here) > reach + half * 1.5 + KEEP_MARGIN:
			free_tile(tile)
	FrameBudget.end(&"side_draw.free")
	if _frame < 0:
		return
	_here = here
	_reach = reach
	_jobs.poll(TAKEN_A_FRAME)
	if not async:
		var near: Array[Vector4i] = waiting()
		near.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return centre_of(a).distance_to(here) < centre_of(b).distance_to(here))
		for k: int in range(mini(most, near.size())):
			build_tile(near[k])
		return
	var missing: Array[Vector4i] = []
	for tile: Vector4i in waiting():
		if not _asked.has(tile):
			missing.append(tile)
	missing.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return centre_of(a).distance_to(here) < centre_of(b).distance_to(here))
	for k: int in range(mini(maxi(most * ASKED_PER_TILE - _asked.size(), 0), missing.size())):
		ask_tile(missing[k])

## Asks a worker to pose tile `tile` (PERF.14: tile_job() here, pose_tile() there, take_tile() back here in a later frame).
func ask_tile(tile: Vector4i) -> void:
	FrameBudget.begin(&"side_draw.ask")
	_asked[tile] = true
	_jobs.run(JOBS, _jobs.stamp(JOBS), SideDraw.pose_tile.bind(tile_job(tile)), took.bind(tile))
	FrameBudget.end(&"side_draw.ask")

## A worker's posed tile `tile` back on the main thread: built where it is still wanted (not built meanwhile, within reach, of the frame
## and storeys drawn); a job that met names it had no facts for is asked again once they are learnt.
func took(posed: Dictionary, tile: Vector4i) -> void:
	_asked.erase(tile)
	var again: bool = _rebuild.has(tile) and built.has(tile)   # a rebuild: the node is there, wherever it stands now
	if pieces == null or (not again and (built.has(tile) or tile.x != _frame or not tile.y in _storeys or not within_reach(tile))):
		return
	var names: PackedStringArray = posed["missing"]
	if not names.is_empty():
		FrameBudget.begin(&"side_draw.learn")
		learn(names)
		FrameBudget.end(&"side_draw.learn")
		ask_tile(tile)
		return
	if again:
		free_tile(tile)
	take_tile(tile, posed)

## The tiles of the frame drawn (of its storeys drawn, in a frame) within reach and not built yet.
func waiting() -> Array[Vector4i]:
	var missing: Array[Vector4i] = []
	for tile: Vector4i in drawn_keys():
		if not built.has(tile) and within_reach(tile):
			missing.append(tile)
	return missing

## The keys of the tiles the file has of the frame drawn: of its storeys drawn, in a frame.
func drawn_keys() -> Array[Vector4i]:
	var keys: Array[Vector4i] = []
	if _frame < 0 or pieces == null:
		return keys
	for tile: Vector4i in keys_of(_frame):
		if tile.y in _storeys:
			keys.append(tile)
	return keys

## The middle of tile `tile` (units of its frame).
static func centre_of(tile: Vector4i) -> Vector2:
	return Vector2((tile.z + 0.5) * SidePieces.TILE, (tile.w + 0.5) * SidePieces.TILE)

## Whether tile `tile` lies within the reach build_near() builds tiles in round the point it was last given.
func within_reach(tile: Vector4i) -> bool:
	return centre_of(tile).distance_to(_here) <= _reach + SidePieces.TILE * 0.75

func free_tile(tile: Vector4i) -> void:
	var node: Node3D = built.get(tile)
	if node == null:
		return
	for child: Node in node.find_children("*", "MultiMeshInstance3D", true, false):   # a kit edge's layers stand under its node (SideKitDraw)
		var layer := child as MultiMeshInstance3D
		if layer != null:
			instances -= layer.multimesh.instance_count
			layers -= 1
	instances -= int(node.get_meta(&"bank_pieces", 0))
	for holder: Node in node.get_children():
		if bool(holder.get_meta("faded", false)):
			if attached != null and attached.wall_fade != null:
				SideKitDraw.count_faded(holder, false, attached.wall_fade.kit_faded_rooms)   # its rooms' faded walls go with it
	built.erase(tile)
	_tiles_version += 1
	_shown.erase(tile)
	_rebuild.erase(tile)
	remove_child(node)
	node.queue_free()

## What a worker needs to pose tile `tile`'s drawn pieces (pose_tile()), made on the main thread (PERF.14): the records that show
## (shows(): the Discovery rule and the body's storey read the map, main-thread only) and are drawn as a layer piece (not a kit's module,
## not an earth bank, not in a cave shell's gap), and snapshots of what the worker reads: the mesh facts (_facts, copied: mesh_of() makes
## meshes on the main thread only), the distance dial's numbers, the kit trees' looks, the land under the tile (GroundHeight.frozen(), a worker's copy).
func tile_job(tile: Vector4i) -> Dictionary:
	var shown: PackedInt32Array = shown_records(tile)
	_shown[tile] = shown
	var records := PackedInt32Array()
	for at: int in shown:
		var mesh_name: String = pieces.meshes[pieces.data[at * SidePieces.RECORD]]
		if SideKitDraw.is_kit(mesh_name) or mesh_name == BankMesh.MESH:
			continue   # a kit's module: SideKitDraw.build(); an earth bank: one mesh a tile (bank_of())
		if pieces.shell_gap(pieces.data.decode_u32(at * SidePieces.RECORD + 17), tile.x):
			continue
		records.append(at)
	var ground: GroundHeight = catalogue.layout.ground if catalogue != null and catalogue.layout != null else null
	if ground == null or not ground.has_land() or tile.x != 0 or tile.y != 0:
		ground = null
	else:
		ground = ground.frozen()   # what a load of the land re-attaches in place stays out of the worker's copy
	return {"tile": tile, "pieces": pieces, "records": records, "banks": bank_records(tile), "facts": _facts.duplicate(true), "dial": DistanceDial.numbers(catalogue).duplicate(true),
		"looks": _looks.duplicate(true), "ground": ground}

## The facts a worker poses a piece by, by name (tile_job(), pose_tile()), made here on the main thread for the names a job missed:
## a file mesh name's models installed ({"models": [bool, ...], "modelled"}), a layer mesh's foot, fit, whether it is drawn in its own
## materials and in palette materials ({"shape": false} where no mesh draws it), a tree's height ({"height"}).
func learn(names: PackedStringArray) -> void:
	for fact: String in names:
		if _facts.has(fact):
			continue
		if fact.begins_with(FACT_FILE):
			var mesh_name: String = fact.trim_prefix(FACT_FILE)
			var models: Array = models_of(mesh_name)
			_facts[fact] = {"models": models.map(func(model: Variant) -> bool: return NatureKit.has(str(model))), "modelled": modelled(mesh_name),
				"closed": CLOSED_MODEL.has(mesh_name) and models.size() > int(CLOSED_MODEL[mesh_name]) and NatureKit.has(str(models[CLOSED_MODEL[mesh_name]]))}
		elif fact.begins_with(FACT_TREE):
			_facts[fact] = {"height": NatureKit.height_of(fact.trim_prefix(FACT_TREE))}
		else:
			var shape: Mesh = mesh_of(fact)
			var base: String = base_of(fact)
			var own: bool = NatureKit.is_tree(base) or modelled(base)
			_facts[fact] = {"shape": shape != null, "foot": shape.get_aabb().position.y if shape != null else 0.0,
				"fit": fit_of(base, shape) if shape != null else Vector2.ONE, "own": own,
				"palette": shape != null and DialRanks.palette_drawn(shape, null)}

## A tile's drawn pieces posed, on a worker (JobQueue's rules: only the job's snapshots; tile_job()): one layer a mesh and closing mark
## (variant_of()), each split into its PART parts as an instance buffer ready for MultiMesh.buffer (12 floats of the transform in the tile,
## then the colour where it is not drawn in its own materials, then the distance dial's custom data where it is dialled: SideDial.custom_of(),
## FEAT.296), and its far-level bias. {"missing": names the job had no facts for (learn(), then ask again), "layers": {key: {"own", "dialled",
## "count", "parts": {Vector2i: [PackedFloat32Array, count, bias]}}}}.
static func pose_tile(job: Dictionary) -> Dictionary:
	var tile: Vector4i = job["tile"]
	var table: SidePieces = job["pieces"]
	var facts: Dictionary = job["facts"]
	var dial: Dictionary = job["dial"]
	var looks: Dictionary = job["looks"]
	var ground: GroundHeight = job["ground"]
	var missing: Dictionary = {}
	var poses: Dictionary = {}
	var colours: Dictionary = {}
	var customs: Dictionary = {}
	var lines: Array = line_facts(table, tile)
	var acrosses: Dictionary = {}   # edge -> its line's across direction in the tile (SideDial.across_of())
	var land: Callable = land_of(ground, tile)
	for at: int in job["records"] as PackedInt32Array:
		var edge: int = table.data.decode_u32(at * SidePieces.RECORD + 17)
		var one: Dictionary = table.piece(Vector2i(tile.z, tile.w), at)
		var mesh_name: String = one["mesh"]
		var drawn: String = mesh_name   # the layer's mesh: mesh_name, or one of its models (variant_of())
		var local := Vector3(float(one["x"]) - tile.z * SidePieces.TILE, float(one["z"]), -(float(one["y"]) - tile.w * SidePieces.TILE))
		var basis: Basis
		var colour: Color = one["colour"]
		if mesh_name == "tree":
			# The classic tree of the place, or the kit's of its look while the kit-trees trial is on: the forest band's own swap.
			var classic: String = tree_of(float(one["x"]), float(one["y"]))
			mesh_name = NatureKit.trial_swap(looks, classic, int(floor(float(one["x"]) * 8.0)) * 7919 + int(floor(float(one["y"]) * 8.0)) * 104729)
			drawn = mesh_name
			var tree: Dictionary = facts.get(FACT_TREE + mesh_name, {})
			if tree.is_empty() or not facts.has(drawn):
				missing[FACT_TREE + mesh_name] = true
				missing[drawn] = true
				continue
			var rise: float = float(one["h"]) / maxf(float(tree["height"]), 0.001)
			basis = Basis(Vector3.UP, float(one["yaw"])).scaled(Vector3(rise, rise, rise))
			local.y -= ForestBand.SINK
		else:
			var file: Dictionary = facts.get(FACT_FILE + mesh_name, {})
			if file.is_empty():
				missing[FACT_FILE + mesh_name] = true
				continue
			drawn = variant_from(mesh_name, edge, float(one["x"]), float(one["y"]), bool(one.get("closes", false)), file)
			var layer: Dictionary = facts.get(drawn, {})
			if layer.is_empty():
				missing[drawn] = true
				continue
			if not bool(layer["shape"]):
				continue
			var fit: Vector2 = layer["fit"]
			var across: float = float(one["w"]) * fit.x
			var high: float = float(one["h"]) * fit.y
			# A thin frame part (THIN) is its footprint long along its yaw and THIN deep; any other piece as wide as long.
			var deep: float = float(THIN.get(mesh_name, 0.0)) * fit.x
			if not low_tone(drawn).is_empty():
				high = minf(across, high)   # LOW_LOOK: its own proportions
			elif DEEPER.has(mesh_name):
				deep = across * float(DEEPER[mesh_name])
			basis = Basis(Vector3.UP, float(one["yaw"])) * Basis.from_scale(Vector3(across, high, deep if deep > 0.0 else across))
			if bool(file["modelled"]):
				local.y -= float(layer["foot"]) * high   # the model's foot on the piece's ground
			elif mesh_name in UNDERGROWTH:
				colour = lifted_colour(colour)
		var closes: bool = bool(one.get("closes", false)) and mesh_name in SMALL
		var pose := Transform3D(basis, local)
		if not acrosses.has(edge):
			acrosses[edge] = SideDial.across_of(lines[0].get(edge, []))
		var custom: Color = SideDial.custom_of(dial, mesh_name, str(one["role"]), pose, float(land.call(local.x, local.z)), acrosses[edge],
			nearest(lines[1], Vector2(local.x, local.z)))
		_pose([poses, colours, customs], drawn + CLOSING if closes else drawn, pose, colour, custom)
	var made: Dictionary = {}
	if missing.is_empty():
		for key: String in poses:
			made[key] = layer_of(key, poses[key] as Array, colours[key] as Array, customs[key] as Array, facts.get(key.trim_suffix(CLOSING), {}) as Dictionary)
	return {"missing": PackedStringArray(missing.keys()), "layers": made,
		"bank": bank_of(table, tile, job["banks"] as Array, ground) if missing.is_empty() else [[], 0]}

## One layer of pose_tile(): its parts' instance buffers (FarLevels.cells_of(): Godot culls a MultiMesh and takes its far level by its
## whole box, so a tile's thicket drawn as one stood whole in the view where a corner of it did; Bree: 330 k of 494 k primitives drawn,
## some 40 k on screen). On the distance dial (SideDial) where a piece of it is and its material draws the dial: a stand-in in the
## dial's material, a model in palette materials.
static func layer_of(key: String, list: Array, colours: Array, customs: Array, fact: Dictionary) -> Dictionary:
	var mesh_name: String = base_of(key)
	var own: bool = bool(fact.get("own", false))
	var dialled: bool = customs.any(func(custom: Color) -> bool: return custom.g >= 0.5) and not (mesh_name in CANOPY_PIECES) \
		and (not own or bool(fact.get("palette", false)))
	var parts: Dictionary = {}
	var cells: Dictionary[Vector2i, Array] = FarLevels.cells_of(list.map(func(pose: Transform3D) -> Vector3: return pose.origin), PART, PARTS)
	for part: Vector2i in cells:
		var chosen: Array = cells[part]
		var stride: int = 12 + (0 if own else 4) + (4 if dialled else 0)
		var rows := PackedFloat32Array()
		rows.resize(chosen.size() * stride)
		var poses: Array = []
		var at: int = 0
		for k: int in chosen:
			var pose: Transform3D = list[k]
			poses.append(pose)
			var b: Basis = pose.basis
			# MultiMesh.buffer's rows: the basis by rows, each with its origin's part last
			rows[at] = b.x.x; rows[at + 1] = b.y.x; rows[at + 2] = b.z.x; rows[at + 3] = pose.origin.x
			rows[at + 4] = b.x.y; rows[at + 5] = b.y.y; rows[at + 6] = b.z.y; rows[at + 7] = pose.origin.y
			rows[at + 8] = b.x.z; rows[at + 9] = b.y.z; rows[at + 10] = b.z.z; rows[at + 11] = pose.origin.z
			at += 12
			if not own:
				var colour: Color = colours[k]   # sRGB: the material converts (vertex_color_is_srgb), once
				rows[at] = colour.r; rows[at + 1] = colour.g; rows[at + 2] = colour.b; rows[at + 3] = colour.a
				at += 4
			if dialled:
				var custom: Color = customs[k]
				rows[at] = custom.r; rows[at + 1] = custom.g; rows[at + 2] = custom.b; rows[at + 3] = custom.a
				at += 4
		parts[part] = [rows, chosen.size(), FarLevels.bias_of(poses)]
	return {"own": own, "dialled": dialled, "count": list.size(), "parts": parts}

## What the distance dial asks of tile `tile`'s sides (SideDial): the places on the ground (x, z in the tile) of each side's course
## pieces in it, {edge: [Vector2, ...]}, and those of every opening's own part (SideDial.OPENING_ROLES) in it and its eight
## neighbours, so a wall coming up to its gate meets it across a tile's border.
static func line_facts(table: SidePieces, tile: Vector4i) -> Array:
	var courses: Dictionary = {}
	var openings := PackedVector2Array()
	var opening_roles: Dictionary = {}
	var course_roles: Dictionary = {}
	for k: int in range(table.roles.size()):
		if table.roles[k] in SideDial.OPENING_ROLES:
			opening_roles[k] = true
		elif table.roles[k] in SideDial.ROLES:
			course_roles[k] = true
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var key := Vector4i(tile.x, tile.y, tile.z + dx, tile.w + dy)
			var span: Vector2i = span_in(table, key)
			for at: int in range(span.x, span.x + span.y):
				var offset: int = at * SidePieces.RECORD
				var role: int = table.data[offset + 1] & SidePieces.ROLE_MASK
				var own: bool = dx == 0 and dy == 0
				if not opening_roles.has(role) and not (own and course_roles.has(role)):
					continue
				var place := Vector2((dx + table.data.decode_u16(offset + 2) / 65535.0) * SidePieces.TILE,
					-(dy + table.data.decode_u16(offset + 4) / 65535.0) * SidePieces.TILE)
				if opening_roles.has(role):
					openings.append(place)
				else:
					var edge: int = table.data.decode_u32(offset + 17)
					if not courses.has(edge):
						courses[edge] = []
					(courses[edge] as Array).append(place)
	return [courses, openings]

## How far `place` stands from the nearest of `points` (INF: none).
static func nearest(points: PackedVector2Array, place: Vector2) -> float:
	var best: float = INF
	for point: Vector2 in points:
		best = minf(best, point.distance_to(place))
	return best

static func _pose(into: Array, key: String, pose: Transform3D, colour: Color, custom: Color) -> void:
	for k: int in range(into.size()):
		if not (into[k] as Dictionary).has(key):
			into[k][key] = []
	(into[0][key] as Array).append(pose)
	(into[1][key] as Array).append(colour)
	(into[2][key] as Array).append(custom)

## Whether a tile's layer `key` (a key of poses_of()) is drawn only as far as its size allows (DrawReach.decor()): a small piece; never
## what closes its side (FIX.505), nor a tree (FIX.552).
static func ranged(key: String) -> bool:
	return base_of(key) in SMALL and not key.ends_with(CLOSING)

## The file's mesh name of a layer's key (poses_of()): without its closing mark and its model's number (variant_of()).
static func base_of(key: String) -> String:
	return key.trim_suffix(CLOSING).get_slice(VARIANT, 0)

## The layer's mesh of a piece of `mesh_name` on edge `edge` at world point (x, y): `mesh_name` where it has one model or none, else
## mesh_name, VARIANT and the number of its model (MODEL_OF), by a hash of the place (of the edge for a long piece), so a tile rebuilt
## draws the same.
static func variant_of(mesh_name: String, edge: int, x: float, y: float, closes: bool = false) -> String:
	var models: Array = models_of(mesh_name)
	return variant_from(mesh_name, edge, x, y, closes, {"models": models.map(func(model: Variant) -> bool: return NatureKit.has(str(model))),
		"modelled": modelled(mesh_name), "closed": CLOSED_MODEL.has(mesh_name) and models.size() > int(CLOSED_MODEL[mesh_name])
		and NatureKit.has(str(models[CLOSED_MODEL[mesh_name]]))})

## variant_of() from the file mesh's facts (learn()): which of its models are installed, whether it is modelled, whether its closing model is;
## any thread.
static func variant_from(mesh_name: String, edge: int, x: float, y: float, closes: bool, file: Dictionary) -> String:
	var installed: Array = file["models"]
	if installed.size() < 2 or not bool(file["modelled"]):
		return mesh_name
	if closes and bool(file["closed"]):
		return mesh_name + VARIANT + str(CLOSED_MODEL[mesh_name])
	var n: int = edge * 2654435761 if mesh_name in LINEAR else int(floor(x * 4.0)) * 73856093 ^ int(floor(y * 4.0)) * 19349663
	var at: int = posmod(n ^ (n >> 13), installed.size())
	return mesh_name + VARIANT + str(at) if bool(installed[at]) else mesh_name

## Builds tile `tile` now, on the main thread: its job (tile_job()) posed here (pose_tile()) and taken up (take_tile()). build_near() asks
## the same of a worker (PERF.14); the tests and a rebuild of a tile on a Discovery or storey change come here.
func build_tile(tile: Vector4i) -> void:
	FrameBudget.begin(&"side_draw.poses")
	var posed: Dictionary = posed_here(tile)
	FrameBudget.end(&"side_draw.poses")
	take_tile(tile, posed)

func posed_here(tile: Vector4i) -> Dictionary:
	var job: Dictionary = tile_job(tile)
	var posed: Dictionary = pose_tile(job)
	for _again: int in range(2):
		var names: PackedStringArray = posed["missing"]
		if names.is_empty():
			break
		learn(names)
		job["facts"] = _facts.duplicate(true)
		posed = pose_tile(job)
	return posed

## Makes tile `tile`'s node from its posed layers (pose_tile()): one MultiMesh a part of a layer, its buffer set once, then the earth
## banks and the kit's walls, on the main thread.
func take_tile(tile: Vector4i, posed: Dictionary) -> void:
	FrameBudget.begin(&"side_draw.layers")
	var node := Node3D.new()
	node.name = "Tile_%d_%d_%d_%d" % [tile.x, tile.y, tile.z, tile.w]
	node.position = tile_position(tile)
	node.visible = tile.x == _frame and tile.y in _storeys
	var made: Dictionary = posed["layers"]
	for key: String in made:
		var layer_facts: Dictionary = made[key]
		var drawn: String = key.trim_suffix(CLOSING)
		var mesh_name: String = base_of(key)
		var own: bool = bool(layer_facts["own"])   # in its own materials (a lip crag model vanished from afar with a tree's range, trial 5)
		var dialled: bool = bool(layer_facts["dialled"])
		var mesh: Mesh = mesh_of(drawn)
		var layer_material: Material = null
		if not own:
			if mesh_name in CANOPY_PIECES:
				# the crown's leaves light as one rounded mass (Palette.crowned()), the limb keeps its normals
				layer_material = Palette.crowned(canopy_material(mesh), mesh, 0) if mesh_name == "crown" else canopy_material(mesh)
			else:
				layer_material = SideDial.material() if dialled else material()
		var parts: Dictionary = layer_facts["parts"]
		for part: Vector2i in parts:
			var row: Array = parts[part]
			var piece_multi := MultiMesh.new()
			piece_multi.transform_format = MultiMesh.TRANSFORM_3D
			piece_multi.use_colors = not own
			piece_multi.use_custom_data = dialled
			piece_multi.mesh = mesh
			piece_multi.instance_count = int(row[1])
			piece_multi.buffer = row[0]
			var layer := MultiMeshInstance3D.new()
			layer.name = "Side_" + key.replace(":", "_").replace(VARIANT, "_v")
			layer.multimesh = piece_multi
			layer.lod_bias = float(row[2])
			if layer_material != null:
				layer.material_override = layer_material
			DrawReach.none(layer)
			layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if ranged(key) and mesh != null and piece_multi.instance_count > 0:
				var scale: Vector3 = BatchPoses.from_rows(row[0] as PackedFloat32Array, 0).basis.get_scale()
				DrawReach.decor(layer, mesh.get_aabb().get_longest_axis_size() * maxf(scale.x, maxf(scale.y, scale.z)))
			layer.set_meta("decorative", true)
			part_node(node, part).add_child(layer)
			layers += 1
		instances += int(layer_facts["count"])
	FrameBudget.end(&"side_draw.layers")
	FrameBudget.begin(&"side_draw.banks")
	var banked: int = add_bank(node, posed["bank"] as Array)
	FrameBudget.end(&"side_draw.banks")
	node.set_meta(&"bank_pieces", banked)
	instances += banked
	FrameBudget.begin(&"side_draw.kits")
	var kits: Vector2i = _kits.build(pieces, Vector2i(tile.z, tile.w), span_of(tile), node, shows, tile.x)
	FrameBudget.end(&"side_draw.kits")
	instances += kits.x
	layers += kits.y
	FrameBudget.begin(&"side_draw.add")
	add_child(node)
	FrameBudget.end(&"side_draw.add")
	built[tile] = node
	KitLoad.when_in(ModelMeshes.under(node), _renew_tile.bind(tile, node.get_instance_id()))
	_tiles_version += 1

## The earth bank records round tile `tile` that show (shows(), main thread): those of the tile and its eight neighbours, [Vector2i tile, record]
## each, for pose_tile()'s bank (bank_of()).
func bank_records(tile: Vector4i) -> Array:
	var found: Array = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var key := Vector4i(tile.x, tile.y, tile.z + dx, tile.w + dy)
			var span: Vector2i = span_of(key)
			for at: int in range(span.x, span.x + span.y):
				if pieces.meshes[pieces.data[at * SidePieces.RECORD]] != BankMesh.MESH:
					continue
				if shows(pieces.data.decode_u32(at * SidePieces.RECORD + 17)):
					found.append([Vector2i(key.z, key.w), at])
	return found

## The earth bank of tile `tile`, one mesh: the mound pieces the tile holds and those of its eight neighbours reaching into it
## (BankMesh.REACH_MARGIN), so a bank crossing a tile's border is one bank (`records`: bank_records()). Any thread (pose_tile()): [the mesh's
## surface arrays (BankMesh.arrays_of(), [] for none), how many of the tile's own pieces it draws].
static func bank_of(table: SidePieces, tile: Vector4i, records: Array, ground: GroundHeight) -> Array:
	var centres := PackedVector3Array()
	var widths := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var tints := PackedColorArray()
	var sides := PackedInt32Array()
	var own: int = 0
	var size: float = SidePieces.TILE
	for record: Array in records:
		var at: int = record[1]
		var from: Vector2i = record[0]
		var one: Dictionary = table.piece(from, at)
		var local := Vector3(float(one["x"]) - tile.z * size, float(one["z"]), -(float(one["y"]) - tile.w * size))
		if from == Vector2i(tile.z, tile.w):
			own += 1
		elif local.x < -BankMesh.REACH_MARGIN or local.x > size + BankMesh.REACH_MARGIN or local.z > BankMesh.REACH_MARGIN or local.z < -size - BankMesh.REACH_MARGIN:
			continue
		centres.append(local)
		widths.append(float(one["w"]))
		heights.append(float(one["h"]))
		tints.append(one["colour"])
		sides.append(table.data.decode_u32(at * SidePieces.RECORD + 17))
	if own == 0:
		return [[], 0]
	return [BankMesh.arrays_of(centres, widths, heights, tints, Rect2(0.0, -size, size, size), Vector2(tile.z * size, tile.w * size),
		land_of(ground, tile), sides), own]

## The earth bank posed (bank_of()) under `node` ("Side_bank"), on the main thread. Returns how many of the tile's own pieces it draws.
func add_bank(node: Node3D, bank: Array) -> int:
	var shape: ArrayMesh = BankMesh.mesh_of(bank[0] as Array)
	if shape != null:
		var layer := MeshInstance3D.new()
		layer.name = "Side_bank"
		layer.mesh = shape
		layer.material_override = material()
		DrawReach.none(layer)
		layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		layer.set_meta("decorative", true)
		node.add_child(layer)
	return int(bank[1])

## The land under tile `tile`, as BankMesh.build() and the distance dial read it: (x, z of the tile's frame) -> the world land's height
## (`ground`, a GroundHeight.frozen(): the triangles the terrain draws) for the world's land at storey 0; NAN where `ground` is null
## (tile_job(): a frame's or another storey's tile has no land field). Any thread.
static func land_of(ground: GroundHeight, tile: Vector4i) -> Callable:
	if ground == null:
		return func(_x: float, _z: float) -> float: return NAN
	var east: float = tile.z * SidePieces.TILE
	var south: float = -tile.w * SidePieces.TILE
	return func(x: float, z: float) -> float: return ground.land_at_point(x + east, z + south)

func material() -> Material:
	if _material == null:
		_material = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE)
	return _material

## The material of a canopy piece (CANOPY_PIECES): a textured kit crown keeps its leaf texture under the bake's tone (the instance colour); an
## untextured crown and the limb are drawn in the tone alone. Through the palette's leaves (Palette.foliage()), so that a piece between the camera
## and the room the figure is in is left out: drawn as a plain vertex-coloured piece, the crowns of a tree room's sides stood over it and hid it
## (MAPEDIT.882-884), and its limbs stood bare where the crowns were left out (MAPEDIT.881).
func canopy_material(shape: Mesh) -> Material:
	if shape == null:
		return material()
	if not shape.has_meta(&"side_canopy_material"):
		var leaf := shape.surface_get_material(0) as StandardMaterial3D if shape.get_surface_count() > 0 else null
		var source: StandardMaterial3D = null
		if leaf != null and leaf.albedo_texture != null:
			source = leaf.duplicate() as StandardMaterial3D
			source.albedo_color = Color.WHITE
		shape.set_meta(&"side_canopy_material", Palette.foliage(Palette.shade(source, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)))
	return shape.get_meta(&"side_canopy_material")

## The mesh drawing the file's mesh `name`: a StandIns shape (seed 0) or a made-here box; null for an unknown name.
func mesh_of(mesh_name: String) -> Mesh:
	return ModelMeshes.keep(_meshes, mesh_name, _make_mesh.bind(mesh_name))

func _make_mesh(mesh_name: String) -> Mesh:
	var made: Mesh = null
	if mesh_name == BankMesh.MESH:
		made = null   # an earth bank is one mesh a tile (bank_of()), no stand-in
	elif NatureKit.is_tree(mesh_name):
		made = tree_mesh(mesh_name)   # a classic tree or the kit's (trial_swap() names the kit's own models, no "tree_" prefix)
	elif modelled(base_of(mesh_name)):
		var models: Array = models_of(base_of(mesh_name))
		var at: int = int(mesh_name.get_slice(VARIANT, 1)) if mesh_name.contains(VARIANT) else 0
		made = NatureKit.mesh(str(models[clampi(at, 0, models.size() - 1)]))
		if made != null and base_of(mesh_name) in LEAFY:
			made = leaves(made)
		elif made != null and (SideDial.lines(base_of(mesh_name), "core") or not low_tone(mesh_name).is_empty()):
			made = in_palette(made, low_tone(mesh_name))   # on the distance dial: its vertex() lowers the piece as a stand-in's does (SideDial)
	elif mesh_name == "crown":
		made = TreeLeaves.crown(0)   # the model set's leaf crown (PERF.35), else the broadleaf crown of the Trees row (FIX.398)
	elif mesh_name == "limb":
		made = limb()
	elif mesh_name == "block":
		made = block()
	elif KIND_OF.has(mesh_name):
		var kind: String = KIND_OF[mesh_name]
		made = StandIns.mesh(kind, 0) if not kind.is_empty() else box()
	return made

## The holder of part `part` of tile node `node` ("Part_x_z", made the first time): what one part's layers stand under.
static func part_node(node: Node3D, part: Vector2i) -> Node3D:
	var name: String = "Part_%d_%d" % [part.x, part.y]
	var found: Node3D = node.get_node_or_null(name)
	if found == null:
		found = Node3D.new()
		found.name = name
		node.add_child(found)
	return found

## Whether the file's mesh `mesh_name` is drawn with its model (model_of(), installed).
static func modelled(mesh_name: String) -> bool:
	return not model_of(mesh_name).is_empty() and NatureKit.has(model_of(mesh_name))

## The kit piece drawing the file's mesh `mesh_name`, the first of models_of(); "" for none.
static func model_of(mesh_name: String) -> String:
	var models: Array = models_of(mesh_name)
	return "" if models.is_empty() else str(models[0])

## The kit pieces drawing the file's mesh `mesh_name`: MODEL_TRIAL_ENV's one, else MODEL_OF's, [] for none.
static func models_of(mesh_name: String) -> Array:
	for pair: String in OS.get_environment(MODEL_TRIAL_ENV).split(",", false):
		if pair.get_slice("=", 0) == mesh_name:
			return [pair.get_slice("=", 1)]
	return MODEL_OF.get(mesh_name, [])

## The tone of layer mesh `drawn` (a key of poses_of(), "ice#1") drawn in its LOW_LOOK: [Color], or [] where it has none.
static func low_tone(drawn: String) -> Array:
	var looks: Dictionary = LOW_LOOK.get(base_of(drawn), {})
	var at: int = int(drawn.get_slice(VARIANT, 1)) if drawn.contains(VARIANT) else 0
	return [looks[at]] if looks.has(at) else []

## The scale that makes the file's footprint diameter and height of `mesh_name` fit `shape`: x for both ground axes, y for the height. A stand-in
## by its facts; any other mesh (a model, the box) by its bounds.
static func fit_of(mesh_name: String, shape: Mesh) -> Vector2:
	var facts: Dictionary = (shape as StandInMesh.Shape).facts if shape is StandInMesh.Shape else {}
	if facts.is_empty():
		var box: AABB = shape.get_aabb() if shape != null else AABB(Vector3.ZERO, Vector3.ONE)
		var long: float = box.size.x if mesh_name in LINEAR else maxf(box.size.x, box.size.z)
		return Vector2(1.0 / maxf(long, 0.001), 1.0 / maxf(box.size.y, 0.001))
	var length: float = (facts["extent"] as Vector3).x if mesh_name in LINEAR else 2.0 * float(facts["radius"])
	return Vector2(1.0 / maxf(length, 0.001), 1.0 / maxf(float(facts["height"]), 0.001))

## `source` drawn as leaves (Palette.foliage()): each of its surfaces through the palette in its own colours, left out where it stands
## between the camera and the room the figure is in.
static func leaves(source: Mesh) -> Mesh:
	var copy: Mesh = GpuReadback.copy(source)
	for surface: int in range(copy.get_surface_count()):
		var own: Material = source.surface_get_material(surface)
		if own is StandardMaterial3D:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(Palette.shade(own as StandardMaterial3D, Color.WHITE, 1.0)), source, surface))
		elif own is ShaderMaterial:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(own as ShaderMaterial), source, surface))
	return copy

## A copy of model `source` in palette materials of its own colours (Palette.shade(), white, its saturation kept): what a line's model
## (SideDial: a rock, stones, a tussock, a fence) needs to come down on the distance dial, which the palette's vertex() draws
## (DialRanks.palette_drawn()); in its own StandardMaterial3D it stood at full height however far (PERF.35's models, FIX.612).
## `tone` [Color] (low_tone()) darkens and greys it, LOW_SATURATION.
static func in_palette(source: Mesh, tone: Array = []) -> Mesh:
	var copy: Mesh = GpuReadback.copy(source)
	var tint: Color = tone[0] if not tone.is_empty() else Color.WHITE
	for surface: int in range(copy.get_surface_count()):
		var own: Material = source.surface_get_material(surface)
		if own is StandardMaterial3D:
			copy.surface_set_material(surface, Palette.shade(own as StandardMaterial3D, tint, LOW_SATURATION if not tone.is_empty() else 1.0))
		elif own != null:
			copy.surface_set_material(surface, own)
	return copy

## The forest's model `kind` in the band's palette (MapFiller.mesh_for(): the country palette, as a wood with no region of its own).
static func tree_mesh(kind: String) -> Mesh:
	var source: Mesh = TerrainDressing.mesh_for(kind)
	var colours: Array = Palette.for_room({})
	var copy: Mesh = GpuReadback.copy(source)
	for surface: int in range(copy.get_surface_count()):
		var own := source.surface_get_material(surface) as StandardMaterial3D
		if own != null:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(Palette.shade(own, colours[0], float(colours[1]))), source, surface))
	return copy

## Which of TREES a tree piece at world point (x, y) is: a hash of its place, so a tile rebuilt draws the same tree.
static func tree_of(x: float, y: float) -> String:
	var n: int = int(floor(x * 8.0)) * 73856093 ^ int(floor(y * 8.0)) * 19349663
	return TREES[posmod(n ^ (n >> 13), TREES.size())]

## `colour` with its value (HSV) lifted to UNDERGROWTH_VALUE where it is lower and its saturation held to UNDERGROWTH_SATURATION: dark muted green.
static func lifted_colour(colour: Color) -> Color:
	return Color.from_hsv(colour.h, minf(colour.s, UNDERGROWTH_SATURATION), maxf(colour.v, UNDERGROWTH_VALUE), colour.a)

## A unit-long bark cylinder lying along x, centred on y 0 (a limb: the piece's w is its length, its h its thickness; THIN gives its depth).
static func limb() -> Mesh:
	var shape := CylinderMesh.new()
	shape.top_radius = 0.5
	shape.bottom_radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 6
	shape.rings = 1
	var arrays: Array = shape.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var turn := Basis(Vector3.FORWARD, PI / 2.0)   # the cylinder's axis y onto x
	for i: int in range(vertices.size()):
		vertices[i] = turn * vertices[i]
		normals[i] = turn * normals[i]
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

## One stone of a dry-stone or ruin wall (FIX.396): a unit-long (x), BLOCK_DEPTH-deep (z), unit-tall box standing on y 0, its edges and corners rounded
## by BLOCK_BEVEL and every vertex shifted a little by a hash of its place (the same place the same shift, so the faces still meet): no two stones
## of a wall are the same size and the same outline, but the one mesh, scaled by the bake's width and height and tinted by its colour.
const BLOCK_BEVEL: float = 0.12
const BLOCK_DEPTH: float = 0.8
const BLOCK_SHIFT: float = 0.03
static func block() -> Mesh:
	var shape := BoxMesh.new()
	shape.subdivide_width = 1
	shape.subdivide_height = 1
	shape.subdivide_depth = 1
	var arrays: Array = shape.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var core := Vector3.ONE * (0.5 - BLOCK_BEVEL)
	for i: int in range(vertices.size()):
		var at: Vector3 = vertices[i]
		var inner: Vector3 = at.clamp(-core, core)
		var out: Vector3 = at - inner
		var place: int = hash(Vector3i(roundi(at.x * 100.0), roundi(at.y * 100.0), roundi(at.z * 100.0)))
		var made: Vector3 = at
		if out.length() > 0.0001:
			normals[i] = out.normalized()
			made = inner + normals[i] * BLOCK_BEVEL
		var shift := Vector3(float(place & 255), float((place >> 8) & 255), float((place >> 16) & 255)) / 255.0 - Vector3(0.5, 0.5, 0.5)
		made += shift * BLOCK_SHIFT * 2.0
		if at.y < 0.0:
			made.y = -0.5   # its foot stays flat on the base
		made.z *= BLOCK_DEPTH
		normals[i] = Vector3(normals[i].x, normals[i].y, normals[i].z / BLOCK_DEPTH).normalized()
		vertices[i] = made + Vector3(0.0, 0.5, 0.0)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var made_mesh := ArrayMesh.new()
	GpuReadback.add_held(made_mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made_mesh

## A unit box standing on y 0.
static func box() -> Mesh:
	var shape := BoxMesh.new()
	return lifted(shape)

static func lifted(shape: PrimitiveMesh) -> Mesh:
	var arrays: Array = shape.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in range(vertices.size()):
		vertices[i].y += 0.5
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
