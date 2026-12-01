class_name GroundRaster
extends RefCounted

# The land's base of level 0: the mask's texels with their bookkeeping, and the grounds, roads and offsets the land
# draws the rooms of level 0 by (FIX.22), with who painted each cell. One implementation
# (docs/current/world-streaming.md, "Level 0 residency"), in three uses:
#
# - build() works a base out whole from a BaseInput -- the level's rows (GroundModel.GroundTable), the surface's box,
#   what is discovered, the roads' offsets and the footprints -- on a worker, from the load's table (step 7:
#   GroundTakeup.request_base()), or on the main thread where no worker's result stands
#   (WorldTerrain.build_mask_base(), from the rows the layout and the distant map's record give just then).
# - The base kept (Base, GroundTakeup.base) is brought up to date on the main thread by the same functions build()
#   is made of, Base's own: a room discovered (cut_room(), paint_room()), a footprint whose way in became known
#   (add_foot()), the cells of a layout taken up a room at a time (clear_cells(), paint_room() and paint() clipped to
#   them, remark()). What they change is noted in the base (`dirty`, `tiles`) for whoever hands the textures on.
# - The mask's mipmaps (chain_of(), mipmap_work()) and the index of the level's rooms by cell (index_work()).
#
# WorldTerrain keeps the node; the textures (GroundTextures), the jobs and the take-up (GroundTakeup) and what a room
# is painted from on the main thread (GroundDiscovery: the layout, the distant map's record, the DiscoveryPolicy) are
# its helpers'; nothing here reads a Node, a view, MapOverlay.resolve() or a static. The one call out is `asked`, which
# the main thread hands a base of its own to have a road's offsets answered (GroundTakeup.answer_offsets(): the
# cache of SecretWays, RoadFacts on that thread); a worker's input has none.
#
# The bytes do not follow the order the rooms and footprints came in: a texel's mark is texel_value() of what covers
# it, and a cell's ground, roads and offsets are those of whoever ranks first there (Base.paint()): footprints over
# rooms, a room painted apart (not of one whole cell, or with a road through a secret door) over one of one whole
# cell, a later room of the map over an earlier one. So a room or a space taken in on its own, at any time, leaves the
# bytes a whole pass would (tests/ground_model_smoke.gd: incremental == whole, and the frozen md5s of a whole pass;
# tests/ground_build_smoke.gd: the load's table on a worker == the layout's and the record's rows on the main thread).
#
# Threads: build() and what it calls read the BaseInput and write only the Base they made; any thread. A base kept is
# the main thread's, which owns it. index_work() reads a layout's rectangles, which nothing writes once it is laid
# out.

## Texels of the mask to a cell each way (WorldTerrain.MASK_TEXELS is this); a texel's sixteen points all covered; a
## footprint that meets the land along its wandering line, in what the footprints cover of a texel; the mark of such a
## footprint's texel; the steps of a ground's kind, a road's width and an offset in their bytes.
const MASK_TEXELS: int = 2
const COVER_ALL: int = 0xFFFF
const FOOT_BLEND: int = 1 << 16
const FOOTPRINT_MARK: int = 254
const ROOM_KIND_STEP: int = 28
const ROAD_STEP: float = 16.0
const OFFSET_ZERO: int = 128
## A cell's ground kind byte (alpha) that means "no room, a path" (docs/current/ground-and-ways.md, "Trodden paths"): above 0 and under 0.05 of
## a byte's range, which the land reads as no room (its ground is the land's own) and the road branch as a path's cell
## (world_terrain.gdshader's home_path).
const PATH_MARK: int = 6
## The cells' three textures, as indices into Base.dirty.
const GROUNDS: int = 0
const ROADS: int = 1
const OFFSETS: int = 2
## The side of a tile of the mask, in texels: the texels changed are kept by tile (Base.tiles), and the mipmaps over a
## tile are worked out again by hand (mipmap_work()).
const MIP_TILE: int = 32
## How far into a cell a rectangle must reach to be indexed there, in cells (index_cells()): a room's cover of a texel
## is sampled a 32nd of a cell in (cover_bits()), and its rectangle is a quarter of a cell or more across.
const INDEX_EPSILON: float = 0.001

## What a base is worked out from. Made on the main thread (GroundTakeup.base_input()); read only after that.
class BaseInput:
	extends RefCounted
	## The rooms of level 0, a row each; a row without an id is no room (a place freed in the distant map's batch).
	var table: GroundModel.GroundTable = null
	## The rows that cut their hole and paint nothing, a byte a row (1), or empty for none: a room the distant map's
	## record has no tile of, where the rows were made on the main thread (WorldTerrain.level_rows()).
	var bare := PackedByteArray()
	## The surface's box in cells: its west and north cells, how many across and down.
	var west: int = 0
	var north: int = 0
	var width: int = 0
	var height: int = 0
	## The DiscoveryPolicy as it stood: its mode, the rooms entered (empty with the mode off), the secret doors found,
	## and its map_revision and configured_at then. Copies for a worker; the policy's own for a base worked out at once
	## on the main thread.
	var enabled: bool = false
	var visited: Dictionary = {}
	var secrets: Dictionary = {}
	var revision: int = 0
	var configured_at: int = 0
	## The roads' offsets worked out with the layout (GroundModel.GroundInput), read only, for a worker; and, for a
	## base worked out on the main thread, who answers a road's offsets there (Base.asked), not valid for a worker.
	var ground: GroundModel.GroundInput = null
	var asked: Callable = Callable()
	## Whether the mask's chain of mipmaps is worked out with the base: not on the main thread, where a worker makes
	## it after (GroundTakeup.request_mipmaps()).
	var mipmaps: bool = true
	## The footprints standing on level 0, in the order the layout claims their cells (GroundDiscovery.spaces_index()):
	## each {"space", "cells" (the cells claimed, Vector3i), "rects" (what it cuts: its rectangle, or its own cells'),
	## "blend" (it meets the land along its wandering line), "drawn" (its way in is known, or the mode is off), "paint"
	## (its cells are painted: not a cave's), "colour", "kind"} (GroundDiscovery.foot_of()).
	var feet: Array[Dictionary] = []
	## Whether the land paints the trodden paths (MapLayout.paths_drawn, off until the path rules' switch), and the
	## paths it paints (GroundModel.path_rows()), each shown as GroundModel.path_shown() says.
	var paths_on: bool = false
	var paths: Array[GroundModel.PathRow] = []
	## What the main thread keeps with the base: the cells claimed by space and the spaces to look at again when a room
	## is discovered (GroundTakeup._space_claims, _space_watch). Not read here.
	var claims: Dictionary[StringName, Array] = {}
	var watch: Dictionary = {}
	## What the base is for, for the take-up to tell whether it still stands: the map's and the layout's instance ids
	## and the layout's count of changes.
	var catalogue_id: int = 0
	var layout_id: int = 0
	var layout_version: int = -1

## A base: what build() works out and the land keeps (GroundTakeup.base), with what brings it up to date.
class Base:
	extends RefCounted
	## The surface's box in cells: its west and north cells, how many across and down.
	var west: int = 0
	var north: int = 0
	var width: int = 0
	var height: int = 0
	## The mask: a byte a texel (MASK_TEXELS to a cell each way, rows from the north), marked by texel_value(). What the
	## rooms cover of the texels they do not fill -- and of every texel a footprint touches, filled or not -- and what
	## the footprints cover (the sixteen points' bits, and FOOT_BLEND where one of them meets the land along its
	## wandering line), both by index into the mask. How many texels are marked.
	var mask := PackedByteArray()
	var partial: Dictionary = {}
	var foot_cover: Dictionary = {}
	var texels: int = 0
	## The cells' bytes, four a cell: the ground's colour and kind (ROOM_KIND_STEP * (kind + 1), 0 where no room is
	## drawn), the roads' widths by side (ROAD_STEP to a unit), and where each road crosses its side (OFFSET_ZERO at the
	## side's middle).
	var grounds := PackedByteArray()
	var roads := PackedByteArray()
	var offsets := PackedByteArray()
	## Who painted each cell (paint(), paint_offsets()): the rank of the room or footprint whose ground, roads and
	## offsets a cell has, 0 for none. A room's rank is its place in the map and 1, with `rank_count` (how many rooms
	## the map has) more where it is painted apart; a footprint's is over every room's (foot_priority()).
	var ground_owner := PackedInt32Array()
	var road_owner: Dictionary = {}
	var offset_owner: Dictionary = {}
	var rank_count: int = 0
	## The rooms and spaces the base holds, the cells of each space's footprint, and the roads painted of the rooms
	## with a road through a secret door.
	var drawn_rooms: Dictionary[String, bool] = {}
	var drawn_spaces: Dictionary[StringName, bool] = {}
	var space_cells: Dictionary[StringName, Array] = {}
	var secret_painted: Dictionary[String, Color] = {}
	## What changed since it was last handed on, noted while `tracking` (not while build() works it out whole, after
	## which everything goes): the cells of the grounds, roads and offsets as a rectangle each (GROUNDS, ROADS,
	## OFFSETS), and the mask's tiles (MIP_TILE). Whoever hands the textures on empties them.
	var tracking: bool = false
	var dirty: Array[Rect2i] = [Rect2i(), Rect2i(), Rect2i()]
	var tiles: Dictionary[Vector2i, bool] = {}
	## While a layout is taken up, the cells being painted again (clear_cells(), by index into the grounds): paint()
	## and paint_offsets() paint no other, so a room reaching into cells not touched leaves them as they are.
	var clipping: bool = false
	var clip: Dictionary[int, bool] = {}
	## Where the offsets of a room's roads come from (paint_offsets()). On a worker, while build() is at it: the
	## load's (BaseInput.ground, with what is found of the secret doors), none once the base is made. On the main
	## thread: `asked`, called with the room's id, the cell and its roads' widths, which answers its four offsets
	## (GroundTakeup.answer_offsets()); the base kept has it for as long as it is kept.
	var ground: GroundModel.GroundInput = null
	var enabled: bool = false
	var secrets: Dictionary = {}
	var asked: Callable = Callable()
	## What a worker's paint_offsets() leaves for the take-up: the rooms painted whose offsets follow what is found of
	## a secret door, with the rooms whose doors they follow; and the cells whose offsets the load's input did not
	## know, each [id, cell, widths, rank there], left at OFFSET_ZERO for the main thread to work out where they still
	## rank first (GroundTakeup.take_base()).
	var sensitive: Dictionary[String, PackedStringArray] = {}
	var left: Array = []
	## The trodden paths (BaseInput.paths_on, paths) and which of them are painted, by index into `paths`
	## (show_paths()).
	var paths_on: bool = false
	var paths: Array[GroundModel.PathRow] = []
	var paths_shown: Dictionary[int, bool] = {}

	## Made empty over a box of `across` by `down` cells whose west and north cells are `box_west` and `box_north`,
	## for a map of `rooms` rooms: nothing marked, nothing painted, every offset at OFFSET_ZERO.
	func setup(box_west: int, box_north: int, across: int, down: int, rooms: int) -> void:
		west = box_west
		north = box_north
		width = across
		height = down
		rank_count = rooms
		var cells: int = across * down
		mask.resize(cells * MASK_TEXELS * MASK_TEXELS)
		grounds.resize(cells * 4)
		roads.resize(cells * 4)
		offsets.resize(cells * 4)
		offsets.fill(OFFSET_ZERO)
		ground_owner.resize(cells)

	## What changed since it was handed on, forgotten: everything goes whole next (a map taken up).
	func forget_changes() -> void:
		for which: int in range(dirty.size()):
			dirty[which] = Rect2i()
		tiles.clear()

	## The rank a footprint paints its cells by: over every room's.
	func foot_priority() -> int:
		return 2 * rank_count + 1

	## A room of level 0 taken into the mask: drawn, and its rectangle cut (add_room_rect()).
	func cut_room(id: String, rect: Rect2) -> void:
		drawn_rooms[id] = true
		touch(rect)
		texels += add_room_rect(rect)

	## Paints a room of level 0 into the grounds the land draws it by (FIX.22): the colour `tint`, the kind and the
	## roads its tile has in the distant map's batch, over the cells whose middles its rectangle holds (the cell of
	## its middle where it holds none); its roads on the cell of its middle only. `widths` are its roads as known: a
	## road through a secret door not found is left out, as the tile leaves it (GroundModel.known_roads()), and
	## `secret` says that it has such a road, found or not. Its rank (paint()) is its place in the map (`rank`,
	## MapHorizon.room_ranks()), a room of one whole cell's under all the others'. It was its place in the batch,
	## which a room coming onto the level a room at a time does not take as a batch made afresh gives it.
	func paint_room(id: String, rect: Rect2, tint: Color, kind: int, widths: Color, secret: bool, rank: int) -> void:
		if secret:
			secret_painted[id] = widths
		var none := Color(0, 0, 0, 0)
		var centre: Vector2 = rect.get_center()
		var middle := Vector2i(roundi(centre.x), roundi(centre.y))
		var x: float = rect.position.x + 0.5
		var y: float = rect.position.y + 0.5
		var i: int = int(x) - west
		var j: int = north - int(y)
		var whole: bool = rect.size == Vector2.ONE and x == floorf(x) and y == floorf(y) and not secret \
			and i >= 0 and j >= 0 and i < width and j < height
		var priority: int = rank + 1 + (0 if whole else rank_count)
		if widths != none:
			paint_offsets(id, middle, widths, priority)
		if rect.size == Vector2.ONE and rect.position == Vector2(middle) - Vector2(0.5, 0.5):
			paint(middle, priority, tint, kind, widths)
			return
		var painted: bool = false
		for cell_y: int in range(ceili(rect.position.y), ceili(rect.end.y)):
			for cell_x: int in range(ceili(rect.position.x), ceili(rect.end.x)):
				painted = true
				paint(Vector2i(cell_x, cell_y), priority, tint, kind, widths if Vector2i(cell_x, cell_y) == middle else none)
		if not painted:
			paint(middle, priority, tint, kind, widths)

	## The rectangle of a room of the world marked in the mask (texel_value()), with what the rooms cover of the
	## texels they do not fill kept -- and of every texel a footprint touches, filled or not. How many texels were
	## marked that were not. Its tiles are not noted (cut_room() does): a base made up of a copy of the mask is marked
	## into too (tests/ground_model_smoke.gd's sight).
	##
	## Overlap, never gap (R2e): a texel is marked only where rooms' rectangles cover the whole of it, together if not
	## one alone, so the land gives way only where a floor is surely drawn; a texel a rectangle covers part of keeps
	## its land, which lies under the floor there.
	func add_room_rect(rect: Rect2) -> int:
		var bytes: PackedByteArray = mask
		var per_cell: int = MASK_TEXELS
		var stride: int = width * per_cell
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		var side: float = 1.0 / per_cell
		var footprints: bool = not foot_cover.is_empty()
		var added: int = 0
		for j: int in range(first_j, end_j):
			for i: int in range(first_i, end_i):
				var at: int = j * stride + i
				var was: int = bytes[at]
				var under: bool = footprints and foot_cover.has(at)
				if was == 255 and not under:
					continue
				var texel_west: float = west - 0.5 + float(i) / per_cell
				var texel_north: float = north + 0.5 - float(j) / per_cell
				var cover: int = GroundRaster.cover_bits(rect, Rect2(texel_west, texel_north - side, side, side))
				if cover == 0:
					continue
				var held_bits: int = partial.get(at, 0)
				var bits: int = held_bits | cover
				if under:
					partial[at] = bits
					var held_foot: int = foot_cover[at]
					var value: int = GroundRaster.texel_value(bits, held_foot)
					if value != was:
						bytes[at] = value
						added += 1 if was == 0 else 0
				elif bits == COVER_ALL:
					partial.erase(at)
					bytes[at] = 255
					added += 1
				else:
					partial[at] = bits
		return added

	## A space's footprint on level 0 taken in (`foot`, one of BaseInput.feet). The hole is the footprint's own
	## rectangle (R5b), marked once for the space, not the whole cells it claims: a footprint of a fractional size
	## claims every cell it overlaps (MapLayout.place()), and the land was cut over the whole of each. A space
	## standing in its own rooms' cells (MapLayout.place_in_own_cells()) lays its ground in those cells alone, and
	## they are cut whole. A portal's footprint that meets the land along its wandering line, round its corners too,
	## is marked apart (FOOTPRINT_MARK), for the shader to round the hole's corners as its ground rounds them. Its
	## cells are kept (`space_cells`) and painted a cell at a time in its terrain's colour, over any room there; a
	## cave's footprint is the ground over it, which the land draws as its own: its tile's lavender stood on the open
	## hillside as a square. Its cells carry the roads of the rooms beside them (`roads`, GroundEdges.foot_roads(), as
	## the footprint's own ground draws them): the land painted them with none, and a road stopped at the footprint's
	## edge.
	func add_foot(foot: Dictionary) -> void:
		var space: StringName = foot["space"]
		drawn_spaces[space] = true
		for rect: Rect2 in foot["rects"]:
			var blend: bool = foot["blend"]
			add_footprint_rect(rect, blend)
		var claimed: Array = foot["cells"]
		space_cells[space] = claimed.duplicate()
		var paints: bool = foot["paint"]
		if not paints:
			return
		var priority: int = foot_priority()
		var none := Color(0, 0, 0, 0)
		var roads: Dictionary = foot.get("roads", {})
		var colour: Color = foot["colour"]
		var kind: int = foot["kind"]
		for cell: Vector3i in claimed:
			var cell_roads: Color = roads.get(cell, none)
			paint(Vector2i(cell.x, cell.y), priority, colour, kind, cell_roads)

	## A footprint's rectangle marked in the mask (texel_value()), `blend` where it meets the land along its
	## wandering line.
	func add_footprint_rect(rect: Rect2, blend: bool) -> void:
		touch(rect)
		var bytes: PackedByteArray = mask
		var per_cell: int = MASK_TEXELS
		var stride: int = width * per_cell
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		var side: float = 1.0 / per_cell
		var added: int = 0
		for j: int in range(first_j, end_j):
			for i: int in range(first_i, end_i):
				var at: int = j * stride + i
				var texel_west: float = west - 0.5 + float(i) / per_cell
				var texel_north: float = north + 0.5 - float(j) / per_cell
				var cover: int = GroundRaster.cover_bits(rect, Rect2(texel_west, texel_north - side, side, side))
				if cover == 0:
					continue
				var was: int = bytes[at]
				# A texel the rooms filled before any footprint touched it: kept as filled, for texel_value().
				if was == 255 and not foot_cover.has(at) and not partial.has(at):
					partial[at] = COVER_ALL
				var held_foot: int = foot_cover.get(at, 0)
				var foot: int = held_foot | cover | (FOOT_BLEND if blend else 0)
				foot_cover[at] = foot
				var held_bits: int = partial.get(at, 0)
				var value: int = GroundRaster.texel_value(held_bits, foot)
				if value != was:
					bytes[at] = value
					added += 1 if was == 0 else 0
		texels += added

	## One cell of the grounds and roads painted by what ranks `priority` there, where nothing ranking higher painted
	## it: its ground, and its roads where it has any.
	func paint(cell: Vector2i, priority: int, tint: Color, kind: int, widths: Color) -> void:
		var i: int = cell.x - west
		var j: int = north - cell.y
		if i < 0 or j < 0 or i >= width or j >= height:
			return
		var at: int = j * width + i
		if clipping and not clip.has(at):
			return
		if priority >= ground_owner[at]:
			ground_owner[at] = priority
			grounds[at * 4] = tint.r8
			grounds[at * 4 + 1] = tint.g8
			grounds[at * 4 + 2] = tint.b8
			grounds[at * 4 + 3] = ROOM_KIND_STEP * (kind + 1)
			dirty_cell(GROUNDS, i, j)
		var road_rank: int = road_owner.get(at, 0)
		if widths != Color(0, 0, 0, 0) and priority >= road_rank:
			road_owner[at] = priority
			for side: int in range(4):
				var road_width: float = widths[side]
				roads[at * 4 + side] = clampi(roundi(road_width * ROAD_STEP), 0, 255)
			dirty_cell(ROADS, i, j)

	## Where the roads of room `id`, painted at `cell` `widths` wide, cross into the rooms beside it (room_offsets),
	## by what ranks `priority` there: along each side from the side's middle as the room's floor draws them
	## (MapTerrain.road_leaves(), the floor's road_offsets), for a room of one whole cell standing at that cell's
	## middle; OFFSET_ZERO for any other room, and for a side with no road. Painted wherever a cell is painted with
	## roads, so the land never reads another room's offsets. "the distant map's roads step along the cell grid"
	## (TODO 1.19): they left every side at its middle, where the floors' roads left at the crossing.
	##
	## On a worker they are looked up in the load's offsets (`ground`: GroundInput.offsets_at(), with what is found of
	## the secret doors); a room those do not know keeps OFFSET_ZERO and is noted (`left`) for the take-up. On the
	## main thread they are asked for (`asked`).
	##
	## Whether there is a `ground` is asked by is_instance_valid(), not `== null`: an object against null is an operator
	## GDScript caches on its first run, unsafe for two threads at once (godot#124010, GroundJobs), and a worker's
	## build() and the main thread's base both come through here.
	func paint_offsets(id: String, cell: Vector2i, widths: Color, priority: int) -> void:
		var i: int = cell.x - west
		var j: int = north - cell.y
		if i < 0 or j < 0 or i >= width or j >= height:
			return
		var at: int = j * width + i
		var offset_rank: int = offset_owner.get(at, 0)
		if priority < offset_rank or (clipping and not clip.has(at)):
			return
		offset_owner[at] = priority
		if not is_instance_valid(ground) and asked.is_valid():
			var values: PackedByteArray = asked.call(id, cell, widths)
			for side: int in range(4):
				offsets[at * 4 + side] = values[side]
			dirty_cell(OFFSETS, i, j)
			return
		dirty_cell(OFFSETS, i, j)
		var taken := PackedByteArray()
		if is_instance_valid(ground):
			taken = ground.offsets_at(id, cell, enabled, secrets)
		if taken.is_empty():
			for side: int in range(4):
				offsets[at * 4 + side] = OFFSET_ZERO
			left.append([id, cell, widths, priority])
			return
		for side: int in range(4):
			offsets[at * 4 + side] = taken[side] if widths[side] > 0.0 else OFFSET_ZERO
		if ground.sensitive.has(id) and not sensitive.has(id):
			sensitive[id] = ground.sensitive[id]["near"]

	## Paints the paths (`paths`) not painted yet that show now (GroundModel.path_shown(): with Discovery mode on, both
	## rooms entered and every secret door on the way found), by paint_path_cell(). A path once painted stays: what was
	## discovered is not forgotten but by a base worked out again. How many were painted.
	func show_paths(on: bool, visited: Dictionary, found: Dictionary) -> int:
		var painted: int = 0
		for index: int in range(paths.size()):
			if paths_shown.has(index):
				continue
			var row: GroundModel.PathRow = paths[index]
			if not GroundModel.path_shown(row, on, visited, found):
				continue
			paths_shown[index] = true
			painted += 1
			for k: int in range(row.cells.size()):
				paint_path_cell(row.cells[k], row.roads[k], row.offsets[k])
		return painted

	## One free cell of a path painted at the lowest rank, under every room and footprint (none stands there: the path
	## rules' free cell): its ground PATH_MARK (no room, a path: the land's own ground and colour), and on each side
	## with a road the trail's width and where it crosses the side (`offsets`, room_offsets' bytes). Two paths through
	## one cell draw both: the widths are the wider of the two by side, the offsets of a side the side's own
	## (PathRules.crossing_offset()), the same from either. So the bytes are the same whatever order the paths came in.
	func paint_path_cell(cell: Vector2i, widths: Color, path_offsets: PackedByteArray) -> void:
		var i: int = cell.x - west
		var j: int = north - cell.y
		if i < 0 or j < 0 or i >= width or j >= height:
			return
		var at: int = j * width + i
		if (clipping and not clip.has(at)) or ground_owner[at] != 0:
			return
		grounds[at * 4 + 3] = PATH_MARK
		dirty_cell(GROUNDS, i, j)
		for side: int in range(4):
			if widths[side] <= 0.0:
				continue
			var path_width: float = widths[side]
			roads[at * 4 + side] = maxi(roads[at * 4 + side], clampi(roundi(path_width * ROAD_STEP), 0, 255))
			offsets[at * 4 + side] = path_offsets[side]
		dirty_cell(ROADS, i, j)
		dirty_cell(OFFSETS, i, j)

	## A cell of the grounds (GROUNDS), roads or offsets changed: into the rectangle handed to the land next, while
	## what changes is noted (`tracking`).
	func dirty_cell(which: int, i: int, j: int) -> void:
		if not tracking:
			return
		var rect: Rect2i = dirty[which]
		dirty[which] = Rect2i(i, j, 1, 1) if not rect.has_area() else rect.merge(Rect2i(i, j, 1, 1))

	## The texels of level 0 of the mask the rectangle of the world `rect` may change (the bounds add_room_rect() and
	## add_footprint_rect() go over), their tiles noted for the mipmaps to be worked out again, while what changes is
	## noted (`tracking`).
	func touch(rect: Rect2) -> void:
		if not tracking:
			return
		var per_cell: int = MASK_TEXELS
		var stride: int = width * per_cell
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		if end_i <= first_i or end_j <= first_j:
			return
		for ty: int in range(first_j / MIP_TILE, (end_j - 1) / MIP_TILE + 1):
			for tx: int in range(first_i / MIP_TILE, (end_i - 1) / MIP_TILE + 1):
				tiles[Vector2i(tx, ty)] = true

	# --- A layout taken up a room at a time (step 5) ----------------------------------------------------------------

	## The cells `touched` emptied, for a layout taken up a room at a time (GroundDiscovery.rooms_changed()): nothing
	## painted them yet, and until end_clip() paint() and paint_offsets() paint those cells only.
	func clear_cells(touched: Dictionary[Vector2i, bool]) -> void:
		var cells: Dictionary[int, bool] = {}
		for cell: Vector2i in touched:
			var i: int = cell.x - west
			var j: int = north - cell.y
			if i < 0 or j < 0 or i >= width or j >= height:
				continue
			var at: int = j * width + i
			cells[at] = true
			ground_owner[at] = 0
			road_owner.erase(at)
			offset_owner.erase(at)
			for k: int in range(4):
				grounds[at * 4 + k] = 0
				roads[at * 4 + k] = 0
				offsets[at * 4 + k] = OFFSET_ZERO
			for which: int in [GROUNDS, ROADS, OFFSETS]:
				dirty_cell(which, i, j)
		clip = cells
		clipping = true

	## The cells emptied (clear_cells()) are painted again: every cell may be painted once more.
	func end_clip() -> void:
		clipping = false
		var none: Dictionary[int, bool] = {}
		clip = none

	## The mask's texels of the cells `touched` marked again from every room and footprint covering them, as
	## texel_value() marks them whatever order they came in, with what they cover kept as add_room_rect() and
	## add_footprint_rect() keep it (`partial`: the rooms' cover where a footprint touches the texel or the rooms do
	## not fill it; `foot_cover`: the footprints'); their tiles noted for the mipmaps. `cell_rooms` and `room_rects`
	## are the level's rooms by cell and their rectangles (index_work()), of which those drawn mark; `foot_rects` the
	## footprints the base marks, each [its rectangle, whether it meets the land along its line].
	func remark(touched: Dictionary[Vector2i, bool], cell_rooms: Dictionary[Vector2i, Array],
			room_rects: Dictionary[String, Rect2], foot_rects: Array) -> void:
		# The footprints reaching into each cell touched.
		var feet: Dictionary[Vector2i, Array] = {}
		for k: int in range(foot_rects.size()):
			var foot_entry: Array = foot_rects[k]
			var foot_rect: Rect2 = foot_entry[0]
			for cell: Vector2i in GroundRaster.index_cells(foot_rect):
				if touched.has(cell):
					if feet.has(cell):
						feet[cell].append(k)
					else:
						feet[cell] = [k]
		var bytes: PackedByteArray = mask
		var per_cell: int = MASK_TEXELS
		var stride: int = width * per_cell
		var side: float = 1.0 / per_cell
		for cell: Vector2i in touched:
			var i: int = cell.x - west
			var j: int = north - cell.y
			if i < 0 or j < 0 or i >= width or j >= height:
				continue
			var rects: Array[Rect2] = []
			for id: Variant in cell_rooms.get(cell, []):
				if drawn_rooms.has(str(id)):
					rects.append(room_rects[str(id)])
			var here: Array = feet.get(cell, [])
			for b: int in range(per_cell):
				for a: int in range(per_cell):
					var ti: int = i * per_cell + a
					var tj: int = j * per_cell + b
					var at: int = tj * stride + ti
					var texel := Rect2(west - 0.5 + float(ti) / per_cell, north + 0.5 - float(tj) / per_cell - side,
						side, side)
					var bits: int = 0
					for rect: Rect2 in rects:
						bits |= GroundRaster.cover_bits(rect, texel)
					var foot: int = 0
					for k: Variant in here:
						var foot_entry: Array = foot_rects[k]
						var foot_rect: Rect2 = foot_entry[0]
						var foot_blends: bool = foot_entry[1]
						var cover: int = GroundRaster.cover_bits(foot_rect, texel)
						if cover != 0:
							foot |= cover | (FOOT_BLEND if foot_blends else 0)
					var value: int = GroundRaster.texel_value(bits, foot)
					var was: int = bytes[at]
					if value != was:
						bytes[at] = value
						texels += (1 if value != 0 else 0) - (1 if was != 0 else 0)
					if foot != 0:
						foot_cover[at] = foot
						if bits != 0:
							partial[at] = bits
						else:
							partial.erase(at)
					else:
						foot_cover.erase(at)
						if bits != 0 and bits != COVER_ALL:
							partial[at] = bits
						else:
							partial.erase(at)
			touch(RectIndex.cell_rect(Vector3i(cell.x, cell.y, 0)))

## Which of a texel's sixteen points (four each way, at the middles of its quarters) `rect` holds, half-open as the
## cells are, as bits; both in cells of the world, y north. Rooms' edges fall on quarter cells (the editor's snap),
## which are a texel's halves at two texels a cell, so a texel is covered whole exactly when all sixteen are.
static func cover_bits(rect: Rect2, texel: Rect2) -> int:
	if rect.encloses(texel):
		return COVER_ALL
	var bits: int = 0
	for b: int in range(4):
		var y: float = texel.position.y + texel.size.y * (b + 0.5) / 4.0
		if y < rect.position.y or y >= rect.end.y:
			continue
		for a: int in range(4):
			var x: float = texel.position.x + texel.size.x * (a + 0.5) / 4.0
			if x >= rect.position.x and x < rect.end.x:
				bits |= 1 << (b * 4 + a)
	return bits

## A texel's mark from what covers it (cover_bits()): the rooms' sixteen points together (`room_bits`), and the
## footprints' with whether one of them meets the land along its wandering line (`foot`: bits, FOOT_BLEND). Covered
## whole by rooms, 255; by rooms and footprints together, FOOTPRINT_MARK where a footprint touching it blends with the
## land and 255 where none does; else 0. Order, never: the same for any order they were marked in. A whole pass marked
## the rooms first, then each footprint only where nothing was marked yet, with the mark of the one that finished the
## texel, which is this but for two footprints of either kind overlapping in one texel.
static func texel_value(room_bits: int, foot: int) -> int:
	if room_bits == COVER_ALL:
		return 255
	if (room_bits | (foot & COVER_ALL)) == COVER_ALL:
		return FOOTPRINT_MARK if foot & FOOT_BLEND else 255
	return 0

## The base of level 0 worked out whole from `input`: its rooms (with Discovery mode on, those entered), then the
## footprints standing on it (those whose way in is known). Returns
##   input                         what it was worked out from;
##   base                          the base (Base), with what a worker's offsets leave to the take-up (`sensitive`,
##                                 `left`);
##   chain                         the mask with its mipmaps, as Image.generate_mipmaps() lays them out (empty where
##                                 the input asks for none);
##   rooms_us, spaces_us, mip_us, us    how it went.
static func build(input: BaseInput) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var table: GroundModel.GroundTable = input.table
	var west: int = input.west
	var north: int = input.north
	var width: int = input.width
	var height: int = input.height
	var base := Base.new()
	base.setup(west, north, width, height, table.rank_count)
	base.ground = input.ground
	base.enabled = input.enabled
	base.secrets = input.secrets
	base.asked = input.asked
	var mask: PackedByteArray = base.mask
	var grounds: PackedByteArray = base.grounds
	var ground_owner: PackedInt32Array = base.ground_owner
	var partial: Dictionary = base.partial
	var drawn_rooms: Dictionary[String, bool] = base.drawn_rooms
	var ids: PackedStringArray = table.ids
	var rects: PackedVector2Array = table.rects
	var colours: PackedColorArray = table.colours
	var kinds: PackedByteArray = table.kinds
	var widths_of: PackedColorArray = table.roads
	var secret: PackedByteArray = table.secret
	var ranks: PackedInt32Array = table.ranks
	var bare: PackedByteArray = input.bare
	var some_bare: bool = not bare.is_empty()
	var enabled: bool = input.enabled
	var visited: Dictionary = input.visited
	var stride: int = width * MASK_TEXELS
	var none := Color(0, 0, 0, 0)
	var texels: int = 0
	# The ground's own rooms give it way. With Discovery mode on a room not found cuts no hole in the land, which runs
	# on over it. A room of one whole cell, most of them, is cut and painted here, as cut_room() and paint_room()
	# would, and the rest by them: the level's 30,000 rooms a call at a time cost more than the mask itself.
	for row: int in range(ids.size()):
		var id: String = ids[row]
		if id.is_empty() or (enabled and not visited.has(id)):
			continue
		var rect := Rect2(rects[row * 2], rects[row * 2 + 1])
		var x: float = rect.position.x + 0.5
		var y: float = rect.position.y + 0.5
		var i: int = int(x) - west
		var j: int = north - int(y)
		var painted: bool = not (some_bare and bare[row] != 0)
		if rect.size != Vector2.ONE or x != floorf(x) or y != floorf(y) or secret[row] != 0 \
				or i < 0 or j < 0 or i >= width or j >= height:
			base.texels = texels
			base.cut_room(id, rect)
			texels = base.texels
			if painted:
				var known: Color = widths_of[row]
				if secret[row] != 0:
					known = GroundModel.known_roads(known, id, table.secret_sides[row], enabled, input.secrets)
				base.paint_room(id, rect, colours[row], kinds[row], known, secret[row] != 0, ranks[row])
			continue
		drawn_rooms[id] = true
		# Its texels covered whole, and no footprint marked yet: 255 (texel_value()).
		for b: int in range(MASK_TEXELS):
			for a: int in range(MASK_TEXELS):
				var texel: int = (j * MASK_TEXELS + b) * stride + i * MASK_TEXELS + a
				if mask[texel] == 0:
					mask[texel] = 255
					texels += 1
					if not partial.is_empty():
						partial.erase(texel)
		if not painted:
			continue
		# Ranked by its place in the map (Base.paint_room()), under the rooms painted apart.
		var at: int = j * width + i
		var tint: Color = colours[row]
		var priority: int = ranks[row] + 1
		if priority >= ground_owner[at]:
			ground_owner[at] = priority
			grounds[at * 4] = tint.r8
			grounds[at * 4 + 1] = tint.g8
			grounds[at * 4 + 2] = tint.b8
			grounds[at * 4 + 3] = ROOM_KIND_STEP * (kinds[row] + 1)
		var widths: Color = widths_of[row]
		if widths != none:
			base.paint_offsets(id, Vector2i(int(x), int(y)), widths, priority)
			base.paint(Vector2i(int(x), int(y)), priority, tint, kinds[row], widths)
	base.texels = texels
	var rooms_us: int = Time.get_ticks_usec() - started
	# A footprint cuts its hole only where its model and ground stand: once its way in is known.
	var spaces_started: int = Time.get_ticks_usec()
	for foot: Dictionary in input.feet:
		var foot_drawn: bool = foot["drawn"]
		if foot_drawn:
			base.add_foot(foot)
	var spaces_us: int = Time.get_ticks_usec() - spaces_started
	# The trodden paths, at the lowest rank, over the free cells no room or footprint painted.
	base.paths_on = input.paths_on
	if input.paths_on:
		base.paths = input.paths
		base.show_paths(input.enabled, visited, input.secrets)
	# The mask with its mipmaps, which say how near rooms are.
	var mip_started: int = Time.get_ticks_usec()
	var chain := PackedByteArray()
	if input.mipmaps:
		chain = chain_of(base.mask, width * MASK_TEXELS, height * MASK_TEXELS)
	base.ground = null
	base.enabled = false
	base.secrets = {}
	return {"input": input, "base": base, "chain": chain, "rooms_us": rooms_us, "spaces_us": spaces_us,
		"mip_us": Time.get_ticks_usec() - mip_started, "us": Time.get_ticks_usec() - started}

## Any thread: the cells each of `ids` stands in on `layout` (index_cells()), and their rectangles: what
## GroundDiscovery.rooms_changed() paints and marks a cell again from (Base.remark()). Reads the layout's rectangles only
## (MapLayout.rect_of()), which nothing writes once it is laid out.
static func index_work(layout: MapLayout, ids: PackedStringArray) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var cells: Dictionary[Vector2i, Array] = {}
	var rects: Dictionary[String, Rect2] = {}
	for id: String in ids:
		var rect: Rect2 = layout.rect_of(id)
		rects[id] = rect
		for cell: Vector2i in index_cells(rect):
			if cells.has(cell):
				cells[cell].append(id)
			else:
				cells[cell] = [id]
	return {"cells": cells, "rects": rects, "us": Time.get_ticks_usec() - started}

## The cells of the world a rectangle takes more than INDEX_EPSILON of each way, and the cell of its middle as
## Base.paint_room() rounds it: every cell whose ground, roads or offsets it may paint (paint_room()) and whose texels
## it may cover (add_room_rect()).
static func index_cells(rect: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var middle := Vector2i(roundi(rect.get_center().x), roundi(rect.get_center().y))
	if rect.size == Vector2.ONE and Vector2(middle) - Vector2(0.5, 0.5) == rect.position:
		cells.append(middle)
		return cells
	for y: int in range(floori(rect.position.y + 0.5 + INDEX_EPSILON), ceili(rect.end.y + 0.5 - INDEX_EPSILON)):
		for x: int in range(floori(rect.position.x + 0.5 + INDEX_EPSILON), ceili(rect.end.x + 0.5 - INDEX_EPSILON)):
			cells.append(Vector2i(x, y))
	if not cells.has(middle):
		cells.append(middle)
	return cells

# --- Masks beside the base's, by its rule -----------------------------------------------------------------------------

## What the rooms seen (`rects`, in cells of the world) change of the mask the land sees, by texel of the mask: the
## mark each such texel takes with them, as Base.add_room_rect() marks a room -- over `base` as it stands, with the
## rooms' cover of its texels (`partial`) and the footprints' (`foot_cover`), or over nothing where `base` is null (the
## land draws no rooms) -- but into a few texels of their own: the base is neither copied nor touched. The box is the
## surface's (`west`, `north`, `width`, `height`, as Base has them).
static func seen_marks(base: Base, west: int, north: int, width: int, height: int, rects: Array[Rect2]) -> Dictionary[int, int]:
	var marks: Dictionary[int, int] = {}
	if rects.is_empty():
		return marks
	var drawn: bool = base != null
	var bytes: PackedByteArray = base.mask if drawn else PackedByteArray()
	var covers: Dictionary = base.foot_cover if drawn else {}
	var prior: Dictionary = base.partial if drawn else {}
	var partial: Dictionary = {}
	var per_cell: int = MASK_TEXELS
	var stride: int = width * per_cell
	var side: float = 1.0 / per_cell
	for rect: Rect2 in rects:
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		for j: int in range(first_j, end_j):
			for i: int in range(first_i, end_i):
				var at: int = j * stride + i
				var was: int = marks.get(at, bytes[at] if drawn else 0)
				var under: bool = covers.has(at)
				if was == 255 and not under:
					continue
				var texel_west: float = west - 0.5 + float(i) / per_cell
				var texel_north: float = north + 0.5 - float(j) / per_cell
				var cover: int = cover_bits(rect, Rect2(texel_west, texel_north - side, side, side))
				if cover == 0:
					continue
				var held_bits: int = partial.get(at, prior.get(at, 0))
				var bits: int = held_bits | cover
				partial[at] = bits
				if under:
					var held_cover: int = covers[at]
					var value: int = texel_value(bits, held_cover)
					if value != was:
						marks[at] = value
				elif bits == COVER_ALL:
					marks[at] = 255
	return marks

## Marks the texels of a mask of its own (`bytes`, over a box of `width` by `height` cells whose west and north cells
## are `box_west` and `box_north`) that rooms' rectangles cover whole, together if not one alone, `partial` keeping
## what the rectangles marked so far cover of a texel they do not fill: the rule of the base's mask for rooms alone
## (WorldTerrain.mark_rect(), the detail mask). `value` is what a texel is marked with: 255 for a room's,
## FOOTPRINT_MARK for a portal's footprint. How many were not marked yet.
static func mark_in(bytes: PackedByteArray, rect: Rect2, partial: Dictionary, box_west: int, box_north: int, width: int, height: int,
		value: int = 255) -> int:
	var per_cell: int = MASK_TEXELS
	var stride: int = width * per_cell
	var first_i: int = maxi(0, floori((rect.position.x - box_west + 0.5) * per_cell + 0.0001))
	var end_i: int = mini(stride, ceili((rect.end.x - box_west + 0.5) * per_cell - 0.0001))
	var first_j: int = maxi(0, floori((box_north + 0.5 - rect.end.y) * per_cell + 0.0001))
	var end_j: int = mini(height * per_cell, ceili((box_north + 0.5 - rect.position.y) * per_cell - 0.0001))
	var added: int = 0
	for j: int in range(first_j, end_j):
		for i: int in range(first_i, end_i):
			var at: int = j * stride + i
			if bytes[at] != 0:
				continue
			var west: float = box_west - 0.5 + float(i) / per_cell
			var north: float = box_north + 0.5 - float(j) / per_cell
			var held_bits: int = partial.get(at, 0)
			var bits: int = held_bits | cover_bits(rect, Rect2(west, north - 1.0 / per_cell, 1.0 / per_cell, 1.0 / per_cell))
			if bits == COVER_ALL:
				bytes[at] = value
				partial.erase(at)
				added += 1
			elif bits != 0:
				partial[at] = bits
	return added

# --- The mask's mipmaps ----------------------------------------------------------------------------------------------

## The sizes of the mask's levels, level 0's first, as Image.generate_mipmaps() makes them: each half the one before,
## rounded down but never under 1, down to 1 by 1.
static func mip_sizes(width: int, height: int) -> Array[Vector2i]:
	var sizes: Array[Vector2i] = [Vector2i(width, height)]
	while width > 1 or height > 1:
		width = maxi(width >> 1, 1)
		height = maxi(height >> 1, 1)
		sizes.append(Vector2i(width, height))
	return sizes

## The mask `level0` (`width` by `height` texels) with its whole chain of mipmaps, as Image.generate_mipmaps() lays
## them out. `level0` is left as it is.
static func chain_of(level0: PackedByteArray, width: int, height: int) -> PackedByteArray:
	var image := Image.create_from_data(width, height, false, Image.FORMAT_R8, level0)
	image.generate_mipmaps()
	return image.get_data()

## On a worker: the mask's chain of mipmaps over `level0`, a copy of the base's mask. Where `tiles` are given, the
## chain `previous` with those tiles' texels of level 0 and the texels over them in each level worked out again, as
## generate_mipmaps() works them (each the mean of the four under it, rounded, Image.average_4_uint8; a level's odd
## last row or column left out); else the whole (chain_of()). Returns the chain, and how long it took.
static func mipmap_work(level0: PackedByteArray, previous: PackedByteArray, width: int, height: int,
		tiles: Array[Vector2i]) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var sizes: Array[Vector2i] = mip_sizes(width, height)
	var chain: PackedByteArray = level0
	if tiles.is_empty():
		chain = chain_of(level0, width, height)
	else:
		chain.append_array(previous.slice(width * height))
		var below: int = 0
		var offset: int = width * height
		for level: int in range(1, sizes.size()):
			var under: Vector2i = sizes[level - 1]
			var size: Vector2i = sizes[level]
			var right: int = 0 if under.x == 1 else 1
			var down: int = 0 if under.y == 1 else under.x
			# The texels over each tile at this level: a block of the tile's own up to its fifth level, then one texel
			# that several tiles share.
			var blocks: Dictionary[Rect2i, bool] = {}
			for tile: Vector2i in tiles:
				var first := Vector2i((tile.x * MIP_TILE) >> level, (tile.y * MIP_TILE) >> level)
				var end := Vector2i(mini(((tile.x * MIP_TILE + MIP_TILE - 1) >> level) + 1, size.x),
					mini(((tile.y * MIP_TILE + MIP_TILE - 1) >> level) + 1, size.y))
				if end.x > first.x and end.y > first.y:
					blocks[Rect2i(first, end - first)] = true
			for block: Rect2i in blocks:
				for y: int in range(block.position.y, block.end.y):
					var up: int = below + y * 2 * down
					var row: int = offset + y * size.x
					for x: int in range(block.position.x, block.end.x):
						var at: int = up + x * 2 * right
						chain[row + x] = (chain[at] + chain[at + right] + chain[at + down] + chain[at + down + right] + 2) >> 2
			below = offset
			offset += size.x * size.y
	return {"chain": chain, "width": width, "height": height, "whole": tiles.is_empty(),
		"us": Time.get_ticks_usec() - started}
