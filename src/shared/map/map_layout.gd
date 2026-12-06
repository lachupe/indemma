class_name MapLayout
extends RefCounted

# Where each room is drawn, at what scale and in which frame, and which rooms stand beside it: the
# placement service of docs/current/map-layout.md, "Frames and local spaces". Everything that used to multiply a room's MMapper
# coordinate by the room size, or look in the catalogue's cells for the rooms next to one, asks
# this instead.
#
# Every room belongs to one frame. The world frame, WORLD, is MMapper's grid less the rooms that
# belong to a local space. A local space is a frame of its own, read from the overlay's `spaces`
# section by apply_spaces(). Inside it rooms stand where real space puts them, which is the local
# layout: its storeys are stacked at their true heights, each over the room its way up leaves from,
# the rooms of one storey keep their MMapper offsets from one another, and the entrance room keeps
# its own MMapper cell. A space drawn at identity from the window's origin therefore stands where
# MMapper drew its entrance. Its footprint says where the whole space is drawn in the frame it is
# entered from, how large, and which way it faces.
#
# With no local spaces this is the identity: every room is in the world frame at its own MMapper
# cell, the rooms beside one are those in the next cell, and a room is drawn exactly where
# MapWindow always drew it.
#
# No scene nodes: it is made on the loader thread with the catalogue, and the spaces are laid out
# there as well, once the overlay has been read.

const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")

## The world frame: MMapper's grid as it is.
const WORLD: StringName = &""

## How a space is drawn from the frame it is entered from. A "group" is not drawn at all: it names rooms that
## stand as ordinary rooms of the frame round it, for the editor to select, move and scale together
## (docs/current/map-layout.md, "Groups, macros and the relax solver"; group_of()).
## "legendhome": a legend's home, an instance of which nothing is drawn but a door in each side it is entered by
## (LayoutPlacement.door_only()), and the town's roofed house (LegendHouse) in the free cell across its main way's side where there is one
## (LayoutPlacement.legend_house()).
const DISPLAYS: Array[String] = ["portal", "miniature", "hidden", "group", "legendhome"]
## What a portal is drawn as: a tower, a dark tower, a town's gate, a cave mouth, a house, a hut, the
## head of a stair or the rim of a shaft down (or up) to it, the door of an instance, or a waymark
## where a road leads on into open country drawn elsewhere; a walled town, or a village round its green
## (TownModel); a ship moored at a quay (ShipModel, TODO FIX.74); a forest's way in, a gap in a thicket, under a fallen
## trunk, in the willows, hung with webs, a bower or roots (PortalIcon.build_thicket()); a stone chapel (EntranceModels).
const ICONS: Array[String] = ["tower", "gate", "cave", "house", "stair", "shaft", "door", "hut", "dark_tower", "path",
	"town", "village", "ship", "thicket", "chapel"]
## The rules a hand's entry can name to say which rooms a space holds: only the displaced rule
## works from a seed. The rest of the rules (SpaceRules) list what they find.
const RULES: Array[String] = ["displaced"]
## The ways a space can be entered from its front room other than across a side: up a stair or down one.
const VERTICAL: Array[String] = ["up", "down"]
## The compass bearing each side of a room faces, in Grid.SIDES order.
const BEARINGS: Array[float] = [270.0, 0.0, 90.0, 180.0]
const HORIZONTAL: Array[String] = ["west", "north", "east", "south"]
## What rooms_at() answers for a cell nobody stands in: one list, never changed, rather than a new
## empty one for every question -- the fit asks hundreds for each of the map's hundreds of spaces.
const NOBODY: Array = []
## Terrain a hole left in a frame has to be flanked by, on two sides at least, to be drawn as the
## closed mass of a building rather than left empty: a town's.
const TOWN_TERRAIN: Array[String] = ["CITY", "INDOORS", "ROAD"]

## The catalogue's rooms, cells and server ids (read them, never change them): the very dictionaries it fills, so a room indexed
## after the layout was made is in it as well. Only these are kept, not the catalogue. It holds its
## layout, and two objects holding each other are never freed.
var rooms: Dictionary[String, Dictionary]
var cells: Dictionary[Vector3i, Array]
var server_ids: Dictionary[String, String]
## The rooms of the world frame by cell: the catalogue's own cells while no space takes rooms out
## of them, and otherwise a copy that leaves the members of every space out.
var _world_cells: Dictionary[Vector3i, Array]
## The spaces applied and the frames they make: every space, the space each room is in, the frames' cells and places, the groups, the
## crossings and the levels (LayoutFrames); apply_spaces() and SpaceNesting write it, space(), space_of(), frame_of() and the like read it.
var frames: LayoutFrames = LayoutFrames.new()
## The cells and rectangles the spaces' footprints take, the holes they leave and what is worked out from how they nest (SpaceClaims); SpaceNesting,
## LayoutPlacement and Storeys write it, covered(), cell_free(), nested_in() and the like read it.
var claimed: SpaceClaims = SpaceClaims.new()
## Where the rooms stand off their MMapper cell and the hand's positions (RoomPlaces); RoomPositions, LayoutPlacement,
## LayoutLand and SpaceEntries write it, cell_of(), moved(), moved_rooms() and the like read it.
var places: RoomPlaces = RoomPlaces.new()
## How high the rooms of the miniatures stand off their storeys (RoomLifts); realise() and Storeys write it.
var lifted: RoomLifts = RoomLifts.new()
## What the layout keeps of the land its rooms stand on: the sampler, the rivers under bridges, the decks, the raised rooms and the ways on
## their sides, the rivers the paths run on (LandState); LayoutLand writes it, GroundHeight, RoomFacts and the questions below read it.
var land: LandState = LandState.new()
## The rooms as rectangles: the sizes, centres and scales a hand gave and the realised miniatures (RoomRects); realise() and
## RoomPositions write it, size_of(), scale_of(), centre_of() and RectIndex read it.
var rects: RoomRects = RoomRects.new()
## The most and the fewest cells a room may cover along one side.
const ROOM_SIZE_MAX: int = 6
const ROOM_SIZE_MIN: float = 0.25
## The rules' layer the spaces were last applied over (SpaceRules), by id: what the rules found,
## before the hand's entries were laid over it. Empty where no rules were applied.
var derived: Dictionary[StringName, Dictionary] = {}
## What the rules counted (SpaceRules.census) and left out (SpaceRules.dropped), and where the
## rules' result came from: "run", "cache" or "memory", "found" (data/overlays/found.json, read by
## SpaceRulesLoad.for_load()), or "found+" one of the first three (found.json with a live area).
var rules_census: Dictionary = {}
var rules_dropped: Array[Dictionary] = []
var rules_source: String = ""
## The rule's moves found.json keeps (R.4 landing 5, RoomPositions.stored_moves()), set by LayoutPipeline before
## apply_spaces() where they hold for the map and the overlay: {"detached": [L-4's moves in the order the rule makes
## them], "under": {river: [bridge, water, water]} in the map's order}, bound to map ids. place_detached() and
## place_under_bridges() take them instead of searching the map; {} (the default, and a caller that never sets it)
## has them work the moves out.
var found_moves: Dictionary = {}
## The bake's story (heights.json: the storeys and their reasons, the hand's height statements, the ups it could not keep), read by
## LayoutPipeline before the spaces are laid out; null for a layout made without it. HeightStory.settle_storeys() reads it at the end
## of apply_spaces(). Height-field step 3.
var story: HeightStory = null
## Whether the ledges' courses are planned on this layout's land (GroundWays.between()) rather than read from the bake's shipped
## ones: the bake's planner (bake/steps/ledge_input.gd through BakeLoad.load()) alone; LayoutPipeline.Options.plan_ledges sets it.
var plan_ledges: bool = false
## The placement answers found.json keeps (R.4 landing 6, FoundLayer.stored_placements()), set by LayoutPipeline
## before apply_spaces() where they hold for the map and every statement of the layers: {"fits": {space id: placed}},
## bound to map ids. LayoutPlacement.place() takes a space's fit from it rather than searching the free cells round its
## front room; {} (the default) has them worked out. A way's spots are not among them (Storeys.resolve_vertical()).
var found_placed: Dictionary = {}
## The answers of this layout's own fit searches (LayoutPlacement.place()), by space id: {"fit": [left, right, deep,
## free] or [], "scale"}, searched or taken from found_placed alike. What found.json's `placed` stores
## (FoundLayer.placements()).
var fit_answers: Dictionary[StringName, Dictionary] = {}
## The rules' spaces a hand's own space stands in for (the same front room and entrance, or nearly the
## same rooms), by the rules' id, each the hand's id; and the ids a hand turned down.
var superseded: Dictionary[StringName, StringName] = {}
var rejected: Array[StringName] = []
## The rules' spaces whose rooms stand on their own MMapper cells, left rooms of the world (LayoutPlacement.stands_in_world(),
## FEAT.119).
var in_world: Array[StringName] = []
## How long the last apply_spaces() took, and its parts, in milliseconds.
var apply_ms: Dictionary = {}
## How long the last seat_vertical() took, in milliseconds: the first on a map works out its rooms' ways.
var seat_ms: float = 0.0
## Whether the last seat_vertical() took the ways prepared ahead (prepared_holds()) rather than working them out: what a
## check of "taken, not worked out again" reads, since seat_ms alone depends on how busy the machine is.
var seat_took_prepared: bool = false
## What apply_spaces() could not use, in words.
var warnings: Array[String] = []
## Counts the times the spaces were applied, so that what is kept from a layout -- the distant
## map's batches -- can tell it is out of date.
var version: int = 0
## The terrains a room is built or dug in (LayoutLand.miniature_ground(), built_or_dug()).
const BUILT_OR_DUG: Array[String] = ["CITY", "INDOORS", "TUNNEL", "CAVERN", "UNDERWATER"]
## The one ground-height function (GroundHeight, SPEC section 2): the land's height at any point, and the floors the
## bake wrote where it has written them. Made with the layout; reads the land set_land() hands it.
var ground: GroundHeight
## The owner of this layout's edge records (EdgeWays, FEAT.142, a higher layer's: kept untyped here, as LayoutResult.ground);
## made on the first ask (EdgeWays.of()). A new layout starts without one, so a relayout's records are its own.
var edge_ways: RefCounted = null
var taken_off: Dictionary[String, bool] = {}
var taken_off_stamp: PackedInt64Array = PackedInt64Array()
var taken_off_lock := Mutex.new()
## Bumped whenever the land the rooms stand on is handed over again (set_land(), set_decks()): what is memoised from it
## (RoomDataCache, the water's way) starts over.
var surface_version: int = 0
var elevation_groups: Array[Dictionary] = []
var elevation_counts: Dictionary = {}
var elevation_version: int = 0

## The thresholds and words the layout reads: the catalogue's (RuleSettings), the built-in defaults over none.
var settings: RuleSettings

## The exits of the world drawn as trodden paths instead of lines (docs/current/ground-and-ways.md, "Trodden paths"), keyed "<room>|<direction>",
## both ends of a pair with a way back on one record: PathRules.find_all(), LayoutPipeline's "paths" stage. Empty for a
## layout laid out another way. Read it through path_of(), never change it.
var paths: Dictionary[String, PathRecord] = {}:
	set(value):
		paths = value
		_path_rooms.clear()
		LayoutLand.register_paths(self)
## Whether the floors, the land and the walker draw and walk the paths (MapPresentation.path_arms(), package P2 on): on
## since the path rules' switch (2026-10-03), with ExitLines' use_paths. Each layout is made with it on, so a relayout
## (LayoutPipeline, the geometry editor) keeps it; tests set it off to see the look before.
var paths_drawn: bool = true
## The records of `paths` by each room they touch (from, to, pivot): paths_touching(), made when first asked.
var _path_rooms: Dictionary[String, Array] = {}

## The trodden path an exit end is drawn as (paths), or null where it is none.
func path_of(room: String, direction: String) -> PathRecord:
	return paths.get(room + "|" + direction)

## The trodden paths a room is an end or the pivot of (`paths`, each record once), for the floors to draw their arms.
func paths_touching(room: String) -> Array:
	if _path_rooms.is_empty() and not paths.is_empty():
		for record: PathRecord in paths.values():
			for id: String in [record.from, record.to, record.pivot]:
				if id.is_empty():
					continue
				if not _path_rooms.has(id):
					_path_rooms[id] = []
				if not record in _path_rooms[id]:
					_path_rooms[id].append(record)
	return _path_rooms.get(room, [])

## The memo of what this layout's rooms read most (RoomDataCache), where wanted (off by default); a layout laid out again
## starts with its own, empty.
var data_cache: RoomDataCache = RoomDataCache.new() if RoomDataCache.wanted() else null

func _init(map: MapCatalogue) -> void:
	settings = map.rule_settings if map != null and map.rule_settings != null else RuleSettings.new()
	_catalogue_ref = weakref(map) if map != null else null
	rooms = map.rooms
	cells = map.cells
	server_ids = map.server_ids
	_world_cells = cells
	ground = GroundHeight.new(self)

## The frame a room is drawn in, and whose rooms stand beside it: WORLD, or the id of the instance (a
## space drawn apart: a portal, a hidden place) it is in. A room of a miniature is a room of the frame
## the miniature is entered from (realise()); space_of() says which space holds it.
func frame_of(id: String) -> StringName:
	if not BuildClock.on:
		return _frame_of_body(id)
	var clock_at: int = BuildClock.enter()
	var result: StringName = _frame_of_body(id)
	BuildClock.leave(&"layout.frame_of", clock_at)
	return result

func _frame_of_body(id: String) -> StringName:
	if frames.frame_of.is_empty():
		return WORLD
	if not rects.realised.is_empty() and rects.realised.has(id):
		return rects.realised[id]
	return frames.frame_of.get(id, WORLD)

## The space that holds a room, the smallest that names it, or WORLD for none: for a room of a miniature
## the miniature, whose frame is its authoring frame only (frame_of() is where it is drawn). Never a group:
## a room of a group is held by the space or the world round the group, whose lines it is written in; the
## group it is in is group_of()'s.
func space_of(id: String) -> StringName:
	if frames.frame_of.is_empty():
		return WORLD
	return frames.frame_of.get(id, WORLD)

## The group a room is in (R4), or WORLD for none: what the editor selects, moves and scales with it.
func group_of(id: String) -> StringName:
	return frames.group_of.get(id, WORLD) if not frames.group_of.is_empty() else WORLD

## Whether a space's id is a group's (frames.groups).
func is_group(id: StringName) -> bool:
	return frames.groups.has(id)

## Every group laid out, by id, sorted. space_ids() leaves them out: they are not drawn.
func group_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(frames.groups.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	return ids

## The space the editor takes a room to be in: its group, else the space that holds it (space_of()).
func editing_space_of(id: String) -> StringName:
	var group: StringName = group_of(id)
	return group if group != WORLD else space_of(id)

## Whether a room is a room of a miniature, drawn as a rectangle of the frame it is entered from.
func realised(id: String) -> bool:
	return not rects.realised.is_empty() and rects.realised.has(id)

## Where a room stands within the frame it is drawn in, in rooms: east, north and up. Its cell of the frame (cell_of()),
## and its floor's height off its level -- the land under it and its raising -- in levels.
func local_position(id: String) -> Vector3:
	return Vector3(cell_of(id)) + Vector3(0.0, 0.0, ground.room_floor(id) / Grid.LEVEL_HEIGHT)

## The cell of its frame a room stands in: local_position() to the nearest room. In the world frame that
## is its MMapper coordinate unless a hand or a rule moved it (moved()); in a space, where the local
## layout stacked it.
func cell_of(id: String) -> Vector3i:
	if not BuildClock.on:
		return _cell_of_body(id)
	var clock_at: int = BuildClock.enter()
	var result: Vector3i = _cell_of_body(id)
	BuildClock.leave(&"layout.cell_of", clock_at)
	return result

func _cell_of_body(id: String) -> Vector3i:
	if not places.local.is_empty() and places.local.has(id):
		return places.local[id]
	var p: Array = rooms[id]["map_position_enu"]
	return Vector3i(p[0], p[1], p[2])

## The rooms standing in one cell of a frame. The list is the layout's own: read it, never change it.
func rooms_at(frame: StringName, cell: Vector3i) -> Array:
	if frame == WORLD:
		return _world_cells[cell] if _world_cells.has(cell) else NOBODY
	if not frames.cells.has(frame):
		return NOBODY
	var here: Dictionary = frames.cells[frame]
	return here[cell] if here.has(cell) else NOBODY

# --- The rectangle index (docs/current/map-layout.md, "Rooms as rectangles") ------------------------------------
# A room is a rectangle of its frame on a storey, in cells: x east, y north, a cell's middle at its
# integer point, so the cell c spans [c - 0.5, c + 0.5). Each frame keeps a spatial hash from an
# integer cell to the rooms whose rectangle overlaps it (index_of()), and the questions below read
# rectangles through it. Step R1: the rectangles are today's cells and whole-cell sizes, the hash is
# the cell lists the layout already keeps (_world_cells, frames.cells: a sized room is registered in
# every cell it covers), and every answer is the one the cell lookups gave. Step R2 made positions
# and sizes floats: a room's rectangle is centred on centre_of(), dims_of() across, and the index
# registers it in every cell that rectangle overlaps (register()); the callers stay as they are.

## How far past a side another rectangle may start and still be beside it, in cells.
const BESIDE_GAP: float = 0.02
## The shortest overlap along a side that makes two rectangles beside each other, in cells; less for
## rooms narrower than twice it (half the shorter side).
const BESIDE_OVERLAP: float = 0.25

## A frame's rectangle index: every cell of the frame, on every storey, with the rooms whose rectangle
## overlaps it. The dictionary and its lists are the layout's own: read them, never change them.
func index_of(frame: StringName) -> Dictionary:
	if frame == WORLD:
		return _world_cells
	return frames.cells.get(frame, {})

## How far inside a cell's edge a rectangle must reach to be counted in it, and how much two rectangles must
## share on both axes to overlap: what float arithmetic leaves of an edge they only touch.
const RECT_EPSILON: float = 0.001

## A room's rectangle in its frame, in cells (see above): dims_of() across, centred on centre_of().
func rect_of(id: String) -> Rect2:
	var size: Vector2 = dims_of(id)
	return Rect2(centre_of(id) - size * 0.5, size)

## A room's rectangle as the index of `frame` holds it: rect_of(), but for a room of a miniature asked of in
## the miniature's own frame -- its authoring frame, whose index the lids (MapBuildings) and the holes still
## read -- where the miniature's own layout has it (authored_rect()).
func rect_in(id: String, frame: StringName) -> Rect2:
	if not rects.realised.is_empty() and rects.realised.has(id) and frame != rects.realised[id]:
		return RectIndex.authored_rect(self, id)
	return rect_of(id)

## The centre of a room's rectangle in its frame, in cells: its cell's middle, or where a hand put it
## between cells.
func centre_of(id: String) -> Vector2:
	if rects.centres.has(id):
		return rects.centres[id]
	var cell: Vector3i = cell_of(id)
	return Vector2(cell.x, cell.y)

## A room's rectangle's width east and depth north, in cells of its frame, floats: Vector2.ONE for a room a
## hand did not size.
func dims_of(id: String) -> Vector2:
	return rects.sizes.get(id, Vector2.ONE)

## Whether a hand said the room's floor is built, on a plate of its own (the overlay's `built_floor`, MapOverlay.room_positions()):
## GroundHeight.built_floor() reads it beside the terrain.
func hand_built_floor(id: String) -> bool:
	var entry: Variant = places.hand.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("built_floor", false))

## How large a room's contents are drawn -- walls' height, props, the door: the hand's `scale`, else the
## square root of its area (width times depth) up to 1, so that a room narrowed to 0.75 across but a cell deep is
## drawn at 0.866, not 0.75 under full-height walls (docs/current/map-layout.md, "Rooms as rectangles"; the user, 2026-10-02).
func scale_of(id: String) -> float:
	if rects.scales.has(id):
		return rects.scales[id]
	var size: Vector2 = dims_of(id)
	return minf(1.0, sqrt(size.x * size.y))

## The storey of its frame a room stands on.
func storey_of(id: String) -> int:
	return cell_of(id).z

## Every cell a room's rectangle overlaps: what the land gives way to, what a lid covers.
func cells_under(id: String) -> Array[Vector3i]:
	return RectIndex.rect_cells(rect_of(id), storey_of(id))

## The rooms of a frame's storey whose rectangle shares some area with `rect` (in cells), but those in
## `except`, in the index's order: none means the rectangle is free (the design's free()). With `lift`, a
## raising off the storey (ground.raise_of()), only the rooms of that storey band: a loft may stand over a hall.
func taken_by(rect: Rect2, frame: StringName, storey: int, except: Array = [], lift: float = NAN) -> Array[String]:
	var found: Array[String] = []
	var index: Dictionary = index_of(frame)
	if index.is_empty():
		return found
	for cell: Vector3i in RectIndex.rect_cells(rect, storey):
		if not index.has(cell):
			continue
		for room: String in index[cell]:
			if not found.has(room) and not except.has(room) and RectIndex.rects_overlap(rect_in(room, frame), rect) \
					and (is_nan(lift) or RectIndex.same_band(ground.raise_of(room), lift)):
				found.append(room)
	return found

## Whether no room of a frame's storey (and band, with `lift`) but those in `except` shares any area with
## `rect` (taken_by()).
func is_free(rect: Rect2, frame: StringName, storey: int, except: Array = [], lift: float = NAN) -> bool:
	var index: Dictionary = index_of(frame)
	if index.is_empty():
		return true
	for cell: Vector3i in RectIndex.rect_cells(rect, storey):
		if not index.has(cell):
			continue
		for room: String in index[cell]:
			if not except.has(room) and RectIndex.rects_overlap(rect_in(room, frame), rect) and (is_nan(lift) or RectIndex.same_band(ground.raise_of(room), lift)):
				return false
	return true

## The world's index as this layout's own, copied from the catalogue's cells the first time it changes.
func own_world_cells() -> Dictionary:
	if is_same(_world_cells, cells):
		_world_cells = cells.duplicate()
	return _world_cells

## How a frame is placed in its parent: where its footprint is, how it faces and at what scale, as
## a transform from the frame's own units into its parent's. The world has no parent.
func frame_transform(frame: StringName) -> Transform3D:
	var record: Dictionary = frames.spaces.get(frame, {})
	return record.get("transform", Transform3D.IDENTITY)

## How a frame is placed in the world, through every frame between the two.
func chain_of(frame: StringName) -> Transform3D:
	return frames.chain.get(frame, Transform3D.IDENTITY)

## The rooms of the same frame across one side of a room, the side as in Grid.SIDES: west,
## north, east, south. The list is the layout's own: read it, never change it.
func beside(id: String, side: int) -> Array:
	if not BuildClock.on:
		return _beside_body(id, side)
	var clock_at: int = BuildClock.enter()
	var result: Array = _beside_body(id, side)
	BuildClock.leave(&"layout.beside", clock_at)
	return result

func _beside_body(id: String, side: int) -> Array:
	if frames.frame_of.is_empty() and places.local.is_empty() and rects.sizes.is_empty() and rects.centres.is_empty():
		var p: Array = rooms[id]["map_position_enu"]
		return cells.get(Vector3i(p[0], p[1], p[2]) + Grid.OFFSETS[side], [])
	# Through the rectangle index: whoever reaches across that side anywhere along it, in the order of the
	# cells along the side (for a room of one cell, the index's list of the cell across).
	var index: Dictionary = index_of(frame_of(id))
	var rect: Rect2 = rect_of(id)
	var found: Array = []
	# Storey-aware: a loft of a miniature over its hall stands beside the loft's own neighbours, not the hall's
	# (ground.same_band()).
	var banded: bool = not lifted.lifts.is_empty()
	for cell: Vector3i in RectIndex.rect_cells(RectIndex.side_strip(rect, side), storey_of(id)):
		if not index.has(cell):
			continue
		for room: String in index[cell]:
			# Not a room it stands in, or that stands in it -- a small building inside the room it opens into
			# (stands_inside()): the two share area, they do not meet at a side.
			var other: Rect2 = rect_of(room)
			if room != id and not found.has(room) and RectIndex.stands_across(rect, other, side) and (not banded or ground.same_band(id, room)) \
					and (not banded or not RectIndex.rects_overlap(rect, other)):
				found.append(room)
	return found

## The cells just across one side of a room: those the strip beyond that side overlaps (side_strip()),
## south to north or west to east; for a room of whole cells as many as that side is long (size_of()).
func edge_cells(id: String, side: int) -> Array[Vector3i]:
	if not rects.sizes.has(id) and not rects.centres.has(id):
		return [cell_of(id) + Grid.OFFSETS[side]]
	return RectIndex.rect_cells(RectIndex.side_strip(rect_of(id), side), storey_of(id))

## The cell just beyond a room one way, `dx` east and `dy` north each -1, 0 or 1, as the eight cells round a
## room of one cell are: for a room a hand drew over several cells, beyond its side or its corner, and in line
## with its middle where one of them is 0. Whose floor its ground meets there, whose ground runs into its own
## (MapElevation.controls(), TerrainFacts.relief_of()): read round its own cell, the far side of a room two cells
## deep met nobody, and its ground stood a step below the next room's, the sky showing through.
func around_cell(id: String, dx: int, dy: int) -> Vector3i:
	var own: Vector3i = cell_of(id)
	if not rects.sizes.has(id) and not rects.centres.has(id):
		return own + Vector3i(dx, dy, 0)
	# From the rectangle: the cell just beyond its edge that way, or the cell of its middle (centre_cell()).
	var rect: Rect2 = rect_of(id)
	var middle: Vector3i = RectIndex.centre_cell(rect.get_center(), own.z)
	var x: int = floori(rect.position.x - 0.01 + 0.5) if dx < 0 else floori(rect.end.x + 0.01 + 0.5) if dx > 0 else middle.x
	var y: int = floori(rect.position.y - 0.01 + 0.5) if dy < 0 else floori(rect.end.y + 0.01 + 0.5) if dy > 0 else middle.y
	return Vector3i(x, y, own.z)

## The cell across a room at one of its corners, `dx` and `dy` the corner (each -1 or 1) and `across` which
## way from the corner's own cell: (dx, 0) across its west or east side, (0, dy) across its north or south,
## (dx, dy) on the diagonal. Whose floors its ground meets at that corner (MapElevation.controls()): for a room
## drawn over several cells, those at that end of its sides, not level with its middle. around_cell() for a
## room of one cell.
func corner_cell(id: String, dx: int, dy: int, across: Vector2i) -> Vector3i:
	var own: Vector3i = cell_of(id)
	if not rects.sizes.has(id) and not rects.centres.has(id):
		return own + Vector3i(across.x, across.y, 0)
	# The cell of the rectangle's own at that corner, then across it.
	var rect: Rect2 = rect_of(id)
	var column: int = floori(rect.position.x + 0.01 + 0.5) if dx < 0 else floori(rect.end.x - 0.01 + 0.5)
	var row: int = floori(rect.position.y + 0.01 + 0.5) if dy < 0 else floori(rect.end.y - 0.01 + 0.5)
	return Vector3i(column + across.x, row + across.y, own.z)

## How many whole cells of its frame a room's rectangle is long each way, at least one: its size for a room of
## whole cells, rounded up for a room a hand sized in fractions (dims_of() gives the floats).
func size_of(id: String) -> Vector2i:
	if not rects.sizes.has(id):
		return Vector2i.ONE
	var size: Vector2 = rects.sizes[id]
	return Vector2i(maxi(1, ceili(size.x - RECT_EPSILON)), maxi(1, ceili(size.y - RECT_EPSILON)))

## How many cells long one side of a room is: 1, but for a room a hand sized over more.
func side_length(id: String, side: int) -> int:
	var size: Vector2i = size_of(id)
	return size.y if side % 2 == 0 else size.x

## Where a way between two rooms beside each other crosses from one into the other, a property of the pair
## (docs/current/map-layout.md, "Rooms as rectangles"): the middle of the stretch of the side they share (overlap()),
## on the line between them, in cells of their frame, x east and y north -- moved along that stretch by the
## pair's own small shift between two rooms of one cell in open country (crossing_shift(), "As built (natural
## roads)"), so that a road does not pass the middle of every side it crosses. Both rooms' road ends, the opening
## in the wall between them and the exit's marker stand there, whichever of the two asks and whichever way the
## exits between them run. NO_CROSSING (NAN) where they are not beside each other: a gap, a jump, another frame
## or storey, left to the exit lines.
const NO_CROSSING := Vector2(NAN, NAN)

## How far a crossing moves off the middle of the stretch two rooms share, at most, in units: an eighth of a
## cell. "All roads normally are way too straight": every road passed the middle of every side it crossed, and
## from above the roads ran dead straight along the cells' grid.
const CROSSING_SHIFT: float = 2.0
## How much of the stretch two rooms share the shift leaves clear, in units: the widest road (MapPresentation's
## paved, 3.8) and a unit to spare either side of it. A shorter stretch keeps its crossing at its middle.
const CROSSING_ROOM: float = 5.8

# --- Positions: rooms a hand or a rule moved --------------------------------------------------
#
# MMapper's coordinates never change. A room's position in Indemma is MMapper's cell in the world, or
# the local layout's cell in a space, unless a hand put it elsewhere (the overlay's `position`) or a
# rule moved it to where its exits say it stands: a lone room beside the room it opens onto, a small
# upstairs over its stair. The heights -- the land, the raised rooms -- are worked out afterwards, from
# where the rooms stand then (docs/current/map-layout.md, "The layout of one map").

## A room's `position`, its place in the world, as the layout reads it: {"at": Vector3i, "exact": Vector3, "frame": ""
## (the world's), "was": Vector3i or null, "keep": bool}; {} where the overlay has none or it cannot be read. `exact` is
## the centre of the room's rectangle, floats in cells, and `at` the cell of that centre (centre_cell()). Its place in a
## space is hand_local().
func hand_position(id: String) -> Dictionary:
	var entry: Variant = places.hand.get(id)
	if not entry is Dictionary:
		return {}
	var result: Dictionary = {"at": Vector3i.ZERO, "exact": Vector3.ZERO, "frame": "", "was": null, "keep": bool(entry.get("keep", false))}
	var base: Vector3i = mmapper_cell(id) if rooms.has(id) else Vector3i.ZERO
	if entry.get("at") is Array and (entry["at"] as Array).size() >= 2:
		var at: Array = entry["at"]
		var exact := Vector3(float(at[0]), float(at[1]), float(at[2]) if at.size() > 2 else float(base.z))
		result["exact"] = exact
		result["at"] = RectIndex.centre_cell(Vector2(exact.x, exact.y), roundi(exact.z))
	elif not bool(result["keep"]):
		return {}
	if entry.get("was") is Array and (entry["was"] as Array).size() >= 2:
		var was: Array = entry["was"]
		result["was"] = Vector3i(roundi(float(was[0])), roundi(float(was[1])), roundi(float(was[2])) if was.size() > 2 else base.z)
	return result

## A room's `local` as the layout reads it (FEAT.83, DESIGN 2.1): its place in the space `frame` names, in the shape
## hand_position() gives (`frame` that space's id, `field` "local"); {} where the overlay has none or it cannot be read.
## Applied only while that space holds the room (LayoutPlacement.lay_out()).
func hand_local(id: String) -> Dictionary:
	var entry: Variant = places.hand.get(id)
	var local: Variant = (entry as Dictionary).get("local") if entry is Dictionary else null
	if not local is Dictionary or not (local as Dictionary).get("at") is Array or ((local as Dictionary)["at"] as Array).size() < 2:
		return {}
	var base: Vector3i = mmapper_cell(id) if rooms.has(id) else Vector3i.ZERO
	var at: Array = local["at"]
	var exact := Vector3(float(at[0]), float(at[1]), float(at[2]) if at.size() > 2 else float(base.z))
	var result: Dictionary = {"at": RectIndex.centre_cell(Vector2(exact.x, exact.y), roundi(exact.z)), "exact": exact,
		"frame": str(local.get("space", "")), "was": null, "keep": false, "field": "local"}
	if local.get("was") is Array and (local["was"] as Array).size() >= 2:
		var was: Array = local["was"]
		result["was"] = Vector3i(roundi(float(was[0])), roundi(float(was[1])), roundi(float(was[2])) if was.size() > 2 else base.z)
	return result

## Whether a hand keeps a room where the layout puts it, out of the way of the rules that move rooms.
func kept(id: String) -> bool:
	var entry: Variant = places.hand.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("keep", false))

## Why a room stands off the cell its frame's own layout gives it: {"by", "rule", "evidence", "from",
## "anchor": the room a rule's move stood it by}, or {} where it stands there.
func moved(id: String) -> Dictionary:
	return places.moved.get(id, {})

## Every room a hand or a rule moved, by map id. The dictionary is the layout's own: read it.
func moved_rooms() -> Dictionary[String, Dictionary]:
	return places.moved

## Takes from another layout of the same map what it worked out once and never changes -- the exits
## MMapper's grid misplaces, every room's exits into it -- and carries its counts of changes on, so that
## whatever keeps something of a layout sees this one as newer. A layout laid out again on a worker
## thread after an edit starts from the one in use.
func share_caches(other: MapLayout) -> void:
	if other == null:
		return
	if other.places.misplaced_rooms == rooms.size():
		places.misplaced = other.places.misplaced
		places.misplaced_rooms = other.places.misplaced_rooms
	if not other.frames.incoming.is_empty() and other.frames.incoming_rooms == rooms.size():
		frames.incoming = other.frames.incoming
		frames.incoming_rooms = other.frames.incoming_rooms
	version = other.version
	places.version = other.places.version
	surface_version = other.surface_version
	elevation_version = other.elevation_version

## The tables a room's place is read from, and the spaces', for GroundDiff (src/shared/ground/ground_diff.gd), which tells
## two layouts of one map apart by them: a room not in any of the room tables stands in its MMapper cell, a cell wide,
## in the world. The dictionaries are the layout's own: read them, never change them. Any thread, once the layout is
## laid out (nothing here is worked out lazily).
func diff_tables() -> Dictionary:
	return {"rooms": {"local": places.local, "centres": rects.centres, "sizes": rects.sizes, "scales": rects.scales, "frame_of": frames.frame_of,
		"realised": rects.realised, "subs": lifted.subs, "lifts": lifted.lifts},
		"spaces": frames.spaces, "claims": claimed.cells.get(WORLD, {}), "children": frames.children.get(WORLD, []), "fronts_from": frames.fronts_from, "side_doors": doors.side_doors}

## Every exit of the map that does not lead where its direction says on MMapper's own grid, each
## [anchor, direction, target], by the anchor's id: the ones place_detached() looks at. Worked out once
## per map, and again only when the map gains rooms, since MMapper's cells never change.

## Whether the room a way up or down leads to stands over or under that way: a room built, dug or under water, or one
## whose name says it is up a tree, on a platform, a loft, a wall, a cellar, a well (RuleSettings' `stacked_words`).
func stacks(target: String) -> bool:
	if built_or_dug(target) or terrain_of(target) in Vocab.terrain("water_and_under"):
		return true
	return settings.regex("stacked_words").search(str(rooms[target].get("name", "")).to_lower()) != null


## Whether a room is water on MMapper's map: a river, a lake, the shallows, rapids.
func water(id: String) -> bool:
	return terrain_of(id) in Vocab.terrain("water")

## Whether a room is a deathtrap. It is never drawn: what matters is that the way into it is death,
## which the room beside it says at that exit (MapRoomView's DEATH sign).
func deathtrap(id: String) -> bool:
	return "DEATHTRAP" in ((rooms[id] as Dictionary)["fields"] as Dictionary).get("loadflag", [])

## Whether a room is a fall: a deathtrap whose words say so (SpaceRulesMap.death_kind(), the one rule).
func fall_cell(id: String) -> bool:
	return deathtrap(id) and SpaceRulesMap.death_kind(death_words(id)) == "fall"

## A room's name and description, the words death_kind() reads.
func death_words(id: String) -> String:
	var said: Array = ((rooms[id] as Dictionary).get("fields", {}) as Dictionary).get("description", [])
	return RoomWords.normalize(str(rooms[id].get("name", "")) + RoomWords.SEAM + (str(said[0]) if not said.is_empty() else ""))

## How far apart, in units of the frame drawn, the door a way leaves by and the door it comes in by may
## be drawn for a step between rooms of two frames drawn in one to be walked (drawn_across()): a room's
## size.
const WALK_REACH: float = Grid.SIZE
## How far round from facing the door it is left by the door a way comes in by may face, as the cosine of
## the angle: 45 degrees, so that a miniature turned another way is not walked into through its wall.
const WALK_FACING: float = 0.7
## How far apart the samples of the ground between two doors are taken, in units (clear_between()), and
## how far to one side of the line between the doors, off a line two rooms side by side share.
const WALK_SAMPLE: float = 1.0
const WALK_ASIDE: float = 0.25
## How much higher or lower than the door it leaves by the door a way comes in by may be drawn, in units:
## two storeys, as far as a hand may raise or sink a room (MapElevation.HAND_REACH). The ground slopes
## between rooms side by side much further apart than that, but a miniature's floors are level and
## nothing slopes up to them.
const WALK_RISE: float = MapElevationScript.HAND_REACH

# --- Floors and raised rooms ----------------------------------------------------------------------------------
#
# The world's rooms stand on the ground (GroundHeight, docs/tasks/archive/height-field/SPEC.md section 2): a room's floor is the
# grid's at its middle, or heights.json's where the bake stands it off the grid (a storey, a deck); none is raised off
# its land here. A room of an instance or a patch has no land: MapElevation raises a room there that a way up or down
# joins to the room beside it (its whole drawing is lifted by its height, and its ground is shaped to meet its
# neighbours'), worked out with the spaces on the loader thread and applied here; with nothing applied every room
# stands on its level.

func has_land() -> bool:
	return land.sampler.is_valid()

## Hands the layout every room drawn as a bridge (LayoutLand.bridges_among()): the bake stands each where its banks can
## meet its deck. Just before set_decks(), at a load and at a relayout (LayoutPipeline).
func set_bridges(bridges: Array) -> void:
	land.bridges.clear()
	for id: Variant in bridges:
		land.bridges[str(id)] = true

## Whether a room is drawn as a bridge, as set_bridges() was told: its floor is a deck the banks come to.
func is_bridge(id: String) -> bool:
	return land.bridges.has(id)

## Every room drawn as a bridge (set_bridges()), by map id, in the order told: what the bake is handed (BakeAnswer).
func bridge_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(land.bridges.keys())
	return ids

## The bridges that are their river's own cell (set_decks()), each with its pairs of banks [a, b, side]. The dictionary
## is the layout's own: read it.
func deck_pairs() -> Dictionary[String, Array]:
	return land.decks

## The rivers under bridges (place_under_bridges()): each water room by map id with [its bridge, the water on one side,
## the water on the other]. The dictionary is the layout's own: read it.
func under_bridges() -> Dictionary[String, Array]:
	return land.under

## Hands the layout the bridges that stand in their river's own cell (find_decks()), each with its pairs of
## banks: the bake stands each at its banks (bake/steps/bake_facts.gd hands it them). Before set_land() at a load.
func set_decks(decks: Dictionary) -> void:
	land.decks.clear()
	for id: Variant in decks:
		land.decks[str(id)] = (decks[id] as Array).duplicate()
	surface_version += 1

## Whether a room is a bridge that is its river's own cell (set_decks()): its floor is the bake's `fixed` one, over its
## own water (deck_water()).
func is_deck(id: String) -> bool:
	return land.decks.has(id) and LayoutLand.river_under(self, id).is_empty()

## The level of the water under a deck, a bridge that is its river's own cell or a dock or pier the bake decked (water.json `decks`):
## the drawn water at its middle (the ground at its cell without the bake); NAN for any other room.
func deck_water(id: String) -> float:
	if not is_deck(id) and not (ground.surface != null and ground.surface.water_decks.has(id)):
		return NAN
	var level: float = ground.deck_water_of(id)
	return level if not is_nan(level) else ground.land_under(id)

## Whether a room is built or dug rather than open land: a town's street, a building, a tunnel, a
## cavern, the bottom of the water.
func built_or_dug(id: String) -> bool:
	return terrain_of(id) in BUILT_OR_DUG

## The catalogue the layout was made over (weakly: the catalogue holds the layout), for what is read of the rooms as a whole.
var _catalogue_ref: WeakRef = null

## Whether room `id` is a room of the world's frame a hand stands a building model over (MapCatalogue.house_floors, a room's `house_model`),
## on the world's own land or in a miniature standing on it (FIX.703, FIX.689: one rule for every house model): its floor is the land's,
## levelled by the bake under the model (bake/house_pads.py: a pad on the world's land; a miniature's terrace is flat already, FIX.668),
## in the land's own surface (bake/surface_io.py), never a built floor plate (GroundHeight.built_floor()), and the model stands on it with no
## turf apron (MapRoof.build_turf_model()). Only a room on its ground (on_its_ground()): a loft over it, a cellar dug under it or a
## room of a miniature not standing on the land keeps its own floor.
func house_floor(id: String) -> bool:
	var map: MapCatalogue = _catalogue_ref.get_ref() as MapCatalogue if _catalogue_ref != null else null
	return map != null and map.house_floors.has(id) and rooms.has(id) and on_its_ground(id)

## Whether room `id` stands on the world's ground: a room of the world's frame on storey 0, and for a miniature's room, its miniature
## stands on the land (LayoutLand.miniature_on_land()) and the room is not lifted off it or dug under it (GroundHeight.lifted_off_land():
## its band lift within GroundHeight.LIFT_OFF_LAND, the one number the bake's miniature_levels.on_ground() reads too; FIX.366).
func on_its_ground(id: String) -> bool:
	if frame_of(id) != WORLD or storey_of(id) != 0:
		return false
	if not realised(id):
		return true
	return LayoutLand.miniature_on_land(self, space_of(id)) and not GroundHeight.lifted_off_land(self, id)

## The land a natural place's floor is (PlaceFloor: a sunlit INDOORS room of the land, 8551 Below a Ledge), "" for every other room.
func natural_terrain(id: String) -> String:
	var map: MapCatalogue = _catalogue_ref.get_ref() as MapCatalogue if _catalogue_ref != null else null
	return PlaceFloor.natural_terrain(map, id) if map != null else ""

## A room's terrain on MMapper's map, FIELD where it has none.
func terrain_of(id: String) -> String:
	var fields: Dictionary = (rooms[id] as Dictionary).get("fields", {})
	return str(fields["terrain"][0]) if fields.has("terrain") else "FIELD"

## The water a way down leaves through its surface: the deep kinds, whose floor is the water's face over a bed well under it.
const WATER_DOWN_GROUNDS: Array[String] = ["WATER", "RAPIDS", "UNDERWATER"]

## Whether the way `way` of room `id` is a way down out of water (WATER_DOWN_GROUNDS). Nothing of a space entered by it stands
## there (LocalSpaceRoot.configure()): its stairwell's rim stood at the room's floor, the water's face, and its footing grew a
## foot of rock down to the bed, a tower standing in the lake (MAPEDIT.77, the user, 2026-10-25, of 14741 The Festering Lake's
## way down into the underwater instance: "What is this 'tower' in 14741 btw? It must be the exit down?"). The room's own way
## down is its dark mouth on the bed, under the surface (MapRoomView), and the down marker.
func water_down(id: String, way: String) -> bool:
	return way == "down" and rooms.has(id) and terrain_of(id) in WATER_DOWN_GROUNDS

## Whether any room stands off its level.
func has_elevation() -> bool:
	return not land.elevation.is_empty()

## Why a room stands where it does, where the solve touched it or a hand set it: {"height",
## "derived", "origin", "evidence", "group", "kind"} (see SpaceElevation.solve()), or {}.
func elevation_record(id: String) -> Dictionary:
	return land.elevation_records.get(id, {})

# --- Spaces -------------------------------------------------------------------------------------

## One space as it was applied, or {} for none. Read it, never change it:
##
##   id, name, origin, evidence, rule, seed   what the overlay says it is, and why it exists
##   family        what kind of space it is, as stored (family_of())
##   members       its own rooms by map id; `claimed` adds the rooms of spaces nested in it
##   front         its main way (front_way()): {"room": the room outside it is entered from, "" for none; "dir": the
##                 way's direction; "to": the member the way leads to, the room standing for it where it has no way}
##                 (SpaceEntries.front_room(), front_side(), front_stair(), front_into())
##   parent       the frame it is drawn in: stored, or derived once from its main way (SpaceEntries.parent_of())
##   fallbacks     the storeys the local layout could not stack, each {"rooms", "reason"} and, for
##                 one a way reaches, "level": how many levels over its MMapper cells it stands
##   box           its members' cells in its own frame, {"low", "high"} Vector3i
##   front_level   the level of its own frame its main way comes in at (front_way()'s `to`; the frame's base level
##                 where it has none): what its storeys are counted from as drawn
##   frame         the numbers its own frame is laid out by, no room (LayoutPlacement.frame_numbers()): {"base":
##                 Vector3i, the MMapper cell storey 0 is chosen by}, for a perch also "toward"
##   fit           the scale the room it has fits it at; 0 where it has none
##   front_fit     the front Portal's rectangle as place() fitted it (LayoutPlacement.put_fit()): {"at", "size"} in cells
##                 of the parent's frame, "facing", "toward" (room units to the outside room's point it was measured from)
##   footprint_by  "hand", "fit", "across" or "inside": where the front fit came from
##   scale         what its rooms are drawn at as a miniature
##   display, display_by  how it is drawn, and whether a hand, the fit or the lack of a way in said
##   icon, icon_by        what a portal is drawn as, and whether a hand or its rooms said
##   model         where a hand said one: the res:// path of the .glb its outside is drawn as (PortalIcon.build_model())
##   terrain       its most common terrain, for its tile on the distant map
##   dark          whether its model is drawn dark
##   transform, placement  frame_transform() and footprint_transform()
func space(id: StringName) -> Dictionary:
	if frames.spaces.has(id):
		return frames.spaces[id]
	return frames.groups.get(id, {})

## What kind of space `id` is, as its record stores it (FEAT.83: house, cave, patch, stack ...), "" for the world or
## none. Never read from the id.
func family_of(id: StringName) -> String:
	return str(space(id).get("family", ""))

## The frame a space is drawn in, which is the frame of its front room; for a group, the space or the world
## that holds its rooms.
func parent_of(frame: StringName) -> StringName:
	return StringName(str(space(frame).get("parent", WORLD)))

## How high the ground of the footprint taking a cell of the world stands, where its space stands
## (place()); NAN where no footprint takes the cell.
func footprint_level(cell: Vector3i) -> float:
	var space: Variant = (claimed.cells.get(WORLD, {}) as Dictionary).get(cell)
	if space == null or not frames.spaces.has(space):
		return NAN
	return float(frames.spaces[space].get("land", NAN))

func covered(frame: StringName, cell: Vector3i) -> bool:
	# Every footprint that is not a spot inside its front room has claimed the cells whose middles it
	# holds, which is what footprint_holds() asks of a cell's middle; the map has hundreds of spaces.
	return (claimed.cells.get(frame, {}) as Dictionary).has(cell)

## A room's own MMapper cell, wherever the layout has put it.
func mmapper_cell(id: String) -> Vector3i:
	var p: Array = rooms[id]["map_position_enu"]
	return Vector3i(p[0], p[1], p[2])

# --- Applying the overlay's spaces ------------------------------------------------------------

## Reads the overlay's `spaces` section, every layer merged, over the rules' layer where `rules` is
## given (SpaceRules: what the rules found on this map, which SpaceRulesLoad.derive() works out or takes
## from its cache, or found.json's stored spaces in the same shape, SpaceRulesLoad.for_load()), and lays out each space: its rooms and which space holds which, the frames and
## their nesting, the local layout, the footprint and the fit check, and the transforms. A hand's
## entry is laid over the rules' entry of the same id field by field, a hand's `state: rejected`
## takes the rules' space out, and a rules' space that a hand's own space stands in for -- entered
## from the same front room into the same room, or holding nearly the same rooms -- gives way to it.
## Whatever was applied before is replaced; an empty section and no rules give the identity. Call it
## once the catalogue is complete: rooms indexed afterwards are in no space until it is called again.
func apply_spaces(section: Dictionary, rules: SpaceRules = null, positions: Dictionary = {}) -> void:
	var started: int = Time.get_ticks_usec()
	# Whether any room stood off its MMapper cell or in a space before: the land read under the world's
	# rooms then left those out, and is read again below even where nothing moves now.
	var reshaped: bool = not frames.spaces.is_empty() or not places.local.is_empty()
	# Everything an earlier call worked out is dropped here, on both paths below, so that nothing of the
	# old layout is read while this one is made: the models at portals' other ways in and the cells they
	# take (which the fit reads, cell_free()), the rivers under bridges, and the raised rooms of the last
	# apply_elevation(), whose floors the spaces would otherwise be stood on until it is called again.
	frames.reset()
	rects.reset()
	lifted.reset()
	places.reset(positions)
	claimed.reset()
	doors.reset()
	land.under.clear()
	frames.order.clear()
	GroundHeight.drop_elevation(self)
	_world_cells = cells
	warnings.clear()
	superseded.clear()
	rejected.clear()
	in_world.clear()
	version += 1
	derived = {}
	rules_census = {}
	rules_dropped = []
	rules_source = ""
	if rules != null:
		derived = SpaceEntries.rules_entries(rules.entries)
		rules_census = rules.census
		rules_dropped = rules.dropped
		rules_source = rules.source
	var names: Dictionary[String, bool] = {}
	for id: StringName in derived:
		names[str(id)] = true
	for key: Variant in section:
		if section[key] is Dictionary:
			names[str(key)] = true
	var keys: Array = names.keys()
	keys.sort()
	var candidates: Array[Dictionary] = []
	for key: Variant in keys:
		var id := StringName(str(key))
		var hand: Dictionary = section.get(str(key), {}) if section.get(str(key), {}) is Dictionary else {}
		var record: Dictionary = SpaceEntries.resolve_entry(self, id, hand, derived.get(id, {}))
		if not record.is_empty():
			candidates.append(record)
	candidates = SpaceEntries.give_way(self, candidates)
	# The groups (R4) take no room from anything: they are settled once the spaces hold their rooms.
	var groups: Array[Dictionary] = []
	for record: Dictionary in candidates:
		if str((record["entry"] as Dictionary).get("display", "")) == "group":
			groups.append(record)
	for record: Dictionary in groups:
		candidates.erase(record)
	var resolved_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	# Which space holds each room: the smallest that names it, so that a house named inside a town
	# is a space of its own nested in the town's. A space left with no room of its own, or whose parents
	# lead round in a circle, is left out and the rest settled again.
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var size_a: int = (a["claimed"] as Array).size()
		var size_b: int = (b["claimed"] as Array).size()
		return size_a < size_b or (size_a == size_b and str(a["id"]) < str(b["id"])))
	var holder: Dictionary[String, StringName] = {}
	for attempt: int in range(candidates.size() + 1):
		holder.clear()
		var by_id: Dictionary[StringName, Dictionary] = {}
		for record: Dictionary in candidates:
			by_id[record["id"]] = record
			var own: Array[String] = []
			for room: String in record["claimed"]:
				if not holder.has(room):
					holder[room] = record["id"]
					own.append(room)
			record["members"] = own
		# Each space's main way into the rooms it holds now (SpaceEntries.settle_front()), then its parent: stored, or
		# derived once from that way (SpaceEntries.parent_of()); the cycle check runs on the parents.
		var dropped: Array[Dictionary] = []
		var unsettled: Dictionary[StringName, bool] = {}
		for record: Dictionary in candidates:
			if not SpaceEntries.settle_front(self, record, holder):
				dropped.append(record)
				unsettled[record["id"]] = true
		for record: Dictionary in candidates:
			record["parent"] = SpaceEntries.parent_of(self, record, holder, by_id)
		for record: Dictionary in candidates:
			if unsettled.has(record["id"]):
				continue
			var seen: Dictionary[StringName, bool] = {record["id"]: true}
			var up: StringName = record["parent"]
			var circular: bool = false
			while up != WORLD:
				if seen.has(up):
					circular = true
					break
				seen[up] = true
				up = StringName(str((by_id.get(up, {}) as Dictionary).get("parent", WORLD)))
			if circular:
				warnings.append("Space %s is entered from inside itself" % record["id"])
				dropped.append(record)
		# A rules' space whose rooms already stand on their own cells of the world is no space: its rooms stay rooms of the world
		# (FEAT.119; the user, 2026-10-26: "If we do not have to make a room a miniature to draw its roof, there is no reason
		# to make it one").
		for record: Dictionary in candidates:
			if not unsettled.has(record["id"]) and not record in dropped and LayoutPlacement.stands_in_world(self, record, holder):
				dropped.append(record)
				in_world.append(record["id"])
		if dropped.is_empty():
			break
		for record: Dictionary in dropped:
			candidates.erase(record)
	for record: Dictionary in candidates:
		frames.spaces[record["id"]] = record
		doors.set_front_way(record["id"], record["front"])
		record["frame"] = LayoutPlacement.frame_numbers(self, record)
	settle_groups(groups, holder)
	var settled_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	if frames.spaces.is_empty():
		RoomPositions.place_by_hand(self)
		if rules != null:
			RoomPositions.place_detached(self)
		RoomPositions.apply_world_sizes(self)
		LayoutLand.place_under_bridges(self)
		SpaceNesting.warn_shared_cells(self, WORLD, _world_cells)
		surface_version += 1
		if rules != null and story != null:
			story.settle_storeys(self)
		apply_ms = {"resolve": snappedf(resolved_ms, 0.1), "total": snappedf(settled_ms, 0.1)}
		return
	# The world less every member, sharing the catalogue's lists wherever a cell lost nobody.
	_world_cells = cells.duplicate()
	var emptied: Dictionary[Vector3i, bool] = {}
	for room: String in holder:
		emptied[mmapper_cell(room)] = true
	for cell: Vector3i in emptied:
		var left: Array = []
		for room: String in cells.get(cell, []):
			if not holder.has(room):
				left.append(room)
		if left.is_empty():
			_world_cells.erase(cell)
		else:
			_world_cells[cell] = left
	# Each space's local layout and cells, then, outermost first, where each is drawn.
	for id: StringName in frames.spaces:
		var record: Dictionary = frames.spaces[id]
		LayoutPlacement.lay_out(self, record)
		for room: String in record["members"]:
			frames.frame_of[room] = id
	# Where a hand put the rooms of the world, and then the rooms a rule puts where they stand: both
	# before the footprints are fitted, which look for the free cells round their front rooms. The rule's
	# moves are derived geometry, like the rules' spaces: made only where the rules are applied, so that
	# the layout with no rules and no hand is still MMapper's grid.
	RoomPositions.place_by_hand(self)
	if rules != null:
		RoomPositions.place_detached(self)
	RoomPositions.apply_world_sizes(self)
	# The rivers under their bridges too: a river's level and its bridge's height are the bake's, from the cells they stand in.
	LayoutLand.place_under_bridges(self)
	SpaceNesting.warn_shared_cells(self, WORLD, _world_cells)
	var laid_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	# The spaces took rooms out of the world's frame, or gave them back: what is memoised from the land starts over.
	surface_version += 1
	LayoutPlacement.place_spaces(self)
	# The bake's storeys (height-field step 3), last, so that no space is placed differently for them: the geometry stays.
	if rules != null and story != null:
		story.settle_storeys(self)
	var total_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	apply_ms = {"resolve": snappedf(resolved_ms, 0.1), "settle": snappedf(settled_ms - resolved_ms, 0.1),
		"lay_out": snappedf(laid_ms - settled_ms, 0.1), "place": snappedf(total_ms - laid_ms, 0.1), "total": snappedf(total_ms, 0.1)}

## The groups among the entries (R4), once the spaces hold their rooms (`holder`, room -> space): each holds
## the rooms it names that its parent holds -- its stored `parent` (FEAT.105), else, derived, the space or the world
## holding the room its main way leads into; a room a smaller space inside takes stays that space's, as a miniature's
## did -- and draws them nowhere, since they are that space's or the world's. The smaller of two groups naming a room
## takes it. A group left with no room is warned of.
func settle_groups(groups: Array[Dictionary], holder: Dictionary[String, StringName]) -> void:
	groups.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var size_a: int = (a["claimed"] as Array).size()
		var size_b: int = (b["claimed"] as Array).size()
		return size_a < size_b or (size_a == size_b and str(a["id"]) < str(b["id"])))
	for record: Dictionary in groups:
		var stored: Variant = (record.get("entry", {}) as Dictionary).get("parent")
		var parent: StringName = StringName(str(stored)) if stored is String else holder.get(SpaceEntries.front_into(record), WORLD)
		var members: Array[String] = []
		var names: Dictionary[String, int] = {}
		for room: String in record["claimed"]:
			if holder.get(room, WORLD) == parent and not frames.group_of.has(room):
				members.append(room)
				var name: String = str(rooms[room].get("name", ""))
				names[name] = names.get(name, 0) + 1
		if members.is_empty():
			warnings.append("Group %s: every room it names is another group's or another space's" % record["id"])
			continue
		record["members"] = members
		record["parent"] = parent
		record["display"] = "group"
		record["display_by"] = "hand"
		record["name"] = str((record["entry"] as Dictionary).get("name", LayoutPlacement.most_common(names)))
		frames.groups[record["id"]] = record
		for room: String in members:
			frames.group_of[room] = record["id"]


## The ways into the spaces: models at a portal's other ways in, the ways up and down, the Portals and each space's main way
## (SpaceDoors, written by SpaceEntries). The readers below answer from it.
var doors := SpaceDoors.new()

## The Portals of the space `id` (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 2.6): one for each way into it from a room
## outside it, the front first; each as SpaceEntries.list_portals() says. [] for a space unknown or not yet placed.
func portals_of(id: StringName) -> Array:
	return doors.portals.get(id, [])

## The Portal of the space `id` serving the way `key` ("<outside room> <direction>"), or {}.
func portal(id: StringName, key: String) -> Dictionary:
	for found: Dictionary in portals_of(id):
		if str(found["key"]) == key:
			return found
	return {}

## The front Portal of the space `id`, its main way in, or {} where it has none.
func front_portal(id: StringName) -> Dictionary:
	var found: Array = portals_of(id)
	return found[0] if not found.is_empty() and bool((found[0] as Dictionary)["front"]) else {}

## The main way into the space `id` (FEAT.83 DESIGN A9, A10), as {"room", "dir", "to", "door"}: the room outside it is
## entered from, the way's direction, the room inside the way comes to, and the side of that room its door is drawn on
## (-1 for none). The front Portal's way where the map has it (front_portal()); also where only a way out leads back to
## that room (a one-way out), which has no Portal: discovery (decision B) and walking go by it all the same. `room` ""
## for a space entered from nowhere on the map; {} for a space unknown or not yet placed.
func front_way(id: StringName) -> Dictionary:
	return doors.front_ways.get(id, {})

## The Portals taken from the room `room` into any space, by space as placed then by direction.
func portals_from(room: String) -> Array:
	return doors.portals_from.get(room, [])

## The window of the miniature `id`: its front Portal, which looks "window"; {} for any other space.
func window_of(id: StringName) -> Dictionary:
	var front: Dictionary = front_portal(id)
	return front if str(front.get("look", "")) == "window" else {}

## The model standing at a portal's way in across a side of a room (place_side_doors()), as {"space",
## "member", "inside", "cell"}; {} where there is none, and for a waymark (`marker`), which stands beside the way and
## leaves the side, the walk through it and the cells round the room as they are.
func side_door(id: String, side: int) -> Dictionary:
	var door: Dictionary = (doors.side_doors.get(id, {}) as Dictionary).get(side, {})
	return {} if bool(door.get("marker", false)) else door

## The legend's home whose door is the side `side` of room `id` (LayoutPlacement.door_only()), or &"".
func door_only(id: String, side: int) -> StringName:
	return StringName(str((doors.door_only.get(id, {}) as Dictionary).get(side, "")))

## The place a room's way "up" or "down" leads into, where the room is not of it (SpaceEntries.place_side_doors()):
## {"space", "member"}, or {}. Nothing is drawn for it: the room's own stair is the door.
func way_door(id: String, direction: String) -> Dictionary:
	return (doors.way_doors.get(id, {}) as Dictionary).get(direction, {})

## Every side of a room with a model of a portal's way in at it, by side; but a waymark's (side_door()).
func side_doors_of(id: String) -> Dictionary:
	var found: Dictionary = {}
	var at: Dictionary = doors.side_doors.get(id, {})
	for side: int in at:
		if not bool((at[side] as Dictionary).get("marker", false)):
			found[side] = at[side]
	return found

## Every side of a room with something drawn at a portal's way in, a waymark too, by side: what LocalSpaces builds.
func side_models_of(id: String) -> Dictionary:
	return doors.side_doors.get(id, {})

## The Portal whose model stands at side `side` of room `id`, at a space's other way in (a side door, look "model"; not a
## front): what LocalSpaceRoot.configure_portal() draws there. {} where there is none.
func side_portal(id: String, side: int) -> Dictionary:
	for found: Dictionary in portals_from(id):
		if str(found["dir"]) == HORIZONTAL[side] and not bool(found["front"]) and str(found["look"]) == "model":
			return found
	return {}

## The Portals whose model a hand sized (a space's `outsides` with `size`: a great gate, `sized`) at the side of any room:
## few, so a room beside one finds it by its side's line (MapRoomView.gate_against()).
func sized_portals() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for room: String in doors.portals_from:
		for way: Dictionary in doors.portals_from[room]:
			if way.has("sized"):
				found.append(way)
	return found

## The hand's positions and sizes made in a rules' space that a hand's own space now stands in for
## (give_way()), each {"room", "field", "from", "to"}: "position" or "size", the rules' id the line names
## and the hand's id it is applied in instead, as if made there. Not stale: the same place under the id
## of the space that stands for it now.
var repointed_positions: Array[Dictionary] = []

## Every room's exits into it, by the rooms they come from: once per map, and again once it has gained
## rooms.
func build_incoming() -> void:
	if frames.incoming_rooms == rooms.size():
		return
	# A new dictionary, not the old one emptied: another layout of the map may share it (share_caches()).
	frames.incoming = {}
	frames.incoming_rooms = rooms.size()
	for room: String in rooms:
		for direction: String in rooms[room]["exits"]:
			for target: String in ExitRule.of_room(rooms, room, direction):
				if not frames.incoming.has(target):
					frames.incoming[target] = []
				(frames.incoming[target] as Array).append(room)

# --- Miniatures as rectangles (docs/current/map-layout.md, "Frames and local spaces") --------------------------------------
#
# A space drawn as a miniature has no frame of its own to be drawn in: its rooms are rectangles of the frame
# it is entered from, at the scale and the place its footprint gives. The space is still laid out and placed
# in its own frame, as before -- its storeys stacked, its box fitted beside its front room, its transform worked
# out -- and that frame stays an authoring frame: a position the overlay gives in it is read there, and the
# room is then carried into the frame round it through the miniature's transform. Its upper storeys and its
# cellars stand on the same rectangles as the entrance's storey, on the storey of the frame the miniature is
# entered from, raised or sunk by a storey at the miniature's scale (ground.band_lift()). A miniature nested in a
# miniature is carried out through both, at the two scales together. An instance keeps its frame, and a
# miniature nested in one is drawn in it; so, for now, does a miniature entered by a way up or down
# (miniature_space()).

## Whether a space is drawn as a miniature, its rooms rectangles of the frame it is entered from (realise()):
## a miniature entered across a side of its front room. Every other space -- a portal, a hidden place -- keeps a
## frame of its own, an instance, and is drawn apart; and so, still, does a miniature over or under its front room,
## entered by a way up or down and drawn from outside as its stairwell's model. Carried onto the storey over or
## under its front room, its rooms met the rooms MMapper put on that storey and the cellars of the rooms round it,
## beside one another and under one land (docs/current/map-layout.md, "Frames and local spaces").
func miniature_space(space: StringName) -> bool:
	if space == WORLD or not frames.spaces.has(space):
		return false
	var record: Dictionary = frames.spaces[space]
	var front: Dictionary = front_way(space)
	return str(record.get("display", "")) == "miniature" and not str(front.get("room", "")).is_empty() \
		and not str(front.get("dir", "")) in VERTICAL

## The frame a space's rooms are drawn in: its own for an instance, and for a miniature the frame it is
## entered from, out through every miniature it is nested in. WORLD for WORLD.
func drawn_frame(space: StringName) -> StringName:
	var frame: StringName = space
	var steps: int = 0
	# A group is drawn in the frame round it (R4).
	if frames.groups.has(frame):
		frame = frames.groups[frame]["parent"]
	while frame != WORLD and miniature_space(frame) and steps < 64:
		frame = frames.spaces[frame]["parent"]
		steps += 1
	return frame

## Whether any miniature's rooms are drawn as rectangles of the frame round it just now (realise()).
func realised_any() -> bool:
	return not rects.realised.is_empty()

func world_stamp() -> PackedInt64Array:
	var drawn := PackedStringArray()
	for room: String in rects.realised:
		if rects.realised[room] == WORLD:
			drawn.append("%s@%s" % [room, cell_of(room)])
	drawn.sort()
	return PackedInt64Array([get_instance_id(), places.version, surface_version, elevation_version, "|".join(drawn).hash()])

## Takes every room of a miniature out of the frame it was drawn in and back to where its miniature's own
## layout has it, as place_spaces() left it (realise() does it again).
func unrealise() -> void:
	if rects.realised.is_empty():
		# A group's lofts (group_lifts()) go with the miniatures' rooms.
		lifted.lifts.clear()
		return
	for room: String in rects.realised:
		var frame: StringName = rects.realised[room]
		var index: Dictionary = own_world_cells() if frame == WORLD else frames.cells.get(frame, {})
		RectIndex.leave(index, room, cells_under(room))
		var authored: Dictionary = rects.authored[room]
		places.local[room] = authored["cell"]
		if authored["centre"] is Vector2:
			rects.centres[room] = authored["centre"]
		else:
			rects.centres.erase(room)
		if authored["size"] is Vector2:
			rects.sizes[room] = authored["size"]
		else:
			rects.sizes.erase(room)
		if not is_nan(float(authored["scale"])):
			rects.scales[room] = float(authored["scale"])
		else:
			rects.scales.erase(room)
	rects.realised.clear()
	rects.authored.clear()
	lifted.reset()

## Makes every miniature's rooms rectangles of the frame it is entered from (see above), outermost first: each
## room's centre, size and scale there, the storey of that frame it stands on and how high its floor stands off
## it, entered in that frame's index. Called once the spaces
## stand where they are drawn (place_spaces()), and again whenever they are stood again (apply_elevation()).
func realise() -> void:
	unrealise()
	for id: StringName in frames.order:
		var record: Dictionary = frames.spaces[id]
		if not miniature_space(id):
			record.erase("drawn")
			continue
		var parent: StringName = record["parent"]
		var front_room: String = str(front_way(id)["room"])
		var frame: StringName = drawn_frame(parent)
		# The miniature's own units into the frame drawn: its placement, and those of the miniatures round it.
		var into: Transform3D = RectIndex.frame_in(self, id, frame)
		var height: float = into.basis.get_scale().y
		var front_level: int = int(record.get("front_level", 0))
		var drawn: Dictionary
		if miniature_space(parent) and (frames.spaces[parent] as Dictionary).has("drawn"):
			# Nested in a miniature: drawn where that one is, on its storey, over its ground.
			drawn = (frames.spaces[parent]["drawn"] as Dictionary).duplicate()
		else:
			drawn = {"frame": frame, "storey": storey_of(front_room), "ground": float(record.get("land", 0.0)) + float(record.get("relief", 0.0))}
		record["drawn"] = drawn
		if frame != WORLD and not frames.cells.has(frame):
			frames.cells[frame] = {}
		var index: Dictionary = own_world_cells() if frame == WORLD else frames.cells[frame]
		for room: String in record["members"]:
			if not places.local.has(room):
				continue
			var own_scale: float = scale_of(room)
			var authored: Dictionary = {"cell": places.local[room], "centre": rects.centres.get(room), "size": rects.sizes.get(room),
				"scale": float(rects.scales.get(room, NAN))}
			rects.authored[room] = authored
			var rect: Rect2 = RectIndex.authored_rect(self, room)
			var cell: Vector3i = authored["cell"]
			var middle: Vector2 = rect.get_center()
			var at: Vector3 = into * Vector3(middle.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT + self.ground.entrance_lift(room),
				-middle.y * Grid.SIZE)
			# Its rectangle turned with the miniature: a room is never turned, only its place.
			var east: Vector3 = into.basis * Vector3(rect.size.x, 0.0, 0.0)
			var north: Vector3 = into.basis * Vector3(0.0, 0.0, -rect.size.y)
			var size := Vector2(absf(east.x) + absf(north.x), absf(east.z) + absf(north.z))
			var centre := Vector2(at.x / Grid.SIZE, -at.z / Grid.SIZE)
			var storey: int = drawn["storey"]
			var floor_height: float = at.y - storey * Grid.LEVEL_HEIGHT
			# Its contents at its own scale in the miniature's frame -- a hand's `scale`, made there as its other
			# lines are -- times the miniature's.
			var scale: float = clampf(own_scale * height, 0.01, 1.0)
			var at_cell: Vector3i = RectIndex.centre_cell(centre, storey)
			places.local[room] = at_cell
			if centre.is_equal_approx(Vector2(at_cell.x, at_cell.y)):
				rects.centres.erase(room)
			else:
				rects.centres[room] = centre
			if size.is_equal_approx(Vector2.ONE):
				rects.sizes.erase(room)
			else:
				rects.sizes[room] = size
			rects.scales[room] = scale
			rects.realised[room] = frame
			lifted.lifts[room] = floor_height - float(drawn["ground"])
			lifted.subs[room] = cell.z - front_level
			RectIndex.enter(index, room, cells_under(room))
	Storeys.group_lifts(self)
	Storeys.frame_hand_floors(self)

## A room of a miniature's storey in its miniature's own layout, less the entrance's: 1 for a loft, -1 for a
## cellar; 0 for its entrance's storey and for every other room.
func storey_in_space(id: String) -> int:
	return int(lifted.subs.get(id, 0)) if not lifted.subs.is_empty() else 0

## Whether a room is in an open space, a perch and its foot: the one kind of miniature whose rooms stand off
## each other's level (ground.open_lift()).
func in_open_space(id: String) -> bool:
	var space: StringName = space_of(id)
	return space != WORLD and frames.spaces.has(space) and bool(frames.spaces[space].get("open", false))

func room_name(id: String) -> String:
	return "%s (%s)" % [str(rooms[id].get("name", "")), id]

## Stands every space entered by a way up or down where its two ways meet (place_vertical()): the front room's way
## where the room's layout places it -- by its words, the overlay's hand, a way on a side the raised rooms gave
## -- and the entrance's way back right over or under it, where apply_spaces() stood the entrance's middle over
## the way's default spot, since RoomWays may not be used on its thread. On the main thread, once this layout is
## the catalogue's and the raised rooms are applied (apply_elevation()), and again after either is done again:
## the spaces are placed again in the order they were first placed, each fitted round the ones before it, and
## stood on their floors; every frame placed in them follows (frames.chain), and whatever was kept from the layout is
## out of date (`version`). Returns how many now have their two ways one over the other (`ways_meet`).
##
## `prepared` is prepare_vertical()'s, made earlier for this layout: its ways are taken where it still stands for
## the layout as it is now (prepared_holds()), and worked out here as before otherwise, so the outcome is the same
## either way. Its `used` is set to whether they were taken.
func seat_vertical(catalogue: MapCatalogue, overlay: MapOverlay, prepared: Dictionary = {}) -> int:
	if catalogue.layout != self:
		push_warning("MapLayout.seat_vertical(): not the catalogue's layout, whose rooms RoomLayout would read; left as laid out")
		return 0
	var seating: Array[StringName] = Storeys.vertical_seating(self)
	if seating.is_empty():
		return 0
	var started: int = Time.get_ticks_usec()
	# Where the two ways stand in their rooms, asked first: RoomLayout reads the rooms where they are drawn.
	var ways: Dictionary[StringName, Dictionary] = {}
	var taken: bool = not prepared.is_empty() and Storeys.prepared_holds(self, catalogue, overlay, prepared, seating)
	if not prepared.is_empty():
		prepared["used"] = taken
	seat_took_prepared = taken
	if taken:
		ways = prepared["ways"]
	else:
		ways = Storeys.resolve_vertical(self, catalogue, overlay, seating)
	# A space entered from a room of a miniature stands in the miniature's own layout, as place_spaces() placed
	# it before the miniatures' rooms were made rooms of the frame round them (realise()).
	var drawn: bool = realised_any()
	if drawn:
		unrealise()
	claimed.vertical.clear()
	var met: int = 0
	for id: StringName in seating:
		var record: Dictionary = frames.spaces[id]
		Storeys.place_vertical(self, record, ways[id])
		LayoutPlacement.stand(self, record, Callable())
		if bool(record["ways_meet"]):
			met += 1
	frames.chain.clear()
	frames.chain[WORLD] = Transform3D.IDENTITY
	for id: StringName in frames.order:
		frames.chain[id] = chain_of(frames.spaces[id]["parent"]) * (frames.spaces[id]["transform"] as Transform3D)
	# The Portals of the spaces seated anew listed again (FEAT.105), in the frames they were placed in, as
	# place_spaces() listed them: their front Portal is where and what each stands now (a miniature over its stair, or
	# an instance).
	SpaceEntries.list_portals(self, seating)
	if drawn:
		realise()
	version += 1
	seat_ms = (Time.get_ticks_usec() - started) / 1000.0
	return met

## Whether a cell of a frame lies where a space nested in it may stand across a side of its front room:
## anywhere in a frame drawn as the window's own, but in a miniature only in its box. A miniature is
## drawn in its footprint and nowhere else; drawn in the frame round it, a space nested in it that stood out of
## the box would be drawn over whatever stands round the miniature -- a house of a hamlet drawn
## small over the fields round the hamlet.
func in_miniature(frame: StringName, cell: Vector3i) -> bool:
	if frame == WORLD or not frames.spaces.has(frame) or frames.spaces[frame].get("display", "") != "miniature":
		return true
	var low: Vector3i = frames.spaces[frame]["box"]["low"]
	var high: Vector3i = frames.spaces[frame]["box"]["high"]
	return cell.x >= low.x and cell.x <= high.x and cell.y >= low.y and cell.y <= high.y

## Whether a cell of a frame is free for a footprint: no room of the frame stands in it, and no
## other space's footprint has taken it.
func cell_free(frame: StringName, cell: Vector3i) -> bool:
	if not is_free(RectIndex.cell_rect(cell), frame, cell.z):
		return false
	if doors.side_cell_taken(frame, cell):
		return false
	return not claimed.cells.has(frame) or not (claimed.cells[frame] as Dictionary).has(cell)
